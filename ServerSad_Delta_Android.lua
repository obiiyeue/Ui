-- ServerSad / RelaxHub - Delta Android refactor 2.0
-- Full standalone source. No downloaded UI, dynamic payload or required extra file.
-- Game-specific data was retained from the supplied legacy script, NOT verified against live servers.
-- All automation starts OFF. Server permissions, cooldowns and purchases remain server-controlled.
-- Optional executor APIs are checked at the point of use. See Settings > Diagnostics.
-- Validation: Luau compilation + API-shaped mocks only; NOT live-tested on Delta/Android.

local VERSION = "2.0.0"
local ENV = _G
if type(getgenv) == "function" then
    local ok, value = pcall(getgenv)
    if ok and type(value) == "table" then ENV = value end
end
local SESSION_KEY = "__ServerSad_Delta_Android_v2"
local previous = ENV[SESSION_KEY]
if type(previous) == "table" and type(previous.Destroy) == "function" then
    pcall(function() previous:Destroy() end)
end
if not game or not game.GetService then error("Run this file inside the Roblox client.") end
local S: any = {}
for _, name in ipairs({"Players", "RunService", "TweenService", "UserInputService", "ReplicatedStorage", "Workspace", "Lighting", "HttpService", "TeleportService", "GuiService"}) do
    S[name] = game:GetService(name)
end
local started = os.clock()
while not game:IsLoaded() and os.clock() - started < 30 do task.wait(0.1) end
while not S.Players.LocalPlayer and os.clock() - started < 45 do task.wait(0.1) end
local P = S.Players.LocalPlayer
if not P then error("LocalPlayer is unavailable after 45 seconds. Join a game and run again.") end
local places = {
    [2753915549] = {"bf", 1, "Blox Fruits / Sea 1"},
    [4442272183] = {"bf", 2, "Blox Fruits / Sea 2"},
    [7449423635] = {"bf", 3, "Blox Fruits / Sea 3"},
    [4520749081] = {"kl", 1, "King Legacy / Sea 1"},
    [6381829480] = {"kl", 2, "King Legacy / Sea 2"},
    [5931540094] = {"kl", 0, "King Legacy / Golden Arena"},
}
local place = places[game.PlaceId] or {"unknown", 0, "Place chua duoc ho tro"}
local C: any = {
    weapon = "", bossWeapon = "", combatWeapon = "", accessory = "", player = "",
    questMode = "Auto", boss = "", itemBoss = "", destination = "", shop = "", raid = "Flame",
    autoQuest = true, hopAbsent = false, attackDistance = 7, tweenSpeed = 240,
    attackInterval = 0.25, skillInterval = 2, masteryHealth = 30, mobRange = 400,
    statBatch = 3, statMelee = false, statDefense = false, statSword = false,
    statGun = false, statFruit = false, skillZ = false, skillX = false, skillC = false, skillV = false,
    espPlayers = false, espChests = false, espFruits = false, espFlowers = false,
    flySpeed = 45, walkSpeed = 32, jumpPower = 65, waterHeight = 0,
    lockLevel = 2050, lockAction = "Stop", code = "", webhook = "", webhookUsername = false,
}
if type(_G.SelectWeapon) == "string" then C.weapon = _G.SelectWeapon end
local R: any = {
    alive = true, version = VERSION, config = C, kind = place[1], sea = place[2], placeName = place[3],
    jobs = {}, jobOrder = {}, connections = {}, disposers = {}, logs = {}, patches = {},
    pending = {}, nextRemoteAt = 0, remoteTimes = {}, actionBusy = {}, actionGeneration = 0,
    motion = nil, motionWanted = 0, moveOwner = nil, status = "San sang", ui = nil,
    fps = 0, cooldowns = {}, visited = {[game.JobId] = true}, hopBusy = false,
}
ENV[SESSION_KEY] = R
local A: any = {}
local UI: any = {controls = {}, tabs = {}, order = {}, selected = nil, modalConnections = {}}
R.ui = UI

function A.path(root, ...)
    for _, name in ipairs({...}) do
        if not root then return nil end
        root = root:FindFirstChild(name)
    end
    return root
end
function A.value(root, name, fallback)
    local v = root and root:FindFirstChild(name)
    if v and v:IsA("ValueBase") then return v.Value end
    return fallback
end
function A.character()
    local char = P.Character
    if not char then return nil end
    local h = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if h and root and h.Health > 0 and root:IsA("BasePart") then return char, h, root end
    return nil
end
function A.part(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj end
    return obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Handle")
        or (obj:IsA("Model") and obj.PrimaryPart) or obj:FindFirstChildWhichIsA("BasePart", true)
end
function A.cf(value)
    if typeof(value) == "CFrame" then return value end
    if typeof(value) == "Vector3" then return CFrame.new(value) end
    if type(value) == "table" and #value >= 3 then return CFrame.new(value[1], value[2], value[3]) end
    local part = typeof(value) == "Instance" and A.part(value)
    if part then return part.CFrame end
    error("Dich den khong co CFrame hop le.")
end
function A.level()
    local data = R.kind == "bf" and P:FindFirstChild("Data") or P:FindFirstChild("PlayerStats")
    return tonumber(A.value(data, R.kind == "bf" and "Level" or "lvl", nil))
end
function A.normalize(text)
    local s = tostring(text or ""):lower():gsub("%s*%[.-%]", ""):gsub("%s+", " ")
    s = s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("posessed", "possessed")
    return s
end
function A.matches(actual, expected)
    if actual == expected then return true end
    if A.normalize(actual) ~= A.normalize(expected) then return false end
    if R.kind == "kl" then
        local la = tostring(actual):match("%[Lv%.%s*(%d+)")
        local lb = tostring(expected):match("%[Lv%.%s*(%d+)")
        if la and lb and la ~= lb then return false end
    end
    return true
end
function A.textHas(text, needle)
    return A.normalize(text):find(A.normalize(needle), 1, true) ~= nil
end
function A.finite(n, lo, hi, fallback)
    n = tonumber(n)
    if not n or n ~= n or math.abs(n) == math.huge then return fallback end
    return math.clamp(n, lo, hi)
end
function A.trace(err)
    local text = tostring(err)
    if debug and debug.traceback then return debug.traceback(text, 2) end
    return text
end
function R:Log(level, text)
    text = tostring(text):gsub("https://[^%s]+", "[URL da an]")
    if #text > 700 then text = text:sub(1, 700) end
    local row = {time = os.date("%H:%M:%S"), level = level, text = text}
    table.insert(self.logs, row)
    if #self.logs > 100 then table.remove(self.logs, 1) end
    if level == "ERROR" or level == "WARN" then warn("[ServerSad] " .. text) end
    if UI.logChanged then UI:logChanged() end
end
function R:Notice(text, level)
    self:Log(level or "INFO", text)
    if UI.notice then UI:notice(text) end
end
function R:Connect(signal, fn, bag)
    local connection = signal:Connect(function(...)
        if not self.alive then return end
        local ok, err = xpcall(fn, A.trace, ...)
        if not ok then self:Log("ERROR", "Event: " .. tostring(err)) end
    end)
    table.insert(bag or self.connections, connection)
    return connection
end
function R:DisconnectBag(bag)
    for _, c in ipairs(bag) do pcall(function() c:Disconnect() end) end
    table.clear(bag)
end
function R:Patch(group, obj, property, value)
    if not obj then return false end
    local bucket = self.patches[group]
    if not bucket then bucket = setmetatable({}, {__mode = "k"}); self.patches[group] = bucket end
    local props = bucket[obj]
    if not props then props = {}; bucket[obj] = props end
    if not props[property] then
        local ok, old = pcall(function() return obj[property] end)
        if not ok then return false end
        props[property] = {value = old}
    end
    local ok = pcall(function() obj[property] = value end)
    return ok
end
function R:Restore(group)
    local bucket = self.patches[group]
    if not bucket then return end
    for obj, properties in pairs(bucket) do
        for property, old in pairs(properties) do pcall(function() obj[property] = old.value end) end
    end
    self.patches[group] = nil
end
function R:Active(ctx)
    if not self.alive then return false end
    if not ctx then return true end
    if ctx.action then return ctx.generation == self.actionGeneration end
    local j = self.jobs[ctx.id]
    return j ~= nil and j.enabled and j.generation == ctx.generation
end
function R:Cool(key, seconds)
    local now = os.clock()
    if now < (self.cooldowns[key] or 0) then return false end
    self.cooldowns[key] = now + seconds
    return true
end
function R:Register(id, title, interval, group, tick, validate, onStop)
    assert(not self.jobs[id], "Duplicate job: " .. id)
    self.jobs[id] = {id = id, title = title, interval = interval or 0.3, group = group,
        tick = tick, validate = validate, onStop = onStop, enabled = false,
        generation = 0, busy = false, nextAt = 0, errors = 0, data = {}, status = "Tat"}
    table.insert(self.jobOrder, id)
end
function R:SetJob(id, enabled)
    local j = assert(self.jobs[id], "Unknown job: " .. tostring(id))
    enabled = enabled == true
    if j.enabled == enabled then return true end
    if enabled and not self.alive then return false end
    if enabled and j.validate then
        local ok, reason = pcall(j.validate)
        if not ok or reason == false then
            self:Notice(j.title .. ": " .. (ok and "Chua du dieu kien." or tostring(reason)), "WARN")
            return false
        end
    end
    if enabled and j.group then
        for _, otherId in ipairs(self.jobOrder) do
            local other = self.jobs[otherId]
            if otherId ~= id and other.enabled and other.group == j.group then self:SetJob(otherId, false) end
        end
    end
    j.enabled = enabled
    j.generation = j.generation + 1
    j.errors = 0
    j.data = {}
    j.nextAt = 0
    j.status = enabled and "Dang cho..." or "Tat"
    if not enabled then
        for ticket in pairs(self.pending) do
            if ticket.owner and ticket.owner.id == id then
                ticket.cancelled = true
                if task.cancel and ticket.thread then pcall(task.cancel, ticket.thread) end
            end
        end
        if self.moveOwner == id then self:CancelMove() end
        if j.onStop then
            local ok, err = pcall(j.onStop)
            if not ok then self:Log("WARN", j.title .. " / cleanup: " .. tostring(err)) end
        end
    end
    if UI.refresh then UI:refresh() end
    return true
end
function R:Call(ctx, remote, cooldown, ...)
    if not self:Active(ctx) then return nil, "Cancelled" end
    if not remote or not (remote:IsA("RemoteFunction") or remote:IsA("RemoteEvent")) then
        error("Remote khong ton tai/khong dung loai. Cau truc game co the da thay doi.")
    end
    local args = table.pack(...)
    local function keyPart(value)
        return type(value) == "string" and value or typeof(value)
    end
    local key = remote:GetFullName() .. ":" .. keyPart(args[1]) .. ":" .. keyPart(args[2])
    local now = os.clock()
    local count = 0
    for _ in pairs(self.pending) do count = count + 1 end
    if count >= 2 or now < self.nextRemoteAt or now < (self.remoteTimes[key] or 0) then return nil, "Throttled" end
    self.nextRemoteAt = now + 0.18
    self.remoteTimes[key] = now + (cooldown or 1)
    if remote:IsA("RemoteEvent") then
        local ok, err = pcall(function() remote:FireServer(table.unpack(args, 1, args.n)) end)
        if not ok then error("FireServer: " .. tostring(err)) end
        return true, nil
    end
    local ticket = {done = false, owner = ctx, deadline = now + 8}
    self.pending[ticket] = true
    ticket.thread = task.spawn(function()
        ticket.ok, ticket.result = pcall(function() return remote:InvokeServer(table.unpack(args, 1, args.n)) end)
        ticket.done = true
    end)
    while self:Active(ctx) and not ticket.cancelled and not ticket.done and os.clock() < ticket.deadline do task.wait(0.05) end
    self.pending[ticket] = nil
    if not ticket.done then
        if task.cancel then pcall(task.cancel, ticket.thread) end
        if ticket.cancelled or not self:Active(ctx) then return nil, "Cancelled" end
        error("InvokeServer timeout (8s): " .. tostring(args[1]))
    end
    if not self:Active(ctx) then return nil, "Cancelled" end
    if not ticket.ok then error("InvokeServer: " .. tostring(ticket.result)) end
    return true, ticket.result
end
function A.commRemote()
    local folder = S.ReplicatedStorage:FindFirstChild("Remotes")
    return folder and (folder:FindFirstChild("CommF_") or folder:FindFirstChild("CommF"))
end
function R:Comm(ctx, cooldown, ...)
    return self:Call(ctx, A.commRemote(), cooldown, ...)
end
function A.needBF(sea, level)
    assert(R.kind == "bf", "Chi dung trong Blox Fruits.")
    assert(not sea or R.sea == sea, "Can dung Sea " .. tostring(sea) .. ".")
    assert(not level or (A.level() or 0) >= level, "Can level " .. tostring(level) .. ".")
    assert(A.commRemote(), "Chua tim thay Remotes.CommF_. Hay cho game tai xong.")
end
function A.needKL(sea)
    assert(R.kind == "kl", "Chi dung trong King Legacy.")
    assert(sea == nil or R.sea == sea, "Sai Sea / Golden Arena.")
end
function R:Action(id, fn)
    if not self.alive then return end
    if self.actionBusy[id] then self:Notice("Thao tac nay dang cho hoan tat. Hay thu lai sau vai giay."); return end
    self.actionBusy[id] = true
    local ctx = {action = id, generation = self.actionGeneration}
    task.spawn(function()
        local ok, err = xpcall(fn, A.trace, ctx)
        self.actionBusy[id] = nil
        if not ok and self:Active(ctx) then self:Notice(tostring(err), "ERROR") end
    end)
end
function R:CancelMove()
    if self.motion then pcall(function() self.motion.tween:Cancel(); self.motion.root.AssemblyLinearVelocity = Vector3.zero end) end
    self.motion = nil
    self.motionWanted = 0
    self.moveOwner = nil
    if self.hold then self.hold:Destroy(); self.hold = nil end
    if self.holdAttachment then self.holdAttachment:Destroy(); self.holdAttachment = nil end
end
function R:Move(ctx, destination)
    if not self:Active(ctx) then return false end
    local _, h, root = A.character()
    if not root then return false end
    local cf = A.cf(destination)
    self.moveOwner = ctx and ctx.id or "manual"
    self.motionWanted = os.clock()
    if h.Sit then h.Sit = false end
    if not self.hold or self.hold.Parent ~= root then
        if self.hold then self.hold:Destroy() end
        if self.holdAttachment then self.holdAttachment:Destroy() end
        self.holdAttachment = Instance.new("Attachment")
        self.holdAttachment.Name = "SS_MoveAttachment"
        self.holdAttachment.Parent = root
        self.hold = Instance.new("LinearVelocity")
        self.hold.Name = "SS_MoveHold"
        self.hold.Attachment0 = self.holdAttachment
        self.hold.RelativeTo = Enum.ActuatorRelativeTo.World
        self.hold.MaxForce = 1000000
        self.hold.VectorVelocity = Vector3.zero
        self.hold.Parent = root
    end
    local distance = (root.Position - cf.Position).Magnitude
    if distance <= 4 then
        if self.motion then self.motion.tween:Cancel(); self.motion = nil end
        return true
    end
    local old = self.motion
    if old and old.root == root and (old.target.Position - cf.Position).Magnitude < 3
        and old.tween.PlaybackState == Enum.PlaybackState.Playing then return false end
    if old then old.tween:Cancel() end
    local duration = math.max(0.05, distance / C.tweenSpeed)
    local tween = S.TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = cf})
    self.motion = {tween = tween, target = cf, root = root}
    tween:Play()
    return false
end
function R:StopAll()
    self.actionGeneration = self.actionGeneration + 1
    self.armedTravelUntil = nil
    for _, id in ipairs(self.jobOrder) do self:SetJob(id, false) end
    C.espPlayers, C.espChests, C.espFruits, C.espFlowers = false, false, false, false
    C.hopAbsent = false
    self.hopGeneration = (self.hopGeneration or 0) + 1
    for ticket in pairs(self.pending) do
        ticket.cancelled = true
        if task.cancel and ticket.thread then pcall(task.cancel, ticket.thread) end
    end
    table.clear(self.pending)
    self:CancelMove()
    if A.releaseInputs then A.releaseInputs() end
    local groups = {}
    for group in pairs(self.patches) do table.insert(groups, group) end
    for _, group in ipairs(groups) do self:Restore(group) end
    for _, object in ipairs(self.clothingCreated or {}) do pcall(function() object:Destroy() end) end
    self.clothingCreated = {}
    self.status = "Da dung tat ca tac vu"
    if UI.closeModal then UI:closeModal() end
    if UI.refresh then UI:refresh() end
end
function R:Destroy()
    if not self.alive then return end
    self:StopAll()
    self.alive = false
    self:DisconnectBag(self.connections)
    self:DisconnectBag(UI.modalConnections)
    for ticket in pairs(self.pending) do
        if task.cancel and ticket.thread then pcall(task.cancel, ticket.thread) end
    end
    table.clear(self.pending)
    for _, fn in ipairs(self.disposers) do pcall(fn) end
    local groups = {}
    for group in pairs(self.patches) do table.insert(groups, group) end
    for _, group in ipairs(groups) do self:Restore(group) end
    if UI.gui then UI.gui:Destroy() end
    if ENV[SESSION_KEY] == self then ENV[SESSION_KEY] = nil end
end

local CAP: any = {}
function A.executorFunction(name)
    local candidate = ENV[name]
    if type(candidate) == "function" then return candidate end
    return nil
end
-- Explicit global lookups: executors may supply functions through an environment metatable.
CAP.click = type(fireclickdetector) == "function" and fireclickdetector or A.executorFunction("fireclickdetector")
CAP.touch = type(firetouchinterest) == "function" and firetouchinterest or A.executorFunction("firetouchinterest")
CAP.prompt = type(fireproximityprompt) == "function" and fireproximityprompt or A.executorFunction("fireproximityprompt")
CAP.signal = type(firesignal) == "function" and firesignal or A.executorFunction("firesignal")
CAP.gethui = type(gethui) == "function" and gethui or A.executorFunction("gethui")
CAP.request = (type(request) == "function" and request) or (type(http_request) == "function" and http_request)
    or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
    or (type(ENV.http) == "table" and type(ENV.http.request) == "function" and ENV.http.request)
    or A.executorFunction("request") or A.executorFunction("http_request")
CAP.read = type(readfile) == "function" and readfile or A.executorFunction("readfile")
CAP.write = type(writefile) == "function" and writefile or A.executorFunction("writefile")
CAP.isfile = type(isfile) == "function" and isfile or A.executorFunction("isfile")
CAP.clipboard = type(setclipboard) == "function" and setclipboard or A.executorFunction("setclipboard")
R.capabilities = CAP
pcall(function() CAP.vim = game:GetService("VirtualInputManager") end)
pcall(function() CAP.vu = game:GetService("VirtualUser") end)
pcall(function() S.CoreGui = game:GetService("CoreGui") end)

function R:Http(ctx, options)
    assert(self:Active(ctx), "HTTP cancelled")
    local count = 0
    for _ in pairs(self.pending) do count = count + 1 end
    assert(count < 4, "Qua nhieu yeu cau I/O dang cho. Thu lai sau.")
    local ticket = {done = false, deadline = os.clock() + 12, owner = ctx}
    self.pending[ticket] = true
    ticket.thread = task.spawn(function()
        ticket.ok, ticket.result = pcall(function()
            if CAP.request then return CAP.request(options) end
            assert(options.Method == "GET", "Executor khong co request/http_request cho POST.")
            return {StatusCode = 200, Body = game:HttpGet(options.Url)}
        end)
        ticket.done = true
    end)
    while self:Active(ctx) and not ticket.cancelled and not ticket.done and os.clock() < ticket.deadline do task.wait(0.05) end
    self.pending[ticket] = nil
    if not ticket.done then
        if task.cancel then pcall(task.cancel, ticket.thread) end
        error((not ticket.cancelled and self:Active(ctx)) and "HTTP timeout (12s)." or "HTTP cancelled.")
    end
    assert(self:Active(ctx), "HTTP cancelled")
    assert(ticket.ok, "HTTP request failed; kiem tra mang va quyen Executor.")
    local response = ticket.result
    assert(type(response) == "table", "HTTP response khong hop le.")
    local status = tonumber(response.StatusCode or response.Status) or 0
    assert(status >= 200 and status < 300, "HTTP status " .. tostring(status))
    return response.Body or "", status
end
function R:Hop(ctx, lowPopulation)
    if not self:Active(ctx) then return false end
    if self.hopBusy or not self:Cool("serverHop", 20) then
        if ctx and ctx.action and self:Cool("hopBusyNotice", 3) then self:Notice("Dang hop / con trong backoff 20 giay. Thu lai sau.") end
        return false
    end
    self.hopBusy = true
    local generation = self.hopGeneration or 0
    local ok, err = xpcall(function()
        local cursor, seenCursor, candidates = "", {}, {}
        for _ = 1, 4 do
            if not self:Active(ctx) or generation ~= (self.hopGeneration or 0) then return end
            local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
            if cursor ~= "" then url = url .. "&cursor=" .. S.HttpService:UrlEncode(cursor) end
            local body = self:Http(ctx, {Url = url, Method = "GET"})
            local data = S.HttpService:JSONDecode(body)
            assert(type(data) == "table" and type(data.data) == "table", "Danh sach server khong hop le.")
            for _, server in ipairs(data.data) do
                if type(server.id) == "string" and server.id ~= game.JobId and not self.visited[server.id]
                    and tonumber(server.playing) and tonumber(server.maxPlayers) and server.playing < server.maxPlayers then
                    table.insert(candidates, server)
                end
            end
            local nextCursor = data.nextPageCursor
            if #candidates > 0 or type(nextCursor) ~= "string" or nextCursor == "" or seenCursor[nextCursor] then break end
            seenCursor[nextCursor] = true
            cursor = nextCursor
            task.wait(1)
        end
        if not self:Active(ctx) or generation ~= (self.hopGeneration or 0) then return end
        if #candidates == 0 then self:Notice("Chua tim thay server con cho trong toi da 4 trang.", "WARN"); return end
        table.sort(candidates, function(a,b) return a.playing < b.playing end)
        local selected = candidates[lowPopulation and 1 or math.random(1, #candidates)]
        self.visited[selected.id] = true
        self:Notice("Dang yeu cau chuyen server. Sau teleport, chay lai tep / dung Auto Execute cua Delta.")
        S.TeleportService:TeleportToPlaceInstance(game.PlaceId, selected.id, P)
    end, A.trace)
    self.hopBusy = false
    if not ok and self:Active(ctx) then error(err) end
    return ok
end
function R:MaybeHop(ctx, delay)
    if not C.hopAbsent then return end
    ctx.state.missingSince = ctx.state.missingSince or os.clock()
    if os.clock() - ctx.state.missingSince >= (delay or 25) then self:Hop(ctx, false) end
end


-- Static locations/commands retained from the supplied file. Live server data is not assumed.
local D: any = {quests = {bf = {}, kl = {}}, bosses = {}, teleports = {bf = {}, kl = {}}}
table.insert(D.quests.bf, {sea = 1, min = 1, mob = "Bandit [Lv. 5]", name = "Bandit", quest = "BanditQuest1", stage = 1, npc = {1061.66699, 16.5166187, 1544.52905}, spawn = {1199.31287, 52.2717781, 1536.91516}})
table.insert(D.quests.bf, {sea = 1, min = 10, mob = "Monkey [Lv. 14]", name = "Monkey", quest = "JungleQuest", stage = 1, npc = {-1604.12012, 36.8521118, 154.23732}, spawn = {-1772.4093017578, 60.860641479492, 54.872589111328}})
table.insert(D.quests.bf, {sea = 1, min = 15, mob = "Gorilla [Lv. 20]", name = "Gorilla", quest = "JungleQuest", stage = 2, npc = {-1604.12012, 36.8521118, 154.23732}, spawn = {-1223.52808, 6.27936459, -502.292664}})
table.insert(D.quests.bf, {sea = 1, min = 30, mob = "Pirate [Lv. 35]", name = "Pirate", quest = "BuggyQuest1", stage = 1, npc = {-1139.59717, 4.75205183, 3825.16211}, spawn = {-1219.32324, 4.75205183, 3915.63452}})
table.insert(D.quests.bf, {sea = 1, min = 40, mob = "Brute [Lv. 45]", name = "Brute", quest = "BuggyQuest1", stage = 2, npc = {-1139.59717, 4.75205183, 3825.1621}, spawn = {-1146.49646, 96.0936813, 4312.1333}})
table.insert(D.quests.bf, {sea = 1, min = 60, mob = "Desert Bandit [Lv. 60]", name = "Desert Bandit", quest = "DesertQuest", stage = 1, npc = {897.031128, 6.43846416, 4388.9716}, spawn = {932.788818, 6.4503746, 4488.24609}})
table.insert(D.quests.bf, {sea = 1, min = 75, mob = "Desert Officer [Lv. 70]", name = "Desert Officer", quest = "DesertQuest", stage = 2, npc = {897.031128, 6.43846416, 4388.9716}, spawn = {1580.03198, 4.61375761, 4366.86426}})
table.insert(D.quests.bf, {sea = 1, min = 90, mob = "Snow Bandit [Lv. 90]", name = "Snow Bandit", quest = "SnowQuest", stage = 1, npc = {1384.14001, 87.272789, -1297.06482}, spawn = {1370.24316, 102.403511, -1411.52905}})
table.insert(D.quests.bf, {sea = 1, min = 100, mob = "Snowman [Lv. 100]", name = "Snowman", quest = "SnowQuest", stage = 2, npc = {1384.14001, 87.272789, -1297.06482}, spawn = {1370.24316, 102.403511, -1411.52905}})
table.insert(D.quests.bf, {sea = 1, min = 120, mob = "Chief Petty Officer [Lv. 120]", name = "Chief Petty Officer", quest = "MarineQuest2", stage = 1, npc = {-5035.0835, 28.6520386, 4325.29443}, spawn = {-4882.8623, 22.6520386, 4255.53516}})
table.insert(D.quests.bf, {sea = 1, min = 150, mob = "Sky Bandit [Lv. 150]", name = "Sky Bandit", quest = "SkyQuest", stage = 1, npc = {-4841.83447, 717.669617, -2623.96436}, spawn = {-4970.74219, 294.544342, -2890.11353}})
table.insert(D.quests.bf, {sea = 1, min = 175, mob = "Dark Master [Lv. 175]", name = "Dark Master", quest = "SkyQuest", stage = 2, npc = {-4841.83447, 717.669617, -2623.96436}, spawn = {-5220.58594, 430.693298, -2278.17456}})
table.insert(D.quests.bf, {sea = 1, min = 225, mob = "Toga Warrior [Lv. 225]", name = "Toga Warrior", quest = "ColosseumQuest", stage = 1, npc = {-1576.11743, 7.38933945, -2983.30762}, spawn = {-1779.97583, 44.6077499, -2736.35474}})
table.insert(D.quests.bf, {sea = 1, min = 275, mob = "Gladiator [Lv. 275]", name = "Gladiator", quest = "ColosseumQuest", stage = 2, npc = {-1576.11743, 7.38933945, -2983.30762}, spawn = {-1274.75903, 58.1895943, -3188.16309}})
table.insert(D.quests.bf, {sea = 1, min = 300, mob = "Military Soldier [Lv. 300]", name = "Military Soldier", quest = "MagmaQuest", stage = 1, npc = {-5316.55859, 12.2370615, 8517.2998}, spawn = {-5363.01123, 41.5056877, 8548.47266}})
table.insert(D.quests.bf, {sea = 1, min = 330, mob = "Military Spy [Lv. 330]", name = "Military Spy", quest = "MagmaQuest", stage = 2, npc = {-5316.55859, 12.2370615, 8517.2998}, spawn = {-5787.99023, 120.864456, 8762.25293}})
table.insert(D.quests.bf, {sea = 1, min = 375, mob = "Fishman Warrior [Lv. 375]", name = "Fishman Warrior", quest = "FishmanQuest", stage = 1, npc = {61122.5625, 18.4716396, 1568.16504}, spawn = {61163.8515625, 5.3073043823242, 1819.7841796875}})
table.insert(D.quests.bf, {sea = 1, min = 400, mob = "Fishman Commando [Lv. 400]", name = "Fishman Commando", quest = "FishmanQuest", stage = 2, npc = {61122.5625, 18.4716396, 1568.16504}, spawn = {61163.8515625, 5.3073043823242, 1819.7841796875}})
table.insert(D.quests.bf, {sea = 1, min = 450, mob = "God's Guard [Lv. 450]", name = "God's Guard", quest = "SkyExp1Quest", stage = 1, npc = {-4721.71436, 845.277161, -1954.20105}, spawn = {-4716.95703, 853.089722, -1933.925427}})
table.insert(D.quests.bf, {sea = 1, min = 475, mob = "Shanda [Lv. 475]", name = "Shanda", quest = "SkyExp1Quest", stage = 2, npc = {-7863.63672, 5545.49316, -379.826324}, spawn = {-7685.12354, 5601.05127, -443.171509}})
table.insert(D.quests.bf, {sea = 1, min = 525, mob = "Royal Squad [Lv. 525]", name = "Royal Squad", quest = "SkyExp2Quest", stage = 1, npc = {-7902.66895, 5635.96387, -1411.71802}, spawn = {-7685.02051, 5606.87842, -1442.729}})
table.insert(D.quests.bf, {sea = 1, min = 550, mob = "Royal Soldier [Lv. 550]", name = "Royal Soldier", quest = "SkyExp2Quest", stage = 2, npc = {-7902.66895, 5635.96387, -1411.71802}, spawn = {-7864.44775, 5661.94092, -1708.22351}})
table.insert(D.quests.bf, {sea = 1, min = 625, mob = "Galley Pirate [Lv. 625]", name = "Galley Pirate", quest = "FountainQuest", stage = 1, npc = {5254.60156, 38.5011406, 4049.69678}, spawn = {5595.06982, 41.5013695, 3961.47095}})
table.insert(D.quests.bf, {sea = 1, min = 650, mob = "Galley Captain [Lv. 650]", name = "Galley Captain", quest = "FountainQuest", stage = 2, npc = {5254.60156, 38.5011406, 4049.69678}, spawn = {5658.5752, 38.5361786, 4928.93506}})
table.insert(D.quests.bf, {sea = 2, min = 700, mob = "Raider [Lv. 700]", name = "Raider", quest = "Area1Quest", stage = 1, npc = {-424.080078, 73.0055847, 1836.91589}, spawn = {-737.026123, 39.1748352, 2392.57959}})
table.insert(D.quests.bf, {sea = 2, min = 725, mob = "Mercenary [Lv. 725]", name = "Mercenary", quest = "Area1Quest", stage = 2, npc = {-424.080078, 73.0055847, 1836.91589}, spawn = {-973.731995, 95.8733215, 1836.46936}})
table.insert(D.quests.bf, {sea = 2, min = 775, mob = "Swan Pirate [Lv. 775]", name = "Swan Pirate", quest = "Area2Quest", stage = 1, npc = {632.698608, 73.1055908, 918.666321}, spawn = {970.369446, 142.653198, 1217.3667}})
table.insert(D.quests.bf, {sea = 2, min = 875, mob = "Marine Lieutenant [Lv. 875]", name = "Marine Lieutenant", quest = "MarineQuest3", stage = 1, npc = {-2442.65015, 73.0511475, -3219.11523}, spawn = {-2442.65015, 73.0511475, -3219.11523}})
table.insert(D.quests.bf, {sea = 2, min = 900, mob = "Marine Captain [Lv. 900]", name = "Marine Captain", quest = "MarineQuest3", stage = 2, npc = {-2442.65015, 73.0511475, -3219.11523}, spawn = {-1868.67688, 73.0011826, -3321.66333}})
table.insert(D.quests.bf, {sea = 2, min = 950, mob = "Zombie [Lv. 950]", name = "Zombie", quest = "ZombieQuest", stage = 1, npc = {-5492.79395, 48.5151672, -793.710571}, spawn = {-5634.83838, 126.067039, -697.665039}})
table.insert(D.quests.bf, {sea = 2, min = 975, mob = "Vampire [Lv. 975]", name = "Vampire", quest = "ZombieQuest", stage = 2, npc = {-5492.79395, 48.5151672, -793.710571}, spawn = {-6030.32031, 6.4377408, -1313.5564}})
table.insert(D.quests.bf, {sea = 2, min = 1000, mob = "Snow Trooper [Lv. 1000]", name = "Snow Trooper", quest = "SnowMountainQuest", stage = 1, npc = {604.964966, 401.457062, -5371.69287}, spawn = {535.893433, 401.457062, -5329.6958}})
table.insert(D.quests.bf, {sea = 2, min = 1050, mob = "Winter Warrior [Lv. 1050]", name = "Winter Warrior", quest = "SnowMountainQuest", stage = 2, npc = {604.964966, 401.457062, -5371.69287}, spawn = {1223.7417, 454.575226, -5170.02148}})
table.insert(D.quests.bf, {sea = 2, min = 1100, mob = "Lab Subordinate [Lv. 1100]", name = "Lab Subordinate", quest = "IceSideQuest", stage = 1, npc = {-6060.10693, 15.9868021, -4904.7876}, spawn = {-5769.2041, 37.9288292, -4468.38721}})
table.insert(D.quests.bf, {sea = 2, min = 1125, mob = "Horned Warrior [Lv. 1125]", name = "Horned Warrior", quest = "IceSideQuest", stage = 2, npc = {-6060.10693, 15.9868021, -4904.7876}, spawn = {-6400.85889, 24.7645149, -5818.63574}})
table.insert(D.quests.bf, {sea = 2, min = 1175, mob = "Magma Ninja [Lv. 1175]", name = "Magma Ninja", quest = "FireSideQuest", stage = 1, npc = {-5431.09473, 15.9868021, -5296.53223}, spawn = {-5496.65576, 58.6890411, -5929.76855}})
table.insert(D.quests.bf, {sea = 2, min = 1200, mob = "Lava Pirate [Lv. 1200]", name = "Lava Pirate", quest = "FireSideQuest", stage = 2, npc = {-5431.09473, 15.9868021, -5296.53223}, spawn = {-5169.71729, 34.1234779, -4669.73633}})
table.insert(D.quests.bf, {sea = 2, min = 1350, mob = "Arctic Warrior [Lv. 1350]", name = "Arctic Warrior", quest = "FrostQuest", stage = 1, npc = {5669.43506, 28.2117786, -6482.60107}, spawn = {5995.07471, 57.3188477, -6183.47314}})
table.insert(D.quests.bf, {sea = 2, min = 1375, mob = "Snow Lurker [Lv. 1375]", name = "Snow Lurker", quest = "FrostQuest", stage = 2, npc = {5669.43506, 28.2117786, -6482.60107}, spawn = {5518.00684, 60.5559731, -6828.80518}})
table.insert(D.quests.bf, {sea = 2, min = 1425, mob = "Sea Soldier [Lv. 1425]", name = "Sea Soldier", quest = "ForgottenQuest", stage = 1, npc = {-3052.99097, 236.881363, -10148.1943}, spawn = {-3030.3696289063, 191.13464355469, -9859.7958984375}})
table.insert(D.quests.bf, {sea = 2, min = 1450, mob = "Water Fighter [Lv. 1450]", name = "Water Fighter", quest = "ForgottenQuest", stage = 2, npc = {-3052.99097, 236.881363, -10148.1943}, spawn = {-3436.7727050781, 290.52191162109, -10503.438476563}})
table.insert(D.quests.bf, {sea = 3, min = 1500, mob = "Pirate Millionaire [Lv. 1500]", name = "Pirate Millionaire", quest = "PiratePortQuest", stage = 1, npc = {-290.074677, 42.9034653, 5581.58984}, spawn = {81.164993286133, 43.755737304688, 5724.7021484375}})
table.insert(D.quests.bf, {sea = 3, min = 1525, mob = "Pistol Billionaire [Lv. 1525]", name = "Pistol Billionaire", quest = "PiratePortQuest", stage = 2, npc = {-290.074677, 42.9034653, 5581.58984}, spawn = {81.164993286133, 43.755737304688, 5724.7021484375}})
table.insert(D.quests.bf, {sea = 3, min = 1575, mob = "Dragon Crew Warrior [Lv. 1575]", name = "Dragon Crew Warrior", quest = "AmazonQuest", stage = 1, npc = {5832.83594, 51.6806107, -1101.51563}, spawn = {6241.9951171875, 51.522083282471, -1243.9771728516}})
table.insert(D.quests.bf, {sea = 3, min = 1600, mob = "Dragon Crew Archer [Lv. 1600]", name = "Dragon Crew Archer", quest = "AmazonQuest", stage = 2, npc = {5832.83594, 51.6806107, -1101.51563}, spawn = {6488.9155273438, 383.38375854492, -110.66246032715}})
table.insert(D.quests.bf, {sea = 3, min = 1625, mob = "Female Islander [Lv. 1625]", name = "Female Islander", quest = "AmazonQuest2", stage = 1, npc = {5448.86133, 601.516174, 751.130676}, spawn = {5825.2241210938, 682.89245605469, 704.57958984375}})
table.insert(D.quests.bf, {sea = 3, min = 1650, mob = "Giant Islander [Lv. 1650]", name = "Giant Islander", quest = "AmazonQuest2", stage = 2, npc = {5448.86133, 601.516174, 751.130676}, spawn = {4530.3540039063, 656.75695800781, -131.60952758789}})
table.insert(D.quests.bf, {sea = 3, min = 1700, mob = "Marine Commodore [Lv. 1700]", name = "Marine Commodore", quest = "MarineTreeIsland", stage = 1, npc = {2180.54126, 27.8156815, -6741.5498}, spawn = {2490.0844726563, 190.4232635498, -7160.0502929688}})
table.insert(D.quests.bf, {sea = 3, min = 1725, mob = "Marine Rear Admiral [Lv. 1725]", name = "Marine Rear Admiral", quest = "MarineTreeIsland", stage = 2, npc = {2180.54126, 27.8156815, -6741.5498}, spawn = {3951.3903808594, 229.11549377441, -6912.81640625}})
table.insert(D.quests.bf, {sea = 3, min = 1775, mob = "Fishman Raider [Lv. 1775]", name = "Fishman Raider", quest = "DeepForestIsland3", stage = 1, npc = {-10581.6563, 330.872955, -8761.18652}, spawn = {-10322.400390625, 390.94473266602, -8580.0908203125}})
table.insert(D.quests.bf, {sea = 3, min = 1800, mob = "Fishman Captain [Lv. 1800]", name = "Fishman Captain", quest = "DeepForestIsland3", stage = 2, npc = {-10581.6563, 330.872955, -8761.18652}, spawn = {-11194.541992188, 442.02795410156, -8608.806640625}})
table.insert(D.quests.bf, {sea = 3, min = 1825, mob = "Forest Pirate [Lv. 1825]", name = "Forest Pirate", quest = "DeepForestIsland", stage = 1, npc = {-13234.04, 331.488495, -7625.40137}, spawn = {-13225.809570313, 428.19387817383, -7753.1245117188}})
table.insert(D.quests.bf, {sea = 3, min = 1850, mob = "Mythological Pirate [Lv. 1850]", name = "Mythological Pirate", quest = "DeepForestIsland", stage = 2, npc = {-13234.04, 331.488495, -7625.40137}, spawn = {-13869.172851563, 564.95251464844, -7084.4135742188}})
table.insert(D.quests.bf, {sea = 3, min = 1900, mob = "Jungle Pirate [Lv. 1900]", name = "Jungle Pirate", quest = "DeepForestIsland2", stage = 1, npc = {-12680.3818, 389.971039, -9902.01953}, spawn = {-11982.221679688, 376.32522583008, -10451.415039063}})
table.insert(D.quests.bf, {sea = 3, min = 1925, mob = "Musketeer Pirate [Lv. 1925]", name = "Musketeer Pirate", quest = "DeepForestIsland2", stage = 2, npc = {-12680.3818, 389.971039, -9902.01953}, spawn = {-13282.3046875, 496.23684692383, -9565.150390625}})
table.insert(D.quests.bf, {sea = 3, min = 1975, mob = "Reborn Skeleton [Lv. 1975]", name = "Reborn Skeleton", quest = "HauntedQuest1", stage = 1, npc = {-9480.8271484375, 142.13066101074, 5566.0712890625}, spawn = {-8817.880859375, 191.16761779785, 6298.6557617188}})
table.insert(D.quests.bf, {sea = 3, min = 2000, mob = "Living Zombie [Lv. 2000]", name = "Living Zombie", quest = "HauntedQuest1", stage = 2, npc = {-9480.8271484375, 142.13066101074, 5566.0712890625}, spawn = {-10125.234375, 183.94705200195, 6242.013671875}})
table.insert(D.quests.bf, {sea = 3, min = 2025, mob = "Demonic Soul [Lv. 2025]", name = "Demonic Soul", quest = "HauntedQuest2", stage = 1, npc = {-9516.9931640625, 178.00651550293, 6078.4653320313}, spawn = {-9712.03125, 204.69589233398, 6193.322265625}})
table.insert(D.quests.bf, {sea = 3, min = 2050, mob = "Posessed Mummy [Lv. 2050]", name = "Posessed Mummy", quest = "HauntedQuest2", stage = 2, npc = {-9516.9931640625, 178.00651550293, 6078.4653320313}, spawn = {-9545.7763671875, 69.619895935059, 6339.5615234375}})
table.insert(D.quests.kl, {sea = 1, min = 1, mob = "Soldier [Lv. 1]", name = "Soldier", quest = "1", stage = 1, npc = {2277.1884765625, 48.143299102783, -1648.5339355469}, spawn = {2388.6013183594, 350.19408416748, -1578.6862792969}})
table.insert(D.quests.kl, {sea = 1, min = 10, mob = "Clown Pirate [Lv. 10]", name = "Clown Pirate", quest = "10", stage = 10, npc = {2496.5114746094, 48.135684967041, -1771.6900634766}, spawn = {2388.6013183594, 350.19408416748, -1578.6862792969}})
table.insert(D.quests.kl, {sea = 1, min = 20, mob = "Smoky [Lv. 20]", name = "Smoky", quest = "20", stage = 20, npc = {2231.0498046875, 48.153293609619, -1779.0476074219}, spawn = {2293.3962402344, 350.193294525146, -1802.6019287109}})
table.insert(D.quests.kl, {sea = 1, min = 30, mob = "Tashi [Lv. 30]", name = "Tashi", quest = "30", stage = 30, npc = {2011.1265869141, 48.143299102783, -1810.4008789063}, spawn = {2091.3608398438, 350.193294525146, -1928.6489257813}})
table.insert(D.quests.kl, {sea = 1, min = 50, mob = "Clown Pirate [Lv. 50]", name = "Clown Pirate", quest = "50", stage = 50, npc = {4021.25781, 37.8887329, 268.103943}, spawn = {3965.912109375, 395.80511474609, 119.3405380249}})
table.insert(D.quests.kl, {sea = 1, min = 75, mob = "The Clown [Lv. 75]", name = "The Clown", quest = "75", stage = 75, npc = {4260.06592, 69.0870895, 249.896057}, spawn = {4279.83838, 350.8366318, 53.9889946}})
table.insert(D.quests.kl, {sea = 1, min = 145, mob = "Axe-Hand [Lv. 145]", name = "Axe-Hand", quest = "145", stage = 145, npc = {1607.07849, 68.6067047, 1359.05444}, spawn = {1708.06006, 350.6267929, 1412.47498}})
table.insert(D.quests.kl, {sea = 1, min = 180, mob = "Fishman [Lv. 180]", name = "Fishman", quest = "180", stage = 180, npc = {3873.9126, 10.4919758, 3251.1311}, spawn = {3460.4594726563, 487.71597290039, 1550.8977050781}})
table.insert(D.quests.kl, {sea = 1, min = 230, mob = "SharkMan [Lv. 230]", name = "SharkMan", quest = "230", stage = 230, npc = {4291.13379, 10.4919758, 3250.18872}, spawn = {3813.0610351563, 326.03552246094, 1452.6848144531}})
table.insert(D.quests.kl, {sea = 1, min = 250, mob = "Trainer Chef [Lv. 250]", name = "Trainer Chef", quest = "250", stage = 250, npc = {-51.7463303, 49.7374306, -87.7024078}, spawn = {-51.7463303, 350.7374306, -87.7024078}})
table.insert(D.quests.kl, {sea = 1, min = 300, mob = "Dark Leg [Lv. 300]", name = "Dark Leg", quest = "300", stage = 300, npc = {39.4004707, 99.5126801, -47.8512077}, spawn = {96.1493149, 350.94034, -143.488434}})
table.insert(D.quests.kl, {sea = 1, min = 350, mob = "Weapon Man [Lv. 350]", name = "Weapon Man", quest = "350", stage = 350, npc = {-44.2784309, 49.7609177, 115.918266}, spawn = {-103.605598, 350.94034, 233.536148}})
table.insert(D.quests.kl, {sea = 1, min = 400, mob = "Snow Soldier [Lv. 400]", name = "Snow Soldier", quest = "400", stage = 400, npc = {-2851.466796875, 18.111785888672, 1420.4886474609}, spawn = {-2818.3337402344, 350.12328338623, 1470.3162841797}})
table.insert(D.quests.kl, {sea = 1, min = 450, mob = "King Snow [Lv. 450]", name = "King Snow", quest = "450", stage = 450, npc = {-2838.9370117188, 18.091789245605, 1319.8012695313}, spawn = {-2860.3764648438, 350.121784210205, 1293.3358154297}})
table.insert(D.quests.kl, {sea = 1, min = 525, mob = "Candle Man [Lv. 525]", name = "Candle Man", quest = "525", stage = 525, npc = {1731.5385742188, 12.902250289917, 3644.4453125}, spawn = {1761.9046630859, 350.971120834351, 3610.41015625}})
table.insert(D.quests.kl, {sea = 1, min = 625, mob = "Bomb Man [Lv. 625]", name = "Bomb Man", quest = "625", stage = 625, npc = {1520.1804199219, 12.902250289917, 3431.5466308594}, spawn = {1538.6333007813, 350.902250289917, 3397.02734375}})
table.insert(D.quests.kl, {sea = 1, min = 725, mob = "King of Sand [Lv. 725]", name = "King of Sand", quest = "725", stage = 725, npc = {1511.4117431641, 43.04167175293, 3541.400390625}, spawn = {1478.7867431641, 350.56248474121, 3638.8305664063}})
table.insert(D.quests.kl, {sea = 1, min = 800, mob = "Sky Soldier [Lv. 800]", name = "Sky Soldier", quest = "800", stage = 800, npc = {-1251.8015136719, 200.67266845703, 4581.4990234375}, spawn = {-1294.9228515625, 500.30653381348, 4678.55859375}})
table.insert(D.quests.kl, {sea = 1, min = 850, mob = "Ball Man [Lv. 850]", name = "Ball Man", quest = "850", stage = 850, npc = {-818.76123046875, 386.42059326172, 4745.69921875}, spawn = {-790.27984619141, 500.47073364258, 4807.623046875}})
table.insert(D.quests.kl, {sea = 1, min = 900, mob = "Rumble Man [Lv. 900]", name = "Rumble Man", quest = "900", stage = 900, npc = {-861.33489990234, 386.42074584961, 4879.1186523438}, spawn = {-895.37359619141, 500.42074584961, 4946.294921875}})
table.insert(D.quests.kl, {sea = 1, min = 1000, mob = "Soldier [Lv. 1000]", name = "Soldier", quest = "1000", stage = 1000, npc = {8271.4833984375, 11.896879196167, 5437.4653320313}, spawn = {8333.201171875, 350.846879959106, 5465.994140625}})
table.insert(D.quests.kl, {sea = 1, min = 1100, mob = "Leader [Lv. 1100]", name = "Leader", quest = "1100", stage = 1100, npc = {8176.1176757813, 11.846877098083, 5287.4770507813}, spawn = {6152.1225585938, 73.269500732422, 3514.0356445313}})
table.insert(D.quests.kl, {sea = 1, min = 1150, mob = "Pasta [Lv. 1150]", name = "Pasta", quest = "1150", stage = 1150, npc = {7993.27393, 11.8711519, 5765.53076}, spawn = {5622.912109375, 174.02874755859, 4060.2351074219}})
table.insert(D.quests.kl, {sea = 1, min = 1250, mob = "Wolf [Lv. 1250]", name = "Wolf", quest = "1250", stage = 1250, npc = {4210.1782226563, 13.030811309814, 6768.8955078125}, spawn = {4166.5815429688, 500.090654373169, 6898.6127929688}})
table.insert(D.quests.kl, {sea = 1, min = 1325, mob = "Giraffe [Lv. 1325]", name = "Giraffe", quest = "1325", stage = 1325, npc = {4311.3798828125, 13.042789459229, 6978.6538085938}, spawn = {4379.4565429688, 500.090654373169, 6949.353515625}})
table.insert(D.quests.kl, {sea = 1, min = 1400, mob = "Leo [Lv. 1400]", name = "Leo", quest = "1400", stage = 1400, npc = {4312.81640625, 13.059648513794, 7417.8813476563}, spawn = {4391.2377929688, 500.961982727051, 7569.0166015625}})
table.insert(D.quests.kl, {sea = 1, min = 1500, mob = "Zombie [Lv. 1500]", name = "Zombie", quest = "1500", stage = 1500, npc = {-776.28472900391, 47.856597900391, 8478.431640625}, spawn = {-778.30328369141, 500.856491088867, 8537.9267578125}})
table.insert(D.quests.kl, {sea = 1, min = 1600, mob = "Shadow Master [Lv. 1600]", name = "Shadow Master", quest = "1600", stage = 1600, npc = {-793.65240478516, 47.857288360596, 8329.0654296875}, spawn = {-793.65240478516, 500.857288360596, 8329.0654296875}})
table.insert(D.quests.kl, {sea = 1, min = 1750, mob = "New World Pirate [Lv. 1750]", name = "New World Pirate", quest = "1750", stage = 1750, npc = {8601.7705078125, 49.582111358643, 1731.2292480469}, spawn = {8601.7705078125, 500.582111358643, 1731.2292480469}})
table.insert(D.quests.kl, {sea = 1, min = 1800, mob = "Rear Admiral [Lv. 1800]", name = "Rear Admiral", quest = "1800", stage = 1800, npc = {8580.9599609375, 49.578090667725, 1347.4166259766}, spawn = {8580.9599609375, 500.578090667725, 1347.4166259766}})
table.insert(D.quests.kl, {sea = 1, min = 1850, mob = "True Karate Fishman [Lv. 1850]", name = "True Karate Fishman", quest = "1850", stage = 1850, npc = {8555.9892578125, 49.57417678833, 1460.2507324219}, spawn = {8555.9892578125, 500.57417678833, 1460.2507324219}})
table.insert(D.quests.kl, {sea = 1, min = 1925, mob = "Quake Woman [Lv. 1925]", name = "Quake Woman", quest = "1925", stage = 1925, npc = {8242.3994140625, 49.60005569458, 1392.0007324219}, spawn = {8242.3994140625, 500.60005569458, 1392.0007324219}})
table.insert(D.quests.kl, {sea = 1, min = 2000, mob = "Fishman [Lv. 2000]", name = "Fishman", quest = "2000", stage = 2000, npc = {2970.7785644531, 40.2607421875, 13349.877929688}, spawn = {2970.7785644531, 500.2607421875, 13349.877929688}})
table.insert(D.quests.kl, {sea = 1, min = 2050, mob = "Combat Fishman [Lv. 2050]", name = "Combat Fishman", quest = "2050", stage = 2050, npc = {2783.875, 40.24825668335, 13617.719726563}, spawn = {2783.875, 500.24825668335, 13617.719726563}})
table.insert(D.quests.kl, {sea = 1, min = 2100, mob = "Sword Fishman [Lv. 2100]", name = "Sword Fishman", quest = "2100", stage = 2100, npc = {3297.2663574219, 40.275020599365, 13793.421875}, spawn = {3297.2663574219, 500.275020599365, 13793.421875}})
table.insert(D.quests.kl, {sea = 1, min = 2150, mob = "Fishman Soldier [Lv. 2150]", name = "Fishman Soldier", quest = "2150", stage = 2150, npc = {3019.2189941406, 40.270706176758, 13883.921875}, spawn = {3019.2189941406, 350.270706176758, 13883.921875}})
table.insert(D.quests.kl, {sea = 1, min = 2200, mob = "Seasoned Fishman [Lv. 2200]", name = "Seasoned Fishman", quest = "2200", stage = 2200, npc = {2785.8464355469, 40.275859832764, 13820.041992188}, spawn = {2785.8464355469, 350.275859832764, 13820.041992188}})
table.insert(D.quests.kl, {sea = 2, min = 2250, mob = "Beast Pirate [Lv. 2250]", name = "Beast Pirate", quest = "2250", stage = 2250, npc = {558.123962, 75.4188766, -2156.09204}, spawn = {3302.8967285156, 367.02523803711, 91.186454772949}})
table.insert(D.quests.kl, {sea = 2, min = 2300, mob = "Beast Pirate [Lv. 2300]", name = "Beast Pirate", quest = "2300", stage = 2300, npc = {416.176941, 75.386673, -5425.97754}, spawn = {3341.6398925781, 363.15054321289, -270.224609375}})
table.insert(D.quests.kl, {sea = 2, min = 2350, mob = "Snake Man [Lv. 2350]", name = "Snake Man", quest = "2350", stage = 2350, npc = {88.140152, 75.3936996, -5321.16357}, spawn = {2821.0869140625, 228.20420837402, 397.10614013672}})
table.insert(D.quests.kl, {sea = 2, min = 2400, mob = "Bandit Beast Pirate [Lv. 2400]", name = "Bandit Beast Pirate", quest = "2400", stage = 2400, npc = {-2120.31909, 74.9218903, -4906.35107}, spawn = {2700.8044433594, 262.39566040039, -1133.3333740234}})
table.insert(D.quests.kl, {sea = 2, min = 2450, mob = "Powerful Beast Pirate [Lv. 2450]", name = "Powerful Beast Pirate", quest = "2450", stage = 2450, npc = {-2754.46362, 75.4548111, -5289.625}, spawn = {2446.5532226563, 497.23837280273, -650.99859619141}})
table.insert(D.quests.kl, {sea = 2, min = 2500, mob = "Violet Samurai [Lv. 2500]", name = "Violet Samurai", quest = "2500", stage = 2500, npc = {-3022.99292, 75.7534866, -4925.86426}, spawn = {2125.0998535156, 193.43463134766, -1028.8310546875}})
table.insert(D.quests.kl, {sea = 2, min = 2550, mob = "Rabbit Man [Lv. 2550]", name = "Rabbit Man", quest = "2550", stage = 2550, npc = {-1037.83777, 75.6733093, -1947.10742}, spawn = {1638.6165771484, 238.3356628418, -140.75988769531}})
table.insert(D.quests.kl, {sea = 2, min = 2600, mob = "Bat Man [Lv. 2600]", name = "Bat Man", quest = "2600", stage = 2600, npc = {-2710.16284, 75.4078979, -1561.74146}, spawn = {2427.9096679688, 214.50489807129, -285.6096496582}})
table.insert(D.quests.kl, {sea = 2, min = 2650, mob = "Kitsune Samurai [Lv. 2650]", name = "Kitsune Samurai", quest = "2650", stage = 2650, npc = {-2917.12598, 75.457901, -1452.71692}, spawn = {1694.7454833984, 279.47674560547, 132.89778137207}})
table.insert(D.quests.kl, {sea = 2, min = 2700, mob = "Elite Beast Pirate [Lv. 2700]", name = "Elite Beast Pirate", quest = "2700", stage = 2700, npc = {-1042.13416, 75.4581985, 172.622971}, spawn = {2813.0407714844, 137.29498291016, 1433.4289550781}})
table.insert(D.quests.kl, {sea = 2, min = 2750, mob = "Elite Beast Pirate [Lv. 2750]", name = "Elite Beast Pirate", quest = "2750", stage = 2750, npc = {-1051.44336, 75.4359818, -113.772148}, spawn = {2901.4145507813, 189.0565032959, 737.08685302734}})
table.insert(D.quests.kl, {sea = 2, min = 2800, mob = "Bear Man [Lv. 2800]", name = "Bear Man", quest = "2800", stage = 2800, npc = {-387.776123, 75.4327545, 280.899261}, spawn = {3222.7277832031, 137.29498291016, 1384.826171875}})
table.insert(D.quests.kl, {sea = 2, min = 2850, mob = "Magician [Lv. 2850]", name = "Magician", quest = "2850", stage = 2850, npc = {-3519.60156, 75.506752, 1201.35449}, spawn = {1887.2744140625, 145.23045349121, 1004.4313964844}})
table.insert(D.quests.kl, {sea = 2, min = 2900, mob = "Pachy Woman [Lv. 2900]", name = "Pachy Woman", quest = "2900", stage = 2900, npc = {-4334.17969, 75.456749, 1914.44507}, spawn = {1615.6518554688, 185.53813171387, 1583.0139160156}})
table.insert(D.quests.kl, {sea = 2, min = 2950, mob = "Kappa [Lv. 2950]", name = "Kappa", quest = "2950", stage = 2950, npc = {-1426.53455, 74.8297577, 4112.34961}, spawn = {2399.1376953125, 188.26124572754, 2357.2336425781}})
table.insert(D.quests.kl, {sea = 2, min = 3000, mob = "Mammoth Man [Lv. 3000]", name = "Mammoth Man", quest = "3000", stage = 3000, npc = {-4276.69336, 74.254776, 4561.5752}, spawn = {1988.3930664063, 211.38674926758, 2425.3681640625}})
table.insert(D.quests.kl, {sea = 2, min = 3025, mob = "Skull Pirate [Lv. 3050]", name = "Skull Pirate", quest = "3025", stage = 3025, npc = {-3816.54614, 51.3296509, 9891.29688}, spawn = {957.65319824219, 175.79154968262, 7112.705078125}})
table.insert(D.quests.kl, {sea = 2, min = 3075, mob = "Elite Skeleton [Lv. 3100]", name = "Elite Skeleton", quest = "3075", stage = 3075, npc = {-3032.25317, 51.5443535, 9854.83691}, spawn = {1378.60546875, 139.00987243652, 7331.2514648438}})
table.insert(D.quests.kl, {sea = 2, min = 3100, mob = "Desert Thief [Lv.3125]", name = "Desert Thief", quest = "3100", stage = 3100, npc = {8847.94238, 14.4670143, 1400.72119}, spawn = {8331.119140625, 266.55130004883, 1398.7974853516}})
table.insert(D.quests.kl, {sea = 2, min = 3125, mob = "Anubis [Lv.3150]", name = "Anubis", quest = "3125", stage = 3125, npc = {9141.8457, 14.469614, 1055.01233}, spawn = {9568.6044921875, 86.315910339355, 1232.5357666016}})
table.insert(D.quests.kl, {sea = 2, min = 3150, mob = "Pharaoh [Lv.3175]", name = "Pharaoh", quest = "3150", stage = 3150, npc = {9554.38672, 14.4762154, 1545.59363}, spawn = {9116.03125, 47.920093536377, 1914.4226074219}})
table.insert(D.quests.kl, {sea = 2, min = 3175, mob = "Flame User [Lv.3200]", name = "Flame User", quest = "3175", stage = 3175, npc = {9857.44727, 14.7451639, 1684.2052}, spawn = {9780.2236328125, 316.51937866211, 1732.7475585938}})
table.insert(D.quests.kl, {sea = 2, min = 3200, mob = "Chess Soldier [Lv. 3200]", name = "Chess Soldier", quest = "3200", stage = 3200, npc = {6875, 28.9374027, 7951.53223}, spawn = {6842.9458, 113.897461, 8166.92139}})
table.insert(D.quests.kl, {sea = 2, min = 3225, mob = "Sunken Vessel [Lv.3225]", name = "Sunken Vessel", quest = "3225", stage = 3225, npc = {6430.80225, 28.7034626, 7979.43799}, spawn = {6260.2124, 23.7355881, 8518.10645}})
table.insert(D.quests.kl, {sea = 2, min = 3250, mob = "Biscuit Man [Lv.3250]", name = "Biscuit Man", quest = "3250", stage = 3250, npc = {5789.9624, 202.36792, 9032.56641}, spawn = {6250.66699, 335.045502, 9107.34668}})
table.insert(D.bosses, {name = "Diamond [Lv. 750] [Boss]", sea = 2, spawn = {-1736.26587, 198.627731, -236.412857}, npc = {-424.080078, 73.0055847, 1836.91589}, quest = "Area1Quest", stage = 3})
table.insert(D.bosses, {name = "Jeremy [Lv. 850] [Boss]", sea = 2, spawn = {2203.76953, 448.966034, 752.731079}, npc = {632.698608, 73.1055908, 918.666321}, quest = "Area2Quest", stage = 3})
table.insert(D.bosses, {name = "Fajita [Lv. 925] [Boss]", sea = 2, spawn = {-2297.40332, 115.449463, -3946.53833}, npc = {-2442.65015, 73.0511475, -3219.11523}, quest = "MarineQuest3", stage = 3})
table.insert(D.bosses, {name = "Don Swan [Lv. 1000] [Boss]", sea = 2, spawn = {2288.802, 15.1870775, 863.034607}})
table.insert(D.bosses, {name = "Smoke Admiral [Lv. 1150] [Boss]", sea = 2, spawn = {-5115.72754, 23.7664986, -5338.2207}, npc = {-6059.96191, 15.9868021, -4904.7373}, quest = "IceSideQuest", stage = 3})
table.insert(D.bosses, {name = "Cursed Captain [Lv. 1325] [Raid Boss]", sea = 2, spawn = {916.928589, 181.092773, 33422}})
table.insert(D.bosses, {name = "Darkbeard [Lv. 1000] [Raid Boss]", sea = 2, spawn = {3876.00366, 24.6882591, -3820.21777}})
table.insert(D.bosses, {name = "Order [Lv. 1250] [Raid Boss]", sea = 2, spawn = {-6221.15039, 16.2351036, -5045.23584}})
table.insert(D.bosses, {name = "Awakened Ice Admiral [Lv. 1400] [Boss]", sea = 2, spawn = {6407.33936, 340.223785, -6892.521}, npc = {5669.33203, 28.2118053, -6481.55908}, quest = "FrostQuest", stage = 3})
table.insert(D.bosses, {name = "Tide Keeper [Lv. 1475] [Boss]", sea = 2, spawn = {-3570.18652, 123.328949, -11555.9072}, npc = {-3053.89648, 236.881363, -10148.2324}, quest = "ForgottenQuest", stage = 3})
table.insert(D.bosses, {name = "Saber Expert [Lv. 200] [Boss]", sea = 1, spawn = {-1458.89502, 29.8870335, -50.633564}})
table.insert(D.bosses, {name = "The Saw [Lv. 100] [Boss]", sea = 1, spawn = {-683.519897, 13.8534927, 1610.87854}})
table.insert(D.bosses, {name = "The Gorilla King [Lv. 25] [Boss]", sea = 1, spawn = {-1223.52808, 6.27936459, -502.292664}, npc = {-1604.12012, 36.8521118, 154.23732}, quest = "JungleQuest", stage = 3})
table.insert(D.bosses, {name = "Bobby [Lv. 55] [Boss]", sea = 1, spawn = {-1147.65173, 32.5966301, 4156.02588}, npc = {-1139.59717, 4.75205183, 3825.16211}, quest = "BuggyQuest1", stage = 3})
table.insert(D.bosses, {name = "Yeti [Lv. 110] [Boss]", sea = 1, spawn = {1221.7356, 138.046906, -1488.84082}, npc = {1384.90247, 87.3078308, -1296.6825}, quest = "SnowQuest", stage = 3})
table.insert(D.bosses, {name = "Mob Leader [Lv. 120] [Boss]", sea = 1, spawn = {-2848.59399, 7.4272871, 5342.44043}})
table.insert(D.bosses, {name = "Vice Admiral [Lv. 130] [Boss]", sea = 1, spawn = {-5078.45898, 99.6520691, 4402.1665}, npc = {-5035.42285, 28.6520386, 4324.50293}, quest = "MarineQuest2", stage = 2})
table.insert(D.bosses, {name = "Warden [Lv. 175] [Boss]", sea = 1, spawn = {5232.5625, 5.26856995, 747.506897}, npc = {4851.35059, 5.68744135, 743.251282}, quest = "ImpelQuest", stage = 1})
table.insert(D.bosses, {name = "Chief Warden [Lv. 200] [Boss]", sea = 1, spawn = {5232.5625, 5.26856995, 747.506897}, npc = {4851.35059, 5.68744135, 743.251282}, quest = "ImpelQuest", stage = 2})
table.insert(D.bosses, {name = "Swan [Lv. 225] [Boss]", sea = 1, spawn = {5232.5625, 5.26856995, 747.506897}, npc = {4851.35059, 5.68744135, 743.251282}, quest = "ImpelQuest", stage = 3})
table.insert(D.bosses, {name = "Magma Admiral [Lv. 350] [Boss]", sea = 1, spawn = {-5530.12646, 22.8769703, 8859.91309}, npc = {-5317.07666, 12.2721891, 8517.41699}, quest = "MagmaQuest", stage = 3})
table.insert(D.bosses, {name = "Fishman Lord [Lv. 425] [Boss]", sea = 1, spawn = {61351.7773, 31.0306778, 1113.31409}, npc = {61123.0859, 18.5066795, 1570.18018}, quest = "FishmanQuest", stage = 3})
table.insert(D.bosses, {name = "Wysper [Lv. 500] [Boss]", sea = 1, spawn = {-7925.48389, 5550.76074, -636.178345}, npc = {-7862.94629, 5545.52832, -379.833954}, quest = "SkyExp1Quest", stage = 3})
table.insert(D.bosses, {name = "Thunder God [Lv. 575] [Boss]", sea = 1, spawn = {-7917.53613, 5616.61377, -2277.78564}, npc = {-7902.78613, 5635.99902, -1411.98706}, quest = "SkyExp2Quest", stage = 3})
table.insert(D.bosses, {name = "Cyborg [Lv. 675] [Boss]", sea = 1, spawn = {6041.82813, 52.7112198, 3907.45142}, npc = {5253.54834, 38.5361786, 4050.45166}, quest = "FountainQuest", stage = 3})
table.insert(D.bosses, {name = "Kilo Admiral [Lv. 1750] [Boss]", sea = 3, spawn = {2955.1189, 423.584412, -7240.22217}, npc = {2180.54126, 27.8156815, -6741.5498}, quest = "MarineTreeIsland", stage = 3})
table.insert(D.bosses, {name = "Captain Elephant [Lv. 1875] [Boss]", sea = 3, spawn = {-13592.9053, 332.23584, -8134.08643}, npc = {-13234.04, 331.488495, -7625.40137}, quest = "DeepForestIsland", stage = 3})
table.insert(D.bosses, {name = "Beautiful Pirate [Lv. 1950] [Boss]", sea = 3, spawn = {5310.80957, 22.5622349, 129.390533}, npc = {-12680.3818, 389.971039, -9902.01953}, quest = "DeepForestIsland2", stage = 3})
table.insert(D.bosses, {name = "Longma [Lv. 2000] [Boss]", sea = 3, spawn = {-10293.208, 332.791351, -9450.625}})
table.insert(D.bosses, {name = "Stone [Lv. 1550] [Boss]", sea = 3, spawn = {-970.778564, 40.0068855, 6795.5249}, npc = {-290.074677, 42.9034653, 5581.58984}, quest = "PiratePortQuest", stage = 3})
table.insert(D.bosses, {name = "Island Empress [Lv. 1675] [Boss]", sea = 3, spawn = {5813.94140625, 661.14862060547, 202.04710388184}, npc = {5448.86133, 601.516174, 751.130676}, quest = "AmazonQuest2", stage = 3})
table.insert(D.bosses, {name = "Ice Admiral [Lv. 700] [Boss]", sea = 1, spawn = {1347.7124, 37.3751602, -1325.6488}})
table.insert(D.bosses, {name = "rip_indra [Lv. 1500] [Boss]", sea = 2, spawn = {-26640.7559, 6.94934607, 439.43512}})
table.insert(D.teleports.bf, {sea = 2, name = "Dock", pos = {82.9490662, 18.0710983, 2834.98779}})
table.insert(D.teleports.bf, {sea = 2, name = "Kingdom of Rose", pos = {-394.983521, 118.503128, 1245.8446}})
table.insert(D.teleports.bf, {sea = 2, name = "Mansion", pos = {-390.096313, 331.886475, 673.464966}})
table.insert(D.teleports.bf, {sea = 2, name = "Flamingo Room", pos = {2302.19019, 15.1778421, 663.811035}})
table.insert(D.teleports.bf, {sea = 2, name = "Green Zone", pos = {-2372.14697, 72.9919434, -3166.51416}})
table.insert(D.teleports.bf, {sea = 2, name = "Cafe", pos = {-385.250916, 73.0458984, 297.388397}})
table.insert(D.teleports.bf, {sea = 2, name = "Factroy", pos = {430.42569, 210.019623, -432.504791}})
table.insert(D.teleports.bf, {sea = 2, name = "Colosseum", pos = {-1836.58191, 44.5890656, 1360.30652}})
table.insert(D.teleports.bf, {sea = 2, name = "GraveIsland", pos = {-5411.47607, 48.8234024, -721.272522}})
table.insert(D.teleports.bf, {sea = 2, name = "Snow Mountain", pos = {511.825226, 401.765198, -5380.396}})
table.insert(D.teleports.bf, {sea = 2, name = "Cold Island", pos = {-6026.96484, 14.7461271, -5071.96338}})
table.insert(D.teleports.bf, {sea = 2, name = "Hot Island", pos = {-5478.39209, 15.9775667, -5246.9126}})
table.insert(D.teleports.bf, {sea = 2, name = "Cursed Ship", pos = {902.059143, 124.752518, 33071.8125}})
table.insert(D.teleports.bf, {sea = 2, name = "IceCastle", pos = {5400.40381, 28.21698, -6236.99219}})
table.insert(D.teleports.bf, {sea = 2, name = "Forgotten Island", pos = {-3043.31543, 238.881271, -10191.5791}})
table.insert(D.teleports.bf, {sea = 2, name = "Usoapp Island", pos = {4748.78857, 8.35370827, 2849.57959}})
table.insert(D.teleports.bf, {sea = 2, name = "Minisky Island", pos = {-260.358917, 49325.7031, -35259.3008}})
table.insert(D.teleports.bf, {sea = 1, name = "Start Island", pos = {1071.2832, 16.3085976, 1426.86792}})
table.insert(D.teleports.bf, {sea = 1, name = "Marine Start", pos = {-2573.3374, 6.88881969, 2046.99817}})
table.insert(D.teleports.bf, {sea = 1, name = "Middle Town", pos = {-655.824158, 7.88708115, 1436.67908}})
table.insert(D.teleports.bf, {sea = 1, name = "Jungle", pos = {-1249.77222, 11.8870859, 341.356476}})
table.insert(D.teleports.bf, {sea = 1, name = "Pirate Village", pos = {-1122.34998, 4.78708982, 3855.91992}})
table.insert(D.teleports.bf, {sea = 1, name = "Desert", pos = {1094.14587, 6.47350502, 4192.88721}})
table.insert(D.teleports.bf, {sea = 1, name = "Frozen Village", pos = {1198.00928, 27.0074959, -1211.73376}})
table.insert(D.teleports.bf, {sea = 1, name = "MarineFord", pos = {-4505.375, 20.687294, 4260.55908}})
table.insert(D.teleports.bf, {sea = 1, name = "Colosseum", pos = {-1428.35474, 7.38933945, -3014.37305}})
table.insert(D.teleports.bf, {sea = 1, name = "Sky island 1", pos = {-4970.21875, 717.707275, -2622.35449}})
table.insert(D.teleports.bf, {sea = 1, name = "Sky island 2", pos = {-4813.0249, 903.708557, -1912.69055}})
table.insert(D.teleports.bf, {sea = 1, name = "Sky island 3", pos = {-7952.31006, 5545.52832, -320.704956}})
table.insert(D.teleports.bf, {sea = 1, name = "Sky island 4", pos = {-7793.43896, 5607.22168, -2016.58362}})
table.insert(D.teleports.bf, {sea = 1, name = "Prison", pos = {4854.16455, 5.68742752, 740.194641}})
table.insert(D.teleports.bf, {sea = 1, name = "Magma Village", pos = {-5231.75879, 8.61593437, 8467.87695}})
table.insert(D.teleports.bf, {sea = 1, name = "UndeyWater City", pos = {61163.8516, 11.7796879, 1819.78418}})
table.insert(D.teleports.bf, {sea = 1, name = "Fountain City", pos = {5132.7124, 4.53632832, 4037.8562}})
table.insert(D.teleports.bf, {sea = 1, name = "House Cyborg's", pos = {6262.72559, 71.3003616, 3998.23047}})
table.insert(D.teleports.bf, {sea = 1, name = "Shank's Room", pos = {-1442.16553, 29.8788261, -28.3547478}})
table.insert(D.teleports.bf, {sea = 1, name = "Mob Island", pos = {-2850.20068, 7.39224768, 5354.99268}})
table.insert(D.teleports.bf, {sea = 3, name = "Port Towen", pos = {-610.309692, 57.8323097, 6436.33594}})
table.insert(D.teleports.bf, {sea = 3, name = "Hydra Island", pos = {5229.99561, 603.916565, 345.154022}})
table.insert(D.teleports.bf, {sea = 3, name = "Great Tree", pos = {2174.94873, 28.7312393, -6728.83154}})
table.insert(D.teleports.bf, {sea = 3, name = "Castle on the Sea", pos = {-5477.62842, 313.794739, -2808.4585}})
table.insert(D.teleports.bf, {sea = 3, name = "Floating Turtle", pos = {-10919.2998, 331.788452, -8637.57227}})
table.insert(D.teleports.bf, {sea = 3, name = "Mansion", pos = {-12553.8125, 332.403961, -7621.91748}})
table.insert(D.teleports.bf, {sea = 3, name = "Secret Temple", pos = {5217.35693, 6.56511116, 1100.88159}})
table.insert(D.teleports.bf, {sea = 3, name = "Friendly Arena", pos = {5220.28955, 72.8193436, -1450.86304}})
table.insert(D.teleports.bf, {sea = 3, name = "Beautiful Pirate Domain", pos = {5310.8095703125, 21.594484329224, 129.39053344727}})
table.insert(D.teleports.bf, {sea = 3, name = "Teler Park", pos = {-9512.3623046875, 142.13258361816, 5548.845703125}})
table.insert(D.teleports.kl, {sea = 1, name = "BusoShop", pos = {5854.84424, 12.3194122, 3610.99585}})
table.insert(D.teleports.kl, {sea = 1, name = "KenShop", pos = {81.0302734, 387.351685, 4037.99609}})
table.insert(D.teleports.kl, {sea = 1, name = "DarkLegShop", pos = {6452.85352, 168.681778, -2371.36523}})
table.insert(D.teleports.kl, {sea = 1, name = "CyborgShop", pos = {3937.80396, 123.202278, 1486.78528}})
table.insert(D.teleports.kl, {sea = 1, name = "SwordShop", pos = {6727.07275, 310.193512, 1295.02942}})
table.insert(D.teleports.kl, {sea = 1, name = "WaterStyleShop", pos = {2348.47363, 40.5055351, 9684.56445}})
table.insert(D.teleports.kl, {sea = 1, name = "Mini Mcae", pos = {6731.1850585938, 310.11947631836, 1291.1402587891}})
table.insert(D.teleports.kl, {sea = 2, name = "ElectroShop", pos = {2458.68604, 173.271606, -1107.83252}})
table.insert(D.teleports.kl, {sea = 2, name = "DragonClawShop", pos = {2718.39063, 430.889709, 728.691528}})
table.insert(D.teleports.kl, {sea = 2, name = "WaterStyleShop", pos = {2405.96143, 57.54142, 254.155121}})
table.insert(D.teleports.kl, {sea = 2, name = "DarkLegShop", pos = {2379.35303, 57.5062447, 128.700226}})
table.insert(D.teleports.kl, {sea = 2, name = "CyborgShop", pos = {2320.12891, 56.8765411, 236.112518}})
table.insert(D.teleports.kl, {sea = 2, name = "ResetStatsShop", pos = {2433.93115, 57.4331322, 137.138245}})
table.insert(D.teleports.kl, {sea = 1, name = "Stone Rain Sea", pos = {6215.9287109375, 424.83047485352, -2068.7109375}})
table.insert(D.teleports.kl, {sea = 1, name = "Town", pos = {2034.8345947266, 48.167205810547, -1700.8475341797}})
table.insert(D.teleports.kl, {sea = 1, name = "Shark Island", pos = {3186.3107910156, 10.1405210495, 1423.6528320313}})
table.insert(D.teleports.kl, {sea = 1, name = "Snow Island", pos = {-1106.1993408203, 44.459392547607, 1718.8492431641}})
table.insert(D.teleports.kl, {sea = 1, name = "Skyland", pos = {238.40699768066, 402.76065063477, 4078.0029296875}})
table.insert(D.teleports.kl, {sea = 1, name = "Pirate Island", pos = {3955.0932617188, 78.229362487793, -610.56951904297}})
table.insert(D.teleports.kl, {sea = 1, name = "Zombie Island", pos = {497.46853637695, 226.77265930176, 6345.2255859375}})
table.insert(D.teleports.kl, {sea = 1, name = "Bubbleland", pos = {5637.09375, 11.105633735657, 3491.439453125}})
table.insert(D.teleports.kl, {sea = 1, name = "War Island", pos = {6480.3989257813, 49.628967285156, 1107.9337158203}})
table.insert(D.teleports.kl, {sea = 1, name = "Stone Arena", pos = {9529.345703125, 37.819095611572, -3857.7934570313}})
table.insert(D.teleports.kl, {sea = 1, name = "Desert Island", pos = {1522.4660644531, 12.909970283508, 2000.4206542969}})
table.insert(D.teleports.kl, {sea = 1, name = "Fishland", pos = {2868.650390625, 40.266338348389, 9136.1875}})
table.insert(D.teleports.kl, {sea = 1, name = "Soldier Town", pos = {2033.8972167969, 39.360450744629, 206.95614624023}})
table.insert(D.teleports.kl, {sea = 1, name = "Lobby Island", pos = {2914.1423339844, 13.044984817505, 4247.37890625}})
table.insert(D.teleports.kl, {sea = 1, name = "Chef Ship", pos = {-100.2366027832, 49.805450439453, 86.103416442871}})
table.insert(D.teleports.kl, {sea = 2, name = "Dock", pos = {3707.8854980469, 56.696941375732, 219.93495178223}})
table.insert(D.teleports.kl, {sea = 2, name = "Viridans", pos = {2243.5974121094, 58.433891296387, 2271.3725585938}})
table.insert(D.teleports.kl, {sea = 2, name = "Skull Island", pos = {122.43953704834, 261.84866333008, 7684.0473632813}})
table.insert(D.teleports.kl, {sea = 2, name = "Dead Tundra", pos = {9244.3212890625, 106.59592437744, 1467.6929931641}})
table.insert(D.teleports.kl, {sea = 2, name = "Torrefacio", pos = {1730.4539794922, 56.374805450439, 1269.7200927734}})
table.insert(D.teleports.kl, {sea = 2, name = "Skull Island / point 2", pos = {-1211.4458007813, 229.15634155273, 6133.8676757813}})
table.insert(D.teleports.kl, {sea = 2, name = "Hibernus Land", pos = {2464.9543457031, 134.92204284668, -951.77880859375}})
table.insert(D.teleports.kl, {sea = 2, name = "Skull Island / point 3", pos = {-1211.4450683594, 50.551124572754, 7684.0463867188}})
table.insert(D.teleports.kl, {sea = 2, name = "Carcer", pos = {3126.4921875, 213.45323181152, 1269.3514404297}})
table.insert(D.teleports.kl, {sea = 2, name = "Skull isLand / point 4", pos = {-3453.7497558594, 51.437110900879, 10329.479492188}})
table.insert(D.teleports.kl, {sea = 2, name = "Skull isLand / point 5", pos = {109.29490661621, 232.21307373047, 6164.7646484375}})
table.insert(D.teleports.kl, {sea = 2, name = "Loaf Island", pos = {5510.9887695313, 266.36245727539, 8698.9052734375}})


-- Touch-first, self-contained UI. Each action is wired to an implementation below.
do
    local palette = {
        bg = Color3.fromRGB(12, 18, 27), panel = Color3.fromRGB(18, 27, 39),
        card = Color3.fromRGB(26, 37, 51), line = Color3.fromRGB(43, 58, 74),
        text = Color3.fromRGB(237, 243, 250), muted = Color3.fromRGB(160, 178, 197),
        accent = Color3.fromRGB(62, 220, 173), danger = Color3.fromRGB(239, 105, 116),
    }
    UI.palette = palette
    function UI:new(class, props, parent)
        local object = Instance.new(class)
        for key, value in pairs(props or {}) do object[key] = value end
        object.Parent = parent
        return object
    end
    function UI:corner(object, radius)
        self:new("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, object)
    end
    function UI:label(parent, text, size, position, color, fontSize)
        return self:new("TextLabel", {
            BackgroundTransparency = 1, BorderSizePixel = 0, Text = text or "",
            Size = size, Position = position or UDim2.new(), Font = Enum.Font.Gotham,
            TextSize = fontSize or 14, TextColor3 = color or palette.text,
            TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Center,
        }, parent)
    end
    function UI:button(parent, text, size, position, color)
        local button = self:new("TextButton", {
            Text = text, Font = Enum.Font.GothamMedium, TextSize = 14,
            TextColor3 = palette.text, BackgroundColor3 = color or palette.card,
            BorderSizePixel = 0, AutoButtonColor = true, Size = size, Position = position or UDim2.new(),
        }, parent)
        self:corner(button, 8)
        return button
    end
    function UI:textbox(parent, placeholder, size, position)
        local box = self:new("TextBox", {
            Text = "", PlaceholderText = placeholder, PlaceholderColor3 = palette.muted,
            BackgroundColor3 = palette.bg, TextColor3 = palette.text, BorderSizePixel = 0,
            ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left, Size = size, Position = position,
        }, parent)
        self:corner(box, 8)
        self:new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, box)
        return box
    end
    function UI:closeModal()
        R:DisconnectBag(self.modalConnections)
        if self.modal then self.modal:Destroy(); self.modal = nil end
    end
    function UI:modalFrame(title)
        self:closeModal()
        local overlay = self:new("TextButton", {Name = "Modal", Text = "", AutoButtonColor = false,
            BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.2, BorderSizePixel = 0,
            Size = UDim2.fromScale(1,1), ZIndex = 50}, self.main)
        local panel = self:new("Frame", {Name = "Panel", BackgroundColor3 = palette.panel, BorderSizePixel = 0,
            Size = UDim2.new(1,-20,1,-20), Position = UDim2.fromOffset(10,10), Active = true}, overlay)
        self:corner(panel, 12)
        self:label(panel, title, UDim2.new(1,-72,0,44), UDim2.fromOffset(12,4), palette.text, 15)
        local close = self:button(panel, "×", UDim2.fromOffset(44,44), UDim2.new(1,-52,0,4))
        self.modal = overlay
        R:Connect(close.Activated, function() self:closeModal() end, self.modalConnections)
        R:Connect(overlay.Activated, function() self:closeModal() end, self.modalConnections)
        return panel
    end
    function UI:confirm(title, message, onYes)
        local panel = self:modalFrame(title)
        local scroll = self:new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0,
            Size = UDim2.new(1,-32,1,-128), Position = UDim2.fromOffset(16,52),
            CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4}, panel)
        local messageLabel = self:label(scroll, message, UDim2.new(1,-10,0,40), UDim2.new(), palette.muted, 14)
        messageLabel.TextYAlignment = Enum.TextYAlignment.Top
        messageLabel.AutomaticSize = Enum.AutomaticSize.Y
        local no = self:button(panel, "Hủy", UDim2.new(0.5,-20,0,48), UDim2.new(0,12,1,-60))
        local yes = self:button(panel, "Xác nhận", UDim2.new(0.5,-20,0,48), UDim2.new(0.5,8,1,-60), palette.accent)
        yes.TextColor3 = palette.bg
        R:Connect(no.Activated, function() self:closeModal() end, self.modalConnections)
        R:Connect(yes.Activated, function()
            self:closeModal()
            R:Action("confirm", onYes)
        end, self.modalConnections)
    end
    function UI:notice(text)
        if self.footer then self.footer.Text = tostring(text) end
        self.noticeUntil = os.clock() + 7
    end
    function UI:refresh()
        for _, control in pairs(self.controls) do
            if control.refresh then control.refresh() end
        end
    end
    function UI:filter()
        local query = self.search.Text:lower()
        for _, control in pairs(self.controls) do
            local haystack = (control.title .. " " .. (control.hint or "") .. " " .. control.id):lower()
            control.row.Visible = query == "" or haystack:find(query, 1, true) ~= nil
        end
    end
    function UI:selectTab(id)
        assert(self.tabs[id], "Unknown UI tab")
        self:closeModal()
        self.selected = id
        for name, tab in pairs(self.tabs) do
            tab.frame.Visible = name == id
            tab.button.BackgroundColor3 = name == id and palette.accent or palette.card
            tab.button.TextColor3 = name == id and palette.bg or palette.muted
        end
        self:filter()
    end
    function UI:addTab(id, title)
        local button = self:button(self.tabBar, title, UDim2.fromOffset(math.max(92, #title * 6 + 16),44))
        button.LayoutOrder = #self.order + 1
        local frame = self:new("ScrollingFrame", {
            Name = "Tab_" .. id, BackgroundTransparency = 1, BorderSizePixel = 0,
            Position = UDim2.fromOffset(12,158), Size = UDim2.new(1,-24,1,-190),
            CanvasSize = UDim2.new(), ScrollBarThickness = 5, ScrollBarImageColor3 = palette.accent,
            ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
            AutomaticCanvasSize = Enum.AutomaticSize.None, Active = true,
        }, self.main)
        local layout = self:new("UIListLayout", {Padding = UDim.new(0,8), SortOrder = Enum.SortOrder.LayoutOrder}, frame)
        self:new("UIPadding", {PaddingRight = UDim.new(0,8), PaddingBottom = UDim.new(0,8)}, frame)
        R:Connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
            frame.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 12)
        end)
        self.tabs[id] = {frame = frame, button = button, count = 0}
        table.insert(self.order, id)
        R:Connect(button.Activated, function() self:selectTab(id) end)
    end
    function UI:row(id, tabId, title, hint, class, height)
        assert(not self.controls[id], "Duplicate control: " .. id)
        local tab = assert(self.tabs[tabId], "Missing tab " .. tabId)
        tab.count = tab.count + 1
        local row = self:new(class or "Frame", {Name = id, BackgroundColor3 = palette.card, BorderSizePixel = 0,
            Size = UDim2.new(1,0,0,height or ((hint and hint ~= "") and 92 or 56)), LayoutOrder = tab.count}, tab.frame)
        if row:IsA("TextButton") then row.Text = ""; row.AutoButtonColor = true end
        self:corner(row, 10)
        local control = {id = id, row = row, title = title, hint = hint or "", tab = tabId}
        self.controls[id] = control
        return row, control
    end
    function UI:fitTextRow(control, minimum)
        control.textConnections = control.textConnections or {}
        control.layout = function()
            local y = 6
            for _, key in ipairs({"titleLabel", "hintLabel", "valueLabel"}) do
                local label = control[key]
                if label and label.Visible then
                    label.Position = UDim2.fromOffset(12,y)
                    y = y + math.max(label.Size.Y.Offset,label.AbsoluteSize.Y) + 5
                end
            end
            control.row.Size = UDim2.new(1,0,0,math.max(minimum or 56,y+7))
        end
        for _, key in ipairs({"titleLabel", "hintLabel", "valueLabel"}) do
            local label = control[key]
            if label and not control.textConnections[label] then
                label.AutomaticSize = Enum.AutomaticSize.Y
                label.TextYAlignment = Enum.TextYAlignment.Top
                control.textConnections[label] = true
                R:Connect(label:GetPropertyChangedSignal("AbsoluteSize"), function() control.layout() end)
                R:Connect(label:GetPropertyChangedSignal("Visible"), function() control.layout() end)
            end
        end
        control.layout()
    end
    function UI:info(id, tab, title, text)
        local row, control = self:row(id, tab, title, text, "Frame", 88)
        control.titleLabel = self:label(row, title, UDim2.new(1,-24,0,28), UDim2.fromOffset(12,6), palette.accent, 14)
        control.hintLabel = self:label(row, text, UDim2.new(1,-24,0,20), UDim2.fromOffset(12,36), palette.muted, 13)
        control.label = control.hintLabel
        self:fitTextRow(control,88)
        return control
    end
    function UI:toggle(id, tab, title, hint, get, set)
        local row, control = self:row(id, tab, title, hint, "TextButton")
        control.titleLabel = self:label(row, title, UDim2.new(1,-94,0,30), UDim2.fromOffset(12,6), palette.text, 14)
        if hint and hint ~= "" then
            control.hintLabel = self:label(row, hint, UDim2.new(1,-94,0,20), UDim2.fromOffset(12,41), palette.muted, 12)
        end
        self:fitTextRow(control,56)
        local indicator = self:label(row, "TẮT", UDim2.fromOffset(66,44), UDim2.new(1,-78,0.5,-22), palette.muted, 12)
        indicator.TextXAlignment = Enum.TextXAlignment.Center
        indicator.BackgroundTransparency = 0
        self:corner(indicator, 8)
        control.get = get
        control.set = set
        control.refresh = function()
            local enabled = get() == true
            indicator.Text = enabled and "BẬT" or "TẮT"
            indicator.BackgroundColor3 = enabled and palette.accent or palette.bg
            indicator.TextColor3 = enabled and palette.bg or palette.muted
        end
        R:Connect(row.Activated, function()
            R:Action(id, function() set(not get()); self:refresh() end)
        end)
        control.refresh()
        return control
    end
    function UI:job(id, tab, title, hint, purchase)
        assert(R.jobs[id], "UI refers to unregistered job: " .. id)
        return self:toggle(id, tab, title, hint, function() return R.jobs[id].enabled end, function(value)
            if value and purchase then
                self:confirm(title, purchase, function() R:SetJob(id, true) end)
            else R:SetJob(id, value) end
        end)
    end
    function UI:action(id, tab, title, hint, fn)
        assert(type(fn) == "function", "Missing callback")
        local row, control = self:row(id, tab, title, hint, "TextButton")
        control.titleLabel = self:label(row, title, UDim2.new(1,-58,0,30), UDim2.fromOffset(12,6), palette.text, 14)
        if hint and hint ~= "" then control.hintLabel = self:label(row, hint, UDim2.new(1,-58,0,20), UDim2.fromOffset(12,41), palette.muted, 12) end
        self:fitTextRow(control,56)
        local arrow = self:label(row, "›", UDim2.fromOffset(32,44), UDim2.new(1,-42,0.5,-22), palette.accent, 26)
        arrow.TextXAlignment = Enum.TextXAlignment.Center
        control.run = fn
        R:Connect(row.Activated, function() R:Action(id, fn) end)
        return control
    end
    function UI:options(id, tab, title, hint, options, get, set)
        local control
        control = self:action(id, tab, title, hint, function()
            local panel = self:modalFrame(title)
            local search = self:textbox(panel, "Tìm trong danh sách...", UDim2.new(1,-24,0,44), UDim2.fromOffset(12,52))
            local scroll = self:new("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0,
                Position = UDim2.fromOffset(12,104), Size = UDim2.new(1,-24,1,-116),
                CanvasSize = UDim2.new(), ScrollBarThickness = 5, ScrollBarImageColor3 = palette.accent,
                ScrollingDirection = Enum.ScrollingDirection.Y}, panel)
            local layout = self:new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
            local rows = {}
            local list = type(options) == "function" and options() or options
            assert(type(list) == "table", "Danh sach tuy chon khong hop le.")
            if #list == 0 then self:label(scroll, "Chưa có mục phù hợp. Đóng và mở lại sau khi game tải xong.", UDim2.new(1,-8,0,88)) end
            for index, raw in ipairs(list) do
                local item = type(raw) == "table" and raw or {value = raw, label = tostring(raw)}
                local value, label = item.value, item.label or tostring(item.value)
                local button = self:button(scroll, label, UDim2.new(1,-8,0,52))
                button.TextWrapped = true
                button.LayoutOrder = index
                if value == get() then button.TextColor3 = palette.accent end
                table.insert(rows, {button = button, label = label:lower()})
                R:Connect(button.Activated, function()
                    self:closeModal()
                    R:Action(id .. "_select", function() set(value); self:refresh() end)
                end, self.modalConnections)
            end
            R:Connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
                scroll.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 8)
            end, self.modalConnections)
            R:Connect(search:GetPropertyChangedSignal("Text"), function()
                for _, item in ipairs(rows) do item.button.Visible = item.label:find(search.Text:lower(),1,true) ~= nil end
            end, self.modalConnections)
        end)
        local valueLabel = self:label(control.row, "", UDim2.new(1,-58,0,30), UDim2.fromOffset(12,58), palette.accent, 12)
        control.valueLabel = valueLabel
        self:fitTextRow(control,94)
        control.get, control.set, control.options = get, set, options
        control.refresh = function()
            local value = get()
            valueLabel.Text = (value == nil or value == "") and "Chưa chọn  ·  Chạm để mở" or tostring(value)
        end
        control.refresh()
        return control
    end
    function UI:number(id, tab, title, key, lo, hi, step)
        local row, control = self:row(id, tab, title, "", "Frame", 100)
        self:label(row, title .. "  [" .. tostring(lo) .. "–" .. tostring(hi) .. "]", UDim2.new(1,-24,0,34), UDim2.fromOffset(12,4), palette.text, 13)
        local minus = self:button(row, "−", UDim2.fromOffset(48,44), UDim2.fromOffset(12,44))
        local plus = self:button(row, "+", UDim2.fromOffset(48,44), UDim2.new(1,-60,0,44))
        local box = self:textbox(row, "Số", UDim2.new(1,-140,0,44), UDim2.fromOffset(70,44))
        box.TextXAlignment = Enum.TextXAlignment.Center
        local function commit(value)
            value = A.finite(value, lo, hi, C[key])
            value = math.clamp(math.floor((value - lo) / step + 0.5) * step + lo, lo, hi)
            C[key] = tonumber(string.format("%.3f", value))
            box.Text = tostring(C[key])
        end
        control.refresh = function() if not box:IsFocused() then box.Text = tostring(C[key]) end end
        control.set = commit
        R:Connect(minus.Activated, function() commit(C[key] - step) end)
        R:Connect(plus.Activated, function() commit(C[key] + step) end)
        R:Connect(box.FocusLost, function() commit(box.Text) end)
        control.refresh()
        return control
    end
    function UI:input(id, tab, title, placeholder, key, limit)
        local row, control = self:row(id, tab, title, "", "Frame", 100)
        self:label(row, title, UDim2.new(1,-24,0,34), UDim2.fromOffset(12,4), palette.text, 13)
        local box = self:textbox(row, placeholder, UDim2.new(1,-24,0,44), UDim2.fromOffset(12,44))
        control.refresh = function() if not box:IsFocused() then box.Text = C[key] end end
        R:Connect(box.FocusLost, function()
            C[key] = box.Text:sub(1,limit or 120):gsub("^%s+", ""):gsub("%s+$", "")
            box.Text = C[key]
        end)
        control.refresh()
        return control
    end

    UI.gui = UI:new("ScreenGui", {Name = "ServerSad_Delta_Android", ResetOnSpawn = false,
        IgnoreGuiInset = false, DisplayOrder = 90, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
    pcall(function() UI.gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
    pcall(function() UI.gui.ClipToDeviceSafeArea = true end)
    local parents = {}
    if CAP.gethui then local ok, parent = pcall(CAP.gethui); if ok and parent then table.insert(parents, parent) end end
    if S.CoreGui then table.insert(parents, S.CoreGui) end
    local pg = P:FindFirstChildOfClass("PlayerGui") or P:WaitForChild("PlayerGui", 8)
    if pg then table.insert(parents, pg) end
    local attached = false
    for _, parent in ipairs(parents) do
        if pcall(function() UI.gui.Parent = parent end) then attached = true; break end
    end
    if not attached then UI.gui:Destroy(); error("Khong the tao UI trong gethui/CoreGui/PlayerGui.") end
    UI.safe = UI:new("Frame", {Name = "SafeArea", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1}, UI.gui)
    UI.main = UI:new("Frame", {Name = "Window", BackgroundColor3 = palette.panel, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12,12), Size = UDim2.fromOffset(740,540), ClipsDescendants = true}, UI.safe)
    UI:corner(UI.main, 14)
    UI:new("UIStroke", {Color = palette.line, Thickness = 1}, UI.main)
    local header = UI:new("Frame", {Name = "DragHandle", BackgroundColor3 = palette.bg,
        Size = UDim2.new(1,0,0,58), BorderSizePixel = 0, Active = true}, UI.main)
    local title = UI:label(header, "ServerSad", UDim2.new(1,-184,0,28), UDim2.fromOffset(14,4), palette.text, 18)
    title.Font = Enum.Font.GothamBold
    UI:label(header, "Delta · Android / " .. VERSION, UDim2.new(1,-184,0,20), UDim2.fromOffset(14,32), palette.muted, 10)
    local stop = UI:button(header, "DỪNG", UDim2.fromOffset(76,44), UDim2.new(1,-134,0,7), palette.danger)
    local minimize = UI:button(header, "−", UDim2.fromOffset(44,44), UDim2.new(1,-51,0,7))
    R:Connect(stop.Activated, function() R:StopAll(); UI:notice("Đã dừng tác vụ, di chuyển và khôi phục thay đổi cục bộ.") end)
    UI.open = UI:button(UI.safe, "SS", UDim2.fromOffset(48,48), UDim2.new(1,-60,0,12), palette.accent)
    UI.open.TextColor3 = palette.bg
    UI.open.Visible = false
    R:Connect(minimize.Activated, function() UI.main.Visible = false; UI.open.Visible = true; UI:closeModal() end)
    R:Connect(UI.open.Activated, function() UI.main.Visible = true; UI.open.Visible = false end)
    UI.tabBar = UI:new("ScrollingFrame", {Name = "Tabs", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.fromOffset(12,64), Size = UDim2.new(1,-24,0,50), CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 3, ScrollBarImageColor3 = palette.accent}, UI.main)
    local tabLayout = UI:new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, UI.tabBar)
    R:Connect(tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
        UI.tabBar.CanvasSize = UDim2.fromOffset(tabLayout.AbsoluteContentSize.X + 6,0)
    end)
    UI.search = UI:textbox(UI.main, "Tìm chức năng trong tab...", UDim2.new(1,-24,0,36), UDim2.fromOffset(12,116))
    R:Connect(UI.search:GetPropertyChangedSignal("Text"), function() UI:filter() end)
    UI.footer = UI:label(UI.main, "Đang khởi tạo...", UDim2.new(1,-24,0,24), UDim2.new(0,12,1,-28), palette.muted, 11)
    UI.footer.TextWrapped = false
    UI.footer.TextTruncate = Enum.TextTruncate.AtEnd
    UI.flyUp = UI:button(UI.safe, "LÊN", UDim2.fromOffset(56,48), UDim2.new(1,-70,1,-172))
    UI.flyDown = UI:button(UI.safe, "XUỐNG", UDim2.fromOffset(56,48), UDim2.new(1,-70,1,-116))
    UI.flyUp.Visible, UI.flyDown.Visible = false, false
    UI.vertical = 0
    for _, pair in ipairs({{UI.flyUp,1},{UI.flyDown,-1}}) do
        R:Connect(pair[1].InputBegan, function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                UI.verticalInput = input; UI.vertical = pair[2]
            end
        end)
    end
    function UI:resize(center)
        local size = self.safe.AbsoluteSize
        if size.X < 100 or size.Y < 100 then return end
        local w, h = math.min(760, size.X - 16), math.min(580, size.Y - 16)
        self.main.Size = UDim2.fromOffset(w,h)
        local x, y = self.main.Position.X.Offset, self.main.Position.Y.Offset
        if center then x, y = (size.X-w)/2, (size.Y-h)/2 end
        self.main.Position = UDim2.fromOffset(math.clamp(x,8,math.max(8,size.X-w-8)), math.clamp(y,8,math.max(8,size.Y-h-8)))
    end
    R:Connect(UI.safe:GetPropertyChangedSignal("AbsoluteSize"), function() UI:resize(false) end)
    R:Connect(header.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
        if input.Position.X > UI.main.AbsolutePosition.X + UI.main.AbsoluteSize.X - 142 then return end
        UI.drag = {input = input, origin = input.Position, position = UI.main.Position}
    end)
    R:Connect(S.UserInputService.InputChanged, function(input)
        local drag = UI.drag
        if not drag then return end
        if input ~= drag.input and input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local delta = input.Position - drag.origin
        UI.main.Position = UDim2.fromOffset(drag.position.X.Offset + delta.X, drag.position.Y.Offset + delta.Y)
        UI:resize(false)
    end)
    R:Connect(S.UserInputService.InputEnded, function(input)
        if UI.drag and (input == UI.drag.input or input.UserInputType == Enum.UserInputType.MouseButton1) then UI.drag = nil end
        if input == UI.verticalInput or input.UserInputType == Enum.UserInputType.MouseButton1 then UI.verticalInput = nil; UI.vertical = 0 end
    end)
    R:Connect(S.UserInputService.InputBegan, function(input, processed)
        if not processed and input.KeyCode == Enum.KeyCode.RightControl then
            UI.main.Visible = not UI.main.Visible; UI.open.Visible = not UI.main.Visible
        end
    end)
    for _, tab in ipairs({{"home","Tổng quan"},{"farm","Farm"},{"boss","Boss / Quest"},{"stats","Stats"},
        {"travel","Di chuyển"},{"shop","Mua / Raid"},{"combat","Combat"},{"misc","Tiện ích"},{"settings","Cài đặt"}}) do UI:addTab(tab[1], tab[2]) end
    UI:resize(true)
    UI:selectTab("home")
end


-- Shared inventory, quest, combat and route controllers.
function A.tools()
    local out, seen = {}, {}
    local containers = {}
    if P:FindFirstChild("Backpack") then table.insert(containers, P:FindFirstChild("Backpack")) end
    if P.Character then table.insert(containers, P.Character) end
    for _, container in ipairs(containers) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and not seen[tool.Name] then seen[tool.Name] = true; table.insert(out, tool.Name) end
            end
        end
    end
    table.sort(out)
    return out
end
function A.tool(name)
    if type(name) ~= "string" or name == "" then return nil end
    local tool = A.path(P.Character, name) or A.path(P, "Backpack", name)
    return tool and tool:IsA("Tool") and tool or nil
end
function A.isCombatTool(tool)
    if not tool or not tool:IsA("Tool") then return false end
    if table.find({"Melee","Sword","Gun","Blox Fruit","Fighting Style"},tool.ToolTip) then return true end
    if tool:FindFirstChild("RemoteFunctionShoot") then return true end
    if R.kind == "bf" and tool.Name == A.value(P:FindFirstChild("Data"),"DevilFruit","") then return true end
    if R.kind == "kl" then
        local stats = P:FindFirstChild("PlayerStats")
        for _,key in ipairs({"FightingStyle","SwordName","DFName"}) do
            if tool.Name == A.value(stats,key,"") then return true end
        end
    end
    return false
end
function A.isPhysicalFruit(tool)
    return tool and tool:IsA("Tool") and tool.Name:find("Fruit",1,true) ~= nil and not A.isCombatTool(tool)
end
function A.isAccessoryTool(tool)
    return tool and tool:IsA("Tool") and (tool.ToolTip == "Wear" or tool.ToolTip == "Accessory")
end
function A.defaultWeapon()
    if C.weapon ~= "" then return C.weapon end
    if R.kind == "kl" then
        local style = A.value(P:FindFirstChild("PlayerStats"), "FightingStyle", "")
        if A.tool(style) then return style end
    end
    local names = A.tools()
    for _, category in ipairs({"Melee","Fighting Style","Sword","Gun"}) do
        for _, name in ipairs(names) do
            local tool = A.tool(name)
            if tool and tool.ToolTip == category then return name end
        end
    end
    return ""
end
function A.fruitWeapon()
    local name = A.value(P:FindFirstChild("Data"),"DevilFruit","")
    if A.tool(name) then return name end
    for _, candidate in ipairs(A.tools()) do
        if A.tool(candidate).ToolTip == "Blox Fruit" then return candidate end
    end
    return ""
end
function A.equip(name)
    local char, humanoid = A.character()
    if not char then return nil end
    if type(name) ~= "string" or name == "" then name = A.defaultWeapon() end
    local tool = A.tool(name)
    assert(tool, "Hay chon vu khi dang so huu trong tab Farm. Khong tu dung trai cay/vat pham nhiem vu.")
    if tool.Parent ~= char then humanoid:EquipTool(tool) end
    return tool
end
function A.toolLevel(name)
    local tool = A.tool(name)
    return tool and tonumber(A.value(tool, "Level", nil)) or nil
end
function A.enemyFolder()
    if R.kind == "bf" then return S.Workspace:FindFirstChild("Enemies") end
    return S.Workspace:FindFirstChild(R.sea == 0 and "MOB" or "Monster")
end
function A.live(model)
    if not model or not model.Parent or not model:IsA("Model") or not model:IsDescendantOf(S.Workspace) then return false end
    local h = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    return h ~= nil and root ~= nil and h.Health > 0
end
function A.enemies()
    local folder = A.enemyFolder()
    assert(folder, "Khong tim thay thu muc quai cua game. Hay cho tai xong / xem Chan doan.")
    if R.enemyCache and R.enemyCache.folder == folder and os.clock() - R.enemyCache.time < 0.5 then return R.enemyCache.list end
    local list = {}
    local candidates = R.kind == "bf" and folder:GetChildren() or folder:GetDescendants()
    for _, model in ipairs(candidates) do if A.live(model) then table.insert(list, model) end end
    R.enemyCache = {folder = folder, time = os.clock(), list = list}
    return list
end
function A.enemy(names, maximumDistance, predicate)
    if type(names) == "string" then names = {names} end
    local _, _, root = A.character()
    if not root then return nil end
    local best, bestDistance = nil, maximumDistance or math.huge
    for _, model in ipairs(A.enemies()) do
        if A.live(model) then
            local matched = not names
            if names then for _, name in ipairs(names) do if A.matches(model.Name, name) then matched = true; break end end end
            if matched and (not predicate or predicate(model)) then
                local distance = (A.part(model).Position - root.Position).Magnitude
                if distance < bestDistance then best, bestDistance = model, distance end
            end
        end
    end
    return best
end
function A.template(name)
    local folder = R.kind == "bf" and S.ReplicatedStorage or S.ReplicatedStorage:FindFirstChild("MOB")
    if not folder then return nil end
    for _, model in ipairs(folder:GetChildren()) do
        if A.matches(model.Name, name) and A.part(model) then return model end
    end
    return nil
end
function A.bossData(name)
    if R.kind == "bf" then
        for _, b in ipairs(D.bosses) do if b.sea == R.sea and A.matches(b.name, name) then return b end end
    end
    for _, b in ipairs(D.itemBosses or {}) do
        if b.kind == R.kind and b.sea == R.sea and A.matches(b.name, name) then return {name = b.name, spawn = b.pos} end
    end
    return nil
end
function A.isBoss(model)
    return model.Name:find("[Boss]",1,true) ~= nil or model.Name:find("[Raid Boss]",1,true) ~= nil
        or (model.Parent and model.Parent.Name == "Boss") or A.bossData(model.Name) ~= nil
end
function A.key(ctx, letter, holdTime)
    assert(CAP.vim, "VirtualInputManager khong co; tat Auto Skill.")
    if not R:Active(ctx) or S.UserInputService:GetFocusedTextBox() then return false end
    local key = Enum.KeyCode[letter]
    R.pressedKeys = R.pressedKeys or {}
    local ok, err = pcall(function() CAP.vim:SendKeyEvent(true, key, false, game) end)
    assert(ok, "Executor khong cho gui phim: " .. tostring(err))
    R.pressedKeys[key] = true
    local untilTime = os.clock() + math.clamp(holdTime or 0.06, 0.06, 7)
    repeat task.wait(0.03) until not R:Active(ctx) or os.clock() >= untilTime
    pcall(function() CAP.vim:SendKeyEvent(false, key, false, game) end)
    R.pressedKeys[key] = nil
    return true
end
function A.skills(ctx, tool, position)
    if not R:Active(ctx) then return end
    for _, letter in ipairs({"Z","X","C","V"}) do
        if C["skill" .. letter] and R:Cool("skill:" .. letter, C.skillInterval) then
            if R.kind == "bf" and tool and position then
                local remote = tool:FindFirstChild("RemoteEvent")
                if remote and remote:IsA("RemoteEvent") then R:Call(ctx, remote, 0.4, position) end
            end
            A.key(ctx, letter)
            return
        end
    end
end
function A.attack(ctx, target, weapon, mode)
    if not R:Active(ctx) or not A.live(target) then return "Dang cho muc tieu" end
    local _, _, root = A.character()
    if not root then return "Dang cho hoi sinh" end
    local targetPart = A.part(target)
    local offset = R.kind == "bf" and Vector3.new(0,C.attackDistance,2) or Vector3.new(0,1,C.attackDistance)
    local position = (targetPart.CFrame * CFrame.new(offset)).Position
    R:Move(ctx, CFrame.lookAt(position, targetPart.Position))
    ctx.state.missingSince = nil
    if (root.Position - targetPart.Position).Magnitude > math.max(18, C.attackDistance + 9) then
        ctx.state.attackObservation = nil
        return "Dang den " .. target.Name
    end
    local observation = ctx.state.attackObservation
    local health = target:FindFirstChildOfClass("Humanoid").Health
    if not observation or observation.target ~= target or observation.health ~= health then
        ctx.state.attackObservation = {target = target, health = health, time = os.clock()}
    else
        assert(os.clock() - observation.time < 90, "Mau muc tieu khong thay doi sau 90s. Tool/skill co the khong gay damage; kiem tra API, tam danh va dieu kien server.")
    end
    local candidate = A.tool((type(weapon)=="string" and weapon~="") and weapon or A.defaultWeapon())
    assert(A.isCombatTool(candidate), "Khong tim thay vu khi hop le. Chon Melee/Sword/Gun/fruit da trang bi; khong dung vat pham tieu hao.")
    local tool = A.equip(candidate.Name)
    if not tool then return "Dang cho vu khi" end
    local face = Vector3.new(targetPart.Position.X,root.Position.Y,targetPart.Position.Z)
    if (face-root.Position).Magnitude>0.1 then root.CFrame=CFrame.lookAt(root.Position,face) end
    if not mode and R.kind=="bf" and tool.ToolTip=="Gun" then mode="gun" end
    if R:Cool("attack", C.attackInterval) then
        if mode == "gun" then
            local remote = tool:FindFirstChild("RemoteFunctionShoot")
            assert(remote, "Vu khi nay khong co RemoteFunctionShoot. API sung cu khong con phu hop.")
            R:Call(ctx, remote, C.attackInterval, targetPart.Position, targetPart)
        elseif mode ~= "fruit" then
            tool:Activate()
        end
    end
    A.skills(ctx, tool, targetPart.Position)
    return "Dang danh " .. target.Name
end
function A.questKey(q) return tostring(q.sea) .. ":" .. tostring(q.min) .. ":" .. q.quest .. ":" .. tostring(q.stage) end
function A.quest()
    local level = A.level()
    if not level then return nil end
    local selected
    for _, q in ipairs(D.quests[R.kind] or {}) do
        if q.sea == R.sea then
            if C.questMode ~= "Auto" and A.questKey(q) == C.questMode then return q end
            if C.questMode == "Auto" and q.min <= level then selected = q end
        end
    end
    return selected
end
function A.questUI()
    local gui = P:FindFirstChildOfClass("PlayerGui")
    if R.kind == "bf" then
        local quest = A.path(gui,"Main","Quest")
        local title = A.path(quest,"Container","QuestTitle","Title")
        return quest, title and title.Text or ""
    end
    local quest = A.path(gui,"Quest","QuestBoard")
    return quest, ""
end
function A.clickGui(button)
    if not button or not button:IsA("GuiButton") or not button.Visible then return false end
    local ancestor = button.Parent
    while ancestor do
        if ancestor:IsA("GuiObject") and not ancestor.Visible then return false end
        if ancestor:IsA("LayerCollector") and not ancestor.Enabled then return false end
        ancestor = ancestor.Parent
    end
    if CAP.signal then
        local ok, err = pcall(function()
            CAP.signal(button.Activated)
            CAP.signal(button.MouseButton1Click)
        end)
        assert(ok, "firesignal bi tu choi: " .. tostring(err))
        return true
    end
    assert(CAP.vim, "Khong co firesignal/VirtualInputManager de nhan nut quest.")
    local position = button.AbsolutePosition + button.AbsoluteSize / 2
    if UI.main.Visible then
        local p, size = UI.main.AbsolutePosition, UI.main.AbsoluteSize
        if position.X >= p.X and position.X <= p.X+size.X and position.Y >= p.Y and position.Y <= p.Y+size.Y then
            R:Notice("Thu gon ServerSad bang nut − de cho phep click hoi thoai cua game.", "WARN")
            return false
        end
    end
    local screenGui = button:FindFirstAncestorOfClass("ScreenGui")
    if screenGui and not screenGui.IgnoreGuiInset then
        local inset = S.GuiService:GetGuiInset()
        position = position + inset
    end
    CAP.vim:SendMouseButtonEvent(position.X, position.Y, 0, true, game, 0)
    CAP.vim:SendMouseButtonEvent(position.X, position.Y, 0, false, game, 0)
    return true
end
function A.interact(object)
    if not object then return false end
    local prompt = object:FindFirstChildWhichIsA("ProximityPrompt", true)
    local click = object:FindFirstChildWhichIsA("ClickDetector", true)
    if prompt and CAP.prompt then CAP.prompt(prompt); return true end
    if click and CAP.click then CAP.click(click); return true end
    local part, camera = A.part(object), S.Workspace.CurrentCamera
    if part and camera and object:IsDescendantOf(S.Workspace) and CAP.vim and not UI.main.Visible then
        local screen, visible = camera:WorldToScreenPoint(part.Position)
        if visible then
            CAP.vim:SendMouseButtonEvent(screen.X,screen.Y,0,true,game,0)
            CAP.vim:SendMouseButtonEvent(screen.X,screen.Y,0,false,game,0)
            return true
        end
    end
    return false
end
function A.ensureQuest(ctx, q)
    if not C.autoQuest then return true end
    local quest, title = A.questUI()
    assert(quest, "Khong tim thay UI Quest cua game; khong gia dinh da nhan quest.")
    if quest.Visible then
        if R.kind == "bf" and title ~= "" and not A.textHas(title, q.name or q.mob) then
            R:Comm(ctx, 2, "AbandonQuest")
            return false
        end
        ctx.state.questAttempts = 0
        return true
    end
    if R.kind == "bf" then
        if R:Move(ctx, q.npc) then
            local ok = R:Comm(ctx, 2.5, "StartQuest", q.quest, q.stage)
            if ok then ctx.state.questAttempts = (ctx.state.questAttempts or 0) + 1 end
        end
    else
        local npc = A.path(S.Workspace,"AntiTPNPC","QuestLvl"..tostring(q.stage))
        local template = A.path(S.ReplicatedStorage,"MAP","QuestLvl"..tostring(q.stage))
        local destination = A.part(npc or template)
        if R:Move(ctx, destination and destination.CFrame or q.npc) and R:Cool("KLQuest", 2.5) then
            local accepted = false
            local gui = P:FindFirstChildOfClass("PlayerGui")
            for _, v in ipairs(gui and gui:GetDescendants() or {}) do
                if v.Name == "Dialogue" and (not v:IsA("GuiObject") or v.Visible) then
                    local accept = v:FindFirstChild("Accept",true)
                    if accept then accepted = A.clickGui(accept); break end
                end
            end
            if not accepted then A.interact(npc) end
            ctx.state.questAttempts = (ctx.state.questAttempts or 0) + 1
        end
    end
    assert((ctx.state.questAttempts or 0) < 8, "Quest khong duoc server/UI xac nhan sau 8 lan. Kiem tra NPC, cap do va phien ban game; thu gon UI neu can click.")
    return false
end
function A.farm(ctx, mode, override)
    if not A.character() then return "Dang cho hoi sinh" end
    local q = A.quest()
    assert(q, "Khong co quest du lieu goc phu hop Sea/cap do. Chon lai quest trong tab Farm.")
    if not A.ensureQuest(ctx,q) then return "Dang nhan " .. q.quest end
    local target = A.enemy(q.mob)
    if target then
        local weapon, attackMode = override or A.defaultWeapon(), nil
        local h = target:FindFirstChildOfClass("Humanoid")
        if mode and h.Health <= h.MaxHealth * C.masteryHealth / 100 then
            if mode == "gun" then
                weapon = nil
                for _, name in ipairs(A.tools()) do if A.tool(name):FindFirstChild("RemoteFunctionShoot") then weapon = name; break end end
                assert(weapon, "Khong co sung voi RemoteFunctionShoot de farm mastery.")
                attackMode = "gun"
            elseif mode == "fruit" then
                weapon = A.fruitWeapon()
                assert(A.tool(weapon), "Chua co trai dang trang bi de farm mastery.")
                assert(C.skillZ or C.skillX or C.skillC or C.skillV, "Bat it nhat mot Auto Skill Z/X/C/V de farm Fruit Mastery.")
                attackMode = "fruit"
            end
        end
        return A.attack(ctx,target,weapon,attackMode)
    end
    R:Move(ctx,q.spawn)
    return "Cho quai: " .. q.mob .. " (du lieu quest goc)"
end
function A.boss(ctx, name, takeQuest, fallback)
    local target = A.enemy(name)
    if target then
        local data = A.bossData(name)
        if takeQuest and data and data.quest then
            local q = {npc = data.npc, name = A.normalize(name), mob = name, quest = data.quest, stage = data.stage}
            if not A.ensureQuest(ctx,q) then return "Dang nhan quest boss" end
        end
        return A.attack(ctx,target,C.bossWeapon ~= "" and C.bossWeapon or A.defaultWeapon())
    end
    local template, data = A.template(name), A.bossData(name)
    local destination = template and A.part(template).CFrame or (data and data.spawn) or fallback
    if destination then R:Move(ctx,destination) end
    R:MaybeHop(ctx,30)
    return "Cho boss: " .. tostring(name)
end
function A.route(ctx, nodes)
    local state = ctx.state
    state.routeIndex = state.routeIndex or 1
    local node = nodes[state.routeIndex]
    if not node then return true end
    if not A.character() then return false end
    state.nodeStarted = state.nodeStarted or os.clock()
    assert(os.clock() - state.nodeStarted < (node.timeout or 180), "Het thoi gian tai buoc " .. tostring(state.routeIndex) .. ". Kiem tra dieu kien/nhiem vu trong game.")
    if node.enemy then
        local target = A.enemy(node.enemy)
        if target then state.seenEnemy = true; A.attack(ctx,target,A.defaultWeapon()); return false end
        if not state.seenEnemy then
            if node.cf then R:Move(ctx,node.cf) end
            return false
        end
    else
        if node.tool then
            if not A.tool(node.tool) then
                if node.cf then R:Move(ctx,node.cf) end
                assert(os.clock()-state.nodeStarted < 30, "Thieu vat pham " .. node.tool .. ". Khong the tu gia lap vat pham.")
                return false
            end
            A.equip(node.tool)
        end
        if node.cf and not R:Move(ctx,node.cf) then return false end
        state.arrived = state.arrived or os.clock()
        if os.clock()-state.arrived < (node.delay or 0.7) then return false end
        if node.command then
            local ok,result = R:Comm(ctx,1,table.unpack(node.command))
            if not ok then return false end
            if result ~= nil and R:Cool("routeReply:" .. ctx.id .. ":" .. tostring(node.command[1]),5) then
                R:Log("INFO", "Route " .. tostring(node.command[1]) .. ": " .. tostring(result))
            end
        end
        if node.run and not node.run(ctx) then return false end
        if node.activate then local tool=A.equip(node.tool); if tool then tool:Activate() end end
    end
    state.routeIndex = state.routeIndex + 1
    state.nodeStarted, state.arrived, state.seenEnemy = nil,nil,nil
    return false
end
function A.resetRoute(ctx)
    ctx.state.routeIndex, ctx.state.nodeStarted, ctx.state.arrived, ctx.state.seenEnemy = nil,nil,nil,nil
end

R:Register("farm", "Auto Farm", 0.18, "movement", function(ctx) return A.farm(ctx) end, function()
    assert(R.kind ~= "unknown" and R.sea > 0,"Khong co quest o place nay.")
    if R.kind == "bf" then A.needBF() end
end)
R:Register("gunMastery", "Gun Mastery", 0.22, "movement", function(ctx) return A.farm(ctx,"gun") end, function() A.needBF() end)
R:Register("fruitMastery", "Fruit Mastery", 0.22, "movement", function(ctx) return A.farm(ctx,"fruit") end, function()
    A.needBF(); assert(CAP.vim,"Can VirtualInputManager cho Auto Skill.")
    assert(C.skillZ or C.skillX or C.skillC or C.skillV,"Bat it nhat mot Auto Skill Z/X/C/V trong Combat truoc.")
    assert(A.tool(A.fruitWeapon()),"Can co fruit da trang bi trong inventory; khong dung fruit vat ly.")
end)
R:Register("mobAura", "Mob Aura", 0.22, "movement", function(ctx)
    local target = A.enemy(nil,C.mobRange)
    if target then return A.attack(ctx,target,A.defaultWeapon()) end
    return "Khong co quai trong ban kinh da chon"
end)
R:Register("boss", "Farm boss da chon", 0.22, "movement", function(ctx)
    assert(C.boss ~= "", "Chon boss truoc.")
    return A.boss(ctx,C.boss,C.autoQuest)
end)
R:Register("allBoss", "Farm cac boss dang song", 0.25, "movement", function(ctx)
    local target = A.live(ctx.state.target) and ctx.state.target or A.enemy(nil,nil,A.isBoss)
    ctx.state.target = target
    if target then return A.boss(ctx,target.Name,C.autoQuest) end
    R:MaybeHop(ctx,30)
    return "Khong co boss dang song/duoc stream vao client"
end)
R:Register("manualMove", "Di chuyen den diem da chon", 0.15, "movement", function(ctx)
    local destination = R.manualDestination
    assert(destination, "Chua co dich den.")
    if R:Move(ctx,destination) then R:SetJob(ctx.id,false); return "Da den noi" end
    return "Dang di chuyen"
end)
function A.go(destination)
    R:SetJob("manualMove",false)
    R.manualDestination = A.cf(destination)
    R:SetJob("manualMove",true)
end

-- A small streaming-aware index, initialized only when an item/ESP feature needs it.
R.items = {}
function A.classifyItem(object)
    if object.Name == "Lava" and object:IsA("BasePart") then return "lava" end
    if object:IsA("Tool") and object.Name:find("Fruit",1,true) then return "fruit" end
    if object:IsA("Tool") and (object.Name == "Apple" or object.Name == "Banana" or object.Name == "Pineapple") then return "food" end
    if object.Name:match("^Chest[123]$") and (object:IsA("BasePart") or object:IsA("Model")) then return "chest" end
    if (object.Name == "Flower1" or object.Name == "Flower2") and object:IsA("BasePart") then return "flower" end
    return nil
end
function A.worldItem(object)
    if not object.Parent or not object:IsDescendantOf(S.Workspace) then return false end
    local ancestor = object.Parent
    while ancestor and ancestor ~= S.Workspace do
        if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") then return false end
        ancestor = ancestor.Parent
    end
    return true
end
function A.initItems()
    if R.itemsInitialized or R.itemsBuilding then return end
    R.itemsBuilding = true
    R:Action("buildItemIndex", function()
        for index, object in ipairs(S.Workspace:GetDescendants()) do
            if not R.alive then break end
            local kind = A.classifyItem(object)
            if kind then R.items[object] = kind end
            if index % 300 == 0 then task.wait() end
        end
        if R.alive and not R.itemConnection then
            R.itemConnection = R:Connect(S.Workspace.DescendantAdded, function(object)
                local kind = A.classifyItem(object)
                if kind then R.items[object] = kind end
            end)
            R:Connect(S.Workspace.DescendantRemoving, function(object) R.items[object] = nil end)
        end
        R.itemsInitialized = true; R.itemsBuilding = false
    end)
end
function A.nearestItem(kind, names)
    A.initItems()
    local _,_,root = A.character()
    if not root then return nil end
    local nearest, distance = nil, math.huge
    for object, category in pairs(R.items) do
        if not object.Parent then R.items[object] = nil
        elseif (not kind or category == kind) and A.worldItem(object) then
            local matched = not names
            if names then for _,name in ipairs(names) do if object.Name == name then matched = true end end end
            local part = matched and A.part(object)
            if part then
                local d = (root.Position-part.Position).Magnitude
                if d < distance then nearest,distance = object,d end
            end
        end
    end
    return nearest
end
function A.collect(ctx, object)
    local _,_,root = A.character()
    local part = A.part(object)
    if not root or not part then return false end
    if not R:Move(ctx,part.CFrame) then return false end
    if CAP.touch and R:Cool("touchItem",0.6) then
        CAP.touch(root,part,0)
        CAP.touch(root,part,1)
    elseif R:Cool("itemInteract",1) then A.interact(object) end
    return true
end
R:Register("fruits", "Thu thap trai cay roi", 0.4, "movement", function(ctx)
    local item = A.nearestItem("fruit")
    if item then A.collect(ctx,item); return "Dang thu thap " .. item.Name end
    return "Chua co trai cay roi duoc stream vao client"
end)
R:Register("chests", "Di chuyen nhat ruong", 0.5, "movement", function(ctx)
    local chest = A.nearestItem("chest")
    if chest then A.collect(ctx,chest); return "Dang den " .. chest.Name end
    return "Chua co ruong duoc stream vao client"
end)

-- Round-robin stats: one request per tick, never a request per rendered frame.
R:Register("stats", "Auto Stats", 0.8, nil, function(ctx)
    local selected = {}
    for _, pair in ipairs({{"statMelee","Melee"},{"statDefense","Defense"},{"statSword","Sword"},{"statGun","Gun"},{"statFruit",R.kind=="bf" and "Demon Fruit" or "Devil Fruit"}}) do
        if C[pair[1]] and (R.kind=="bf" or pair[1]~="statGun") then table.insert(selected,pair[2]) end
    end
    if #selected == 0 then return "Chon it nhat mot chi so" end
    ctx.state.index = ((ctx.state.index or 0) % #selected) + 1
    local stat = selected[ctx.state.index]
    local count = C.statBatch
    if R.kind == "bf" then
        local points = tonumber(A.value(P:FindFirstChild("Data"),"Points",0)) or 0
        if points <= 0 then return "Khong co diem chua cong" end
        count = math.min(count,points)
        R:Comm(ctx,0.5,"AddPoint",stat,count)
    else
        local remote = A.path(P,"PlayerGui","Stats","Button","StatsFrame","RemoteEvent")
        R:Call(ctx,remote,0.5,stat,count)
    end
    return "Yeu cau cong " .. tostring(count) .. " " .. stat
end, function() assert(R.kind~="unknown","Game khong duoc ho tro.") end)


-- Blox Fruits-specific flows reconstructed from the original source.
function A.enableKen(ctx)
    if R.kind == "bf" then
        local main = A.path(P,"PlayerGui","ScreenGui")
        if main and main:FindFirstChild("ImageLabel") then return true end
        local remotes = S.ReplicatedStorage:FindFirstChild("Remotes")
        local event = remotes and (remotes:FindFirstChild("CommE") or remotes:FindFirstChild("CommE_"))
        if event then R:Call(ctx,event,30,"Ken",true)
        elseif R:Cool("kenKey",30) then A.key(ctx,"E") end
    elseif R.kind == "kl" then
        local char = P.Character
        if char then
            local state=A.value(char,"KenHaki",nil)
            assert(state~=nil,"Khong tim thay Character.KenHaki cua KL; cau truc game co the da doi.")
            if state==0 or state==false then R:Call(ctx,A.path(char,"Services","Client","KenEvent"),5,true) end
        end
    end
    return false
end
R:Register("haki", "Auto Buso / Armament", 2, nil, function(ctx)
    local char = A.character()
    if not char then return "Cho nhan vat" end
    if R.kind == "bf" then
        if not char:FindFirstChild("HasBuso") then R:Comm(ctx,3,"Buso") end
    elseif R.kind == "kl" then
        local state=A.value(char,"Haki",nil)
        assert(state~=nil,"Khong tim thay Character.Haki cua KL; cho game tai xong / kiem tra API.")
        if state==0 or state==false then R:Call(ctx,A.path(char,"Services","Client","Armament"),3) end
    else error("Khong co adapter Haki cho place nay.") end
    return "Da kiem tra trang thai Haki"
end)
R:Register("ken", "Auto Observation / Ken", 4, nil, function(ctx) A.enableKen(ctx); return "Kiem tra Ken theo cooldown" end)

if R.kind == "bf" then
    local eliteNames = {"Diablo [Lv. 1750]","Deandre [Lv. 1750]","Urban [Lv. 1750]"}
    function A.elite(ctx)
        local quest,title = A.questUI()
        assert(quest,"Quest UI chua tai.")
        local assigned
        if quest.Visible then
            for _,name in ipairs(eliteNames) do if A.textHas(title,name) then assigned=name; break end end
            if not assigned then R:Comm(ctx,3,"AbandonQuest"); return "Dang bo quest khong phu hop" end
        end
        if assigned then
            local target = A.enemy(assigned)
            if target then return A.attack(ctx,target,A.defaultWeapon()) end
            local template=A.template(assigned)
            if template then R:Move(ctx,A.part(template).CFrame); return "Dang den vi tri elite duoc stream" end
            R:MaybeHop(ctx,35)
            return "Cho " .. assigned
        end
        if R:Move(ctx,{-5418.892578125,313.74130249023,-2826.2260742188}) then
            local ok,result=R:Comm(ctx,4,"EliteHunter")
            if ok and type(result)=="string" then ctx.state.eliteMessage=result end
        end
        R:MaybeHop(ctx,35)
        return ctx.state.eliteMessage or "Dang nhan Elite Hunter"
    end
    R:Register("elite","Elite Hunter",0.25,"movement",A.elite,function() A.needBF(3) end)
    R:Register("yama","Yama / Elite Hunter",0.3,"movement",function(ctx)
        if A.tool("Yama") then R:Notice("Yama da co trong Backpack/Character."); R:SetJob(ctx.id,false); return end
        if R:Cool("eliteProgress",4) then
            local ok,progress=R:Comm(ctx,4,"EliteHunter","Progress")
            if ok then ctx.state.progress=tonumber(progress) end
        end
        if (ctx.state.progress or 0)>=30 then
            local katana=A.path(S.Workspace,"Map","Waterfall","SealedKatana")
            assert(katana,"Khong tim thay SealedKatana tai duong dan goc.")
            if R:Move(ctx,A.cf(katana)) and R:Cool("yamaPull",2) then
                local click=katana:FindFirstChildWhichIsA("ClickDetector",true)
                assert(click and CAP.click,"Can ClickDetector va fireclickdetector de rut Yama.")
                CAP.click(click)
            end
            return "Dang yeu cau rut Yama; cho inventory xac nhan"
        end
        return A.elite(ctx)
    end,function() A.needBF(3); assert(CAP.click,"Delta chua cung cap fireclickdetector.") end)

    R:Register("rengoku","Rengoku",0.25,"movement",function(ctx)
        if A.tool("Rengoku") then R:Notice("Rengoku da co trong inventory dang mang."); R:SetJob(ctx.id,false); return end
        if A.tool("Hidden Key") then
            A.equip("Hidden Key")
            R:Move(ctx,{6571.81885,296.689758,-6966.76514})
            return "Dang dua Hidden Key den phong Rengoku"
        end
        local target=A.enemy({"Snow Lurker [Lv. 1375]","Arctic Warrior [Lv. 1350]"})
        if target then return A.attack(ctx,target,A.defaultWeapon()) end
        R:Move(ctx,{5518.00684,60.5559731,-6828.80518})
        return "Cho Snow Lurker / Arctic Warrior"
    end,function() A.needBF(2) end)
    R:Register("factory","Factory",0.25,"movement",function(ctx)
        local core=A.enemy("Core")
        if core then return A.attack(ctx,core,A.defaultWeapon()) end
        if A.template("Core") then R:Move(ctx,{448.46756,199.356781,-441.389252}) end
        return "Cho Factory Core; khong danh model trong ReplicatedStorage"
    end,function() A.needBF(2) end)

    R:Register("secondSea","Mo Second Sea",0.3,"movement",function(ctx)
        local boss=A.enemy("Ice Admiral [Lv. 700] [Boss]")
        local door=A.path(S.Workspace,"Map","Ice","Door")
        if boss and door and door:IsA("BasePart") and not door.CanCollide then
            ctx.state.sawBoss=true
            return A.attack(ctx,boss,A.defaultWeapon())
        end
        if ctx.state.sawBoss or (door and door:IsA("BasePart") and not door.CanCollide) then
            R:Comm(ctx,10,"TravelDressrosa")
            return "Dang yeu cau server mo Second Sea"
        end
        if A.tool("Key") then
            local key=A.equip("Key")
            if R:Move(ctx,{1347.7124,37.3751602,-1325.6488}) and R:Cool("iceDoor",2) then key:Activate() end
            return "Dang mo cua Ice Admiral"
        end
        if R:Move(ctx,{4849.29883,5.65138149,719.611877}) then R:Comm(ctx,3,"DressrosaQuestProgress","Detective") end
        return "Dang nhan Key tu Detective"
    end,function() A.needBF(1,700) end)
    R:Register("thirdSea","Mo Third Sea",0.3,"movement",function(ctx)
        local boss=A.enemy("rip_indra [Lv. 1500] [Boss]")
        if boss then ctx.state.sawBoss=true; return A.attack(ctx,boss,A.defaultWeapon()) end
        if ctx.state.sawBoss then R:Comm(ctx,10,"TravelZou"); return "Dang yeu cau TravelZou" end
        ctx.state.phase=ctx.state.phase or 1
        if ctx.state.phase<=2 then
            if R:Move(ctx,{-1925.56482,12.8456564,1737.36609}) then
                local ok=R:Comm(ctx,3,"ZQuestProgress",ctx.state.phase==1 and "Check" or "Begin")
                if ok then ctx.state.phase=ctx.state.phase+1; ctx.state.began=os.clock() end
            end
        else
            R:Move(ctx,{-26640.7559,6.94934607,439.43512})
            if os.clock()-(ctx.state.began or os.clock())>20 then R:Comm(ctx,15,"TravelZou") end
        end
        return "Cho quest/server xac nhan dieu kien Third Sea"
    end,function() A.needBF(2,1500) end)

    local saberRoute={
        {cf={-1421.87024,55.4666862,21.7750397}}, {cf={-1647.19556,29.1544189,438.299408}},
        {cf={-1324.10144,31.4560413,-461.404114}}, {cf={-1152.38464,9.74718285,-700.309875}},
        {cf={-1180.89563,21.0007095,187.861374}}, {cf={-1610.00757,11.5049858,164.001587},delay=2},
        {cf={1114.55762,4.9214654,4349.2334},tool="Torch",activate=true,delay=2},
        {cf={1114.26721,4.16943789,4366.15332},delay=2},
        {cf={1397.0614,37.3480072,-1321.03955},tool="Cup",delay=3},
        {cf={1457.87976,88.2521744,-1390.39575},tool="Cup",command={"ProQuestProgress","SickMan"}},
        {cf={-909.106689,13.7520342,4077.34888},command={"ProQuestProgress","RichSon"}},
        {cf={-2852.90234,7.56227827,5367.72412},enemy="Mob Leader [Lv. 120] [Boss]"},
        {cf={-909.106689,13.7520342,4077.34888},command={"ProQuestProgress","RichSon"}},
        {cf={-1405.84094,29.8519993,5.05432224},tool="Relic",activate=true},
        {cf={-1458.89502,29.8870335,-50.633564},enemy="Saber Expert [Lv. 200] [Boss]"},
    }
    R:Register("saberQuest","Saber Quest",0.25,"movement",function(ctx)
        if A.tool("Saber") then R:Notice("Saber da co trong inventory dang mang."); R:SetJob(ctx.id,false); return end
        local final=A.path(S.Workspace,"Map","Jungle","Final","Part")
        if final and final:IsA("BasePart") and not final.CanCollide then return A.boss(ctx,"Saber Expert [Lv. 200] [Boss]",false) end
        if A.route(ctx,saberRoute) then
            R:Notice("Da chay het cac buoc Saber goc. Kiem tra inventory/quest trong game.")
            R:SetJob(ctx.id,false)
        end
        return "Saber / buoc " .. tostring(ctx.state.routeIndex or 1)
    end,function() A.needBF(1,200) end)

    local bartiloMaze={
        {cf={-1850.49329,13.1789551,1750.89685}}, {cf={-1858.87305,19.3777466,1712.01807}},
        -- Source moved to a Sea 3 coordinate but checked this Sea 2 target. Use its checked target.
        {cf={-1803.94324,16.5789185,1750.89685}}, {cf={-1858.55835,16.8604317,1724.79541}},
        {cf={-1869.54224,15.987854,1681.00659}}, {cf={-1800.0979,16.4978027,1684.52368}},
        {cf={-1819.26343,14.795166,1717.90625}}, {cf={-1813.51843,14.8604736,1724.79541}},
    }
    R:Register("bartilo","Bartilo Quest",0.3,"movement",function(ctx)
        if R:Cool("bartiloProgress",3) then
            local ok,result=R:Comm(ctx,3,"BartiloQuestProgress","Bartilo")
            if ok then ctx.state.progress=tonumber(result) end
        end
        local progress=ctx.state.progress
        if progress==0 then
            local quest={quest="BartiloQuest",stage=1,name="Swan Pirate",npc={-456.28952,73.0200958,299.895966}}
            if not A.ensureQuest(ctx,quest) then return "Nhan quest Bartilo" end
            local target=A.enemy("Swan Pirate [Lv. 775]")
            if target then return A.attack(ctx,target,A.defaultWeapon()) end
            R:Move(ctx,{1057.92761,137.614319,1242.08069})
        elseif progress==1 then return A.boss(ctx,"Jeremy [Lv. 850] [Boss]",false)
        elseif progress==2 then
            if A.route(ctx,bartiloMaze) then A.resetRoute(ctx); return "Da di het me cung; cho server cap nhat" end
        elseif progress and progress>=3 then R:Notice("Server bao Bartilo da hoan thanh."); R:SetJob(ctx.id,false)
        end
        return "Bartilo progress: " .. tostring(progress or "dang cho")
    end,function() A.needBF(2,800) end)

    local torchRoute={
        {cf={-10752.7695,412.229523,-9366.36328},tool="Holy Torch",activate=true},
        {cf={-11673.4111,331.749023,-9474.34668},tool="Holy Torch",activate=true},
        {cf={-12133.3389,519.47522,-10653.1904},tool="Holy Torch",activate=true},
        {cf={-13336.5,485.280396,-6983.35254},tool="Holy Torch",activate=true},
        {cf={-13487.4131,334.84845,-7926.34863},tool="Holy Torch",activate=true},
    }
    local chaliceRoute={
        {command={"activateColor","Winter Sky"}}, {cf={-5420.16602,1084.9657,-2666.8208}},
        {command={"activateColor","Pure Red"}}, {cf={-5414.41357,309.865753,-2212.45776}},
        {command={"activateColor","Snow White"}}, {cf={-4971.47559,331.565765,-3720.02954}},
        {cf={-5560.27295,313.915466,-2663.89795},tool="God's Chalice",activate=true},
    }
    R:Register("holyTorch","Holy Torch route",0.25,"movement",function(ctx)
        if A.route(ctx,torchRoute) then R:Notice("Da di het 5 diem torch goc; kiem tra trang thai puzzle."); R:SetJob(ctx.id,false) end
        return "Torch / buoc " .. tostring(ctx.state.routeIndex or 1)
    end,function() A.needBF(3); assert(A.tool("Holy Torch"),"Can co Holy Torch truoc.") end)
    R:Register("tushita","Tushita / Chalice / Elite",0.3,"movement",function(ctx)
        if A.tool("Tushita") then R:Notice("Tushita da co trong inventory dang mang."); R:SetJob(ctx.id,false); return end
        local state=ctx.state
        if state.phase=="longma" then return A.boss(ctx,"Longma [Lv. 2000] [Boss]",false) end
        if A.tool("Holy Torch") then
            if state.phase~="torches" then A.resetRoute(ctx); state.phase="torches" end
            if A.route(ctx,torchRoute) then A.resetRoute(ctx); state.phase="longma" end
            return "Dang thuc hien Holy Torch"
        end
        if state.phase=="pickup" or A.enemy("rip_indra True Form [Lv. 5000] [Raid Boss]") then
            state.phase="pickup"
            R:Move(ctx,{5148.03613,162.352493,910.548218})
            state.pickupStarted=state.pickupStarted or os.clock()
            assert(os.clock()-state.pickupStarted<150,"Chua nhan duoc Holy Torch. Kiem tra portal, cap do va dieu kien puzzle trong game.")
            return "Cho nhan Holy Torch tu portal"
        end
        if A.tool("God's Chalice") then
            if state.phase~="chalice" then A.resetRoute(ctx); state.phase="chalice" end
            if A.route(ctx,chaliceRoute) then A.resetRoute(ctx); state.phase="pickup" end
            return "Dang kich hoat mau Haki va Chalice (can so huu cac mau)"
        end
        return A.elite(ctx)
    end,function() A.needBF(3,2000) end)

    R:Register("rainbow","Rainbow Haki",0.3,"movement",function(ctx)
        local quest,title=A.questUI()
        assert(quest,"Quest UI chua tai.")
        if not quest.Visible then
            if R:Move(ctx,{-11891.202148438,930.57678222656,-8760.0498046875}) then
                ctx.state.hornedPhase=ctx.state.hornedPhase or 1
                local ok
                if ctx.state.hornedPhase==1 then ok=R:Comm(ctx,2,"HornedMan")
                else ok=R:Comm(ctx,2,"HornedMan","Bet") end
                if ok then ctx.state.hornedPhase=3-ctx.state.hornedPhase end
            end
            return "Dang nhan quest Horned Man"
        end
        for _,name in ipairs({"Stone [Lv. 1550] [Boss]","Island Empress [Lv. 1675] [Boss]","Kilo Admiral [Lv. 1750] [Boss]","Captain Elephant [Lv. 1875] [Boss]","Beautiful Pirate [Lv. 1950] [Boss]"}) do
            if A.textHas(title,name) then return A.boss(ctx,name,false) end
        end
        return "Hay bo quest khac truoc khi nhan Rainbow Haki"
    end,function() A.needBF(3) end)

    R:Register("observationV2","Citizen / Observation V2",0.35,"movement",function(ctx)
        if A.tool("Fruit Bowl") then
            if R:Move(ctx,{-10920.125,624.20275878906,-10266.995117188}) then
                ctx.state.kenPhase=ctx.state.kenPhase or 1
                local ok,result=R:Comm(ctx,3,"KenTalk2",ctx.state.kenPhase==1 and "Start" or "Buy")
                if ok then
                    ctx.state.kenPhase=3-ctx.state.kenPhase
                    if result~=nil and R:Cool("kenReply",15) then R:Notice("KenTalk2: " .. tostring(result)) end
                end
            end
            return "Dang giao Fruit Bowl"
        end
        if A.tool("Banana") and A.tool("Apple") and A.tool("Pineapple") then
            if R:Move(ctx,{-12444.78515625,332.40396118164,-7673.1806640625}) then R:Comm(ctx,3,"CitizenQuestProgress","Citizen") end
            return "Dang giao trai cay cho Citizen"
        end
        local quest,title=A.questUI()
        assert(quest,"Quest UI chua tai.")
        if quest.Visible and A.textHas(title,"Forest Pirate") then
            local target=A.enemy("Forest Pirate [Lv. 1825]")
            if target then return A.attack(ctx,target,A.defaultWeapon()) end
            R:Move(ctx,{-13277.568359375,370.34185791016,-7821.1572265625})
        elseif quest.Visible and A.textHas(title,"Captain Elephant") then return A.boss(ctx,"Captain Elephant [Lv. 1875] [Boss]",false)
        else
            local food=A.nearestItem("food",{"Apple","Banana","Pineapple"})
            if food then A.collect(ctx,food); return "Dang nhat " .. food.Name end
            if R:Move(ctx,{-12444.78515625,332.40396118164,-7673.1806640625}) then
                ctx.state.citizenPhase=ctx.state.citizenPhase or 1
                local ok
                if ctx.state.citizenPhase==1 then ok=R:Comm(ctx,5,"CitizenQuestProgress","Citizen")
                else ok=R:Comm(ctx,5,"StartQuest","CitizenQuest",1) end
                if ok then ctx.state.citizenPhase=3-ctx.state.citizenPhase end
            end
        end
        return "Cho Citizen/quest/fruit duoc server cap nhat; luong du lieu goc"
    end,function() A.needBF(3,1800) end)

    R:Register("observationFarm","Luyen Observation",0.5,"movement",function(ctx)
        local names={"Galley Captain [Lv. 650]","Ship Engineer [Lv. 1275]","Marine Commodore [Lv. 1700]"}
        local locations={{5533.29785,88.1079102,4852.3916},{918.558777,40.0827065,32766.498},{2490.0844726563,190.4232635498,-7160.0502929688}}
        A.enableKen(ctx)
        local target=A.enemy(names[R.sea])
        local screen=A.path(P,"PlayerGui","ScreenGui")
        local active=screen and screen:FindFirstChild("ImageLabel")~=nil
        if target then
            R:Move(ctx,A.part(target).CFrame*CFrame.new(active and 3 or 10,active and 0 or 35,0))
        else R:Move(ctx,locations[R.sea]) end
        if active then ctx.state.missingSince=nil else R:MaybeHop(ctx,65) end
        return active and "Ken UI dang hoat dong; khong tu tan cong" or "Cho Ken phuc hoi; khong gia lap Exp"
    end,function() A.needBF() end)

    R:Register("superhuman","Superhuman",0.5,"movement",function(ctx)
        if A.tool("Superhuman") then C.weapon="Superhuman"; R:SetJob(ctx.id,false); return "Da co Superhuman" end
        local chain={{"Black Leg","BuyBlackLeg"},{"Electro","BuyElectro"},{"Fishman Karate","BuyFishmanKarate"},{"Dragon Claw","DragonClaw"}}
        for index=#chain,1,-1 do
            local name=chain[index][1]
            if A.tool(name) then
                local level=A.toolLevel(name)
                assert(level,"Khong tim thay Level mastery cua " .. name)
                if level<300 then return A.farm(ctx,nil,name) end
                if index==4 then R:Comm(ctx,4,"BuySuperhuman")
                elseif index==3 then
                    ctx.state.clawPhase=ctx.state.clawPhase or "1"
                    local ok=R:Comm(ctx,3,"BlackbeardReward","DragonClaw",ctx.state.clawPhase)
                    if ok then ctx.state.clawPhase=ctx.state.clawPhase=="1" and "2" or "1" end
                else R:Comm(ctx,4,chain[index+1][2]) end
                return "Cho server xac nhan mua vo tiep theo"
            end
        end
        R:Comm(ctx,4,"BuyBlackLeg")
        return "Dang yeu cau mua Black Leg"
    end,function() A.needBF() end)
    R:Register("deathStep","Death Step",0.5,"movement",function(ctx)
        if A.tool("Death Step") then C.weapon="Death Step"; R:SetJob(ctx.id,false); return end
        if not A.tool("Black Leg") then R:Comm(ctx,4,"BuyBlackLeg"); return "Can Black Leg" end
        local mastery=A.toolLevel("Black Leg")
        assert(mastery,"Khong doc duoc mastery Black Leg.")
        if mastery<450 then return A.farm(ctx,nil,"Black Leg") end
        R:Comm(ctx,5,"BuyDeathStep")
        return "Yeu cau Death Step; server kiem tra cua/Fragments/Beli"
    end,function() A.needBF() end)
    local electricRoute={
        {cf={-10371.4717,330.764496,-10131.4199},command={"BuyElectricClaw","Start"}},
        {cf={-12550.532226563,336.22631835938,-7510.4233398438},delay=0.1},
        {cf={-10371.4717,330.764496,-10131.4199},command={"BuyElectricClaw"}},
    }
    R:Register("electricClaw","Electric Claw",0.25,"movement",function(ctx)
        if A.tool("Electric Claw") then C.weapon="Electric Claw"; R:SetJob(ctx.id,false); return end
        if not A.tool("Electro") then R:Comm(ctx,4,"BuyElectro"); return "Can Electro" end
        local mastery=A.toolLevel("Electro")
        assert(mastery,"Khong doc duoc mastery Electro.")
        if mastery<400 then return A.farm(ctx,nil,"Electro") end
        if A.route(ctx,electricRoute) then A.resetRoute(ctx) end
        return "Electric Claw / buoc " .. tostring(ctx.state.routeIndex or 1)
    end,function() A.needBF(3) end)

    R:Register("randomBone","Mua Bones Surprise",10,nil,function(ctx)
        local ok,result=R:Comm(ctx,10,"Bones","Buy",1,1)
        return ok and ("Bones response: " .. tostring(result)) or "Cho cooldown"
    end,function() A.needBF(3) end)
    R:Register("randomFruit","Mua trai ngau nhien",60,nil,function(ctx)
        local ok,result=R:Comm(ctx,60,"Cousin","Buy")
        return ok and ("Cousin response: " .. tostring(result)) or "Cho cooldown"
    end,function() A.needBF() end)
    R:Register("buyColor","Mua Buso Color",10,nil,function(ctx)
        local ok,result=R:Comm(ctx,10,"ColorsDealer","2")
        if ok then R:MaybeHop(ctx,40) end
        return "ColorsDealer response: " .. tostring(result)
    end,function() A.needBF(); assert(R.sea>1,"Can Sea 2/3.") end)
    R:Register("buySwords","Mua Legendary Sword",10,nil,function(ctx)
        ctx.state.index=((ctx.state.index or 0)%3)+1
        local ok,result=R:Comm(ctx,10,"LegendarySwordDealer",tostring(ctx.state.index))
        if ok then R:MaybeHop(ctx,45) end
        return "LegendarySwordDealer response: " .. tostring(result)
    end,function() A.needBF(2) end)
end


D.itemBosses = {
    {kind="bf",sea=1,item="Pole",name="Thunder God [Lv. 575] [Boss]",pos={-7917.53613,5616.61377,-2277.78564}},
    {kind="bf",sea=2,item="Swan Glasses",name="Don Swan [Lv. 1000] [Boss]",pos={2191.1674804688,15.177842140198,694.69873046875}},
    {kind="bf",sea=2,item="Dark Coat",name="Darkbeard [Lv. 1000] [Raid Boss]",pos={3798.4575195313,13.826690673828,-3399.806640625}},
    {kind="bf",sea=3,item="Beautiful Pirate",name="Beautiful Pirate [Lv. 1950] [Boss]",pos={5310.80957,22.5622349,129.390533}},
    {kind="kl",sea=1,item="Bisento",name="Quake Woman [Lv. 1925]",pos={6446.09375,257.23422241211,936.24401855469}},
    {kind="kl",sea=1,item="Saber",name="Expert Swordman [Lv. 3000]",pos={9725.2412109375,36.836204528809,-3905.3288574219}},
    {kind="kl",sea=2,item="Anubis Axe",name="Anubis [Lv.3150]",pos={9534.728515625,132.2279510498,1017.6542358398}},
    {kind="kl",sea=2,item="Adventure Knife",name="Flame User [Lv.3200]",pos={9959.751953125,211.72598266602,1910.8186035156}},
    {kind="kl",sea=2,item="Enma",name="King Samurai [Lv. 3500]",pos={1655.3447265625,394.88348388672,169.51582336426}},
    {kind="kl",sea=2,item="Jack o lantern (legacy event)",name="Jack o lantern [Lv. 10000]",pos={11638.2432,263.204742,6170.23145}},
}
R:Register("itemBoss","Farm vat pham tu boss",0.25,"movement",function(ctx)
    local data
    for _,entry in ipairs(D.itemBosses) do
        if entry.kind==R.kind and entry.sea==R.sea and entry.name==C.itemBoss then data=entry; break end
    end
    assert(data,"Chon vat pham/boss hop le cho Sea hien tai.")
    return A.boss(ctx,data.name,false,data.pos)
end)
if R.kind=="kl" then
    R:Register("kaido","Kaido / DragonGem",0.25,"movement",function(ctx)
        local dragon=A.enemy("Dragon [Lv. 5000]")
        if dragon then return A.attack(ctx,dragon,A.defaultWeapon()) end
        if A.tool("DragonGem") then
            local tool=A.equip("DragonGem")
            if R:Move(ctx,{1294.99878,462.692261,7367.66113}) and R:Cool("dragonGem",3) then tool:Activate() end
            return "Dang su dung DragonGem tai altar goc"
        end
        return A.boss(ctx,"Elite Skeleton [Lv. 3100]",false,{1378.60546875,139.00987243652,7331.2514648438})
    end,function() A.needKL(2) end)
    R:Register("bigMom","BigMom / Monster (legacy)",0.25,"movement",function(ctx)
        local boss=A.enemy("Monster [Lv. 2500]")
        if boss then return A.attack(ctx,boss,A.defaultWeapon()) end
        if A.tool("Gem") then
            local altar=A.path(S.Workspace,"Island","K - Zombie Island","SummonAltar","Handle")
            assert(altar,"Khong con altar tai duong dan du lieu goc.")
            local tool=A.equip("Gem")
            if R:Move(ctx,altar.CFrame*CFrame.new(0,-1,1)) and R:Cool("monsterGem",3) then tool:Activate() end
            return "Dang su dung Gem tai altar"
        end
        return A.boss(ctx,"Shadow Master [Lv. 1600]",false,{388.6223449707,225.86317443848,6532.1547851563})
    end,function() A.needKL(1) end)
    R:Register("seaKing","Sea King + Legacy Island",0.4,"movement",function(ctx)
        local folder=S.Workspace:FindFirstChild("SeaMonster")
        assert(folder,"SeaMonster chua tai / game da doi cau truc.")
        for _,model in ipairs(folder:GetDescendants()) do
            if model.Name=="SeaKing" and A.live(model) then
                ctx.state.sawKing=true
                return A.attack(ctx,model,A.defaultWeapon())
            end
        end
        if ctx.state.sawKing then
            for index=1,4 do
                local chest=A.path(S.Workspace,"Island","Legacy Island"..tostring(index),"ChestSpawner")
                if chest and A.part(chest) then
                    R:Move(ctx,A.cf(chest)); A.interact(chest)
                    return "Dang den ruong Legacy Island "..tostring(index)
                end
            end
        end
        R:MaybeHop(ctx,35)
        return "Cho SeaKing / ruong duoc stream vao client"
    end,function() A.needKL(2) end)
end

function A.selectedPlayer()
    assert(C.player~="","Chon nguoi choi truoc.")
    local player=S.Players:FindFirstChild(C.player)
    assert(player and player:IsA("Player") and player~=P,"Nguoi choi da roi server / lua chon khong hop le.")
    return player
end
R:Register("spectate","Quan sat nguoi choi",0.4,nil,function()
    local player=A.selectedPlayer()
    local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    local camera=S.Workspace.CurrentCamera
    if humanoid and camera then R:Patch("spectate",camera,"CameraSubject",humanoid) end
    return "Quan sat "..player.Name
end,function() A.selectedPlayer() end,function()
    R:Restore("spectate")
    local camera=S.Workspace.CurrentCamera
    local subject=camera and camera.CameraSubject
    if camera and (not subject or not subject.Parent or (subject:IsA("Humanoid") and (subject.Health<=0 or not subject:IsDescendantOf(S.Workspace)))) then
        local _,humanoid=A.character()
        if humanoid then camera.CameraSubject=humanoid end
    end
end)
R:Register("pvp","Danh nguoi choi da chon",0.25,"movement",function(ctx)
    local player=A.selectedPlayer()
    if not A.live(player.Character) then return "Cho muc tieu hoi sinh" end
    if R.kind=="bf" and R:Cool("enablePvp",10) then R:Comm(ctx,10,"EnablePvp") end
    return A.attack(ctx,player.Character,C.combatWeapon~="" and C.combatWeapon or A.defaultWeapon())
end,function() A.selectedPlayer() end)
if R.kind=="bf" then
    R:Register("playerHunter","Player Hunter Quest",0.3,"movement",function(ctx)
        local quest,title=A.questUI()
        assert(quest,"Quest UI chua tai.")
        if not quest.Visible then
            if R:Move(ctx,{-5560.00390625,313.74130249023,-2838.4792480469}) then R:Comm(ctx,4,"PlayerHunter") end
            return "Nhan Player Hunter"
        end
        local target
        for _,player in ipairs(S.Players:GetPlayers()) do
            if player~=P and title:find(player.Name,1,true) and (not target or #player.Name>#target.Name) then target=player end
        end
        if target and A.live(target.Character) then
            return A.attack(ctx,target.Character,C.combatWeapon~="" and C.combatWeapon or A.defaultWeapon())
        end
        return "Cho nguoi choi trong quest; khong chon nham nguoi khac"
    end,function() A.needBF(3) end)
    R:Register("gunAim","Gun aim (RemoteFunctionShoot cu)",0.5,nil,function(ctx)
        local player=A.selectedPlayer()
        local char=A.character()
        if not char or not A.live(player.Character) then return "Cho nhan vat" end
        local tool=char:FindFirstChildOfClass("Tool")
        if not tool then return "Hay cam sung" end
        assert(tool:FindFirstChild("RemoteFunctionShoot"),"Sung hien tai khong co API RemoteFunctionShoot cua ban goc.")
        if R.aimTool~=tool then
            if R.aimConnection then R.aimConnection:Disconnect() end
            R.aimTool=tool
            R.aimConnection=R:Connect(tool.Activated,function()
                if not R:Active(ctx) then return end
                R:Action("gunAimShot",function()
                    local selected=A.selectedPlayer()
                    if A.live(selected.Character) then
                        local part=A.part(selected.Character)
                        R:Call(ctx,tool:FindFirstChild("RemoteFunctionShoot"),C.attackInterval,part.Position,part)
                    end
                end)
            end)
        end
        return "Ngam theo Tool.Activated; ho tro nut danh tren mobile"
    end,function() A.needBF(); A.selectedPlayer() end,function()
        if R.aimConnection then R.aimConnection:Disconnect(); R.aimConnection=nil end
        R.aimTool=nil
    end)
elseif R.kind=="kl" then
    R:Register("bounty","Bounty round-robin",0.3,"movement",function(ctx)
        local list=S.Players:GetPlayers()
        local current=ctx.state.target
        if not current or not current.Parent or not A.live(current.Character) or os.clock()-(ctx.state.since or 0)>35 then
            ctx.state.target=nil
            for _=1,#list do
                ctx.state.index=((ctx.state.index or 0)%#list)+1
                local candidate=list[ctx.state.index]
                if candidate~=P and A.live(candidate.Character) then
                    ctx.state.target=candidate; ctx.state.since=os.clock(); break
                end
            end
        end
        if ctx.state.target then
            return A.attack(ctx,ctx.state.target.Character,C.combatWeapon~="" and C.combatWeapon or A.defaultWeapon())
        end
        R:MaybeHop(ctx,40)
        return "Khong co muc tieu dang song"
    end,function() A.needKL() end)
end


D.shop = {
    {name="Geppo",commands={{"BuyHaki","Geppo"}}},
    {name="Buso Haki",commands={{"BuyHaki","Buso"}}},
    {name="Ken Haki",commands={{"KenTalk","Buy"}}},
    {name="Soru",commands={{"BuyHaki","Soru"}}},
    {name="Black Leg",commands={{"BuyBlackLeg"}}},
    {name="Electro",commands={{"BuyElectro"}}},
    {name="Fishman Karate",commands={{"BuyFishmanKarate"}}},
    {name="Dragon Claw",commands={{"BlackbeardReward","DragonClaw","1"},{"BlackbeardReward","DragonClaw","2"}}},
    {name="Superhuman",commands={{"BuySuperhuman"}}},
    {name="Death Step",commands={{"BuyDeathStep"}}},
    {name="Sharkman Karate",commands={{"BuySharkmanKarate",true},{"BuySharkmanKarate"}}},
    {name="Electric Claw",commands={{"BuyElectricClaw"}}},
    {name="Bisento",commands={{"BuyItem","Bisento"}}},
    {name="Dual-Headed Blade",commands={{"BuyItem","Dual-Headed Blade"}}},
    {name="Soul Cane",commands={{"BuyItem","Soul Cane"}}},
    {name="Triple Katana",commands={{"BuyItem","Triple Katana"}}},
    {name="Pipe",commands={{"BuyItem","Pipe"}}},
    {name="Dual Katana",commands={{"BuyItem","Dual Katana"}}},
    {name="Iron Mace",commands={{"BuyItem","Iron Mace"}}},
    {name="Black Cape",commands={{"BuyItem","Black Cape"}}},
    {name="Swordsman Hat",commands={{"BuyItem","Swordsman Hat"}}},
    {name="Tomoe Ring",commands={{"BuyItem","Tomoe Ring"}}},
    {name="Race Ghoul",commands={{"Ectoplasm","BuyCheck",4},{"Ectoplasm","Change",4}}},
    {name="Race Cyborg",commands={{"CyborgTrainer","Buy"}}},
    {name="Random Race",commands={{"BlackbeardReward","Reroll","2"}}},
    {name="Reset Stats",commands={{"BlackbeardReward","Refund","2"}}},
    {name="Microchip (Order)",commands={{"BlackbeardReward","Microchip","2"}}},
    {name="Slingshot",commands={{"BuyItem","Slingshot"}}},
    {name="Musket",commands={{"BuyItem","Musket"}}},
    {name="Refined Slingshot",commands={{"BuyItem","Refined Slingshot"}}},
    {name="Cannon",commands={{"BuyItem","Cannon"}}},
    {name="Bizarre Rifle",commands={{"Ectoplasm","Buy",1}}},
}
D.codes={
    bf={"UPD15","FUDD10","BIGNEWS","THEGREATACE","SUB2GAMERROBOT_RESET1","StrawHatMaine","Sub2OfficialNoobie","SUB2NOOBMASTER123","Sub2UncleKizaru","Axiore","TantaiGaming","THIRDSEA","2BILLION","1MLIKES_RESET","UPD16"},
    kl={"1MFAV","Update2_5","DinoxLive","Peodiz"},
}
R:Register("purchase","Mua da xac nhan",0.4,nil,function(ctx)
    ctx.state.index=ctx.state.index or 1
    local command=R.purchaseCommands and R.purchaseCommands[ctx.state.index]
    if not command then R:SetJob(ctx.id,false); R:Notice("Da gui xong lenh mua. Xem phan hoi server/inventory; khong tu coi la mua thanh cong."); return end
    local ok,result=R:Comm(ctx,1,table.unpack(command))
    if ok then
        R:Log("INFO","Shop "..tostring(command[1])..": "..tostring(result))
        ctx.state.index=ctx.state.index+1
    end
    return "Dang gui lenh mua " .. tostring(command[1])
end,function() A.needBF() end)
function A.purchase(commands)
    assert(not R.jobs.purchase.enabled,"Mot giao dich dang duoc gui. Hay doi hoan tat.")
    R.purchaseCommands=commands
    R:SetJob("purchase",true)
end
R:Register("redeem","Doi code",1,nil,function(ctx)
    ctx.state.index=ctx.state.index or 1
    local code=R.redeemQueue and R.redeemQueue[ctx.state.index]
    if not code then R:SetJob(ctx.id,false); R:Notice("Da gui het code. Xem ket qua server trong Nhat ky."); return end
    local remote=R.kind=="bf" and A.path(S.ReplicatedStorage,"Remotes","Redeem")
        or A.path(S.ReplicatedStorage,"Remotes","Functions","redeemcode")
    local ok,result=R:Call(ctx,remote,1,code)
    if ok then R:Log("INFO","Code "..code..": "..tostring(result)); ctx.state.index=ctx.state.index+1 end
    return "Dang doi code "..code
end)
function A.redeem(codes)
    assert(not R.jobs.redeem.enabled,"Danh sach code truoc dang chay.")
    local queue,seen={},{}
    for _,raw in ipairs(codes) do
        local code=tostring(raw):gsub("^%s+",""):gsub("%s+$","")
        if code~="" and not seen[code:lower()] then table.insert(queue,code); seen[code:lower()]=true end
    end
    assert(#queue>0,"Nhap code truoc.")
    R.redeemQueue=queue
    R:SetJob("redeem",true)
end

if R.kind=="bf" then
    C.trevorFruit=""
    R:Register("trevor","Trevor / Open Swan",0.35,"movement",function(ctx)
        local route={
            {cf={-342.28921508789,331.8864440918,643.62438964844},tool=C.trevorFruit},
            {command={"TalkTrevor","1"}}, {command={"TalkTrevor","2"}}, {command={"TalkTrevor","3"}},
        }
        if A.route(ctx,route) then
            R:Notice("Da gui hoi thoai Trevor; kiem tra cua/inventory. Khong tu mua trai ngau nhien.")
            R:SetJob(ctx.id,false)
        end
        return "Dang giao trai da chon cho Trevor"
    end,function() A.needBF(2); assert(A.isPhysicalFruit(A.tool(C.trevorFruit)),"Chon fruit vat ly dang mang truoc; khong chap nhan vu khi.") end)

    function A.raidActive()
        local timer=A.path(P,"PlayerGui","Main","Timer")
        assert(timer and timer:IsA("GuiObject"),"Khong tim thay Main.Timer cua Raid.")
        return timer.Visible
    end
    function A.raidIsland()
        local locations=A.path(S.Workspace,"_WorldOrigin","Locations")
        local map=A.path(S.Workspace,"Map","RaidMap")
        for index=5,1,-1 do
            local island=(locations and locations:FindFirstChild("Island "..tostring(index)))
                or (map and map:FindFirstChild("RaidIsland"..tostring(index)))
            local part=A.part(island)
            if part then return part,index end
        end
        return nil
    end
    function A.raidStart(ctx)
        if not A.tool("Special Microchip") then
            local ok,result=R:Comm(ctx,8,"RaidsNpc","Select",C.raid)
            if ok and result~=nil then ctx.state.raidReply=tostring(result) end
            R:MaybeHop(ctx,60)
            return "Cho chip: "..tostring(ctx.state.raidReply or C.raid)
        end
        local island=R.sea==2 and "CircleIsland" or "Boat Castle"
        local detector=A.path(S.Workspace,"Map",island,"RaidSummon2","Button","Main","ClickDetector")
        assert(detector and detector:IsA("ClickDetector"),"Khong tim thay RaidSummon2 theo du lieu goc.")
        assert(CAP.click,"Khong co fireclickdetector; mua chip va bat Raid thu cong, sau do dung Danh quai Raid.")
        if R:Cool("raidClick",5) then CAP.click(detector) end
        return "Da yeu cau bat Raid; cho Timer xac nhan"
    end
    function A.raidCombat(ctx, moveIsland)
        if not A.raidActive() then return "Chua o trong Raid" end
        local enemy=A.enemy(nil,650)
        if enemy then return A.attack(ctx,enemy,A.defaultWeapon()) end
        if moveIsland then
            local island,index=A.raidIsland()
            if island then R:Move(ctx,island.CFrame*CFrame.new(0,18,0)); return "Dang den Raid Island "..tostring(index) end
        end
        return "Cho quai / dao Raid tai vao client"
    end
    R:Register("raid","Auto Raid",0.25,"movement",function(ctx)
        if A.raidActive() then ctx.state.missingSince=nil; return A.raidCombat(ctx,true) end
        return A.raidStart(ctx)
    end,function() A.needBF(); assert(R.sea==2 or R.sea==3,"Raid can Sea 2/3.") end)
    R:Register("raidCombat","Danh quai Raid",0.25,"movement",function(ctx) return A.raidCombat(ctx,false) end,function() A.needBF(); assert(R.sea>1,"Can Sea 2/3.") end)
    R:Register("nextIsland","Tu chuyen dao Raid",0.3,"movement",function(ctx)
        if not A.raidActive() then return "Cho Raid bat dau" end
        local island,index=A.raidIsland()
        if island then R:Move(ctx,island.CFrame*CFrame.new(0,18,0)); return "Raid Island "..tostring(index) end
        return "Cho Island 1-5 duoc stream vao client"
    end,function() A.needBF(); assert(R.sea>1,"Can Sea 2/3.") end)
    R:Register("awaken","Auto Awake",4,nil,function(ctx)
        ctx.state.phase=ctx.state.phase or "Check"
        local ok,result=R:Comm(ctx,4,"Awakener",ctx.state.phase)
        if ok then
            ctx.state.phase=ctx.state.phase=="Check" and "Awaken" or "Check"
            return "Awakener response: "..tostring(result)
        end
        return "Cho cooldown"
    end,function() A.needBF(); assert(R.sea>1,"Can Sea 2/3.") end)
elseif R.kind=="kl" then
    R:Register("arena","Golden Arena",0.3,"movement",function(ctx)
        local char,humanoid=A.character()
        if not char then return "Cho hoi sinh" end
        if A.value(P,"Live",1)==0 then
            if R:Cool("arenaExit",30) then S.TeleportService:Teleport(4520749081,P) end
            return "Het luot Arena; yeu cau ve Sea 1"
        end
        local start=A.path(P,"PlayerGui","GoldenArena GUI","StartButton")
        assert(start,"Khong tim thay GoldenArena GUI.StartButton.")
        if start.Visible then
            if not ctx.state.mapSelected then
                local ok=R:Call(ctx,S.ReplicatedStorage:FindFirstChild("ChooseMapRemote"),5,"Easy")
                if ok then ctx.state.mapSelected=true end
            else R:Call(ctx,A.path(S.ReplicatedStorage,"GoldenArenaEvents","StartEvent"),5) end
            return "Dang yeu cau Arena Easy"
        end
        if humanoid.Health<humanoid.MaxHealth*0.35 then ctx.state.healing=true end
        if ctx.state.healing and humanoid.Health>=humanoid.MaxHealth*0.9 then ctx.state.healing=false end
        if ctx.state.healing then
            R:Move(ctx,{-9.3886852264404,259.456901550293,20.220664978027})
            if A.tool("Cyborg") and R:Cool("cyborgHeal",10) then A.equip("Cyborg"); A.key(ctx,"E",7) end
            return "Cho hoi mau; khong sua Health client"
        end
        local target=A.enemy()
        if target then
            local weapon=A.defaultWeapon()
            if C.weapon=="" and R:Cool("arenaWeapon",3) then
                local stats=P:FindFirstChild("PlayerStats")
                local keys={"FightingStyle","SwordName","DFName"}
                for _=1,3 do
                    ctx.state.weaponIndex=((ctx.state.weaponIndex or 0)%3)+1
                    local candidate=A.value(stats,keys[ctx.state.weaponIndex],"")
                    if A.tool(candidate) then ctx.state.weapon=candidate; break end
                end
            end
            return A.attack(ctx,target,C.weapon~="" and weapon or ctx.state.weapon or weapon)
        end
        R:Move(ctx,{-9.3886852264404,30.456901550293,20.220664978027})
        return "Cho wave tiep theo"
    end,function() A.needKL(0) end)
end


-- Reversible client utilities. No metatable hooks, fake damage, energy edits or identity spoofing.
CAP.networkOwner = type(isnetworkowner)=="function" and isnetworkowner or A.executorFunction("isnetworkowner")
C.espDistance = 12000
R.espMarkers = {}
function A.clearESP()
    for _,marker in pairs(R.espMarkers) do marker:Destroy() end
    table.clear(R.espMarkers)
end
function A.espSetting(key,value)
    C[key] = value == true
    local any=C.espPlayers or C.espChests or C.espFruits or C.espFlowers
    R:SetJob("esp",any)
end
R:Register("esp","ESP renderer",0.8,nil,function()
    local _,_,root=A.character()
    if not root then A.clearESP(); return "Cho nhan vat" end
    local wanted={}
    local function add(object,part,name,color)
        if not part then return end
        local distance=(part.Position-root.Position).Magnitude
        if distance<=C.espDistance then table.insert(wanted,{object=object,part=part,name=name,color=color,distance=distance}) end
    end
    if C.espPlayers then
        for _,player in ipairs(S.Players:GetPlayers()) do
            if player~=P and A.live(player.Character) then add(player,A.part(player.Character),player.Name,Color3.fromRGB(93,189,255)) end
        end
    end
    if C.espChests or C.espFruits or C.espFlowers then
        A.initItems()
        for object,kind in pairs(R.items) do
            if not object.Parent then R.items[object]=nil
            elseif A.worldItem(object) and ((kind=="chest" and C.espChests) or (kind=="fruit" and C.espFruits) or (kind=="flower" and C.espFlowers)) then
                add(object,A.part(object),object.Name,kind=="fruit" and Color3.fromRGB(71,233,163) or Color3.fromRGB(255,207,112))
            end
        end
    end
    table.sort(wanted,function(a,b) return a.distance<b.distance end)
    local keep={}
    for index=1,math.min(#wanted,100) do
        local item=wanted[index]
        local marker=R.espMarkers[item.object]
        if not marker then
            marker=UI:new("BillboardGui",{Name="SS_ESP",Size=UDim2.fromOffset(170,44),AlwaysOnTop=true,StudsOffset=Vector3.new(0,3,0),MaxDistance=C.espDistance},UI.gui)
            local label=UI:label(marker,"",UDim2.fromScale(1,1),nil,item.color,12)
            label.Name="Caption"; label.TextStrokeTransparency=0.4; label.TextXAlignment=Enum.TextXAlignment.Center
            R.espMarkers[item.object]=marker
        end
        marker.Adornee=item.part
        marker.MaxDistance=C.espDistance
        marker.Caption.Text=item.name.."\n"..tostring(math.floor(item.distance)).." studs"
        marker.Caption.TextColor3=item.color
        keep[item.object]=true
    end
    for object,marker in pairs(R.espMarkers) do if not keep[object] then marker:Destroy(); R.espMarkers[object]=nil end end
    return tostring(math.min(#wanted,100)).." nhan ESP"
end,nil,A.clearESP)

function A.releaseInputs()
    for key in pairs(R.pressedKeys or {}) do if CAP.vim then pcall(function() CAP.vim:SendKeyEvent(false,key,false,game) end) end end
    if R.pressedKeys then table.clear(R.pressedKeys) end
    if R.idleMouseDown and CAP.vu then
        pcall(function() CAP.vu:Button2Up(Vector2.zero,S.Workspace.CurrentCamera.CFrame) end)
        R.idleMouseDown=false
    end
    UI.vertical,UI.verticalInput,UI.drag=0,nil,nil
end
function A.clearFlight()
    if R.flight then
        for _,object in ipairs({R.flight.velocity,R.flight.orientation,R.flight.attachment}) do if object then object:Destroy() end end
        R.flight=nil
    end
    R:Restore("flight")
    UI.flyUp.Visible,UI.flyDown.Visible=false,false
    UI.vertical=0
end
R:Register("fly","Fly mobile",0.4,"movement",function()
    local _,humanoid,root=A.character()
    if not root then A.clearFlight(); return "Cho hoi sinh" end
    if not R.flight or R.flight.root~=root then
        A.clearFlight()
        R:CancelMove()
        local attachment=Instance.new("Attachment"); attachment.Name="SS_FlightAttachment"; attachment.Parent=root
        local velocity=Instance.new("LinearVelocity")
        velocity.Name="SS_FlightVelocity"; velocity.Attachment0=attachment; velocity.RelativeTo=Enum.ActuatorRelativeTo.World
        velocity.MaxForce=1000000; velocity.VectorVelocity=Vector3.zero; velocity.Parent=root
        local orientation=Instance.new("AlignOrientation")
        orientation.Name="SS_FlightOrientation"; orientation.Attachment0=attachment
        orientation.Mode=Enum.OrientationAlignmentMode.OneAttachment; orientation.MaxTorque=1000000; orientation.Responsiveness=20; orientation.Parent=root
        R.flight={root=root,humanoid=humanoid,attachment=attachment,velocity=velocity,orientation=orientation}
        R:Patch("flight",humanoid,"AutoRotate",false)
    end
    UI.flyUp.Visible,UI.flyDown.Visible=true,true
    return "Joystick di ngang + nut LEN/XUONG; keyboard Space/Control"
end,nil,A.clearFlight)
function A.flightStep()
    local f=R.flight
    if not f or not f.root.Parent or not R.jobs.fly.enabled then return end
    local camera=S.Workspace.CurrentCamera
    if not camera then return end
    local vertical=UI.vertical
    local direction=f.humanoid.MoveDirection
    if S.UserInputService:GetFocusedTextBox() then direction=Vector3.zero; vertical=0
    else
        if S.UserInputService:IsKeyDown(Enum.KeyCode.Space) then vertical=vertical+1 end
        if S.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vertical=vertical-1 end
    end
    local movement=Vector3.new(direction.X,math.clamp(vertical,-1,1),direction.Z)
    if movement.Magnitude>1 then movement=movement.Unit end
    f.velocity.VectorVelocity=movement*C.flySpeed
    local look=Vector3.new(camera.CFrame.LookVector.X,0,camera.CFrame.LookVector.Z)
    if look.Magnitude>0.01 then f.orientation.CFrame=CFrame.lookAt(Vector3.zero,look) end
end
R:Register("noclip","Noclip",1,nil,function() return "Chi thay doi collision nhan vat; khoi phuc khi tat" end,nil,function() R:Restore("noclip") end)
R:Register("speed","Walk / Jump override",0.4,nil,function()
    local _,humanoid=A.character()
    if not humanoid then return "Cho hoi sinh" end
    R:Patch("movementStats",humanoid,"WalkSpeed",C.walkSpeed)
    R:Patch("movementStats",humanoid,"UseJumpPower",true)
    R:Patch("movementStats",humanoid,"JumpPower",C.jumpPower)
    return "Thong so cuc bo; server co the gioi han"
end,nil,function() R:Restore("movementStats") end)
R:Register("infiniteJump","Nhay lap",10,nil,function() return "Su dung JumpRequest cua nut nhay mobile" end)
R:Register("waterPlatform","San nuoc cuc bo",0.15,nil,function()
    local _,_,root=A.character()
    if not root then return "Cho hoi sinh" end
    if not R.waterPlatform then
        local platform=Instance.new("Part")
        platform.Name="SS_LocalWaterPlatform"; platform.Anchored=true; platform.CanCollide=true
        platform.CanTouch=false; platform.CanQuery=false; platform.Transparency=0.7
        platform.Color=Color3.fromRGB(62,220,173); platform.Size=Vector3.new(22,1,22); platform.Parent=S.Workspace
        R.waterPlatform=platform
    end
    R.waterPlatform.CFrame=CFrame.new(root.Position.X,C.waterHeight-0.5,root.Position.Z)
    return "San o Y="..tostring(C.waterHeight).."; khong vo hieu hoa damage server"
end,nil,function() if R.waterPlatform then R.waterPlatform:Destroy(); R.waterPlatform=nil end end)
R:Register("autoAttack","Lap Tool:Activate",0.1,nil,function(ctx)
    local char=A.character()
    if not char then return "Cho nhan vat" end
    local tool=char:FindFirstChildOfClass("Tool")
    if not tool then return "Hay cam vu khi" end
    local safe=A.isCombatTool(tool)
    assert(safe,"Khong tu Activate vat pham khong xac dinh. Chon dung vu khi truoc.")
    if R:Cool("attack",C.attackInterval) then tool:Activate() end
    A.skills(ctx,tool)
    return "Tool:Activate; khong bypass cooldown cua server"
end)
R:Register("magnet","Gom quai co network ownership",0.65,nil,function()
    local quest=A.quest()
    assert(quest,"Khong co quest hien tai de chon dung loai quai.")
    local target=A.enemy(quest.mob,C.mobRange)
    if not target then return "Cho quai" end
    local anchor=A.part(target)
    local count=0
    for _,model in ipairs(A.enemies()) do
        if model~=target and A.matches(model.Name,quest.mob) and A.live(model) then
            local part=A.part(model)
            if (part.Position-anchor.Position).Magnitude<=C.mobRange and CAP.networkOwner(part) then
                part.CFrame=anchor.CFrame*CFrame.new((count%3-1)*3,0,math.floor(count/3)*3)
                count=count+1
                if count>=6 then break end
            end
        end
    end
    return "Gom "..tostring(count).." quai client dang so huu physics"
end,function() assert(CAP.networkOwner,"Khong co isnetworkowner; khong sua vi tri quai mot cach gia lap.") end)
R:Register("wear","Tu trang bi phu kien",6,nil,function()
    assert(C.accessory~="","Chon phu kien truoc.")
    local char=A.character()
    if not char then return "Cho nhan vat" end
    local equipped=char:FindFirstChild(C.accessory)
    if equipped and equipped:IsA("Accessory") then return "Phu kien da trang bi" end
    local selected=A.tool(C.accessory)
    assert(A.isAccessoryTool(selected),"Chi chap nhan ToolTip Wear/Accessory; khong tu Activate vat pham tieu hao.")
    local tool=A.equip(C.accessory)
    if tool then tool:Activate() end
    return "Da Activate phu kien; ket qua do game quyet dinh"
end)
if R.kind=="bf" then
    R:Register("agility","Race ability",6,nil,function(ctx)
        local remotes=S.ReplicatedStorage:FindFirstChild("Remotes")
        local event=remotes and (remotes:FindFirstChild("CommE") or remotes:FindFirstChild("CommE_"))
        R:Call(ctx,event,6,"ActivateAbility")
        return "Yeu cau race ability theo cooldown"
    end,function() A.needBF() end)
end
function A.fpsObject(object)
    if object:IsA("BasePart") then
        R:Patch("fps",object,"Material",Enum.Material.Plastic)
        R:Patch("fps",object,"Reflectance",0)
        R:Patch("fps",object,"CastShadow",false)
    elseif object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") or object:IsA("Fire") or object:IsA("Smoke") or object:IsA("Sparkles") or object:IsA("PostEffect") then
        R:Patch("fps",object,"Enabled",false)
    end
end
R:Register("fpsBoost","FPS Boost co khoi phuc",5,nil,function(ctx)
    if not ctx.state.initialized then
        ctx.state.initialized=true
        R:Patch("fps",S.Lighting,"GlobalShadows",false)
        local terrain=S.Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            R:Patch("fps",terrain,"WaterWaveSize",0)
            R:Patch("fps",terrain,"WaterWaveSpeed",0)
            R:Patch("fps",terrain,"WaterReflectance",0)
        end
        R.fpsQueue={}
        R.fpsConnection=R:Connect(S.Workspace.DescendantAdded,function(object)
            if R:Active(ctx) and #R.fpsQueue<4000 then table.insert(R.fpsQueue,object) end
        end)
        for index,object in ipairs(S.Workspace:GetDescendants()) do
            if not R:Active(ctx) then return end
            A.fpsObject(object)
            if index%250==0 then task.wait() end
        end
        for _,object in ipairs(S.Lighting:GetChildren()) do if R:Active(ctx) then A.fpsObject(object) end end
    end
    local queue=R.fpsQueue or {}
    R.fpsQueue={}
    for index,object in ipairs(queue) do
        if not R:Active(ctx) then return end
        if object.Parent then A.fpsObject(object) end
        if index%250==0 then task.wait() end
    end
    return "Da giam vat lieu/bong/effect; khong xoa map/texture"
end,nil,function()
    if R.fpsConnection then R.fpsConnection:Disconnect(); R.fpsConnection=nil end
    R.fpsQueue={}; R:Restore("fps")
end)
R:Register("noFog","Giam suong mu",2,nil,function()
    R:Patch("fog",S.Lighting,"FogEnd",1000000)
    for _,object in ipairs(S.Lighting:GetChildren()) do if object:IsA("Atmosphere") then R:Patch("fog",object,"Density",0) end end
    return "Hieu ung client; co khoi phuc"
end,nil,function() R:Restore("fog") end)
C.clientHour=14
R:Register("lighting","Gio hien thi cuc bo",1,nil,function()
    R:Patch("lighting",S.Lighting,"ClockTime",C.clientHour)
    return "Khong doi thoi gian/su kien cua server"
end,nil,function() R:Restore("lighting") end)
R:Register("antiAfk","Anti AFK",30,nil,function() return "Su dung mot ket noi Idled, khong lap ket noi" end,function() assert(CAP.vu,"VirtualUser khong co.") end)
R:Register("autoRejoin","Auto Rejoin",3,nil,function(ctx)
    local hasError=false
    local ok,message=pcall(function() return S.GuiService:GetErrorMessage() end)
    if ok and type(message)=="string" and message~="" then hasError=true end
    local overlay=A.path(S.CoreGui,"RobloxPromptGui","promptOverlay")
    if overlay then
        for _,object in ipairs(overlay:GetChildren()) do
            if object.Name=="ErrorPrompt" and object:IsA("GuiObject") and object.Visible then hasError=true end
        end
    end
    assert(ok or overlay,"Khong du quyen doc thong bao loi/rejoin.")
    if hasError and R:Cool("rejoin",30) then
        ctx.state.attempts=(ctx.state.attempts or 0)+1
        if ctx.state.attempts>3 then R:SetJob(ctx.id,false); R:Notice("Da thu rejoin 3 lan; dung de tranh lap vo han.","WARN"); return end
        S.TeleportService:Teleport(game.PlaceId,P)
    end
    return "Theo doi loi client; khong bao dam chay sau mat ket noi"
end)
R:Register("lockLevel","Dung tai level muc tieu",1,nil,function()
    local level=A.level()
    assert(level,"Khong doc duoc level.")
    if level>=C.lockLevel then
        local kick=C.lockAction=="Kick"
        R:StopAll()
        R:Notice("Da dat level muc tieu: "..tostring(level))
        if kick then P:Kick("ServerSad: da dat level muc tieu "..tostring(C.lockLevel)) end
    end
    return "Dung o level "..tostring(C.lockLevel)
end)
function A.webhookValid()
    assert(CAP.request,"POST can request/http_request cua Executor.")
    local url=C.webhook
    local valid=false
    for _,host in ipairs({"discord%.com","discordapp%.com","canary%.discord%.com","ptb%.discord%.com"}) do
        if url:match("^https://"..host.."/api/webhooks/%d+/[%w_%-]+$") then valid=true; break end
    end
    assert(valid,"Nhap webhook HTTPS Discord hop le, khong kem query. URL chi nam trong RAM, khong luu/log.")
end
function A.sendWebhook(ctx)
    A.webhookValid()
    local fields={{name="Game",value=R.placeName,inline=true},{name="Level",value=tostring(A.level() or "N/A"),inline=true}}
    if C.webhookUsername then table.insert(fields,{name="Roblox username (opt-in)",value=P.Name,inline=false}) end
    local payload={username="ServerSad",allowed_mentions={parse={}},embeds={{title="Trang thai da cho phep gui",color=4119725,fields=fields,timestamp=os.date("!%Y-%m-%dT%H:%M:%SZ")}}}
    local _,status=R:Http(ctx,{Url=C.webhook,Method="POST",Headers={["Content-Type"]="application/json"},Body=S.HttpService:JSONEncode(payload)})
    return "Webhook HTTP "..tostring(status)
end
R:Register("webhook","Webhook moi 10 phut",600,nil,A.sendWebhook,A.webhookValid)

A.settingRules={
    weapon={"string",120},bossWeapon={"string",120},combatWeapon={"string",120},accessory={"string",120},
    questMode={"string",160},boss={"string",160},itemBoss={"string",160},destination={"string",160},raid={"string",40},
    autoQuest={"boolean"},statMelee={"boolean"},statDefense={"boolean"},statSword={"boolean"},statGun={"boolean"},statFruit={"boolean"},
    skillZ={"boolean"},skillX={"boolean"},skillC={"boolean"},skillV={"boolean"},
    attackDistance={"number",2,25},tweenSpeed={"number",50,450},attackInterval={"number",0.1,2},skillInterval={"number",0.5,15},
    masteryHealth={"number",1,90},mobRange={"number",20,1500},statBatch={"number",1,100,true},
    flySpeed={"number",10,150},walkSpeed={"number",16,150},jumpPower={"number",30,200},waterHeight={"number",-100,200},
    espDistance={"number",100,50000},clientHour={"number",0,23},lockLevel={"number",1,10000,true},
}
A.configName="ServerSad_Delta_Android_v2.json"
function A.saveConfig()
    assert(CAP.write,"Executor khong co writefile.")
    local settings={}
    for key in pairs(A.settingRules) do settings[key]=C[key] end
    local encoded=S.HttpService:JSONEncode({version=2,settings=settings})
    local result=CAP.write(A.configName,encoded)
    assert(result~=false,"writefile tra ve false; chua the xac nhan luu cau hinh.")
    if CAP.isfile then assert(CAP.isfile(A.configName),"Khong tim thay tep sau writefile.") end
    if CAP.read then assert(CAP.read(A.configName)==encoded,"Du lieu doc lai khong khop; tep chua duoc luu dung.") end
    R:Notice("Da luu cau hinh. Khong luu job dang bat, hop, Kick, webhook, username, code.")
end
function A.loadConfig()
    assert(CAP.read,"Executor khong co readfile.")
    if CAP.isfile then assert(CAP.isfile(A.configName),"Chua co tep cau hinh.") end
    local raw=CAP.read(A.configName)
    assert(type(raw)=="string" and #raw<=32768,"Tep cau hinh khong hop le / qua lon.")
    local decoded=S.HttpService:JSONDecode(raw)
    assert(type(decoded)=="table" and decoded.version==2 and type(decoded.settings)=="table","Sai schema cau hinh.")
    local incoming={}
    for key,rule in pairs(A.settingRules) do
        local value=decoded.settings[key]
        if type(value)==rule[1] then
            if rule[1]=="number" then
                value=A.finite(value,rule[2],rule[3],C[key]); if rule[4] then value=math.floor(value) end
            elseif rule[1]=="string" then value=value:sub(1,rule[2]) end
            incoming[key]=value
        end
    end
    R:StopAll()
    for key,value in pairs(incoming) do C[key]=value end
    C.hopAbsent=false; C.lockAction="Stop"; C.webhookUsername=false
    UI:refresh()
    R:Notice("Da nap cau hinh. Moi tac vu van TAT; hay kiem tra lua chon dung Sea/vu khi.")
end
function A.diagnostics()
    local lines={"ServerSad "..VERSION.." / "..R.placeName,"PlaceId: "..tostring(game.PlaceId),"Luau offline build; chua xac minh Delta/game live."}
    for _,pair in ipairs({{"gethui","gethui"},{"fireclickdetector","click"},{"firetouchinterest","touch"},{"fireproximityprompt","prompt"},{"firesignal","signal"},{"request POST","request"},{"readfile","read"},{"writefile","write"},{"setclipboard","clipboard"},{"isnetworkowner","networkOwner"},{"VirtualInputManager","vim"},{"VirtualUser","vu"}}) do
        table.insert(lines,pair[1]..": "..(CAP[pair[2]] and "ton tai (chua xac minh quyen goi)" or "khong co"))
    end
    table.insert(lines,"Level doc duoc: "..tostring(A.level() or "khong co"))
    table.insert(lines,"Enemy folder: "..tostring(A.enemyFolder()~=nil))
    if R.kind=="bf" then table.insert(lines,"CommF_: "..tostring(A.commRemote()~=nil)) end
    local quest=A.quest()
    table.insert(lines,"Quest chon: "..(quest and (quest.mob.." / min "..tostring(quest.min)) or "khong co"))
    local count=0; for _ in pairs(R.pending) do count=count+1 end
    table.insert(lines,"Tac vu I/O dang cho: "..tostring(count))
    table.insert(lines,"UI controls: "..tostring(#UI.order).." tabs / "..tostring(A.controlCount()))
    return table.concat(lines,"\n")
end
function A.controlCount()
    local count=0; for _ in pairs(UI.controls) do count=count+1 end
    return count
end
function A.copyText(text)
    assert(CAP.clipboard,"Executor khong co setclipboard. Doc noi dung trong UI.")
    local result=CAP.clipboard(text)
    assert(result~=false,"setclipboard tra ve false; chua the xac nhan sao chep.")
    R:Notice("Da gui noi dung toi clipboard API.")
end
function A.copyClothes()
    local target=A.selectedPlayer()
    local char=A.character()
    assert(char and target.Character,"Nhan vat chua tai.")
    R.clothingCreated=R.clothingCreated or {}
    for _,pair in ipairs({{"Shirt","ShirtTemplate"},{"Pants","PantsTemplate"}}) do
        local source=target.Character:FindFirstChildOfClass(pair[1])
        if source then
            local own=char:FindFirstChildOfClass(pair[1])
            if not own then own=Instance.new(pair[1]); own.Parent=char; table.insert(R.clothingCreated,own) end
            R:Patch("clothes",own,pair[2],source[pair[2]])
        end
    end
    R:Notice("Da sao chep Shirt/Pants o client; khong doi avatar tai khoan.")
end


R:Register("hideMobs","An hinh quai cuc bo",1.5,nil,function()
    local _,_,root=A.character()
    if not root then return "Cho nhan vat" end
    local count=0
    for _,model in ipairs(A.enemies()) do
        if A.live(model) and (A.part(model).Position-root.Position).Magnitude<700 then
            for _,part in ipairs(model:GetDescendants()) do if part:IsA("BasePart") then R:Patch("hideMobs",part,"LocalTransparencyModifier",1) end end
            count=count+1
        end
    end
    return "An "..tostring(count).." model tren client; khong doi damage"
end,nil,function() R:Restore("hideMobs") end)
R:Register("hideLava","An lava cuc bo",4,nil,function()
    A.initItems()
    local count=0
    for object,kind in pairs(R.items) do
        if kind=="lava" and object.Parent and object:IsA("BasePart") then
            R:Patch("lava",object,"LocalTransparencyModifier",1); count=count+1
        end
    end
    return "An "..tostring(count).." lava parts. VAN CO THE NHAN DAMAGE."
end,nil,function() R:Restore("lava") end)
R:Register("clickTeleport","Ctrl + click di chuyen",30,nil,function() return "Desktop shortcut; mobile dung Chon diem cham mot lan" end)
function A.stopMovement()
    for _,id in ipairs(R.jobOrder) do if R.jobs[id].group=="movement" then R:SetJob(id,false) end end
    R.armedTravelUntil=nil
    R:CancelMove(); R:Restore("motionCollision")
end
function A.pointTravel(position)
    local camera=S.Workspace.CurrentCamera
    assert(camera,"Camera chua tai.")
    local ray=camera:ScreenPointToRay(position.X,position.Y)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances=P.Character and {P.Character} or {}
    params.IgnoreWater=false
    local hit=S.Workspace:Raycast(ray.Origin,ray.Direction*10000,params)
    assert(hit,"Khong co mat phang tai diem chon.")
    A.go(hit.Position+Vector3.new(0,3,0))
end
function R:Once(ctx,remote,...)
    local args=table.pack(...)
    local deadline=os.clock()+3
    repeat
        if not self:Active(ctx) then return nil,"Cancelled" end
        local ok,result=self:Call(ctx,remote,0.5,table.unpack(args,1,args.n))
        if ok then return ok,result end
        task.wait(0.2)
    until os.clock()>=deadline
    error("He thong dang ban/gioi han request. Thu lai sau vai giay.")
end
function A.commOnce(ctx,...)
    return R:Once(ctx,A.commRemote(),...)
end
function A.showGamePanel(ctx,name,command)
    A.needBF()
    local panel=A.path(P,"PlayerGui","Main",name)
    assert(panel and panel:IsA("GuiObject"),"Game da doi UI Main."..name)
    A.commOnce(ctx,command)
    if R:Active(ctx) then R:Patch("gamePanels",panel,"Visible",true); UI.main.Visible=false; UI.open.Visible=true end
end


-- Bind every visible control to a real setting, job, guarded game action or diagnostic.
function A.settingToggle(key,tab,title,hint)
    return UI:toggle(key,tab,title,hint,function() return C[key] end,function(value) C[key]=value end)
end
function A.choice(id,tab,title,hint,options,key)
    return UI:options(id,tab,title,hint,options,function() return C[key] end,function(value) C[key]=value end)
end
function A.weaponOptions()
    local out={{value="",label="Tự chọn Melee/Sword an toàn"}}
    for _,name in ipairs(A.tools()) do if A.isCombatTool(A.tool(name)) then table.insert(out,name) end end
    return out
end
function A.questOptions()
    local out={{value="Auto",label="Tự chọn theo level / dữ liệu gốc"}}
    for _,q in ipairs(D.quests[R.kind] or {}) do if q.sea==R.sea then table.insert(out,{value=A.questKey(q),label="Lv "..tostring(q.min).." · "..q.mob}) end end
    return out
end
function A.bossOptions()
    local out,seen={},{}
    local function add(name) if not seen[name] then seen[name]=true; table.insert(out,name) end end
    if R.kind=="bf" then for _,boss in ipairs(D.bosses) do if boss.sea==R.sea then add(boss.name) end end end
    for _,item in ipairs(D.itemBosses) do if item.kind==R.kind and item.sea==R.sea then add(item.name) end end
    if A.enemyFolder() then for _,enemy in ipairs(A.enemies()) do if A.isBoss(enemy) then add(enemy.Name) end end end
    table.sort(out)
    return out
end
function A.playerOptions()
    local out={}
    for _,player in ipairs(S.Players:GetPlayers()) do if player~=P then table.insert(out,player.Name) end end
    table.sort(out); return out
end
function A.confirmAction(title,description,fn) UI:confirm(title,description,fn) end

UI:info("intro","home","SERVER SAD / RELAX HUB · 2.0",R.placeName.."\nMột file độc lập · UI cảm ứng · Mọi tác vụ mặc định TẮT.\nKéo thanh tiêu đề; vuốt ngang danh sách tab; dùng − để thu gọn và SS để mở lại.")
UI:info("limits","home","Phạm vi và giới hạn","Bản gốc đã qua kiểm tra cú pháp; lỗi chủ yếu là runtime/API. Dữ liệu quest gốc dừng ở ngưỡng BF 2050 / KL 3250, KHÔNG phải level tối đa hiện tại. Chưa kiểm thử trong Roblox/Delta Android thực. API, quest và tọa độ có thể đã đổi; không cam kết chống ban. Nếu đã chạy bản gốc/script farm khác, hãy rejoin trước: chỉ dọn được tài nguyên thuộc bản refactor này.")
UI:info("runtimeSummary","home","Trạng thái trực tiếp","Đang đọc client...")
UI:info("liveJobs","home","Tác vụ đang bật","Chưa bật tác vụ.")
UI:action("stopAll","home","Dừng toàn bộ","Dừng job, hủy tween/request chờ và khôi phục thay đổi cục bộ thuộc script. Không hoàn tác giao dịch đã gửi.",function() R:StopAll() end)
UI:action("diagnosticsHome","home","Mở chẩn đoán","Xem API có mặt, dữ liệu game và request đang chờ.",function() UI:selectTab("settings"); UI.controls.diagnostics.label.Text=A.diagnostics() end)
UI:info("recentLog","home","Nhật ký gần nhất","Chưa có thông báo.")
function UI:logChanged()
    local lines={}
    for index=math.max(1,#R.logs-9),#R.logs do
        local item=R.logs[index]
        table.insert(lines,item.time.." ["..item.level.."] "..item.text:sub(1,240))
    end
    if self.controls.recentLog then self.controls.recentLog.label.Text=#lines>0 and table.concat(lines,"\n") or "Chưa có thông báo." end
end

if R.kind~="unknown" then
    UI:info("farmRules","farm","Một bộ điều khiển di chuyển","Farm / boss / PvP / raid / fly dùng chung một nhóm độc quyền: bật mục mới sẽ tắt mục đang điều khiển nhân vật. Stats, ESP, Haki có thể chạy cùng. Danh sách vũ khí/boss/người chơi được đọc lại mỗi lần mở, không cần nút Refresh rời.")
    A.choice("weaponChoice","farm","Chọn vũ khí farm","Danh sách Backpack và Character trực tiếp.",A.weaponOptions,"weapon")
    A.choice("questChoice","farm","Quest / cấp độ","Auto chọn ngưỡng cao nhất không vượt level.",A.questOptions,"questMode")
    A.settingToggle("autoQuest","farm","Tự nhận quest","Bỏ chọn nếu muốn tự nhận quest trong game. KL cần tương tác NPC; thu gọn UI khi phải giả lập click.")
    if R.sea>0 then UI:job("farm","farm","Auto Farm level","Không đánh model mẫu trong ReplicatedStorage. Chờ respawn và quest được UI xác nhận.") end
    UI:job("mobAura","farm","Mob Aura","Dùng vũ khí thật với quái sống trong bán kính; không gán Health = 0.")
    UI:number("mobRange","farm","Bán kính Mob Aura / gom quái","mobRange",20,1500,10)
    UI:number("attackDistance","farm","Khoảng cách farm (studs)","attackDistance",2,25,1)
    UI:number("attackInterval","farm","Khoảng lặp đánh (giây)","attackInterval",0.1,2,0.05)
    UI:job("magnet","farm","Gom quái có network ownership","Tối đa 6 quái cùng loại. Chỉ bật được khi có isnetworkowner; không ép SimulationRadius.")
    if R.kind=="bf" then
        UI:job("gunMastery","farm","Farm Gun Mastery","Đổi sang súng khi máu xuống ngưỡng. Phụ thuộc API RemoteFunctionShoot gốc.")
        UI:job("fruitMastery","farm","Farm Fruit Mastery","Đổi sang fruit đang trang bị; phải bật ít nhất một Skill Z/X/C/V trong Combat.")
        UI:number("masteryHealth","farm","Ngưỡng đổi vũ khí mastery (%)","masteryHealth",1,90,1)
    end
    A.choice("accessoryChoice","farm","Chọn phụ kiện dạng Tool","Chỉ chọn đúng phụ kiện đang sở hữu, không chọn vật phẩm tiêu hao.",function() local out={}; for _,name in ipairs(A.tools()) do if A.isAccessoryTool(A.tool(name)) then table.insert(out,name) end end; return out end,"accessory")
    UI:job("wear","farm","Tự trang bị phụ kiện đã chọn","Equip + Activate theo chu kỳ; kết quả do game xử lý.")

    A.choice("bossWeaponChoice","boss","Vũ khí boss","Để trống để dùng vũ khí farm.",A.weaponOptions,"bossWeapon")
    A.choice("bossChoice","boss","Chọn boss","Trộn dữ liệu gốc đúng Sea với boss sống được stream.",A.bossOptions,"boss")
    UI:job("boss","boss","Farm boss đã chọn","Dùng Auto Quest nếu boss có quest trong dữ liệu gốc.")
    UI:job("allBoss","boss","Farm tất cả boss đang sống","Không đánh model mẫu; lần lượt chọn boss thực đang có trong client.")
    A.choice("itemBossChoice","boss","Vật phẩm / boss chuyên biệt","Không bảo đảm tỷ lệ rơi đồ.",function()
        local out={}
        for _,item in ipairs(D.itemBosses) do if item.kind==R.kind and item.sea==R.sea then table.insert(out,{value=item.name,label=item.item.." · "..item.name}) end end
        return out
    end,"itemBoss")
    UI:job("itemBoss","boss","Farm vật phẩm từ boss","Gộp các mục Pole, Swan Glasses, Dark Coat, Bisento, Saber, Enma, Anubis, Adventure Knife... theo Sea.")
    A.settingToggle("hopAbsent","boss","Cho phép hop khi hết mục tiêu","Áp dụng cho boss / elite / raid và các bộ mua hỗ trợ hop. Có backoff. Sau teleport phải chạy lại file hoặc dùng Auto Execute của Delta.")
    if R.kind=="bf" then
        local jobs={
            {"secondSea",1,"Mở Second Sea","Cần level 700; Detective → Key → Ice Admiral → yêu cầu TravelDressrosa."},
            {"saberQuest",1,"Saber Quest","Cần level 200. Tuyến plate/Torch/Cup/Relic theo dữ liệu gốc; dừng và báo thiếu vật phẩm."},
            {"thirdSea",2,"Mở Third Sea","Cần level 1500; ZQuest / rip_indra / TravelZou. Server kiểm tra điều kiện."},
            {"rengoku",2,"Rengoku","Farm Hidden Key rồi đi đến phòng kiếm; không tạo Key giả."},
            {"factory",2,"Factory","Chờ Core thực xuất hiện rồi đánh bằng Tool."},
            {"bartilo",2,"Bartilo Quest","Đọc progress server: Swan Pirate / Jeremy / mê cung."},
            {"elite",3,"Elite Hunter","Nhận quest và tìm Diablo / Deandre / Urban."},
            {"yama",3,"Yama / Elite Hunter","Đọc EliteHunter Progress; cần fireclickdetector khi đủ điều kiện rút kiếm."},
            {"tushita",3,"Tushita / Chalice / Elite","Cần level 2000 và điều kiện màu Haki. Dùng Chalice/Torch thật; không tạo vật phẩm."},
            {"holyTorch",3,"Đi 5 điểm Holy Torch","Cần Holy Torch sẵn trong inventory."},
            {"rainbow",3,"Rainbow Haki","Horned Man và boss được ghi trong quest hiện tại."},
            {"observationV2",3,"Citizen / Observation V2","Luồng quest/fruit gốc. Giao Fruit Bowl và có thể trả phí mua Ken V2."},
        }
        for _,job in ipairs(jobs) do if R.sea==job[2] then UI:job(job[1],"boss",job[3],job[4],(job[1]=="tushita" or job[1]=="observationV2") and "Luồng này có thể tiêu hao vật phẩm/tiền trong game theo điều kiện server. Bạn đồng ý chạy?" or nil) end end
        UI:job("observationFarm","boss","Luyện Observation (Ken)","Không tấn công. Dựa vào UI Ken gốc; hop chỉ khi bạn bật Cho phép hop.")
        UI:action("kenLevel","boss","Đọc Observation Exp","Chỉ hiển thị giá trị client nhận từ server, không sửa Exp.",function()
            local value=A.value(P,"VisionRadius",nil)
            assert(value~=nil,"Không tìm thấy VisionRadius của bản game hiện tại.")
            R:Notice("VisionRadius / Ken Exp: "..tostring(value))
        end)
        for _,job in ipairs({{"superhuman","Superhuman","Chuỗi Black Leg / Electro / Fishman / Dragon Claw, mastery 300."},{"deathStep","Death Step","Theo ngưỡng 450 của bản gốc; server kiểm tra điều kiện mua."},{"electricClaw","Electric Claw","Sea 3, Electro mastery 400. Thời hạn quest có thể yêu cầu tốc độ di chuyển phù hợp."}}) do
            if job[1]~="electricClaw" or R.sea==3 then UI:job(job[1],"boss",job[2],job[3],"Tác vụ sẽ gửi các lệnh MUA võ. Có thể tiêu Beli/Fragments; không bảo đảm đủ điều kiện. Tiếp tục?") end
        end
    else
        if R.sea==1 then UI:job("bigMom","boss","BigMom / Monster (luồng gốc)","Shadow Master → Gem → SummonAltar → Monster.","Tác vụ dùng Gem để triệu hồi nếu tìm thấy. Tiếp tục?") end
        if R.sea==2 then
            UI:job("kaido","boss","Kaido / DragonGem","Elite Skeleton → DragonGem → Dragon.","Tác vụ dùng DragonGem để triệu hồi. Tiếp tục?")
            UI:job("seaKing","boss","Sea King + Legacy Island","Đánh SeaKing sống; tìm ChestSpawner sau trận. Hop phụ thuộc thiết lập chung.")
        end
    end

    UI:info("statsInfo","stats","Một hàng đợi cộng điểm","Chọn các chỉ số bên dưới rồi bật Auto Stats. Gửi lần lượt mỗi 0,8 giây, không mỗi frame. Không tự reset stats; kết quả do server xác nhận.")
    UI:number("statBatch","stats","Số điểm mỗi yêu cầu","statBatch",1,100,1)
    for _,pair in ipairs({{"statMelee","Melee"},{"statDefense","Defense"},{"statSword","Sword"},{"statGun","Gun"},{"statFruit","Devil Fruit"}}) do
        if R.kind=="bf" or pair[1]~="statGun" then A.settingToggle(pair[1],"stats",pair[2],"Đưa chỉ số này vào danh sách cộng lần lượt.") end
    end
    UI:action("kaitunPreset","stats","Preset Kaitun / ưu tiên Melee","Giữ ý nghĩa Stats Kaitun gốc: chỉ chọn Melee. Không tự bật Auto Stats.",function()
        C.statMelee=true; C.statDefense=false; C.statSword=false; C.statGun=false; C.statFruit=false; UI:refresh()
    end)
    UI:job("stats","stats","Auto Stats","Chỉ cộng các mục đã chọn; không dùng chung cờ với webhook.")
end

A.choice("destinationChoice","travel","Chọn đảo / NPC shop","Danh sách đúng game và Sea; dữ liệu tọa độ từ file gốc.",function()
    local out={}; for _,item in ipairs(D.teleports[R.kind] or {}) do if item.sea==R.sea then table.insert(out,item.name) end end; return out
end,"destination")
UI:action("goDestination","travel","Đi đến điểm đã chọn","Tween có quyền sở hữu và hủy được; không chồng nhiều tween.",function()
    for _,item in ipairs(D.teleports[R.kind] or {}) do if item.sea==R.sea and item.name==C.destination then A.go(item.pos); return end end
    error("Chọn điểm đến hợp lệ trước.")
end)
UI:number("tweenSpeed","travel","Tốc độ tween (studs/giây)","tweenSpeed",50,450,10)
UI:action("stopTween","travel","Dừng mọi điều khiển di chuyển","Tắt cả job đang giữ quyền di chuyển, không để job tạo tween lại ngay.",A.stopMovement)
UI:action("armTouchTravel","travel","Chọn điểm chạm một lần","Thu gọn UI rồi chạm mặt đất trong 15 giây. Hỗ trợ Android, không cần Ctrl.",function()
    R.armedTravelUntil=os.clock()+15; UI.main.Visible=false; UI.open.Visible=true
    R:Notice("Chạm mặt đất ngoài UI trong 15 giây để di chuyển.")
end)
UI:job("clickTeleport","travel","Ctrl + click (desktop)","Đường tắt bổ sung; mobile dùng Chọn điểm chạm một lần.")
UI:job("fly","travel","Fly mobile","Joystick di ngang; giữ LÊN/XUỐNG. Bật Fly sẽ dừng tác vụ farm/boss đang di chuyển.")
UI:number("flySpeed","travel","Tốc độ Fly","flySpeed",10,150,5)
if R.kind=="bf" then
    for _,pair in ipairs({{"TravelMain","Sea 1"},{"TravelDressrosa","Sea 2"},{"TravelZou","Sea 3"}}) do
        UI:action("travel_"..pair[1],"travel","Đến "..pair[2],"Yêu cầu server kiểm tra điều kiện mở Sea; không bypass level/quest.",function(ctx)
            A.needBF(); local ok,result=A.commOnce(ctx,pair[1]); if ok then R:Notice("Travel response: "..tostring(result)) end
        end)
    end
    UI:action("toSeaBeast","travel","Đến Sea Beast đang có","Chỉ dùng model đã được stream vào client.",function()
        local folder=S.Workspace:FindFirstChild("SeaBeasts")
        assert(folder,"Chưa có thư mục SeaBeasts.")
        for _,model in ipairs(folder:GetChildren()) do if A.part(model) then A.go(A.part(model).CFrame*CFrame.new(0,60,0)); return end end
        error("Chưa có Sea Beast được stream.")
    end)
    if R.sea==2 then
        for _,pair in ipairs({{"Flower1","hoa xanh"},{"Flower2","hoa đỏ"}}) do
            UI:action("tp"..pair[1],"travel","Đến "..pair[2],"Không tạo hoa giả; hoa phải đang có trong Workspace.",function()
                local object=S.Workspace:FindFirstChild(pair[1],true)
                assert(object and A.part(object),"Hoa chưa xuất hiện / chưa stream.")
                A.go(A.cf(object))
            end)
        end
    end
elseif R.kind=="kl" then
    for _,pair in ipairs({{4520749081,"Sea 1"},{6381829480,"Sea 2"},{5931540094,"Golden Arena"}}) do
        UI:action("klTravel"..tostring(pair[1]),"travel","Đến "..pair[2],"TeleportService; sau chuyển place hãy chạy lại file/Auto Execute.",function() S.TeleportService:Teleport(pair[1],P) end)
    end
    if R.sea>0 then UI:action("dungeonEntrance","travel","Đến cửa Dungeon","Một lần di chuyển thay cho loop ghi CFrame liên tục.",function() A.go(R.sea==1 and {6716.5322265625,102.78722381592,956.6162109375} or {2689.0751953125,224.96995544434,0.3046640753746}) end) end
end
UI:action("rejoin","travel","Rejoin","Yêu cầu vào lại place. Script không tự cài Auto Execute.",function() S.TeleportService:Teleport(game.PlaceId,P) end)
UI:action("serverHop","travel","Đổi server","Tối đa 4 trang, bỏ server đầy/đã ghé, backoff 20 giây.",function(ctx) R:Hop(ctx,false) end)
UI:action("lowServer","travel","Tìm server ít người","Chọn ít người trong trang hợp lệ tìm được, không cam kết thấp nhất toàn bộ game.",function(ctx) R:Hop(ctx,true) end)

if R.kind=="bf" then
    A.choice("shopChoice","shop","Chọn món / kỹ năng / giao dịch","Các lệnh mua từ source gốc; server quyết định giá và điều kiện.",function() local out={}; for _,item in ipairs(D.shop) do table.insert(out,item.name) end; return out end,"shop")
    UI:action("buySelected","shop","Mua lựa chọn hiện tại","Có xác nhận trước khi gửi lệnh; Reset Stats / Race cũng nằm trong danh sách.",function()
        local selected
        for _,item in ipairs(D.shop) do if item.name==C.shop then selected=item; break end end
        assert(selected,"Chọn giao dịch trước.")
        A.confirmAction("Mua / "..selected.name,"Có thể tiêu Beli, Fragments, vật phẩm hoặc thay đổi race/stats. Không hoàn tác được giao dịch đã gửi. Tiếp tục?",function() A.purchase(selected.commands) end)
    end)
    UI:job("randomFruit","shop","Auto mua random fruit","Tối đa một yêu cầu mỗi 60 giây; cooldown và kết quả do server quyết định.","Cho phép lặp giao dịch random fruit, có thể tiêu Beli mỗi khi đủ điều kiện?")
    if R.sea==3 then UI:job("randomBone","shop","Random Bones Surprise","Một yêu cầu mỗi 10 giây.","Cho phép tự tiêu Bones để mua Surprise?") end
    if R.sea>1 then UI:job("buyColor","shop","Auto mua Buso Color","Một yêu cầu mỗi 10 giây; hop theo thiết lập chung.","Cho phép tự mua màu Haki khi server cho phép, có thể tiêu Beli?") end
    if R.sea==2 then
        UI:job("buySwords","shop","Auto mua Legendary Sword","Lần lượt các slot dealer 1/2/3. Không tự khẳng định mua thành công.","Cho phép tự mua kiếm từ Legendary Sword Dealer, có thể tiêu Beli?")
        A.choice("trevorFruitChoice","shop","Chọn fruit giao Trevor","Chỉ chọn fruit vật lý, không chọn vũ khí.",function() local out={}; for _,name in ipairs(A.tools()) do if A.isPhysicalFruit(A.tool(name)) then table.insert(out,name) end end; return out end,"trevorFruit")
        UI:job("trevor","shop","Giao fruit cho Trevor / Open Swan","Không tự mua ngẫu nhiên để tránh tiêu tiền ngoài ý muốn.","Trevor có thể lấy và tiêu hao fruit bạn chọn. Đã kiểm tra đúng fruit và đồng ý giao?")
    end
    if R.sea>1 then
        A.choice("raidChoice","shop","Loại Raid","Tên Raid theo source gốc; String có thể đã đổi tên trong game mới.",{"Flame","Ice","Quake","Light","Dark","String","Rumble","Magma","Buddha"},"raid")
        UI:job("raid","shop","Auto Raid","Mua chip / gọi nút Raid / đánh thật / chuyển đảo. Không còn Kill Aura sửa Health.","Cho phép tự mua chip Raid. Server có thể thu Beli hoặc vật phẩm theo cơ chế game; không tự Awake. Tiếp tục?")
        UI:job("raidCombat","shop","Đánh quái Raid","Chỉ đánh trong Raid đang chạy; không tự mua chip.")
        UI:job("nextIsland","shop","Tự đi đến đảo Raid mới nhất","Dùng cùng bộ di chuyển nên không chạy song song với job di chuyển khác.")
        UI:job("awaken","shop","Auto Awake","Check / Awaken có cooldown, hoạt động độc lập với Auto Raid.","Cho phép dùng Fragments để thức tỉnh kỹ năng khi server cho phép?")
        UI:action("toLab","shop","Đến phòng Lab","Tọa độ Lab theo Sea trong source gốc.",function() A.go(R.sea==2 and {-6438.73535,250.645355,-4501.50684} or {-5017.40869,314.844055,-2823.0127}) end)
        UI:action("awakeningRoom","shop","Đến Awakening Room","Tọa độ source gốc; server có thể chặn ngoài Raid.",function() A.go({266.227783,1.39509034,1857.00732}) end)
    end
    UI:action("fruitShop","shop","Mở Fruit Shop của game","Chỉ mở khi Main.FruitShop tồn tại; báo lỗi nếu UI game đã đổi.",function(ctx) A.showGamePanel(ctx,"FruitShop","GetFruits") end)
    UI:action("inventory","shop","Mở Inventory của game","Không dùng UI shop giả hoặc tải thư viện ngoài.",function(ctx) A.showGamePanel(ctx,"Inventory","getInventoryWeapons") end)
elseif R.kind=="kl" then
    UI:info("klShopInfo","shop","NPC shop / Golden Arena","Các shop trong source KL là tọa độ NPC, đã giữ trong Di chuyển → Chọn đảo / NPC shop. Không giả tạo remote mua đồ. Golden Arena chỉ hiện bộ Auto Raid khi ở đúng place.")
    if R.sea==0 then UI:job("arena","shop","Auto Raid Golden Arena","Chọn Easy, gọi StartEvent, đánh quái thực; dùng Cyborg E khi hồi máu nếu có. Không sửa Health.") end
    UI:action("coffinBoat","shop","Spawn Coffin Boat","Gửi Ship/CoffinBoat/ShipA của source gốc; server kiểm tra quyền sở hữu.",function()
        A.confirmAction("Spawn Coffin Boat","Server có thể kiểm tra quyền sở hữu hoặc chi phí. Tiếp tục?",function(ctx)
            local ok=R:Once(ctx,A.path(S.ReplicatedStorage,"Remotes","Events","Ship"),"CoffinBoat","ShipA")
            if ok then R:Notice("Đã gửi yêu cầu Ship; kiểm tra kết quả trong game.") end
        end)
    end)
end
if R.kind~="unknown" then
    UI:input("codeInput","shop","Nhập code (nhiều code cách nhau bằng dấu phẩy)","CODE_1, CODE_2","code",300)
    UI:action("redeemTyped","shop","Đổi code đã nhập","Không tải danh sách code từ mạng.",function() A.redeem(string.split(C.code,",")) end)
    UI:action("redeemLegacy","shop","Thử danh sách code gốc","Các code rất cũ, có thể hết hạn. Xem phản hồi server trong Nhật ký.",function() A.redeem(D.codes[R.kind] or {}) end)
end

A.choice("combatWeaponChoice","combat","Vũ khí PvP","Không tự chọn Tool vật phẩm tiêu hao.",A.weaponOptions,"combatWeapon")
A.choice("playerChoice","combat","Chọn người chơi","Tải lại danh sách khi mở; không giữ Character cũ sau respawn.",A.playerOptions,"player")
UI:job("spectate","combat","Quan sát người chơi","Khôi phục CameraSubject khi tắt / dừng script.")
UI:action("goPlayer","combat","Di chuyển đến người chơi","Đọc Character hiện tại; báo rõ nếu người chơi đã rời server.",function() local player=A.selectedPlayer(); assert(A.live(player.Character),"Mục tiêu chưa có nhân vật sống."); A.go(A.cf(player.Character)*CFrame.new(0,4,3)) end)
UI:action("copyClothes","combat","Sao chép Shirt / Pants (client)","Chỉ là ngoại hình cục bộ; DỪNG/Gỡ script sẽ khôi phục.",A.copyClothes)
if R.kind~="unknown" then
    UI:job("pvp","combat","Đánh người chơi đã chọn","Dùng Tool và server combat, không sửa máu người khác.")
    if R.kind=="bf" then
        UI:job("gunAim","combat","Gun aim API gốc","Gắn vào Tool.Activated, dùng được nút đánh mobile; yêu cầu RemoteFunctionShoot còn tồn tại.")
        if R.sea==3 then UI:job("playerHunter","combat","Player Hunter Quest","Chỉ chọn người chơi được ghi trong quest, không tự đánh người khác.") end
    else UI:job("bounty","combat","Bounty round-robin","Đổi mục tiêu còn sống theo lượt; không cam kết damage hay bounty. Hop theo thiết lập chung.") end
end
UI:job("autoAttack","combat","Fast Attack / lặp Tool:Activate","Không bypass cooldown máy chủ; tốc độ đặt ở tab Farm. Không dùng hook CombatFramework cũ.")
for _,letter in ipairs({"Z","X","C","V"}) do A.settingToggle("skill"..letter,"combat","Auto Skill "..letter,"Chỉ dùng trong lúc job đánh. Cần quyền SendKeyEvent; lỗi API sẽ hiện trong Nhật ký.") end
UI:number("skillInterval","combat","Cooldown mỗi skill (giây)","skillInterval",0.5,15,0.5)
if R.kind~="unknown" then
    UI:job("haki","combat","Auto Buso / Armament","Đọc trạng thái nhân vật trước khi gửi yêu cầu.")
    UI:job("ken","combat","Auto Observation / Ken","Có cooldown; không ghi Haki.Value giả ở client.")
    if R.kind=="bf" then UI:job("agility","combat","Auto race ability","Gửi ActivateAbility theo chu kỳ, server kiểm soát cooldown.") end
end

for _,pair in ipairs({{"espPlayers","ESP người chơi"},{"espChests","ESP rương"},{"espFruits","ESP fruit"},{"espFlowers","ESP hoa"}}) do
    if pair[1]~="espFlowers" or R.kind=="bf" then UI:toggle(pair[1],"misc",pair[2],"Chỉ dữ liệu đã stream, tối đa 100 nhãn; tự dọn khi tắt/đối tượng mất.",function() return C[pair[1]] end,function(value) A.espSetting(pair[1],value) end) end
end
UI:number("espDistance","misc","Tầm ESP (studs)","espDistance",100,50000,100)
UI:job("fruits","misc","Thu thập fruit rơi","Chỉ fruit ở thế giới; không cố lấy Tool đang trong nhân vật người khác.")
UI:job("chests","misc","Tween nhặt rương","Có rủi ro bị game phát hiện. Không hứa bypass anti-cheat.")
UI:job("noclip","misc","Noclip","CanCollide được lưu/khôi phục; hỗ trợ respawn.")
UI:job("speed","misc","Áp dụng Walk / Jump","Chỉ override cục bộ; server có thể sửa lại.")
UI:number("walkSpeed","misc","WalkSpeed","walkSpeed",16,150,2)
UI:number("jumpPower","misc","JumpPower","jumpPower",30,200,5)
UI:job("infiniteJump","misc","Nhảy lặp / Inf Geppo client","Dùng nút Jump của Android; không can thiệp cooldown server.")
UI:job("waterPlatform","misc","Sàn nước cục bộ","Tạo sàn dưới chân ở độ cao đặt trước; KHÔNG vô hiệu hóa damage của server.")
UI:number("waterHeight","misc","Độ cao mặt sàn nước Y","waterHeight",-100,200,1)
UI:job("fpsBoost","misc","FPS Boost có khôi phục","Giảm shadows/material/effects theo batch; không xóa map hoặc dùng property sai loại.")
UI:job("noFog","misc","Giảm sương mù","Khôi phục FogEnd/Atmosphere khi tắt.")
UI:job("lighting","misc","Đổi giờ hiển thị (client)","Không đổi thời gian hay sự kiện thật của server.")
UI:number("clientHour","misc","Giờ hiển thị","clientHour",0,23,1)
if R.kind~="unknown" then UI:job("hideMobs","misc","Ẩn hình quái (client)","Chỉ LocalTransparencyModifier; không thay đổi sát thương.") end
if R.kind=="bf" and R.sea==2 then UI:job("hideLava","misc","Ẩn lava (client)","Chỉ hiệu ứng hình ảnh. Lava vô hình VẪN có thể gây sát thương.") end
UI:job("antiAfk","misc","Anti AFK","Một kết nối Idled có kiểm tra VirtualUser; không bảo đảm khi ứng dụng bị Android treo nền.")
UI:job("autoRejoin","misc","Auto Rejoin","Tối đa 3 lần khi thấy lỗi client; không cài tự thực thi sau teleport.")
if R.kind=="bf" then
    for _,team in ipairs({"Pirates","Marines"}) do
        UI:action("team_"..team,"misc","Chọn team "..team,"Chỉ gửi SetTeam; không tự mua kỹ năng hoặc đổi thông tin tài khoản.",function(ctx) local ok,result=A.commOnce(ctx,"SetTeam",team); if ok then R:Notice("SetTeam response: "..tostring(result)) end end)
    end
end
if R.kind~="unknown" then
    UI:number("lockLevelValue","misc","Level mục tiêu","lockLevel",1,10000,1)
    A.choice("lockAction","misc","Khi đạt level mục tiêu","Stop = dừng mọi tác vụ. Kick = tự ngắt kết nối.",{"Stop","Kick"},"lockAction")
    UI:job("lockLevel","misc","Bật giới hạn level","Được đánh giá mỗi giây; chọn đúng ngưỡng trước khi bật.","Nếu chọn Kick, script sẽ ngắt kết nối khi đủ level. Nếu chọn Stop, chỉ dừng các job. Tiếp tục?")
end

UI:info("compatibility","settings","Khả năng tương thích thực tế","Thiết kế cho Delta Android nhưng chưa có kiểm thử thiết bị thật. API hiện diện chưa đồng nghĩa có quyền gọi. Nếu game đổi remote/GUI/quest, job báo lỗi và tự tắt sau 3 lần lỗi liên tiếp. Chỉ job có lỗi bị dừng, UI vẫn dùng được.")
UI:action("runDiagnostics","settings","Cập nhật chẩn đoán","Không gọi API mua đồ, không gửi dữ liệu ra ngoài.",function() UI.controls.diagnostics.label.Text=A.diagnostics(); R:Notice("Đã cập nhật chẩn đoán.") end)
UI:info("diagnostics","settings","Chẩn đoán","Chạm Cập nhật chẩn đoán để kiểm tra.")
UI:action("copyDiagnostics","settings","Sao chép chẩn đoán","Không chứa webhook/token. Cần setclipboard.",function() A.copyText(A.diagnostics()) end)
UI:action("copyLog","settings","Sao chép nhật ký","Giữ tối đa 100 bản ghi; URL được ẩn trước khi lưu log.",function()
    local lines={}; for _,item in ipairs(R.logs) do table.insert(lines,item.time.." ["..item.level.."] "..item.text) end
    A.copyText(table.concat(lines,"\n"))
end)
UI:action("saveConfig","settings","Lưu cấu hình","Whitelist dữ liệu đơn giản; không lưu trạng thái job, hop, webhook/token hoặc chế độ Kick.",A.saveConfig)
UI:action("loadConfig","settings","Nạp cấu hình","Dừng toàn bộ trước khi nạp; không tự bật lại bất kỳ job nào.",A.loadConfig)
UI:input("webhookUrl","settings","Discord webhook · chỉ giữ trong RAM","https://discord.com/api/webhooks/...","webhook",300)
A.settingToggle("webhookUsername","settings","Cho phép gửi Roblox username","Mặc định TẮT. Nếu tắt, payload chỉ có tên game, level và thời gian; dịch vụ nhận vẫn thấy IP của request.")
UI:action("testWebhook","settings","Gửi webhook một lần","Không gửi khi chưa xác nhận. URL không được ghi vào file/log.",function()
    A.webhookValid()
    A.confirmAction("Gửi dữ liệu ra Discord","Gửi tên game, level, thời gian và username nếu bạn đã bật cho phép. Discord nhận request từ thiết bị/Executor của bạn. Tiếp tục?",function(ctx) R:Notice(A.sendWebhook(ctx)) end)
end)
UI:job("webhook","settings","Webhook mỗi 10 phút","Độc lập Stats Kaitun; dừng job sẽ hủy lần chờ tiếp theo.","Cho phép gửi định kỳ tên game, level, thời gian; username chỉ khi bạn bật cho phép. URL không được lưu. Tiếp tục?")
UI:info("removed","settings","Đã bỏ / thay cách làm","Không giữ các mục giả damage Health=0, Infinite Energy, ghi DevilFruit chống nước, xóa LowerTorso, giả UserId, hook metatable liên tục và debug sửa cooldown không hoàn tác. Fast Attack = Tool:Activate; Kill Aura = đánh Raid thật; Geppo = JumpRequest client. Không có nút trang trí giả thành công.")
UI:action("unload","settings","Gỡ script và dọn tài nguyên","Dừng job, hủy I/O đang chờ, khôi phục patch, ngắt connection và xóa UI thuộc script.",function()
    A.confirmAction("Gỡ ServerSad","Gỡ UI và mọi tác vụ của phiên này? Giao dịch/teleport đã gửi không thể hoàn tác.",function() R:Destroy() end)
end)


-- One scheduler; one physics handler; one render handler. No while-true feature loops.
function A.motionActive()
    return R.hold ~= nil and ((R.motion and R.motion.tween.PlaybackState==Enum.PlaybackState.Playing)
        or os.clock()-R.motionWanted<1.2)
end
function A.collisionStep()
    local needed=R.jobs.noclip.enabled or R.flight~=nil or A.motionActive()
    local char=A.character()
    if not needed or not char then R:Restore("collision"); return end
    if R.collisionCharacter~=char or os.clock()>=(R.nextCollisionScan or 0) then
        if R.collisionCharacter~=char then R:Restore("collision") end
        R.collisionCharacter=char; R.nextCollisionScan=os.clock()+0.8; R.collisionParts={}
        for _,object in ipairs(char:GetDescendants()) do if object:IsA("BasePart") then table.insert(R.collisionParts,object) end end
    end
    for _,part in ipairs(R.collisionParts or {}) do
        if part.Parent and part.CanCollide then R:Patch("collision",part,"CanCollide",false) end
    end
end
function A.summary()
    local enabled,lines=0,{}
    for _,id in ipairs(R.jobOrder) do
        local job=R.jobs[id]
        if job.enabled then
            enabled=enabled+1
            if #lines<12 then table.insert(lines,job.title.." · "..job.status) end
        end
    end
    local elapsed=math.floor(S.Workspace.DistributedGameTime)
    local uptime=string.format("%02d:%02d:%02d",math.floor(elapsed/3600),math.floor(elapsed/60)%60,elapsed%60)
    UI.controls.runtimeSummary.label.Text=R.placeName.."\nLevel "..tostring(A.level() or "N/A").." · "..tostring(math.floor(R.fps+0.5)).." FPS · "..tostring(enabled).." tác vụ\nThời gian phiên game: "..uptime.." · Vũ khí: "..(C.weapon~="" and C.weapon or "tự chọn")
    UI.controls.liveJobs.label.Text=#lines>0 and table.concat(lines,"\n") or "Chưa bật tác vụ."
    if os.clock()>(UI.noticeUntil or 0) then UI.footer.Text=R.placeName.." · "..tostring(math.floor(R.fps+0.5)).." FPS · "..tostring(enabled).." jobs · "..tostring(R.moveOwner or "không di chuyển") end
    R.status=enabled>0 and (tostring(enabled).." tac vu dang bat") or "San sang / khong co job"
end
function R:Tick(now)
    for _,id in ipairs(self.jobOrder) do
        local job=self.jobs[id]
        if job.enabled and not job.busy and now>=job.nextAt then
            job.busy=true
            job.nextAt=now+job.interval
            local ctx={id=id,generation=job.generation,state=job.data}
            task.spawn(function()
                local ok,status=xpcall(function()
                    if not self:Active(ctx) then return end
                    return job.tick(ctx)
                end,A.trace)
                job.busy=false
                if not self:Active(ctx) then return end
                if ok then
                    job.errors=0
                    if type(status)=="string" then job.status=status:sub(1,240) end
                else
                    job.errors=job.errors+1
                    job.nextAt=os.clock()+math.min(15,2^job.errors)
                    job.status="Loi "..tostring(job.errors).."/3 - xem Nhat ky"
                    self:Log("ERROR",job.title..": "..tostring(status))
                    if job.errors>=3 then
                        self:SetJob(id,false)
                        self:Notice(job.title..": da tu tat sau 3 loi lien tiep. UI va cac job khac van hoat dong.","WARN")
                    end
                end
            end)
        end
    end
end
function A.characterChanged()
    R:CancelMove()
    A.clearFlight()
    A.releaseInputs()
    for _,group in ipairs({"collision","noclip","motionCollision","movementStats","spectate","clothes"}) do R:Restore(group) end
    for _,object in ipairs(R.clothingCreated or {}) do pcall(function() object:Destroy() end) end
    R.clothingCreated={}
    R.enemyCache=nil; R.collisionCharacter=nil; R.collisionParts={}
    for _,id in ipairs(R.jobOrder) do
        local job=R.jobs[id]
        if job.enabled and (job.group=="movement" or id=="spectate" or id=="gunAim") then
            job.generation=job.generation+1; job.data={}; job.nextAt=os.clock()+0.7; job.errors=0
            job.status="Cho nhan vat moi"
        end
    end
    if R.aimConnection then R.aimConnection:Disconnect(); R.aimConnection=nil; R.aimTool=nil end
end
R:Connect(P.CharacterRemoving,A.characterChanged)
R:Connect(P.CharacterAdded,A.characterChanged)
R:Connect(S.Players.PlayerRemoving,function(player)
    if C.player==player.Name then
        R:SetJob("spectate",false); R:SetJob("pvp",false)
        if R.jobs.gunAim then R:SetJob("gunAim",false) end
        C.player=""; UI:refresh()
        R:Notice("Nguoi choi da chon da roi server.","WARN")
    end
    if R.espMarkers[player] then R.espMarkers[player]:Destroy(); R.espMarkers[player]=nil end
end)
R:Connect(S.UserInputService.JumpRequest,function()
    if R.jobs.infiniteJump.enabled and R:Cool("jumpRequest",0.18) and not S.UserInputService:GetFocusedTextBox() then
        local _,humanoid=A.character()
        if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)
R:Connect(S.UserInputService.WindowFocusReleased,A.releaseInputs)
R:Connect(S.UserInputService.TouchTapInWorld,function(position,processed)
    if not processed and R.armedTravelUntil and os.clock()<R.armedTravelUntil then
        R.armedTravelUntil=nil
        R:Action("touchTravel",function() A.pointTravel(position) end)
    end
end)
R:Connect(S.UserInputService.InputBegan,function(input,processed)
    if processed or S.UserInputService:GetFocusedTextBox() or input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    local armed=R.armedTravelUntil and os.clock()<R.armedTravelUntil
    if armed or (R.jobs.clickTeleport.enabled and S.UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) then
        R.armedTravelUntil=nil
        R:Action("mouseTravel",function() A.pointTravel(Vector2.new(input.Position.X,input.Position.Y)) end)
    end
end)
R:Connect(P.Idled,function()
    if not R.jobs.antiAfk.enabled or not R:Cool("afkInput",45) then return end
    local job=R.jobs.antiAfk
    local ctx={id="antiAfk",generation=job.generation,state=job.data}
    R:Action("afkInput",function()
        if not R:Active(ctx) then return end
        local camera=S.Workspace.CurrentCamera
        assert(camera and CAP.vu,"VirtualUser/camera chua co.")
        local ok,err=pcall(function()
            CAP.vu:CaptureController()
            CAP.vu:Button2Down(Vector2.zero,camera.CFrame); R.idleMouseDown=true
            task.wait(0.08)
            CAP.vu:Button2Up(Vector2.zero,camera.CFrame); R.idleMouseDown=false
        end)
        if not ok then R:SetJob("antiAfk",false); error("VirtualUser bi tu choi: "..tostring(err)) end
    end)
end)
R:Connect(S.TeleportService.TeleportInitFailed,function(player,result,message)
    if player==P then R.hopBusy=false; R:Notice("Teleport khong thanh cong: "..tostring(result).." / "..tostring(message),"WARN") end
end)
R:Connect(S.RunService.Stepped,function() A.collisionStep() end)
local frameCount,frameTime=0,0
R:Connect(S.RunService.RenderStepped,function(dt)
    frameCount=frameCount+1; frameTime=frameTime+dt
    if frameTime>=1 then R.fps=frameCount/frameTime; frameCount=0; frameTime=0 end
    A.flightStep()
end)
local tickElapsed,summaryElapsed,maintenanceElapsed=0,0,0
R:Connect(S.RunService.Heartbeat,function(dt)
    tickElapsed=tickElapsed+dt; summaryElapsed=summaryElapsed+dt; maintenanceElapsed=maintenanceElapsed+dt
    if tickElapsed>=0.08 then
        tickElapsed=0
        local now=os.clock()
        R:Tick(now)
        if R.hold and not A.motionActive() then R:CancelMove() end
        if R.armedTravelUntil and now>=R.armedTravelUntil then R.armedTravelUntil=nil; R:Notice("Het thoi gian chon diem cham.") end
    end
    if summaryElapsed>=1 then summaryElapsed=0; A.summary() end
    if maintenanceElapsed>=30 then
        maintenanceElapsed=0
        local now=os.clock()
        for key,expiry in pairs(R.remoteTimes) do if expiry<now then R.remoteTimes[key]=nil end end
        for key,expiry in pairs(R.cooldowns) do if expiry<now then R.cooldowns[key]=nil end end
        for index=#R.connections,1,-1 do if not R.connections[index].Connected then table.remove(R.connections,index) end end
        for object in pairs(R.items) do if not object.Parent then R.items[object]=nil end end
    end
end)
UI.controls.diagnostics.label.Text=A.diagnostics()
A.summary()
UI:refresh()
R:Notice("Da tai "..R.placeName..". Moi tac vu dang TAT. Hay chon vu khi va bat mot tac vu can dung.")
if R.kind=="unknown" then R:Notice("Place nay khong nam trong 6 PlaceId cua source goc; khong co adapter farm/quest.","WARN") end
-- Expose only the owned runtime for controlled re-execution/unload, not hidden hooks.
return R
