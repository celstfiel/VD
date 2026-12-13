--[[
  VD Auto Parry  (Violence District, Matcha)  -  Wraith-UI menu

  Trigger: the killer's AC_AllowedSpeed enters 20..40 (the swing; it appears a poll
  before the stab flag). Press: right click. No remote is ever fired.

  Decision at the swing:
    * the killer's position is projected forward by "Killer prediction" (+ half your
      ping when "Compensate ping" is on); it parries if the killer is inside
      "Range" either right now or at that predicted spot
    * "Humanize" adds a random 0..N ms delay before the press
    * "Visualize parry" (only while Auto Parry is enabled) draws one white circle on
      the ground around the killer with radius = Range, from any distance; it turns
      red while you are inside it. With "Only when killer faces me" on, only the arc in
      front of the killer is drawn. Redraws every frame (~120 Hz cap). If it draws
      nothing, _G.__VDPARRY.status().vis says why (and how many fps it is drawing at).
    * the Enable toggle has an optional key (click the key box to bind; Esc cancels,
      Backspace clears) and a key mode: Toggle / Hold / Always

  Cost: nothing runs per frame. Killers are rescanned every 1-3 s, distances are
  cached (20 Hz near, 5 Hz far), the swing read only happens for a killer inside scan
  range while the parry is available. The visualizer only works while it is on.
]]

if _G.__VDPARRY and type(_G.__VDPARRY.unload) == "function" then pcall(_G.__VDPARRY.unload) end

local TOKEN = {}
_G.__VDPARRY_TOKEN = TOKEN

local UI_URL = "https://raw.githubusercontent.com/onlywraith/Wraith-UI/main/main.lua"

local clock, max = os.clock, math.max

local function getService(name)
    for _ = 1, 4 do
        local ok, s = pcall(function() return game:GetService(name) end)
        if ok and s then return s end
    end
    local okK, kids = pcall(function() return game:GetChildren() end)
    if okK and type(kids) == "table" then
        for i = 1, #kids do
            local cls, nm
            pcall(function() cls = kids[i].ClassName end)
            pcall(function() nm = kids[i].Name end)
            if cls == name or nm == name then return kids[i] end
        end
    end
    return nil
end

local Players, Workspace, lp

local function resolveCore()
    Players = Players or getService("Players")
    if not Workspace then
        pcall(function() Workspace = workspace end)
        if not Workspace then Workspace = getService("Workspace") end
    end
    if not lp then
        if Players then pcall(function() lp = Players.LocalPlayer end) end
        if not lp then pcall(function() lp = game:GetService("Players").LocalPlayer end) end
    end
    return Players ~= nil and Workspace ~= nil and lp ~= nil
end

local function start()

local running = true
local function live() return running and _G.__VDPARRY_TOKEN == TOKEN end

local CFG = {
    on = false, range = 9.5, pred = 0.25, humanize = 40, health = 50,
    face = true, vault = true, ping = true, vis = false,
}

-- named readers: pcall(function() ... end) allocates a closure per call ------
local IO = {
    cls = function(i) return i.ClassName end,
    name = function(i) return i.Name end,
    parent = function(i) return i.Parent end,
    address = function(i) return i.Address end,
    children = function(i) return i:GetChildren() end,
    pos = function(p) return p.Position end,
    cframe = function(p) return p.CFrame end,
    attr = function(i, n) return i:GetAttribute(n) end,
    find = function(i, n) return i:FindFirstChild(n) end,
    findClass = function(i, n) return i:FindFirstChildOfClass(n) end,
    character = function(p) return p.Character end,
    curCam = function(w) return w.CurrentCamera end,
    health = function(h) return h.Health, h.MaxHealth end,
}

local function try(f, a, b)
    local ok, v = pcall(f, a, b)
    if ok then return v end
    return nil
end
local function attr(inst, name) return try(IO.attr, inst, name) end
local function alive(inst)
    if not inst then return false end
    local ok, p = pcall(IO.parent, inst)
    return ok and p ~= nil
end
local function addr(inst)
    local a = try(IO.address, inst)
    if type(a) == "number" and a ~= 0 then return a end
    return nil
end

-- state -----------------------------------------------------------------------
local PP = {
    state = "off", presses = 0, lands = 0, lastPress = -100,
    targets = {}, gate = { ok = false, reason = "starting", at = -1 },
    nextScan = 0, nextDist = 0, stateAt = 0,
}

-- Attributes only a KILLER character carries (Stalking is out: survivors carry it).
local KILLER_ATTRS = { "TerrorRadius", "ChaseTargetUserId", "BloodLust", "MorphedKiller", "Butcher", "Beartraps" }
-- Attributes written by scripts on YOUR client only.
local SELF_ATTRS = { "ParrySpent", "ParryLands", "Parry", "RoundScriptsActive", "overridelookscript", "nogui" }
local ACTIONS = { "action", "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking", "isExiting" }
local VAULT = { "isVaulting", "IsVaulting", "Vaulting", "vaultending" }
local BLOCKED = { "Knocked", "IsHooked", "IsCarried", "IsDead", "Trapped" }
local SCAN_RANGE = 70

-- your character, without trusting Players or the camera subject ----------------
function PP.myChar()
    local now = clock()
    if PP.charCache and now - (PP.charAt or 0) < 0.5 and alive(PP.charCache) then return PP.charCache end
    PP.charAt = now
    PP.charCache = nil
    local ch = try(IO.character, lp)
    if ch and alive(ch) then
        PP.charCache = ch
        return ch
    end
    local kids = try(IO.children, Workspace)
    if type(kids) == "table" then
        for i = 1, #kids do
            local m = kids[i]
            if try(IO.cls, m) == "Model" and try(IO.findClass, m, "Humanoid") then
                for j = 1, #SELF_ATTRS do
                    if attr(m, SELF_ATTRS[j]) ~= nil then PP.charCache = m return m end
                end
            end
        end
    end
    return nil
end

function PP.myRoot()
    local now = clock()
    if PP.rootCache and now - (PP.rootAt or 0) < 0.25 and alive(PP.rootCache) then return PP.rootCache end
    PP.rootAt = now
    PP.rootCache = nil
    local ch = PP.myChar()
    if ch then PP.rootCache = try(IO.find, ch, "HumanoidRootPart") end
    return PP.rootCache
end

-- killers live in Workspace (Players:GetPlayers is empty mid-round) -------------
function PP.scanKillers()
    local mine = PP.myChar()
    local mineKey = mine and addr(mine) or nil
    local fresh = {}
    local kids = try(IO.children, Workspace)
    if type(kids) == "table" then
        for i = 1, #kids do
            local m = kids[i]
            if try(IO.cls, m) == "Model" then
                local root = try(IO.find, m, "HumanoidRootPart")
                if root and try(IO.findClass, m, "Humanoid") then
                    local key = addr(m)
                    if key and key ~= mineKey then
                        local killer = false
                        for j = 1, #KILLER_ATTRS do
                            if attr(m, KILLER_ATTRS[j]) ~= nil then killer = true break end
                        end
                        if killer then
                            local t = PP.targets[key]
                            if not t then t = { windupFired = false } PP.targets[key] = t end
                            t.char, t.root = m, root
                            fresh[key] = true
                        end
                    end
                end
            end
        end
    end
    for key in pairs(PP.targets) do
        if not fresh[key] then PP.targets[key] = nil end
    end
end

function PP.dagger()
    local ch = PP.myChar()
    local pack = try(IO.findClass, lp, "Backpack")
    local holders = { ch, pack }
    for h = 1, 2 do
        local holder = holders[h]
        if holder then
            local t = try(IO.find, holder, "Parrying Dagger") or try(IO.find, holder, "Parry Dagger")
            if t then return t end
            local kids = try(IO.children, holder)
            if type(kids) == "table" then
                for i = 1, #kids do
                    local n = string.lower(tostring(try(IO.name, kids[i]) or ""))
                    if n:find("dagger", 1, true) or n:find("parry", 1, true) then return kids[i] end
                end
            end
        end
    end
    return nil
end

function PP.facing(kRoot, myRoot)
    local kp, mp = try(IO.pos, kRoot), try(IO.pos, myRoot)
    if not kp or not mp then return true end
    local dir = mp - kp
    local mag = dir.Magnitude
    if mag < 0.05 then return true end
    local cf = try(IO.cframe, kRoot)
    local look = cf and cf.LookVector
    if not look then return true end
    return look:Dot(dir / mag) > -0.1
end

-- the gate set is cached at 5 Hz: reading it on the press path made presses late
function PP.refreshGates()
    local now = clock()
    if now - PP.gate.at < 0.2 then return end
    PP.gate.at = now
    local gt = PP.gate
    local ch = PP.myChar()
    if not ch then gt.ok, gt.reason = false, "no character" return end
    local hum = try(IO.findClass, ch, "Humanoid")
    if hum then
        local ok, hp, mx = pcall(IO.health, hum)
        if ok and type(hp) == "number" and type(mx) == "number" and mx > 0 and hp < mx * (CFG.health / 100) then
            gt.ok, gt.reason = false, "health too low"
            return
        end
    end
    for i = 1, #BLOCKED do
        if attr(ch, BLOCKED[i]) == true then
            gt.ok, gt.reason = false, "unavailable (" .. BLOCKED[i] .. ")"
            return
        end
    end
    local interact = try(IO.find, ch, "CheckInterractable")
    if interact then
        for i = 1, #ACTIONS do
            if attr(interact, ACTIONS[i]) == true then
                gt.ok, gt.reason = false, "waiting for action"
                return
            end
        end
    end
    if not PP.dagger() then gt.ok, gt.reason = false, "no dagger" return end
    gt.ok, gt.reason = true, "ready"
end

function PP.press(reason)
    PP.refreshGates()
    if not PP.gate.ok then
        PP.state, PP.stateAt = PP.gate.reason, clock()
        return false
    end
    local now = clock()
    if now - PP.lastPress < 0.45 then return false end
    PP.lastPress = now
    PP.presses = PP.presses + 1
    PP.state, PP.stateAt = "pressed: " .. tostring(reason), now
    pcall(function() setrobloxinput(true) end)
    if type(mouse2click) == "function" then pcall(mouse2click) end
    -- the game's own "parry connected" flag, 350 ms later
    task.spawn(function()
        task.wait(0.35)
        local ch = PP.myChar()
        local lands = ch and attr(ch, "ParryLands")
        if lands == 1 or lands == true then
            PP.lands = PP.lands + 1
            PP.state, PP.stateAt = "parried", clock()
        end
    end)
    return true
end

-- ping (ms), cached for 0.5 s -----------------------------------------------------
function PP.ping()
    if type(GetPingValue) ~= "function" then return 0 end
    local now = clock()
    if now - (PP.pingAt or 0) > 0.5 then
        PP.pingAt = now
        local ok, v = pcall(GetPingValue)
        PP.pingVal = (ok and type(v) == "number") and v or 0
    end
    return PP.pingVal or 0
end

-- killer position projected forward (prediction + half the ping)
function PP.predicted(t, kp)
    local v = t.vel
    if not v then return kp end
    local pt = CFG.pred
    if CFG.ping then pt = pt + PP.ping() / 2000 end
    return kp + v * pt
end

-- press after the humanize delay
function PP.fire(t)
    local delay = 0
    if CFG.humanize > 0 then delay = math.random() * CFG.humanize / 1000 end
    local function go()
        if delay > 0 then
            task.wait(delay)
            if not live() then return end
        end
        PP.press("windup")
    end
    if delay > 0 then task.spawn(go) else go() end
end

function PP.windup(t, myRoot)
    local allowed = attr(t.char, "AC_AllowedSpeed")
    if not (type(allowed) == "number" and allowed >= 20 and allowed <= 40) then
        t.windupFired = false
        return
    end
    if CFG.vault then
        -- a vault moves AC_AllowedSpeed into the swing band: don't burn the parry on it
        for i = 1, #VAULT do
            if attr(t.char, VAULT[i]) == true then
                t.windupFired = false
                PP.state, PP.stateAt = "killer vaulting", clock()
                return
            end
        end
    end
    if t.windupFired then return end
    -- exact distance at the moment of the swing, not the cached one
    local kp, mp = try(IO.pos, t.root), try(IO.pos, myRoot)
    if not kp or not mp then return end
    local d = (kp - mp).Magnitude
    local dp = (PP.predicted(t, kp) - mp).Magnitude
    if math.min(d, dp) > CFG.range then return end
    if CFG.face and not PP.facing(t.root, myRoot) then return end
    t.windupFired = true
    PP.fire(t)
end

-- returns how long to sleep before the next step
function PP.step()
    if not CFG.on then PP.state = "off" return 0.25 end
    local now = clock()
    if now >= PP.nextScan then
        -- a known killer rarely changes: rescan slowly while one is tracked
        PP.nextScan = now + (next(PP.targets) and 3 or 1)
        PP.scanKillers()
    end
    local myRoot = PP.myRoot()
    if not myRoot then PP.state, PP.stateAt = "waiting for character", now return 0.1 end

    if now >= PP.nextDist then
        local mp = try(IO.pos, myRoot)
        local anyNear = false
        for _, t in pairs(PP.targets) do
            local kp = alive(t.root) and try(IO.pos, t.root) or nil
            local d = (mp and kp) and (kp - mp).Magnitude or nil
            t.dist, t.pos = d, kp
            if d and d <= SCAN_RANGE * 1.5 then anyNear = true end
            -- killer velocity from position deltas (smoothed), used by the prediction
            if kp then
                local p0, a0 = t.lastPos, t.lastAt
                if p0 and now - a0 > 0.01 and now - a0 < 0.5 then
                    local v = (kp - p0) / (now - a0)
                    if v.Magnitude > 60 then v = Vector3.new(0, 0, 0) end
                    t.vel = t.vel and (t.vel * 0.5 + v * 0.5) or v
                elseif not p0 or now - a0 >= 0.5 then
                    t.vel = nil
                end
                t.lastPos, t.lastAt = kp, now
            end
        end
        PP.nextDist = now + (anyNear and 0.05 or 0.2)
    end

    local near = false
    for _, t in pairs(PP.targets) do
        local d = t.dist
        if d and d <= SCAN_RANGE then near = true break end
    end
    if near then
        PP.refreshGates()
        -- no swing reads while the parry cannot fire anyway
        if PP.gate.ok then
            for _, t in pairs(PP.targets) do
                if t.dist and t.dist <= SCAN_RANGE then
                    local ok, err = pcall(PP.windup, t, myRoot)
                    if not ok then PP.state, PP.stateAt = "error: " .. tostring(err), now end
                end
            end
        end
    end
    if now - PP.stateAt > 2 then
        PP.state = near and (PP.gate.ok and "armed" or PP.gate.reason) or "watching"
    end
    return near and 0.008 or 0.05
end

local function nTargets()
    local n = 0
    for _ in pairs(PP.targets) do n = n + 1 end
    return n
end

-- visualizer ------------------------------------------------------------------------
-- One circle on the ground around the killer with radius = Range. With "Only when killer
-- faces me" on, only the arc in front of the killer is drawn (that is the zone where the
-- parry can fire). Runs on Heartbeat (~120 Hz cap), reads positions fresh every frame,
-- reuses its tables and only writes the Drawing properties that changed.
local DR = { rings = {} }
local VIS = { info = "off", mode = "?", shown = false, fps = 0, n = 0, t0 = 0 }
local RING_N = 24
local COL_COLD = Color3.fromRGB(255, 255, 255)
local COL_HOT = Color3.fromRGB(255, 70, 70)

-- precomputed circle: vertex i at angle i/N, segment i's midpoint at angle (i-0.5)/N
local COS, SIN, COSM, SINM = {}, {}, {}, {}
for i = 0, RING_N do
    local a = i / RING_N * math.pi * 2
    COS[i], SIN[i] = math.cos(a), math.sin(a)
end
for i = 1, RING_N do
    local a = (i - 0.5) / RING_N * math.pi * 2
    COSM[i], SINM[i] = math.cos(a), math.sin(a)
end
local PTS, SHOW = {}, {}  -- reused every frame

local function mk(kind)
    local ok, d = pcall(function() return Drawing.new(kind) end)
    if ok then return d end
    return nil
end

local function setVis(d, v) d.Visible = v end
local function setColor(d, c) d.Color = c end
local function setThick(d, t) d.Thickness = t end
local function setFT(d, a, b) d.From = a d.To = b end

local function hideRing(ring)
    for i, d in pairs(ring.lines) do
        if ring.vis[i] ~= false then
            pcall(setVis, d, false)
            ring.vis[i] = false
        end
    end
end

function PP.hideVis()
    for _, ring in pairs(DR.rings) do hideRing(ring) end
end

function PP.removeVis()
    for k, ring in pairs(DR.rings) do
        for _, d in pairs(ring.lines) do pcall(function() d:Remove() end) end
        DR.rings[k] = nil
    end
end

-- world -> screen: Matcha's WorldToScreen when it works, else plain camera math
local W2S_OK
local function w2sProj(p)
    local s, on = WorldToScreen(p)
    if s == nil then return nil end
    if type(s) == "number" and type(on) == "number" then return Vector2.new(s, on) end  -- x, y form
    if on == false then return nil end
    return s
end

local function getProjector()
    if W2S_OK == nil then
        W2S_OK = false
        if type(WorldToScreen) == "function" then
            W2S_OK = (pcall(WorldToScreen, Vector3.new(0, 0, 0)))
        end
    end
    if W2S_OK then
        VIS.mode = "WorldToScreen"
        return w2sProj
    end
    local cam = try(IO.curCam, Workspace)
    if not cam then return nil end
    local ok, cf, vp, fov = pcall(function() return cam.CFrame, cam.ViewportSize, cam.FieldOfView end)
    if not ok or not cf or not vp or type(fov) ~= "number" then return nil end
    local pos, look, right, up = cf.Position, cf.LookVector, cf.RightVector, cf.UpVector
    local scale = (vp.Y / 2) / math.tan(math.rad(fov) / 2)
    VIS.mode = "camera math"
    return function(p)
        local d = p - pos
        local z = d:Dot(look)
        if z < 0.1 then return nil end
        return Vector2.new(vp.X / 2 + d:Dot(right) / z * scale, vp.Y / 2 - d:Dot(up) / z * scale)
    end
end

local function drawRing(proj, slot, c, r, hot, look)
    local ring = DR.rings[slot]
    if not ring then
        ring = { lines = {}, vis = {}, hot = {} }
        DR.rings[slot] = ring
    end
    -- which segments to draw: all of them, or only the ones in front of the killer
    local lx, lz, frontOnly = 0, 0, false
    if CFG.face and look then
        lx, lz = look.X, look.Z
        local m = math.sqrt(lx * lx + lz * lz)
        if m > 0.05 then lx, lz, frontOnly = lx / m, lz / m, true end
    end
    for i = 1, RING_N do
        SHOW[i] = not (frontOnly and lx * COSM[i] + lz * SINM[i] < -0.1)
    end
    -- project only the vertices a visible segment needs
    local cx, cy, cz = c.X, c.Y - 2.5, c.Z
    for i = 0, RING_N do
        if (i >= 1 and SHOW[i]) or (i < RING_N and SHOW[i + 1]) then
            PTS[i] = proj(Vector3.new(cx + COS[i] * r, cy, cz + SIN[i] * r)) or false
        else
            PTS[i] = false
        end
    end
    for i = 1, RING_N do
        local ln = ring.lines[i]
        if not ln then
            ln = mk("Line")
            if not ln then return end
            pcall(setThick, ln, 2)
            ring.lines[i] = ln
        end
        local a, b = PTS[i - 1], PTS[i]
        if SHOW[i] and a and b then
            local ok, err = pcall(setFT, ln, a, b)
            if not ok then VIS.info = "line error: " .. tostring(err) end
            if ring.hot[i] ~= hot then
                pcall(setColor, ln, hot and COL_HOT or COL_COLD)
                ring.hot[i] = hot
            end
            if ring.vis[i] ~= true then
                pcall(setVis, ln, true)
                ring.vis[i] = true
            end
        elseif ring.vis[i] ~= false then
            pcall(setVis, ln, false)
            ring.vis[i] = false
        end
    end
end

function PP.drawStep()
    if Drawing == nil then VIS.info = "no Drawing API" return end
    local proj = getProjector()
    if not proj then VIS.info = "can't project to screen (no WorldToScreen / camera)" PP.hideVis() return end
    local myRoot = PP.myRoot()
    local mp = myRoot and try(IO.pos, myRoot)
    if not mp then VIS.info = "waiting for character" PP.hideVis() return end

    local r = CFG.range
    local slot = 0
    for _, t in pairs(PP.targets) do
        local kp = t.root and try(IO.pos, t.root) or nil  -- fresh every frame, any distance
        if kp then
            local pk = PP.predicted(t, kp)
            local hot = math.min((kp - mp).Magnitude, (pk - mp).Magnitude) <= r
            local cf = try(IO.cframe, t.root)
            slot = slot + 1
            drawRing(proj, slot, kp, r, hot, cf and cf.LookVector)
        end
    end
    for k, ring in pairs(DR.rings) do
        if k > slot then hideRing(ring) end
    end
    if slot == 0 then
        VIS.info = "no killer found"
    elseif not VIS.info:find("error", 1, true) then
        VIS.info = "drawing " .. slot .. " ring(s) via " .. VIS.mode
    end
end

-- menu (Wraith-UI) -------------------------------------------------------------------
local win, parryBind, modeDD
local FLAGS = {
    on = "vp_on", range = "vp_range", pred = "vp_pred", humanize = "vp_human", health = "vp_health",
    face = "vp_face", vault = "vp_vault", ping = "vp_ping", vis = "vp_vis",
}

local function buildMenu()
    local okLib, Library = pcall(function()
        local src = game:HttpGet(UI_URL)
        loadstring(src)()
        return _G.matchaui
    end)
    if not okLib or type(Library) ~= "table" then
        pcall(notify, "VD Auto Parry: UI failed to load (script still runs, use _G.__VDPARRY.set)", "Matcha", 5)
        return
    end

    local okWin, w = pcall(Library.CreateWindow, Library, {
        title = "VD Auto Parry", subtitle = "Matcha", size = { 680, 500 }, folder = "vd-auto-parry",
        -- let the game keep getting input (movement, camera) while you use the menu;
        -- only block it while a textbox / key bind / search box is actually taking keys
        captureInput = function()
            local w = win
            if not w then return false end
            if w.typing ~= nil or w.listening ~= nil then return true end
            local dd = w.openDrop
            return dd ~= nil and dd.isSearch ~= nil and dd:isSearch() == true
        end,
        onUnload = function() if _G.__VDPARRY and _G.__VDPARRY.unload then pcall(_G.__VDPARRY.unload) end end,
    })
    if not okWin or not w then
        pcall(notify, "VD Auto Parry: could not create the menu", "Matcha", 5)
        return
    end
    win = w

    local tab = win:AddTab("Auto Parry", "shield")
    local left = tab:AddLeftGroup("Auto Parry")
    local right = tab:AddRightGroup("Options")

    local tgl = left:AddToggle({
        text = "Enable Auto Parry", flag = FLAGS.on, default = false,
        callback = function(v) CFG.on = v end,
    })
    -- optional key on the toggle; key mode lives in the dropdown below
    parryBind = tgl:AddKeybind({ flag = "vp_key", default = "None", mode = "toggle", bindName = "Auto Parry" })

    modeDD = left:AddDropdown({
        text = "Key mode", flag = "vp_keymode", values = { "Toggle", "Hold", "Always" }, default = "Toggle", search = false,
        callback = function(v)
            if parryBind and type(v) == "string" then pcall(parryBind.SetMode, parryBind, string.lower(v)) end
        end,
    })
    left:AddSlider({
        text = "Range (studs)", flag = FLAGS.range, min = 3, max = 20, step = 0.5, default = 9.5,
        callback = function(v) CFG.range = v end,
    })
    left:AddSlider({
        text = "Killer prediction (ms)", flag = FLAGS.pred, min = 0, max = 500, step = 5, default = 250, suffix = " ms",
        callback = function(v) CFG.pred = v / 1000 end,
    })
    left:AddSlider({
        text = "Humanize (max ms)", flag = FLAGS.humanize, min = 0, max = 200, step = 1, default = 40, suffix = " ms",
        callback = function(v) CFG.humanize = v end,
    })
    left:AddSlider({
        text = "Min health % to parry", flag = FLAGS.health, min = 0, max = 100, step = 1, default = 50, suffix = "%",
        callback = function(v) CFG.health = v end,
    })

    right:AddToggle({ text = "Visualize parry", flag = FLAGS.vis, default = false, callback = function(v) CFG.vis = v end })
    right:AddToggle({ text = "Only when killer faces me", flag = FLAGS.face, default = true, callback = function(v) CFG.face = v end })
    right:AddToggle({ text = "Ignore killer vaults", flag = FLAGS.vault, default = true, callback = function(v) CFG.vault = v end })
    right:AddToggle({ text = "Compensate ping", flag = FLAGS.ping, default = true, callback = function(v) CFG.ping = v end })
    right:AddLabel({ text = "Click the key box on the Enable row to bind.\nEsc cancels, Backspace clears." })

    win:AddSettingsTab()
end

-- keep the dropdown in step if the mode is cycled by right-clicking the key box
local function syncModeDropdown()
    if not (parryBind and modeDD) then return end
    local m = parryBind:GetMode()
    if type(m) ~= "string" then return end
    local want = string.upper(string.sub(m, 1, 1)) .. string.sub(m, 2)
    if modeDD.value ~= want then pcall(modeDD.Set, modeDD, want, true) end
end

buildMenu()

-- main thread: parry step on its own cadence ------------------------------------------
task.spawn(function()
    local nextSync = 0
    while live() do
        local now = clock()
        if now >= nextSync then
            nextSync = now + 0.25
            syncModeDropdown()
        end
        local ok, wait = pcall(PP.step)
        if not ok then
            PP.state, PP.stateAt = "error: " .. tostring(wait), clock()
            wait = 0.5
        end
        task.wait(type(wait) == "number" and wait or 0.05)
    end
end)

-- visualizer: one Heartbeat callback, ~120 Hz cap, idle when Visualize is off ----------
local RunService = getService("RunService")
local lastDraw = 0
local function visFrame()
    if not live() then return end
    if not (CFG.vis and CFG.on) then
        if VIS.shown then
            VIS.shown = false
            pcall(PP.hideVis)
        end
        VIS.info = CFG.vis and "enable Auto Parry to draw" or "off"
        return
    end
    local now = clock()
    if now - lastDraw < 0.0083 then return end
    lastDraw = now
    VIS.shown = true
    local ok, err = pcall(PP.drawStep)
    if not ok then VIS.info = "error: " .. tostring(err) end
    VIS.n = VIS.n + 1
    if now - VIS.t0 >= 1 then
        VIS.fps, VIS.n, VIS.t0 = VIS.n, 0, now
    end
end
local hb
if RunService then
    local okC, c = pcall(function() return RunService.Heartbeat:Connect(visFrame) end)
    if okC then hb = c end
end
if not hb then  -- no Heartbeat: fall back to a per-frame loop
    task.spawn(function()
        while live() do
            visFrame()
            task.wait()
        end
    end)
end

-- unload ------------------------------------------------------------------------
_G.__VDPARRY = {
    unload = function()
        if not running then return end
        running = false
        if hb then pcall(function() hb:Disconnect() end) end
        pcall(PP.removeVis)
        if win then pcall(win.Destroy, win) end
        _G.__VDPARRY = nil
    end,
    status = function()
        return { state = PP.state, presses = PP.presses, lands = PP.lands, killers = nTargets(), gate = PP.gate.reason, vis = VIS.info .. " @ " .. VIS.fps .. " fps" }
    end,
    -- e.g. set("on", true), set("range", 10)
    set = function(key, value)
        local flag = FLAGS[key]
        if flag and win then
            pcall(win.SetValue, win, flag, value)
        elseif CFG[key] ~= nil then
            CFG[key] = value
        end
    end,
}

pcall(notify, "VD Auto Parry loaded", "Matcha", 3)

end -- start

if resolveCore() then
    start()
else
    -- right after attach the services can be nil; wait for them instead of failing
    task.spawn(function()
        local tries = 0
        while not resolveCore() and tries < 120 do
            tries = tries + 1
            task.wait(0.5)
        end
        if resolveCore() then start() end
    end)
end
