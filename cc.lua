-- Fruit Radar | LocalScript, UTF-8. No remote dependencies.
-- Start in StarterPlayerScripts. Toggle ESP and flight separately.
local Settings = {
    esp = true,
    collect = false,
    bring = false,
    autoLoad = true,
    autoMarine = true,
    autoHop = false,
    hopMode = "Desc",
    hopDelay = 15,
    speed = 1000, -- studs per second
    retryAfter = 12,          -- seconds before trying an inaccessible fruit again
    folders = { Fruits = true, SpawnedFruits = true, DroppedFruits = true },
}

if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local Teleport = game:GetService("TeleportService")
local Gui = game:GetService("GuiService")
local player = Players.LocalPlayer
while not player do task.wait(0.1) player = Players.LocalPlayer end
local playerGui = player:WaitForChild("PlayerGui")
local guiName = "FruitRadarLocalUI"
local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.FruitRadarStop) == "function" then pcall(env.FruitRadarStop) end
local old = playerGui:FindFirstChild(guiName)
if old then old:Destroy() end

local function make(kind, parent, props)
    local obj = Instance.new(kind)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local gui = make("ScreenGui", playerGui, {
    Name = guiName, ResetOnSpawn = false, DisplayOrder = 550,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local alive = true
local connections = {}
local function bind(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
end

local rgb = Color3.fromRGB
local ink, card, edge = rgb(17, 24, 32), rgb(29, 40, 52), rgb(53, 69, 84)
local light, muted, mint = rgb(242, 247, 250), rgb(166, 187, 202), rgb(100, 239, 183)
local amber = rgb(255, 200, 105)
local offset = UDim2.fromOffset

local function round(obj, px)
    make("UICorner", obj, {CornerRadius = UDim.new(0, px)})
end
local panel = make("Frame", gui, {
    Name = "Panel", Size = offset(280, 572), BackgroundColor3 = ink,
    BorderSizePixel = 0, Active = true, ClipsDescendants = true,
})
round(panel, 14)
make("UIStroke", panel, {Color = edge, Thickness = 1})
local scale = make("UIScale", panel, {Scale = 1})
local function text(parent, name, value, x, y, width, height, size, color, button)
    local obj = make(button and "TextButton" or "TextLabel", parent, {
        Name = name, Text = value, TextSize = size, TextColor3 = color,
        Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
        Position = offset(x, y), Size = offset(width, height),
        BackgroundColor3 = card, BackgroundTransparency = button and 0 or 1,
        BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    if button then round(obj, 9) end
    return obj
end
local SCRIPT_URL = "https://raw.githubusercontent.com/Duyquoclite/upload/main/cc.lua"
local title = text(panel, "Drag", "RADAR v4.13", 14, 5, 101, 36, 15, mint)
title.Font = Enum.Font.GothamBold
title.Active = true
local copyBtn = text(panel, "CopyLog", "CP", 120, 6, 32, 32, 13, amber, true)
local reload = text(panel, "Reload", "↻", 158, 6, 32, 32, 18, mint, true)
local fold = text(panel, "Fold", "−", 196, 6, 32, 32, 21, light, true)
local close = text(panel, "Close", "×", 234, 6, 32, 32, 21, light, true)
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextXAlignment = Enum.TextXAlignment.Center
reload.TextXAlignment = Enum.TextXAlignment.Center
fold.TextXAlignment = Enum.TextXAlignment.Center
close.TextXAlignment = Enum.TextXAlignment.Center

local function toggle(name, caption, y, pillW)
    local pw = pillW or 62
    local row = text(panel, name, "", 12, y, 256, 43, 14, light, true)
    text(row, "Caption", caption, 12, 0, 232 - pw, 43, 14, light)
    local flag = text(row, "State", "", 244 - pw, 8, pw, 27, 12, ink)
    flag.TextXAlignment = Enum.TextXAlignment.Center
    flag.BackgroundTransparency = 0
    flag.Font = Enum.Font.GothamBold
    round(flag, 8)
    return row, function(on, label, col)
        flag.Text = label or (on and "BẬT" or "TẮT")
        flag.BackgroundColor3 = col or (on and mint or edge)
        flag.TextColor3 = (on or col) and ink or light
    end
end
local espButton, paintESP = toggle("ESP", "ESP trái", 48)
local autoButton, paintAuto = toggle("Collect", "Tự nhặt trái", 98)
local bringBtn, paintBring = toggle("Bring", "Thu trái (ko bay)", 148)
local loadBtn, paintAutoLoad = toggle("AutoLoad", "Auto load menu", 198)
local marineBtn, paintMarine = toggle("AutoMarine", "Auto Hải Quân", 248)
local autoHopBtn, paintAutoHop = toggle("AutoHop", "Auto hop ko trái", 298)
local hopModeBtn, paintHopMode = toggle("HopMode", "Kiểu auto hop", 348, 86)
local summary = text(panel, "Summary", "", 15, 397, 250, 24, 14, light)
local status = text(panel, "Status", "", 15, 421, 250, 23, 12, muted)
local uptime = text(panel, "Uptime", "Server Uptime: ...\nTime in Server: ...\nFist/Chalice: ...", 15, 446, 250, 68, 13, mint)
uptime.TextWrapped = true
uptime.TextTruncate = Enum.TextTruncate.None
local hopBtn = text(panel, "Hop", "Đổi server", 12, 520, 124, 38, 13, mint, true)
local lowBtn = text(panel, "HopLow", "Ít người", 144, 520, 124, 38, 13, light, true)
hopBtn.Font, hopBtn.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center
lowBtn.Font, lowBtn.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center
local reloading, hopping, statusHoldUntil = false, false, 0
local function setNotice(msg, col, holdSec)
    status.Text = msg
    status.TextColor3 = col or amber
    statusHoldUntil = holdSec and (time() + holdSec) or 0
end
local first = player:GetAttribute("RadarObservedAt")
if player:GetAttribute("RadarObservedJob") ~= game.JobId or type(first) ~= "number" or first > time() then
    first = time()
    player:SetAttribute("RadarObservedAt", first)
    player:SetAttribute("RadarObservedJob", game.JobId)
end
local function fmtClock(sec)
    local t = math.floor(math.max(0, sec))
    return string.format("%02dh %02dm %02ds", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
end
local function updateUptime()
    local srv, now, epoch = workspace.DistributedGameTime, time(), os.time()
    local cli = math.max(0, now - first)
    local rs = game:GetService("ReplicatedStorage")
    local st = workspace:GetAttribute("ServerStartTime") or rs:GetAttribute("ServerStartTime") or workspace:GetAttribute("StartTime")
    local age = math.abs(srv - now) > 5 and srv or (type(st) == "number" and st > epoch - 2592000 and st <= epoch and (epoch - st) or nil)
    if age then
        local cycle = 14400 - (math.floor(math.max(0, age)) % 14400)
        uptime.TextColor3 = mint
        uptime.Text = "Server Uptime: " .. fmtClock(age) .. "\nTime in Server: " .. fmtClock(cli) .. "\nFist/Chalice (4h): " .. fmtClock(cycle)
    else
        uptime.TextColor3 = amber
        uptime.Text = "Time in Server: " .. fmtClock(cli) .. "\nServer Uptime: Chưa có nguồn\nBấm CP ở server cũ gửi log"
    end
end
local compact = false
local function layout(x, y)
    local bounds = gui.AbsoluteSize
    if bounds.X < 1 or bounds.Y < 1 then return end
    local height = compact and 44 or 572
    scale.Scale = math.min(1, bounds.X / 280, bounds.Y / height)
    panel.Size = offset(280, height)
    panel.Position = offset(
        math.clamp(x, 0, math.max(0, bounds.X - 280 * scale.Scale)),
        math.clamp(y, 0, math.max(0, bounds.Y - height * scale.Scale)))
end
local function fit()
    layout(panel.Position.X.Offset, panel.Position.Y.Offset)
end
layout(gui.AbsoluteSize.X - 294, 18)
bind(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
bind(fold.Activated, function()
    compact = not compact
    fold.Text = compact and "+" or "−"
    fit()
end)
local drag, origin, initial
bind(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        drag, origin, initial = input, input.Position, panel.Position
    end
end)
bind(Input.InputChanged, function(input)
    if not drag then return end
    if input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement) then
        local delta = input.Position - origin
        layout(initial.X.Offset + delta.X, initial.Y.Offset + delta.Y)
    end
end)
bind(Input.InputEnded, function(input)
    if drag == input then drag = nil end
end)

-- Only consider loose pickups at the root or inside an explicit fruit folder.
local function fruitPart(item)
    local parent = item.Parent
    if parent ~= workspace and not (parent and parent.Parent == workspace
        and parent:IsA("Folder") and Settings.folders[parent.Name]) then return nil end
    local name = item.Name:lower()
    if not (name == "fruit" or name:match("[%s_%-]fruit$")) then return nil end
    if item:IsA("BasePart") then return item end
    if not (item:IsA("Tool") or item:IsA("Model")) then return nil end
    if item:IsA("Model") and (item:FindFirstChildOfClass("Humanoid")
        or Players:GetPlayerFromCharacter(item)) then return nil end
    local handle = item:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart") then return handle end
    if item:IsA("Model") then return item.PrimaryPart end
    return nil
end

local function actor()
    local char = player.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and hum.Health > 0 and root then return hum, root end
    return nil
end

local fruits = {}
local function forgetLabel(entry)
    if entry.tag then
        entry.tag:Destroy()
        entry.tag, entry.label = nil, nil
    end
end
local function meters(studs)
    return string.format("%.1f m", studs * 0.28)
end
local function mark(item, entry, distance, targeted)
    if not Settings.esp then forgetLabel(entry) return end
    if not entry.tag then
        entry.tag = make("BillboardGui", gui, {
            Name = "FruitMarker", AlwaysOnTop = true, Size = offset(198, 32),
            Adornee = entry.part, StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0),
        })
        entry.label = text(entry.tag, "Name", "", 1, 1, 196, 30, 13, mint)
        entry.label.BackgroundTransparency = 0.1
        entry.label.BackgroundColor3 = ink
        entry.label.TextXAlignment = Enum.TextXAlignment.Center
        round(entry.label, 9)
    end
    local caption = item.Name == "Fruit" and "Trái" or item.Name
    if distance then caption = caption .. "  ·  " .. meters(distance) end
    entry.label.Text = caption
    entry.label.TextColor3 = targeted and amber or mint
end

local function register(item)
    if not alive then return end
    local part = fruitPart(item)
    if not part then return end
    local prev = fruits[item]
    if prev and prev.part == part then return end
    if prev then forgetLabel(prev) end
    fruits[item] = {part = part, retryAt = 0}
end

-- Maintain the index even while both toggles are off.
local watchers = {}
local function added(item)
    register(item)
    if not fruits[item] and item.Name:lower():find("fruit",1,true) then
        task.delay(1, register, item)
    end
end
local function observe(item)
    if item:IsA("Folder") and Settings.folders[item.Name] then
        if watchers[item] then return end
        watchers[item] = item.ChildAdded:Connect(added)
        for _, child in ipairs(item:GetChildren()) do added(child) end
    else
        added(item)
    end
end
bind(workspace.ChildAdded, observe)
bind(workspace.ChildRemoved, function(item)
    if watchers[item] then watchers[item]:Disconnect() watchers[item] = nil end
end)
for _, item in ipairs(workspace:GetChildren()) do observe(item) end

local route
local function current(job)
    if not alive or gui.Parent ~= playerGui or route ~= job or not Settings.collect
        or fruits[job.item] ~= job.entry or fruitPart(job.item) ~= job.entry.part then
        return false
    end
    local hum, root = actor()
    return hum == job.hum and root == job.root and not hum.Sit and not hum.PlatformStand
end
local function stop()
    local job = route
    if not job then return end
    route = nil
    if job.prompt and job.prompt.Parent then
        pcall(function() job.prompt:InputHoldEnd() end)
    end
    if job.tween then job.tween:Cancel() end
end

-- Normal contact handles loose tools. Only use a nearby, enabled pickup prompt.
local actions = { ["pick up"] = true, pickup = true, collect = true, grab = true,
    ["nhặt"] = true, ["nhặt trái"] = true, ["thu thập"] = true }
local function pickup(job)
    if not current(job) then return end
    job.phase = "Đang chờ nhận trái"
    task.wait(0.35)
    if not current(job) then return end
    local prompt = job.item:FindFirstChildWhichIsA("ProximityPrompt", true)
    if not prompt or not prompt.Enabled or not actions[prompt.ActionText:lower()] then return end
    local anchor = prompt.Parent
    local function inReach()
        if not prompt.Enabled or prompt.Parent ~= anchor or not prompt:IsDescendantOf(job.item) then return false end
        local pos
        if anchor:IsA("Attachment") then pos = anchor.WorldPosition
        elseif anchor:IsA("BasePart") then pos = anchor.Position
        elseif anchor:IsA("Model") then pos = anchor:GetPivot().Position end
        return pos and (pos - job.root.Position).Magnitude <= prompt.MaxActivationDistance
    end
    if not inReach() then return end
    job.prompt = prompt
    prompt:InputHoldBegin()
    local release = time() + prompt.HoldDuration + 0.1
    while current(job) and time() < release and inReach() do task.wait(0.05) end
    if job.prompt and prompt.Parent then prompt:InputHoldEnd() end
    job.prompt = nil
    task.wait(0.3)
end

local function follow(job)
    if not current(job) then return end
    local root = job.root
    local goal = job.entry.part.Position + Vector3.new(0, 1, 0)
    local distance = (goal - root.Position).Magnitude
    if distance > 1 then
        job.phase = "Đang bay"
        job.tween = Tween:Create(root, TweenInfo.new(math.max(0.04, distance / Settings.speed),
            Enum.EasingStyle.Linear), {CFrame = CFrame.new(goal) * root.CFrame.Rotation})
        job.tween:Play()
        local result = job.tween.Completed:Wait()
        job.tween = nil
        if result ~= Enum.PlaybackState.Completed then return end
    end
    if current(job) and (root.Position - job.entry.part.Position).Magnitude <= 4 then
        job.failure = "Chưa nhận được trái"
        pickup(job)
    end
end

local function start(item, hum, root)
    local entry = fruits[item]
    local job = {
        item = item, entry = entry, hum = hum, root = root,
        phase = "Chuẩn bị bay",
        failure = "Đường bị chặn",
    }
    route = job
    task.spawn(function()
        local ok, err = pcall(follow, job)
        if route ~= job then return end
        if not ok then
            warn("Fruit Radar: " .. tostring(err))
            job.failure = "Không thể tiếp cận"
        end
        if current(job) then
            entry.retryAt = time() + Settings.retryAfter
            entry.reason = job.failure
        end
        stop()
    end)
end

local bringing = false
local function bringFruit(item, root)
    local entry = fruits[item]
    if not entry then return end
    bringing = true
    entry.retryAt = time() + Settings.retryAfter
    task.spawn(function()
        local tt = item:FindFirstChildWhichIsA("TouchTransmitter", true)
        local tp = (tt and tt.Parent and tt.Parent:IsA("BasePart")) and tt.Parent or entry.part
        if type(firetouchinterest) == "function" then
            pcall(firetouchinterest, root, tp, 0)
            task.wait(0.05)
            pcall(firetouchinterest, root, tp, 1)
        end
        if not entry.part.Anchored then
            pcall(function() entry.part.CanCollide = false; entry.part.CFrame = root.CFrame end)
        end
        if type(fireproximityprompt) == "function" then
            local pr = item:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and pr.Enabled then pcall(fireproximityprompt, pr) end
        end
        task.wait(0.35)
        if alive then
            if fruitPart(item) ~= entry.part then
                setNotice("Đã thu trái: " .. item.Name, mint, 4)
            else
                entry.reason = "Server chặn thu xa"
                setNotice("Chặn thu xa (" .. item.Name .. ")", amber, 3)
            end
        end
        bringing = false
    end)
end

local function refresh()
    if route and not current(route) then stop() end
    local hum, root = actor()
    local count, nearest, closest, choice, best = 0, nil, math.huge, nil, math.huge
    local now = time()
    for item, entry in pairs(fruits) do
        if fruitPart(item) ~= entry.part then
            forgetLabel(entry)
            fruits[item] = nil
        else
            count = count + 1
            local distance = root and (entry.part.Position - root.Position).Magnitude
            if distance and distance < closest then nearest, closest = item, distance end
            if distance and distance < best and now >= entry.retryAt then
                choice, best = item, distance
            end
            mark(item, entry, distance, route and route.item == item)
        end
    end
    if choice and hum and not hum.Sit and not hum.PlatformStand then
        if Settings.bring and not bringing then
            bringFruit(choice, root)
        elseif Settings.collect and not route and not Settings.bring then
            start(choice, hum, root)
        end
    end
    local short = count .. " trái"
    if nearest then short = short .. "  •  " .. meters(closest) end
    title.Text = compact and ("v4.13 • " .. short) or "RADAR v4.13"
    summary.Text = short
    if reloading or hopping or time() < statusHoldUntil then return end
    status.TextColor3 = muted
    if not Settings.esp and not Settings.collect and not Settings.bring then
        status.Text = "Đã tắt theo dõi"
    elseif not hum then
        status.Text = "Chờ nhân vật hồi sinh"
    elseif not nearest then
        status.Text = "Đang chờ trái xuất hiện"
    elseif not Settings.collect and not Settings.bring then
        status.Text = "Gần nhất: " .. nearest.Name
    elseif hum.Sit or hum.PlatformStand then
        status.Text = "Tạm dừng khi ngồi hoặc bị giữ"
    elseif route then
        status.Text = route.phase .. " • " .. route.item.Name
        status.TextColor3 = mint
    else
        local entry = fruits[nearest]
        local left = math.ceil(math.max(0, entry.retryAt - now))
        status.Text = (entry.reason or "Thử lại") .. " • " .. left .. "s"
        status.TextColor3 = amber
    end
end

bind(espButton.Activated, function()
    Settings.esp = not Settings.esp
    paintESP(Settings.esp)
    refresh()
end)
local CFG_FILE = "radar_cfg.txt"
if type(readfile) == "function" then
    local ok, raw = pcall(readfile, CFG_FILE)
    if ok and type(raw) == "string" then
        local v1 = raw:match("autoload=([01])")
        local v2 = raw:match("marine=([01])")
        local v3 = raw:match("autohop=([01])")
        local v4 = raw:match("hopmode=(%a+)")
        local v5 = raw:match("bring=([01])")
        if v1 then Settings.autoLoad = (v1 == "1") end
        if v2 then Settings.autoMarine = (v2 == "1") end
        if v3 then Settings.autoHop = (v3 == "1") end
        if v4 == "Asc" or v4 == "Desc" then Settings.hopMode = v4 end
        if v5 then Settings.bring = (v5 == "1") end
    end
end
local function saveCfg()
    if type(writefile) == "function" then
        pcall(writefile, CFG_FILE, string.format("autoload=%d\nmarine=%d\nautohop=%d\nhopmode=%s\nbring=%d",
            Settings.autoLoad and 1 or 0, Settings.autoMarine and 1 or 0, Settings.autoHop and 1 or 0, Settings.hopMode, Settings.bring and 1 or 0))
    end
end
local qfn = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
local clearQ = clear_teleport_queue or (syn and syn.clear_teleport_queue) or (fluxus and fluxus.clear_teleport_queue)
local AUTO_PAYLOAD = [=[
if not game:IsLoaded() then game.Loaded:Wait() end
local ps = game:GetService("Players")
while not ps.LocalPlayer do task.wait(0.1) end
local g = type(getgenv) == "function" and getgenv() or _G
if g.FruitRadarQueued then return end
g.FruitRadarQueued = true
local function get(u)
    local ok, r = pcall(function() return game:HttpGet(u) end)
    if ok and type(r) == "string" and #r > 0 then return r end
    local q = request or http_request or (syn and syn.request) or (http and http.request)
    if type(q) == "function" then
        local o, res = pcall(q, {Url = u, Method = "GET"})
        if o and type(res) == "table" and tonumber(res.StatusCode) == 200 then return res.Body end
    end
end
local a = get("https://api.github.com/repos/Duyquoclite/upload/commits/main?_=" .. os.time())
local sha = a and a:match('"sha"%s*:%s*"([0-9a-f]+)"')
local src = get(sha and ("https://raw.githubusercontent.com/Duyquoclite/upload/" .. sha .. "/cc.lua") or ("https://raw.githubusercontent.com/Duyquoclite/upload/main/cc.lua?t=" .. os.time()))
local fn = type(src) == "string" and #src > 0 and loadstring(src)
if type(fn) == "function" then task.spawn(fn) end
]=]
local function syncAutoLoad(reset)
    if not Settings.autoLoad then
        if type(clearQ) == "function" then pcall(clearQ) end
        env.FruitRadarHopQueued = false
        return false
    end
    if reset and type(clearQ) == "function" then
        pcall(clearQ)
        env.FruitRadarHopQueued = false
    end
    if env.FruitRadarHopQueued then return true end
    if type(qfn) ~= "function" then return false end
    local ok = pcall(qfn, AUTO_PAYLOAD)
    env.FruitRadarHopQueued = ok
    return ok
end
bind(loadBtn.Activated, function()
    Settings.autoLoad = not Settings.autoLoad
    paintAutoLoad(Settings.autoLoad)
    saveCfg()
    if Settings.autoLoad then
        if syncAutoLoad() then
            setNotice("Đã bật auto load khi đổi server", mint, 3)
        else
            setNotice("Executor thiếu queue_on_teleport", amber, 4)
        end
    else
        syncAutoLoad()
        setNotice(type(clearQ) == "function" and "Đã tắt auto load" or "Đã tắt cho lần chạy sau", muted, 3)
    end
end)
bind(autoButton.Activated, function()
    Settings.collect = not Settings.collect
    paintAuto(Settings.collect)
    if Settings.collect then
        for _, entry in pairs(fruits) do entry.retryAt = 0 end
    else
        stop()
    end
    refresh()
end)

local stopFn, hopConn
local function shutdown(clearCache)
    if not alive then return end
    alive = false
    if hopConn then hopConn:Disconnect() hopConn = nil end
    if env.FruitRadarStop == stopFn then env.FruitRadarStop = nil end
    if clearCache then
        player:SetAttribute("RadarObservedAt", nil)
        player:SetAttribute("RadarObservedJob", nil)
    end
    for _, watch in pairs(watchers) do watch:Disconnect() end
    stop()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    for _, entry in pairs(fruits) do forgetLabel(entry) end
    table.clear(fruits)
    if gui.Parent then gui:Destroy() end
end
stopFn = function() shutdown(false) end
env.FruitRadarStop = stopFn
local function httpGet(u, apiMode)
    local req = request or http_request or (syn and syn.request) or (http and http.request)
    local function viaReq()
        if type(req) ~= "function" then return nil, 0 end
        local ok, r = pcall(req, {Url = u, Method = "GET"})
        if ok and type(r) == "table" then return r.Body, tonumber(r.StatusCode) or 0 end
        return nil, 0
    end
    local function viaGame()
        local ok, res = pcall(function() return game:HttpGet(u) end)
        if ok and type(res) == "string" and #res > 0 then return res, 200 end
        return nil, 0
    end
    if apiMode then
        local b, c = viaReq()
        if c > 0 or (type(b) == "string" and #b > 0) then return b, c end
        return viaGame()
    end
    local b, c = viaGame()
    if type(b) == "string" and #b > 0 then return b, c end
    b, c = viaReq()
    if c == 200 and type(b) == "string" and #b > 0 then return b, c end
    return nil, c
end
local HOPS_FILE = "radar_hops.txt"
local function loadVisited()
    local m, now = {[game.JobId] = os.time()}, os.time()
    if type(readfile) == "function" then
        local ok, raw = pcall(readfile, HOPS_FILE)
        if ok and type(raw) == "string" then
            for line in raw:gmatch("[^\r\n]+") do
                local id, ts = line:match("^([^=]+)=(%d+)$")
                if id and ts and now - tonumber(ts) < 1800 then m[id] = tonumber(ts) end
            end
        end
    end
    return m
end
local function saveVisited(m, id)
    if type(writefile) ~= "function" then return end
    m[id] = os.time()
    local out = {}
    for k, v in pairs(m) do out[#out + 1] = k .. "=" .. tostring(v) end
    pcall(writefile, HOPS_FILE, table.concat(out, "\n"))
end
local function findSB()
    local rs = game:GetService("ReplicatedStorage")
    local sb = rs:FindFirstChild("__ServerBrowser") or rs:FindFirstChild("__ServerBrowser", true)
    if sb and sb:IsA("RemoteFunction") then return sb end
    for _, d in ipairs(rs:GetDescendants()) do
        if d:IsA("RemoteFunction") and d.Name:lower():find("serverbrowser", 1, true) then return d end
    end
    return nil
end
local function querySB(sb, visited)
    if not sb then return nil end
    local fresh, fallback, mode = {}, {}, nil
    local function tryPage(p)
        if not mode then
            local ok, res = pcall(sb.InvokeServer, sb, p)
            if ok and type(res) == "table" and next(res) ~= nil then mode = "num" return res end
            ok, res = pcall(sb.InvokeServer, sb, "get", p)
            if ok and type(res) == "table" and next(res) ~= nil then mode = "get" return res end
            return nil
        end
        local ok, res = pcall(sb.InvokeServer, sb, mode == "get" and "get" or p, mode == "get" and p or nil)
        return ok and type(res) == "table" and res or nil
    end
    for pg = 1, 6 do
        local tbl = tryPage(pg)
        if not tbl then break end
        for id, info in pairs(tbl) do
            if type(id) == "string" and id ~= game.JobId and type(info) == "table" then
                local pl = tonumber(info.Count) or tonumber(info.count) or tonumber(info.Playing) or tonumber(info.playing)
                local mx = tonumber(info.MaxPlayers) or tonumber(info.maxPlayers) or 12
                if pl and pl > 0 and pl < mx then
                    local item = {id = id, playing = pl, maxPlayers = mx, ping = 999}
                    fallback[#fallback + 1] = item
                    if not visited[id] then fresh[#fresh + 1] = item end
                end
            end
        end
        if #fresh >= 45 then break end
        task.wait(0.1)
    end
    local picks = #fresh > 0 and fresh or fallback
    return #picks > 0 and picks or nil
end
local function startHop(sortOrder)
    if hopping or reloading or not alive then return end
    hopping = true
    local activeBtn = sortOrder == "Asc" and lowBtn or hopBtn
    local origTxt = activeBtn.Text
    activeBtn.Text = "Đang tìm..."
    setNotice("Đang lấy danh sách server...", amber, 15)
    task.spawn(function()
        local function finish(msg, col)
            if hopConn then hopConn:Disconnect() hopConn = nil end
            hopping = false
            activeBtn.Text = origTxt
            if msg and alive then setNotice(msg, col or amber, 5) end
        end
        local visited = loadVisited()
        local sb = findSB()
        local picks = sb and querySB(sb, visited) or nil
        if not alive then return finish() end
        if not picks then
            local u = string.format("https://games.roblox.com/v1/games/%s/servers/Public?sortOrder=%s&limit=100&excludeFullGames=true", tostring(game.PlaceId), sortOrder)
            local body, code = httpGet(u, true)
            if not alive then return finish() end
            if code == 429 then return finish("Roblox giới hạn (429), chờ vài giây", amber) end
            if type(body) ~= "string" or #body == 0 then return finish("Lỗi lấy DS server (" .. tostring(code) .. ")", amber) end
            local okD, data = pcall(Http.JSONDecode, Http, body)
            if not okD or type(data) ~= "table" or type(data.data) ~= "table" then
                return finish("Dữ liệu server không hợp lệ", amber)
            end
            local fresh, fallback = {}, {}
            for _, s in ipairs(data.data) do
                if type(s) == "table" and type(s.id) == "string" and s.id ~= game.JobId then
                    local pl, mx = tonumber(s.playing) or 0, tonumber(s.maxPlayers) or 0
                    if pl > 0 and pl < mx then
                        fallback[#fallback + 1] = s
                        if not visited[s.id] then fresh[#fresh + 1] = s end
                    end
                end
            end
            picks = #fresh > 0 and fresh or fallback
        end
        if not picks or #picks == 0 then return finish("Không còn server trống phù hợp", amber) end
        if sortOrder == "Asc" then
            table.sort(picks, function(a, b)
                local pa, pb = tonumber(a.playing) or 0, tonumber(b.playing) or 0
                if pa ~= pb then return pa < pb end
                return (tonumber(a.ping) or 9999) < (tonumber(b.ping) or 9999)
            end)
        else
            for i = #picks, 2, -1 do
                local j = math.random(1, i)
                picks[i], picks[j] = picks[j], picks[i]
            end
        end
        local failReason, failResult
        hopConn = Teleport.TeleportInitFailed:Connect(function(p, result, msg)
            if p == player then
                failResult = result
                failReason = (result and result.Name) or tostring(msg or "Failed")
                pcall(Gui.ClearError, Gui)
                task.delay(0.2, function() pcall(Gui.ClearError, Gui) end)
            end
        end)
        local tries = math.min(5, #picks)
        if Settings.autoLoad then syncAutoLoad() end
        for i = 1, tries do
            if not alive then return finish() end
            local s = picks[i]
            failReason, failResult = nil, nil
            activeBtn.Text = string.format("Vào %d/%d...", i, tries)
            setNotice(string.format("Đang sang server (%d/%d người)...", s.playing, s.maxPlayers), mint, 10)
            saveVisited(visited, s.id)
            local okT, errT
            if sb then
                okT, errT = pcall(sb.InvokeServer, sb, "teleport", s.id)
            else
                okT, errT = pcall(Teleport.TeleportToPlaceInstance, Teleport, game.PlaceId, s.id, player)
            end
            if not okT then
                failReason = tostring(errT)
            else
                local untilT = time() + 4.5
                while alive and time() < untilT and not failReason do task.wait(0.15) end
            end
            if not alive then return finish() end
            if not failReason then
                return finish("Đang chuyển server...", mint)
            end
            pcall(Gui.ClearError, Gui)
            if failResult == Enum.TeleportResult.Unauthorized or failReason:lower():find("unauth") then
                return finish("Game chặn hop (773) - bấm CP gửi log RS", amber)
            end
            task.wait(0.45)
        end
        finish("Không vào được server (" .. tostring(failReason or "Full") .. ")", amber)
    end)
end
bind(hopBtn.Activated, function() startHop("Desc") end)
bind(lowBtn.Activated, function() startHop("Asc") end)
bind(reload.Activated, function()
    if reloading or hopping or not alive then return end
    reloading = true
    reload.Text = "…"
    setNotice("Đang cập nhật script...", amber, 15)
    task.spawn(function()
        local url = SCRIPT_URL .. "?t=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
        local api = httpGet("https://api.github.com/repos/Duyquoclite/upload/commits/main?_=" .. tostring(os.time()), false)
        local sha = api and api:match('"sha"%s*:%s*"([0-9a-f]+)"')
        if sha then
            url = "https://raw.githubusercontent.com/Duyquoclite/upload/" .. sha .. "/cc.lua"
        end
        local src = httpGet(url, false)
        if not alive then return end
        if type(src) ~= "string" or #src == 0 then
            reloading, reload.Text = false, "↻"
            setNotice("Lỗi tải bản mới", amber, 4)
            return
        end
        local fn, err = loadstring(src)
        if type(fn) ~= "function" then
            reloading, reload.Text = false, "↻"
            setNotice("Lỗi biên dịch script", amber, 4)
            warn("Fruit Radar reload:", err)
            return
        end
        shutdown(true)
        task.spawn(fn)
    end)
end)
bind(copyBtn.Activated, function()
    local rs, lgt, ssv = game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("SoundService")
    local rf, st = game:GetService("ReplicatedFirst"), game:GetService("Stats")
    local dgt, tNow, sNow, eNow, cNow, kNow = workspace.DistributedGameTime, time(), workspace:GetServerTimeNow(), os.time(), os.clock(), tick()
    local out = {
        string.format("v4.13 PlaceId=%s JobId=%s Players=%d", tostring(game.PlaceId), tostring(game.JobId), #Players:GetPlayers()),
        string.format("DGT=%.2f time=%.2f os.time=%d os.clock=%.2f tick=%.2f Now=%.2f", dgt, tNow, eNow, cNow, kNow, sNow),
        string.format("d(DGT-time)=%.2f d(Now-os)=%.2f first=%.2f cli=%.2f", dgt - tNow, sNow - eNow, first, math.max(0, tNow - first)),
        string.format("ClockTime=%.2f TimeOfDay=%s Moon=%s MAP=%s", lgt.ClockTime, tostring(lgt.TimeOfDay), tostring(lgt:GetAttribute("MoonPhase")), tostring(workspace:GetAttribute("MAP") or lgt:GetAttribute("MAP"))),
    }
    local function push(t, lim, s) if #t < lim then t[#t + 1] = s end end
    local kw = {"time","age","uptime","start","boot","born","creat","epoch","tick","clock","date","elaps","init","stamp","since","server","cycle","chest","moon","fist","chalice","timer","reset","spawn","durat"}
    local ag = {"uptime","serverage","serveruptime","age","elapsed","servertime","boottime","borntime","starttime","createdat"}
    local function hasL(l, list)
        for i = 1, #list do if l:find(list[i], 1, true) then return true end end
        return false
    end
    local function has(s, list) return hasL(s:lower(), list) end
    local function isTs(v) return type(v) == "number" and v == v and v >= eNow - 2592000 and v <= eNow - 10 end
    local stNet = {}
    pcall(function()
        local net = st:FindFirstChild("Network")
        local si = net and net:FindFirstChild("ServerStatsItem")
        if si then
            for _, c in ipairs(si:GetChildren()) do
                local okV, v = pcall(function() return c:GetValueString() end)
                push(stNet, 20, c.Name .. "=" .. (okV and tostring(v) or "?"))
            end
        end
    end)
    if #stNet > 0 then out[#out + 1] = "STATS " .. table.concat(stNet, " | ") end
    pcall(function()
        local ls = game:GetService("LogService"):GetLogHistory()
        out[#out + 1] = "LOGS count=" .. tostring(#ls)
        for i = 1, math.min(5, #ls) do
            local e = ls[i]
            out[#out + 1] = string.format("LOG[%d] ts=%.2f %s", i, tonumber(e.timestamp) or 0, tostring(e.message):gsub("[\r\n]+", " "):sub(1, 64))
        end
    end)
    local function listNames(inst, lim)
        local r = {}
        if inst then
            for _, c in ipairs(inst:GetChildren()) do
                if #r >= lim then break end
                r[#r + 1] = c.Name .. "(" .. c.ClassName:sub(1, 3) .. ")"
            end
        end
        return r
    end
    out[#out + 1] = "RS " .. table.concat(listNames(rs, 30), ",")
    out[#out + 1] = "REM " .. table.concat(listNames(rs:FindFirstChild("Remotes"), 25), ",")
    out[#out + 1] = "WO " .. table.concat(listNames(workspace:FindFirstChild("_WorldOrigin"), 25), ",")
    local sbInst = findSB()
    out[#out + 1] = "SB " .. (sbInst and sbInst:GetFullName() or "NONE")
    if sbInst then
        pcall(function()
            local okS, resS = pcall(sbInst.InvokeServer, sbInst, 1)
            if not okS or type(resS) ~= "table" or next(resS) == nil then
                okS, resS = pcall(sbInst.InvokeServer, sbInst, "get", 1)
            end
            if okS and type(resS) == "table" then
                local k, v = next(resS)
                if type(v) == "table" then
                    local flds = {}
                    for fk, fv in pairs(v) do flds[#flds + 1] = tostring(fk) .. "=" .. tostring(fv) end
                    out[#out + 1] = "SB_SAMPLE " .. tostring(k) .. ": " .. table.concat(flds, ", "):sub(1, 140)
                else
                    out[#out + 1] = "SB_SAMPLE " .. tostring(k) .. "=" .. tostring(v)
                end
            end
        end)
    end
    local netRem = {}
    pcall(function()
        for _, d in ipairs(rs:GetDescendants()) do
            if #netRem >= 25 then break end
            if d:IsA("RemoteFunction") or d:IsA("RemoteEvent") then
                local dl = d.Name:lower()
                if dl:find("server") or dl:find("browser") or dl:find("hop") or dl:find("teleport") or dl:find("time") or dl:find("age") or dl:find("uptime") then
                    netRem[#netRem + 1] = d:GetFullName():gsub("^ReplicatedStorage%.", "")
                end
            end
        end
    end)
    if #netRem > 0 then out[#out + 1] = "NET_REM " .. table.concat(netRem, ",") end
    local tsHits, kwHits, gcHits = {}, {}, {}
    local function checkKV(tag, k, v)
        if isTs(v) then
            push(tsHits, 40, string.format("TS %s.%s=%.2f ago=%.0fs", tag, k, v, eNow - v))
        elseif has(k, kw) then
            push(kwHits, 50, string.format("%s.%s=%s", tag, k, tostring(v):sub(1, 48)))
        end
    end
    local function scanInst(d)
        if d == gui or d:IsDescendantOf(gui) then return end
        local okA, attrs = pcall(function() return d:GetAttributes() end)
        if okA and type(attrs) == "table" then
            local fn
            for k, v in pairs(attrs) do
                local ks = tostring(k)
                if isTs(v) or has(ks, kw) then
                    fn = fn or d:GetFullName()
                    checkKV("A:" .. fn, ks, v)
                end
            end
        end
        if d:IsA("NumberValue") or d:IsA("IntValue") or d:IsA("DoubleConstrainedValue") or d:IsA("IntConstrainedValue") or d:IsA("StringValue") or d:IsA("BoolValue") then
            local v, nm = d.Value, d.Name
            if isTs(v) or has(nm, kw) then checkKV("V:" .. d:GetFullName(), nm, v) end
        end
    end
    for _, svc in ipairs({workspace, rs, lgt, rf, ssv, player, playerGui}) do
        scanInst(svc)
        pcall(function()
            local ds = svc:GetDescendants()
            for i = 1, math.min(#ds, 12000) do scanInst(ds[i]) end
        end)
    end
    local function scanTbl(tag, t)
        if type(t) ~= "table" then return end
        local ok, _ = pcall(function()
            for k, v in pairs(t) do
                if #gcHits >= 40 then break end
                if type(k) == "string" and type(v) == "number" and v == v then
                    local kl = k:lower()
                    if isTs(v) and hasL(kl, kw) then
                        push(gcHits, 40, string.format("GC %s.%s=%.2f ago=%.0fs", tag, k, v, eNow - v))
                    elseif v >= 3600 and v <= 2592000 and hasL(kl, ag) then
                        push(gcHits, 40, string.format("GC %s.%s=%.2f", tag, k, v))
                    end
                end
            end
        end)
    end
    if type(getrenv) == "function" then
        pcall(function()
            local re = getrenv()
            scanTbl("_G", re._G)
            scanTbl("shared", re.shared)
        end)
    end
    if type(getgc) == "function" then
        pcall(function()
            local list, seenT = getgc(true), 0
            for i = 1, #list do
                local o = list[i]
                if type(o) == "table" then
                    seenT = seenT + 1
                    if seenT > 15000 or #gcHits >= 40 then break end
                    scanTbl("T" .. seenT, o)
                end
            end
        end)
    end
    for _, blk in ipairs({tsHits, kwHits, gcHits}) do
        for i = 1, #blk do out[#out + 1] = blk[i] end
    end
    local txt = table.concat(out, "\n")
    local cp = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if type(cp) == "function" then pcall(cp, txt) end
    if type(writefile) == "function" then pcall(writefile, "radar_debug.txt", txt) end
    setNotice(string.format("Copy %d dòng (ts=%d kw=%d gc=%d)", #out, #tsHits, #kwHits, #gcHits), mint, 5)
end)
bind(close.Activated, function()
    shutdown(true)
end)
bind(gui.Destroying, stopFn)
paintESP(Settings.esp)
paintAuto(Settings.collect)
paintBring(Settings.bring)
paintAutoLoad(Settings.autoLoad)
paintMarine(Settings.autoMarine)
paintAutoHop(Settings.autoHop)
local function drawHopMode()
    local rnd = Settings.hopMode == "Desc"
    paintHopMode(true, rnd and "Ngẫu nhiên" or "Ít người", rnd and mint or amber)
end
drawHopMode()
syncAutoLoad(true)
local huntToken = 0
local function countFruits()
    local n = 0
    for item, entry in pairs(fruits) do
        if fruitPart(item) == entry.part then n = n + 1 end
    end
    return n
end
local function joinMarines()
    if not alive or not Settings.autoMarine then return end
    if player.Team and (player.Team.Name == "Marines" or player.Team.Name == "Pirates") and player.Character then return end
    setNotice("Đang chọn phe Hải Quân...", amber, 6)
    local rs = game:GetService("ReplicatedStorage")
    local rem = rs:FindFirstChild("Remotes")
    local cf = rem and rem:FindFirstChild("CommF_")
    local waitLim = time() + 6
    while alive and not cf and time() < waitLim do
        task.wait(0.25)
        rem = rs:FindFirstChild("Remotes")
        cf = rem and rem:FindFirstChild("CommF_")
    end
    if not alive or not cf then return end
    for _ = 1, 3 do
        if not alive or (player.Team and player.Team.Name == "Marines") then break end
        pcall(cf.InvokeServer, cf, "SetTeam", "Marines")
        task.wait(0.6)
    end
    local charLim = time() + 5
    while alive and time() < charLim and not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) do
        task.wait(0.2)
    end
end
local function runAutoHunt()
    huntToken = huntToken + 1
    local tok = huntToken
    task.spawn(function()
        if Settings.autoMarine then joinMarines() end
        if not alive or tok ~= huntToken or not Settings.autoHop then return end
        local waitEnd = time() + Settings.hopDelay
        while alive and tok == huntToken and Settings.autoHop and time() < waitEnd do
            local n = countFruits()
            if n > 0 then
                setNotice("Có " .. n .. " trái — giữ server!", mint, 6)
                return
            end
            setNotice(string.format("Ko có trái — đổi sau %ds...", math.max(1, math.ceil(waitEnd - time()))), amber, 1)
            task.wait(0.5)
        end
        if not alive or tok ~= huntToken or not Settings.autoHop or hopping or reloading then return end
        local n = countFruits()
        if n > 0 then
            setNotice("Có " .. n .. " trái — giữ server!", mint, 6)
        else
            setNotice("Đang đổi server (" .. (Settings.hopMode == "Desc" and "Ngẫu nhiên" or "Ít người") .. ")...", amber, 4)
            startHop(Settings.hopMode)
        end
    end)
end
bind(marineBtn.Activated, function()
    Settings.autoMarine = not Settings.autoMarine
    paintMarine(Settings.autoMarine)
    saveCfg()
    if Settings.autoMarine then
        task.spawn(joinMarines)
    else
        setNotice("Đã tắt auto Hải Quân", muted, 3)
    end
end)
bind(autoHopBtn.Activated, function()
    Settings.autoHop = not Settings.autoHop
    paintAutoHop(Settings.autoHop)
    saveCfg()
    if Settings.autoHop then
        runAutoHunt()
    else
        huntToken = huntToken + 1
        setNotice("Đã tắt auto hop", muted, 3)
    end
end)
bind(bringBtn.Activated, function()
    Settings.bring = not Settings.bring
    paintBring(Settings.bring)
    saveCfg()
    if Settings.bring then
        for _, entry in pairs(fruits) do entry.retryAt = 0 end
        stop()
        setNotice("Đã bật thu trái (ko bay)", mint, 3)
    else
        setNotice("Đã tắt thu trái", muted, 3)
    end
    refresh()
end)
bind(hopModeBtn.Activated, function()
    Settings.hopMode = Settings.hopMode == "Desc" and "Asc" or "Desc"
    drawHopMode()
    saveCfg()
    setNotice("Kiểu auto hop: " .. (Settings.hopMode == "Desc" and "Ngẫu nhiên" or "Ít người"), mint, 3)
end)
if Settings.autoMarine or Settings.autoHop then runAutoHunt() end
local nextClock = 0
while alive and gui.Parent == playerGui do
    if time() >= nextClock then
        updateUptime()
        nextClock = time() + 1
    end
    if Settings.collect or Settings.esp or Settings.bring then
        refresh()
    end
    task.wait(route and 0.25 or 0.5)
end
shutdown()