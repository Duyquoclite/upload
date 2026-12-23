-- Fruit Radar | LocalScript, UTF-8. No remote dependencies.
-- Start in StarterPlayerScripts. Toggle ESP and walking separately.
local Settings = {
    esp = true,
    collect = false,
    maxWalk = 2800,           -- studs, keep below Roblox pathfinding's limit
    retryAfter = 12,          -- seconds before trying an inaccessible fruit again
    scanInterval = 2,         -- shallow reconciliation for renamed / late objects
    folders = { Fruits = true, SpawnedFruits = true, DroppedFruits = true },
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Paths = game:GetService("PathfindingService")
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
    Name = "Panel", Size = offset(280, 232), BackgroundColor3 = ink,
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
local title = text(panel, "Drag", "FRUIT RADAR", 14, 5, 177, 36, 15, mint)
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
local function updateUptime()
    local start = workspace:GetAttribute("FruitRadarStartedAt")
    if typeof(start) ~= "number" then
        uptime.Text = "Tuổi server  •  Chưa có dữ liệu"
        return
    end
    local t = math.max(0, math.floor(workspace:GetServerTimeNow() - start))
    uptime.Text = string.format("Tuổi server  •  %02d:%02d:%02d",
        math.floor(t / 3600), math.floor(t / 60) % 60, t % 60)
end
local compact = false
local function layout(x, y)
    local bounds = gui.AbsoluteSize
    if bounds.X < 1 or bounds.Y < 1 then return end
    local height = compact and 44 or 232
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
    if distance then caption = caption .. "  ·  " .. math.floor(distance + 0.5) .. " studs" end
    entry.label.Text = caption
    entry.label.TextColor3 = targeted and amber or mint
end

local function register(item)
    if not alive or not (Settings.esp or Settings.collect) then return end
    local part = fruitPart(item)
    if not part then return end
    local prev = fruits[item]
    if prev and prev.part == part then return end
    if prev then forgetLabel(prev) end
    fruits[item] = {part = part, retryAt = 0}
end

local function scan()
    if not (Settings.esp or Settings.collect) then return end
    for _, item in ipairs(workspace:GetChildren()) do
        if item:IsA("Folder") and Settings.folders[item.Name] then
            for _, child in ipairs(item:GetChildren()) do register(child) end
        else
            register(item)
        end
    end
end
bind(workspace.ChildAdded, register)

-- One walking task at a time. Every yielding step checks that it still owns the route.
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
    if job.hum.Parent and job.moving then job.hum:Move(Vector3.zero, false) end
end

local function distanceTo(job)
    return (job.entry.part.Position - job.root.Position).Magnitude
end
local function walk(job, point, jump, last)
    local deadline = time() + math.clamp(
        (point - job.root.Position).Magnitude / math.max(1, job.hum.WalkSpeed) * 3, 2.5, 9)
    if jump then job.hum.Jump = true end
    while current(job) and time() < deadline do
        local delta = point - job.root.Position
        local flat = Vector3.new(delta.X, 0, delta.Z)
        if distanceTo(job) < 2.4 or
            (flat.Magnitude < (last and 1.1 or 2.5) and math.abs(delta.Y) < 5) then
            return true
        end
        if (job.goal - job.entry.part.Position).Magnitude > 6 then return false end
        job.moving = true
        job.hum:Move(flat.Magnitude > 0.05 and flat.Unit or Vector3.zero, false)
        RunService.RenderStepped:Wait()
    end
    return false
end

-- Normal contact handles loose tools. Only use a nearby, enabled pickup prompt.
local actions = { ["pick up"] = true, pickup = true, collect = true, grab = true,
    ["nhặt"] = true, ["nhặt trái"] = true, ["thu thập"] = true }
local function pickup(job)
    if not current(job) then return end
    job.hum:Move(Vector3.zero, false)
    job.moving = false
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
    if distanceTo(job) > 4 then
        local path = Paths:CreatePath({
            AgentRadius = 2, AgentHeight = 5, AgentCanJump = true,
            WaypointSpacing = 5, Costs = {Water = math.huge},
        })
        job.path = path
        path:ComputeAsync(job.root.Position, job.goal)
        if not current(job) then return end
        if path.Status ~= Enum.PathStatus.Success then
            job.failure = "Chưa có đường đi bộ"
            return
        end
        local points = path:GetWaypoints()
        job.phase = "Đang đi nhặt"
        for i = 2, #points do
            local wp = points[i]
            if not walk(job, wp.Position, wp.Action == Enum.PathWaypointAction.Jump, false) then return end
        end
    end
    if not current(job) or distanceTo(job) > 7 then return end
    if walk(job, job.entry.part.Position, false, true) then
        job.failure = "Chưa nhận được trái"
        pickup(job)
    end
end

local function start(item, hum, root)
    local entry = fruits[item]
    local job = {
        item = item, entry = entry, hum = hum, root = root,
        goal = entry.part.Position, phase = "Đang tìm đường",
        failure = "Đường bị chặn",
    }
    route = job
    task.spawn(function()
        local ok, err = pcall(follow, job)
        if job.path then job.path:Destroy() end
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
        if not (Settings.esp or Settings.collect) or fruitPart(item) ~= entry.part then
            forgetLabel(entry)
            fruits[item] = nil
        else
            count = count + 1
            local distance = root and (entry.part.Position - root.Position).Magnitude
            if distance and distance < closest then nearest, closest = item, distance end
            if distance and distance < best and distance <= Settings.maxWalk and now >= entry.retryAt then
                choice, best = item, distance
            end
            mark(item, entry, distance, route and route.item == item)
        end
    end
    if Settings.collect and not route and choice and hum and not hum.Sit and not hum.PlatformStand then
        start(choice, hum, root)
    end
    local short = count .. " trái"
    if nearest then short = short .. "  •  " .. math.floor(closest + 0.5) .. " studs" end
    title.Text = compact and short or "FRUIT RADAR"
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
    elseif closest > Settings.maxWalk then
        status.Text = "Quá xa • hãy di chuyển đến gần"
        status.TextColor3 = amber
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
    if Settings.esp then scan() end
    refresh()
end)
bind(autoButton.Activated, function()
    Settings.collect = not Settings.collect
    paintAuto(Settings.collect)
    if Settings.collect then
        scan()
        for _, entry in pairs(fruits) do entry.retryAt = 0 end
    else
        stop()
    end
    refresh()
end)

local function shutdown()
    if not alive then return end
    alive = false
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
local nextScan = 0
while alive and gui.Parent == playerGui do
    if time() >= nextScan then
        scan()
        nextScan = time() + Settings.scanInterval
    end
    updateUptime()
    refresh()
    task.wait(0.25)
end
shutdown()
