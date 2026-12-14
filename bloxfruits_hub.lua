--[[
=====================================================================
  BLOX FRUITS HUB  |  Lua automation script (local test build)
---------------------------------------------------------------------
  Chức năng:
    * Auto Farm        : tự tìm quái gần nhất, dịch chuyển tới và chém liên tục
    * Auto Quest       : tự nhận nhiệm vụ theo level nhân vật
    * Bring Mobs       : kéo toàn bộ quái trong bán kính về sát người chơi
    * ESP              : highlight quái / rương / trái ác quỷ
    * Chest Farm       : tự teleport tới từng rương để nhặt
    * Fruit Sniper     : phát hiện trái ác quỷ đang spawn và teleport tới
    * Auto Stats       : tự cộng điểm vào chỉ số đã chọn
    * Speed / Jump     : chỉnh tốc chạy và lực nhảy
    * GUI              : menu bật/tắt, kéo được, phím RightControl ẩn/hiện

  Cách dùng (executor):
    1. Vào game Blox Fruits
    2. Dán toàn bộ file này vào executor -> Execute
    3. Menu hiện góc trái trên, bấm để bật/tắt từng mục

  Ghi chú kỹ thuật:
    * Mọi thao tác nguy hiểm đều nằm trong pcall() để script không chết
      khi game update đổi tên Remote hay xoá folder.
    * Tên Remote/Quest có thể lệch giữa các bản game -> xem CONFIG để sửa.
    * Toạ độ waypoint là số tham khảo, chỉnh lại theo server bạn chơi.
=====================================================================
]]

local function svc(name)
    local ok, service = pcall(function()
        return game:GetService(name)
    end)
    if ok then
        return service
    end
    return nil
end

local Players = svc("Players")
local ReplicatedStorage = svc("ReplicatedStorage")
local UserInputService = svc("UserInputService")
local RunService = svc("RunService")
local Workspace = workspace or svc("Workspace")

local LocalPlayer = Players and Players.LocalPlayer or nil

--=============================================================
-- 1. CONFIG
--=============================================================
local CONFIG = {
    loopDelay = 0.1,          -- nhịp vòng lặp farm (giây)
    farm = {
        enabled = false,
        autoQuest = false,
        bringMobs = false,
        attackSpeed = 0.12,   -- khoảng cách giữa 2 lần chém
        maxDistance = 800,    -- xa hơn mức này sẽ teleport thẳng tới quái
        questTimeout = 6,     -- giây tối thiểu giữa 2 lần nhận nhiệm vụ
    },
    player = {
        speedEnabled = false,
        walkSpeed = 60,
        jumpEnabled = false,
        jumpPower = 90,
    },
    esp = {
        enemies = false,
        chests = false,
        fruits = false,
    },
    loot = {
        chestFarm = false,
        fruitSniper = false,
        chestDelay = 0.6,
    },
    stats = {
        enabled = false,
        stat = "Melee",       -- Melee | Defense | Sword | Gun | Fruit | Blox Fruit
    },
    waypoints = {
        ["Starter Island"]  = Vector3.new(-1064, 6, 1340),
        ["Jungle"]          = Vector3.new(-1300, 8, 1410),
        ["Pirate Village"]  = Vector3.new(-1150, 8, 1600),
        ["Desert"]          = Vector3.new(-1400, 10, 1750),
        ["Snow Island"]     = Vector3.new(-950, 12, 1900),
        ["Marine Fortress"] = Vector3.new(-1600, 15, 2050),
        ["Sky Island"]      = Vector3.new(-1750, 220, 2300),
        ["Prison"]          = Vector3.new(-1900, 20, 2500),
        ["Colosseum"]       = Vector3.new(-800, 30, 2700),
        ["Magma Village"]   = Vector3.new(-500, 25, 2900),
        ["Underwater City"] = Vector3.new(-300, -80, 3100),
        ["Fountain City"]   = Vector3.new(-100, 40, 3300),
    },
}

-- Danh sách nhiệm vụ (level tăng dần). Tên quest = tên quái cần đánh.
local QUEST_LIST = {
    { name = "Bandit",        level = 1,   island = "Starter Island" },
    { name = "Monkey",        level = 5,   island = "Starter Island" },
    { name = "Gorilla",       level = 10,  island = "Jungle" },
    { name = "Pirate",        level = 15,  island = "Jungle" },
    { name = "Brute",         level = 20,  island = "Jungle" },
    { name = "Desert Bandit", level = 30,  island = "Pirate Village" },
    { name = "Desert Officer",level = 40,  island = "Desert" },
    { name = "Snow Bandit",   level = 55,  island = "Desert" },
    { name = "Snowman",       level = 70,  island = "Snow Island" },
    { name = "Marine",        level = 85,  island = "Snow Island" },
    { name = "Marine Captain",level = 100, island = "Marine Fortress" },
    { name = "Sky Bandit",    level = 120, island = "Sky Island" },
    { name = "Prisoner",      level = 145, island = "Prison" },
    { name = "Gladiator",     level = 175, island = "Colosseum" },
    { name = "Magma Ninja",   level = 210, island = "Magma Village" },
    { name = "Fishman",       level = 245, island = "Underwater City" },
    { name = "Raider",        level = 280, island = "Fountain City" },
}

-- Tên các trái ác quỷ để nhận diện khi spawn trong map
local FRUITS = {}
for _, fruitName in ipairs({
    "Rocket", "Spin", "Chop", "Spring", "Bomb", "Smoke", "Spike", "Flame",
    "Falcon", "Ice", "Sand", "Dark", "Diamond", "Light", "Rubber", "Barrier",
    "Ghost", "Magma", "Quake", "Buddha", "Love", "Spider", "Sound", "Phoenix",
    "Portal", "Rumble", "Pain", "Blizzard", "Gravity", "Mammoth", "T-Rex",
    "Dough", "Shadow", "Venom", "Control", "Spirit", "Dragon", "Leopard",
    "Kitsune", "Yeti", "Gas", "Snow",
}) do
    FRUITS[fruitName] = true
end

--=============================================================
-- 2. TIỆN ÍCH
--=============================================================
local function safe(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then
        return result
    end
    return nil
end

local function now()
    return os.clock()
end

local function getChar()
    if not LocalPlayer then
        return nil
    end
    return LocalPlayer.Character
end

local function getHRP()
    local char = getChar()
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local char = getChar()
    if not char then
        return nil
    end
    return char:FindFirstChildOfClass("Humanoid")
end

local function isAlive()
    local hum = getHum()
    if not hum then
        return false
    end
    return (hum.Health or 0) > 0
end

local function teleport(position, offsetY)
    local hrp = getHRP()
    if not hrp or not position then
        return false
    end
    local lift = offsetY or 4
    local target = position + Vector3.new(0, lift, 0)
    return (pcall(function()
        hrp.CFrame = CFrame.new(target)
    end)) and true or false
end

local function travelTo(islandName)
    local point = CONFIG.waypoints[islandName]
    if not point then
        return false
    end
    return teleport(point, 2)
end

--=============================================================
-- 3. REMOTE (Blox Fruits dùng CommF_ / CommE)
--=============================================================
local REMOTE_FUNCTION_NAMES = { "CommF_", "CommF" }
local REMOTE_EVENT_NAMES = { "CommE", "CommE_" }

local function remotesFolder()
    if not ReplicatedStorage then
        return nil
    end
    return ReplicatedStorage:FindFirstChild("Remotes")
end

local function findRemote(names)
    local folder = remotesFolder()
    if not folder then
        return nil
    end
    for i = 1, #names do
        local remote = folder:FindFirstChild(names[i])
        if remote then
            return remote
        end
    end
    return nil
end

local function invoke(...)
    local remote = findRemote(REMOTE_FUNCTION_NAMES)
    if not remote then
        return nil
    end
    return safe(function(...)
        return remote:InvokeServer(...)
    end, ...)
end

local function fire(...)
    local remote = findRemote(REMOTE_EVENT_NAMES)
    if not remote then
        return nil
    end
    return safe(function(...)
        return remote:FireServer(...)
    end, ...)
end

--=============================================================
-- 4. QUÁI VẬT
--=============================================================
local function enemyFolder()
    if not Workspace then
        return nil
    end
    return Workspace:FindFirstChild("Enemies")
end

local function collectEnemies()
    local list = {}
    local folder = enemyFolder()
    if not folder then
        return list
    end
    for _, model in ipairs(folder:GetChildren()) do
        local hum = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChild("Humanoid")
        local root = model:FindFirstChild("HumanoidRootPart")
        if hum and root and (hum.Health or 0) > 0 then
            list[#list + 1] = {
                model = model,
                hum = hum,
                root = root,
                name = model.Name,
            }
        end
    end
    return list
end

local function nearestEnemy(origin, nameFilter)
    if not origin then
        return nil, math.huge
    end
    local best, bestDistance = nil, math.huge
    for _, enemy in ipairs(collectEnemies()) do
        if nameFilter == nil or enemy.name == nameFilter then
            local distance = (enemy.root.Position - origin).Magnitude
            if distance < bestDistance then
                best, bestDistance = enemy, distance
            end
        end
    end
    return best, bestDistance
end

--=============================================================
-- 5. CHIẾN ĐẤU
--=============================================================
local function equipWeapon()
    local char = getChar()
    if not char then
        return nil
    end
    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped then
        return equipped
    end
    local hum = getHum()
    local backpack = LocalPlayer and LocalPlayer:FindFirstChild("Backpack")
    if not hum or not backpack then
        return nil
    end
    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") then
            safe(function()
                hum:EquipTool(item)
            end)
            return item
        end
    end
    return nil
end

local function attackOnce()
    local tool = equipWeapon()
    if not tool then
        return false
    end
    safe(function()
        tool.Enabled = true
    end)
    local ok = pcall(function()
        tool:Activate()
    end)
    return ok
end

--=============================================================
-- 6. LEVEL & QUEST
--=============================================================
local function getLevel()
    if not LocalPlayer then
        return 1
    end
    local attributeLevel = safe(function()
        return LocalPlayer:GetAttribute("Level")
    end)
    if type(attributeLevel) == "number" then
        return attributeLevel
    end
    local leaderstats = LocalPlayer:FindFirstChild("leaderstats")
    local levelValue = leaderstats and leaderstats:FindFirstChild("Level")
    if levelValue and type(levelValue.Value) == "number" then
        return levelValue.Value
    end
    local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = playerGui and playerGui:FindFirstChild("Main")
    local levelLabel = main and main:FindFirstChild("Level")
    if levelLabel and type(levelLabel.Text) == "string" then
        local parsed = tonumber(levelLabel.Text:match("%d+"))
        if parsed then
            return parsed
        end
    end
    return 1
end

local function currentQuest()
    local level = getLevel()
    local chosen = QUEST_LIST[1]
    for i = 1, #QUEST_LIST do
        if QUEST_LIST[i].level <= level then
            chosen = QUEST_LIST[i]
        end
    end
    return chosen
end

local function startQuest(quest)
    if not quest then
        return false
    end
    if quest.island then
        travelTo(quest.island)
    end
    invoke("StartQuest", quest.name, quest.level)
    return true
end

--=============================================================
-- 7. ESP
--=============================================================
local ESP_TAG = "BFHub_ESP"

local function markESP(instance, color)
    if not instance or not instance.Parent then
        return
    end
    local existing = instance:FindFirstChild(ESP_TAG)
    if existing then
        safe(function()
            existing.FillColor = color
        end)
        return
    end
    safe(function()
        local highlight = Instance.new("Highlight")
        highlight.Name = ESP_TAG
        highlight.FillColor = color
        highlight.FillTransparency = 0.55
        highlight.OutlineColor = Color3.new(1, 1, 1)
        highlight.Parent = instance
    end)
end

local function clearESP()
    if not Workspace then
        return
    end
    for _, object in ipairs(Workspace:GetDescendants()) do
        local highlight = object:FindFirstChild(ESP_TAG)
        if highlight then
            safe(function()
                highlight:Destroy()
            end)
        end
    end
end

local function chestFolder()
    if not Workspace then
        return nil
    end
    return Workspace:FindFirstChild("Chests")
end

local function collectChests()
    local list = {}
    local folder = chestFolder()
    if not folder then
        return list
    end
    for _, chest in ipairs(folder:GetChildren()) do
        local part = chest:FindFirstChild("HumanoidRootPart") or chest
        if part and part.Position then
            list[#list + 1] = chest
        end
    end
    return list
end

local function collectFruits()
    local list = {}
    if not Workspace then
        return list
    end
    for _, object in ipairs(Workspace:GetDescendants()) do
        local className = object.ClassName
        local isFruitClass = className == "Tool" or className == "MeshPart" or className == "Part"
        if isFruitClass and FRUITS[object.Name] and object.Parent then
            list[#list + 1] = object
        end
    end
    return list
end

local function espTick()
    local anyEsp = CONFIG.esp.enemies or CONFIG.esp.chests or CONFIG.esp.fruits
    if not anyEsp then
        clearESP()
        return
    end

    if CONFIG.esp.enemies then
        for _, enemy in ipairs(collectEnemies()) do
            markESP(enemy.model, Color3.new(1, 0.25, 0.25))
        end
    end

    if CONFIG.esp.chests then
        for _, chest in ipairs(collectChests()) do
            markESP(chest, Color3.new(1, 0.85, 0.2))
        end
    end

    if CONFIG.esp.fruits then
        for _, fruit in ipairs(collectFruits()) do
            markESP(fruit, Color3.new(0.35, 1, 0.45))
        end
    end
end

--=============================================================
-- 8. HÀNH ĐỘNG
--=============================================================
local state = {
    lastAttack = 0,
    lastQuest = 0,
    lastChest = 0,
    kills = 0,
}

local function farmTick()
    if not CONFIG.farm.enabled then
        return
    end
    if not isAlive() then
        return
    end
    local hrp = getHRP()
    if not hrp then
        return
    end

    local origin = hrp.Position
    local questName = nil
    if CONFIG.farm.autoQuest then
        local quest = currentQuest()
        if quest then
            questName = quest.name
        end
    end

    local enemy, distance = nearestEnemy(origin, questName)
    if not enemy and questName then
        enemy, distance = nearestEnemy(origin, nil)
    end
    if not enemy then
        return
    end

    if distance > CONFIG.farm.maxDistance then
        teleport(enemy.root.Position, 4)
    else
        teleport(enemy.root.Position, 3)
    end

    if now() - state.lastAttack >= CONFIG.farm.attackSpeed then
        state.lastAttack = now()
        if attackOnce() then
            state.kills = state.kills + 1
        end
    end
end

local function bringMobs()
    local hrp = getHRP()
    if not hrp then
        return
    end
    for _, enemy in ipairs(collectEnemies()) do
        if enemy.root and enemy.model.Parent then
            safe(function()
                local offset = Vector3.new(math.random(-7, 7), 3, math.random(-7, 7))
                enemy.root.CFrame = CFrame.new(hrp.Position + offset)
            end)
        end
    end
end

local function questTick()
    if not CONFIG.farm.enabled or not CONFIG.farm.autoQuest then
        return
    end
    if now() - state.lastQuest < CONFIG.farm.questTimeout then
        return
    end
    state.lastQuest = now()
    startQuest(currentQuest())
end

local function chestFarmTick()
    if not CONFIG.loot.chestFarm then
        return
    end
    if now() - state.lastChest < CONFIG.loot.chestDelay then
        return
    end
    local chests = collectChests()
    if #chests == 0 then
        return
    end
    state.lastChest = now()
    local chest = chests[1]
    local part = chest:FindFirstChild("HumanoidRootPart") or chest
    if part and part.Position then
        teleport(part.Position, 3)
    end
end

local function fruitSniperTick()
    if not CONFIG.loot.fruitSniper then
        return
    end
    local fruits = collectFruits()
    if #fruits == 0 then
        return
    end
    local fruit = fruits[1]
    if fruit.Position then
        teleport(fruit.Position, 3)
    end
end

local function playerTick()
    local hum = getHum()
    if not hum then
        return
    end
    if CONFIG.player.speedEnabled then
        safe(function()
            hum.WalkSpeed = CONFIG.player.walkSpeed
        end)
    end
    if CONFIG.player.jumpEnabled then
        safe(function()
            hum.JumpPower = CONFIG.player.jumpPower
            hum.UseJumpPower = true
        end)
    end
end

local function statsTick()
    if not CONFIG.stats.enabled then
        return
    end
    invoke("AddPoint", CONFIG.stats.stat, 1)
end

--=============================================================
-- 9. GUI
--=============================================================
local THEME = {
    bg = Color3.fromRGB(18, 20, 28),
    panel = Color3.fromRGB(30, 34, 46),
    accent = Color3.fromRGB(94, 130, 255),
    text = Color3.fromRGB(236, 239, 255),
    muted = Color3.fromRGB(150, 158, 190),
    on = Color3.fromRGB(60, 200, 130),
    off = Color3.fromRGB(66, 70, 88),
}

local Gui = {
    screen = nil,
    frame = nil,
    infoLabel = nil,
    rows = {},
}

local function newTextButton(parent, text, position, size)
    local button = Instance.new("TextButton")
    button.Name = "Btn_" .. text:gsub("%s+", "_")
    button.Text = text
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.TextColor3 = THEME.text
    button.BackgroundColor3 = THEME.off
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Position = position
    button.Size = size
    button.Parent = parent
    return button
end

local function applyToggleVisual(button, enabled)
    safe(function()
        button.BackgroundColor3 = enabled and THEME.on or THEME.off
    end)
end

local TOGGLE_DEFS = {
    {
        label = "Auto Farm",
        get = function() return CONFIG.farm.enabled end,
        set = function(value) CONFIG.farm.enabled = value end,
    },
    {
        label = "Auto Quest",
        get = function() return CONFIG.farm.autoQuest end,
        set = function(value) CONFIG.farm.autoQuest = value end,
    },
    {
        label = "Bring Mobs",
        get = function() return CONFIG.farm.bringMobs end,
        set = function(value) CONFIG.farm.bringMobs = value end,
    },
    {
        label = "ESP Enemies",
        get = function() return CONFIG.esp.enemies end,
        set = function(value) CONFIG.esp.enemies = value end,
    },
    {
        label = "ESP Chests",
        get = function() return CONFIG.esp.chests end,
        set = function(value) CONFIG.esp.chests = value end,
    },
    {
        label = "ESP Fruits",
        get = function() return CONFIG.esp.fruits end,
        set = function(value) CONFIG.esp.fruits = value end,
    },
    {
        label = "Chest Farm",
        get = function() return CONFIG.loot.chestFarm end,
        set = function(value) CONFIG.loot.chestFarm = value end,
    },
    {
        label = "Fruit Sniper",
        get = function() return CONFIG.loot.fruitSniper end,
        set = function(value) CONFIG.loot.fruitSniper = value end,
    },
    {
        label = "Auto Stats",
        get = function() return CONFIG.stats.enabled end,
        set = function(value) CONFIG.stats.enabled = value end,
    },
    {
        label = "Speed Hack",
        get = function() return CONFIG.player.speedEnabled end,
        set = function(value) CONFIG.player.speedEnabled = value end,
    },
    {
        label = "Jump Boost",
        get = function() return CONFIG.player.jumpEnabled end,
        set = function(value) CONFIG.player.jumpEnabled = value end,
    },
}

local function addToggleRow(parent, definition, index)
    local y = (index - 1) * 30
    local button = newTextButton(parent, definition.label, UDim2.new(0, 8, 0, y), UDim2.new(1, -16, 0, 26))
    applyToggleVisual(button, definition.get())
    button.MouseButton1Click:Connect(function()
        local nextValue = not definition.get()
        definition.set(nextValue)
        applyToggleVisual(button, nextValue)
    end)
    Gui.rows[definition.label] = button
    return button
end

local function makeDraggable(frame, handle)
    local dragging = false
    local dragStart, startPosition = nil, nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
            input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = frame.Position
        end
    end)

    handle.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or
            input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    if UserInputService then
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement or
                input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStart
                safe(function()
                    frame.Position = UDim2.new(
                        startPosition.X.Scale,
                        startPosition.X.Offset + delta.X,
                        startPosition.Y.Scale,
                        startPosition.Y.Offset + delta.Y
                    )
                end)
            end
        end)
    end
end

local function buildGui()
    if not LocalPlayer then
        return
    end

    local screen = Instance.new("ScreenGui")
    screen.Name = "BFHubGui"
    screen.ResetOnSpawn = false
    screen.ZIndexBehavior = safe(function()
        return Enum.ZIndexBehavior.Sibling
    end)

    local parent = LocalPlayer:FindFirstChild("PlayerGui")
    if parent == nil then
        parent = svc("CoreGui")
    end
    local attached = pcall(function()
        screen.Parent = parent
    end)
    if not attached then
        pcall(function()
            screen.Parent = svc("CoreGui")
        end)
    end
    Gui.screen = screen

    local frame = Instance.new("Frame")
    frame.Name = "Main"
    frame.Size = UDim2.new(0, 240, 0, 470)
    frame.Position = UDim2.new(0, 20, 0, 80)
    frame.BackgroundColor3 = THEME.bg
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = screen
    Gui.frame = frame

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Text = "  BLOX FRUITS HUB"
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 16
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = THEME.text
    title.BackgroundColor3 = THEME.panel
    title.BorderSizePixel = 0
    title.Size = UDim2.new(1, 0, 0, 34)
    title.Parent = frame
    makeDraggable(frame, title)

    local infoLabel = Instance.new("TextLabel")
    infoLabel.Name = "Info"
    infoLabel.Text = "Level: -   Enemies: -"
    infoLabel.Font = Enum.Font.Gotham
    infoLabel.TextSize = 12
    infoLabel.TextColor3 = THEME.muted
    infoLabel.BackgroundTransparency = 1
    infoLabel.Size = UDim2.new(1, -16, 0, 20)
    infoLabel.Position = UDim2.new(0, 8, 0, 38)
    infoLabel.TextXAlignment = Enum.TextXAlignment.Left
    infoLabel.Parent = frame
    Gui.infoLabel = infoLabel

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundTransparency = 1
    body.Size = UDim2.new(1, 0, 0, 330)
    body.Position = UDim2.new(0, 0, 0, 62)
    body.Parent = frame

    for index, definition in ipairs(TOGGLE_DEFS) do
        addToggleRow(body, definition, index)
    end

    -- Khu vực teleport
    local tpTitle = Instance.new("TextLabel")
    tpTitle.Name = "TpTitle"
    tpTitle.Text = "TELEPORT"
    tpTitle.Font = Enum.Font.GothamBold
    tpTitle.TextSize = 12
    tpTitle.TextColor3 = THEME.accent
    tpTitle.BackgroundTransparency = 1
    tpTitle.Size = UDim2.new(1, -16, 0, 18)
    tpTitle.Position = UDim2.new(0, 8, 0, 336)
    tpTitle.TextXAlignment = Enum.TextXAlignment.Left
    tpTitle.Parent = body

    local tpFrame = Instance.new("ScrollingFrame")
    tpFrame.Name = "TpList"
    tpFrame.Size = UDim2.new(1, -16, 0, 100)
    tpFrame.Position = UDim2.new(0, 8, 0, 356)
    tpFrame.BackgroundColor3 = THEME.panel
    tpFrame.BorderSizePixel = 0
    tpFrame.ScrollBarThickness = 4
    tpFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    tpFrame.Parent = body

    local islandNames = {}
    for islandName in pairs(CONFIG.waypoints) do
        islandNames[#islandNames + 1] = islandName
    end
    table.sort(islandNames)

    for index, islandName in ipairs(islandNames) do
        local button = newTextButton(
            tpFrame,
            islandName,
            UDim2.new(0, 4, 0, (index - 1) * 24),
            UDim2.new(1, -8, 0, 22)
        )
        button.TextSize = 12
        button.MouseButton1Click:Connect(function()
            travelTo(islandName)
        end)
    end
    safe(function()
        tpFrame.CanvasSize = UDim2.new(0, 0, 0, #islandNames * 24 + 8)
    end)

    local footer = Instance.new("TextLabel")
    footer.Name = "Footer"
    footer.Text = "RightCtrl: ẩn/hiện | Kills: 0"
    footer.Font = Enum.Font.Gotham
    footer.TextSize = 11
    footer.TextColor3 = THEME.muted
    footer.BackgroundTransparency = 1
    footer.Size = UDim2.new(1, -16, 0, 18)
    footer.Position = UDim2.new(0, 8, 1, -22)
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.Parent = frame
    Gui.footer = footer
end

--=============================================================
-- 10. HOTKEY
--=============================================================
local function bindHotkey()
    if not UserInputService or not Gui.frame then
        return
    end
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then
            return
        end
        if input.KeyCode == Enum.KeyCode.RightControl then
            safe(function()
                Gui.frame.Visible = not Gui.frame.Visible
            end)
        end
    end)
end

--=============================================================
-- 11. VÒNG LẶP CHÍNH
--=============================================================
local function startLoops()
    task.spawn(function()
        while true do
            task.wait(CONFIG.loopDelay)
            safe(farmTick)
            if CONFIG.farm.bringMobs then
                safe(bringMobs)
            end
        end
    end)

    task.spawn(function()
        while true do
            task.wait(0.5)
            safe(espTick)
        end
    end)

    task.spawn(function()
        while true do
            task.wait(1)
            safe(questTick)
            safe(chestFarmTick)
            safe(fruitSniperTick)
            safe(statsTick)
        end
    end)

    task.spawn(function()
        while true do
            task.wait(0.2)
            safe(playerTick)
            local label = Gui.infoLabel
            if label then
                safe(function()
                    label.Text = string.format(
                        "Level: %d   Enemies: %d",
                        getLevel(),
                        #collectEnemies()
                    )
                end)
            end
            if Gui.footer then
                safe(function()
                    Gui.footer.Text = string.format("RightCtrl: ẩn/hiện | Kills: %d", state.kills)
                end)
            end
        end
    end)
end

--=============================================================
-- 12. KHỞI ĐỘNG
--=============================================================
local Hub = {
    config = CONFIG,
    quests = QUEST_LIST,
    state = state,
    gui = Gui,
    features = {
        collectEnemies = collectEnemies,
        nearestEnemy = nearestEnemy,
        teleport = teleport,
        travelTo = travelTo,
        attackOnce = attackOnce,
        equipWeapon = equipWeapon,
        bringMobs = bringMobs,
        startQuest = startQuest,
        currentQuest = currentQuest,
        getLevel = getLevel,
        collectChests = collectChests,
        collectFruits = collectFruits,
        espTick = espTick,
        clearESP = clearESP,
        farmTick = farmTick,
        questTick = questTick,
        chestFarmTick = chestFarmTick,
        fruitSniperTick = fruitSniperTick,
        playerTick = playerTick,
        statsTick = statsTick,
        invoke = invoke,
        fire = fire,
    },
    buildGui = buildGui,
    startLoops = startLoops,
}

buildGui()
bindHotkey()
startLoops()

return Hub