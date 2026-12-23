-- Fruit Radar | LocalScript, UTF-8. No remote dependencies.
-- Start in StarterPlayerScripts. Toggle ESP and flight separately.
local Settings = {
    esp = true,
    collect = false,
    speed = 1000, -- studs per second
    retryAfter = 12,          -- seconds before trying an inaccessible fruit again
    folders = { Fruits = true, SpawnedFruits = true, DroppedFruits = true },
}

local Players = game:GetService("Players")
local Tween = game:GetService("TweenService")
local Input = game:GetService("UserInputService")
local player = Players.LocalPlayer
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
    Name = "Panel", Size = offset(280, 278), BackgroundColor3 = ink,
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
local title = text(panel, "Drag", "RADAR v4.6", 14, 5, 101, 36, 15, mint)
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

local function toggle(name, caption, y)
    local row = text(panel, name, "", 12, y, 256, 43, 14, light, true)
    text(row, "Caption", caption, 12, 0, 166, 43, 14, light)
    local flag = text(row, "State", "", 182, 8, 62, 27, 12, ink)
    flag.TextXAlignment = Enum.TextXAlignment.Center
    flag.BackgroundTransparency = 0
    flag.Font = Enum.Font.GothamBold
    round(flag, 8)
    return row, function(on)
        flag.Text = on and "BẬT" or "TẮT"
        flag.BackgroundColor3 = on and mint or edge
        flag.TextColor3 = on and ink or light
    end
end
local espButton, paintESP = toggle("ESP", "ESP trái", 48)
local autoButton, paintAuto = toggle("Collect", "Tự nhặt trái", 98)
local summary = text(panel, "Summary", "", 15, 147, 250, 24, 14, light)
local status = text(panel, "Status", "", 15, 171, 250, 23, 12, muted)
local uptime = text(panel, "Uptime", "Server Uptime: ...\nTime in Server: ...\nFist/Chalice: ...", 15, 196, 250, 68, 13, mint)
uptime.TextWrapped = true
uptime.TextTruncate = Enum.TextTruncate.None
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
    local srv, now = workspace.DistributedGameTime, time()
    local cli = math.max(0, now - first)
    if math.abs(srv - now) > 5 then
        local cycle = 14400 - (math.floor(math.max(0, srv)) % 14400)
        uptime.TextColor3 = mint
        uptime.Text = "Server Uptime: " .. fmtClock(srv) .. "\nTime in Server: " .. fmtClock(cli) .. "\nFist/Chalice (4h): " .. fmtClock(cycle)
    else
        uptime.TextColor3 = amber
        uptime.Text = "Time in Server: " .. fmtClock(cli) .. "\nServer Uptime: Cần API theo JobId\n(Game không cấp tuổi server ở client)"
    end
end
local compact = false
local function layout(x, y)
    local bounds = gui.AbsoluteSize
    if bounds.X < 1 or bounds.Y < 1 then return end
    local height = compact and 44 or 278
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
    if Settings.collect and not route and choice and hum and not hum.Sit and not hum.PlatformStand then
        start(choice, hum, root)
    end
    local short = count .. " trái"
    if nearest then short = short .. "  •  " .. meters(closest) end
    title.Text = compact and ("v4.6 • " .. short) or "RADAR v4.6"
    summary.Text = short
    status.TextColor3 = muted
    if not Settings.esp and not Settings.collect then
        status.Text = "Đã tắt theo dõi"
    elseif not hum then
        status.Text = "Chờ nhân vật hồi sinh"
    elseif not nearest then
        status.Text = "Đang chờ trái xuất hiện"
    elseif not Settings.collect then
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

local stopFn
local function shutdown(clearCache)
    if not alive then return end
    alive = false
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
local reloading = false
bind(reload.Activated, function()
    if reloading or not alive then return end
    reloading = true
    reload.Text = "…"
    status.Text = "Đang cập nhật script..."
    status.TextColor3 = amber
    task.spawn(function()
        local function fetch(u)
            local ok, res = pcall(function() return game:HttpGet(u) end)
            if ok and type(res) == "string" and #res > 0 then return res end
            local req = request or http_request
            if type(req) == "function" then
                local rOk, r = pcall(req, {Url = u, Method = "GET"})
                if rOk and type(r) == "table" and tonumber(r.StatusCode) == 200 and type(r.Body) == "string" and #r.Body > 0 then
                    return r.Body
                end
            end
            return nil
        end
        local url = SCRIPT_URL .. "?t=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
        local api = fetch("https://api.github.com/repos/Duyquoclite/upload/commits/main?_=" .. tostring(os.time()))
        local sha = api and api:match('"sha"%s*:%s*"([0-9a-f]+)"')
        if sha then
            url = "https://raw.githubusercontent.com/Duyquoclite/upload/" .. sha .. "/cc.lua"
        end
        local src = fetch(url)
        if not alive then return end
        if type(src) ~= "string" or #src == 0 then
            reloading, reload.Text = false, "↻"
            status.Text, status.TextColor3 = "Lỗi tải bản mới", amber
            return
        end
        local fn, err = loadstring(src)
        if type(fn) ~= "function" then
            reloading, reload.Text = false, "↻"
            status.Text, status.TextColor3 = "Lỗi biên dịch script", amber
            warn("Fruit Radar reload:", err)
            return
        end
        shutdown(true)
        task.spawn(fn)
    end)
end)
bind(copyBtn.Activated, function()
    local out = {
        string.format("PlaceId=%s JobId=%s", tostring(game.PlaceId), tostring(game.JobId)),
        string.format("DGT=%.2f time=%.2f Now=%.2f", workspace.DistributedGameTime, time(), workspace:GetServerTimeNow()),
    }
    local svcs = {workspace, game:GetService("ReplicatedStorage"), game:GetService("Lighting"), player}
    for _, svc in ipairs(svcs) do
        local okA, attrs = pcall(function() return svc:GetAttributes() end)
        if okA and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                out[#out+1] = string.format("ATTR %s.%s=%s", svc.Name, tostring(k), tostring(v))
            end
        end
    end
    for _, svc in ipairs({workspace, game:GetService("ReplicatedStorage"), game:GetService("Lighting")}) do
        for _, d in ipairs(svc:GetDescendants()) do
            if #out >= 80 then break end
            if d:IsA("NumberValue") or d:IsA("IntValue") or d:IsA("StringValue") or d:IsA("BoolValue") then
                local n = d.Name:lower()
                if n:find("time") or n:find("age") or n:find("uptime") or n:find("start") or n:find("server") or n:find("chest") or n:find("moon") or n:find("fist") or n:find("chalice") then
                    out[#out+1] = string.format("VAL %s=%s", d:GetFullName(), tostring(d.Value))
                end
            end
        end
    end
    local txt = table.concat(out, "\n")
    local cp = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if type(cp) == "function" then pcall(cp, txt) end
    if type(writefile) == "function" then pcall(writefile, "radar_debug.txt", txt) end
    status.Text = "Đã copy log (" .. #out .. " dòng)!"
    status.TextColor3 = mint
end)
bind(close.Activated, function()
    shutdown(true)
end)
bind(gui.Destroying, stopFn)
paintESP(Settings.esp)
paintAuto(Settings.collect)
local nextClock = 0
while alive and gui.Parent == playerGui do
    if time() >= nextClock then
        updateUptime()
        nextClock = time() + 1
    end
    if Settings.collect or Settings.esp then
        refresh()
    end
    task.wait(route and 0.25 or 0.5)
end
shutdown()