if game.GameId == 6739698191 then

local function Kaelis()

local generatorColor = Color3.fromRGB(157, 159, 255)
local palletColor = Color3.fromRGB(255, 140, 0)
local windowColor = Color3.fromRGB(204, 184, 184)
local completedColor = Color3.fromRGB(80, 220, 100)
local repairingColor = Color3.fromRGB(255, 220, 60)
local regressingColor = Color3.fromRGB(255, 60, 60)
local textSize = 14
local textFont = Drawing.Fonts and (Drawing.Fonts.SystemBold or Drawing.Fonts.System)
local bGeneratorESP = true
local bPalletESP = true
local bWindowESP = true
local bAutoSkillCheck = true
local bAutoParry = false
local bShowParryRange = true
local bDaggerTrajectory = false
local daggerColor = Color3.fromRGB(170, 120, 255)
local daggerEndColor = Color3.fromRGB(255, 80, 80)
local bTrapESP = true
local bZombieESP = true
local bAutoPallet = false
local bAutoCrouch = false
local bInfoHud = true
local bKickedColor = true
local bHighlightFill = true
local bHighlightOutline = true
local highlightDistance = 1000
local fillOpacity = .35
local trapColor = Color3.fromRGB(255, 70, 70)
local zombieColor = Color3.fromRGB(120, 255, 120)
local skillCheckAngle = 108
local outlineThickness = 1.5
local palletNearDistance = 150
local progressPollInterval = .5
local progressStateTime = 1.5
local palletSize = Vector3.new(6.0, 7.4, 1.3)
local generatorSize = Vector3.new(8.19, 5.24, 5.10)
local generatorFolders = {"Gens", "Generators", "newGenerators", "new Generators", "Generator"}
local palletFolders = {"Pallets", "pallets"}
local windowScanInterval = 2
local windowStableScans = 1
local minimumWindows = 3
local palletPollInterval = .125
local loopInterval = 1 / 60
local vault = {Enabled = false, Distance = 0, Angle = 180, Speed = 0}
local moonwalk = {Enabled = false, Mode = "Blatant", DefaultKey = 0x05}
local bPumpkinESP = false
local pumpkinColor = Color3.fromRGB(255, 165, 40)

local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local O, Offset
do
    local version = tostring(getrbxversion())
    local cached = _G.KaelisOffsets
    local reuse = cached ~= nil and cached.Version == version
    O = if reuse then cached.Offsets else {}
    _G.MatchaVDInfo = if reuse then cached.Info else {}
    local info = _G.MatchaVDInfo
    local offsetCacheFile = "AndrisMatchaVD/offsets.json"
    local manualOffsets = {
        -- Paste values here if the offsets site is down, e.g.
        -- Animator = {ActiveAnimations = 0x0},
    }

    local function Number(value)
        if type(value) == "table" then value = value.Offset or value.offset or value.Value or value.value end
        return tonumber(value)
    end

    local function FindKey(group, key)
        if group[key] ~= nil then return Number(group[key]) end
        local lower = string.lower(key)
        for name, value in group do
            if type(name) == "string" and string.lower(name) == lower then return Number(value) end
        end
        return nil
    end

    local function FindSection(section)
        if type(O[section]) == "table" then return O[section] end
        local lower = string.lower(section)
        for name, value in O do
            if type(name) == "string" and string.lower(name) == lower and type(value) == "table" then return value end
        end
        return nil
    end

    -- Offset("Section", "Key", "OtherKeyName", ...) looks in one section.
    -- A section of "*" searches every section for the key (only used for names that are unique).
    Offset = function(section, ...)
        for _, key in {...} do
            if section == "*" then
                for _, group in O do
                    if type(group) == "table" then
                        local value = FindKey(group, key)
                        if value then return value end
                    end
                end
            else
                local group = FindSection(section)
                local value = group and FindKey(group, key)
                if value then return value end
            end
        end
        return nil
    end

    if not reuse then
        local function DecodeOffsets(body)
            if type(body) ~= "string" then return nil end
            body = string.gsub(body, "^[%s\239\187\191]+", "")
            if string.sub(body, 1, 1) ~= "{" then return nil end
            local ok, decoded = pcall(HttpService.JSONDecode, HttpService, body)
            if not ok or type(decoded) ~= "table" then return nil end
            local offsets = decoded.Offsets or decoded.offsets or decoded
            if type(offsets) ~= "table" then return nil end
            if offsets.error or offsets.Error or decoded.error or decoded.Error then return nil end
            local sections = 0
            for _, value in offsets do
                if type(value) == "table" then sections += 1 end
            end
            if sections == 0 then return nil end
            return offsets, decoded.Version or decoded.version
        end

        local function FetchOffsets()
            local urls = {
                "https://offsets.imtheo.lol/" .. version .. "/offsets.json",
                "https://offsets.imtheo.lol/offsets.json",
            }
            for _, url in urls do
                local ok, body = pcall(httpget, url)
                local offsets, offsetsVersion
                if ok then offsets, offsetsVersion = DecodeOffsets(body) end
                if offsets then
                    if tostring(offsetsVersion or version) ~= version then info.Stale = true end
                    pcall(function()
                        if not isfolder("AndrisMatchaVD") then makefolder("AndrisMatchaVD") end
                        writefile(offsetCacheFile, HttpService:JSONEncode({Version = tostring(offsetsVersion or version), Offsets = offsets}))
                    end)
                    info.Web = true
                    return offsets
                end
            end
            if isfile(offsetCacheFile) then
                local ok, data = pcall(HttpService.JSONDecode, HttpService, readfile(offsetCacheFile))
                if ok and type(data) == "table" and type(data.Offsets) == "table" and DecodeOffsets(HttpService:JSONEncode(data)) then
                    info.Cache = true
                    if data.Version ~= version then info.Stale = true end
                    return data.Offsets
                end
            end
            return {}
        end

        local function Merge(source, overwrite)
            for section, values in source do
                if type(values) == "table" then
                    local target = O[section]
                    if type(target) ~= "table" then
                        target = {}
                        O[section] = target
                    end
                    for key, value in values do
                        if overwrite or target[key] == nil then target[key] = value end
                    end
                elseif overwrite or O[section] == nil then
                    O[section] = values
                end
            end
        end

        local function HasAll()
            return (Offset("Animator", "ActiveAnimations", "ActiveTracks", "PlayingAnimations") or Offset("*", "ActiveAnimations", "ActiveTracks"))
                and Offset("AnimationTrack", "Animation", "AnimationPtr")
                and (Offset("Misc", "AnimationId") or Offset("Animation", "AnimationId", "Id") or Offset("*", "AnimationId"))
                and Offset("Instance", "ChildrenStart", "Children") and Offset("Instance", "ChildrenEnd")
                and Offset("BasePart", "Primitive") and Offset("Primitive", "Position") and Offset("Primitive", "Rotation")
                and (Offset("Humanoid", "AutoRotate") or Offset("*", "AutoRotate"))
        end

        -- Offsets found by OffsetFinder for this exact Roblox version come first
        pcall(function()
            local file = "AndrisMatchaVD/found_offsets.json"
            if not isfile(file) then return end
            local data = HttpService:JSONDecode(readfile(file))
            if type(data) ~= "table" or type(data.Offsets) ~= "table" then return end
            if data.Version ~= version then
                info.OldFinder = true
                return
            end
            Merge(data.Offsets, true)
            info.Finder = true
        end)
        Merge(manualOffsets, true)
        -- the website is only asked when something is still missing
        if not HasAll() then Merge(FetchOffsets(), false) end
        _G.KaelisOffsets = {Version = version, Offsets = O, Info = info}
    end
end

local visibleOffset = 0x345
local activeAnimationsOffset = Offset("Animator", "ActiveAnimations", "ActiveTracks", "PlayingAnimations") or Offset("*", "ActiveAnimations", "ActiveTracks")
local trackAnimationOffset = Offset("AnimationTrack", "Animation", "AnimationPtr")
local animationIdOffset = Offset("Misc", "AnimationId") or Offset("Animation", "AnimationId", "Id") or Offset("*", "AnimationId")
local childrenStartOffset = Offset("Instance", "ChildrenStart", "Children")
local childrenEndOffset = Offset("Instance", "ChildrenEnd")
local nameOffset = Offset("Instance", "Name") or 0x68
local primitiveOffset = Offset("BasePart", "Primitive")
local primitivePositionOffset = Offset("Primitive", "Position")
local memoryReady = childrenStartOffset and childrenEndOffset and nameOffset and primitiveOffset and primitivePositionOffset and true or false

local Players = game:GetService("Players")
local attackAnimations = {
    ["129626174716003"] = {Name = "Slasher"},
    ["135002183282873"] = {Name = "Cure"},
    ["125430111937587"] = {Name = "Abysswalker"},
    ["104540716539347"] = {Name = "Killer special"},
    ["93902163029544"] = {Name = "Killer"},
    ["83333467665074"] = {Name = "Butcher"},
    ["105374834496520"] = {Name = "Masked bat"},
    ["115244153053858"] = {Name = "Masked knife"},
    ["117042998468241"] = {Name = "Stalker"},
    ["84926129581106"] = {Name = "Veil"},
    ["113255068724446"] = {Name = "Hidden"},
}
local attackDefaults = {Windup = 0, Linger = .8, Height = 7}
local parrySafety = .1
local localRadius = 1.5
local localHalfHeight = 2.5
local parryTuning = {Prediction = .1, Range = 6.9, HumanizeMs = 40, PastTime = .3, VaultMargin = 5}
parryTuning.KeyOn, parryTuning.WasDown = false, false
function parryTuning.Key()
    local window = moonwalk.Window
    local key = window and window:get("vd_parry_kb")
    return if key and key ~= 0 then key else nil
end
function parryTuning.Active()
    if parryTuning.Key() == nil then return true end
    if parryTuning.Hold then return parryTuning.WasDown end
    return parryTuning.KeyOn
end
function parryTuning.Poll()
    if moonwalk.Window and moonwalk.Window.Listening then return end
    local key = parryTuning.Key()
    local down = key ~= nil and isrbxactive() and iskeypressed(key) == true
    if down and not parryTuning.WasDown then parryTuning.KeyOn = not parryTuning.KeyOn end
    parryTuning.WasDown = down
end
local parryCooldown = 1
local parryRangeColor = Color3.fromRGB(255, 255, 255)
local parryAttackColor = Color3.fromRGB(255, 70, 70)
local parryCircleSegments = 36

local runId = tick()
_G.MatchaVDRunId = runId
if _G.MatchaVDConnection then _G.MatchaVDConnection:Disconnect() end
if _G.MatchaVDBlindRestore then _G.MatchaVDBlindRestore() end
for _, object in _G.MatchaVDDrawings or {} do
    if type(object) == "table" then (object.Square or object.Object):Remove() else object:Remove() end
end
local allDrawings = {}
_G.MatchaVDDrawings = allDrawings

local frame = {}
local windows = {}
local windowPaths = {Parents = {}}

local function Running()
    return _G.MatchaVDRunId == runId
end

local guard = {JobId = game.JobId}
guard.Addresses = {
    Workspace = workspace.Address,
    Players = Players.Address,
    RunService = RunService.Address,
    LocalPlayer = Players.LocalPlayer and Players.LocalPlayer.Address,
}

function guard.SameServer()
    local ok, jobId = pcall(function() return game.JobId end)
    return ok and jobId == guard.JobId
end

function guard.Problem()
    if game.JobId ~= guard.JobId then return "JobId changed" end
    local current = {
        Workspace = workspace,
        Players = game:GetService("Players"),
        RunService = game:GetService("RunService"),
    }
    current.LocalPlayer = current.Players and current.Players.LocalPlayer
    for name, start in guard.Addresses do
        local object = current[name]
        local address = object and object.Address
        if type(address) ~= "number" or address <= 0x10000 or address >= 0x7FFFFFFFFFFF then return name .. " can't be read" end
        if address ~= start then return name .. " was rebuilt" end
    end
    return nil
end

function guard.Unload(reason)
    _G.MatchaVDRunId = nil
    if _G.MatchaVDConnection then
        pcall(_G.MatchaVDConnection.Disconnect, _G.MatchaVDConnection)
        _G.MatchaVDConnection = nil
    end
    for _, object in allDrawings do
        if type(object) == "table" then (object.Square or object.Object):Remove() else object:Remove() end
    end
    _G.MatchaVDDrawings = nil
    keyrelease(0xA2)
    keyrelease(0x20)
    if _G.MatchaVDBlindRestore then _G.MatchaVDBlindRestore() end
    if moonwalk.Window then moonwalk.Window:destroy() end
    print("[Kaelis] " .. (if _G.KaelisSupervisor then "restarting" else "unloaded") .. ": " .. tostring(reason))
end

local function Valid(pointer)
    return pointer ~= nil and pointer > 0x10000 and pointer < 0x7FFFFFFFFFFF
end

local function NextSlot(now, phase)
    return (math.floor((now - phase) / .5) + 1) * .5 + phase
end

local scheduler = {Jobs = {}, Budget = .002, Tick = 1 / 60, Rotation = 0}

local function Sleep(seconds)
    local job = scheduler.Current
    if job and coroutine.running() == job.Thread then
        job.WakeAt = tick() + (seconds or 0)
        coroutine.yield()
    else
        task.wait(seconds)
    end
end

local function Yield()
    Sleep(0)
end

local function AddJob(name, critical, fn)
    local job = {Name = name, Critical = critical, Fn = fn, WakeAt = 0}
    job.Thread = coroutine.create(fn)
    table.insert(scheduler.Jobs, if critical then 1 else #scheduler.Jobs + 1, job)
end

local function ResumeJob(job, now)
    scheduler.Current = job
    job.WakeAt = math.huge
    local ok, err = coroutine.resume(job.Thread)
    scheduler.Current = nil
    if not ok then
        print("[Kaelis] " .. job.Name .. " failed, restarting in 1 s: " .. tostring(err))
        job.Thread, job.WakeAt = coroutine.create(job.Fn), now + 1
    elseif coroutine.status(job.Thread) == "dead" then
        job.Done = true
    end
end

task.spawn(function()
    local nextServiceCheck, failures = 0, 0
    while Running() do
        if not guard.SameServer() then
            guard.Unload("teleport detected (JobId changed)")
            return
        end
        if tick() >= nextServiceCheck then
            nextServiceCheck = tick() + .25
            local ok, problem = pcall(guard.Problem)
            if not ok then problem = "service check failed: " .. tostring(problem) end
            if problem then
                failures += 1
                if failures >= 3 then
                    guard.Unload(problem)
                    return
                end
            else
                failures = 0
            end
        end
        local started = os.clock()
        local now = tick() + scheduler.Tick / 2
        local jobs = scheduler.Jobs
        local count = #jobs
        scheduler.Rotation += 1
        for _, job in jobs do
            if job.Critical and not job.Done and now >= job.WakeAt then ResumeJob(job, now) end
        end
        for i = 1, count do
            local job = jobs[(i + scheduler.Rotation) % count + 1]
            if not job.Critical and not job.Done and now >= job.WakeAt then
                if os.clock() - started > scheduler.Budget then break end
                ResumeJob(job, now)
            end
        end
        task.wait(scheduler.Tick)
    end
end)

local blockReads = false
do
    local ok, result = pcall(memory_read, "buffer", workspace.Address, 16)
    if ok and type(result) == "string" then result = buffer.fromstring(result) end
    if ok and type(result) == "buffer" and buffer.len(result) >= 16 then
        local low, high = buffer.readu32(result, 0), buffer.readu32(result, 4)
        blockReads = low + high * 4294967296 == memory_read("uintptr_t", workspace.Address)
    end
end

local function ReadBlock(address, size)
    if not blockReads then return nil end
    local result = memory_read("buffer", address, size)
    if type(result) == "string" then result = buffer.fromstring(result) end
    return if type(result) == "buffer" and buffer.len(result) >= size then result else nil
end

local function BlockU64(block, offset)
    return buffer.readu32(block, offset) + buffer.readu32(block, offset + 4) * 4294967296
end

local parry = {History = {}, LastParry = 0, NextRefresh = 0, AnimationIds = {}, CrouchAnimations = {
    ["100014992013740"] = {Name = "Abysswalker lunge", Duration = 1.1, Range = 30},
}, RenderHistory = {}, KillerRenderHistory = {}}
parry.Dot = Drawing.new("Circle")
parry.Dot.Filled = true
parry.Dot.Radius = 4
parry.Dot.NumSides = 16
parry.Dot.Transparency = 1
parry.Dot.Visible = false
allDrawings[#allDrawings + 1] = parry.Dot
local world ={NextRefresh = 0, NextKillerType = 0, KillerType = "", VeilAim = {Enabled = false, Fov = 30, Speed = 1, XSize = 7, XColor = Color3.fromRGB(255, 60, 60)}}

local function ReadStdString(address)
    local size = memory_read("uintptr_t", address + 0x10)
    local capacity = memory_read("uintptr_t", address + 0x18)
    if not size or not capacity or size <= 0 or size > 256 or capacity < size then return "" end
    local text = if capacity >= 16 then memory_read("uintptr_t", address) else address
    local raw = if Valid(text) then memory_read("string", text) else nil
    return if type(raw) == "string" then string.sub(raw, 1, size) else ""
end

local function MemoryChildren(address)
    local list = memory_read("uintptr_t", address + childrenStartOffset)
    if not Valid(list) then return nil end
    local first = memory_read("uintptr_t", list)
    local last = memory_read("uintptr_t", list + childrenEndOffset)
    if not Valid(first) or not last or last < first or last - first > 0x10 * 10000 then return nil end
    local result = {}
    local block = last > first and ReadBlock(first, last - first)
    if block then
        for offset = 0, last - first - 0x10, 0x10 do
            local child = BlockU64(block, offset)
            if Valid(child) then result[#result + 1] = child end
        end
        return result
    end
    for entry = first, last - 0x10, 0x10 do
        local child = memory_read("uintptr_t", entry)
        if Valid(child) then result[#result + 1] = child end
    end
    return result
end

local function MemoryName(address)
    local pointer = memory_read("uintptr_t", address + nameOffset)
    return if Valid(pointer) then ReadStdString(pointer) else ""
end

if memoryReady then
    local samples = workspace:GetChildren()
    local function NameOffsetWorks(offset)
        if #samples == 0 then return false end
        for i = 1, math.min(#samples, 5) do
            local pointer = memory_read("uintptr_t", samples[i].Address + offset)
            if not Valid(pointer) or ReadStdString(pointer) ~= samples[i].Name then return false end
        end
        return true
    end
    if not NameOffsetWorks(nameOffset) then
        print(string.format("[Kaelis] Instance.Name offset 0x%X is wrong, memory scans off (update nameOffset)", nameOffset))
        memoryReady = false
    end
end

local function MemoryChildNames(address)
    local names = {}
    for _, child in MemoryChildren(address) or {} do
        names[MemoryName(child)] = child
    end
    return names
end

local function MemoryPosition(partAddress)
    local primitive = memory_read("uintptr_t", partAddress + primitiveOffset)
    if not Valid(primitive) then return nil end
    local base = primitive + primitivePositionOffset
    local x, y, z
    local block = ReadBlock(base, 12)
    if block then
        x, y, z = buffer.readf32(block, 0), buffer.readf32(block, 4), buffer.readf32(block, 8)
    else
        x, y, z = memory_read("float", base), memory_read("float", base + 4), memory_read("float", base + 8)
    end
    if not x or not y or not z or x ~= x or y ~= y or z ~= z or math.abs(x) > 1e6 or math.abs(y) > 1e6 or math.abs(z) > 1e6 then return nil end
    return Vector3.new(x, y, z)
end

local function ReadAttribute(instance, name)
    return instance and instance:GetAttribute(name)
end

local function Finish(pose)
    local half = pose.Size / 2
    local right, up, look = pose.Right * half.X, pose.Up * half.Y, pose.Look * half.Z
    local corners = table.create(24)
    for corner = 0, 7 do
        local point = pose.Position
            + right * (if corner % 2 == 0 then 1 else -1)
            + up * (if math.floor(corner / 2) % 2 == 0 then 1 else -1)
            + look * (if corner >= 4 then 1 else -1)
        corners[corner * 3 + 1], corners[corner * 3 + 2], corners[corner * 3 + 3] = point.X, point.Y, point.Z
    end
    pose.Corners = corners
    pose.Radius = half.Magnitude
    pose.CX, pose.CY, pose.CZ = pose.Position.X, pose.Position.Y, pose.Position.Z
    return pose
end

local function PartPose(part, fixedSize)
    if not part then return nil end
    local cframe = part.CFrame
    local size = fixedSize or part.Size
    if not cframe or not size or size.X <= 0 or size.Y <= 0 or size.Z <= 0 then return nil end
    return Finish({Position = cframe.Position, Size = size, Right = cframe.RightVector, Up = cframe.UpVector, Look = cframe.LookVector})
end

local function ReadGenerator(generator)
    local pose = PartPose(generator:FindFirstChild("GeneratorBody"), generatorSize)
    return pose and {Pose = pose, Model = generator, Text = "", NextPoll = tick() + math.random() * progressPollInterval, RisingUntil = 0, FallingUntil = 0}
end

local function ReadPallet(pallet)
    local intact = pallet:FindFirstChild("Intact")
    local broken = pallet:FindFirstChild("Broken")
    local part = intact and intact:FindFirstChild("Pallet")
    local brokenPart = broken and broken:FindFirstChild("Pallet_Broken")
    local pose = part and brokenPart and PartPose(part, palletSize)
    if not pose then return nil end
    return {Part = part, BrokenPart = brokenPart, IntactPose = pose, Pose = pose, Hitbox = PartPose(pallet:FindFirstChild("hitbox")), Dropped = false, Pending = 0, NextPoll = 0}
end

local trackers = {
    Generators = {Names = generatorFolders, Child = "Generator", Read = ReadGenerator, Entries = {}, Extra = "Tiles"},
    Pallets = {Names = palletFolders, Child = "Newpallet", Read = ReadPallet, Entries = {}},
}

local function ResetTracker(tracker)
    tracker.Folder, tracker.Parent, tracker.Name, tracker.Address = nil, nil, nil, nil
    tracker.Entries, tracker.Complete, tracker.NextSearch = {}, false, 0
end

local function FindFolder(map, tracker)
    local resources = map:FindFirstChild("resources")
    for _, parent in {map, resources} do
        for _, name in tracker.Names do
            Yield()
            if not Running() then return end
            local found = parent:FindFirstChild(name)
            if found and found:FindFirstChild(tracker.Child) then
                tracker.Folder, tracker.Parent, tracker.Name, tracker.Address, tracker.Map = found, parent, name, found.Address, map
                return
            end
        end
    end
end

local function ReadEntries(tracker)
    local complete = true
    local found = {}
    local children = tracker.Folder:GetChildren()
    local tiles = tracker.Extra and tracker.Map and tracker.Map:FindFirstChild(tracker.Extra)
    if tiles then
        for _, tile in tiles:GetChildren() do
            Yield()
            for _, child in tile:GetChildren() do
                if child.Name == tracker.Child then children[#children + 1] = child end
            end
        end
    end
    local main = tracker.Extra and tracker.Map and tracker.Map:FindFirstChild("main")
    if main and main ~= tracker.Folder then
        Yield()
        for _, child in main:GetChildren() do
            if child.Name == tracker.Child then children[#children + 1] = child end
        end
    end
    for index, child in children do
        if index % 16 == 0 then Yield() end
        local address = child.Address
        local entry = tracker.Entries[address] or tracker.Read(child)
        if entry then
            found[address] = entry
        else
            complete = false
        end
    end
    tracker.Entries, tracker.Complete = found, complete
end

local function UpdateTracker(tracker, map, now)
    if not tracker.Folder then
        if map and now >= tracker.NextSearch then
            FindFolder(map, tracker)
            if tracker.Folder then
                tracker.Entries = {}
                ReadEntries(tracker)
                tracker.NextCheck = tick() + 5
            else
                tracker.NextSearch = tick() + 2
            end
        end
    elseif now >= tracker.NextCheck then
        tracker.NextCheck = now + (if tracker.Complete then 10 else 5)
        local current = tracker.Parent:FindFirstChild(tracker.Name)
        if not current or current.Address ~= tracker.Address then
            ResetTracker(tracker)
        elseif not tracker.Complete then
            ReadEntries(tracker)
        end
    end
end

local function IsNear(pose)
    local dx, dy, dz = pose.CX - frame.PX, pose.CY - frame.PY, pose.CZ - frame.PZ
    return dx * dx + dy * dy + dz * dz < palletNearDistance * palletNearDistance
end

local function UpdateGenerators(now)
    for _, entry in trackers.Generators.Entries do
        if not entry.Completed and now >= entry.NextPoll then
            entry.NextPoll = now + progressPollInterval
            local progress = tonumber(ReadAttribute(entry.Model, "RepairProgress"))
            if progress then
                local regressing = ReadAttribute(entry.Model, "Regressing")
                if progress < 100 and (regressing == true or regressing == "true") then
                    entry.FallingUntil = now + progressStateTime
                end
                local last = entry.Progress
                if last and progress > last + .01 then
                    entry.RisingUntil = now + progressStateTime
                elseif last and progress < last - .01 then
                    entry.FallingUntil = now + progressStateTime
                end
                entry.Progress = progress
                entry.Text = string.format("%d%%", math.floor(progress))
                if progress >= 100 then
                    entry.Completed, entry.Text, entry.State = true, "100%", "Done"
                elseif now < entry.FallingUntil then
                    entry.State = "Falling"
                elseif now < entry.RisingUntil then
                    entry.State = "Rising"
                else
                    entry.State = nil
                end
            end
        end
    end
end

local function GeneratorColor(entry)
    local state = entry.State
    if state == "Done" then return completedColor end
    if state == "Falling" and bKickedColor then return regressingColor end
    if state == "Rising" then return repairingColor end
    return generatorColor
end

local function UpdatePallets(now)
    if not frame.Ready then return end
    for _, entry in trackers.Pallets.Entries do
        if not entry.Hidden and now >= entry.NextPoll then
            entry.NextPoll = now + (if IsNear(entry.IntactPose) then palletPollInterval else 1)
            local transparency = entry.Part.Transparency
            local canCollide = entry.Part.CanCollide
            if transparency == nil or transparency > .99 then
                entry.Hidden = true
            elseif canCollide ~= nil then
                local dropped = not canCollide
                if dropped == entry.Dropped then
                    entry.Pending = 0
                else
                    entry.Pending += 1
                    if entry.Pending >= 2 then
                        entry.Dropped, entry.Pending = dropped, 0
                        if dropped then
                            entry.BrokenPose = entry.BrokenPose or PartPose(entry.BrokenPart, palletSize)
                            entry.Pose = entry.BrokenPose or entry.IntactPose
                        else
                            entry.Pose = entry.IntactPose
                        end
                    end
                end
            end
        end
    end
end

local function ScanWindows(map)
    local descendants = map:GetDescendants()
    local found = table.clone(windows)
    for index, object in descendants do
        if index % 500 == 0 then
            Yield()
            if not Running() then return end
        end
        if object.Name == "Window" then
            local address = object.Address
            local pose = windows[address]
            if not pose then
                local bottom = object:FindFirstChild("Bottom")
                pose = bottom and PartPose(bottom)
                if pose then
                    local names, node = {}, object.Parent
                    while node and node.Address ~= map.Address do
                        table.insert(names, 1, node.Name)
                        node = node.Parent
                    end
                    windowPaths.Parents[address] = if node then names else nil
                end
            end
            if pose then found[address] = pose end
        end
    end
    windows = found
    local count = 0
    for _ in found do count += 1 end
    return count
end

local function SaveWindowPaths()
    local unique, paths = {}, {}
    for address in windows do
        local names = windowPaths.Parents[address]
        if not names then return end
        local key = table.concat(names, "/")
        if not unique[key] then
            unique[key] = true
            paths[#paths + 1] = names
        end
    end
    local count = 0
    for _ in windows do count += 1 end
    windowPaths.Saved = {Paths = paths, Count = count}
end

local function RestoreWindows(map)
    local saved = windowPaths.Saved
    if not saved then return false end
    local children = {}
    local function Children(node)
        local address = node.Address
        local list = children[address]
        if not list then
            list = node:GetChildren()
            children[address] = list
        end
        return list
    end
    local found, parents = {}, {}
    for _, names in saved.Paths do
        local nodes = {map}
        for _, name in names do
            local nextNodes = {}
            for _, node in nodes do
                for _, child in Children(node) do
                    if child.Name == name then nextNodes[#nextNodes + 1] = child end
                end
            end
            nodes = nextNodes
        end
        for _, node in nodes do
            for _, child in Children(node) do
                if child.Name == "Window" then
                    local address = child.Address
                    if not found[address] then
                        local bottom = child:FindFirstChild("Bottom")
                        local pose = bottom and PartPose(bottom)
                        if pose then
                            found[address] = pose
                            parents[address] = names
                        end
                    end
                end
            end
        end
        Yield()
        if not Running() then return false end
    end
    local count = 0
    for _ in found do count += 1 end
    if count ~= saved.Count then return false end
    windows = found
    windowPaths.Parents = parents
    return true
end

-- Compares our own projection with WorldToScreen on three points. If they agree to within 1.5 px,
-- everything is projected with plain math (no API call per corner); otherwise the old path is used.
function frame.Calibrate()
    local focal, halfWidth, halfHeight = frame.Focal, frame.HalfWidth, frame.HalfHeight
    local own, real = {}, {}
    for i, probe in {{10, 5}, {-10, -5}, {3, -4}} do
        local side, rise = probe[1], probe[2]
        local screen, visible = WorldToScreen(Vector3.new(
            frame.PX + frame.LX * 30 + frame.RX * side + frame.UX * rise,
            frame.PY + frame.LY * 30 + frame.RY * side + frame.UY * rise,
            frame.PZ + frame.LZ * 30 + frame.RZ * side + frame.UZ * rise))
        if not visible then return false end
        own[i] = {halfWidth + side * focal / 30, halfHeight - rise * focal / 30}
        real[i] = {screen.X, screen.Y}
    end
    local dx, dy = own[1][1] - own[2][1], own[1][2] - own[2][2]
    if math.abs(dx) < 1 or math.abs(dy) < 1 then return false end
    local ax, ay = (real[1][1] - real[2][1]) / dx, (real[1][2] - real[2][2]) / dy
    if ax < .5 or ax > 2 or ay < .5 or ay > 2 then return false end
    local bx, by = real[1][1] - ax * own[1][1], real[1][2] - ay * own[1][2]
    if math.abs(ax * own[3][1] + bx - real[3][1]) > 1.5 or math.abs(ay * own[3][2] + by - real[3][2]) > 1.5 then return false end
    frame.AX, frame.BX, frame.AY, frame.BY = ax, bx, ay, by
    return true
end

local function UpdateCamera(now)
    local camera = workspace.CurrentCamera
    if not camera then
        frame.Ready = false
        return
    end
    local cframe = camera.CFrame
    local position, look, right, up = cframe.Position, cframe.LookVector, cframe.RightVector, cframe.UpVector
    local px, py, pz = position.X, position.Y, position.Z
    if px ~= px or py ~= py or pz ~= pz or math.abs(px) > 1e6 or math.abs(py) > 1e6 or math.abs(pz) > 1e6 or math.abs(look.Magnitude - 1) > .01 then
        frame.Ready = false
        return
    end
    frame.PX, frame.PY, frame.PZ = position.X, position.Y, position.Z
    frame.LX, frame.LY, frame.LZ = look.X, look.Y, look.Z
    frame.RX, frame.RY, frame.RZ = right.X, right.Y, right.Z
    frame.UX, frame.UY, frame.UZ = up.X, up.Y, up.Z
    if not frame.NextLens or now >= frame.NextLens then
        frame.NextLens = now + .25
        local viewport = camera.ViewportSize
        frame.HalfWidth, frame.HalfHeight = viewport.X / 2, viewport.Y / 2
    end
    if not frame.NextFov or now >= frame.NextFov then
        frame.NextFov = now + .05
        local fov = camera.FieldOfView
        frame.Focal = if fov and fov > 1 and fov < 179 then frame.HalfHeight / math.tan(math.rad(fov) / 2) else nil
    end
    local focal = frame.Focal
    frame.Ready = focal ~= nil and focal == focal and focal > 0 and focal < 1e5 and frame.HalfWidth >= 1 and frame.HalfHeight >= 1
    if frame.Ready and (not frame.NextCal or now >= frame.NextCal) then
        frame.NextCal = now + .5
        frame.Fast = frame.Calibrate()
    end
end

local lines = {}
local usedLines, wantedLines = 0, 0

local function GrowLines()
    for _ = 1, 20 do
        if #lines >= wantedLines then return end
        local object = Drawing.new("Line")
        object.Thickness = outlineThickness
        object.Transparency = 1
        object.Visible = false
        allDrawings[#allDrawings + 1] = object
        lines[#lines + 1] = {Object = object, Visible = false}
    end
end

local function DrawLine(x1, y1, x2, y2, color)
    usedLines += 1
    local entry = lines[usedLines]
    if not entry then return end
    if entry.X1 ~= x1 or entry.Y1 ~= y1 then
        entry.X1, entry.Y1 = x1, y1
        entry.Object.From = Vector2.new(x1, y1)
    end
    if entry.X2 ~= x2 or entry.Y2 ~= y2 then
        entry.X2, entry.Y2 = x2, y2
        entry.Object.To = Vector2.new(x2, y2)
    end
    if entry.Color ~= color then
        entry.Color = color
        entry.Object.Color = color
    end
    if not entry.Visible then
        entry.Visible = true
        entry.Object.Visible = true
    end
end

local texts = {}
local usedTexts, wantedTexts = 0, 0

local function GrowTexts()
    for _ = 1, 2 do
        if #texts >= wantedTexts then return end
        local object = Drawing.new("Text")
        if textFont then object.Font = textFont end
        object.Size = textSize
        object.Center = true
        object.Outline = true
        object.Visible = false
        allDrawings[#allDrawings + 1] = object
        texts[#texts + 1] = {Object = object, Visible = false}
    end
end

local function DrawText(x, y, text, color)
    usedTexts += 1
    local entry = texts[usedTexts]
    if not entry then return end
    if entry.X ~= x or entry.Y ~= y then
        entry.X, entry.Y = x, y
        entry.Object.Position = Vector2.new(x, y)
    end
    if entry.Text ~= text then
        entry.Text = text
        entry.Object.Text = text
    end
    if entry.Color ~= color then
        entry.Color = color
        entry.Object.Color = color
    end
    if not entry.Visible then
        entry.Visible = true
        entry.Object.Visible = true
    end
end

local triangles = {}
local usedTriangles, wantedTriangles = 0, 0

local function GrowTriangles()
    for _ = 1, 8 do
        if #triangles >= wantedTriangles then return end
        local object = Drawing.new("Triangle")
        object.Filled = true
        object.Transparency = fillOpacity
        object.Visible = false
        allDrawings[#allDrawings + 1] = object
        triangles[#triangles + 1] = {Object = object, Visible = false}
    end
end

local function DrawTriangle(x1, y1, x2, y2, x3, y3, color)
    usedTriangles += 1
    local entry = triangles[usedTriangles]
    if not entry then return end
    if entry.X1 ~= x1 or entry.Y1 ~= y1 then
        entry.X1, entry.Y1 = x1, y1
        entry.Object.PointA = Vector2.new(x1, y1)
    end
    if entry.X2 ~= x2 or entry.Y2 ~= y2 then
        entry.X2, entry.Y2 = x2, y2
        entry.Object.PointB = Vector2.new(x2, y2)
    end
    if entry.X3 ~= x3 or entry.Y3 ~= y3 then
        entry.X3, entry.Y3 = x3, y3
        entry.Object.PointC = Vector2.new(x3, y3)
    end
    if entry.Color ~= color then
        entry.Color = color
        entry.Object.Color = color
    end
    if not entry.Visible then
        entry.Visible = true
        entry.Object.Visible = true
    end
end

local screenX, screenY = table.create(12), table.create(12)
local order, hull = table.create(12), table.create(24)
local corner = {
    Side = table.create(8), Rise = table.create(8), Depth = table.create(8), Near = .2,
    Edges = {1, 2, 3, 4, 5, 6, 7, 8, 1, 3, 2, 4, 5, 7, 6, 8, 1, 5, 2, 6, 3, 7, 4, 8},
}

local function Cross(o, a, b)
    return (screenX[a] - screenX[o]) * (screenY[b] - screenY[o]) - (screenY[a] - screenY[o]) * (screenX[b] - screenX[o])
end

local function Before(a, b)
    return screenX[a] < screenX[b] or (screenX[a] == screenX[b] and screenY[a] < screenY[b])
end

local function Highlight(pose, color, anyDistance)
    if not bHighlightFill and not bHighlightOutline then return end
    local px, py, pz = frame.PX, frame.PY, frame.PZ
    local lx, ly, lz = frame.LX, frame.LY, frame.LZ
    local rx, ry, rz = frame.RX, frame.RY, frame.RZ
    local ux, uy, uz = frame.UX, frame.UY, frame.UZ
    local ox, oy, oz = pose.CX - px, pose.CY - py, pose.CZ - pz
    if not anyDistance and ox * ox + oy * oy + oz * oz > highlightDistance * highlightDistance then return end
    if ox * lx + oy * ly + oz * lz + pose.Radius < .2 then return end -- completely behind the camera

    local corners = pose.Corners
    local halfWidth, halfHeight, focal = frame.HalfWidth, frame.HalfHeight, frame.Focal
    local sides, rises, depths, near = corner.Side, corner.Rise, corner.Depth, corner.Near
    local points, behind = 0, false
    local fast, ax, bx, ay, by = frame.Fast, 1, 0, 1, 0
    if fast then ax, bx, ay, by = frame.AX, frame.BX, frame.AY, frame.BY end
    for i = 1, 8 do
        local base = i * 3 - 2
        local wx, wy, wz = corners[base], corners[base + 1], corners[base + 2]
        local x, y, z = wx - px, wy - py, wz - pz
        local depth = x * lx + y * ly + z * lz
        local side, rise = x * rx + y * ry + z * rz, x * ux + y * uy + z * uz
        sides[i], rises[i], depths[i] = side, rise, depth
        if depth >= near then
            points += 1
            local scale = focal / depth
            local sx, sy = halfWidth + side * scale, halfHeight - rise * scale
            if fast then
                screenX[points], screenY[points] = sx * ax + bx, sy * ay + by
            else
                local screen, visible = WorldToScreen(Vector3.new(wx, wy, wz))
                if visible then
                    screenX[points], screenY[points] = screen.X, screen.Y
                else
                    screenX[points], screenY[points] = sx, sy
                end
            end
        else
            behind = true
        end
    end
    if points == 0 then return end
    if behind then
        local size = pose.Size
        local offset = Vector3.new(-ox, -oy, -oz)
        if math.abs(offset:Dot(pose.Right)) < size.X / 2 and math.abs(offset:Dot(pose.Up)) < size.Y / 2 and math.abs(offset:Dot(pose.Look)) < size.Z / 2 then return end
        local scale = focal / near
        local edges = corner.Edges
        for edge = 1, 24, 2 do
            local a, b = edges[edge], edges[edge + 1]
            local depthA, depthB = depths[a], depths[b]
            if (depthA >= near) ~= (depthB >= near) then
                local t = (near - depthA) / (depthB - depthA)
                points += 1
                screenX[points] = (halfWidth + (sides[a] + (sides[b] - sides[a]) * t) * scale) * ax + bx
                screenY[points] = (halfHeight - (rises[a] + (rises[b] - rises[a]) * t) * scale) * ay + by
            end
        end
    end
    if points < 3 then return end
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    for i = 1, points do
        local sx, sy = screenX[i], screenY[i]
        if sx < minX then minX = sx end
        if sx > maxX then maxX = sx end
        if sy < minY then minY = sy end
        if sy > maxY then maxY = sy end
        order[i] = i
    end
    if maxX < 0 or maxY < 0 or minX > halfWidth * 2 or minY > halfHeight * 2 then return end

    for i = 2, points do
        local value = order[i]
        local j = i - 1
        while j >= 1 and Before(value, order[j]) do
            order[j + 1] = order[j]
            j -= 1
        end
        order[j + 1] = value
    end
    local count = 0
    for i = 1, points do
        local point = order[i]
        while count >= 2 and Cross(hull[count - 1], hull[count], point) <= 0 do count -= 1 end
        count += 1
        hull[count] = point
    end
    local lower = count + 1
    for i = points - 1, 1, -1 do
        local point = order[i]
        while count >= lower and Cross(hull[count - 1], hull[count], point) <= 0 do count -= 1 end
        count += 1
        hull[count] = point
    end
    count -= 1
    if count < 3 then return end
    if bHighlightFill then
        local first = hull[1]
        for i = 2, count - 1 do
            local b, c = hull[i], hull[i + 1]
            DrawTriangle(screenX[first], screenY[first], screenX[b], screenY[b], screenX[c], screenY[c], color)
        end
    end
    if bHighlightOutline then
        for i = 1, count do
            local a, b = hull[i], hull[i % count + 1]
            DrawLine(screenX[a], screenY[a], screenX[b], screenY[b], color)
        end
    end
end

local function Project(wx, wy, wz, minDepth)
    local x, y, z = wx - frame.PX, wy - frame.PY, wz - frame.PZ
    local depth = x * frame.LX + y * frame.LY + z * frame.LZ
    if depth < (minDepth or .1) then return nil end
    local scale = frame.Focal / depth
    if frame.Fast then
        return (frame.HalfWidth + (x * frame.RX + y * frame.RY + z * frame.RZ) * scale) * frame.AX + frame.BX, (frame.HalfHeight - (x * frame.UX + y * frame.UY + z * frame.UZ) * scale) * frame.AY + frame.BY
    end
    local screen, visible = WorldToScreen(Vector3.new(wx, wy, wz))
    if visible then return screen.X, screen.Y end
    return frame.HalfWidth + (x * frame.RX + y * frame.RY + z * frame.RZ) * scale, frame.HalfHeight - (x * frame.UX + y * frame.UY + z * frame.UZ) * scale
end

local function DrawLabel(pose, text, color)
    local x, y = Project(pose.CX, pose.CY, pose.CZ)
    if x and x >= 0 and y >= 0 and x <= frame.HalfWidth * 2 and y <= frame.HalfHeight * 2 then DrawText(x, y, text, color) end
end

local function TeamName(player)
    local team = player.Team
    return team and team.Name
end

local function RefreshParry()
    local player = Players.LocalPlayer
    parry.Team = TeamName(player)
    local character = player.Character
    parry.LocalRoot = character and character:FindFirstChild("HumanoidRootPart")
    parry.HasDagger = parry.LocalRoot ~= nil and (character:FindFirstChild("Parrying Dagger") ~= nil or ReadAttribute(player, "EquippedItem") == "Parrying Dagger")
    local killer
    for _, other in Players:GetPlayers() do
        Yield()
        if other ~= player and TeamName(other) == "Killer" then
            local killerCharacter = other.Character
            local humanoid = killerCharacter and killerCharacter:FindFirstChild("Humanoid")
            local animator = humanoid and humanoid:FindFirstChild("Animator")
            local root = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
            if animator and root then killer = {Animator = animator.Address, Root = root, Character = killerCharacter} end
            break
        end
    end
    local old = parry.Killer
    if killer and old and killer.Animator == old.Animator then
        killer.Tracks = old.Tracks
        killer.SwingFired = old.SwingFired
    else
        parry.Attack = nil
    end
    parry.Killer = killer
end

local function ReadAnimationId(animation)
    local id = parry.AnimationIds[animation]
    if id then return id end
    id = string.match(ReadStdString(animation + animationIdOffset), "%d+") or ""
    parry.AnimationIds[animation] = id
    return id
end

local function StartAttack(config, now)
    local attack = parry.Attack
    if attack and now - attack.Started < .2 and attack.Config == config then return end
    local ping = (tonumber(GetPingValue()) or 0) / 1000
    local windup = config.Windup or attackDefaults.Windup
    local linger = config.Linger or attackDefaults.Linger
    parry.Attack = {
        Config = config,
        Started = now,
        Starts = now + windup - ping - parrySafety,
        Ends = now + windup + linger - ping - parrySafety - .05,
    }
end

local function ScanKillerTracks(now)
    local killer = parry.Killer
    local head = memory_read("uintptr_t", killer.Animator + activeAnimationsOffset)
    local count = memory_read("uintptr_t", killer.Animator + activeAnimationsOffset + 8)
    if not Valid(head) or not count or count > 256 then return end
    local previous, current = killer.Tracks, {}
    local node = memory_read("uintptr_t", head)
    for _ = 1, count do
        if not Valid(node) or node == head then break end
        local track = memory_read("uintptr_t", node + 0x10)
        if Valid(track) then
            current[track] = true
            if previous and not previous[track] then
                local animation = memory_read("uintptr_t", track + trackAnimationOffset)
                local id = Valid(animation) and ReadAnimationId(animation)
                local config = id and attackAnimations[id]
                if config then StartAttack(config, now) end
                local crouch = id and parry.CrouchAnimations[id]
                if crouch then parry.Crouch = {Config = crouch, Ends = now + crouch.Duration} end
            end
        end
        node = memory_read("uintptr_t", node)
    end
    killer.Tracks = current
end

local function PastLocalPosition(now)
    local history = parry.History
    local chosen = history[1]
    for i = #history, 1, -1 do
        if now - history[i].Time >= parryTuning.PastTime then
            chosen = history[i]
            break
        end
    end
    return chosen and chosen.Position
end

local function PredictedKiller(position)
    local velocity = parry.KillerVelocity
    if not position or not velocity or parryTuning.Prediction <= 0 then return position end
    return position + velocity * parryTuning.Prediction
end

local function AttackRadius(config)
    if config and config.Length then return config.Length + localRadius end
    return parryTuning.Range
end

local function PressParry()
    local delay = math.random(0, math.max(0, math.floor(parryTuning.HumanizeMs))) / 1000
    if delay > 0 then wait(delay) end
    mouse2press()
    wait(.07)
    mouse2release()
end

local function CheckAttack(now)
    local attack = parry.Attack
    if not attack or now < attack.Starts or now - parry.LastParry < parryCooldown then return end
    local killerPosition = PredictedKiller(parry.KillerPosition)
    local localPosition = PastLocalPosition(now) or parry.LocalPosition
    if not killerPosition or not localPosition then return end
    local offset = localPosition - killerPosition
    local config = attack.Config
    local radius = AttackRadius(config)
    local height = config.Height or attackDefaults.Height
    if math.abs(offset.Y) > height / 2 + localHalfHeight then return end
    if Vector3.new(offset.X, 0, offset.Z).Magnitude > radius then return end
    parry.Attack, parry.LastParry = nil, now
    task.spawn(PressParry)
end

-- Fallback that needs no offsets: the killer's AC_AllowedSpeed attribute enters 20..40 when a swing starts
-- Abysswalker's long lunge shows up as a big AC_AllowedSpeed / sudden killer speed
function parry.CheckLunge(now)
    local killer = parry.Killer
    local character = killer and killer.Character
    if not character or not string.find(string.lower(tostring(world.KillerType or "")), "abyss", 1, true) then return end
    local allowed = ReadAttribute(character, "AC_AllowedSpeed")
    if type(allowed) == "number" then
        local seen = parry.LungeSeen
        if not seen then
            seen = {Count = 0}
            parry.LungeSeen = seen
        end
        local key = math.floor(allowed * 10)
        if not seen[key] and seen.Count < 6 then
            seen[key] = true
            seen.Count += 1
            print(string.format("[Kaelis] Abysswalker AC_AllowedSpeed = %.1f (auto crouch tuning)", allowed))
        end
    end
    local speed = parry.KillerVelocity and parry.KillerVelocity.Magnitude or 0
    if ((type(allowed) == "number" and allowed > 40) or speed > 38) and not parry.Crouch then
        parry.Crouch = {Config = parry.CrouchAnimations["100014992013740"], Ends = now + 1.1}
    end
end

-- True when a point is within `margin` studs of any known window (vaults only happen at windows)
function parry.NearWindow(position, margin)
    if margin <= 0 then return false end
    for _, pose in windows do
        local offset = position - pose.Position
        local half = pose.Size / 2
        local dx = math.max(math.abs(offset:Dot(pose.Right)) - half.X, 0)
        local dy = math.max(math.abs(offset:Dot(pose.Up)) - half.Y, 0)
        local dz = math.max(math.abs(offset:Dot(pose.Look)) - half.Z, 0)
        if math.sqrt(dx * dx + dy * dy + dz * dz) <= margin then return true end
    end
    return false
end

function parry.CheckSwing(now)
    local killer = parry.Killer
    local character = killer and killer.Character
    if not character then return end
    local allowed = ReadAttribute(character, "AC_AllowedSpeed")
    if type(allowed) ~= "number" or allowed < 20 or allowed > 40 then
        killer.SwingFired = false
        return
    end
    for _, name in {"isVaulting", "IsVaulting", "Vaulting", "vaultending"} do
        if ReadAttribute(character, name) == true then
            killer.SwingFired = false
            return
        end
    end
    if killer.SwingFired or now - parry.LastParry < parryCooldown then return end
    local killerPosition, localPosition = parry.KillerPosition, parry.LocalPosition
    if not killerPosition or not localPosition then return end
    -- killer is at a window while the speed attribute is boosted: treat it as a vault, not a swing
    if parry.NearWindow(killerPosition, parryTuning.VaultMargin) then
        killer.SwingFired = true -- stays latched until the attribute leaves 20..40
        return
    end
    local offset = localPosition - killerPosition
    local ping = tonumber(GetPingValue()) or 0
    if offset.Magnitude > math.max(parryTuning.Range, 13) + ping * .015 then return end
    local look = killer.Root.CFrame.LookVector
    if offset.Magnitude > .05 and look:Dot(offset.Unit) < -.1 then return end
    killer.SwingFired = true
    parry.LastParry = now
    task.spawn(PressParry)
end

local function UpdateParry(now)
    if now >= parry.NextRefresh then
        parry.NextRefresh = NextSlot(now, .12)
        RefreshParry()
        parryTuning.PastTime = math.clamp((tonumber(GetPingValue()) or 0) / 1000, 0, .6)
    end
    if not parry.Killer or parry.Team ~= "Survivors" then
        parry.Attack, parry.Crouch, parry.KillerPosition = nil, nil, nil
        return false
    end
    parry.KillerPosition = parry.Killer.Root.Position
    if not parry.KillerPosition then
        parry.Killer, parry.Attack, parry.Crouch, parry.NextRefresh = nil, nil, nil, 0
        return false
    end
    local elapsed = now - (parry.LastKillerTime or 0)
    if parry.LastKillerPosition and elapsed > 0 and elapsed < .5 then
        local delta = (parry.KillerPosition - parry.LastKillerPosition) / elapsed
        local flat = Vector3.new(delta.X, 0, delta.Z)
        parry.KillerVelocity = if parry.KillerVelocity then parry.KillerVelocity:Lerp(flat, .3) else flat
    else
        parry.KillerVelocity = nil
    end
    parry.LastKillerPosition, parry.LastKillerTime = parry.KillerPosition, now
    parry.LocalPosition = parry.LocalRoot and parry.LocalRoot.Position
    local history = parry.History
    if parry.LocalPosition then
        local last = history[#history]
        if last and now - last.Time > .5 then table.clear(history) end
        history[#history + 1] = {Time = now, Position = parry.LocalPosition}
        while #history > 2 and now - history[2].Time >= parryTuning.PastTime do
            table.remove(history, 1)
        end
    end
    local haveAnimations = activeAnimationsOffset and trackAnimationOffset and animationIdOffset
    if haveAnimations and (bAutoParry or bAutoCrouch) then ScanKillerTracks(now) else parry.Killer.Tracks = nil end
    if not haveAnimations and bAutoCrouch then parry.CheckLunge(now) end
    if parry.Attack and now > parry.Attack.Ends then parry.Attack = nil end
    if parry.Crouch and now > parry.Crouch.Ends then parry.Crouch = nil end
    if bAutoParry and parry.HasDagger and parryTuning.Active() then
        if haveAnimations then CheckAttack(now) else parry.CheckSwing(now) end
    end
    return true
end

local circleCos, circleSin = table.create(parryCircleSegments), table.create(parryCircleSegments)
for i = 0, parryCircleSegments - 1 do
    local angle = i / parryCircleSegments * math.pi * 2
    circleCos[i], circleSin[i] = math.cos(angle), math.sin(angle)
end

local function DrawGroundCircle(cx, cy, cz, radius, color)
    local firstX, firstY = Project(cx + radius, cy, cz)
    local previousX, previousY = firstX, firstY
    for i = 1, parryCircleSegments do
        local x, y
        if i == parryCircleSegments then
            x, y = firstX, firstY
        else
            x, y = Project(cx + circleCos[i] * radius, cy, cz + circleSin[i] * radius)
        end
        if x and previousX then DrawLine(previousX, previousY, x, y, color) end
        previousX, previousY = x, y
    end
end

local function RenderParry()
    local killer = parry.Killer
    if not killer or parry.Team ~= "Survivors" or not parry.KillerPosition then return end
    local now = tick()
    local position = killer.Root.Position or parry.KillerPosition
    local killerHistory = parry.KillerRenderHistory
    if parry.KillerRenderRoot ~= killer.Root then
        parry.KillerRenderRoot = killer.Root
        table.clear(killerHistory)
    end
    local newest = killerHistory[#killerHistory]
    if newest and now - newest.Time > .5 then table.clear(killerHistory) end
    killerHistory[#killerHistory + 1] = {Time = now, Position = position}
    while #killerHistory > 2 and now - killerHistory[2].Time >= .15 do table.remove(killerHistory, 1) end
    local oldest = killerHistory[1]
    if parryTuning.Prediction > 0 and now - oldest.Time > .03 then
        local velocity = (position - oldest.Position) / (now - oldest.Time)
        position += Vector3.new(velocity.X, 0, velocity.Z) * parryTuning.Prediction
    end
    local attack = parry.Attack
    local radius = AttackRadius(attack and attack.Config or attackDefaults)
    local color = if attack then parryAttackColor else parryRangeColor
    local cx, cy, cz = position.X, position.Y, position.Z
    DrawGroundCircle(cx, cy, cz, radius, color)
    local history = parry.RenderHistory
    local root = parry.LocalRoot
    local current = root and root.Position
    if current then
        local last = history[#history]
        if last and now - last.Time > .5 then table.clear(history) end
        history[#history + 1] = {Time = now, Position = current}
        local target = now - parryTuning.PastTime
        while #history > 2 and history[2].Time <= target do table.remove(history, 1) end
        local first, second = history[1], history[2]
        local past = first.Position
        if second and first.Time < target and second.Time > first.Time then
            past = first.Position:Lerp(second.Position, math.clamp((target - first.Time) / (second.Time - first.Time), 0, 1))
        end
        local x, y = Project(past.X, past.Y, past.Z)
        if x then parry.DotX, parry.DotY, parry.DotColor = x, y, color end
    end
    if attack then
        local x, y = Project(cx, cy + 4, cz)
        if x then DrawText(x, y, attack.Config.Name, parryAttackColor) end
    end
end

local UpdateDaggerAim, RenderDaggerTrajectory, RebuildDaggerGradient

do
    local aimAnimations = {
        ["77303734522729"] = "Hold",
        ["87436543050891"] = "Hold",
        ["79809716042968"] = "Hold",
        ["122765810542358"] = "Hold",
        ["101443662521580"] = "Throw",
        ["127622545856523"] = "Throw",
    }
    local charge = {Max = 163.5, Min = 68, PerSecond = 156, Offset = 6.3}
    charge.At = function(now)
        local held = if charge.HeldSince then now - charge.HeldSince else 0
        return math.clamp(held * charge.PerSecond + charge.Offset, charge.Min, charge.Max)
    end
    local K = {
        Gravity = 96.5,
        Lag = .0375,
        AimTimeout = 1,
        Height = 1.6,
        Step = .04,
        MaxTime = 6,
        MaxDrop = 80,
        GroundOffset = 3,
        RightOffset = 1.5,
        ForwardOffset = .1,
        GradientSteps = 32,
        HitRadius = 1.8,
        LegHalfHeight = 1,
        HeadTop = 1,
        HitSamples = 4,
    }
    local throwers, targets, motions = {}, {}, {}
    local ownRoot, ownIsSurvivor
    local nextRefresh = 0
    local arcPoints = {}

    local function LerpColor(a, b, t)
        return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
    end

    local gradient, hitGradient, missGradient = {}, {}, {}
    RebuildDaggerGradient = function()
        for i = 0, K.GradientSteps do
            local fraction = i / K.GradientSteps
            gradient[i] = LerpColor(daggerColor, daggerEndColor, fraction)
            hitGradient[i] = LerpColor(Color3.fromRGB(255, 120, 50), Color3.fromRGB(255, 30, 30), fraction)
            missGradient[i] = LerpColor(Color3.fromRGB(255, 250, 170), Color3.fromRGB(255, 215, 30), fraction)
        end
    end
    RebuildDaggerGradient()

    local function AnimatorOf(character)
        local humanoid = character and character:FindFirstChild("Humanoid")
        local animator = humanoid and humanoid:FindFirstChild("Animator")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if animator and root then return animator.Address, root end
        return nil
    end

    local function Refresh()
        local states = {}
        for _, thrower in throwers do states[thrower.Animator] = thrower.State end
        local list, roots, newMotions = {}, {}, {}
        local localPlayer = Players.LocalPlayer
        local localTeam = TeamName(localPlayer)
        local animator, root = AnimatorOf(localPlayer.Character)
        ownRoot, ownIsSurvivor = root, localTeam == "Survivors"
        if animator and localTeam == "Killer" then
            list[#list + 1] = {Animator = animator, Root = root, Character = localPlayer.Character, IsLocal = true, State = states[animator] or {}}
        end
        for _, player in Players:GetPlayers() do
            Yield()
            if player ~= localPlayer then
                local team = TeamName(player)
                if team and team ~= "Spectator" then
                    local character = player.Character
                    local otherAnimator, otherRoot = AnimatorOf(character)
                    if otherAnimator then
                        local id = otherRoot.Address
                        local motion = motions[id] or {}
                        newMotions[id] = motion
                        roots[#roots + 1] = {
                            Team = team,
                            Motion = motion,
                            Root = otherRoot,
                            Head = character:FindFirstChild("Head") or otherRoot,
                            LeftLeg = character:FindFirstChild("Left Leg") or otherRoot,
                            RightLeg = character:FindFirstChild("Right Leg") or otherRoot,
                        }
                        if team == "Killer" then
                            list[#list + 1] = {Animator = otherAnimator, Root = otherRoot, Character = character, State = states[otherAnimator] or {}}
                        end
                    end
                end
            end
        end
        throwers, targets, motions = list, roots, newMotions
    end

    local haveAnimations = activeAnimationsOffset and trackAnimationOffset and animationIdOffset and true or false

    -- No animation offsets: the Veil's "spearmode" attribute says whether a spear is out
    local function AimFromAttributes(state, character)
        local spear = character and ReadAttribute(character, "spearmode")
        state.Aiming = spear == true or spear == "true"
    end

    local function UpdateAimState(state, animator, now)
        local head = memory_read("uintptr_t", animator + activeAnimationsOffset)
        local count = memory_read("uintptr_t", animator + activeAnimationsOffset + 8)
        if not Valid(head) or not count or count > 256 then return end
        local previous, current = state.Tracks, {}
        local holding = false
        local node = memory_read("uintptr_t", head)
        for _ = 1, count do
            if not Valid(node) or node == head then break end
            local track = memory_read("uintptr_t", node + 0x10)
            if Valid(track) then
                current[track] = true
                local animation = memory_read("uintptr_t", track + trackAnimationOffset)
                local kind = Valid(animation) and aimAnimations[ReadAnimationId(animation)]
                local isNew = not previous or not previous[track]
                if kind == "Hold" then
                    holding = true
                    if isNew then state.Aiming = true end
                elseif kind == "Throw" and isNew then
                    state.Aiming = false
                    state.ThrownAt = now
                end
            end
            node = memory_read("uintptr_t", node)
        end
        if state.ThrownAt == now then state.Aiming = false end
        if holding then
            state.LastHold = now
        elseif state.Aiming and (not state.LastHold or now - state.LastHold > K.AimTimeout) then
            state.Aiming = false
        end
        state.Tracks = current
    end

    local function UpdateMotion(motion, position, now)
        local dt = motion.LastTime and now - motion.LastTime
        if not dt or dt > .5 then
            motion.LastPosition, motion.LastTime, motion.Velocity = position, now, Vector3.new(0, 0, 0)
            return
        end
        if dt < .05 then return end
        local delta = position - motion.LastPosition
        if delta.Magnitude > .03 then
            motion.Velocity = motion.Velocity * .5 + (delta / dt) * .5
        else
            motion.Velocity = motion.Velocity * .7
        end
        motion.LastPosition, motion.LastTime = position, now
    end

    local function DrawStraight(origin, finish, colors)
        local previousX, previousY
        for i = 0, 40 do
            local fraction = i / 40
            local point = origin + (finish - origin) * fraction
            local x, y = Project(point.X, point.Y, point.Z)
            if x and previousX then DrawLine(previousX, previousY, x, y, colors[math.floor(fraction * K.GradientSteps)]) end
            previousX, previousY = x, y
        end
    end

    local function BodyShape(target, t)
        local head = target.HeadPosition
        if not head then return nil end
        local feet = target.FeetPosition
        local velocity = target.Motion.Velocity
        if t and velocity then
            local shift = Vector3.new(velocity.X, 0, velocity.Z) * t
            head += shift
            feet += shift
        end
        return head, feet, target.Bottom, head.Y + K.HeadTop
    end

    local function PointInBody(point, head, feet, bottom, top)
        if point.Y < bottom or point.Y > top then return false end
        local ax, az = feet.X, feet.Z
        local dx, dz = head.X - ax, head.Z - az
        local lengthSquared = dx * dx + dz * dz
        local s = 0
        if lengthSquared > 0 then
            s = math.clamp(((point.X - ax) * dx + (point.Z - az) * dz) / lengthSquared, 0, 1)
        end
        local offX, offZ = point.X - (ax + dx * s), point.Z - (az + dz * s)
        return offX * offX + offZ * offZ <= K.HitRadius * K.HitRadius
    end

    local function SegmentHits(a, b, target, t)
        local head, feet, bottom, top = BodyShape(target, t)
        if not head then return false end
        for i = 0, K.HitSamples do
            if PointInBody(a + (b - a) * (i / K.HitSamples), head, feet, bottom, top) then return true end
        end
        return false
    end

    local function BuildArc(origin, velocity, endY)
        local rise = velocity.Y + K.Gravity * K.Lag / 2
        local drop = if endY then origin.Y - endY else K.MaxDrop
        local discriminant = rise * rise + 2 * K.Gravity * drop
        if discriminant < 0 then return nil end
        local endTime = math.min(K.MaxTime, (rise + math.sqrt(discriminant)) / K.Gravity)
        local steps = math.max(1, math.ceil(endTime / K.Step))
        for i = 0, steps do
            local t = endTime * i / steps
            arcPoints[i] = origin + velocity * t - Vector3.new(0, K.Gravity * t * (t - K.Lag) / 2, 0)
        end
        return steps, endTime
    end

    local function ArcHits(origin, velocity, endY)
        local steps, endTime = BuildArc(origin, velocity, endY)
        if not steps then return false end
        for i = 1, steps do
            local t = endTime * i / steps
            for _, target in targets do
                if SegmentHits(arcPoints[i - 1], arcPoints[i], target, t) then return true end
            end
        end
        return false
    end

    world.VeilAim.ArcHeight = function(speed, distance, angle)
        local horizontal = speed * math.cos(angle)
        if horizontal <= 1e-3 then return -math.huge, 0 end
        local t = distance / horizontal
        return speed * math.sin(angle) * t - K.Gravity * t * (t - K.Lag) / 2, t
    end

    world.VeilAim.SolvePitch = function(speed, distance, rise)
        local low, high = -1.4, 1.4
        for _ = 1, 40 do
            local a, b = low + (high - low) / 3, high - (high - low) / 3
            if world.VeilAim.ArcHeight(speed, distance, a) < world.VeilAim.ArcHeight(speed, distance, b) then low = a else high = b end
        end
        local peak = (low + high) / 2
        if world.VeilAim.ArcHeight(speed, distance, peak) < rise then return nil end
        low, high = -1.4, peak
        for _ = 1, 40 do
            local middle = (low + high) / 2
            if world.VeilAim.ArcHeight(speed, distance, middle) < rise then low = middle else high = middle end
        end
        local angle = (low + high) / 2
        local _, t = world.VeilAim.ArcHeight(speed, distance, angle)
        return angle, t
    end

    world.VeilAim.Solve = function(cframe, target, speed, locked)
        local head = target.HeadPosition
        if not head or not target.Position then return nil end
        local origin, look = cframe.Position, cframe.LookVector
        local centre = Vector3.new(target.Position.X, (target.Bottom + head.Y + K.HeadTop) / 2, target.Position.Z)
        local toCentre = centre - origin
        if toCentre.Magnitude < 1 then return nil end
        if not locked and math.deg(math.acos(math.clamp(look:Dot(toCentre.Unit), -1, 1))) > world.VeilAim.Fov then return nil end
        local velocity = target.Motion.Velocity or Vector3.new(0, 0, 0)
        local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
        local t, angle, point = 0, nil, centre
        for _ = 1, 3 do
            point = centre + flatVelocity * t
            local flat = Vector3.new(point.X - origin.X, 0, point.Z - origin.Z)
            angle, t = world.VeilAim.SolvePitch(speed, flat.Magnitude, point.Y - origin.Y)
            if not angle then return nil end
        end
        world.VeilAim.MarkPoint = point
        local flat = Vector3.new(point.X - origin.X, 0, point.Z - origin.Z)
        if flat.Magnitude < .01 then return nil end
        local unit = flat.Unit
        return Vector3.new(unit.X * math.cos(angle), math.sin(angle), unit.Z * math.cos(angle))
    end

    world.VeilAim.Steer = function(camera, position, look, want)
        if look:Dot(want) > .999999 or not guard.SameServer() then return end
        local blended = look + (want - look) * world.VeilAim.Speed
        if blended.Magnitude < 1e-4 then return end
        camera.lookAt(position, position + blended.Unit)
    end

    local function DrawArc(origin, velocity, startOffset, endY, colors)
        local steps = BuildArc(origin, velocity, endY)
        if not steps then return end
        local previousX, previousY
        for i = 0, steps do
            local fraction = i / steps
            local point = arcPoints[i]
            if startOffset then point += startOffset * (1 - fraction) end
            local x, y = Project(point.X, point.Y, point.Z, if startOffset then .05 else nil)
            if x and previousX then DrawLine(previousX, previousY, x, y, colors[math.floor(fraction * K.GradientSteps)]) end
            previousX, previousY = x, y
        end
    end

    local function TargetBody()
        if not frame.Ready then return nil end
        local best, bestDistance
        for _, target in targets do
            local position = target.Position
            local x = position and Project(position.X, position.Y, position.Z)
            if x and x >= 0 and x <= frame.HalfWidth * 2 then
                local distance = math.abs(x - frame.HalfWidth)
                if not bestDistance or distance < bestDistance then
                    best, bestDistance = target, distance
                end
            end
        end
        return best
    end

    local function EnemyArc(thrower)
        local rootPosition, rootFrame = thrower.Root.Position, thrower.Root.CFrame
        if not rootPosition or not rootFrame then
            thrower.Origin = nil
            return
        end
        local origin = rootPosition + Vector3.new(0, K.Height, 0)
        local look = rootFrame.LookVector
        if look.Magnitude < .01 then
            thrower.Origin = nil
            return
        end
        local farthest
        for _, target in targets do
            if target.Team == "Survivors" and target.Position then
                local distance = (target.Position - origin).Magnitude
                if not farthest or distance > farthest then farthest = distance end
            end
        end
        local ownPosition = ownIsSurvivor and ownRoot and ownRoot.Position
        if ownPosition then
            local distance = (ownPosition - origin).Magnitude
            if not farthest or distance > farthest then farthest = distance end
        end
        thrower.Origin = origin
        thrower.Finish = origin + look.Unit * (if farthest then farthest + 10 else 100)
    end

    UpdateDaggerAim = function(now, reset)
        if reset then throwers, targets, motions, nextRefresh = {}, {}, {}, 0 end
        if now >= nextRefresh then
            nextRefresh = NextSlot(now, .25)
            Refresh()
            now = tick()
        end
        if #throwers == 0 then return false end
        for _, target in targets do
            local position = target.Root.Position
            local head, left, right = target.Head.Position, target.LeftLeg.Position, target.RightLeg.Position
            if position and head and left and right then
                target.Position, target.HeadPosition = position, head
                target.FeetPosition = (left + right) / 2
                target.Bottom = math.min(left.Y, right.Y) - K.LegHalfHeight
                UpdateMotion(target.Motion, position, now)
            else
                target.Position, target.HeadPosition = nil, nil
            end
        end
        local leftHeld = ismouse1pressed()
        if leftHeld == true then charge.HeldSince = charge.HeldSince or now else charge.HeldSince = nil end
        for _, thrower in throwers do
            if haveAnimations then UpdateAimState(thrower.State, thrower.Animator, now) else AimFromAttributes(thrower.State, thrower.Character) end
            thrower.Aiming = thrower.State.Aiming == true and (not thrower.IsLocal or leftHeld == true)
            if thrower.IsLocal then
                local aim = world.VeilAim
                aim.MarkPoint = nil
                local camera = workspace.CurrentCamera
                local keyHeld = aim.KeyHeld and aim.KeyHeld()
                if not keyHeld or not thrower.Aiming then aim.Locked = nil end
                if aim.Enabled and camera and thrower.Aiming and world.KillerType == "Veil" then
                    local target
                    if aim.Locked then
                        for _, candidate in targets do
                            if candidate.Root == aim.Locked then target = candidate end
                        end
                    end
                    local locked = target ~= nil
                    target = target or TargetBody()
                    if target then
                        local cframe = camera.CFrame
                        local want = aim.Solve(cframe, target, charge.At(now), locked)
                        if want and keyHeld then
                            aim.Locked = target.Root
                            aim.Steer(camera, cframe.Position, cframe.LookVector, want)
                        end
                    end
                end
            end
            if thrower.Aiming then
                if thrower.IsLocal then
                    local camera = workspace.CurrentCamera
                    local target = TargetBody()
                    local ownPosition = ownRoot and ownRoot.Position
                    local endY = if target then target.Bottom elseif ownPosition then ownPosition.Y - K.GroundOffset else nil
                    thrower.EndY = endY
                    if camera then
                        local cframe = camera.CFrame
                        thrower.Hit = ArcHits(cframe.Position, cframe.LookVector * charge.At(now), endY)
                    end
                else
                    EnemyArc(thrower)
                end
            end
        end
        return true
    end

    RenderDaggerTrajectory = function()
        local now = tick()
        if ismouse1pressed() == true then charge.HeldSince = charge.HeldSince or now else charge.HeldSince = nil end
        for _, thrower in throwers do
            local point = thrower.IsLocal and thrower.Aiming and world.VeilAim.Enabled and world.VeilAim.MarkPoint
            if point then
                local x, y = Project(point.X, point.Y, point.Z)
                if x then
                    local size = world.VeilAim.XSize
                    DrawLine(x - size, y - size, x + size, y + size, world.VeilAim.XColor)
                    DrawLine(x - size, y + size, x + size, y - size, world.VeilAim.XColor)
                end
            end
            if thrower.Aiming then
                if thrower.IsLocal then
                    local origin = Vector3.new(frame.PX, frame.PY, frame.PZ)
                    local look = Vector3.new(frame.LX, frame.LY, frame.LZ)
                    local right = Vector3.new(frame.RX, frame.RY, frame.RZ)
                    if bDaggerTrajectory then
                        DrawArc(origin, look * charge.At(now), right * K.RightOffset + look * K.ForwardOffset, thrower.EndY, if thrower.Hit then hitGradient else missGradient)
                    end
                elseif bDaggerTrajectory and thrower.Origin and thrower.Finish then
                    DrawStraight(thrower.Origin, thrower.Finish, gradient)
                end
            end
        end
    end
end

local function RefreshWorld(now)
    local player = Players.LocalPlayer
    world.LocalTeam = TeamName(player)
    local character = player.Character
    world.LocalRoot = character and character:FindFirstChild("HumanoidRootPart")
    local killerCharacter
    for _, other in Players:GetPlayers() do
        if TeamName(other) == "Killer" then
            killerCharacter = other.Character
            break
        end
    end
    if killerCharacter ~= world.KillerCharacter then world.NextKillerType = 0 end
    world.KillerCharacter = killerCharacter
    world.KillerRoot = killerCharacter and killerCharacter:FindFirstChild("HumanoidRootPart")
    if not killerCharacter then
        world.KillerType = ""
    elseif now >= world.NextKillerType then
        world.NextKillerType = now + 2
        world.KillerType = tostring(ReadAttribute(killerCharacter, "MorphedKiller") or "")
    end
end

local RenderMapEntities, UpdateZombiePositions

do
    local traps, zombies = {}, {}
    local readsPerTick = 300
    local classifyWindow = 3

    local rotationOffset = Offset("Primitive", "Rotation")
    local limbs = {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}

    local function PartAxes(partAddress)
        if not partAddress or not rotationOffset then return nil end
        local primitive = memory_read("uintptr_t", partAddress + primitiveOffset)
        if not Valid(primitive) then return nil end
        local start = math.min(rotationOffset, primitivePositionOffset)
        local block = ReadBlock(primitive + start, math.max(rotationOffset + 36, primitivePositionOffset + 12) - start)
        local function Float(offset)
            if block then return buffer.readf32(block, offset - start) end
            return memory_read("float", primitive + offset)
        end
        local base, rotation = primitivePositionOffset, rotationOffset
        local x, y, z = Float(base), Float(base + 4), Float(base + 8)
        if not x or x ~= x or math.abs(x) > 1e6 or math.abs(y) > 1e6 or math.abs(z) > 1e6 then return nil end
        local up = Vector3.new(Float(rotation + 4), Float(rotation + 16), Float(rotation + 28))
        local right = Vector3.new(Float(rotation), Float(rotation + 12), Float(rotation + 24))
        if math.abs(up.Magnitude - 1) > .05 or math.abs(right.Magnitude - 1) > .05 then return nil end
        return Vector3.new(x, y, z), up, right
    end

    -- Same data through the normal API when the memory offsets are missing
    local function Axes(zombie, part)
        if not zombie.Api then return PartAxes(part) end
        local cframe = part and part.CFrame
        if not cframe then return nil end
        return cframe.Position, cframe.UpVector, cframe.RightVector
    end

    local function ApiScan(known, firstSeen, wantTraps, wantZombies)
        local map = workspace:FindFirstChild("Map")
        if not map then return end
        local seen, queue, index, work = {}, map:GetChildren(), 1, 0
        while index <= #queue and index <= 20000 do
            local child = queue[index]
            index += 1
            work += 1
            if work % 20 == 0 then
                Yield()
                if not Running() then return end
            end
            local address = child.Address
            if not seen[address] then
                seen[address] = true
                if known[address] == nil then
                    local name = child.Name
                    if string.match(name, "^%d+$") then
                        known[address] = "Folder"
                    elseif name == "BearTrap" then
                        local cube = child:FindFirstChild("Cube")
                        local position = cube and cube.Position
                        if position then
                            traps[address] = {Position = position}
                            known[address] = "Trap"
                        end
                    elseif wantZombies then
                        firstSeen[address] = firstSeen[address] or tick()
                        local humanoid = child:FindFirstChild("Humanoid")
                        local root = child:FindFirstChild("HumanoidRootPart")
                        local ragdoll = child:FindFirstChild("RagdollConstraints")
                        if humanoid and root and ragdoll and Players:FindFirstChild(name) then
                            known[address] = false
                        elseif humanoid and root and ragdoll then
                            local parts = {}
                            for _, limb in limbs do parts[limb] = child:FindFirstChild(limb) end
                            zombies[address] = {Parts = parts, Api = true}
                            known[address] = "Zombie"
                        elseif tick() - firstSeen[address] > classifyWindow then
                            known[address] = false
                        end
                    else
                        known[address] = false
                    end
                end
                if known[address] == "Folder" then
                    for _, grandchild in child:GetChildren() do queue[#queue + 1] = grandchild end
                end
            end
        end
        for address in known do
            if not seen[address] then
                known[address], firstSeen[address], traps[address], zombies[address] = nil, nil, nil, nil
            end
        end
    end

    UpdateZombiePositions = function()
        for _, zombie in zombies do
            local parts = zombie.Parts
            local head = Axes(zombie, parts.Head)
            local torso, torsoUp, torsoRight = Axes(zombie, parts.Torso)
            local bones
            if head and torso then
                local neck, pelvis = torso + torsoUp, torso - torsoUp
                bones = {{head, neck}, {neck, pelvis}}
                for _, side in {"Left", "Right"} do
                    local arm, armUp = Axes(zombie, parts[side .. " Arm"])
                    if arm then
                        local shoulder = arm + armUp
                        bones[#bones + 1] = {neck, shoulder}
                        bones[#bones + 1] = {shoulder, arm - armUp}
                    end
                    local leg, legUp = Axes(zombie, parts[side .. " Leg"])
                    if leg then
                        local hip = leg + legUp
                        bones[#bones + 1] = {pelvis, hip}
                        bones[#bones + 1] = {hip, leg - legUp}
                    end
                end
            end
            zombie.Bones, zombie.Head = bones, head
        end
    end

    AddJob("Map entities", false, function()
        local known, firstSeen = {}, {}
        local mapAddress
        local reads = 0
        local function Budget(count)
            reads += count
            if reads >= readsPerTick then
                reads = 0
                Yield()
            end
        end
        while Running() do
            local wantTraps = bTrapESP and world.KillerType == "Butcher"
            local wantZombies = bZombieESP and world.KillerType == "Cure"
            if not wantTraps then traps = {} end
            if not wantZombies then zombies = {} end
            if not (wantTraps or wantZombies) or not isrbxactive() or not world.MapAddress then
                mapAddress = nil
                Sleep(.5)
            else
                if world.MapAddress ~= mapAddress then
                    mapAddress, known, firstSeen, traps, zombies = world.MapAddress, {}, {}, {}, {}
                end
                if not memoryReady then
                    ApiScan(known, firstSeen, wantTraps, wantZombies)
                    Sleep(1)
                    continue
                end
                local now = tick()
                local children = MemoryChildren(mapAddress) or {}
                Budget(#children)
                local seen = {}
                local index = 1
                while index <= #children and index <= 20000 do
                    local child = children[index]
                    index += 1
                    if not Running() or world.MapAddress ~= mapAddress then break end
                    if seen[child] then continue end
                    seen[child] = true
                    if known[child] == nil then
                        local name = MemoryName(child)
                        Budget(4)
                        if string.match(name, "^%d+$") then
                            known[child] = "Folder"
                        elseif name == "BearTrap" then
                            local cube = MemoryChildNames(child).Cube
                            local position = cube and MemoryPosition(cube)
                            Budget(20)
                            if position then
                                traps[child] = {Position = position}
                                known[child] = "Trap"
                            end
                        elseif wantZombies then
                            firstSeen[child] = firstSeen[child] or now
                            local names = MemoryChildNames(child)
                            Budget(10)
                            if names.Humanoid and names.HumanoidRootPart and names.RagdollConstraints and Players:FindFirstChild(name) then
                                known[child] = false
                            elseif names.Humanoid and names.HumanoidRootPart and names.RagdollConstraints then
                                local parts = {}
                                for _, limb in limbs do parts[limb] = names[limb] end
                                zombies[child] = {Parts = parts}
                                known[child] = "Zombie"
                            elseif now - firstSeen[child] > classifyWindow then
                                known[child] = false
                            end
                        else
                            known[child] = false
                        end
                    end
                    if known[child] == "Folder" then
                        local nested = MemoryChildren(child) or {}
                        Budget(#nested)
                        for _, grandchild in nested do children[#children + 1] = grandchild end
                    end
                end
                for child in known do
                    if not seen[child] then
                        known[child], firstSeen[child], traps[child], zombies[child] = nil, nil, nil, nil
                    end
                end
                Sleep(1)
            end
        end
    end)

    RenderMapEntities = function()
        for _, trap in traps do
            local position = trap.Position
            local x, y = Project(position.X, position.Y, position.Z)
            if x then DrawText(x, y, "Bear Trap", trapColor) end
        end
        for _, zombie in zombies do
            for _, bone in zombie.Bones or {} do
                local a, b = bone[1], bone[2]
                local ax, ay = Project(a.X, a.Y, a.Z)
                local bx, by = Project(b.X, b.Y, b.Z)
                if ax and bx then DrawLine(ax, ay, bx, by, zombieColor) end
            end
            local head = zombie.Head
            if head then
                local x, y = Project(head.X, head.Y + 1.5, head.Z)
                if x then DrawText(x, y, "Zombie", zombieColor) end
            end
        end
    end
end

local UpdateAutoCrouch, ReleaseCrouch

do
    local crouchKey = 0xA2
    local crouching = false

    ReleaseCrouch = function()
        if crouching then keyrelease(crouchKey) end
        crouching = false
    end

    UpdateAutoCrouch = function()
        local crouch = parry.Crouch
        local killerPosition, localPosition = parry.KillerPosition, parry.LocalPosition
        local shouldCrouch = crouch ~= nil and killerPosition ~= nil and localPosition ~= nil
            and (localPosition - killerPosition).Magnitude <= crouch.Config.Range
        if shouldCrouch and not crouching then
            keypress(crouchKey)
            crouching = true
        elseif not shouldCrouch and crouching then
            ReleaseCrouch()
        end
    end
end

local UpdateAutoPallet

do
    local palletReach = 10
    local hitboxMargin = .5
    local pressInterval = .05
    local nextPress = 0

    local function InsideHitbox(box, point)
        local offset = point - box.Position
        local size = box.Size
        return math.abs(offset:Dot(box.Right)) <= size.X / 2 + hitboxMargin
            and math.abs(offset:Dot(box.Up)) <= size.Y / 2 + hitboxMargin
            and math.abs(offset:Dot(box.Look)) <= size.Z / 2 + hitboxMargin
    end

    local function PressSpaceOnce()
        keypress(0x20)
        wait(.02)
        keyrelease(0x20)
    end

    UpdateAutoPallet = function(now)
        if world.LocalTeam ~= "Survivors" or not world.KillerRoot or not world.LocalRoot or now < nextPress then return end
        local killerPosition, localPosition = world.KillerRoot.Position, world.LocalRoot.Position
        if not killerPosition or not localPosition then return end
        for _, entry in trackers.Pallets.Entries do
            local box = entry.Hitbox
            if box and not entry.Hidden and not entry.Dropped
                and (box.Position - localPosition).Magnitude <= palletReach and InsideHitbox(box, killerPosition) then
                nextPress = now + pressInterval
                task.spawn(PressSpaceOnce)
                return
            end
        end
    end
end

local UpdateInfoHud, RenderInfoHud

do
    local style = {
        File = "vd_hud.txt",
        TitleHeight = 18,
        LineHeight = 16,
        TextSize = 14,
        CharWidth = 7,
        Padding = 6,
        GripSize = 10,
        MinWidth = 140,
        MaxLines = 32,
        Background = Color3.fromRGB(3, 3, 4),
        Bar = Color3.fromRGB(30, 30, 33),
        TextColor = Color3.fromRGB(235, 235, 235),
        Heading = Color3.fromRGB(160, 170, 190),
        Idle = Color3.fromRGB(255, 255, 255),
        Working = Color3.fromRGB(255, 220, 60),
        Failing = Color3.fromRGB(255, 60, 60),
        Done = Color3.fromRGB(90, 220, 90),
    }
    style.KillerAttributes = {
        Veil = {
            {Attribute = "spearmode", Name = "Spear equipped", Kind = "Bool", TrueColor = style.Failing},
            {Attribute = "Spears", Name = "Spears", Kind = "Number"},
            {Attribute = "special", Name = "Special spear ready", Kind = "Bool", TrueColor = style.Working},
        },
        Slasher = {
            {Attribute = "LakeMist", Name = "Invisible", Kind = "Bool", TrueColor = style.Failing},
            {Attribute = "Pursuit", Name = "Pursuiting", Kind = "Bool", TrueColor = style.Failing},
        },
        Butcher = {
            {Attribute = "Beartraps", Name = "Bear traps available", Kind = "Number"},
        },
        Killer = {
            {Attribute = "Frenzy", Name = "Killer frenzy", Kind = "Bool", TrueColor = style.Failing},
        },
        Masked = {
            {Attribute = "Mask", Name = "Mask type", Kind = "Text", OtherColor = style.Working, Values = {
                Tony = {Text = "Lethal punches", Color = style.Working},
                Richard = {Text = "Basic"},
                Cobra = {Text = "Extended lunge", Color = style.Working},
                Rabbit = {Text = "Faster vaults", Color = style.Working},
                Brandon = {Text = "Walk faster", Color = style.Working},
                Richter = {Text = "Complete stealth", Color = style.Working},
                Alex = {Text = "Chainsaw time", Color = style.Working},
            }},
        },
    }
    style.CommonAttributes = {
        {Attribute = "Immobile", Name = "Stunned", Kind = "Bool", TrueColor = style.Working},
        {Attribute = "IsCarrying", Name = "Carrying survivor", Kind = "Bool", TrueColor = style.Working},
        {Attribute = "IsChasing", Name = "Chasing survivor", Kind = "Bool", TrueColor = style.Working},
        {Attribute = "speedboost", Name = "Speed multiplier", Kind = "Number", Prefix = "x", Decimals = 2, NormalValue = 1, Missing = 1, ChangedColor = style.Working},
    }

    local hud = {X = 40, Y = 200, Width = 230, Lines = {}, NextGenerators = 0, NextKiller = 0, NextRead = 0, NextPerks = 0, Perks = {}, Values = {}, Shown = {}, ReadIndex = 0, WasDown = false}
    if isfile(style.File) then
        local x, y, w = string.match(readfile(style.File), "(%-?%d+) (%-?%d+) (%d+)")
        if x then hud.X, hud.Y, hud.Width = tonumber(x), tonumber(y), math.max(tonumber(w), style.MinWidth) end
    end

    local function Create(kind, properties)
        local object = Drawing.new(kind)
        if kind == "Text" and textFont then object.Font = textFont end
        for key, value in properties do object[key] = value end
        object.Visible = false
        allDrawings[#allDrawings + 1] = object
        return {Object = object, Visible = false}
    end

    local background = Create("Square", {Filled = true, Color = style.Background, Transparency = .85, ZIndex = 10})
    local bar = Create("Square", {Filled = true, Color = style.Bar, Transparency = 1, ZIndex = 11})
    local grip = Create("Square", {Filled = true, Color = style.Bar, Transparency = 1, ZIndex = 11})
    local title = Create("Text", {Size = style.TextSize, Outline = true, Center = false, Color = style.TextColor, Text = "Kaelis", ZIndex = 12})
    local rows = {}
    for i = 1, style.MaxLines do
        rows[i] = Create("Text", {Size = style.TextSize, Outline = true, Center = false, ZIndex = 12})
    end
    local parts = {background, bar, grip, title}

    local function Show(entry, visible)
        if entry.Visible ~= visible then
            entry.Visible = visible
            entry.Object.Visible = visible
        end
    end

    local function Place(entry, key, x, y)
        x, y = math.floor(x + .5), math.floor(y + .5)
        if entry[key .. "X"] ~= x or entry[key .. "Y"] ~= y then
            entry[key .. "X"], entry[key .. "Y"] = x, y
            entry.Object[key] = Vector2.new(x, y)
        end
    end

    local function Set(entry, key, value)
        if entry[key] ~= value then
            entry[key] = value
            entry.Object[key] = value
        end
    end

    local function FormatValue(shown, value)
        if shown.Kind == "Bool" then
            local state = value == true or value == "true"
            return if state then "true" else "false", if state and shown.TrueColor then shown.TrueColor else style.TextColor
        end
        if value == nil then value = shown.Missing end
        if value == nil then return "?", style.TextColor end
        if shown.Kind == "Text" then
            local text = tostring(value)
            local mapped = shown.Values and shown.Values[text]
            if mapped then return mapped.Text, mapped.Color or style.TextColor end
            return text, shown.OtherColor or style.TextColor
        end
        local number = tonumber(value)
        if not number then return tostring(value), style.TextColor end
        local color = if shown.NormalValue and number > shown.NormalValue + 1e-6 then shown.ChangedColor else style.TextColor
        local text
        if shown.Decimals then
            local scale = 10 ^ shown.Decimals
            text = string.format("%." .. shown.Decimals .. "f", math.floor(number * scale + 1e-9) / scale)
        elseif number == math.floor(number) then
            text = string.format("%d", number)
        else
            text = string.format("%.4g", number)
        end
        return (shown.Prefix or "") .. text, color
    end

    local function RefreshLines()
        local lines = {{Text = "Generators", Color = style.Heading}}
        local addresses = {}
        for address in trackers.Generators.Entries do addresses[#addresses + 1] = address end
        table.sort(addresses)
        for _, address in addresses do
            local entry = trackers.Generators.Entries[address]
            local state = entry.State
            local color = if state == "Done" then style.Done elseif state == "Falling" then style.Failing elseif state == "Rising" then style.Working else style.Idle
            lines[#lines + 1] = {Text = "Generator: " .. (if entry.Text ~= "" then entry.Text else "?"), Color = color}
        end
        if #addresses == 0 then lines[#lines + 1] = {Text = "none found", Color = style.TextColor} end
        lines[#lines + 1] = {Gap = true}
        lines[#lines + 1] = {Text = if world.KillerType ~= "" then "Killer: " .. world.KillerType else "Killer", Color = style.Heading}
        if not world.KillerCharacter then
            lines[#lines + 1] = {Text = "no killer found", Color = style.TextColor}
        else
            for _, shown in hud.Shown do
                local text, color = FormatValue(shown, hud.Values[shown.Attribute])
                lines[#lines + 1] = {Text = shown.Name .. ": " .. text, Color = color}
            end
            lines[#lines + 1] = {Gap = true}
            lines[#lines + 1] = {Text = "Perks", Color = style.Heading}
            for _, perk in hud.Perks do lines[#lines + 1] = {Text = perk, Color = style.TextColor} end
            if #hud.Perks == 0 then lines[#lines + 1] = {Text = "none found", Color = style.TextColor} end
        end
        hud.Lines = lines
    end

    local function ReadNextAttribute()
        local killer = world.KillerCharacter
        if killer ~= hud.Killer or world.KillerType ~= hud.KillerType then
            hud.Killer, hud.KillerType, hud.Values, hud.ReadIndex = killer, world.KillerType, {}, 0
            local shownList = {}
            for _, shown in style.KillerAttributes[world.KillerType] or {} do shownList[#shownList + 1] = shown end
            for _, shown in style.CommonAttributes do shownList[#shownList + 1] = shown end
            hud.Shown = shownList
        end
        if not killer or #hud.Shown == 0 then return end
        hud.ReadIndex = hud.ReadIndex % #hud.Shown + 1
        local shown = hud.Shown[hud.ReadIndex]
        hud.Values[shown.Attribute] = ReadAttribute(killer, shown.Attribute)
    end

    local function HandleMouse()
        local mouse = hud.Mouse
        if not mouse then
            mouse = Players.LocalPlayer:GetMouse()
            hud.Mouse = mouse
        end
        local down = ismouse1pressed() == true
        local x, y = mouse.X, mouse.Y
        if down and not hud.WasDown then
            local height = hud.Height or 0
            if x >= hud.X + hud.Width - style.GripSize and x <= hud.X + hud.Width and y >= hud.Y + height - style.GripSize and y <= hud.Y + height then
                hud.Drag, hud.OffsetX = "Resize", hud.X + hud.Width - x
            elseif x >= hud.X and x <= hud.X + hud.Width and y >= hud.Y and y <= hud.Y + style.TitleHeight then
                hud.Drag, hud.OffsetX, hud.OffsetY = "Move", hud.X - x, hud.Y - y
            end
        elseif not down and hud.Drag then
            hud.Drag = nil
            writefile(style.File, string.format("%d %d %d", math.floor(hud.X), math.floor(hud.Y), math.floor(hud.Width)))
        end
        hud.WasDown = down
        if hud.Drag == "Move" then
            hud.X, hud.Y = x + hud.OffsetX, y + hud.OffsetY
        elseif hud.Drag == "Resize" then
            hud.Width = math.max(x + hud.OffsetX - hud.X, style.MinWidth)
        end
    end

    local function ReadPerks(now)
        local killer = world.KillerCharacter
        if killer ~= hud.PerkKiller then
            hud.PerkKiller, hud.Perks, hud.NextPerks = killer, {}, 0
        end
        if not killer or now < hud.NextPerks then return end
        hud.NextPerks = now + 5
        local perks = {}
        for _, child in killer:GetChildren() do
            if child.ClassName == "Script" then
                local name = string.match(child.Name, "^(.-)%s+%d+$")
                if name and name ~= "" then perks[#perks + 1] = child.Name end
            end
        end
        table.sort(perks)
        hud.Perks = perks
    end

    UpdateInfoHud = function(now)
        HandleMouse()
        ReadPerks(now)
        if now >= hud.NextRead then
            hud.NextRead = now + .06
            ReadNextAttribute()
        end
        if now >= hud.NextKiller then
            hud.NextKiller = NextSlot(now, .37)
            RefreshLines()
        end
    end

    RenderInfoHud = function(visible)
        if not visible then
            for _, entry in parts do Show(entry, false) end
            for _, row in rows do Show(row, false) end
            return
        end
        local lineCount, gaps = 0, 0
        for _, line in hud.Lines do
            if line.Gap then gaps += 1 else lineCount += 1 end
        end
        lineCount = math.min(lineCount, style.MaxLines)
        local height = style.TitleHeight + 4 + lineCount * style.LineHeight + gaps * 4 + style.Padding
        hud.Height = height
        Place(background, "Position", hud.X, hud.Y)
        Place(background, "Size", hud.Width, height)
        Place(bar, "Position", hud.X, hud.Y)
        Place(bar, "Size", hud.Width, style.TitleHeight)
        Place(grip, "Position", hud.X + hud.Width - style.GripSize, hud.Y + height - style.GripSize)
        Place(grip, "Size", style.GripSize, style.GripSize)
        Place(title, "Position", hud.X + style.Padding, hud.Y + 2)
        for _, entry in parts do Show(entry, true) end

        local maxChars = math.max(math.floor((hud.Width - style.Padding * 2) / style.CharWidth), 4)
        local y = hud.Y + style.TitleHeight + 4
        local used = 0
        for _, line in hud.Lines do
            if line.Gap then
                y += 4
            elseif used < style.MaxLines then
                used += 1
                local row = rows[used]
                local text = line.Text
                if #text > maxChars then text = string.sub(text, 1, maxChars - 2) .. ".." end
                Place(row, "Position", hud.X + style.Padding, y)
                Set(row, "Text", text)
                Set(row, "Color", line.Color)
                Show(row, true)
                y += style.LineHeight
            end
        end
        for i = used + 1, style.MaxLines do Show(rows[i], false) end
    end
end

local UpdatePumpkins, RenderPumpkins

do
    local pumpkins, circles = {}, {}
    local nextScan = 0
    local scanInterval = 2

    UpdatePumpkins = function(map, now)
        if now < nextScan then return end
        nextScan = now + scanInterval
        local folder = map and map:FindFirstChild("Pumpkins")
        local found = {}
        for _, model in folder and folder:GetChildren() or {} do
            local address = model.Address
            local entry = pumpkins[address]
            if not entry then
                local shell = model:FindFirstChild("shell")
                local position, size = shell and shell.Position, shell and shell.Size
                if position and size then
                    entry = {X = position.X, Y = position.Y, Z = position.Z, Radius = math.max(size.X, size.Y, size.Z) / 2}
                end
            end
            found[address] = entry
        end
        pumpkins = found
        local count = 0
        for _ in found do count += 1 end
        while #circles < count do
            local object = Drawing.new("Circle")
            object.Thickness = outlineThickness
            object.NumSides = 32
            object.Filled = false
            object.Transparency = 1
            object.Visible = false
            allDrawings[#allDrawings + 1] = object
            circles[#circles + 1] = {Object = object, Visible = false}
        end
    end

    RenderPumpkins = function(visible)
        local used = 0
        if visible then
            for _, pumpkin in pumpkins do
                local depth = (pumpkin.X - frame.PX) * frame.LX + (pumpkin.Y - frame.PY) * frame.LY + (pumpkin.Z - frame.PZ) * frame.LZ
                local x, y
                if depth > .5 then x, y = Project(pumpkin.X, pumpkin.Y, pumpkin.Z) end
                local entry = x and y and circles[used + 1]
                if entry then
                    used += 1
                    local radius = math.max(pumpkin.Radius * frame.Focal / depth, 2)
                    local object = entry.Object
                    if entry.X ~= x or entry.Y ~= y then
                        entry.X, entry.Y = x, y
                        object.Position = Vector2.new(x, y)
                    end
                    if entry.Radius ~= radius then
                        entry.Radius = radius
                        object.Radius = radius
                    end
                    if entry.Color ~= pumpkinColor then
                        entry.Color = pumpkinColor
                        object.Color = pumpkinColor
                    end
                    if not entry.Visible then
                        entry.Visible = true
                        object.Visible = true
                    end
                end
            end
        end
        for index = used + 1, #circles do
            local entry = circles[index]
            if entry.Visible then
                entry.Visible = false
                entry.Object.Visible = false
            end
        end
    end
end

world.Blind = {NextLookup = 0, Hidden = false, Enabled = false}
do
    local blind = world.Blind

    function blind.Restore()
        if blind.Hidden and blind.Address and guard.SameServer() then memory_write("byte", blind.Address + visibleOffset, 1) end
        blind.Hidden = false
    end
    _G.MatchaVDBlindRestore = blind.Restore

    local function Lookup(now)
        blind.NextLookup = now + 1
        local player = Players.LocalPlayer
        local gui = player and player:FindFirstChild("PlayerGui")
        local hud = gui and gui:FindFirstChild("Slasher")
        local container = hud and hud:FindFirstChild("Blind")
        local address = container and container.Address
        if address == blind.Address then return end
        blind.Address, blind.Hidden = address, false
    end

    function blind.Step(now)
        local enabled = world.Blind.Enabled and guard.SameServer()
        if blind.Hidden and not enabled then blind.Restore() end
        if not enabled then return end
        if now >= blind.NextLookup then Lookup(now) end
        if blind.Address and memory_read("byte", blind.Address + visibleOffset) == 1 then
            memory_write("byte", blind.Address + visibleOffset, 0)
            blind.Hidden = true
        end
    end
end

local function Render()
    world.Blind.Step(tick())
    usedLines, usedTexts, usedTriangles = 0, 0, 0
    parry.DotX = nil
    parryTuning.Poll()
    UpdateCamera(tick())
    if frame.Ready and not vault.Scanning then
        if bPalletESP then
            for _, entry in trackers.Pallets.Entries do
                if not entry.Hidden then Highlight(entry.Pose, palletColor) end
            end
        end
        if bWindowESP then
            for _, pose in windows do Highlight(pose, windowColor) end
        end
        if bGeneratorESP then
            for _, entry in trackers.Generators.Entries do
                local color = GeneratorColor(entry)
                Highlight(entry.Pose, color, true)
                if entry.Text ~= "" then DrawLabel(entry.Pose, entry.Text, color) end
            end
        end
        RenderMapEntities()
        if bShowParryRange and parry.HasDagger and parryTuning.Active() then RenderParry() end
        if bDaggerTrajectory or world.VeilAim.Enabled then RenderDaggerTrajectory() end
    end
    local dot = parry.Dot
    if parry.DotX then
        if parry.DotShownX ~= parry.DotX or parry.DotShownY ~= parry.DotY then
            parry.DotShownX, parry.DotShownY = parry.DotX, parry.DotY
            dot.Position = Vector2.new(parry.DotX, parry.DotY)
        end
        if parry.DotShownColor ~= parry.DotColor then
            parry.DotShownColor = parry.DotColor
            dot.Color = parry.DotColor
        end
        if not dot.Visible then dot.Visible = true end
    elseif dot.Visible then
        dot.Visible = false
    end
    RenderPumpkins(bPumpkinESP and frame.Ready and not vault.Scanning)
    RenderInfoHud(bInfoHud and not vault.Scanning)
    if usedLines > wantedLines then wantedLines = usedLines end
    if usedTexts > wantedTexts then wantedTexts = usedTexts end
    if usedTriangles > wantedTriangles then wantedTriangles = usedTriangles end
    for index = usedTriangles + 1, #triangles do
        local entry = triangles[index]
        if entry.Visible then
            entry.Visible = false
            entry.Object.Visible = false
        end
    end
    for index = usedLines + 1, #lines do
        local entry = lines[index]
        if entry.Visible then
            entry.Visible = false
            entry.Object.Visible = false
        end
    end
    for index = usedTexts + 1, #texts do
        local entry = texts[index]
        if entry.Visible then
            entry.Visible = false
            entry.Object.Visible = false
        end
    end
end

AddJob("Main", false, function()
    local map, mapAddress, generatorFolder
    local nextMapCheck, nextWindowScan = 0, 0
    local windowCount, stableScans = -1, 0
    local restorePending = false
    local function RestartWindows(now)
        windows, nextWindowScan, windowCount, stableScans = {}, now + 2, -1, 0
        windowPaths.Parents = {}
        restorePending = windowPaths.Saved ~= nil
    end
    for _, tracker in trackers do ResetTracker(tracker) end
    local paused = false
    while Running() do
        if not isrbxactive() then
            paused = true
            Sleep(.5)
        else
            local now = tick()
            if paused then
                paused = false
                for _, tracker in trackers do ResetTracker(tracker) end
                RestartWindows(now)
                map, mapAddress, generatorFolder, nextMapCheck = nil, nil, nil, 0
                world.NextRefresh, world.LocalRoot, world.KillerRoot, world.KillerCharacter = 0, nil, nil, nil
            end
            GrowLines()
            GrowTexts()
            GrowTriangles()
            if now >= world.NextRefresh then
                world.NextRefresh = NextSlot(now, 0)
                RefreshWorld(now)
                now = tick()
            end
            if now >= nextMapCheck then
                nextMapCheck = now + 2
                map = workspace:FindFirstChild("Map")
                local address = map and map.Address
                world.MapAddress = address
                if address ~= mapAddress then
                    mapAddress = address
                    RestartWindows(now)
                    for _, tracker in trackers do ResetTracker(tracker) end
                end
            end
            UpdateTracker(trackers.Generators, map, now)
            if bGeneratorESP or bInfoHud then UpdateGenerators(tick()) end
            if trackers.Generators.Address ~= generatorFolder then
                generatorFolder = trackers.Generators.Address
                RestartWindows(tick())
            end
            if bPalletESP or bAutoPallet then
                UpdateTracker(trackers.Pallets, map, now)
                UpdatePallets(tick())
            end
            if bAutoPallet then UpdateAutoPallet(tick()) end
            if bAutoCrouch then UpdateAutoCrouch(tick()) else ReleaseCrouch() end
            if bZombieESP then UpdateZombiePositions() end
            if bPumpkinESP then UpdatePumpkins(map, tick()) end
            if bInfoHud then UpdateInfoHud(tick()) end
            if (bWindowESP or bAutoParry) and map and restorePending then
                restorePending = false
                if RestoreWindows(map) then
                    stableScans = windowStableScans
                else
                    windows, windowPaths.Parents = {}, {}
                end
            end
            if (bWindowESP or bAutoParry) and map and stableScans < windowStableScans and tick() >= nextWindowScan then
                local count = ScanWindows(map)
                if count and count >= minimumWindows and count == windowCount then
                    stableScans += 1
                    if stableScans >= windowStableScans then SaveWindowPaths() end
                else
                    stableScans = 0
                end
                windowCount = count or windowCount
                nextWindowScan = tick() + windowScanInterval
            end
            Sleep(loopInterval)
        end
    end
end)

AddJob("Skill check", true, function()
    local player = game:GetService("Players").LocalPlayer
    local version = tostring(getrbxversion())
    local saved = _G.MatchaVDSkillLayout
    local layout = saved and saved.Version == version and saved or nil
    if not layout and version == "version-4ea8e85481e34f46" then layout = {Visible = 0x345, Rotation = 0x32C} end
    local visibleOffsetUsed = layout and layout.Visible
    local guiRotationOffset = layout and layout.Rotation
    local candidates = {}
    do
        local added = {}
        for _, visible in {visibleOffset, Offset("GuiObject", "Visible") or visibleOffset, 0x575, 0x595} do
            if not added[visible] then
                added[visible] = true
                candidates[#candidates + 1] = {Visible = visible, Rotation = visible - 0x19, Rises = 0}
                candidates[#candidates + 1] = {Visible = visible, Rotation = 0xD0, Rises = 0}
            end
        end
    end
    local check, line, goal, trapPerfect, trapGoal
    local nextFind = 0
    local pressed, lastNeedle, lastGoal, step, movedAt, seenNeedle = false, 0, 0, 0, 0, nil

    local function Angle(value)
        return value % 360
    end

    local function DetectLayout()
        local anyVisible = false
        for _, candidate in candidates do
            if memory_read("byte", check.Address + candidate.Visible) == 1 then
                anyVisible = true
                local needle = memory_read("float", line.Address + candidate.Rotation)
                local rise = candidate.Last and needle and Angle(needle - candidate.Last)
                if rise and rise >= .2 and rise <= 40 then
                    candidate.Rises += 1
                else
                    candidate.Rises = 0
                end
                candidate.Last = needle
                if candidate.Rises >= 3 then
                    visibleOffsetUsed, guiRotationOffset = candidate.Visible, candidate.Rotation
                    _G.MatchaVDSkillLayout = {Version = version, Visible = visibleOffsetUsed, Rotation = guiRotationOffset}
                    return true
                end
            else
                candidate.Rises, candidate.Last = 0, nil
            end
        end
        return anyVisible
    end

    local function Find()
        local gui = player:FindFirstChild("PlayerGui")
        gui = gui and gui:FindFirstChild("SkillCheckPromptGui")
        check = gui and gui:FindFirstChild("Check")
        line = check and check:FindFirstChild("Line")
        goal = check and check:FindFirstChild("Goal")
        trapPerfect = check and check:FindFirstChild("TrapPerfect")
        trapGoal = check and check:FindFirstChild("TrapGoal")
    end

    local function ZoneStart()
        local goalRotation = memory_read("float", goal.Address + guiRotationOffset)
        if memory_read("byte", goal.Address + visibleOffsetUsed) == 1 or math.abs(goalRotation) >= 1 then return goalRotation end
        if trapPerfect and memory_read("byte", trapPerfect.Address + visibleOffsetUsed) == 1 then
            return memory_read("float", trapPerfect.Address + guiRotationOffset)
        end
        if trapGoal and memory_read("byte", trapGoal.Address + visibleOffsetUsed) == 1 then
            return memory_read("float", trapGoal.Address + guiRotationOffset)
        end
        return nil
    end

    while Running() do
        if not bAutoSkillCheck or not isrbxactive() then
            check, line, goal, trapPerfect, trapGoal, nextFind = nil, nil, nil, nil, nil, 0
            Sleep(.5)
        else
            local now = tick()
            if now >= nextFind and (lastNeedle == 0 or not (check and line and goal)) then
                nextFind = now + .1
                Find()
            end
            if check and line and goal and not guiRotationOffset then
                if DetectLayout() then
                    Sleep(1 / 60)
                    continue
                end
            elseif check and line and goal then
                local needle = memory_read("float", line.Address + guiRotationOffset)
                if needle ~= seenNeedle then seenNeedle, movedAt = needle, now end
                if memory_read("byte", check.Address + visibleOffsetUsed) == 1 and now - movedAt <= 1.5 then
                    local zone = ZoneStart()
                    local delta = Angle(needle - lastNeedle)
                    if lastNeedle == 0 or (delta > 40 and delta < 330) or (zone and math.abs(Angle(zone - lastGoal + 180) - 180) > 1) then
                        pressed, step = false, 0
                    elseif delta > 0 and delta <= 40 then
                        step = delta
                    end
                    lastNeedle, lastGoal = needle, zone or lastGoal
                    local diff = zone and Angle(needle - zone)
                    if zone and not pressed and step > 0 and diff + step / 2 >= skillCheckAngle and diff <= 114 then
                        pressed = true
                        keypress(0x20)
                        task.spawn(function()
                            wait(.03)
                            keyrelease(0x20)
                        end)
                    end
                else
                    pressed, lastNeedle, step = false, 0, 0
                end
            end
            Sleep(1 / 60)
        end
    end
end)

AddJob("Parry", true, function()
    if not activeAnimationsOffset or not trackAnimationOffset or not animationIdOffset then
        _G.MatchaVDInfo.Fallbacks = true
    end
    while Running() do
        if not (bAutoParry or bShowParryRange or bAutoCrouch) or not isrbxactive() then
            parry.Attack, parry.Crouch, parry.KillerPosition, parry.Killer, parry.LocalRoot, parry.NextRefresh = nil, nil, nil, nil, nil, 0
            table.clear(parry.History)
            Sleep(.5)
        elseif UpdateParry(tick()) then
            Sleep(1 / 60)
        else
            Sleep(.25)
        end
    end
end)

AddJob("Dagger aim", true, function()
    local paused = false
    while Running() do
        if not (bDaggerTrajectory or world.VeilAim.Enabled) or not isrbxactive() then
            paused = true
            Sleep(.5)
        else
            local active = UpdateDaggerAim(tick(), paused)
            paused = false
            if active then Sleep(1 / 60) else Sleep(.25) end
        end
    end
end)

do
    local keys = {"DISTANCE", "REPEAT_DISTANCE", "DOT", "MIN_SPEED", "ARRIVE_GRACE", "SIDESTEP_TIME"}
    local gameDefaults = {DISTANCE = 3.5, REPEAT_DISTANCE = 4, DOT = .7071067811865476, MIN_SPEED = 12.5, ARRIVE_GRACE = .12, SIDESTEP_TIME = .25}
    local fastPreset = {ARRIVE_GRACE = 1, SIDESTEP_TIME = 5}

    local function FastValues()
        fastPreset.DISTANCE = vault.Distance
        fastPreset.REPEAT_DISTANCE = vault.Distance
        fastPreset.DOT = math.cos(math.rad(vault.Angle))
        fastPreset.MIN_SPEED = if vault.Speed > 0 then vault.Speed else -1
        return fastPreset
    end
    local checkInterval = .5
    local tolerance = .006
    local clusterSpan = 0x400


    local function Matches(value, target)
        value = tonumber(value)
        return value ~= nil and target ~= nil and math.abs(value - target) < tolerance
    end

    local function Cluster(numeric)
        table.sort(numeric, function(a, b) return a.Addr < b.Addr end)
        for first = 1, #numeric do
            local picked, count = {}, 0
            for index = first, #numeric do
                local entry = numeric[index]
                if entry.Addr - numeric[first].Addr > clusterSpan then break end
                if not picked[entry.Entry.key] then
                    picked[entry.Entry.key] = entry.Entry
                    count += 1
                end
            end
            if count == #keys then
                local entries = {}
                for _, key in keys do entries[#entries + 1] = picked[key] end
                return entries, "grouped"
            end
        end
        return nil
    end

    local function Scan(desired)
        local ok, result = pcall(getgc, keys)
        if not ok or type(result) ~= "table" then
            print("[Kaelis] fast vault: getgc failed: " .. tostring(result))
            return nil
        end
        local numeric = {}
        for _, entry in result do
            local addr = tonumber(entry.addr)
            if entry.type == "number" and addr then numeric[#numeric + 1] = {Entry = entry, Addr = addr} end
        end
        local entries, how = Cluster(numeric)
        if not entries then
            local applied = _G.MatchaVDVaultApplied or {}
            entries, how = {}, "by value"
            for _, item in numeric do
                local entry = item.Entry
                local key = entry.key
                if Matches(entry.value, gameDefaults[key]) or Matches(entry.value, desired[key]) or Matches(entry.value, applied[key]) then
                    entries[#entries + 1] = entry
                end
            end
        end
        local found = {}
        for _, entry in entries do found[entry.key] = (found[entry.key] or 0) + 1 end
        local summary = {}
        for _, key in keys do summary[#summary + 1] = key .. " x" .. (found[key] or 0) end
        local distinct = 0
        for _, key in keys do
            if found[key] then distinct += 1 end
        end
        local success = distinct == #keys and #entries >= #keys
        if not success then print(string.format("[Kaelis] fast vault scan failed (%s, %d of %d entries): %s", how, #entries, #result, table.concat(summary, ", "))) end
        return if success then entries else nil
    end

    local function Apply(entries, values)
        if not guard.SameServer() then return false end
        local ok, err = pcall(applygc, entries, values)
        if not ok then
            print("[Kaelis] fast vault: applygc failed: " .. tostring(err))
            return false
        end
        _G.MatchaVDVaultApplied = values
        return true
    end

    local function SameValues(a, b)
        if not a or not b then return false end
        for _, key in keys do
            if not Matches(a[key], b[key]) then return false end
        end
        return true
    end

    local saveFolder = "AndrisMatchaVD"
    local saveFile = saveFolder .. "/vault_scan.json"

    local function SaveEntries(list)
        local saved = {}
        for _, entry in list do
            saved[#saved + 1] = {Key = entry.key, Addr = string.format("%.0f", tonumber(entry.addr) or 0)}
        end
        if not isfolder(saveFolder) then makefolder(saveFolder) end
        writefile(saveFile, HttpService:JSONEncode({JobId = game.JobId, Entries = saved}))
    end

    local function LoadEntries()
        if not isfile(saveFile) then return nil end
        local ok, data = pcall(HttpService.JSONDecode, HttpService, readfile(saveFile))
        if not ok or type(data) ~= "table" or data.JobId ~= game.JobId or type(data.Entries) ~= "table" then return nil end
        local list, found = {}, {}
        for _, item in data.Entries do
            local addr = tonumber(item.Addr)
            if not addr or not Valid(addr) then return nil end
            local readOk, slots = pcall(readtbl, addr, 1)
            local slot = readOk and type(slots) == "table" and slots[1]
            if type(slot) ~= "table" or slot.key ~= item.Key or slot.type ~= "number" then return nil end
            list[#list + 1] = {key = item.Key, type = "number", addr = addr, value = slot.value}
            found[item.Key] = true
        end
        for _, key in keys do
            if not found[key] then return nil end
        end
        return list
    end

    local session = _G.MatchaVDVaultScan
    if not session or session.JobId ~= game.JobId then
        session = {JobId = game.JobId}
        _G.MatchaVDVaultScan = session
    end
    if not session.Entries then session.Entries = LoadEntries() end
    local entries = session.Entries
    vault.Ready = entries ~= nil
    local requested = false

    local popup = Drawing.new("Text")
    if textFont then popup.Font = textFont end
    popup.Size = 20
    popup.Center = true
    popup.Outline = true
    popup.Color = Color3.fromRGB(255, 255, 255)
    popup.Text = "Scanning memory for always fast vault\nESP is turned off for a few seconds."
    popup.Visible = false
    allDrawings[#allDrawings + 1] = popup

    local function ScanWithPopup()
        vault.Scanning = true
        local window = moonwalk.Window
        local wasVisible = window and window.Visible
        if window then
            window.Visible, window.Open, window.Drag = false, nil, nil
            window.InputBlocked = false
        end
        setrobloxinput(true)
        local camera = workspace.CurrentCamera
        local size = camera and camera.ViewportSize
        if size then popup.Position = Vector2.new(math.floor(size.X / 2), math.floor(size.Y / 2 - 40)) end
        popup.Visible = true
        Sleep(.3)
        entries = Scan(FastValues())
        session.Entries = entries
        if entries then SaveEntries(entries) end
        popup.Visible = false
        vault.Scanning = false
        vault.Ready = entries ~= nil
        if window and wasVisible and window.Alive then window.Visible = true end
    end

    vault.ScanNow = function()
        if entries or vault.Scanning or requested then return end
        if world.LocalTeam ~= "Survivors" then
            notify("You need to be a survivor to scan for always fast vault.", "Fast vault", 4)
            return
        end
        requested = "Manual"
    end

    AddJob("Fast vault", false, function()
        while Running() do
            if requested then
                requested = false
                if not entries then
                    ScanWithPopup()
                    if not entries then notify("Scan failed, try again.", "Fast vault", 4) end
                end
            end
            if entries then
                local wanted = if vault.Enabled then FastValues() else gameDefaults
                if not SameValues(session.Written, wanted) and Apply(entries, wanted) then session.Written = table.clone(wanted) end
            end
            Sleep(if entries then checkInterval else .1)
        end
    end)
end

do
    local keyS = 0x53
    local autoRotateOffset = Offset("Humanoid", "AutoRotate") or Offset("*", "AutoRotate")
    local rotationOffset = Offset("Primitive", "Rotation")
    local turnThreshold = math.cos(math.rad(1))

    local function FaceCamera(rootAddress)
        local camera = workspace.CurrentCamera
        if not camera or not rotationOffset or not rootAddress then return end
        local look = camera.CFrame.LookVector
        local length = math.sqrt(look.X * look.X + look.Z * look.Z)
        if length < .01 then return end
        local dx, dz = look.X / length, look.Z / length
        local primitive = memory_read("uintptr_t", rootAddress + primitiveOffset)
        if not Valid(primitive) then return end
        local rotation = primitive + rotationOffset
        local currentX, currentZ = -memory_read("float", rotation + 8), -memory_read("float", rotation + 32)
        if currentX * dx + currentZ * dz > turnThreshold then return end
        local matrix = {-dz, 0, -dx, 0, 1, 0, dx, 0, -dz}
        for i = 1, 9 do memory_write("float", rotation + (i - 1) * 4, matrix[i]) end
    end

    AddJob("Moonwalk", true, function()
        if not autoRotateOffset then
            return
        end
        local humanoid, root, character, nextLookup = nil, nil, nil, 0
        local disabled = false

        local function Restore()
            if disabled and humanoid and guard.SameServer() then memory_write("byte", humanoid + autoRotateOffset, 1) end
            disabled = false
        end

        while Running() do
            local now = tick()
            if now >= nextLookup then
                nextLookup = now + .5
                local current = Players.LocalPlayer.Character
                local address = current and current.Address
                if address ~= character then
                    disabled, character = false, address
                    local found = current and current:FindFirstChild("Humanoid")
                    local rootPart = current and current:FindFirstChild("HumanoidRootPart")
                    humanoid, root = found and found.Address, rootPart and rootPart.Address
                end
            end
            if moonwalk.Enabled and moonwalk.Mode == "Blatant" and humanoid and isrbxactive() and iskeypressed(keyS) and guard.SameServer() then
                if memory_read("byte", humanoid + autoRotateOffset) == 1 then
                    memory_write("byte", humanoid + autoRotateOffset, 0)
                end
                disabled = true
                FaceCamera(root)
                Sleep(1 / 60)
            else
                Restore()
                Sleep(if moonwalk.Enabled then 1 / 60 else .25)
            end
        end
        Restore()
    end)

    moonwalk.KeyHeld = function()
        local key = if moonwalk.Window then moonwalk.Window:get("vd_moonwalk_kb") else moonwalk.DefaultKey
        if not key or key == 0 or (moonwalk.Window and moonwalk.Window.Listening) then return false end
        return isrbxactive() and iskeypressed(key)
    end

    task.spawn(function()
        local keys, side, held = {0x41, 0x44}, 1, nil
        while Running() do
            if moonwalk.Enabled and moonwalk.Mode == "Legit" and moonwalk.KeyHeld() and guard.SameServer() then
                local key = keys[side]
                side = 3 - side
                keypress(key)
                held = key
                task.wait(.055)
                keyrelease(key)
                held = nil
                task.wait(.005)
            else
                task.wait(1 / 60)
            end
        end
        if held then keyrelease(held) end
    end)
end

local uiSource = [==[
local Library = {}

local theme = {
    Main = Color3.fromRGB(3, 3, 4),
    Panel = Color3.fromRGB(20, 20, 22),
    Hover = Color3.fromRGB(32, 32, 35),
    Off = Color3.fromRGB(52, 52, 57),
    Accent = Color3.fromRGB(236, 236, 236),
    AccentBright = Color3.fromRGB(255, 255, 255),
    Text = Color3.fromRGB(238, 238, 238),
    Sub = Color3.fromRGB(136, 136, 142),
    Disabled = Color3.fromRGB(80, 80, 84),
    Red = Color3.fromRGB(251, 73, 52),
    Green = Color3.fromRGB(184, 187, 38),
    Blue = Color3.fromRGB(131, 165, 152),
}
Library.Theme = theme

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local keyNames = {
    [0x01] = "Mouse1", [0x02] = "Mouse2", [0x04] = "Mouse3", [0x05] = "XButton1", [0x06] = "XButton2",
    [0x08] = "Backspace", [0x09] = "Tab", [0x0D] = "Enter", [0x14] = "CapsLock", [0x1B] = "Escape", [0x20] = "Space",
    [0x21] = "PageUp", [0x22] = "PageDown", [0x23] = "End", [0x24] = "Home", [0x25] = "Left", [0x26] = "Up",
    [0x27] = "Right", [0x28] = "Down", [0x2D] = "Insert", [0x2E] = "Delete",
    [0xA0] = "LShift", [0xA1] = "RShift", [0xA2] = "LCtrl", [0xA3] = "RCtrl", [0xA4] = "LAlt", [0xA5] = "RAlt",
    [0xC0] = "`", [0xBA] = ";", [0xBB] = "=", [0xBC] = ",", [0xBD] = "-", [0xBE] = ".", [0xBF] = "/",
    [0xDB] = "[", [0xDC] = "\\", [0xDD] = "]", [0xDE] = "'",
}
for vk = 0x30, 0x39 do keyNames[vk] = string.char(vk) end
for vk = 0x41, 0x5A do keyNames[vk] = string.char(vk) end
for i = 1, 12 do keyNames[0x6F + i] = "F" .. i end
for i = 0, 9 do keyNames[0x60 + i] = "Num" .. i end

local genericModifiers = {[0x10] = true, [0x11] = true, [0x12] = true}

function Library.KeyName(vk)
    if not vk or vk == 0 then return "None" end
    return keyNames[vk] or string.format("0x%02X", vk)
end

local narrowChars = {i = true, l = true, j = true, I = true, ["."] = true, [","] = true, ["'"] = true, ["!"] = true, ["|"] = true, [":"] = true, [";"] = true, ["("] = true, [")"] = true}
local widthCache = {}

local function TextWidth(text, size)
    local key = size .. "|" .. text
    local width = widthCache[key]
    if width then return width end
    local units = 0
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if narrowChars[ch] then
            units += .28
        elseif ch == " " then
            units += .3
        elseif string.find(ch, "[MW]") then
            units += .71
        elseif string.find(ch, "[A-Z0-9]") then
            units += .54
        else
            units += .49
        end
    end
    width = units * size
    widthCache[key] = width
    return width
end

local function Round(value)
    return math.floor(value + .5)
end

local function Approach(current, target, dt, speed)
    if current == nil then return target end
    local value = current + (target - current) * (1 - math.exp(-speed * dt))
    if math.abs(target - value) < .002 then return target end
    return value
end

local function LerpColor(a, b, t)
    if t <= 0 then return a end
    if t >= 1 then return b end
    return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t)
end

local function EaseOut(t)
    t = math.clamp(t, 0, 1)
    return 1 - (1 - t) ^ 3
end

local function EncodeValue(value)
    if typeof(value) == "Color3" then
        return {Color = {Round(value.R * 255), Round(value.G * 255), Round(value.B * 255)}}
    end
    return value
end

local function DecodeValue(value, default)
    if typeof(default) == "Color3" then
        if type(value) == "table" and type(value.Color) == "table" then
            local c = value.Color
            return Color3.fromRGB(tonumber(c[1]) or 0, tonumber(c[2]) or 0, tonumber(c[3]) or 0)
        end
        return nil
    end
    if type(default) == "number" then return tonumber(value) end
    if type(default) == "boolean" then
        if type(value) == "boolean" then return value end
        return nil
    end
    return value
end

local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab
local Section = {}
Section.__index = Section

local sidebarWidth = 148
local headerHeight = 70
local footerHeight = 26

function Library.new(options)
    options = options or {}
    local folder = options.Folder or "MatchaUI"
    _G.MatchaUIWindows = _G.MatchaUIWindows or {}
    local old = _G.MatchaUIWindows[folder]
    if old then old:destroy() end

    local self = setmetatable({
        Title = options.Title or "Matcha",
        Subtitle = options.Subtitle or "",
        Version = options.Version or "1.0",
        Footer = options.Footer or "",
        Folder = folder,
        MenuKey = options.Keybind or 0xA1,
        BlockInput = options.BlockInput == true,
        Font = options.Font or (Drawing.Fonts and (Drawing.Fonts.SystemBold or Drawing.Fonts.System)),
        X = 140, Y = 120,
        Width = options.Width or 560,
        Height = options.Height or 420,
        Visible = true,
        Alive = true,
        Fade = 0,
        Alpha = 0,
        Scale = 1,
        DrawAlpha = 1,
        Dt = 0,
        SwitchAt = 0,
        Tabs = {},
        Flags = {},
        Saved = {},
        Listeners = {},
        Loaded = {},
        Pools = {Square = {}, Text = {}},
        Used = {Square = 0, Text = 0},
        Mouse = {X = 0, Y = 0, Down = false, Clicked = false},
        MenuKeyDown = false,
    }, Window)
    _G.MatchaUIWindows[folder] = self
    self:LoadConfig()
    local saved = self.Loaded.__window
    if type(saved) == "table" then
        self.X = tonumber(saved[1]) or self.X
        self.Y = tonumber(saved[2]) or self.Y
        if saved[5] == 2 then
            self.Width = math.max(tonumber(saved[3]) or self.Width, 460)
            self.Height = math.max(tonumber(saved[4]) or self.Height, 320)
        end
    end
    return self
end

function Window:LoadConfig()
    local path = self.Folder .. "/config.json"
    if not isfile(path) then return end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, readfile(path))
    if ok and type(data) == "table" then self.Loaded = data end
end

function Window:SaveConfig()
    self.Dirty = nil
    local data = {__window = {self.X, self.Y, self.Width, self.Height, 2}}
    for name in self.Saved do data[name] = EncodeValue(self.Flags[name]) end
    if not isfolder(self.Folder) then makefolder(self.Folder) end
    local ok, text = pcall(HttpService.JSONEncode, HttpService, data)
    if ok then writefile(self.Folder .. "/config.json", text) end
end

function Window:Register(name, default, save)
    local loaded = self.Loaded[name]
    local value = default
    if loaded ~= nil then
        local decoded = DecodeValue(loaded, default)
        if decoded ~= nil then value = decoded end
    end
    self.Flags[name] = value
    if save ~= false then self.Saved[name] = true end
    return value
end

function Window:flag(name, default, save)
    return self:Register(name, default, save)
end

function Window:get(name)
    return self.Flags[name]
end

function Window:set(name, value)
    if self.Flags[name] == value then return end
    self.Flags[name] = value
    for _, callback in self.Listeners[name] or {} do
        local ok, err = pcall(callback, value)
        if not ok then print("[MatchaUI] callback for " .. tostring(name) .. " failed: " .. tostring(err)) end
    end
    if self.Saved[name] then self.Dirty = os.clock() end
end

function Window:Listen(name, callback)
    if not callback then return end
    self.Listeners[name] = self.Listeners[name] or {}
    table.insert(self.Listeners[name], callback)
end

function Window:keyHeld(name)
    local vk = self.Flags[name]
    if not vk or vk == 0 or self.Listening then return false end
    return isrbxactive() and iskeypressed(vk)
end

function Window:tab(name)
    local tab = setmetatable({Name = name, Window = self, Sections = {}, Current = 1}, Tab)
    table.insert(self.Tabs, tab)
    self.CurrentTab = self.CurrentTab or tab
    return tab
end

function Tab:section(name)
    local section = setmetatable({Name = name, Tab = self, Window = self.Window, Controls = {}}, Section)
    table.insert(self.Sections, section)
    return section
end

local function AddControl(section, kind, options, default)
    local control = {Type = kind, Name = options.Name or "", Options = options, Show = options.Show, Flag = options.Flag}
    if control.Flag then
        section.Window:Register(control.Flag, if options.Default ~= nil then options.Default else default, options.Save)
        section.Window:Listen(control.Flag, options.Callback)
    elseif kind ~= "button" and kind ~= "label" then
        control.Flag = "__" .. kind .. "_" .. tostring(#section.Controls) .. "_" .. section.Name .. "_" .. control.Name
        section.Window:Register(control.Flag, if options.Default ~= nil then options.Default else default, false)
        section.Window:Listen(control.Flag, options.Callback)
    end
    table.insert(section.Controls, control)
    return section
end

function Section:toggle(options)
    return AddControl(self, "toggle", options, false)
end

function Section:slider(options)
    options.Min, options.Max = options.Min or 0, options.Max or 100
    return AddControl(self, "slider", options, options.Min)
end

function Section:dropdown(options)
    options.Values = options.Values or {}
    return AddControl(self, "dropdown", options, options.Values[1])
end

function Section:color(options)
    return AddControl(self, "color", options, Color3.new(1, 1, 1))
end

function Section:keybind(options)
    return AddControl(self, "keybind", options, 0)
end

function Section:button(options)
    return AddControl(self, "button", options)
end

function Section:label(options)
    if type(options) == "string" then options = {Text = options} end
    return AddControl(self, "label", options)
end

local deadEntry = {Object = {}, Cache = {}}

function Window:Draw(kind)
    if not self.Alive then return deadEntry end
    local used = self.Used[kind] + 1
    self.Used[kind] = used
    local pool = self.Pools[kind]
    local entry = pool[used]
    if not entry then
        entry = {Object = Drawing.new(kind), Cache = {}}
        pool[used] = entry
    end
    return entry
end

local function Set(entry, key, value)
    local old = entry.Cache[key]
    if old ~= value and typeof(value) == "Color3" and typeof(old) == "Color3" and old.R == value.R and old.G == value.G and old.B == value.B then return end
    if old ~= value then
        entry.Cache[key] = value
        entry.Object[key] = value
    end
end

local function SetPosition(entry, x, y)
    local cache = entry.Cache
    if cache.PX ~= x or cache.PY ~= y then
        cache.PX, cache.PY = x, y
        entry.Object.Position = Vector2.new(x, y)
    end
end

local function SetSize(entry, w, h)
    local cache = entry.Cache
    if cache.SW ~= w or cache.SH ~= h then
        cache.SW, cache.SH = w, h
        entry.Object.Size = Vector2.new(w, h)
    end
end

function Window:Transform(x, y)
    local row = self.RowScale
    if row then
        x = self.RowX + (x - self.RowX) * row
        y = self.RowY + (y - self.RowY) * row
    end
    local scale = self.Scale
    if scale == 1 then return x, y end
    local ox, oy = self.X + self.Width / 2, self.Y + self.Height / 2
    return ox + (x - ox) * scale, oy + (y - oy) * scale
end

function Window:Rect(x, y, w, h, color, corner, z, filled, alpha)
    local entry = self:Draw("Square")
    local scale = self.Scale * (self.RowScale or 1)
    x, y = self:Transform(x, y)
    w, h = w * scale, h * scale
    if corner then corner *= scale end
    SetPosition(entry, Round(x), Round(y))
    SetSize(entry, Round(math.max(w, 0)), Round(math.max(h, 0)))
    Set(entry, "Color", color)
    Set(entry, "Filled", filled ~= false)
    Set(entry, "Corner", corner or 0)
    Set(entry, "Thickness", 1)
    Set(entry, "Transparency", (alpha or 1) * self.DrawAlpha)
    Set(entry, "ZIndex", z or 100)
    Set(entry, "Visible", true)
end

function Window:Text(text, x, y, size, color, z)
    local entry = self:Draw("Text")
    x, y = self:Transform(x, y)
    Set(entry, "Text", text)
    Set(entry, "Size", Round(size * self.Scale * (self.RowScale or 1)))
    Set(entry, "Font", self.Font)
    Set(entry, "Color", color)
    Set(entry, "Outline", false)
    Set(entry, "Center", false)
    Set(entry, "Transparency", self.DrawAlpha)
    Set(entry, "ZIndex", z or 105)
    SetPosition(entry, Round(x), Round(y))
    Set(entry, "Visible", true)
end

function Window:Hover(x, y, w, h)
    local m = self.Mouse
    return m.X >= x and m.X < x + w and m.Y >= y and m.Y < y + h
end

function Window:Clicked(x, y, w, h)
    return self.Mouse.Clicked and not self.Blocked and self:Hover(x, y, w, h)
end

local function Fit(text, width, size)
    local limit = math.max(1, math.floor(width / (size * .55)))
    if #text <= limit then return text end
    return string.sub(text, 1, math.max(1, limit - 2)) .. ".."
end

local function Run(callback, ...)
    if not callback then return end
    local ok, err = pcall(callback, ...)
    if not ok then print("[MatchaUI] callback failed: " .. tostring(err)) end
end

local controlHeights = {toggle = 26, slider = 36, dropdown = 26, color = 26, keybind = 26, button = 28, label = 20}

local drawers = {}

drawers.toggle = function(self, c, x, y, w)
    local on = self.Flags[c.Flag] == true
    local hovered = self:Hover(x - 6, y, w + 12, 26) and not self.Blocked
    c.HoverAnim = Approach(c.HoverAnim or 0, if hovered then 1 else 0, self.Dt, 20)
    if c.HoverAnim > 0 then self:Rect(x - 6, y, w + 12, 26, theme.Hover, 8, 102, true, c.HoverAnim) end
    self:Text(Fit(c.Name, w - 50, 13), x, y + 6, 13, theme.Text)
    c.Anim = Approach(c.Anim, if on then 1 else 0, self.Dt, 18)
    local a = EaseOut(c.Anim)
    local sx = x + w - 30
    self:Rect(sx, y + 6, 30, 14, LerpColor(theme.Off, theme.Accent, a), 7, 103)
    self:Rect(sx + 2 + 16 * a, y + 8, 10, 10, LerpColor(theme.Text, theme.Main, a), 5, 104)
    if self:Clicked(x - 6, y, w + 12, 26) then self:set(c.Flag, not on) end
end

drawers.slider = function(self, c, x, y, w)
    local o = c.Options
    local value = tonumber(self.Flags[c.Flag]) or o.Min
    local text = string.format(o.Format or (if o.Float then "%.2f" else "%d"), value)
    self:Text(Fit(c.Name, w - 60, 13), x, y + 2, 13, theme.Text)
    self:Text(text, x + w - TextWidth(text, 12), y + 3, 12, theme.Sub)
    local frac = Approach(c.Anim, math.clamp((value - o.Min) / math.max(o.Max - o.Min, 1e-6), 0, 1), self.Dt, 22)
    c.Anim = frac
    self:Rect(x, y + 24, w, 4, theme.Off, 2, 103)
    self:Rect(x, y + 24, w * frac, 4, theme.Accent, 2, 104)
    self:Rect(x + w * frac - 5, y + 21, 10, 10, theme.AccentBright, 5, 105)
    if self:Clicked(x - 4, y + 15, w + 8, 20) then self.Drag = {Kind = "slider", Control = c, X = x, W = w} end
end

drawers.dropdown = function(self, c, x, y, w)
    local values = c.Options.Values
    if type(values) == "function" then values = values(self) end
    local boxWidth = math.min(170, w * .5)
    local bx = x + w - boxWidth
    self:Text(Fit(c.Name, w - boxWidth - 10, 13), x, y + 7, 13, theme.Text)
    local open = self.Open and self.Open.Control == c
    self:Rect(bx, y + 3, boxWidth, 22, if open or self:Hover(bx, y + 3, boxWidth, 22) then theme.Hover else theme.Main, 8, 103)
    self:Rect(bx, y + 3, boxWidth, 22, theme.Off, 8, 104, false)
    self:Text(Fit(tostring(self.Flags[c.Flag] or ""), boxWidth - 26, 12), bx + 8, y + 7, 12, theme.Text)
    self:Text(if open then "^" else "v", bx + boxWidth - 15, y + 6, 12, theme.Sub)
    if self:Clicked(bx, y + 3, boxWidth, 22) then
        if open then
            self.Open = nil
        else
            self.Open = {Kind = "dropdown", Control = c, Values = values, X = bx, Y = y + 27, W = boxWidth, H = #values * 22 + 4}
        end
    end
end

drawers.color = function(self, c, x, y, w)
    local value = self.Flags[c.Flag]
    self:Text(Fit(c.Name, w - 50, 13), x, y + 7, 13, theme.Text)
    local sx = x + w - 36
    self:Rect(sx, y + 6, 36, 16, value, 5, 103)
    self:Rect(sx, y + 6, 36, 16, theme.Off, 5, 104, false)
    if self:Clicked(sx - 4, y, 44, 28) then
        if self.Open and self.Open.Control == c then
            self.Open = nil
        else
            self.Open = {Kind = "color", Control = c, X = x + w - 230, Y = y + 28, W = 230, H = 118}
        end
    end
end

drawers.keybind = function(self, c, x, y, w)
    local listening = self.Listening and self.Listening.Control == c
    local text = if listening then "..." else Library.KeyName(self.Flags[c.Flag])
    local chipWidth = TextWidth(text, 11) + 18
    local cx = x + w - chipWidth
    self:Text(Fit(c.Name, w - chipWidth - 10, 13), x, y + 7, 13, theme.Text)
    self:Rect(cx, y + 4, chipWidth, 18, if listening then theme.Accent else theme.Main, 9, 103)
    self:Rect(cx, y + 4, chipWidth, 18, theme.Off, 9, 104, false)
    self:Text(text, cx + 9, y + 7, 11, if listening then theme.Main else theme.Sub)
    if self:Clicked(cx - 4, y, chipWidth + 8, 28) and not listening then
        local ignore = {}
        for vk = 1, 254 do
            if iskeypressed(vk) then ignore[vk] = true end
        end
        self.Listening = {Control = c, Ignore = ignore, Since = os.clock()}
    end
end

drawers.button = function(self, c, x, y, w)
    local hovered = self:Hover(x, y + 2, w, 24) and not self.Blocked
    c.HoverAnim = Approach(c.HoverAnim or 0, if hovered then 1 else 0, self.Dt, 20)
    c.Flash = Approach(c.Flash or 0, 0, self.Dt, 8)
    local fill = LerpColor(LerpColor(theme.Main, theme.Hover, c.HoverAnim), theme.Accent, c.Flash)
    self:Rect(x, y + 2, w, 24, fill, 9, 103)
    self:Rect(x, y + 2, w, 24, LerpColor(theme.Off, theme.Accent, c.HoverAnim), 9, 104, false)
    local text = Fit(c.Name, w - 16, 13)
    self:Text(text, x + (w - TextWidth(text, 13)) / 2, y + 7, 13, LerpColor(theme.Text, theme.Main, c.Flash))
    if self:Clicked(x, y + 2, w, 24) then
        c.Flash = 1
        Run(c.Options.Callback, self)
    end
end

drawers.label = function(self, c, x, y, w)
    local o = c.Options
    local text = if o.Label then tostring(o.Label(self)) else tostring(o.Text or c.Name)
    local size = o.Size or 12
    text = Fit(text, w, size)
    local tx = if o.Center then x + (w - TextWidth(text, size)) / 2 else x
    self:Text(text, tx, y + 4, size, if o.Accent then theme.Accent else theme.Sub)
end

function Window:DrawPopup(open, interactive)
    open.Anim = Approach(open.Anim or 0, if interactive then 1 else 0, self.Dt, 16)
    local e = EaseOut(open.Anim)
    self.DrawAlpha = self.Alpha * e
    local c = open.Control
    if open.Kind == "dropdown" then
        local height = math.max(open.H * e, 6)
        self:Rect(open.X, open.Y, open.W, height, theme.Main, 8, 110)
        self:Rect(open.X, open.Y, open.W, height, theme.Off, 8, 111, false)
        local current = self.Flags[c.Flag]
        for i, value in open.Values do
            local iy = open.Y + 2 + (i - 1) * 22
            if iy + 20 > open.Y + height then break end
            local hovered = interactive and self:Hover(open.X + 2, iy, open.W - 4, 20)
            if hovered or value == current then
                self:Rect(open.X + 2, iy, open.W - 4, 20, if value == current then theme.Panel else theme.Hover, 6, 112)
            end
            self:Text(Fit(tostring(value), open.W - 16, 13), open.X + 8, iy + 3, 13, if value == current then theme.AccentBright else theme.Text, 113)
            if self.Mouse.Clicked and hovered then
                self.Open = nil
                self:set(c.Flag, value)
            end
        end
    elseif open.Kind == "color" then
        local value = self.Flags[c.Flag]
        local channels = {value.R, value.G, value.B}
        open = {X = open.X, Y = open.Y - 8 * (1 - e), W = open.W, H = open.H}
        local names = {"R", "G", "B"}
        local tints = {theme.Red, theme.Green, theme.Blue}
        self:Rect(open.X, open.Y, open.W, open.H, theme.Main, 8, 110)
        self:Rect(open.X, open.Y, open.W, open.H, theme.Off, 8, 111, false)
        for i = 1, 3 do
            local ry = open.Y + 10 + (i - 1) * 24
            local tx, tw = open.X + 28, 150
            c.ChannelAnim = c.ChannelAnim or {}
            channels[i] = Approach(c.ChannelAnim[i], channels[i], self.Dt, 22)
            c.ChannelAnim[i] = channels[i]
            self:Text(names[i], open.X + 12, ry, 12, theme.Sub, 113)
            self:Rect(tx, ry + 6, tw, 4, theme.Off, 2, 112)
            self:Rect(tx, ry + 6, tw * channels[i], 4, tints[i], 2, 113)
            self:Rect(tx + tw * channels[i] - 5, ry + 3, 10, 10, theme.Text, 5, 114)
            self:Text(tostring(Round(channels[i] * 255)), tx + tw + 10, ry, 12, theme.Text, 113)
            if interactive and self.Mouse.Clicked and self:Hover(tx - 4, ry, tw + 8, 16) then
                self.Drag = {Kind = "channel", Control = c, Channel = i, X = tx, W = tw}
            end
        end
        local hex = string.format("#%02X%02X%02X", Round(value.R * 255), Round(value.G * 255), Round(value.B * 255))
        self:Text(hex, open.X + 12, open.Y + 88, 12, theme.Sub, 113)
        self:Rect(open.X + open.W - 76, open.Y + 85, 64, 20, value, 6, 112)
        self:Rect(open.X + open.W - 76, open.Y + 85, 64, 20, theme.Off, 6, 113, false)
    end
    self.DrawAlpha = self.Alpha
    return open.Anim
end

function Window:DrawOpen()
    if self.LastOpen and self.LastOpen ~= self.Open then self.Closing = self.LastOpen end
    self.LastOpen = self.Open
    if self.Closing and self:DrawPopup(self.Closing, false) <= 0 then self.Closing = nil end
    if self.Open then self:DrawPopup(self.Open, true) end
end

function Window:UpdateDrag()
    local drag = self.Drag
    if not drag then return end
    local m = self.Mouse
    if not m.Down then
        if drag.Kind == "window" or drag.Kind == "resize" then self.Dirty = os.clock() end
        self.Drag = nil
        return
    end
    if drag.Kind == "window" then
        self.X, self.Y = m.X - drag.OX, m.Y - drag.OY
    elseif drag.Kind == "resize" then
        self.Width = math.max(460, m.X - self.X + drag.OX)
        self.Height = math.max(320, m.Y - self.Y + drag.OY)
    elseif drag.Kind == "slider" then
        local o = drag.Control.Options
        local frac = math.clamp((m.X - drag.X) / drag.W, 0, 1)
        local value = o.Min + frac * (o.Max - o.Min)
        local step = o.Step or (if o.Float then .01 else 1)
        value = math.clamp(math.floor(value / step + .5) * step, o.Min, o.Max)
        self:set(drag.Control.Flag, value)
    elseif drag.Kind == "channel" then
        local value = self.Flags[drag.Control.Flag]
        local channels = {value.R, value.G, value.B}
        channels[drag.Channel] = math.clamp((m.X - drag.X) / drag.W, 0, 1)
        self:set(drag.Control.Flag, Color3.new(channels[1], channels[2], channels[3]))
    end
end

function Window:UpdateListening()
    local listen = self.Listening
    if not listen then return end
    if self.Mouse.Clicked and os.clock() - listen.Since > .05 then
        self.Listening = nil
        return
    end
    for vk = 2, 254 do
        if not genericModifiers[vk] then
            local held = iskeypressed(vk)
            if held and not listen.Ignore[vk] then
                self.Listening = nil
                self:set(listen.Control.Flag, if vk == 0x1B then 0 else vk)
                return
            elseif not held then
                listen.Ignore[vk] = nil
            end
        end
    end
end

function Window:DrawWindow()
    local x, y, w, h = self.X, self.Y, self.Width, self.Height
    local m = self.Mouse

    self.Blocked = not self.Visible
    local open = self.Open
    if open and m.Clicked and not self:Hover(open.X, open.Y, open.W, open.H) then
        self.Open = nil
        self.Blocked = true
    elseif open and self:Hover(open.X, open.Y, open.W, open.H) then
        self.Blocked = true
    end
    if self.Drag then self.Blocked = true end

    if self:Clicked(x + w - 14, y + h - 14, 14, 14) then
        self.Drag = {Kind = "resize", OX = x + w - m.X, OY = y + h - m.Y}
        self.Blocked = true
    elseif self:Clicked(x, y, sidebarWidth, 54) or self:Clicked(x + sidebarWidth, y, w - sidebarWidth - 46, 40) then
        self.Drag = {Kind = "window", OX = m.X - x, OY = m.Y - y}
        self.Blocked = true
    end

    self:Rect(x - 6, y - 3, w + 12, h + 12, Color3.new(0, 0, 0), 20, 97, true, .10)
    self:Rect(x - 3, y - 1, w + 6, h + 6, Color3.new(0, 0, 0), 17, 98, true, .18)
    self:Rect(x - 1, y - 1, w + 2, h + 2, theme.Off, 15, 99, false, .55)
    self:Rect(x, y, w, h, theme.Main, 14, 100)
    self:Rect(x + sidebarWidth, y + 12, 1, h - 24, theme.Off, 0, 101)

    self:Text(self.Title, x + 18, y + 13, 17, theme.Text)
    if self.Subtitle ~= "" then self:Text(self.Subtitle, x + 18, y + 33, 11, theme.Sub) end
    self:Rect(x + 14, y + 54, sidebarWidth - 28, 1, theme.Off, 0, 101, true, .6)

    local ty = y + 62
    for i, tab in self.Tabs do
        local selected = tab == self.CurrentTab
        local hovered = self:Hover(x + 8, ty, sidebarWidth - 16, 26) and not self.Blocked
        if selected then
            self.TabAnim = Approach(self.TabAnim, i, self.Dt, 18)
        elseif hovered then
            self:Rect(x + 8, ty, sidebarWidth - 16, 26, theme.Hover, 9, 102)
        end
        self:Text(Fit(tab.Name, sidebarWidth - 40, 13), x + 22, ty + 6, 13, if selected then theme.Text else theme.Sub)
        if self:Clicked(x + 8, ty, sidebarWidth - 16, 26) and not selected then
            self.CurrentTab = tab
            self.Open = nil
            self.SwitchAt = os.clock()
        end
        ty += 29
    end
    if self.TabAnim then
        local sy = y + 62 + (self.TabAnim - 1) * 29
        self:Rect(x + 8, sy, sidebarWidth - 16, 26, theme.Panel, 9, 102)
        self:Rect(x + 8, sy + 6, 3, 14, theme.Accent, 1, 103)
    end

    local version = "V" .. tostring(self.Version)
    local versionWidth = TextWidth(version, 11) + 16
    self:Rect(x + 12, y + h - 34, versionWidth, 22, theme.Off, 8, 101, false)
    self:Text(version, x + 20, y + h - 29, 11, theme.Sub)

    local cx, cw = x + sidebarWidth + 12, w - sidebarWidth - 24
    local tab = self.CurrentTab
    local unloadX = x + w - 34
    local unloadHovered = self:Hover(unloadX, y + 12, 22, 22) and not self.Blocked
    self:Rect(unloadX, y + 12, 22, 22, if unloadHovered then theme.Red else theme.Panel, 8, 102)
    self:Text("U", unloadX + 7, y + 16, 12, if unloadHovered then theme.Main else theme.Sub)
    if self:Clicked(unloadX, y + 12, 22, 22) then
        self:destroy()
        return
    end

    if not tab then return end
    self:Text(tab.Name, cx + 2, y + 12, 17, theme.Text)

    local chipX = cx
    for i, section in tab.Sections do
        local label = string.upper(section.Name)
        local chipWidth = TextWidth(label, 11) + 26
        local selected = i == tab.Current
        local hovered = self:Hover(chipX, y + 38, chipWidth, 20) and not self.Blocked
        self:Rect(chipX, y + 38, chipWidth, 20, if hovered and not selected then theme.Hover else theme.Panel, 10, 102)
        self:Text(label, chipX + 13, y + 42, 11, if selected then theme.Main else theme.Sub, 105)
        if selected then
            tab.ChipX = Approach(tab.ChipX, chipX - cx, self.Dt, 18)
            tab.ChipW = Approach(tab.ChipW, chipWidth, self.Dt, 18)
        end
        if self:Clicked(chipX, y + 38, chipWidth, 20) and not selected then
            tab.Current = i
            self.Open = nil
            self.SwitchAt = os.clock()
        end
        chipX += chipWidth + 6
    end
    if tab.ChipX then self:Rect(cx + tab.ChipX, y + 38, tab.ChipW, 20, theme.Accent, 10, 103) end

    local py, ph = y + headerHeight, h - headerHeight - footerHeight
    self:Rect(cx, py, cw, ph, theme.Panel, 12, 101)
    self:Rect(cx, py, cw, ph, theme.Off, 12, 102, false, .45)

    local section = tab.Sections[tab.Current]
    local count = 0
    if section then
        local switch = EaseOut((os.clock() - self.SwitchAt) / .2)
        self.DrawAlpha = self.Alpha * switch
        local rx, rw, ry, bottom = cx + 12, cw - 24, py + 8 + (1 - switch) * 10, py + ph - 6
        local blocked = self.Blocked
        for _, c in section.Controls do
            local shown = not c.Show or c.Show(self)
            if shown then count += 1 end
            if c.SeenFrame ~= self.Frame - 1 then c.Appear = nil end
            c.SeenFrame = self.Frame
            c.Appear = Approach(c.Appear, if shown then 1 else 0, self.Dt, 16)
            if c.Appear > 0 then
                local e = EaseOut(c.Appear)
                local height = controlHeights[c.Type] or 28
                if c.Type == "label" and c.Options.Height then height = c.Options.Height end
                if ry + height <= bottom then
                    local centreY = ry + height / 2
                    self.DrawAlpha = self.Alpha * switch * e
                    if e < 1 then self.RowScale, self.RowX, self.RowY = .7 + .3 * e, rx + rw / 2, centreY end
                    self.Blocked = blocked or not shown or e < 1
                    drawers[c.Type](self, c, rx, ry, rw)
                    self.RowScale = nil
                end
                ry += (height + 4) * e
            end
        end
        self.Blocked = blocked
        self.DrawAlpha = self.Alpha
    end

    if self.Footer ~= "" then self:Text(self.Footer, cx + 2, y + h - 21, 11, theme.Sub) end
    local options = count .. " options"
    self:Text(options, cx + cw - TextWidth(options, 11) - 2, y + h - 21, 11, theme.Sub)
    self:Rect(x + w - 9, y + h - 9, 3, 3, theme.Off, 1, 101)
    self:Rect(x + w - 14, y + h - 9, 3, 3, theme.Off, 1, 101)
    self:Rect(x + w - 9, y + h - 14, 3, 3, theme.Off, 1, 101)

    self:DrawOpen()
end

function Window:Step()
    local m = self.Mouse
    self.Frame = (self.Frame or 0) + 1
    local now = os.clock()
    self.Dt = math.min(now - (self.LastStep or now), .1)
    self.LastStep = now
    if not self.MouseObject then
        local player = Players.LocalPlayer
        self.MouseObject = player and player:GetMouse()
    end
    local mouse = self.MouseObject
    local held = ismouse1pressed() and isrbxactive()
    m.Clicked = held and not m.Down
    m.Down = held
    if mouse then m.X, m.Y = mouse.X, mouse.Y end

    local menuKey = self.Flags.__menukey or self.MenuKey
    local keyDown = menuKey ~= 0 and isrbxactive() and iskeypressed(menuKey)
    if keyDown and not self.MenuKeyDown and not self.Listening then
        self.Visible = not self.Visible
        self.Open, self.Drag = nil, nil
    end
    self.MenuKeyDown = keyDown

    self.Fade = math.clamp(self.Fade + (if self.Visible then 1 else -1) * self.Dt / .18, 0, 1)
    self.Alpha = EaseOut(self.Fade)
    self.Scale = .9 + .1 * self.Alpha
    self.DrawAlpha = self.Alpha

    self.Used.Square, self.Used.Text = 0, 0
    if self.Visible then
        self:UpdateListening()
        self:UpdateDrag()
    end
    if self.Fade > 0 then self:DrawWindow() end
    if not self.Alive then return end
    if self.Fade > 0 or not self.AllHidden then
        for kind, pool in self.Pools do
            for i = self.Used[kind] + 1, #pool do Set(pool[i], "Visible", false) end
        end
        self.AllHidden = self.Fade <= 0
    end

    if self.BlockInput then
        local block = self.Visible and (self.Drag ~= nil or self.Open ~= nil or self:Hover(self.X, self.Y, self.Width, self.Height))
        if block ~= self.InputBlocked then
            self.InputBlocked = block
            setrobloxinput(not block)
        end
    end

    if self.Dirty and os.clock() - self.Dirty > 1 then self:SaveConfig() end
end

function Window:start()
    local settings = self:tab("Settings"):section("Menu")
    settings:keybind({Name = "Menu key", Flag = "__menukey", Default = self.MenuKey})
    settings:button({Name = "Save config", Callback = function(window) window:SaveConfig() end})
    settings:button({Name = "Unload", Callback = function(window) window:destroy() end})

    for name, callbacks in self.Listeners do
        for _, callback in callbacks do Run(callback, self.Flags[name]) end
    end

    task.spawn(function()
        while self.Alive do
            self:Step()
            task.wait(if self.Visible or self.Fade > 0 then 1 / 60 else 1 / 20)
        end
    end)
    return self
end

function Window:destroy()
    if not self.Alive then return end
    self.Alive = false
    if self.Dirty then self:SaveConfig() end
    for _, pool in self.Pools do
        for _, entry in pool do entry.Object:Remove() end
    end
    self.Pools = {Square = {}, Text = {}}
    if self.InputBlocked then setrobloxinput(true) end
    if _G.MatchaUIWindows and _G.MatchaUIWindows[self.Folder] == self then _G.MatchaUIWindows[self.Folder] = nil end
    Run(self.OnUnload)
end

_G.MatchaUILib = Library
return Library

]==]
local uiLoaded, uiError = pcall(function() loadstring(uiSource)() end)
if not uiLoaded then print("[Kaelis] UI failed to load: " .. tostring(uiError)) end
local UILib = _G.MatchaUILib
if UILib then
    local window = UILib.new({Title = "Kaelis", Subtitle = "Violence District", Version = "2.0", Folder = "AndrisMatchaVD", Footer = "Matcha", BlockInput = true})
    moonwalk.Window = window
    window.OnUnload = function()
        if Running() then
            _G.KaelisSupervisor = nil -- closed from the menu, so do not restart
            guard.Unload("menu unloaded")
        end
    end

    local function Bool(setter)
        return function(v) setter(v == true) end
    end

    local mainTab = window:tab("Main")
    local main = mainTab:section("Main")
    main:toggle({Name = "Auto skill check", Flag = "vd_skill", Default = bAutoSkillCheck, Callback = Bool(function(v) bAutoSkillCheck = v end)})
    main:toggle({Name = "Auto drop pallet on killer", Flag = "vd_auto_pallet", Default = bAutoPallet, Callback = Bool(function(v) bAutoPallet = v end)})
    main:toggle({Name = "Auto crouch (against Abysswalker)", Flag = "vd_crouch2", Default = bAutoCrouch, Callback = Bool(function(v) bAutoCrouch = v end)})
    main:toggle({Name = "Moonwalk", Flag = "vd_moonwalk", Default = moonwalk.Enabled, Callback = Bool(function(v) moonwalk.Enabled = v end)})
    main:dropdown({Name = "Moonwalk mode", Flag = "vd_moonwalk_mode", Values = {"Blatant", "Legit"}, Default = "Blatant", Callback = function(v)
        moonwalk.Mode = if v == "Legit" then "Legit" else "Blatant"
    end})
    main:keybind({Name = "Moonwalk bind", Flag = "vd_moonwalk_kb", Default = moonwalk.DefaultKey, Show = function(w) return w:get("vd_moonwalk_mode") == "Legit" end})
    main:toggle({Name = "Hide flashlight blind", Flag = "vd_blind", Default = world.Blind.Enabled, Callback = Bool(function(v) world.Blind.Enabled = v end)})

    local parrying = mainTab:section("React parry")
    parrying:toggle({Name = "React parry", Flag = "vd_parry2", Default = bAutoParry, Callback = Bool(function(v) bAutoParry = v end)})
    parrying:toggle({Name = "Visualize react parry", Flag = "vd_parry_range", Default = bShowParryRange, Callback = Bool(function(v) bShowParryRange = v end)})
    parrying:keybind({Name = "React parry key (optional)", Flag = "vd_parry_kb", Default = 0})
    parrying:dropdown({Name = "React parry key mode", Flag = "vd_parry_kb_mode", Values = {"Toggle", "Hold"}, Default = "Toggle", Callback = function(v)
        parryTuning.Hold = v == "Hold"
    end})
    parrying:slider({Name = "Killer prediction (s)", Flag = "vd_parry_predict", Min = 0, Max = .5, Float = true, Default = parryTuning.Prediction, Callback = function(v)
        parryTuning.Prediction = math.clamp(tonumber(v) or .1, 0, .5)
    end})
    parrying:slider({Name = "Range (studs)", Flag = "vd_parry_dist", Min = 2, Max = 15, Float = true, Step = .1, Format = "%.1f", Default = parryTuning.Range, Callback = function(v)
        parryTuning.Range = math.clamp(tonumber(v) or 6.9, 2, 15)
    end})
    parrying:slider({Name = "Humanize (max ms)", Flag = "vd_parry_humanize", Min = 0, Max = 200, Default = parryTuning.HumanizeMs, Callback = function(v)
        parryTuning.HumanizeMs = math.clamp(tonumber(v) or 40, 0, 200)
    end})
    parrying:slider({Name = "Ignore killer near window (studs)", Flag = "vd_parry_vault", Min = 0, Max = 10, Float = true, Step = .5, Format = "%.1f", Default = parryTuning.VaultMargin, Callback = function(v)
        parryTuning.VaultMargin = math.clamp(tonumber(v) or 5, 0, 10)
    end})

    local aiming = mainTab:section("Veil aimbot")
    aiming:toggle({Name = "Veil aimbot", Flag = "vd_veil_aim", Default = world.VeilAim.Enabled, Callback = Bool(function(v) world.VeilAim.Enabled = v end)})
    aiming:keybind({Name = "Aimbot key (hold)", Flag = "vd_veil_kb", Default = 0x06})
    world.VeilAim.KeyHeld = function() return window:keyHeld("vd_veil_kb") end
    aiming:slider({Name = "Aimbot FOV (degrees)", Flag = "vd_veil_fov", Min = 5, Max = 180, Default = world.VeilAim.Fov, Callback = function(v)
        world.VeilAim.Fov = math.clamp(tonumber(v) or 30, 5, 180)
    end})
    aiming:slider({Name = "Aimbot speed", Flag = "vd_veil_aimspeed", Min = .05, Max = 1, Float = true, Default = world.VeilAim.Speed, Callback = function(v)
        world.VeilAim.Speed = math.clamp(tonumber(v) or 1, .05, 1)
    end})

    local vaulting = mainTab:section("Fast vault")
    vaulting:toggle({Name = "Always fast vault", Flag = "vd_vault", Default = vault.Enabled, Show = function() return vault.Ready == true end, Callback = Bool(function(v) vault.Enabled = v end)})
    local function VaultReady() return vault.Ready == true end
    vaulting:slider({Name = "Approach angle", Flag = "vd_vault_angle", Min = 0, Max = 180, Step = 5, Format = "%d deg", Default = vault.Angle, Show = VaultReady, Callback = function(v)
        vault.Angle = math.clamp(tonumber(v) or 180, 0, 180)
    end})
    vaulting:button({Name = "Scan for always fast vault", Callback = function()
        if vault.ScanNow then vault.ScanNow() end
    end})

    local visualTab = window:tab("Visual")
    local esp = visualTab:section("ESP")
    esp:toggle({Name = "Generator ESP", Flag = "vd_gen", Default = bGeneratorESP, Callback = Bool(function(v) bGeneratorESP = v end)})
    esp:toggle({Name = "Kicked generator color", Flag = "vd_kicked", Default = bKickedColor, Callback = Bool(function(v) bKickedColor = v end)})
    esp:toggle({Name = "Pallet ESP", Flag = "vd_pal", Default = bPalletESP, Callback = Bool(function(v) bPalletESP = v end)})
    esp:toggle({Name = "Window ESP", Flag = "vd_win", Default = bWindowESP, Callback = Bool(function(v) bWindowESP = v end)})
    esp:toggle({Name = "Bear trap ESP", Flag = "vd_trap", Default = bTrapESP, Callback = Bool(function(v) bTrapESP = v end)})
    esp:toggle({Name = "Cure zombie skeleton ESP", Flag = "vd_zombie", Default = bZombieESP, Callback = Bool(function(v) bZombieESP = v end)})
    esp:toggle({Name = "Pumpkin ESP", Flag = "vd_pumpkin", Default = bPumpkinESP, Callback = Bool(function(v) bPumpkinESP = v end)})
    esp:toggle({Name = "Veil dagger trajectory", Flag = "vd_dagger2", Default = bDaggerTrajectory, Callback = Bool(function(v) bDaggerTrajectory = v end)})
    esp:toggle({Name = "Info HUD", Flag = "vd_hud", Default = bInfoHud, Callback = Bool(function(v) bInfoHud = v end)})

    local highlighting = visualTab:section("Highlighting")
    highlighting:slider({Name = "Highlight render distance", Flag = "vd_hl_dist", Min = 25, Max = 1000, Step = 25, Default = highlightDistance, Callback = function(v)
        highlightDistance = math.clamp(tonumber(v) or 1000, 25, 1000)
    end})
    highlighting:toggle({Name = "Highlight fill", Flag = "vd_hl_fill", Default = bHighlightFill, Callback = Bool(function(v) bHighlightFill = v end)})
    highlighting:toggle({Name = "Highlight outline", Flag = "vd_hl_outline", Default = bHighlightOutline, Callback = Bool(function(v) bHighlightOutline = v end)})

    local colors = visualTab:section("Colors")
    colors:color({Name = "Generator", Flag = "vd_gen_col", Default = generatorColor, Callback = function(c) generatorColor = c end})
    colors:color({Name = "Completed generator", Flag = "vd_gen_done", Default = completedColor, Callback = function(c) completedColor = c end})
    colors:color({Name = "Kicked generator", Flag = "vd_kicked_col", Default = regressingColor, Callback = function(c) regressingColor = c end})
    colors:color({Name = "Pallet", Flag = "vd_pal_col", Default = palletColor, Callback = function(c) palletColor = c end})
    colors:color({Name = "Window", Flag = "vd_win_col", Default = windowColor, Callback = function(c) windowColor = c end})
    colors:color({Name = "Bear trap", Flag = "vd_trap_col", Default = trapColor, Callback = function(c) trapColor = c end})
    colors:color({Name = "Cure zombie", Flag = "vd_zombie_col", Default = zombieColor, Callback = function(c) zombieColor = c end})
    colors:color({Name = "Pumpkin", Flag = "vd_pumpkin_col", Default = pumpkinColor, Callback = function(c) pumpkinColor = c end})
    colors:color({Name = "Enemy dagger start", Flag = "vd_dagger_start", Default = daggerColor, Callback = function(c)
        daggerColor = c
        RebuildDaggerGradient()
    end})
    colors:color({Name = "Enemy dagger end", Flag = "vd_dagger_end", Default = daggerEndColor, Callback = function(c)
        daggerEndColor = c
        RebuildDaggerGradient()
    end})
    colors:color({Name = "React parry range", Flag = "vd_parry_col", Default = parryRangeColor, Callback = function(c) parryRangeColor = c end})

    window:start()
else
    print("[Kaelis] UI library failed to load, running without a menu")
end

_G.MatchaVDConnection = RunService.RenderStepped:Connect(function()
    if Running() then Render() end
end)

do
    local info = _G.MatchaVDInfo or {}
    local sources = {}
    if info.Finder then sources[#sources + 1] = "OffsetFinder" end
    if info.Web then sources[#sources + 1] = "web" end
    if info.Cache then sources[#sources + 1] = "cache" end
    local line = "[Kaelis] loaded | offsets: " .. (if #sources > 0 then table.concat(sources, " + ") else "none")
    if info.Stale then line ..= " (for an older Roblox version)" end
    if info.OldFinder then line ..= " (run OffsetFinder again, its file is outdated)" end
    local notes = {}
    if info.Fallbacks then notes[#notes + 1] = "parry/crouch/dagger use fallbacks" end
    if not (Offset("Humanoid", "AutoRotate") or Offset("*", "AutoRotate")) then notes[#notes + 1] = "moonwalk off" end
    if #notes > 0 then line ..= " | " .. table.concat(notes, ", ") end
    print(line)
end

end -- Kaelis

-- Starts the script once the game is fully loaded and starts it again whenever it shuts itself down
-- (new round, teleport, rebuilt services), so it never has to be executed by hand again.
local supervisor = {}
_G.KaelisSupervisor = supervisor

local function GameReady()
    local ok, result = pcall(function()
        return game.GameId == 6739698191 and game.JobId ~= "" and game:GetService("Players").LocalPlayer ~= nil and workspace.CurrentCamera ~= nil
    end)
    return ok and result == true
end

task.spawn(function()
    local crashes, first = 0, true
    while _G.KaelisSupervisor == supervisor do
        local needed, stable, waited = if first then 1 else 3, 0, 0
        while _G.KaelisSupervisor == supervisor and stable < needed and waited < 180 do
            if GameReady() then stable += 1 else stable = 0 end
            if stable < needed then
                task.wait(.5)
                waited += .5
            end
        end
        if _G.KaelisSupervisor ~= supervisor then return end
        first = false
        local started = tick()
        local ok, err = pcall(Kaelis)
        if not ok then
            print("[Kaelis] failed to start: " .. tostring(err))
            _G.MatchaVDRunId = nil
        end
        local runId = _G.MatchaVDRunId
        while _G.KaelisSupervisor == supervisor and runId ~= nil and _G.MatchaVDRunId == runId do task.wait(.5) end
        if _G.KaelisSupervisor ~= supervisor then return end
        if tick() - started > 30 then crashes = 0 else crashes += 1 end
        task.wait(math.min(crashes * 3, 20))
    end
end)

else
    print("Not in Violence District")
end
