-- Fruit Radar | LocalScript, UTF-8. No remote dependencies.
-- Start in StarterPlayerScripts. Toggle ESP and flight separately.
local Settings = {
    esp = true,
    autoLoad = true,
    autoMarine = true,
    autoHop = false,
    hopMode = "Desc",
    hopDelay = 15,
    fastAttack = false,
    killAura = false,
    bringMob = false,
    longRange = true,
    attackTarget = "Enemies",
    speedMode = 0,
    jumpMode = 0,
    infJump = false,
    fastDash = false,
    walkWater = false,
    espPlayers = true,
    espFilter = "All",
    espHideSafe = false,
    pvpAim = false,
    pvpCam = 1,
    pvpRange = 1000,
    netSpy = true,
    retryAfter = 12,
    folders = { Fruits = true, SpawnedFruits = true, DroppedFruits = true },
}

if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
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
    Name = "Panel", Size = offset(420, 280), BackgroundColor3 = ink,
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
local title = text(panel, "Drag", "RADAR v4.68", 14, 5, 220, 34, 15, mint)
title.Font = Enum.Font.GothamBold
title.Active = true
local copyBtn = text(panel, "CopyLog", "CP", 260, 6, 32, 32, 13, amber, true)
local reload = text(panel, "Reload", "UP", 298, 6, 32, 32, 12, mint, true)
local fold = text(panel, "Fold", "-", 336, 6, 32, 32, 20, light, true)
local close = text(panel, "Close", "x", 374, 6, 32, 32, 18, light, true)
copyBtn.Font = Enum.Font.GothamBold
reload.Font = Enum.Font.GothamBold
copyBtn.TextXAlignment = Enum.TextXAlignment.Center
reload.TextXAlignment = Enum.TextXAlignment.Center
fold.TextXAlignment = Enum.TextXAlignment.Center
close.TextXAlignment = Enum.TextXAlignment.Center

local function tabBtn(name, label, x, w)
    local b = text(panel, name, label, x, 44, w, 30, 12, light, true)
    b.Font = Enum.Font.GothamBold
    b.TextXAlignment = Enum.TextXAlignment.Center
    return b
end
local tabFruit = tabBtn("TabFruit", "Trái", 12, 54)
local tabEsp = tabBtn("TabEsp", "ESP", 69, 48)
local tabFarm = tabBtn("TabFarm", "Farm", 120, 52)
local tabPvp = tabBtn("TabPvp", "PvP", 175, 48)
local tabMove = tabBtn("TabMove", "Chỉ số", 226, 62)
local tabServer = tabBtn("TabServer", "Server", 291, 60)
local tabInfo = tabBtn("TabInfo", "Info", 354, 54)

local function makePage(name)
    return make("Frame", panel, {
        Name = name, Position = offset(12, 82), Size = offset(396, 154),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
    })
end
local pageFruit = makePage("PageFruit")
local pageEsp = makePage("PageEsp")
local pageFarm = makePage("PageFarm")
local pagePvp = makePage("PagePvp")
local pageMove = makePage("PageMove")
local pageServer = makePage("PageServer")
local pageInfo = makePage("PageInfo")

local function toggle(parent, name, caption, x, y, w, pillW)
    local pw = pillW or 58
    local row = text(parent, name, "", x, y, w, 44, 13, light, true)
    text(row, "Caption", caption, 10, 0, w - pw - 22, 44, 13, light)
    local flag = text(row, "State", "", w - pw - 8, 9, pw, 26, 11, ink)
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
local espButton, paintESP = toggle(pageFruit, "ESP", "ESP trái", 0, 0, 194)
local autoHopBtn, paintAutoHop = toggle(pageFruit, "AutoHop", "Auto hop ko trái", 0, 52, 194)
local hopModeBtn, paintHopMode = toggle(pageFruit, "HopMode", "Kiểu hop", 0, 104, 194, 78)

local fruitNote = text(pageFruit, "FruitNote", "Thu trái: Tự động\nCất trái: Tự động\nDelay hop: 15s", 202, 0, 194, 96, 13, mint)
fruitNote.BackgroundTransparency = 0
fruitNote.BackgroundColor3 = card
fruitNote.TextWrapped = true
fruitNote.TextTruncate = Enum.TextTruncate.None
round(fruitNote, 9)
make("UIPadding", fruitNote, {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10)})

local hopBtn = text(pageFruit, "Hop", "Đổi server", 202, 104, 94, 44, 12, mint, true)
local lowBtn = text(pageFruit, "HopLow", "Ít người", 302, 104, 94, 44, 12, light, true)
hopBtn.Font, hopBtn.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center
lowBtn.Font, lowBtn.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center

local espPlyBtn, paintEspPly = toggle(pageEsp, "EspPly", "ESP Người", 0, 0, 194)
local espFilterBtn, paintEspFilter = toggle(pageEsp, "EspFlt", "Lọc phe", 0, 52, 194, 72)
local safeHideBtn, paintSafeHide = toggle(pageEsp, "SafeHide", "Ẩn SafeZone", 0, 104, 194)

local espCard = text(pageEsp, "EspCard", "Đang quét người chơi...", 202, 0, 194, 148, 11, light)
espCard.BackgroundTransparency = 0
espCard.BackgroundColor3 = card
espCard.TextYAlignment = Enum.TextYAlignment.Top
espCard.TextWrapped = true
espCard.TextTruncate = Enum.TextTruncate.None
round(espCard, 9)
make("UIPadding", espCard, {PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)})

local fastBtn, paintFast = toggle(pageFarm, "FastAtk", "Fast Attack", 0, 0, 194)
local bringMobBtn, paintBringMob = toggle(pageFarm, "BringMob", "Gom quái gần", 0, 52, 194)
local rangeBtn, paintRange = toggle(pageFarm, "Range", "Đánh xa", 0, 104, 194)
local targetBtn, paintTarget = toggle(pageFarm, "Target", "Mục tiêu", 202, 0, 194, 76)
local killAuraBtn, paintKillAura = toggle(pageFarm, "KillAura", "Kill Aura", 202, 52, 194)

local farmCard = text(pageFarm, "FarmCard", "Vũ khí: ... • Tầm: 65 st\nTrong tầm: 0", 202, 104, 194, 44, 11, mint)
farmCard.BackgroundTransparency = 0
farmCard.BackgroundColor3 = card
farmCard.TextWrapped = true
farmCard.TextTruncate = Enum.TextTruncate.None
round(farmCard, 9)
make("UIPadding", farmCard, {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)})

local pvp = {}
pvp.aimBtn, pvp.paintAim = toggle(pagePvp, "PvpAim", "Ghim kẻ địch", 0, 0, 194)
pvp.rngBtn, pvp.paintRng = toggle(pagePvp, "PvpRng", "Tầm ghim", 0, 52, 194, 72)
pvp.camBtn, pvp.paintCam = toggle(pagePvp, "PvpCam", "Khóa tâm", 0, 104, 194, 72)
pvp.card = text(pagePvp, "PvpCard", "Ghim: TẮT\nTự bỏ: SafeZone • Đồng minh • NoPvP", 202, 0, 194, 148, 11, light)
pvp.card.BackgroundTransparency = 0
pvp.card.BackgroundColor3 = card
pvp.card.TextYAlignment = Enum.TextYAlignment.Top
pvp.card.TextWrapped = true
pvp.card.TextTruncate = Enum.TextTruncate.None
round(pvp.card, 9)
make("UIPadding", pvp.card, {PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)})

local speedBtn, paintSpeed = toggle(pageMove, "Speed", "Tốc chạy", 0, 0, 194, 78)
local infJumpBtn, paintInfJump = toggle(pageMove, "InfJump", "Nhảy vô hạn", 0, 52, 194)
local jumpBtn, paintJump = toggle(pageMove, "Jump", "Nhảy cao", 0, 104, 194, 72)
local dashBtn, paintDash = toggle(pageMove, "Dash", "Lướt siêu nhanh", 202, 0, 194)
local waterBtn, paintWater = toggle(pageMove, "Water", "Đi trên biển", 202, 52, 194)

local moveCard = text(pageMove, "MoveCard", "Tốc: TẮT • Biển: TẮT\nNhảy: TẮT • Lướt: TẮT", 202, 104, 194, 44, 11, mint)
moveCard.BackgroundTransparency = 0
moveCard.BackgroundColor3 = card
moveCard.TextWrapped = true
moveCard.TextTruncate = Enum.TextTruncate.None
round(moveCard, 9)
make("UIPadding", moveCard, {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)})

local loadBtn, paintAutoLoad = toggle(pageServer, "AutoLoad", "Auto load menu", 0, 0, 194)
local marineBtn, paintMarine = toggle(pageServer, "AutoMarine", "Auto Hải Quân", 0, 52, 194)
local uptime = text(pageServer, "Uptime", "Server Uptime: ...\nTime in Server: ...\nFist/Chalice: ...", 202, 0, 194, 96, 12, mint)
uptime.BackgroundTransparency = 0
uptime.BackgroundColor3 = card
uptime.TextWrapped = true
uptime.TextTruncate = Enum.TextTruncate.None
round(uptime, 9)
make("UIPadding", uptime, {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)})

local hopBtn2 = text(pageServer, "Hop2", "Đổi ngẫu nhiên", 0, 104, 194, 44, 13, mint, true)
local lowBtn2 = text(pageServer, "HopLow2", "Server ít người", 202, 104, 194, 44, 13, light, true)
hopBtn2.Font, hopBtn2.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center
lowBtn2.Font, lowBtn2.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center

local infoCard = text(pageInfo, "InfoCard", "Đang tải thông tin...", 0, 0, 396, 52, 11, light)
infoCard.BackgroundTransparency = 0
infoCard.BackgroundColor3 = card
infoCard.TextWrapped = true
infoCard.TextTruncate = Enum.TextTruncate.None
round(infoCard, 9)
make("UIPadding", infoCard, {PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)})

local cpBtn2 = text(pageInfo, "Copy2", "Copy Debug Log (CP)", 0, 104, 194, 44, 13, amber, true)
local rlBtn2 = text(pageInfo, "Reload2", "Cập nhật Script", 202, 104, 194, 44, 13, mint, true)
cpBtn2.Font, cpBtn2.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center
rlBtn2.Font, rlBtn2.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center

local tabs = {
    {btn = tabFruit, page = pageFruit},
    {btn = tabEsp, page = pageEsp},
    {btn = tabFarm, page = pageFarm},
    {btn = tabPvp, page = pagePvp},
    {btn = tabMove, page = pageMove},
    {btn = tabServer, page = pageServer},
    {btn = tabInfo, page = pageInfo},
}
local function openTab(idx)
    for i, t in ipairs(tabs) do
        local on = i == idx
        t.page.Visible = on
        t.btn.BackgroundColor3 = on and mint or card
        t.btn.TextColor3 = on and ink or light
    end
end
for i, t in ipairs(tabs) do bind(t.btn.Activated, function() openTab(i) end) end
openTab(1)

local summary = text(panel, "Summary", "", 14, 244, 132, 26, 13, light)
local status = text(panel, "Status", "", 148, 244, 258, 26, 12, muted)
status.TextXAlignment = Enum.TextXAlignment.Right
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
local miniBtn = make("TextButton", gui, {
    Name = "MiniIcon", Size = offset(48, 48), Position = offset(16, 16),
    BackgroundColor3 = ink, BorderSizePixel = 0, Active = true, Visible = false,
    Text = "R", TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = mint,
})
round(miniBtn, 12)
local miniStroke = make("UIStroke", miniBtn, {Color = mint, Thickness = 1.5})
local miniScale = make("UIScale", miniBtn, {Scale = 1})
local function layoutMini(x, y)
    local bounds = gui.AbsoluteSize
    if bounds.X < 1 or bounds.Y < 1 then return end
    local s = miniScale.Scale
    miniBtn.Position = offset(
        math.clamp(x, 0, math.max(0, bounds.X - 48 * s)),
        math.clamp(y, 0, math.max(0, bounds.Y - 48 * s)))
end
local function layout(x, y)
    local bounds = gui.AbsoluteSize
    if bounds.X < 1 or bounds.Y < 1 then return end
    scale.Scale = math.min(1, bounds.X / 420, bounds.Y / 280)
    miniScale.Scale = scale.Scale
    panel.Size = offset(420, 280)
    panel.Position = offset(
        math.clamp(x, 0, math.max(0, bounds.X - 420 * scale.Scale)),
        math.clamp(y, 0, math.max(0, bounds.Y - 280 * scale.Scale)))
    if compact then layoutMini(miniBtn.Position.X.Offset, miniBtn.Position.Y.Offset) end
end
local function fit()
    layout(panel.Position.X.Offset, panel.Position.Y.Offset)
end
layout(gui.AbsoluteSize.X - 434, 18)
bind(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
bind(fold.Activated, function()
    compact = true
    panel.Visible = false
    layoutMini(panel.Position.X.Offset + 420 * scale.Scale - 48 * miniScale.Scale, panel.Position.Y.Offset)
    miniBtn.Visible = true
end)
local drag, origin, initial
local miniDrag, miniOrigin, miniInit, miniMoved
bind(title.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        drag, origin, initial = input, input.Position, panel.Position
    end
end)
bind(miniBtn.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        miniDrag, miniOrigin, miniInit, miniMoved = input, input.Position, miniBtn.Position, false
    end
end)
bind(Input.InputChanged, function(input)
    if drag and (input == drag or (drag.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement)) then
        local delta = input.Position - origin
        layout(initial.X.Offset + delta.X, initial.Y.Offset + delta.Y)
    end
    if miniDrag and (input == miniDrag or (miniDrag.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement)) then
        local delta = input.Position - miniOrigin
        if delta.Magnitude > 6 then miniMoved = true end
        if miniMoved then layoutMini(miniInit.X.Offset + delta.X, miniInit.Y.Offset + delta.Y) end
    end
end)
bind(Input.InputEnded, function(input)
    if drag == input then drag = nil end
    if miniDrag == input then
        miniDrag = nil
        if not miniMoved and alive then
            compact = false
            miniBtn.Visible = false
            panel.Visible = true
            fit()
        end
    end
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
    return string.format("%dm", math.floor(studs + 0.5))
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

local bringing, storing, storeFailed = false, false, setmetatable({}, {__mode = "k"})
local function isFruitTool(t)
    if not t:IsA("Tool") then return false end
    return t:GetAttribute("OriginalName") ~= nil or t:FindFirstChild("Fruit") ~= nil or t.Name:lower():match("[%s_%-]fruit$") ~= nil
end
local huntToken = 0
local function countFruits()
    local n = 0
    for item, entry in pairs(fruits) do
        if fruitPart(item) == entry.part then n = n + 1 end
    end
    return n
end
local function storeFruits()
    if not alive or storing or hopping or reloading then return end
    local rem = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
    local cf = rem and rem:FindFirstChild("CommF_")
    if not cf then return end
    local list = {}
    for _, box in ipairs({player:FindFirstChild("Backpack"), player.Character}) do
        if box then
            for _, t in ipairs(box:GetChildren()) do
                if isFruitTool(t) and not storeFailed[t] then list[#list + 1] = t end
            end
        end
    end
    if #list == 0 then return end
    storing = true
    task.spawn(function()
        local storedAny = false
        for _, t in ipairs(list) do
            if not alive or hopping or reloading then break end
            if t.Parent == player:FindFirstChild("Backpack") or t.Parent == player.Character then
                local fname = tostring(t:GetAttribute("OriginalName") or t.Name)
                pcall(cf.InvokeServer, cf, "StoreFruit", fname, t)
                task.wait(0.35)
                if t.Parent == player:FindFirstChild("Backpack") or t.Parent == player.Character then
                    storeFailed[t] = true
                    huntToken = huntToken + 1
                    setNotice("Ko cất được (" .. fname .. ") — đổi server!", amber, 4)
                    storing = false
                    startHop(Settings.hopMode)
                    return
                else
                    storedAny = true
                    setNotice("Đã cất trái: " .. fname, mint, 4)
                end
            end
        end
        storing = false
        if storedAny and alive and Settings.autoHop and not hopping and not reloading and not bringing and countFruits() == 0 then
            huntToken = huntToken + 1
            task.wait(1.5)
            if alive and Settings.autoHop and not hopping and not reloading and countFruits() == 0 then
                setNotice("Đã thu & cất xong — đổi server!", mint, 4)
                startHop(Settings.hopMode)
            end
        end
    end)
end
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
                storeFruits()
            else
                entry.reason = "Chặn thu xa"
                setNotice("Chặn thu xa (" .. item.Name .. ")", amber, 3)
            end
        end
        bringing = false
    end)
end

local sky, coral = rgb(110, 195, 255), rgb(255, 95, 105)
local plyEsp, plyHp, plyHit = {}, {}, {}
local function dropPlyEsp(plr)
    local e = plyEsp[plr]
    if e then
        if e.tag then e.tag:Destroy() end
        plyEsp[plr] = nil
    end
end
bind(Players.PlayerRemoving, function(plr)
    dropPlyEsp(plr)
    plyHp[plr], plyHit[plr] = nil, nil
end)
local function updatePlayerESP(myRoot)
    local myTeam = player.Team and player.Team.Name or ""
    local myCrew = player:GetAttribute("Crew")
    local mg = playerGui:FindFirstChild("Main")
    local ac = mg and mg:FindFirstChild("Allies")
    ac = ac and ac:FindFirstChild("Container")
    local pvpOn, allyN, enemyN, rows = 0, 0, 0, {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            local tm = plr.Team and plr.Team.Name or ""
            local isMarine = tm == "Marines"
            local isPirate = tm == "Pirates"
            local sameMarine = myTeam == "Marines" and isMarine
            local isAlly = sameMarine or (type(myCrew) == "string" and myCrew ~= "" and plr:GetAttribute("Crew") == myCrew) or (ac and ac:FindFirstChild(plr.Name) ~= nil)
            local sameTeam = myTeam ~= "" and tm == myTeam
            local pvpOff = plr:GetAttribute("PvpDisabled") == true
            local inSafe = plr:GetAttribute("InSafeZone") == true
            local loc = tostring(plr:GetAttribute("CurrentLocation") or plr:GetAttribute("ExactLocation") or plr:GetAttribute("NearestLandLocation") or "?")
            local dF = plr:FindFirstChild("Data")
            local lvO = dF and dF:FindFirstChild("Level")
            local lv = (lvO and lvO.Value) or plr:GetAttribute("Level") or "?"
            local ch = plr.Character
            local h = ch and ch:FindFirstChildOfClass("Humanoid")
            local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
            local hp = h and math.floor(math.max(0, h.Health)) or 0
            local mhp = h and math.max(1, math.floor(h.MaxHealth)) or 1
            local prev = plyHp[plr]
            if prev and hp > 0 and hp < prev - 1 then plyHit[plr] = time() + 10 end
            plyHp[plr] = hp
            local inCombat = plr:GetAttribute("InDangerZone") == true
                or plr:GetAttribute("InCombat") == true
                or (tonumber(plr:GetAttribute("CombatTimer") or plr:GetAttribute("DangerTimer") or 0) or 0) > 0
                or (plyHit[plr] ~= nil and time() < plyHit[plr])
            local dist = (myRoot and hrp) and (hrp.Position - myRoot.Position).Magnitude or nil
            if isAlly then allyN = allyN + 1 elseif tm ~= "" then enemyN = enemyN + 1 end
            if not pvpOff and not inSafe and not isAlly then pvpOn = pvpOn + 1 end
            local pheTag = isMarine and "HQ" or (isPirate and "HT" or "?")
            local stateTag = isAlly and "Đồng minh" or (inCombat and "ĐangPvP" or (inSafe and "SafeZone" or (pvpOff and "PvP TẮT" or "PvP BẬT")))
            local col = isAlly and sky or (inCombat and rgb(255, 65, 165) or (pvpOff and mint or (inSafe and amber or coral)))
            rows[#rows + 1] = {
                d = dist or 999999,
                txt = string.format("%s [%s|%s] %d%% %s %s", plr.Name:sub(1, 9), pheTag,
                    isAlly and "ĐM" or (inCombat and "Đánh" or (stateTag == "PvP BẬT" and "PvP" or "No")),
                    math.floor(hp * 100 / mhp), dist and meters(dist) or "?", loc:sub(1, 10)),
            }
            local show = Settings.espPlayers and hrp and h and h.Health > 0
            if show and Settings.espHideSafe and inSafe then show = false end
            if show and Settings.espFilter == "Enemy" and sameTeam then show = false end
            if show and Settings.espFilter == "Pvp" and (pvpOff or inSafe or isAlly) then show = false end
            if show then
                local e = plyEsp[plr]
                if not e or e.hrp ~= hrp then
                    dropPlyEsp(plr)
                    local tag = make("BillboardGui", gui, {
                        Name = "PlyESP", AlwaysOnTop = true, Size = offset(176, 28),
                        Adornee = hrp, StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0),
                    })
                    local l1 = text(tag, "L1", "", 0, 0, 176, 14, 11, col)
                    l1.Font = Enum.Font.GothamBold
                    l1.TextXAlignment = Enum.TextXAlignment.Center
                    l1.TextStrokeTransparency = 0.15
                    l1.TextStrokeColor3 = ink
                    local l2 = text(tag, "L2", "", 0, 14, 176, 13, 10, light)
                    l2.TextXAlignment = Enum.TextXAlignment.Center
                    l2.TextStrokeTransparency = 0.2
                    l2.TextStrokeColor3 = ink
                    e = {tag = tag, l1 = l1, l2 = l2, hrp = hrp}
                    plyEsp[plr] = e
                end
                local stShort = isAlly and "ĐM" or (inCombat and "ĐangPvP!" or (inSafe and "Safe" or (pvpOff and "NoPvP" or "PvP")))
                e.l1.TextColor3 = col
                e.l1.Text = string.format("[%s|%s] %s (%s)", pheTag, stShort, plr.Name, tostring(lv))
                e.l2.Text = string.format("%d/%d (%d%%) • %s • %s", hp, mhp, math.floor(hp * 100 / mhp), dist and meters(dist) or "?", loc)
            else
                dropPlyEsp(plr)
            end
        end
    end
    table.sort(rows, function(a, b) return a.d < b.d end)
    local out = {string.format("PvP: %d  •  ĐM: %d  •  Khác: %d", pvpOn, allyN, enemyN)}
    for i = 1, math.min(4, #rows) do out[#out + 1] = rows[i].txt end
    if #rows == 0 then out[2] = "Không có người chơi khác" end
    espCard.Text = table.concat(out, "\n")
end

local function refresh()
    local hum, root = actor()
    pcall(updatePlayerESP, root)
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
            mark(item, entry, distance, false)
        end
    end
    if choice and hum and not hum.Sit and not hum.PlatformStand and not bringing then
        bringFruit(choice, root)
    end
    if not storing then storeFruits() end
    local short = count .. " trái"
    if nearest then short = short .. "  •  " .. meters(closest) end
    title.Text = "RADAR v4.68"
    miniBtn.Text = count > 0 and ("R\n" .. count) or "R"
    miniBtn.TextSize = count > 0 and 13 or 18
    miniStroke.Color = count > 0 and amber or mint
    summary.Text = short
    if reloading or hopping or time() < statusHoldUntil then return end
    status.TextColor3 = muted
    if not hum then
        status.Text = "Chờ nhân vật hồi sinh"
    elseif not nearest then
        status.Text = "Đang chờ trái xuất hiện"
    elseif hum.Sit or hum.PlatformStand then
        status.Text = "Tạm dừng khi ngồi hoặc bị giữ"
    else
        local entry = fruits[nearest]
        local left = math.ceil(math.max(0, entry.retryAt - now))
        status.Text = (entry.reason or "Đang thu trái") .. (left > 0 and (" • " .. left .. "s") or "")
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
        local v5 = raw:match("fast=([01])")
        local v6 = raw:match("bringmob=([01])")
        local v7 = raw:match("rngon=([01])")
        local v8 = raw:match("target=(%a+)")
        local v9 = raw:match("spd=(%d)")
        local v10 = raw:match("jp=(%d)")
        local v11 = raw:match("infj=([01])")
        local v12 = raw:match("fdash=([01])")
        local v13 = raw:match("water=([01])")
        local v14 = raw:match("espp=([01])")
        local v15 = raw:match("espflt=(%a+)")
        local v16 = raw:match("espsafe=([01])")
        local v17 = raw:match("kaura=([01])")
        local v18 = raw:match("pvpaim=([01])")
        local v19 = raw:match("pvpcam3=([012])")
        local v20 = raw:match("pvprng=(%d+)")
        local v21 = raw:match("netspy=([01])")
        if v1 then Settings.autoLoad = (v1 == "1") end
        if v2 then Settings.autoMarine = (v2 == "1") end
        if v3 then Settings.autoHop = (v3 == "1") end
        if v4 == "Asc" or v4 == "Desc" then Settings.hopMode = v4 end
        if v5 then Settings.fastAttack = (v5 == "1") end
        if v6 then Settings.bringMob = (v6 == "1") end
        if v7 then Settings.longRange = (v7 == "1") end
        if v8 == "Enemies" or v8 == "All" then Settings.attackTarget = v8 end
        if v9 then local n = tonumber(v9); if n and n >= 0 and n <= 2 then Settings.speedMode = n end end
        if v10 then local n = tonumber(v10); if n and n >= 0 and n <= 2 then Settings.jumpMode = n end end
        if v11 then Settings.infJump = (v11 == "1") end
        if v12 then Settings.fastDash = (v12 == "1") end
        if v13 then Settings.walkWater = (v13 == "1") end
        if v14 then Settings.espPlayers = (v14 == "1") end
        if v15 == "All" or v15 == "Enemy" or v15 == "Pvp" then Settings.espFilter = v15 end
        if v16 then Settings.espHideSafe = (v16 == "1") end
        if v17 then Settings.killAura = (v17 == "1") end
        if v18 then Settings.pvpAim = (v18 == "1") end
        if v19 then local n = tonumber(v19); if n and n >= 0 and n <= 2 then Settings.pvpCam = n end end
        if v20 then local n = tonumber(v20); if n and n >= 200 and n <= 1000 then Settings.pvpRange = n end end
        if v21 then Settings.netSpy = (v21 == "1") end
    end
end
local function saveCfg()
    local wf = (env.NetSpyRaw and env.NetSpyRaw.w) or writefile
    if type(wf) == "function" then
        pcall(wf, CFG_FILE, string.format("autoload=%d\nmarine=%d\nautohop=%d\nhopmode=%s\nfast=%d\nbringmob=%d\nrngon=%d\ntarget=%s\nspd=%d\njp=%d\ninfj=%d\nfdash=%d\nwater=%d\nespp=%d\nespflt=%s\nespsafe=%d\nkaura=%d\npvpaim=%d\npvpcam3=%d\npvprng=%d\nnetspy=%d",
            Settings.autoLoad and 1 or 0, Settings.autoMarine and 1 or 0, Settings.autoHop and 1 or 0, Settings.hopMode,
            Settings.fastAttack and 1 or 0, Settings.bringMob and 1 or 0, Settings.longRange and 1 or 0, Settings.attackTarget,
            Settings.speedMode, Settings.jumpMode, Settings.infJump and 1 or 0, Settings.fastDash and 1 or 0, Settings.walkWater and 1 or 0,
            Settings.espPlayers and 1 or 0, Settings.espFilter, Settings.espHideSafe and 1 or 0, Settings.killAura and 1 or 0,
            Settings.pvpAim and 1 or 0, Settings.pvpCam, Settings.pvpRange, Settings.netSpy and 1 or 0))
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
local a = get("https://github.com/Duyquoclite/upload/commits/main.atom?_=" .. os.time())
local sha = a and a:match("Commit/([0-9a-f]+)")
if not sha then
    local j = get("https://api.github.com/repos/Duyquoclite/upload/commits/main?_=" .. os.time())
    sha = j and j:match('"sha"%s*:%s*"([0-9a-f]+)"')
end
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
local stopFn, hopConn
local function shutdown(clearCache)
    if not alive then return end
    alive = false
    if env.NetSpyV1 then env.NetSpyV1.on = false end
    pcall(function() Run:UnbindFromRenderStep("__RdrAim") end)
    pcall(function() Run:UnbindFromRenderStep("__RdrCam") end)
    pcall(function() Run:UnbindFromRenderStep("__RdrSpd") end)
    local h, r = actor()
    if h then pcall(function() h.PlatformStand = false end) end
    if r then pcall(function() r.Anchored = false end) end
    if hopConn then hopConn:Disconnect() hopConn = nil end
    if env.FruitRadarStop == stopFn then env.FruitRadarStop = nil end
    if clearCache then
        player:SetAttribute("RadarObservedAt", nil)
        player:SetAttribute("RadarObservedJob", nil)
    end
    for _, watch in pairs(watchers) do watch:Disconnect() end
    for _, connection in ipairs(connections) do connection:Disconnect() end
    for _, entry in pairs(fruits) do forgetLabel(entry) end
    for plr in pairs(plyEsp) do dropPlyEsp(plr) end
    local mp = workspace:FindFirstChild("Map")
    local wb = mp and mp:FindFirstChild("WaterBase-Plane")
    if wb and wb:IsA("BasePart") then pcall(function() wb.CanCollide = false end) end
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
    local wf = (env.NetSpyRaw and env.NetSpyRaw.w) or writefile
    if type(wf) ~= "function" then return end
    m[id] = os.time()
    local out = {}
    for k, v in pairs(m) do out[#out + 1] = k .. "=" .. tostring(v) end
    pcall(wf, HOPS_FILE, table.concat(out, "\n"))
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
bind(hopBtn2.Activated, function() startHop("Desc") end)
bind(lowBtn2.Activated, function() startHop("Asc") end)
local function doReload()
    if reloading or hopping or not alive then return end
    reloading = true
    reload.Text = "..."
    setNotice("Đang cập nhật script...", amber, 15)
    task.spawn(function()
        local co = coroutine.running()
        local ns = env.NetSpyV1
        if ns then ns.active[co] = true end
        local url = SCRIPT_URL .. "?t=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
        local atom = httpGet("https://github.com/Duyquoclite/upload/commits/main.atom?_=" .. tostring(os.time()), false)
        local sha = atom and atom:match("Commit/([0-9a-f]+)")
        if not sha then
            local api = httpGet("https://api.github.com/repos/Duyquoclite/upload/commits/main?_=" .. tostring(os.time()), false)
            sha = api and api:match('"sha"%s*:%s*"([0-9a-f]+)"')
        end
        if sha then
            url = "https://raw.githubusercontent.com/Duyquoclite/upload/" .. sha .. "/cc.lua"
        end
        local src = httpGet(url, false)
        if not alive then if ns then ns.active[co] = nil end return end
        if type(src) ~= "string" or #src == 0 then
            if ns then ns.active[co] = nil end
            reloading, reload.Text = false, "UP"
            setNotice("Lỗi tải bản mới", amber, 4)
            return
        end
        local fn, err = loadstring(src)
        if ns then ns.active[co] = nil end
        if type(fn) ~= "function" then
            reloading, reload.Text = false, "UP"
            setNotice("Lỗi biên dịch script", amber, 4)
            warn("Fruit Radar reload:", err)
            return
        end
        shutdown(true)
        task.spawn(fn)
    end)
end
bind(reload.Activated, doReload)
bind(rlBtn2.Activated, doReload)
local function doCopy()
    local rs, st = game:GetService("ReplicatedStorage"), game:GetService("Stats")
    local ping = 0
    pcall(function()
        local dp = st.Network.ServerStatsItem["Data Ping"]
        if dp then ping = tonumber(dp:GetValue()) or 0 end
    end)
    local h, r = actor()
    local out = {
        string.format("v4.68 PlaceId=%s JobId=%s Players=%d Ping=%.0fms", tostring(game.PlaceId), tostring(game.JobId), #Players:GetPlayers(), ping),
        string.format("PvP aim=%s cam=%s range=%d target=%s ws=%.0f ps=%s anc=%s", tostring(Settings.pvpAim), tostring(Settings.pvpCam), Settings.pvpRange, pvp.state.part and pvp.state.part.Parent.Name or "none", h and h.WalkSpeed or -1, tostring(h and h.PlatformStand or false), tostring(r and r.Anchored or false)),
    }
    pcall(function()
        local ch = player.Character
        local tl = ch and ch:FindFirstChildOfClass("Tool")
        if tl then
            local tlList = {}
            for _, d in ipairs(tl:GetChildren()) do
                if #tlList >= 20 then break end
                tlList[#tlList + 1] = d.ClassName .. ":" .. d.Name
            end
            out[#out + 1] = "TOOL " .. tl.Name .. " [" .. table.concat(tlList, ",") .. "]"
        end
    end)
    for _, line in ipairs(pvp.spy or {}) do out[#out + 1] = line end
    local ns = env.NetSpyV1
    local fullOut
    if ns then
        out[#out + 1] = string.format("--- NETSPY on=%s req=%d load=%d bytes=%d diag=[%s] ---", tostring(ns.on), ns.nReq, ns.nLoad, ns.totB, ns.diagStr and ns.diagStr() or "?")
        if #ns.logs > 0 then
            for _, l in ipairs(ns.logs) do out[#out + 1] = l end
            fullOut = {}
            for _, l in ipairs(out) do fullOut[#fullOut + 1] = l end
            out[#out + 1] = "--- NETSPY DETAILS ---"
            local bud = 0
            for _, it in ipairs(ns.items) do
                if #it.full <= 8192 or bud + #it.full <= 115000 then
                    out[#out + 1] = it.full
                    bud = bud + #it.full
                else
                    out[#out + 1] = it.line .. " [FULL IN " .. it.fn .. " - dung Copy Phan]\n" .. it.full:sub(1, 350)
                end
                fullOut[#fullOut + 1] = it.full
            end
        end
    end
    local txt = table.concat(out, "\n")
    if #txt > 125000 then txt = txt:sub(1, 125000) .. "\n...[CLIPBOARD CAP 125KB - DUNG NUT Copy Phan HOAC XEM radar_debug.txt]" end
    local cp = setclipboard or toclipboard or (Clipboard and Clipboard.set)
    if type(cp) == "function" then pcall(cp, txt) end
    local wf = (env.NetSpyRaw and env.NetSpyRaw.w) or writefile
    if type(wf) == "function" then pcall(wf, "radar_debug.txt", fullOut and table.concat(fullOut, "\n") or txt) end
    setNotice(string.format("Copy %d dòng%s", #out, ns and (" (Net:" .. ns.seq .. ")") or ""), mint, 4)
end
bind(copyBtn.Activated, doCopy)
bind(cpBtn2.Activated, doCopy)
bind(close.Activated, function()
    shutdown(true)
end)
bind(gui.Destroying, stopFn)
paintESP(Settings.esp)
paintAutoLoad(Settings.autoLoad)
paintMarine(Settings.autoMarine)
paintAutoHop(Settings.autoHop)
paintFast(Settings.fastAttack)
paintBringMob(Settings.bringMob)
local function drawHopMode()
    local rnd = Settings.hopMode == "Desc"
    paintHopMode(true, rnd and "Ngẫu nhiên" or "Ít người", rnd and mint or amber)
end
local function drawFarmOpts()
    paintRange(Settings.longRange)
    local all = Settings.attackTarget == "All"
    paintTarget(true, all and "Quái+Ng" or "Quái", all and amber or mint)
    paintKillAura(Settings.killAura)
end
local spdNames = {[0] = "TẮT", [1] = "Thỏ V4", [2] = "Siêu nhanh"}
local jmpNames = {[0] = "TẮT", [1] = "Cao", [2] = "Siêu cao"}
local function drawMoveOpts()
    paintSpeed(Settings.speedMode > 0, spdNames[Settings.speedMode], Settings.speedMode == 2 and amber or (Settings.speedMode == 1 and mint or edge))
    paintJump(Settings.jumpMode > 0, jmpNames[Settings.jumpMode], Settings.jumpMode == 2 and amber or (Settings.jumpMode == 1 and mint or edge))
    paintWater(Settings.walkWater)
    paintInfJump(Settings.infJump)
    paintDash(Settings.fastDash)
    moveCard.Text = string.format("Tốc: %s • Biển: %s\nNhảy: %s (%s) • Lướt: %s",
        spdNames[Settings.speedMode], Settings.walkWater and "BẬT" or "TẮT", jmpNames[Settings.jumpMode],
        Settings.infJump and "VH" or "T", Settings.fastDash and "BẬT" or "TẮT")
end
local fltNames = {All = "Tất cả", Enemy = "Khác phe", Pvp = "Bật PvP"}
local function drawEspOpts()
    paintEspPly(Settings.espPlayers)
    paintEspFilter(true, fltNames[Settings.espFilter], Settings.espFilter == "Pvp" and coral or (Settings.espFilter == "Enemy" and amber or mint))
    paintSafeHide(Settings.espHideSafe)
end
local camNames = {[0] = "TẮT", [1] = "Khi chiêu", [2] = "Luôn"}
pvp.draw = function()
    pvp.paintAim(Settings.pvpAim)
    pvp.paintRng(true, tostring(Settings.pvpRange) .. " m", mint)
    pvp.paintCam(Settings.pvpCam > 0, camNames[Settings.pvpCam], Settings.pvpCam == 2 and amber or (Settings.pvpCam == 1 and mint or edge))
end
drawHopMode()
drawFarmOpts()
drawMoveOpts()
drawEspOpts()
pvp.draw()
syncAutoLoad(true)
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
        while alive and tok == huntToken and Settings.autoHop do
            local n = countFruits()
            if n > 0 or bringing or storing then
                setNotice(n > 0 and ("Đang thu trái (" .. n .. ")...") or "Đang cất trái...", mint, 2)
                waitEnd = time() + 2.5
            elseif time() >= waitEnd then
                break
            else
                setNotice(string.format("Ko có trái — đổi sau %ds...", math.max(1, math.ceil(waitEnd - time()))), amber, 1)
            end
            task.wait(0.5)
        end
        if not alive or tok ~= huntToken or not Settings.autoHop or hopping or reloading then return end
        if countFruits() == 0 and not bringing and not storing then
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
bind(hopModeBtn.Activated, function()
    Settings.hopMode = Settings.hopMode == "Desc" and "Asc" or "Desc"
    drawHopMode()
    saveCfg()
    setNotice("Kiểu auto hop: " .. (Settings.hopMode == "Desc" and "Ngẫu nhiên" or "Ít người"), mint, 3)
end)
bind(fastBtn.Activated, function()
    Settings.fastAttack = not Settings.fastAttack
    paintFast(Settings.fastAttack)
    saveCfg()
    setNotice(Settings.fastAttack and "Đã bật Fast Attack" or "Đã tắt Fast Attack", Settings.fastAttack and mint or muted, 3)
end)
bind(killAuraBtn.Activated, function()
    Settings.killAura = not Settings.killAura
    paintKillAura(Settings.killAura)
    saveCfg()
    setNotice(Settings.killAura and "Đã bật Kill Aura" or "Đã tắt Kill Aura", Settings.killAura and mint or muted, 3)
end)
bind(bringMobBtn.Activated, function()
    Settings.bringMob = not Settings.bringMob
    paintBringMob(Settings.bringMob)
    saveCfg()
    setNotice(Settings.bringMob and "Đã bật Gom quái gần" or "Đã tắt Gom quái", Settings.bringMob and mint or muted, 3)
end)
bind(rangeBtn.Activated, function()
    Settings.longRange = not Settings.longRange
    drawFarmOpts()
    saveCfg()
    setNotice(Settings.longRange and "Đã bật Đánh xa (65 st)" or "Đã tắt Đánh xa (20 st)", Settings.longRange and mint or muted, 3)
end)
bind(espPlyBtn.Activated, function()
    Settings.espPlayers = not Settings.espPlayers
    drawEspOpts()
    saveCfg()
    refresh()
    setNotice(Settings.espPlayers and "Đã bật ESP Người" or "Đã tắt ESP Người", Settings.espPlayers and mint or muted, 3)
end)
local fltOrder = {"All", "Enemy", "Pvp"}
bind(espFilterBtn.Activated, function()
    local idx = 1
    for i, v in ipairs(fltOrder) do if v == Settings.espFilter then idx = i break end end
    Settings.espFilter = fltOrder[(idx % #fltOrder) + 1]
    drawEspOpts()
    saveCfg()
    refresh()
    setNotice("Lọc ESP: " .. fltNames[Settings.espFilter], mint, 3)
end)
bind(safeHideBtn.Activated, function()
    Settings.espHideSafe = not Settings.espHideSafe
    drawEspOpts()
    saveCfg()
    refresh()
    setNotice(Settings.espHideSafe and "Đã ẩn người trong SafeZone" or "Hiện cả SafeZone", mint, 3)
end)
bind(targetBtn.Activated, function()
    Settings.attackTarget = Settings.attackTarget == "Enemies" and "All" or "Enemies"
    drawFarmOpts()
    saveCfg()
    setNotice("Mục tiêu: " .. (Settings.attackTarget == "All" and "Quái + Người" or "Chỉ Quái"), mint, 3)
end)
local wsLock, attrLock = false, false
local function applySpeed(hum, char)
    if wsLock then return end
    local spd = Settings.speedMode == 2 and 135 or (Settings.speedMode == 1 and 85 or 16)
    local mul = Settings.speedMode == 2 and 4 or (Settings.speedMode == 1 and 2.6 or 1)
    if char and not attrLock and char:GetAttribute("SpeedMultiplier") ~= nil then
        if char:GetAttribute("SpeedMultiplier") ~= mul then
            attrLock = true
            pcall(function() char:SetAttribute("SpeedMultiplier", mul) end)
            attrLock = false
        end
    end
    if not hum then return end
    if Settings.speedMode > 0 and hum.WalkSpeed <= 2 then return end
    if hum.WalkSpeed == spd then return end
    wsLock = true
    pcall(function() hum.WalkSpeed = spd end)
    wsLock = false
end
local function applyDashAttr(char)
    if not char or attrLock then return end
    local dl = Settings.fastDash and 140 or 50
    attrLock = true
    pcall(function()
        if char:GetAttribute("DashLength") ~= nil and char:GetAttribute("DashLength") ~= dl then
            char:SetAttribute("DashLength", dl)
        end
        if Settings.fastDash and char:GetAttribute("DashCooldown") ~= nil and char:GetAttribute("DashCooldown") ~= 0 then
            char:SetAttribute("DashCooldown", 0)
        end
    end)
    attrLock = false
end
local function applyJump(hum)
    if not hum then return end
    local jp = Settings.jumpMode == 2 and 165 or (Settings.jumpMode == 1 and 105 or 50)
    pcall(function()
        if not hum.UseJumpPower then hum.UseJumpPower = true end
        hum.JumpPower = jp
    end)
end
local function boostMover(ch)
    if not Settings.fastDash or not ch then return end
    local function clampVec(v)
        local h = Vector3.new(v.X, 0, v.Z)
        if h.Magnitude > 10 and math.abs(h.Magnitude - 175) > 2 then
            return h.Unit * 175 + Vector3.new(0, v.Y, 0)
        end
        return nil
    end
    if ch:IsA("BodyVelocity") then
        local lock = false
        local function fix()
            if lock or not alive or not Settings.fastDash or not ch.Parent then return end
            local nv = clampVec(ch.Velocity)
            if nv then lock = true; ch.Velocity = nv; lock = false end
        end
        fix()
        ch:GetPropertyChangedSignal("Velocity"):Connect(fix)
    elseif ch:IsA("LinearVelocity") then
        local lock = false
        local function fix()
            if lock or not alive or not Settings.fastDash or not ch.Parent then return end
            local nv = clampVec(ch.VectorVelocity)
            if nv then lock = true; ch.VectorVelocity = nv; lock = false end
        end
        fix()
        ch:GetPropertyChangedSignal("VectorVelocity"):Connect(fix)
    end
end
local charConns = {}
local function hookChar(char)
    for _, c in ipairs(charConns) do pcall(function() c:Disconnect() end) end
    charConns = {}
    if not char then return end
    task.defer(function()
        if not alive or player.Character ~= char then return end
        local hum = char:WaitForChild("Humanoid", 5)
        local root = char:WaitForChild("HumanoidRootPart", 5)
        if hum then
            if Settings.jumpMode > 0 then applyJump(hum) end
            if Settings.speedMode > 0 then applySpeed(hum, char) end
            table.insert(charConns, hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                if alive and Settings.speedMode > 0 then applySpeed(hum, char) end
            end))
        end
        if Settings.fastDash then applyDashAttr(char) end
        table.insert(charConns, char:GetAttributeChangedSignal("SpeedMultiplier"):Connect(function()
            if alive and Settings.speedMode > 0 then applySpeed(hum, char) end
        end))
        table.insert(charConns, char:GetAttributeChangedSignal("DashLength"):Connect(function()
            if alive and Settings.fastDash then applyDashAttr(char) end
        end))
        if root then
            table.insert(charConns, root.ChildAdded:Connect(function(ch)
                if not alive then return end
                task.defer(boostMover, ch)
                if Settings.fastDash then applyDashAttr(char) end
            end))
            table.insert(charConns, char:GetAttributeChangedSignal("DashCooldown"):Connect(function()
                if alive and Settings.fastDash then applyDashAttr(char) end
            end))
            if Settings.fastDash then
                for _, ch in ipairs(root:GetChildren()) do boostMover(ch) end
            end
        end
    end)
end
if player.Character then hookChar(player.Character) end
bind(player.CharacterAdded, hookChar)
bind(gui.Destroying, function()
    pcall(function() Run:UnbindFromRenderStep("__RdrSpd") end)
    for _, c in ipairs(charConns) do pcall(function() c:Disconnect() end) end
    charConns = {}
end)
pcall(function() Run:UnbindFromRenderStep("__RdrSpd") end)
Run:BindToRenderStep("__RdrSpd", Enum.RenderPriority.Camera.Value - 1, function(dt)
    if not alive or Settings.speedMode == 0 then return end
    local hum, root = actor()
    if not hum or not root or root.Anchored or hum.PlatformStand or hum.Sit or hum.WalkSpeed <= 2 then return end
    local md = hum.MoveDirection
    if md.Magnitude <= 0.05 then return end
    for _, ch in ipairs(root:GetChildren()) do
        if ch:IsA("BodyVelocity") and ch.MaxForce.Magnitude > 10 and ch.Velocity.Magnitude > 5 then return end
        if ch:IsA("LinearVelocity") and ch.Enabled and ch.MaxForce > 10 and ch.VectorVelocity.Magnitude > 5 then return end
    end
    local extra = Settings.speedMode == 2 and 155 or 85
    root.CFrame = root.CFrame + md.Unit * (extra * math.min(dt, 0.05))
end)
bind(speedBtn.Activated, function()
    Settings.speedMode = (Settings.speedMode + 1) % 3
    drawMoveOpts()
    saveCfg()
    local hum = actor()
    applySpeed(hum, player.Character)
    setNotice("Tốc chạy: " .. spdNames[Settings.speedMode], mint, 3)
end)
bind(jumpBtn.Activated, function()
    Settings.jumpMode = (Settings.jumpMode + 1) % 3
    drawMoveOpts()
    saveCfg()
    local hum = actor()
    if hum then applyJump(hum) end
    setNotice("Nhảy: " .. jmpNames[Settings.jumpMode], mint, 3)
end)
bind(infJumpBtn.Activated, function()
    Settings.infJump = not Settings.infJump
    drawMoveOpts()
    saveCfg()
    setNotice(Settings.infJump and "Đã bật Nhảy vô hạn" or "Đã tắt Nhảy vô hạn", Settings.infJump and mint or muted, 3)
end)
bind(dashBtn.Activated, function()
    Settings.fastDash = not Settings.fastDash
    drawMoveOpts()
    saveCfg()
    applyDashAttr(player.Character)
    if Settings.fastDash then
        local _, root = actor()
        if root then
            for _, ch in ipairs(root:GetChildren()) do boostMover(ch) end
        end
    end
    setNotice(Settings.fastDash and "Đã bật Lướt siêu nhanh" or "Đã tắt Lướt siêu nhanh", Settings.fastDash and mint or muted, 3)
end)
bind(waterBtn.Activated, function()
    Settings.walkWater = not Settings.walkWater
    drawMoveOpts()
    saveCfg()
    if not Settings.walkWater then
        local mp = workspace:FindFirstChild("Map")
        local wb = mp and mp:FindFirstChild("WaterBase-Plane")
        if wb and wb:IsA("BasePart") then pcall(function() wb.CanCollide = false end) end
    end
    setNotice(Settings.walkWater and "Đã bật Đi trên biển" or "Đã tắt Đi trên biển", Settings.walkWater and mint or muted, 3)
end)
bind(Input.JumpRequest, function()
    if not alive or not Settings.infJump then return end
    local hum, root = actor()
    if not hum or not root or hum.Sit or root.Anchored then return end
    local jv = Settings.jumpMode == 2 and 165 or (Settings.jumpMode == 1 and 105 or 55)
    hum:ChangeState(Enum.HumanoidStateType.Jumping)
    local v = root.AssemblyLinearVelocity
    root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, jv), v.Z)
end)
bind(Run.Heartbeat, function()
    if not alive or not Settings.walkWater then return end
    local _, root = actor()
    if not root then return end
    local mp = workspace:FindFirstChild("Map")
    local wb = mp and mp:FindFirstChild("WaterBase-Plane")
    if wb and wb:IsA("BasePart") then
        local can = root.Position.Y > wb.Position.Y - 2
        if wb.CanCollide ~= can then wb.CanCollide = can end
    end
end)
if type(env.FruitRadarAimState) == "table" then
    env.FruitRadarAimState.alive = false
    env.FruitRadarAimState.on = false
    env.FruitRadarAimState.part = nil
end
env.FruitRadarAimIdx = nil
env.FruitRadarAimNc = nil
pvp.state = {alive = true, on = Settings.pvpAim, part = nil, char = nil, root = nil, myPos = nil, cam = nil, mouse = nil, mpVal = nil}
env.PvpLockV3 = pvp.state
pvp.spy = {}
pvp.lastCall = ""
pvp.tag = make("BillboardGui", gui, {
    Name = "PvpLockTag", Size = offset(72, 20), StudsOffset = Vector3.new(0, 3.6, 0),
    AlwaysOnTop = true, Enabled = false,
})
pvp.tagTxt = text(pvp.tag, "Lbl", "[GHIM]", 0, 0, 72, 20, 11, coral)
pvp.tagTxt.Font = Enum.Font.GothamBold
pvp.tagTxt.TextXAlignment = Enum.TextXAlignment.Center
pvp.tagTxt.TextStrokeTransparency = 0.25
pvp.mouse = player:GetMouse()
pvp.state.mouse = pvp.mouse
env.PvpMouseV3 = pvp.mouse
pvp.aimPos = function(p)
    return p.Position
end
pvp.hookOk = type(hookmetamethod) == "function" and type(getnamecallmethod) == "function"
pvp.installHook = function()
    if not pvp.hookOk then return end
    local isCaller = type(checkcaller) == "function" and checkcaller or function() return false end
    local inIdx = false
    local function patchVec(av, ap, dir, myPos, camPos, allowDir, vecN)
        local am = av.Magnitude
        if allowDir and am > 0.5 and math.abs(am - 1) < 0.05 then return dir, true end
        if am > 2 then
            if vecN >= 2 and ((myPos and (av - myPos).Magnitude < 2.5) or (camPos and (av - camPos).Magnitude < 2.5)) then
                return av, false
            end
            return ap, true
        end
        return av, false
    end
    local function patchRemoteArgs(args, argc, ap, dir, myPos, camPos, allowDir, vecN)
        local changed = false
        for i = 1, argc do
            local av = args[i]
            local tv = typeof(av)
            if tv == "Vector3" then
                local nv, chg = patchVec(av, ap, dir, myPos, camPos, allowDir, vecN)
                if chg then args[i] = nv; changed = true end
            elseif tv == "CFrame" then
                if vecN <= 1 or not ((myPos and (av.Position - myPos).Magnitude < 2.5) or (camPos and (av.Position - camPos).Magnitude < 2.5)) then
                    args[i] = CFrame.new(ap, ap + dir)
                    changed = true
                end
            elseif tv == "table" then
                local nt, tc = nil, false
                for tk, tv2 in pairs(av) do
                    local t2 = typeof(tv2)
                    if t2 == "Vector3" then
                        local nv, chg = patchVec(tv2, ap, dir, myPos, camPos, allowDir, 2)
                        if chg then
                            if not nt then nt = {}; for k0, v0 in pairs(av) do nt[k0] = v0 end end
                            nt[tk] = nv; tc = true
                        end
                    elseif t2 == "CFrame" then
                        if not ((myPos and (tv2.Position - myPos).Magnitude < 2.5) or (camPos and (tv2.Position - camPos).Magnitude < 2.5)) then
                            if not nt then nt = {}; for k0, v0 in pairs(av) do nt[k0] = v0 end end
                            nt[tk] = CFrame.new(ap, ap + dir); tc = true
                        end
                    end
                end
                if tc and nt then args[i] = nt; changed = true end
            end
        end
        return changed
    end
    local function fmtArg(v)
        local t = typeof(v)
        if t == "string" then return '"' .. v:sub(1, 14) .. '"' end
        if t == "Vector3" then return string.format("V3(%.0f)", v.Magnitude) end
        if t == "CFrame" then return "CF" end
        if t == "table" then return "Tbl" end
        return t:sub(1, 4)
    end
    local spySkip = {
        GetProfileBackgroundList = 1, DelayedRequestFunction = 1, OnGeppoAttempt = 1,
        GetSetting = 1, OnAnalyticsUpdate = 1, ["RE/InputTelemetry"] = 1,
        Location = 1, EquipEvent = 1, GetIsComingSoon = 1, ClientLoDPosition = 1,
    }
    local function pushSpy(n, p1n, args, argc, chg)
        if spySkip[n] or (n == "CommE" and args[1] == "Dodge") then return end
        local parts = {}
        for i = 1, math.min(argc, 4) do parts[#parts + 1] = fmtArg(args[i]) end
        local lbl = (n ~= "" and n or (p1n .. ".Anon"))
        local line = string.format("%s(%s)%s", lbl:sub(1, 20), table.concat(parts, ","), chg and "*" or "")
        pvp.lastCall = line
        if #pvp.spy >= 20 then table.remove(pvp.spy, 1) end
        pvp.spy[#pvp.spy + 1] = "PVP_SPY " .. line
    end
    env.PvpIdxV3 = function(self, k, oldIdx)
        if inIdx then return oldIdx(self, k) end
        local ns = env.NetSpyV1
        if ns and ns.on and ns.idx and ns.hm and ns.hm[k] and typeof(self) == "Instance" then
            local co = coroutine.running()
            if not ns.active[co] then
                inIdx = true
                local okCn, cn = pcall(oldIdx, self, "ClassName")
                local okFn, fn = pcall(oldIdx, self, k)
                inIdx = false
                if okCn and (cn == "DataModel" or cn == "HttpService") and okFn and type(fn) == "function" then
                    return ns.idx(k, fn)
                end
            end
        end
        if k == "Value" then
            local st = env.PvpLockV3
            if st and st.alive and st.on and st.mpVal and self == st.mpVal then
                local p = st.part
                if p and p.Parent and not isCaller() then return pvp.aimPos(p) end
            end
        elseif k == "Hit" or k == "Target" or k == "UnitRay" or k == "Origin" then
            local st = env.PvpLockV3
            if st and st.alive and st.on then
                local p = st.part
                if p and p.Parent and not isCaller() and typeof(self) == "Instance" then
                    inIdx = true
                    local okCn, cn = pcall(oldIdx, self, "ClassName")
                    inIdx = false
                    if okCn and (cn == "PlayerMouse" or cn == "Mouse" or self == st.mouse) then
                        local ap = pvp.aimPos(p)
                        local cam = st.cam or workspace.CurrentCamera
                        local myPos = st.myPos
                        if k == "Target" then return p end
                        if k == "UnitRay" then
                            local o = cam and cam.CFrame.Position or myPos or ap
                            local d = ap - o
                            return Ray.new(o, d.Magnitude > 0.05 and d.Unit or Vector3.new(0, 0, -1))
                        end
                        if k == "Origin" then
                            local o = cam and cam.CFrame.Position or myPos or ap
                            return CFrame.new(o, ap)
                        end
                        local dir = myPos and (ap - myPos)
                        dir = (dir and dir.Magnitude > 0.05) and dir.Unit or Vector3.new(0, 0, -1)
                        return CFrame.new(ap, ap + dir)
                    end
                end
            end
        end
        return oldIdx(self, k)
    end
    env.PvpNcV3 = function(self, oldNc, ...)
        local ns = env.NetSpyV1
        if ns and ns.on and ns.nc then
            local ok, r = ns.nc(self, oldNc, ...)
            if ok then
                if not r[1] then error(r[2], 0) end
                return table.unpack(r, 2, r.n)
            end
        end
        local st = env.PvpLockV3
        if not st or not st.alive or not st.on then return oldNc(self, ...) end
        local p = st.part
        if not p or not p.Parent or isCaller() then return oldNc(self, ...) end
        local m = getnamecallmethod()
        if m == "ViewportPointToRay" or m == "ScreenPointToRay" then
            if st.cam and self == st.cam then
                local o = st.cam.CFrame.Position
                local ap = pvp.aimPos(p)
                local d = ap - o
                return Ray.new(o, d.Magnitude > 0.05 and d.Unit or Vector3.new(0, 0, -1))
            end
            return oldNc(self, ...)
        end
        if m ~= "FireServer" and m ~= "InvokeServer" then return oldNc(self, ...) end
        if typeof(self) == "Instance" then
            local cn = self.ClassName
            if cn == "RemoteEvent" or cn == "RemoteFunction" then
                local n = self.Name
                if n ~= "CommF_" and n ~= "__ServerBrowser" and n ~= "RE/RegisterHit" and n ~= "RE/RegisterAttack" and not spySkip[n] then
                    local ch = st.char
                    local p1 = self.Parent
                    local p2 = p1 and p1.Parent
                    local p3 = p2 and p2.Parent
                    local p4 = p3 and p3.Parent
                    local isTool = ch and (p1 == ch or p2 == ch or p3 == ch or p4 == ch)
                    local argc = select("#", ...)
                    local args = {...}
                    local a1 = type(args[1]) == "string" and args[1]:lower() or ""
                    local skillKeys = {z=1, x=1, c=1, v=1, f=1, tap=1, skill=1, click=1, shoot=1, slash=1}
                    local isCommSkill = (n == "CommE") and skillKeys[a1] == 1
                    local isNet = p1 and p1.Name == "Net" and (n:find("Skill", 1, true)
                        or n:find("Shoot", 1, true) or n:find("Fire", 1, true)
                        or n:find("Aim", 1, true) or n:find("Cast", 1, true))
                    if isTool or isCommSkill or isNet then
                        local okP, changed = pcall(function()
                            local myPos = (st.root and st.root.Parent) and st.root.Position or st.myPos
                            local camPos = st.cam and st.cam.CFrame.Position or nil
                            local ap = pvp.aimPos(p)
                            local dir = myPos and (ap - myPos)
                            dir = (dir and dir.Magnitude > 0.05) and dir.Unit or Vector3.new(0, 0, -1)
                            local vecN = 0
                            for i = 1, argc do
                                local t = typeof(args[i])
                                if t == "Vector3" or t == "CFrame" then vecN = vecN + 1 end
                            end
                            return patchRemoteArgs(args, argc, ap, dir, myPos, camPos, isTool, vecN)
                        end)
                        pcall(pushSpy, n, p1 and p1.Name or "?", args, argc, okP and changed)
                        if okP and changed then
                            st.castUntil = time() + 0.25
                            return oldNc(self, table.unpack(args, 1, argc))
                        end
                    elseif not n:match("Anim") and not n:match("Sound") and not n:match("Move") then
                        pcall(pushSpy, n, p1 and p1.Name or "?", args, argc, false)
                    end
                end
            end
        end
        return oldNc(self, ...)
    end
    if env.PvpHookV3 then return end
    env.PvpHookV3 = true
    local wrap = type(newcclosure) == "function" and newcclosure or function(f) return f end
    local oldIdx, oldNc
    local okI, rI = pcall(hookmetamethod, game, "__index", wrap(function(self, k)
        local fn = env.PvpIdxV3
        if fn then return fn(self, k, oldIdx) end
        return oldIdx(self, k)
    end))
    if okI and type(rI) == "function" then
        oldIdx = rI
        env.PvpIdxDiag = "HMM"
    else
        env.PvpIdxDiag = "ERR:" .. tostring(rI)
        pcall(function()
            local mt = type(getrawmetatable) == "function" and getrawmetatable(game)
            if mt and type(mt.__index) == "function" then
                if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
                oldIdx = mt.__index
                mt.__index = wrap(function(self, k)
                    local fn = env.PvpIdxV3
                    if fn then return fn(self, k, oldIdx) end
                    return oldIdx(self, k)
                end)
                env.PvpIdxDiag = "RMT"
            end
        end)
    end
    local okN, rN = pcall(hookmetamethod, game, "__namecall", wrap(function(self, ...)
        local fn = env.PvpNcV3
        if fn then return fn(self, oldNc, ...) end
        return oldNc(self, ...)
    end))
    if okN and type(rN) == "function" then
        oldNc = rN
        env.PvpNcDiag = "HMM"
    else
        env.PvpNcDiag = "ERR:" .. tostring(rN)
        pcall(function()
            local mt = type(getrawmetatable) == "function" and getrawmetatable(game)
            if mt and type(mt.__namecall) == "function" then
                if type(setreadonly) == "function" then pcall(setreadonly, mt, false) end
                oldNc = mt.__namecall
                mt.__namecall = wrap(function(self, ...)
                    local fn = env.PvpNcV3
                    if fn then return fn(self, oldNc, ...) end
                    return oldNc(self, ...)
                end)
                env.PvpNcDiag = "RMT"
            end
        end)
    end
end
(function()
    if not env.NetSpyRaw then
        env.NetSpyRaw = {w = writefile, a = appendfile}
    end
    local rw, ra = env.NetSpyRaw.w, env.NetSpyRaw.a
    local pfx = "netspy_"
    if type(rw) == "function" then
        if type(makefolder) == "function" then pcall(makefolder, "netspy") end
        if type(isfolder) == "function" then
            local ok, ex = pcall(isfolder, "netspy")
            if ok and ex then pfx = "netspy/" end
        end
    end
    local ns = {
        on = Settings.netSpy,
        active = setmetatable({}, {__mode = "k"}),
        logs = {},
        items = {},
        seenL = {},
        nReq = 0,
        nLoad = 0,
        totB = 0,
        seq = 0,
        memB = 0,
        partI = 0,
        partCache = nil,
        pack = function(...) return {n = select("#", ...), ...} end,
    }
    env.NetSpyV1 = ns
    local function ser(v, d)
        local t = type(v)
        if t ~= "table" then return tostring(v) end
        if (d or 0) > 2 then return "{...}" end
        local o, n = {}, 0
        for k, val in pairs(v) do
            n = n + 1
            if n > 40 then o[#o + 1] = "..."; break end
            o[#o + 1] = tostring(k) .. "=" .. ser(val, (d or 0) + 1)
        end
        return "{" .. table.concat(o, ", ") .. "}"
    end
    local function nowStr()
        local ok, s = pcall(os.date, "%H:%M:%S")
        return ok and type(s) == "string" and s or tostring(math.floor(time()))
    end
    local function emit(tag, kind, meta, body)
        ns.seq = ns.seq + 1
        local b = body or ""
        local ts = nowStr()
        local fn = string.format("%s%03d_%s.%s", pfx, ns.seq, kind, kind == "load" and "lua" or "txt")
        local hdr = string.format("=== #%03d %s %s ===\n%s", ns.seq, ts, tag, meta)
        local full = b ~= "" and (hdr .. "\nBODY:\n" .. b) or hdr
        if type(rw) == "function" then
            local ok = pcall(rw, fn, full)
            if not ok and pfx == "netspy/" then
                pfx = "netspy_"
                fn = string.format("%s%03d_%s.%s", pfx, ns.seq, kind, kind == "load" and "lua" or "txt")
                pcall(rw, fn, full)
            end
        end
        if kind == "load" then ns.nLoad = ns.nLoad + 1 else ns.nReq = ns.nReq + 1 end
        ns.totB = ns.totB + #b
        ns.partCache = nil
        ns.partI = 0
        local line = string.format("[#%03d %s] %s | %dB -> %s", ns.seq, ts, tag, #b, fn)
        ns.logs[#ns.logs + 1] = line
        if type(rw) == "function" then
            if ns.seq == 1 or type(ra) ~= "function" then
                pcall(rw, pfx .. "log.txt", table.concat(ns.logs, "\n") .. "\n")
            else
                pcall(ra, pfx .. "log.txt", line .. "\n")
            end
        end
        if ns.memB < 8388608 then
            ns.memB = ns.memB + #full
            ns.items[#ns.items + 1] = {seq = ns.seq, kind = kind, line = line, fn = fn, full = full, body = b}
        else
            ns.items[#ns.items + 1] = {seq = ns.seq, kind = kind, line = line, fn = fn, full = line .. " [ONLY ON DISK: " .. fn .. "]", body = ""}
        end
    end
    local function fmtReqRes(tag, opts, r, fn)
        local u = type(opts) == "table" and tostring(opts.Url or opts.url or "") or tostring(opts or "")
        local m = type(opts) == "table" and tostring(opts.Method or opts.method or "GET"):upper() or "GET"
        local hObj = type(opts) == "table" and (opts.Headers or opts.headers) or nil
        local rh = hObj and ser(hObj) or ""
        local bObj = type(opts) == "table" and (opts.Body or opts.body) or nil
        local rb = bObj and tostring(bObj) or ""
        local meta = "URL: " .. u .. "\nMETHOD: " .. m
        if rh ~= "" then meta = meta .. "\nREQ_HEADERS: " .. rh end
        if rb ~= "" then meta = meta .. "\nREQ_BODY: " .. rb end
        if not r[1] then
            pcall(emit, m .. " " .. u .. " [ERR]", fn or "req", meta, "ERR: " .. tostring(r[2]))
            return
        end
        local res = r[2]
        if type(res) == "table" then
            local sc = tostring(res.StatusCode or res.status_code or "?")
            local shObj = res.Headers or res.headers
            local sh = shObj and ser(shObj) or ""
            local bd = tostring(res.Body or res.body or "")
            meta = meta .. "\nSTATUS: " .. sc .. (sh ~= "" and ("\nRES_HEADERS: " .. sh) or "")
            pcall(emit, m .. " " .. u .. " [" .. sc .. "]", fn or "req", meta, bd)
        else
            pcall(emit, tag .. " " .. u, fn or "http", meta, tostring(res or ""))
        end
    end
    local hm = {HttpGet = "GET", HttpGetAsync = "GET", HttpPost = "POST", HttpPostAsync = "POST", GetAsync = "GET", PostAsync = "POST", RequestAsync = "REQ", httpget = "GET", httpgetasync = "GET", httppost = "POST", httppostasync = "POST", getasync = "GET", postasync = "POST", requestasync = "REQ"}
    ns.hm = hm
    ns.diag = {}
    ns.diagStr = function()
        local o = {
            "idx=" .. tostring(env.PvpIdxDiag or "off"),
            "nc=" .. tostring(env.PvpNcDiag or "off"),
        }
        for k, v in pairs(ns.diag) do o[#o + 1] = k .. "=" .. tostring(v) end
        table.sort(o)
        return table.concat(o, " ")
    end
    local idxWrap = setmetatable({}, {__mode = "k"})
    ns.idx = function(m, fn)
        local w = idxWrap[fn]
        if w then return w end
        local k = hm[m]
        w = function(selfObj, ...)
            local co = coroutine.running()
            if not ns.on or ns.active[co] then return fn(selfObj, ...) end
            local a = ns.pack(...)
            ns.active[co] = true
            local r = ns.pack(pcall(fn, selfObj, ...))
            ns.active[co] = nil
            if k == "REQ" then
                fmtReqRes("idx." .. m, a[1], r, "req")
            else
                fmtReqRes("idx." .. m, {Url = tostring(a[1] or ""), Method = k, Body = k == "POST" and tostring(a[2] or "") or nil}, r, "http")
            end
            if not r[1] then error(r[2], 0) end
            return table.unpack(r, 2, r.n)
        end
        idxWrap[fn] = w
        return w
    end
    ns.nc = function(self, oldNc, ...)
        local m = getnamecallmethod()
        local k = hm[m]
        if not k then return false end
        if typeof(self) ~= "Instance" then return false end
        local okCn, cn = pcall(function() return self.ClassName end)
        if not okCn or (cn ~= "DataModel" and cn ~= "HttpService") then return false end
        local co = coroutine.running()
        if ns.active[co] then return false end
        local a = ns.pack(...)
        ns.active[co] = true
        local r = ns.pack(pcall(oldNc, self, ...))
        ns.active[co] = nil
        if k == "REQ" then
            fmtReqRes(m, a[1], r, "req")
        else
            fmtReqRes(m, {Url = tostring(a[1] or ""), Method = k, Body = k == "POST" and tostring(a[2] or "") or nil}, r, "http")
        end
        return true, r
    end
    env.NetCbV1 = {
        req = function(tag, old, opts, ...)
            local co = coroutine.running()
            if not ns.on or ns.active[co] then return old(opts, ...) end
            local reqTbl = typeof(opts) == "Instance" and select(1, ...) or opts
            ns.active[co] = true
            local r = ns.pack(pcall(old, opts, ...))
            ns.active[co] = nil
            fmtReqRes(tag, reqTbl, r, "req")
            if not r[1] then error(r[2], 0) end
            return table.unpack(r, 2, r.n)
        end,
        gameHttp = function(tag, old, selfObj, ...)
            local co = coroutine.running()
            if not ns.on or ns.active[co] then return old(selfObj, ...) end
            local a = ns.pack(...)
            local isP = tag:find("Post", 1, true) ~= nil
            ns.active[co] = true
            local r = ns.pack(pcall(old, selfObj, ...))
            ns.active[co] = nil
            fmtReqRes(tag, {Url = tostring(a[1] or ""), Method = isP and "POST" or "GET", Body = isP and tostring(a[2] or "") or nil}, r, "http")
            if not r[1] then error(r[2], 0) end
            return table.unpack(r, 2, r.n)
        end,
        load = function(tag, old, ch, cn, ...)
            local co = coroutine.running()
            local r = ns.pack(pcall(old, ch, cn, ...))
            if ns.on and not ns.active[co] and type(ch) == "string" and #ch >= 16 then
                local sig = tostring(#ch) .. ":" .. ch:sub(1, 24) .. ":" .. ch:sub(-24)
                if not ns.seenL[sig] then
                    ns.seenL[sig] = true
                    local err = not r[1] and tostring(r[2]) or (type(r[2]) ~= "function" and tostring(r[3] or "compile_err") or "")
                    pcall(emit, tag .. (cn and (" @" .. tostring(cn)) or "") .. (err ~= "" and (" [ERR:" .. err .. "]") or ""), "load", "CHUNK: " .. tostring(cn or "?") .. "\nLEN: " .. tostring(#ch), ch)
                end
            end
            if not r[1] then error(r[2], 0) end
            return table.unpack(r, 2, r.n)
        end,
        ws = function(tag, old, u, ...)
            local co = coroutine.running()
            if not ns.on or ns.active[co] then return old(u, ...) end
            ns.active[co] = true
            local r = ns.pack(pcall(old, u, ...))
            ns.active[co] = nil
            local us = tostring(u or "")
            if not r[1] then
                pcall(emit, "WS_ERR " .. us, "ws", "URL: " .. us, tostring(r[2]))
                error(r[2], 0)
            end
            pcall(emit, "WS_OPEN " .. us, "ws", "URL: " .. us, "")
            local w = r[2]
            if w then
                pcall(function()
                    w.OnMessage:Connect(function(msg)
                        if ns.on then pcall(emit, "WS_RECV " .. us, "ws", "URL: " .. us .. "\nDIR: RECV", tostring(msg)) end
                    end)
                end)
                if ns.hookOnce then pcall(function() ns.hookOnce("wsSend", w.Send, "wsSend", w, "Send") end) end
            end
            return table.unpack(r, 2, r.n)
        end,
        wsSend = function(tag, old, s, msg, ...)
            if ns.on then pcall(emit, "WS_SEND", "ws", "DIR: SEND", tostring(msg)) end
            return old(s, msg, ...)
        end,
        file = function(tag, old, path, data, ...)
            local co = coroutine.running()
            local ps = tostring(path or "")
            if ns.on and not ns.active[co] and not ps:match("^radar_") and not ps:match("^netspy") then
                pcall(emit, tag .. " " .. ps, "file", "PATH: " .. ps, tostring(data or ""))
            end
            return old(path, data, ...)
        end,
    }
    env.NetHooksV1 = env.NetHooksV1 or {}
    local installed = env.NetHooksV1
    local genv = type(getgenv) == "function" and getgenv() or nil
    local hf = hookfunction or hookfunc or replaceclosure or detour_function
    local wr = type(newcclosure) == "function" and newcclosure or nil
    local function hookOnce(tag, fn, kind, gTbl, gKey, onOld)
        if type(fn) ~= "function" and gTbl and gKey and type(gTbl[gKey]) == "function" then
            fn = gTbl[gKey]
        end
        if type(fn) ~= "function" then
            ns.diag[tag] = "nil"
            return
        end
        if installed[fn] then
            ns.diag[tag] = installed[fn]
            return
        end
        local old, mode, errMsg
        if type(hf) == "function" then
            if wr then
                local ok1, r1 = pcall(hf, fn, wr(function(...)
                    local cb = env.NetCbV1
                    if cb and cb[kind] then return cb[kind](tag, old, ...) end
                    return old(...)
                end))
                if ok1 and type(r1) == "function" then
                    old, mode = r1, "C"
                else
                    errMsg = tostring(r1)
                end
            end
            if not old then
                local ok2, r2 = pcall(hf, fn, function(...)
                    local cb = env.NetCbV1
                    if cb and cb[kind] then return cb[kind](tag, old, ...) end
                    return old(...)
                end)
                if ok2 and type(r2) == "function" then
                    old, mode = r2, "L"
                elseif not errMsg then
                    errMsg = tostring(r2)
                end
            end
        end
        if old then
            installed[fn] = mode
            ns.diag[tag] = mode
            if onOld then onOld(old) end
        elseif gTbl and gKey then
            local orig = fn
            local rep = function(...)
                local cb = env.NetCbV1
                if cb and cb[kind] then return cb[kind](tag, orig, ...) end
                return orig(...)
            end
            local wRep = rep
            if wr then
                local okW, rW = pcall(wr, rep)
                if okW and type(rW) == "function" then wRep = rW end
            end
            local okG = pcall(function() gTbl[gKey] = wRep end)
            if okG then
                installed[wRep] = "G"
                ns.diag[tag] = "G"
                if onOld then onOld(orig) end
            else
                ns.diag[tag] = "E:" .. tostring(errMsg or "no_hf"):sub(1, 24)
            end
        else
            ns.diag[tag] = "E:" .. tostring(errMsg or "no_hf"):sub(1, 24)
        end
    end
    ns.hookOnce = hookOnce
    ns.install = function()
        hookOnce("req", request, "req", genv, "request")
        hookOnce("hreq", http_request, "req", genv, "http_request")
        hookOnce("sreq", syn and syn.request, "req", syn, "request")
        hookOnce("htreq", http and http.request, "req", http, "request")
        hookOnce("htget", http and http.get, "gameHttp", http, "get")
        hookOnce("htpost", http and http.post, "gameHttp", http, "post")
        hookOnce("flreq", fluxus and fluxus.request, "req", fluxus, "request")
        hookOnce("HttpGet", HttpGet, "gameHttp", genv, "HttpGet")
        hookOnce("HttpPost", HttpPost, "gameHttp", genv, "HttpPost")
        pcall(function() hookOnce("HReqA", Http.RequestAsync, "req") end)
        pcall(function() hookOnce("gHG", game.HttpGet, "gameHttp") end)
        pcall(function() hookOnce("gHGA", game.HttpGetAsync, "gameHttp") end)
        pcall(function() hookOnce("gHP", game.HttpPost, "gameHttp") end)
        hookOnce("ls", loadstring, "load", genv, "loadstring")
        if load ~= loadstring then hookOnce("ld", load, "load", genv, "load") end
        hookOnce("ws", WebSocket and WebSocket.connect, "ws", WebSocket, "connect")
        hookOnce("sws", syn and syn.websocket and syn.websocket.connect, "ws", syn and syn.websocket, "connect")
        hookOnce("wf", writefile, "file", genv, "writefile", function(o) rw = o; env.NetSpyRaw.w = o end)
        hookOnce("af", appendfile, "file", genv, "appendfile", function(o) ra = o; env.NetSpyRaw.a = o end)
    end
    local netBtn, paintNet = toggle(pageInfo, "NetSpy", "Bắt Req", 0, 56, 194)
    local partBtn = text(pageInfo, "NetPart", "Copy Phần (0)", 202, 56, 194, 44, 13, light, true)
    partBtn.Font, partBtn.TextXAlignment = Enum.Font.GothamBold, Enum.TextXAlignment.Center
    local function drawNet()
        paintNet(Settings.netSpy)
        if ns.seq == 0 then
            partBtn.Text = "Copy Phần (0)"
        else
            local est = ns.partCache and #ns.partCache or (ns.totB + #ns.logs * 90)
            partBtn.Text = string.format("Copy Phần (%d/%d)", ns.partI, math.max(1, math.ceil(est / 85000)))
        end
    end
    drawNet()
    if Settings.netSpy then ns.install() end
    bind(netBtn.Activated, function()
        Settings.netSpy = not Settings.netSpy
        ns.on = Settings.netSpy
        if Settings.netSpy then
            pvp.installHook()
            ns.install()
        end
        drawNet()
        saveCfg()
        setNotice(Settings.netSpy and "Đã BẬT Bắt Req (HTTP + Loadstring)" or "Đã TẮT Bắt Req", Settings.netSpy and mint or muted, 3)
    end)
    bind(partBtn.Activated, function()
        if #ns.items == 0 then
            setNotice("Chưa bắt được req/script nào", amber, 3)
            return
        end
        if not ns.partCache then
            local parts, seenB = {table.concat(ns.logs, "\n")}, {}
            for _, it in ipairs(ns.items) do
                if it.kind == "load" and #it.body > 0 and seenB[it.body] then
                    parts[#parts + 1] = string.format("=== #%03d [TRÙNG BODY VỚI #%03d] ===", it.seq, seenB[it.body])
                else
                    if #it.body > 0 and not seenB[it.body] then seenB[it.body] = it.seq end
                    parts[#parts + 1] = it.full
                end
            end
            ns.partCache = table.concat(parts, "\n\n")
            ns.partI = 0
        end
        local chSz = 85000
        local tot = math.max(1, math.ceil(#ns.partCache / chSz))
        ns.partI = (ns.partI % tot) + 1
        local s = (ns.partI - 1) * chSz + 1
        local chunk = ns.partCache:sub(s, s + chSz - 1)
        local cp = setclipboard or toclipboard or (Clipboard and Clipboard.set)
        if type(cp) == "function" then pcall(cp, chunk) end
        partBtn.Text = string.format("Copy Phần (%d/%d)", ns.partI, tot)
        setNotice(string.format("Copy Phần %d/%d (%d KB)", ns.partI, tot, math.floor(#chunk / 1024 + 0.5)), mint, 4)
    end)
    ns.refreshBtn = function()
        if ns.seq > 0 and ns.partI == 0 then
            partBtn.Text = string.format("Copy Phần (0/%d)", math.max(1, math.ceil((ns.totB + #ns.logs * 90) / 85000)))
        end
    end
end)()
if Settings.pvpAim or Settings.netSpy then pvp.installHook() end
bind(pvp.aimBtn.Activated, function()
    Settings.pvpAim = not Settings.pvpAim
    if Settings.pvpAim then pvp.installHook() end
    pvp.state.on = Settings.pvpAim
    if not Settings.pvpAim then
        pvp.state.part = nil
        pvp.tag.Adornee = nil
        pvp.tag.Enabled = false
        local h, r = actor()
        if h then pcall(function() h.PlatformStand = false end) end
        if r then pcall(function() r.Anchored = false end) end
    end
    pvp.draw()
    saveCfg()
    setNotice(Settings.pvpAim and "Đã bật Ghim kẻ địch" or "Đã tắt Ghim kẻ địch", Settings.pvpAim and mint or muted, 3)
end)
bind(pvp.rngBtn.Activated, function()
    Settings.pvpRange = Settings.pvpRange <= 200 and 1000 or (Settings.pvpRange - 200)
    pvp.draw()
    saveCfg()
    setNotice("Tầm ghim: <= " .. tostring(Settings.pvpRange) .. " m", mint, 3)
end)
bind(pvp.camBtn.Activated, function()
    Settings.pvpCam = (Settings.pvpCam + 1) % 3
    pvp.draw()
    saveCfg()
    setNotice("Khóa tâm: " .. camNames[Settings.pvpCam], Settings.pvpCam > 0 and mint or muted, 3)
end)
local function syncTool(ch)
    local tl = ch and ch:FindFirstChildOfClass("Tool")
    local mpv = tl and tl:FindFirstChild("MousePos")
    local hv = tl and tl:FindFirstChild("Holding")
    pvp.state.mpVal = (mpv and mpv:IsA("Vector3Value")) and mpv or nil
    pvp.state.holdVal = (hv and hv:IsA("BoolValue")) and hv or nil
    if pvp.state.mpVal and pvp.state.part and pvp.state.part.Parent then
        pcall(function() pvp.state.mpVal.Value = pvp.aimPos(pvp.state.part) end)
    end
end
local pvpToolConn
local function watchCharTools(ch)
    if pvpToolConn then pvpToolConn:Disconnect() pvpToolConn = nil end
    if ch then
        syncTool(ch)
        pvpToolConn = ch.ChildAdded:Connect(function(obj)
            if alive and obj:IsA("Tool") then syncTool(ch) end
        end)
    end
end
if player.Character then watchCharTools(player.Character) end
bind(player.CharacterAdded, watchCharTools)
pvp.nextUi = 0
pcall(function() Run:UnbindFromRenderStep("__RdrAim") end)
Run:BindToRenderStep("__RdrAim", Enum.RenderPriority.Input.Value + 1, function()
    if not alive then return end
    local now = time()
    pvp.state.on = Settings.pvpAim
    if not Settings.pvpAim then
        if pvp.state.part then
            pvp.state.part = nil
            pvp.state.mpVal = nil
            pvp.state.holdVal = nil
            pvp.tag.Adornee = nil
            pvp.tag.Enabled = false
        end
        if now >= pvp.nextUi then
            pvp.nextUi = now + 0.15
            pvp.card.Text = string.format("Ghim: TẮT\nHook: %s\nChiêu dùng bừa sẽ tự khóa kẻ địch gần nhất.", pvp.hookOk and "OK" or "Thiếu hookmetamethod")
            pvp.card.TextColor3 = muted
        end
        return
    end
    local _, root = actor()
    pvp.state.char = player.Character
    pvp.state.root = root
    pvp.state.myPos = root and root.Position or nil
    pvp.state.cam = workspace.CurrentCamera
    local bestP, bestPlr, bestD = nil, nil, Settings.pvpRange
    local myTeam = player.Team and player.Team.Name or ""
    local myCrew = player:GetAttribute("Crew")
    local mainGui = playerGui:FindFirstChild("Main")
    local alliesCont = mainGui and mainGui:FindFirstChild("Allies")
    alliesCont = alliesCont and alliesCont:FindFirstChild("Container")
    if root then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player then
                local ch = plr.Character
                local hm = ch and ch:FindFirstChildOfClass("Humanoid")
                local rt = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("Head"))
                if hm and hm.Health > 0 and rt then
                    local tm = plr.Team and plr.Team.Name or ""
                    local sameMarine = (myTeam == "Marines" and tm == "Marines")
                    local sameCrew = (type(myCrew) == "string" and myCrew ~= "" and plr:GetAttribute("Crew") == myCrew)
                    local inAllyUi = (alliesCont and alliesCont:FindFirstChild(plr.Name) ~= nil)
                    local isAlly = sameMarine or sameCrew or inAllyUi
                    local safe = (plr:GetAttribute("InSafeZone") == true) or (ch:GetAttribute("InSafeZone") == true)
                    local noPvp = (plr:GetAttribute("PvpDisabled") == true) or (ch:GetAttribute("PvpDisabled") == true)
                    if not isAlly and not safe and not noPvp then
                        local d = (rt.Position - root.Position).Magnitude
                        if d < bestD then bestD, bestP, bestPlr = d, rt, plr end
                    end
                end
            end
        end
    end
    pvp.state.part = bestP
    syncTool(pvp.state.char)
    if bestP and bestPlr then
        if pvp.tag.Adornee ~= bestP then pvp.tag.Adornee = bestP end
        if not pvp.tag.Enabled then pvp.tag.Enabled = true end
        if now >= pvp.nextUi then
            pvp.nextUi = now + 0.12
            local hm = bestPlr.Character:FindFirstChildOfClass("Humanoid")
            pvp.card.Text = string.format("Đang ghim: %s (%dm)\nHP: %d/%d • Cam: %s\n%s",
                bestPlr.Name, math.floor(bestD + 0.5), hm and math.floor(hm.Health) or 0, hm and math.floor(hm.MaxHealth) or 0,
                camNames[Settings.pvpCam], pvp.lastCall ~= "" and pvp.lastCall or ("Hook: " .. (pvp.hookOk and "OK" or "Thiếu")))
            pvp.card.TextColor3 = mint
        end
    else
        if pvp.tag.Enabled then pvp.tag.Enabled = false; pvp.tag.Adornee = nil end
        if now >= pvp.nextUi then
            pvp.nextUi = now + 0.12
            pvp.card.Text = string.format("Ghim: BẬT (chưa thấy địch <= %dm)\nHook: %s", Settings.pvpRange, pvp.hookOk and "OK" or "Thiếu")
            pvp.card.TextColor3 = amber
        end
    end
end)
pcall(function() Run:UnbindFromRenderStep("__RdrCam") end)
Run:BindToRenderStep("__RdrCam", Enum.RenderPriority.Camera.Value + 1, function()
    if not alive or not Settings.pvpAim or Settings.pvpCam == 0 then return end
    local p = pvp.state.part
    if not p or not p.Parent then return end
    if Settings.pvpCam == 1 then
        local h = pvp.state.holdVal
        if not ((h and h.Value) or (pvp.state.castUntil and time() < pvp.state.castUntil)) then return end
    end
    local cam = workspace.CurrentCamera
    if cam then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pvp.aimPos(p)) end
end)
bind(gui.Destroying, function()
    if pvpToolConn then pvpToolConn:Disconnect() pvpToolConn = nil end
    pcall(function() Run:UnbindFromRenderStep("__RdrAim") end)
    pcall(function() Run:UnbindFromRenderStep("__RdrCam") end)
    pvp.state.alive = false
    pvp.state.on = false
    pvp.state.part = nil
    pvp.tag.Adornee = nil
    pvp.tag.Enabled = false
end)
local function getNetAttack()
    local rs = game:GetService("ReplicatedStorage")
    local mods = rs:FindFirstChild("Modules")
    local net = mods and mods:FindFirstChild("Net")
    if not net then return nil, nil end
    return net:FindFirstChild("RE/RegisterAttack"), net:FindFirstChild("RE/RegisterHit")
end
local function collectTargets(root)
    local hits = {}
    local function scan(folder, isChar)
        if not folder then return end
        for _, m in ipairs(folder:GetChildren()) do
            if not isChar or m ~= player.Character then
                local h = m:FindFirstChildOfClass("Humanoid")
                local tp = m:FindFirstChild("Head") or m:FindFirstChild("HumanoidRootPart")
                if h and h.Health > 0 and tp and tp:IsA("BasePart") then
                    local d = (tp.Position - root.Position).Magnitude
                    if d <= (Settings.longRange and 65 or 20) then
                        hits[#hits + 1] = {m = m, p = tp, d = d}
                    end
                end
            end
        end
    end
    scan(workspace:FindFirstChild("Enemies"), false)
    if Settings.attackTarget == "All" then scan(workspace:FindFirstChild("Characters"), true) end
    table.sort(hits, function(a, b) return a.d < b.d end)
    return hits
end
local function bringNearbyMobs(root)
    local en = workspace:FindFirstChild("Enemies")
    if not en then return end
    if type(sethiddenproperty) == "function" then pcall(sethiddenproperty, player, "SimulationRadius", 1e9) end
    local bestM, bestP, bestD = nil, nil, (Settings.longRange and 65 or 20) + 180
    for _, m in ipairs(en:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local p = m:FindFirstChild("HumanoidRootPart")
        if h and h.Health > 0 and p then
            local d = (p.Position - root.Position).Magnitude
            if d < bestD then bestM, bestP, bestD = m, p, d end
        end
    end
    if not bestM then return end
    local targetCF = bestP.CFrame
    for _, m in ipairs(en:GetChildren()) do
        if m ~= bestM and m.Name == bestM.Name then
            local h = m:FindFirstChildOfClass("Humanoid")
            local p = m:FindFirstChild("HumanoidRootPart")
            if h and h.Health > 0 and p and not p.Anchored and (p.Position - targetCF.Position).Magnitude <= 250 then
                pcall(function()
                    p.CanCollide = false
                    p.AssemblyLinearVelocity = Vector3.zero
                    p.CFrame = targetCF
                end)
            end
        end
    end
end
local function equipWeapon(hum, char)
    local cur = char:FindFirstChildOfClass("Tool")
    if cur and not isFruitTool(cur) then return cur end
    local bp = player:FindFirstChild("Backpack")
    if not bp then return cur end
    local fallback
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and not isFruitTool(t) then
            local tip = tostring(t.ToolTip or ""):lower()
            if tip:find("melee") or tip:find("sword") or tip:find("fighting") then
                pcall(hum.EquipTool, hum, t)
                return t
            end
            fallback = fallback or t
        end
    end
    if fallback then pcall(hum.EquipTool, hum, fallback) end
    return char:FindFirstChildOfClass("Tool") or cur
end
local inRangeCount = 0
task.spawn(function()
    while alive and gui.Parent == playerGui do
        if Settings.fastAttack or Settings.killAura or Settings.bringMob then
            local hum, root = actor()
            if hum and root then
                if Settings.bringMob or Settings.killAura then bringNearbyMobs(root) end
                local hits = collectTargets(root)
                inRangeCount = #hits
                if (Settings.fastAttack or Settings.killAura) and #hits > 0 then
                    local char = player.Character
                    local tool = char and (Settings.killAura and equipWeapon(hum, char) or char:FindFirstChildOfClass("Tool"))
                    if tool then
                        local ra, rh = getNetAttack()
                        if ra and rh then
                            local list = {}
                            local cap = Settings.killAura and 8 or 6
                            for i = 1, math.min(cap, #hits) do
                                list[i] = {hits[i].m, hits[i].p}
                            end
                            pcall(ra.FireServer, ra, 0)
                            pcall(rh.FireServer, rh, hits[1].p, list)
                        else
                            pcall(tool.Activate, tool)
                        end
                    end
                end
            else
                inRangeCount = 0
            end
            task.wait(Settings.killAura and 0.06 or 0.08)
        else
            inRangeCount = 0
            task.wait(0.3)
        end
    end
end)
if Settings.autoMarine or Settings.autoHop then runAutoHunt() end
local nextClock = 0
while alive and gui.Parent == playerGui do
    if time() >= nextClock then
        updateUptime()
        local char = player.Character
        local tool = char and char:FindFirstChildOfClass("Tool")
        farmCard.Text = string.format("Vũ khí: %s • Tầm: %d st\nTrong tầm: %d",
            tool and tool.Name or "Chưa cầm", Settings.longRange and 65 or 20, inRangeCount)
        local ns = env.NetSpyV1
        if ns and ns.refreshBtn then ns.refreshBtn() end
        local d = ns and ns.diag or {}
        infoCard.Text = string.format("PlaceId: %s  •  Players: %d  •  Trái: %d\nNetSpy: %d req / %d load (%dKB)\nHook: nc=%s req=%s ls=%s gHG=%s",
            tostring(game.PlaceId), #Players:GetPlayers(), countFruits(),
            ns and ns.nReq or 0, ns and ns.nLoad or 0, ns and math.floor(ns.totB / 1024) or 0,
            tostring(env.PvpNcDiag or "?"), tostring(d.req or d.hreq or "?"), tostring(d.ls or "?"), tostring(d.gHG or "?"))
        nextClock = time() + 1
    end
    refresh()
    task.wait(0.5)
end
shutdown()