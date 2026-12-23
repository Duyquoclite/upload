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
    Name = "Panel", Size = offset(280, 264), BackgroundColor3 = ink,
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
local title = text(panel, "Drag", "FRUIT RADAR v4.2", 14, 5, 177, 36, 15, mint)
title.Font = Enum.Font.GothamBold
title.Active = true
local fold = text(panel, "Fold", "−", 196, 6, 32, 32, 21, light, true)
local close = text(panel, "Close", "×", 234, 6, 32, 32, 21, light, true)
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
local uptime = text(panel, "Uptime", "Tuổi server  •  Chờ dữ liệu", 15, 196, 250, 24, 13, mint)
-- Experimental RoPro lookup. Sends only the public instance ID as form data.
local age, sampledAt
local lookup = "Đang tải…"
local pending = true
local function finish(message, seconds)
    if not pending or not alive or gui.Parent ~= playerGui then return end
    pending = false
    lookup, age, sampledAt = message, seconds, time()
end
local first = player:GetAttribute("RadarObservedAt")
if player:GetAttribute("RadarObservedJob") ~= game.JobId or type(first) ~= "number" or first > time() then
    first = time()
    player:SetAttribute("RadarObservedAt", first)
    player:SetAttribute("RadarObservedJob", game.JobId)
end
local function updateUptime()
    local now = time()
    local observed = math.max(0, now - first)
    local estimate = age and age + math.max(0, now - sampledAt)
    local valid = estimate and estimate >= observed
    local t = math.floor(valid and estimate or observed)
    local clock = string.format("%02d:%02d:%02d", math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
    uptime.TextColor3 = valid and mint or amber
    if valid then
        uptime.Text = "Tuổi server (RoPro) ≈ " .. clock
    else
        uptime.Text = "Đã theo dõi " .. clock .. "\nRoPro • " .. (estimate and "Mốc giờ mâu thuẫn" or lookup)
    end
end
local function fetchAge()
    local id = game.JobId
    if not id or id == "" then return finish("Thiếu JobId") end
    local http = game:GetService("HttpService")
    -- Experimental form field, unverified.
    local send = request or http_request
    if type(send) ~= "function" then return finish("Không hỗ trợ POST") end
    local response = send({
        Url = "https://api.ropro.io/getServerAge.php",
        Method = "POST",
        Headers = {["Content-Type"] = "application/x-www-form-urlencoded"},
        Body = "serverId=" .. http:UrlEncode(id),
    })
    local code = tonumber(response.StatusCode)
    if code ~= 200 then return finish("POST HTTP " .. tostring(code or "?")) end
    local body = response.Body
    if type(body) ~= "string" or body == "" then return finish("Phản hồi rỗng") end
    local ok, data = pcall(http.JSONDecode, http, body)
    if not ok or type(data) ~= "table" then return finish("Sai định dạng") end
    if data.error or data.success == false then return finish("API báo lỗi") end
    local keys, reason = {}, nil
    local function read(row, prefix)
        if type(row) ~= "table" then return end
        if row.serverId and row.serverId ~= id then reason = "Sai serverId" return end
        if row.jobId and row.jobId ~= id then reason = "Sai JobId" return end
        if row.error or row.success == false then reason = "API báo lỗi" return end
        for _, field in ipairs({"ageSeconds","serverAgeSeconds","uptimeSeconds","age","Age"}) do
            local raw = row[field]
            if raw ~= nil then
                local n = tonumber(raw)
                if n and n == n and n >= 0 and n < 31536000 then
                    return n, prefix .. field
                end
                reason = field .. " không hợp lệ"
            end
        end
    end
    local n, source = read(data, "")
    for _, key in ipairs({"data","result","server",id,1}) do
        if n or reason then break end
        local row = data[key]
        if key == 1 and (type(row) ~= "table" or (row.jobId ~= id and row.serverId ~= id)) then break end
        n, source = read(row, key == id and "JobId." or tostring(key) .. ".")
    end
    if n then
        print("[Radar] RoPro • " .. source)
        return finish("", n)
    end
    local function describe(row, prefix, depth)
        for key, value in pairs(row) do
            if #keys >= 12 then return end
            local name = type(key) == "string" and #key <= 24 and key:match("^[%a_][%w_]*$") or "[]"
            local path = prefix .. name
            keys[#keys+1] = path .. "=" .. type(value)
            if depth > 0 and type(value) == "table" then describe(value, path .. ".", depth-1) end
        end
    end
    describe(data, "", 2)
    local info = #keys == 0 and "Chưa có tuổi server" or table.concat(keys, ", ")
    warn("[Radar] RoPro 200 • " .. info)
    finish("200 • " .. (reason or info))
end
task.delay(10, function() finish("Quá 10 giây") end)
task.defer(function()
    if not pcall(fetchAge) then finish("Lỗi truy cập HTTP") end
end)
uptime.TextWrapped = true
uptime.TextTruncate = Enum.TextTruncate.None
uptime.Size = offset(250, 56)
local compact = false
local function layout(x, y)
    local bounds = gui.AbsoluteSize
    if bounds.X < 1 or bounds.Y < 1 then return end
    local height = compact and 44 or 264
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
    title.Text = compact and ("v4.2 • " .. short) or "FRUIT RADAR v4.2"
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

local function shutdown()
    if not alive then return end
    alive = false
    for _, watch in pairs(watchers) do watch:Disconnect() end
    stop()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    for _, entry in pairs(fruits) do forgetLabel(entry) end
    table.clear(fruits)
end
bind(close.Activated, function()
    shutdown()
    gui:Destroy()
end)
bind(gui.Destroying, shutdown)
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
