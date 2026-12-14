--[[
  VD Auto Parry  (Violence District, Matcha)  -  Matcha's built-in UI

  Trigger: the killer's AC_AllowedSpeed enters 20..40 (the swing; it appears a poll
  before the stab flag). Press: right click. No remote is ever fired.

  Decision at the swing:
    * range: the killer's position is projected forward by "Killer prediction" (+ half
      your ping when "Compensate ping" is on); it parries if the killer is inside
      "Range" either right now or at that predicted spot
    * facing: optionally only when the killer faces you
    * line of sight: two rays killer -> you (chest and head height) through
      Workspace:Raycast. Characters and non-collidable parts are ignored; window / glass
      parts count as walls. If both rays are blocked the parry does NOT fire
    * "Humanize" adds a random 0..N ms delay before the press

  Every keybind sits on its own toggle (Matcha's Keybind widget):
    Enable Auto Parry + key     Visualize parry + key
  Left-click a key box to bind, right-click to pick Toggle / Hold / Always / Click.
  With no key bound the toggle alone decides. Both are added to Matcha's hotkey overlay.

  Cost: nothing runs per frame except the optional visualizer. Killers are rescanned
  every 1-3 s, distances are cached (20 Hz near, 5 Hz far), the swing read only happens
  for a killer inside scan range while the parry is available, and the line-of-sight
  rays only run at a swing (cached for 40 ms).
]]

if _G.__VDPARRY and type(_G.__VDPARRY.unload) == "function" then pcall(_G.__VDPARRY.unload) end

local TOKEN = {}
_G.__VDPARRY_TOKEN = TOKEN

local clock = os.clock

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
    on = false, range = 9.5, pred = 0.25, humanize = 40, health = 50, cd = 0.45,
    los = true, losWindows = true, face = true, vault = true, chase = false, ping = true,
    vis = false, thick = 2, cols = false, notify = true, log = false,
}

-- widget ids (Matcha's UI.GetValue / UI.SetValue use these)
local ID = {
    on = "vp_on", onKb = "vp_on_kb", range = "vp_range", pred = "vp_pred", humanize = "vp_human",
    health = "vp_health", cd = "vp_cd", los = "vp_los", losWindows = "vp_losw", face = "vp_face",
    vault = "vp_vault", chase = "vp_chase", ping = "vp_ping",
    vis = "vp_vis", visKb = "vp_vis_kb", thick = "vp_thick", cols = "vp_cols", colA = "vp_cola", colB = "vp_colb",
    notify = "vp_notify", log = "vp_log",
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
    userId = function(p) return p.UserId end,
    canCollide = function(p) return p.CanCollide end,
    hitInstance = function(r) return r.Instance end,
    hitPos = function(r) return r.Position end,
    ray = function(w, o, d) return w:Raycast(o, d) end,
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
local function same(a, b)
    if a == nil or b == nil then return false end
    if a == b then return true end
    local x, y = addr(a), addr(b)
    return x ~= nil and x == y
end

-- state -----------------------------------------------------------------------
local PP = {
    state = "off", presses = 0, lands = 0, lastPress = -100,
    targets = {}, gate = { ok = false, reason = "starting", at = -1 },
    nextScan = 0, nextDist = 0, stateAt = 0,
    losInfo = "--", keyPaused = false,
    txt0 = "", txt1 = "", txt2 = "", txt3 = "", txt4 = "",
}

-- Attributes only a KILLER character carries (Stalking is out: survivors carry it).
local KILLER_ATTRS = { "TerrorRadius", "ChaseTargetUserId", "BloodLust", "MorphedKiller", "Butcher", "Beartraps" }
-- Attributes written by scripts on YOUR client only.
local SELF_ATTRS = { "ParrySpent", "ParryLands", "Parry", "RoundScriptsActive", "overridelookscript", "nogui" }
local ACTIONS = { "action", "isVaulting", "isSliding", "isDroppingPallet", "isRepairing", "isHealing", "isUnhooking", "isExiting" }
local VAULT = { "isVaulting", "IsVaulting", "Vaulting", "vaultending" }
local BLOCKED = { "Knocked", "IsHooked", "IsCarried", "IsDead", "Trapped" }
local WINDOW_WORDS = { "window", "glass" }
local SCAN_RANGE = 70

local function log(msg)
    if CFG.log then print("[VDParry] " .. msg) end
end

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

function PP.myUserId()
    if PP.uid == nil then PP.uid = try(IO.userId, lp) or false end
    return PP.uid or nil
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
    if now - PP.lastPress < CFG.cd then return false end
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
            log("parry landed")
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

-- line of sight ----------------------------------------------------------------------
local function windowish(inst)
    local cur = inst
    for _ = 1, 4 do
        if not cur then break end
        local n = string.lower(tostring(try(IO.name, cur) or ""))
        for i = 1, #WINDOW_WORDS do
            if n:find(WINDOW_WORDS[i], 1, true) then return true end
        end
        cur = try(IO.parent, cur)
    end
    return false
end

-- true = this hit blocks the killer's view of you, false = ignore it, nil = can't tell
function PP.classify(res, kChar, mChar)
    local inst = try(IO.hitInstance, res)
    if not inst then return nil end
    -- characters (the killer, you, other survivors) never block
    local cur = inst
    for _ = 1, 8 do
        if not cur then break end
        if same(cur, kChar) or same(cur, mChar) then return false end
        if try(IO.cls, cur) == "Model" and try(IO.findClass, cur, "Humanoid") then return false end
        cur = try(IO.parent, cur)
    end
    local nm = tostring(try(IO.name, inst) or "?")
    if CFG.losWindows and windowish(inst) then return true, nm end
    if try(IO.canCollide, inst) == false then return false end  -- triggers / decoration
    return true, nm
end

-- one ray; returns clear, blockerName
function PP.rayClear(from, to, kChar, mChar)
    local dir = to - from
    local dist = dir.Magnitude
    if dist < 4 then return true end
    local unit = dir / dist
    local origin = from + unit * 1.5       -- start past the killer's own body
    local remaining = dist - 2.5           -- and stop short of yours
    if remaining <= 0.5 then return true end
    for _ = 1, 10 do
        local ok, res = pcall(IO.ray, Workspace, origin, unit * remaining)
        if not ok then PP.losFault = "raycast error" return true end
        if not res then return true end
        local blocks, nm = PP.classify(res, kChar, mChar)
        if blocks == nil then PP.losFault = "raycast result unreadable" return true end
        if blocks then return false, nm end
        local hp = try(IO.hitPos, res)
        if not hp then return true end
        remaining = remaining - ((hp - origin).Magnitude + 0.05)
        if remaining <= 0.1 then return true end
        origin = hp + unit * 0.05
    end
    return true
end

-- killer can see you if either the chest-height or the head-height ray is clear.
-- Any raycast problem fails open (never blocks the parry). Cached for 40 ms.
function PP.hasLOS(t, kp, mp)
    local now = clock()
    if t.losAt and now - t.losAt < 0.04 then return t.losOk, t.losWhy end
    PP.losFault = nil
    local mChar = PP.myChar()
    local clear, why = PP.rayClear(kp, mp, t.char, mChar)
    if not clear then
        local up = Vector3.new(0, 1.5, 0)
        local c2, w2 = PP.rayClear(kp + up, mp + up, t.char, mChar)
        if c2 then clear, why = true, nil else why = why or w2 end
    end
    t.losAt, t.losOk, t.losWhy = now, clear, why
    PP.losInfo = PP.losFault or (clear and "clear" or ("blocked by " .. tostring(why or "?")))
    return clear, why
end

-- press after the humanize delay
function PP.fire(t, dist)
    local delay = 0
    if CFG.humanize > 0 then delay = math.random() * CFG.humanize / 1000 end
    local function go()
        if delay > 0 then
            task.wait(delay)
            if not live() then return end
        end
        if PP.press("windup") then
            if CFG.log then log(string.format("pressed (dist %.1f, delay %d ms, los %s)", dist, math.floor(delay * 1000), PP.losInfo)) end
        end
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
    if CFG.chase then
        -- skip killers that are chasing someone else (no chase target = still parry)
        local chase = attr(t.char, "ChaseTargetUserId")
        local me = PP.myUserId()
        if type(chase) == "number" and chase > 0 and me and chase ~= me then return end
    end
    -- exact distance at the moment of the swing, not the cached one
    local kp, mp = try(IO.pos, t.root), try(IO.pos, myRoot)
    if not kp or not mp then return end
    local d = (kp - mp).Magnitude
    local dp = (PP.predicted(t, kp) - mp).Magnitude
    if math.min(d, dp) > CFG.range then return end
    if CFG.face and not PP.facing(t.root, myRoot) then return end
    if CFG.los then
        local clear, why = PP.hasLOS(t, kp, mp)
        if not clear then
            PP.state, PP.stateAt = "no line of sight (" .. tostring(why or "?") .. ")", clock()
            return
        end
    end
    t.windupFired = true
    PP.fire(t, d)
end

-- returns how long to sleep before the next step
function PP.step()
    if not CFG.on then PP.state = "off" return 0.03 end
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
local DEF_COLD, DEF_HOT = Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 70, 70)
local CUS = { cold = DEF_COLD, hot = DEF_HOT, ver = 0 }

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

local function drawRing(proj, slot, c, r, hot, look, cold, hotc, ckey)
    local ring = DR.rings[slot]
    if not ring then
        ring = { lines = {}, vis = {}, ck = {}, th = {} }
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
    local key = ckey * 2 + (hot and 1 or 0)
    local thick = CFG.thick
    for i = 1, RING_N do
        local ln = ring.lines[i]
        if not ln then
            ln = mk("Line")
            if not ln then return end
            ring.lines[i] = ln
        end
        local a, b = PTS[i - 1], PTS[i]
        if SHOW[i] and a and b then
            local ok, err = pcall(setFT, ln, a, b)
            if not ok then VIS.info = "line error: " .. tostring(err) end
            if ring.ck[i] ~= key then
                pcall(setColor, ln, hot and hotc or cold)
                ring.ck[i] = key
            end
            if ring.th[i] ~= thick then
                pcall(setThick, ln, thick)
                ring.th[i] = thick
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
    local cold, hotc, ckey = DEF_COLD, DEF_HOT, 0
    if CFG.cols then cold, hotc, ckey = CUS.cold, CUS.hot, 1 + CUS.ver end
    local slot = 0
    for _, t in pairs(PP.targets) do
        local kp = t.root and try(IO.pos, t.root) or nil  -- fresh every frame, any distance
        if kp then
            local pk = PP.predicted(t, kp)
            local hot = math.min((kp - mp).Magnitude, (pk - mp).Magnitude) <= r
            local cf = try(IO.cframe, t.root)
            slot = slot + 1
            drawRing(proj, slot, kp, r, hot, cf and cf.LookVector, cold, hotc, ckey)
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

-- Matcha UI --------------------------------------------------------------------------
local M = _G.UI or UI
local TAB = "VD Auto Parry"
local KBW = {}  -- latest Keybind widget per id (the tab function re-runs every frame)

local function uiOk()
    return M ~= nil and type(M.GetValue) == "function"
end

local function uiGet(id)
    if not uiOk() then return nil end
    local ok, v = pcall(M.GetValue, id)
    if ok then return v end
    return nil
end

-- calls obj:name(...) only if it exists, never errors
local function opt(obj, name, ...)
    if obj == nil then return end
    local okF, f = pcall(function() return obj[name] end)
    if okF and type(f) == "function" then pcall(f, obj, ...) end
end

-- a toggle that owns a keybind is active when: the toggle is on AND (no key bound, the
-- mode is "always", or the keybind itself is currently active)
local function hotkeyActive(togId, kbId)
    local on = uiGet(togId)
    if on ~= true then return false, false end
    local kb = KBW[kbId]
    if kb == nil then return true, false end
    local okK, key = pcall(function() return kb:GetKey() end)
    local okN, nm = pcall(function() return kb:GetKeyName() end)
    local unbound = (okK and (key == nil or key == 0)) or (okN and nm == "none")
    if unbound then return true, false end
    local okT, ty = pcall(function() return kb:GetType() end)
    if okT and ty == "always" then return true, false end
    local active = uiGet(kbId) == true
    return active, not active
end

local function drawTab(tab)
    -- Auto Parry ------------------------------------------------------------
    local sec = tab:Section("Auto Parry", "Left")
    sec:Toggle(ID.on, "Enable Auto Parry", false)
    KBW[ID.onKb] = sec:Keybind(ID.onKb, 0, "toggle")
    opt(KBW[ID.onKb], "AddToHotkey", "Auto Parry", ID.on)
    opt(sec, "Tip", "Left-click the key to bind, right-click for Toggle / Hold / Always. No key = the toggle decides.")
    sec:SliderFloat(ID.range, "Range (studs)", 3, 20, 9.5, "%.1f")
    sec:SliderInt(ID.pred, "Killer prediction (ms)", 0, 500, 250)
    opt(sec, "Tip", "Projects the killer forward before the range check. Raise it if you parry late.")
    sec:SliderInt(ID.humanize, "Humanize (max ms)", 0, 200, 40)
    sec:SliderInt(ID.health, "Min health % to parry", 0, 100, 50)
    sec:SliderInt(ID.cd, "Press cooldown (ms)", 100, 1000, 450)
    sec:Toggle(ID.los, "Require line of sight", true)
    opt(sec, "Tip", "Skips swings when walls / windows block the killer's view of you.")
    sec:Toggle(ID.losWindows, "Windows block line of sight", true)
    sec:Toggle(ID.face, "Only when killer faces me", true)
    sec:Toggle(ID.vault, "Ignore killer vaults", true)
    sec:Toggle(ID.chase, "Only when killer isn't chasing someone else", false)
    sec:Toggle(ID.ping, "Compensate ping", true)

    -- Visuals ---------------------------------------------------------------
    local vs = tab:Section("Visuals", "Right")
    vs:Toggle(ID.vis, "Visualize parry", false)
    KBW[ID.visKb] = vs:Keybind(ID.visKb, 0, "toggle")
    opt(KBW[ID.visKb], "AddToHotkey", "Visualize parry", ID.vis)
    opt(vs, "Tip", "Circle on the ground around the killer = your parry range. Needs Auto Parry on.")
    vs:SliderInt(ID.thick, "Ring thickness", 1, 6, 2)
    vs:Toggle(ID.cols, "Custom ring colors", false)
    opt(vs, "ColorPicker2", ID.colA, { 1, 1, 1, 1 }, ID.colB, { 1, 0.27, 0.27, 1 }, function(c1, a1, c2, a2)
        CUS.cold, CUS.hot, CUS.ver = c1, c2, CUS.ver + 1
    end)
    opt(vs, "Tip", "Left color: killer out of reach. Right color: you are inside the zone.")

    -- Info & QoL ------------------------------------------------------------
    local qs = tab:Section("Info & QoL", "Right")
    opt(qs, "Text", PP.txt0)
    opt(qs, "Text", PP.txt1)
    opt(qs, "Text", PP.txt2)
    opt(qs, "Text", PP.txt3)
    opt(qs, "Text", PP.txt4)
    opt(qs, "Spacing")
    qs:Toggle(ID.notify, "Notify when a hotkey changes a toggle", true)
    qs:Toggle(ID.log, "Log parries to console", false)
    opt(qs, "Button", "Reset stats", function() PP.presses, PP.lands = 0, 0 end)
    opt(qs, "Button", "Unload script", function()
        task.spawn(function()
            task.wait(0.05)
            if _G.__VDPARRY and _G.__VDPARRY.unload then pcall(_G.__VDPARRY.unload) end
        end)
    end)
end

if M ~= nil and type(M.AddTab) == "function" then
    pcall(M.AddTab, TAB, function(tab)
        local ok, err = pcall(drawTab, tab)
        if not ok and PP.uiErr == nil then
            PP.uiErr = tostring(err)
            print("[VDParry] menu error: " .. PP.uiErr)
        end
    end)
else
    pcall(notify, "VD Auto Parry: Matcha UI not found (use _G.__VDPARRY.set)", "Matcha", 5)
end

-- menu values -> CFG, ~10 times a second (sliders and plain toggles)
local SYNC = {
    { "range" }, { "pred", 0.001 }, { "humanize" }, { "health" }, { "cd", 0.001 }, { "thick" },
    { "los" }, { "losWindows" }, { "face" }, { "vault" }, { "chase" }, { "ping" }, { "cols" }, { "notify" }, { "log" },
}
local function syncMenu()
    if not uiOk() then return end
    for i = 1, #SYNC do
        local e = SYNC[i]
        local v = uiGet(ID[e[1]])
        if type(v) == "number" then CFG[e[1]] = v * (e[2] or 1)
        elseif type(v) == "boolean" then CFG[e[1]] = v end
    end
end

-- hotkey-driven toggles: evaluated every loop so Hold mode reacts instantly
local lastOn, lastVis
local function updateHotkeys()
    if not uiOk() then return end
    local on, paused = hotkeyActive(ID.on, ID.onKb)
    local vis = hotkeyActive(ID.vis, ID.visKb)
    CFG.on, CFG.vis, PP.keyPaused = on, vis, paused
    if CFG.notify then
        if lastOn ~= nil and on ~= lastOn then pcall(notify, "Auto Parry " .. (on and "ON" or "OFF"), "VD Auto Parry", 2) end
        if lastVis ~= nil and vis ~= lastVis then pcall(notify, "Visualize parry " .. (vis and "ON" or "OFF"), "VD Auto Parry", 2) end
    end
    lastOn, lastVis = on, vis
end

-- the Info section text, rebuilt 4 times a second
local function buildStatus()
    PP.txt0 = "Auto Parry: " .. (CFG.on and "ON" or (PP.keyPaused and "OFF (press your key)" or "OFF"))
    PP.txt1 = "State: " .. tostring(PP.state)
    PP.txt2 = string.format("Pressed %d | Landed %d", PP.presses, PP.lands)
    local nearest
    if CFG.on then
        for _, t in pairs(PP.targets) do
            if t.dist and (not nearest or t.dist < nearest) then nearest = t.dist end
        end
    end
    PP.txt3 = "Killers: " .. nTargets() .. (nearest and string.format(" | nearest %.0f studs", nearest) or "")
    PP.txt4 = "Line of sight: " .. tostring(PP.losInfo)
end

-- main thread: hotkeys + menu sync + the parry step on its own cadence ------------------
task.spawn(function()
    local nextSync, nextStatus = 0, 0
    while live() do
        local now = clock()
        if now >= nextSync then
            nextSync = now + 0.1
            syncMenu()
        end
        updateHotkeys()
        if now >= nextStatus then
            nextStatus = now + 0.25
            buildStatus()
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
        if M ~= nil and type(M.RemoveTab) == "function" then pcall(M.RemoveTab, TAB) end
        _G.__VDPARRY = nil
    end,
    status = function()
        return {
            state = PP.state, presses = PP.presses, lands = PP.lands, killers = nTargets(), gate = PP.gate.reason,
            los = PP.losInfo, vis = VIS.info .. " @ " .. VIS.fps .. " fps",
        }
    end,
    -- e.g. set("on", true), set("range", 10), set("pred", 300)  (sliders use the menu's units)
    set = function(key, value)
        local id = ID[key]
        if id and uiOk() and type(M.SetValue) == "function" then
            pcall(M.SetValue, id, value)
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
