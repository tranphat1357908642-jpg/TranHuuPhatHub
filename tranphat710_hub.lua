--[[
=====================================================================
  TranPhat710 HUB  |  Blox Fruits  |  Keyless build
---------------------------------------------------------------------
  * Không có key system, không check key, không gate gì cả.
  * Icon menu lấy từ ảnh của bạn (nhúng base64 -> getcustomasset).
  * UI style RealKid: nền tối, gradient tím-cyan, công tắc trượt,
    tab bên trái, notification góc phải, nút nổi tròn kéo được.

  CÁCH DÙNG
    1. Vào Blox Fruits
    2. Dán toàn bộ file vào executor -> Execute
    3. Bấm nút tròn (ảnh của bạn) để mở/đóng menu
       hoặc dùng RightCtrl

  GHI CHÚ
    * Icon cần hàm writefile + getcustomasset của executor.
      Nếu executor không hỗ trợ, nút tròn tự chuyển sang nền "TP".
    * Toạ độ teleport là số tham khảo, sửa trong CONFIG.waypoints.
=====================================================================
]]

--=============================================================
-- 0. SERVICES
--=============================================================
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
local TweenService = svc("TweenService")
local Workspace = workspace or svc("Workspace")
local LocalPlayer = Players and Players.LocalPlayer or nil

--=============================================================
-- 1. CONFIG
--=============================================================
local CONFIG = {
    branding = {
        name = "TranPhat710",
        title = "TRANPHAT710 HUB",
        subtitle = "BLOX FRUITS  •  KEYLESS",
        version = "v1.0",
    },
    loopDelay = 0.1,
    notify = true,
    farm = {
        enabled = false,
        autoQuest = false,
        bringMobs = false,
        attackSpeed = 0.12,
        maxDistance = 800,
        questTimeout = 6,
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
        stat = "Melee",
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

local STAT_ORDER = { "Melee", "Defense", "Sword", "Gun", "Fruit" }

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
-- 2. ICON (ảnh của bạn -> asset)
--=============================================================
local ICON_B64 = "/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBAUEBAYFBQUGBgYHCQ4JCQgICRINDQoOFRIWFhUSFBQXGiEcFxgfGRQUHScd" ..
    "HyIjJSUlFhwpLCgkKyEkJST/2wBDAQYGBgkICREJCREkGBQYJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQk" ..
    "JCQkJCQkJCQkJCQkJCT/wAARCACAAIADASIAAhEBAxEB/8QAHAAAAQUBAQEAAAAAAAAAAAAABAIDBQYHAQAI/8QAOBAAAgED" ..
    "AwIEBAUDAgcBAAAAAQIDAAQRBRIhBjETQVFhByJxgTJCUpGhFCPBFrEVJDRTYnLh8f/EABsBAAIDAQEBAAAAAAAAAAAAAAIE" ..
    "AAMFAQYH/8QAJBEAAgICAgICAgMAAAAAAAAAAAECAxExBCESQQUiEzJRUmH/2gAMAwEAAhEDEQA/ACMZpSj968BmlAEVltn0" ..
    "BROhcV3HNdFd8q5kmDwFC6lqNtpNrLdXcgjiQck+fsPU05dXKWkDSucADjPasb6u6xm1i9YLIyWdu2Fx+dvXFHXByYpy+TGi" ..
    "Hk9k5dy/6uuhqGr3EWmaZFkRRyZMkg+g8+PpQb/E2w0FWh0DTbe22/J4pXcxAHByfPIzVB1HWri8JzLIycbQzZ7VFMxPJ86c" ..
    "jUjzNvJlOTkXG7+JXUN7v8W9d1c5IBwB7D2qGuNe1HUDh7qVm54LeXpUKMjtR1tErjev4x6nFWKso/I2eee5PEhYkfqPenIL" ..
    "wOhzkMPKlLK27BbPsaZkQCfxMYz396NRwC2Ja/eG5S4hZop423K68YI8xWy9GdUf6l0cSyY/qoSEmAHc+TfesRvV2NkEc+VW" ..
    "b4Y6pJZ9Sx2+7+1dqY2GeMgZB/j+apuhlD/x3Iddqj6ZsjHAphhntS3YkUyTWeeoLQop1RTa804tQtFAUkjmlUzdyFIJGx+F" ..
    "ST9hUIUn4j9QwQaebNJWLucHZ5DH+9Yxeyh2wvyr6ZzVo6xupLvVCC2UA3EehPb+Kq0qH5van6oJI8p8jc52tekCkk965tz6" ..
    "fvSmU8V7bzg1dozjiIWYDtUgiNHDgncD+4pu2g387SwH8U/MRGmABmur+TgyI9vJY5oO4lO4qP3ogyZQ7jzQMxy2RXcnH/g2" ..
    "77jzRekXTWWoW9zGxV4pFYH0waDrq/iGKGXaO15Ukz6JMocBhjBGRSGIobToxDptrH5LEg7ewp1jzWW+me3T6RbVNKDUyGru" ..
    "6hLggNj0pMgWRSjdmGDTatzSw3rXDuzGup9Elg1SUlTtYrEWHOGUHH71WtRsdkSsq8um4jyBBwa3XXNIju1/qFUeICGIP5iP" ..
    "/wAxVc13o+O6sZJLRPnXLCP9Q7kD3FN126yYvM4DlmUTGzb8n25FOCyJTcBk1J3uniCTD/KynA9KGZ9qbA4B9DwaeTPPSjhn" ..
    "oTHFAzBseooCWQNkk/enU8WeURKAM4HaiZ+l9VEPi/0zsn6hzXHJaIq5PSIWWTn1prDO2F86Nh06Z5/B2HxCcY86uGgdIeDd" ..
    "W0t3bRTxzHYI3zge/BoHJLsKuiU3hFCEBB+biibSBTdweIMxmRdw9sjNaj8T+lrKy6ej1CC3t4pIJUQPEu3erZ4YeZBHeqN0" ..
    "tpL67rlpaojsCQSqDJ45xUU01kslx3XaoM184CgKMAdvpTfIp6ZWibw3Uqy91IwR9qZNZz2ev9EnqHU2n6XII5pt0n/bTk//" ..
    "ACvXfUUFvNGinc2A8iKrOwUjPAAxn71jMV+iXSvI7SDcDI4Od33rQoOpdH0+1n/5h5ZLpD8/OSmB8uT25z+1XOlLoxX8nObe" ..
    "OkXLp67g6nvjaxyT6fInAkmIKMfdBk/zV5X4dao8YkhurGcEZBRyP8V823fWSqhi02WSJcHgn5h9G71MdBfF/WOmdQjiub6e" ..
    "WxbCusjEhfeo6egIfIzTwma5qel3WmS+BeQtE37g/Q0AsCIxK9s5A9KldS1Aa/YJe2snjOzLhi3f1Br0enWbRCU3kuc8xiL5" ..
    "h984qlwaNerlxa++yqat0Np+oxPLJbx4kyfw4IP1qhXvRmk2t14ObkybsbAjMD962+GS1uYTB4iRygcCQ84qvAIl26kISjY3" ..
    "DkYphZSEZ1Qm28Fb0PoGzXbJJbOuMEeIBmrNJpMFvDsRFxj0qXFyhiAAH1oKeUuxA7UEm2FGCjpFEbouN9cW6VFVC2SKu9p0" ..
    "9DcNbyiJClvuHyryxPv5UMxCvk+VDIZ1vGeKeVA4wyqxANdyCoqOiu/E3SZNXt4dJtiNkMm9yP1eQ+2T+9B9A9GxaVqEbT78" ..
    "vgb0bDKfIj3Bq6Jp6tJkrkmpmx0hEKvt5BzQectICdUHLzew6KOS6nbSeorJb+Fo3kt79Ew2FGcFhyrDjg8Hyz2rPdT0+XTL" ..
    "2W1lVgUbgn8w8jWy2ir/AEZikL5k25C98Ag4++KY1nTrO+mEs1hFdyhdsYKAhB6Z/wA1bY4uCzsnGslCx/1PiuaZkQc/iPb6" ..
    "Ume9nu2DSPnaMY7V25XMm3yAFNog9Kcwef8AIcgJ3bfOjXiLR71HzDvQsEZDA9yKktwC5GDxgiokdyan8DupCbiXQrti0cg3" ..
    "R5PYjyFXfXdMv7jX7EWilbeItJM4bBI4AXHnWCdNam2j65Z3iNtCyDJ9s19U2M0N3aRTjB3Lz61TZHBp8aflHsqWsaQ8qWv9" ..
    "uHMMviiZh8ynkbfoc0Lc3tqzi0bw4bpBuMYwDg+ePt3q26kqPGyAZql9TdO3F/4F1ZMqXcLrgsOJE7FCfv8AvVLWR5Tx2HRP" ..
    "hADXndQuQKkNN6Q1m5jUC2wM43MwAB+tTKdByQxNLeTMyoMssIz9s0MYNvBLL4R2yjXE+0nkCvWbh24/ehWsLxepNWtJ2fZD" ..
    "cmOJG/Iu0ED+al7exkiIDRH60L6eA19lkKtYgzgg1NNKIYAwGcECgYLCYYc8A9hUtfwG2tIoQAz52scdz3c/YYX701x6XPMv" ..
    "SEeVyFBqPthNnNJvErsD4hJOB3zUpM5UbVJGfSomzUyRxk/lAo+RyRnPsKX8clnlg+KnQySO2M806LQgAkHntRMEYyCRyQci" ..
    "nSoZFHvj6VomIwJECylcY4zXJJPCXcp5BxjHlT7piVeMAgjmkTxhoJFP4hUZEIhmDMNpJCncPf1rffhx1YbnTIrS4OXjAUNn" ..
    "kjyzXz5p8ywzKHB2txz5VrXRlyttDay8fOPD49R2/wA0vbIe4e2jXJCZTuyMHtT9jYNc/wB1h/aVsD/yYeVA6Kzaq6xxkDjL" ..
    "N6Cr7a6dG1xDaxLtigUcD/f65qrPQ7KXj0M3MsmjaXEYwDK5zg9sedWnTI9liryBCWXe4HIzVX6hXx7hUA+VTtA+go7Trm5h" ..
    "tgniMyFcbScirKk2J26yih9U6esHVtzK6qP6pEnVv1EfKf8AYUfYaM92A0y+HH3y3BIqyajo8eq6rpd4zBVtmk3KR+LcvH88" ..
    "1LtbwxrtVAT6nvRqheWWHLmNVqK2VNLNC+baAbYiQhI/GfLv5Z5P0FBalaSFV/tuVXk8eQPAP1PzH6CrqyKqn5RUTqWP6eYj" ..
    "9Bpz8rjHC0Zzh5zTZDWsHhxAAeVOE7SSeyinIvwA+1MXOZNqjgE81nLtmtJnyAp7fXFdU7jj1P8Aimhkr75pbHw5EJPG7P2p" ..
    "syDl1+FWJ/Nj7EUzcTDZubsflOfWlXznwiPbI+oNRj3HiNsH1ya430RB1tbf1l1bW6oSzgrjPerx0U8kczaLeHbdRHxLcHjx" ..
    "V78H1HpVO6fnH/E4Zm4WIEZ9Sa0q/wBFtdatLW8t3MV7AwZZYjhv39aVk/Rp8ev6+SNe6RES3Nq8RG1xjFaRZjwEeQjBb5iT" ..
    "WNfDnU72fU4ba9RWdCr+NH+CUfqx5H1FbLPIDFhe3YGgyWXJt5F29rFLFukQMWz3HbNJFssSJHjuSKJhOIwPICkTMC8eD2NX" ..
    "1bE5g6jw5Iwe+cj3xRM3DkUiSIF1bzXiuuxZiTTBQ+xEn4DUNqX/AEk//oamX5U1C6p8tpcc/lNR6Ow/ZAEXMK/SmiQJY89t" ..
    "2Kei+WJR7UBqEvhpu9HB/mk100aL9nyJCOXHfK8UqQBlQd2ZaRbttlKeuQPeno1DJt842YU2ZQBqUjeECeMjP37Gpz4e9CSd" ..
    "VzPPLlbWHhiPM1B6g6tCyjkhuK234DrGOl5VGNz3AU1VYy6iClPsumlfC/QbK0RI9MtzgcF13H+aF1D4dWiHfaKYDnshwp+1" ..
    "aPCYxEAMdqS8SOO1UM0VLBRuk9PfR71IrgLy+Qy8d+BWols+GPLvVZutOSQccGnrHWpbJhFehpIhwJByy/X1oPHBJSyWgS7B" ..
    "g0lpN4Uj9WKjmvFlw8ThkPYiuLcEQE+anNX1vAvZAm15pjPJpqK63Rqc96UWG0MOfWmUKNdi8ZBqF1jAtJh64A/cVM7gyZHa" ..
    "oHXH/tKg/NIP2FDN4QVSzNAq8IB7VH3q+NtjxkM6gj7ijxnaM0BNIElVj5MD/NK4Q+z/2Q=="

local B64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_LOOKUP = {}
for i = 1, #B64_CHARS do
    B64_LOOKUP[string.sub(B64_CHARS, i, i)] = i - 1
end

local function base64decode(data)
    data = string.gsub(data, "[^" .. B64_CHARS .. "=]", "")
    local out = {}
    local buffer, bits = 0, 0
    for i = 1, #data do
        local ch = string.sub(data, i, i)
        if ch == "=" then
            break
        end
        local value = B64_LOOKUP[ch]
        if value then
            buffer = buffer * 64 + value
            bits = bits + 6
            while bits >= 8 do
                bits = bits - 8
                local power = 2 ^ bits
                local byte = math.floor(buffer / power) % 256
                out[#out + 1] = string.char(byte)
                buffer = buffer % power
            end
        end
    end
    return table.concat(out)
end

local ICON_FOLDER = "TranPhat710"
local ICON_PATH = ICON_FOLDER .. "/avatar.jpg"

local function resolveIconAsset()
    if type(writefile) ~= "function" then
        return nil, "executor không có writefile"
    end
    local wrote = pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(ICON_FOLDER) then
                makefolder(ICON_FOLDER)
            end
        end
        writefile(ICON_PATH, base64decode(ICON_B64))
    end)
    if not wrote then
        return nil, "writefile lỗi"
    end
    if type(getcustomasset) ~= "function" then
        return nil, "executor không có getcustomasset"
    end
    local ok, asset = pcall(getcustomasset, ICON_PATH)
    if ok and type(asset) == "string" and #asset > 0 then
        return asset, nil
    end
    return nil, "getcustomasset lỗi"
end

--=============================================================
-- 3. TIỆN ÍCH CHUNG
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
    local target = position + Vector3.new(0, offsetY or 4, 0)
    local ok = pcall(function()
        hrp.CFrame = CFrame.new(target)
    end)
    return ok
end

local function travelTo(islandName)
    local point = CONFIG.waypoints[islandName]
    if not point then
        return false
    end
    return teleport(point, 2)
end

--=============================================================
-- 4. REMOTE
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
-- 5. QUÁI / RƯƠNG / TRÁI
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
            list[#list + 1] = { model = model, hum = hum, root = root, name = model.Name }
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
        if (className == "Tool" or className == "MeshPart" or className == "Part")
            and FRUITS[object.Name] and object.Parent
        then
            list[#list + 1] = object
        end
    end
    return list
end

--=============================================================
-- 6. CHIẾN ĐẤU / QUEST / STATS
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
    return (pcall(function()
        tool:Activate()
    end))
end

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

local state = {
    lastAttack = 0,
    lastQuest = 0,
    lastChest = 0,
    kills = 0,
    startedAt = now(),
    running = true,
}

local function farmTick()
    if not CONFIG.farm.enabled or not isAlive() then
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
        questName = quest and quest.name or nil
    end
    local enemy, distance = nearestEnemy(origin, questName)
    if not enemy and questName then
        enemy, distance = nearestEnemy(origin, nil)
    end
    if not enemy then
        return
    end
    teleport(enemy.root.Position, 3)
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
    if fruits[1].Position then
        teleport(fruits[1].Position, 3)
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
-- 7. ESP
--=============================================================
local ESP_TAG = "TP710_ESP"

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

local function espTick()
    if not (CONFIG.esp.enemies or CONFIG.esp.chests or CONFIG.esp.fruits) then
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
-- 8. UI KIT
--=============================================================
local THEME = {
    bg = Color3.fromRGB(13, 14, 20),
    panel = Color3.fromRGB(22, 24, 34),
    panel2 = Color3.fromRGB(30, 33, 46),
    line = Color3.fromRGB(48, 52, 70),
    text = Color3.fromRGB(238, 240, 255),
    muted = Color3.fromRGB(146, 152, 180),
    accent = Color3.fromRGB(139, 92, 246),
    accent2 = Color3.fromRGB(34, 211, 238),
    on = Color3.fromRGB(74, 222, 128),
    off = Color3.fromRGB(58, 62, 80),
    danger = Color3.fromRGB(248, 113, 113),
    track = Color3.fromRGB(40, 44, 60),
}

local UI = {
    screen = nil,
    window = nil,
    pages = {},
    tabButtons = {},
    toggles = {},
    sliders = {},
    notifyContainer = nil,
    floatButton = nil,
    iconAsset = nil,
    iconError = nil,
}

local function create(className, props)
    local instance = Instance.new(className)
    local parent = nil
    if props then
        for key, value in pairs(props) do
            if key == "Parent" then
                parent = value
            else
                pcall(function()
                    instance[key] = value
                end)
            end
        end
    end
    if parent then
        pcall(function()
            instance.Parent = parent
        end)
    end
    return instance
end

local function corner(instance, radius)
    local rounded = create("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
    pcall(function()
        rounded.Parent = instance
    end)
    return rounded
end

local function stroke(instance, color, thickness, transparency)
    local line = create("UIStroke", {
        Color = color or THEME.line,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
    pcall(function()
        line.Parent = instance
    end)
    return line
end

local function gradient(instance, fromColor, toColor, rotation)
    local gradientObj = create("UIGradient", {
        Color = ColorSequence.new(fromColor, toColor),
        Rotation = rotation or 0,
    })
    pcall(function()
        gradientObj.Parent = instance
    end)
    return gradientObj
end

local function tween(instance, goal, duration, style)
    if not TweenService then
        return
    end
    pcall(function()
        local info = TweenInfo.new(duration or 0.18, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(instance, info, goal):Play()
    end)
end

local function guiParent()
    if LocalPlayer then
        local playerGui = safe(function()
            return LocalPlayer:FindFirstChild("PlayerGui")
        end)
        if playerGui then
            return playerGui
        end
    end
    return svc("CoreGui")
end

--=========================== NOTIFICATION ====================
local Notify = {}

function Notify.setup(container)
    Notify.container = container
end

function Notify.push(text, positive)
    if not CONFIG.notify or not Notify.container then
        return
    end
    local index = #Notify.container:GetChildren()
    local card = create("Frame", {
        Size = UDim2.new(0, 232, 0, 38),
        Position = UDim2.new(1, 250, 0, index * 44),
        BackgroundColor3 = THEME.panel2,
        BackgroundTransparency = 0.05,
        Parent = Notify.container,
    })
    corner(card, 8)
    stroke(card, THEME.line, 1, 0.4)

    local bar = create("Frame", {
        Size = UDim2.new(0, 3, 1, -12),
        Position = UDim2.new(0, 6, 0, 6),
        BackgroundColor3 = positive and THEME.on or THEME.danger,
        Parent = card,
    })
    corner(bar, 2)

    local label = create("TextLabel", {
        Size = UDim2.new(1, -22, 1, 0),
        Position = UDim2.new(0, 16, 0, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = text,
        Parent = card,
    })

    tween(card, { Position = UDim2.new(1, -252, 0, index * 44) }, 0.22)
    task.delay(3, function()
        safe(function()
            tween(card, { Position = UDim2.new(1, 260, 0, index * 44), BackgroundTransparency = 1 }, 0.2)
            task.wait(0.25)
            card:Destroy()
        end)
    end)
    return label
end

--=========================== COMPONENTS ======================
local function createButton(parent, text, height, callback, accent)
    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 0, height or 32),
        BackgroundColor3 = accent and THEME.panel2 or THEME.panel,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = THEME.text,
        Text = text,
        Parent = parent,
    })
    corner(button, 7)
    stroke(button, THEME.line, 1, 0.5)
    button.MouseEnter:Connect(function()
        tween(button, { BackgroundColor3 = THEME.panel2 }, 0.15)
    end)
    button.MouseLeave:Connect(function()
        tween(button, { BackgroundColor3 = accent and THEME.panel2 or THEME.panel }, 0.15)
    end)
    button.MouseButton1Click:Connect(function()
        if callback then
            callback()
        end
    end)
    return button
end

local function createToggle(parent, labelText, getter, setter, height)
    local row = create("Frame", {
        Size = UDim2.new(1, 0, 0, height or 32),
        BackgroundTransparency = 1,
        Parent = parent,
    })

    local label = create("TextLabel", {
        Size = UDim2.new(1, -60, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = labelText,
        Parent = row,
    })

    local track = create("Frame", {
        Size = UDim2.new(0, 40, 0, 20),
        Position = UDim2.new(1, -46, 0.5, -10),
        BackgroundColor3 = THEME.off,
        Parent = row,
    })
    corner(track, 10)

    local knob = create("Frame", {
        Size = UDim2.new(0, 16, 0, 16),
        Position = UDim2.new(0, 2, 0.5, -8),
        BackgroundColor3 = Color3.fromRGB(245, 247, 255),
        Parent = track,
    })
    corner(knob, 8)

    local function refresh(value)
        track.BackgroundColor3 = value and THEME.on or THEME.off
        tween(knob, {
            Position = value and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
        }, 0.15)
    end

    local hit = create("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "",
        Parent = row,
    })
    hit.MouseButton1Click:Connect(function()
        local value = not getter()
        setter(value)
        refresh(value)
        Notify.push(labelText .. (value and "  •  ON" or "  •  OFF"), value)
    end)

    refresh(getter())
    UI.toggles[labelText] = { row = row, set = function(value)
        setter(value)
        refresh(value)
    end }
    return row
end

local function createSlider(parent, labelText, minValue, maxValue, getter, setter, step)
    local row = create("Frame", {
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundTransparency = 1,
        Parent = parent,
    })

    create("TextLabel", {
        Size = UDim2.new(1, -70, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = labelText,
        Parent = row,
    })

    local valueLabel = create("TextLabel", {
        Size = UDim2.new(0, 64, 0, 16),
        Position = UDim2.new(1, -64, 0, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = THEME.accent2,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = "",
        Parent = row,
    })

    local track = create("Frame", {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.new(0, 0, 0, 30),
        BackgroundColor3 = THEME.track,
        Parent = row,
    })
    corner(track, 3)

    local fill = create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = THEME.accent,
        Parent = track,
    })
    corner(fill, 3)
    gradient(fill, THEME.accent, THEME.accent2, 0)

    local knob = create("Frame", {
        Size = UDim2.new(0, 12, 0, 12),
        Position = UDim2.new(0, -6, 0.5, -6),
        BackgroundColor3 = THEME.text,
        Parent = track,
    })
    corner(knob, 6)
    stroke(knob, THEME.accent, 2)

    local function format(value)
        if step and step < 1 then
            return string.format("%.2f", value)
        end
        return tostring(math.floor(value + 0.5))
    end

    local function refresh()
        local value = getter()
        local ratio = (value - minValue) / (maxValue - minValue)
        ratio = math.clamp(ratio, 0, 1)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, -6, 0.5, -6)
        valueLabel.Text = format(value)
    end

    local function commit(value)
        if step then
            value = math.floor(value / step + 0.5) * step
        end
        value = math.clamp(value, minValue, maxValue)
        setter(value)
        refresh()
    end

    local hit = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 22),
        Position = UDim2.new(0, 0, 0, 22),
        BackgroundTransparency = 1,
        Text = "",
        Parent = row,
    })

    hit.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local okPos, absPos = pcall(function()
            return track.AbsolutePosition.X
        end)
        local okSize, absSize = pcall(function()
            return track.AbsoluteSize.X
        end)
        if okPos and okSize and type(absPos) == "number" and type(absSize) == "number" and absSize > 0 then
            local ratio = (input.Position.X - absPos) / absSize
            commit(minValue + (maxValue - minValue) * math.clamp(ratio, 0, 1))
        end
    end)

    refresh()
    UI.sliders[labelText] = { set = commit, refresh = refresh, row = row }
    return row
end

local function createSectionLabel(parent, text)
    local label = create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = THEME.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = string.upper(text),
        Parent = parent,
    })
    return label
end

--=========================== BUILD WINDOW ====================
local function buildWindow()
    UI.iconAsset, UI.iconError = resolveIconAsset()

    local parent = guiParent()
    local screen = create("ScreenGui", {
        Name = "TranPhat710Hub",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = parent,
    })
    UI.screen = screen

    -- Watermark
    local watermark = create("TextLabel", {
        Name = "Watermark",
        Size = UDim2.new(0, 220, 0, 20),
        Position = UDim2.new(1, -230, 0, 8),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = THEME.accent2,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = CONFIG.branding.name .. "  " .. CONFIG.branding.version,
        Parent = screen,
    })

    -- Notification stack
    local notifyContainer = create("Frame", {
        Name = "NotifyStack",
        Size = UDim2.new(0, 240, 1, 0),
        Position = UDim2.new(1, -250, 0, 40),
        BackgroundTransparency = 1,
        Parent = screen,
    })
    Notify.setup(notifyContainer)

    -- Window
    local window = create("Frame", {
        Name = "Window",
        Size = UDim2.new(0, 524, 0, 396),
        Position = UDim2.new(0.5, -262, 0.5, -198),
        BackgroundColor3 = THEME.bg,
        BorderSizePixel = 0,
        Active = true,
        Parent = screen,
    })
    corner(window, 10)
    stroke(window, THEME.line, 1, 0.2)
    UI.window = window

    -- Header
    local header = create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundColor3 = THEME.panel,
        BorderSizePixel = 0,
        Parent = window,
    })
    corner(header, 10)
    gradient(header, Color3.fromRGB(46, 32, 78), Color3.fromRGB(20, 22, 34), 0)

    local avatar = create("ImageLabel", {
        Name = "Avatar",
        Size = UDim2.new(0, 32, 0, 32),
        Position = UDim2.new(0, 12, 0, 7),
        BackgroundColor3 = THEME.panel2,
        Image = UI.iconAsset or "",
        ImageTransparency = UI.iconAsset and 0 or 1,
        Parent = header,
    })
    corner(avatar, 8)
    stroke(avatar, THEME.accent, 1.5, 0.1)

    local avatarFallback = create("TextLabel", {
        Name = "Fallback",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBlack,
        TextSize = 14,
        TextColor3 = THEME.accent2,
        Text = "TP",
        TextTransparency = UI.iconAsset and 1 or 0,
        Parent = avatar,
    })

    local title = create("TextLabel", {
        Name = "Title",
        Size = UDim2.new(1, -220, 0, 18),
        Position = UDim2.new(0, 54, 0, 7),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBlack,
        TextSize = 15,
        TextColor3 = THEME.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = CONFIG.branding.title,
        Parent = header,
    })

    local subtitle = create("TextLabel", {
        Name = "Subtitle",
        Size = UDim2.new(1, -220, 0, 14),
        Position = UDim2.new(0, 54, 0, 24),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = THEME.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = CONFIG.branding.subtitle,
        Parent = header,
    })

    local minimize = create("TextButton", {
        Name = "Minimize",
        Size = UDim2.new(0, 26, 0, 26),
        Position = UDim2.new(1, -64, 0, 10),
        BackgroundColor3 = THEME.panel2,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = THEME.text,
        Text = "–",
        Parent = header,
    })
    corner(minimize, 6)

    local closeButton = create("TextButton", {
        Name = "Close",
        Size = UDim2.new(0, 26, 0, 26),
        Position = UDim2.new(1, -34, 0, 10),
        BackgroundColor3 = THEME.panel2,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        TextSize = 14,
        TextColor3 = THEME.danger,
        Text = "×",
        Parent = header,
    })
    corner(closeButton, 6)

    minimize.MouseButton1Click:Connect(function()
        window.Visible = false
        Notify.push("Menu ẩn • bấm nút " .. CONFIG.branding.name, false)
    end)
    closeButton.MouseButton1Click:Connect(function()
        window.Visible = false
        Notify.push("Đã đóng menu", false)
    end)

    -- Sidebar
    local sidebar = create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, 122, 1, -70),
        Position = UDim2.new(0, 10, 0, 54),
        BackgroundColor3 = THEME.panel,
        BorderSizePixel = 0,
        Parent = window,
    })
    corner(sidebar, 8)

    -- Content
    local content = create("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -142, 1, -70),
        Position = UDim2.new(0, 132, 0, 54),
        BackgroundColor3 = THEME.panel,
        BorderSizePixel = 0,
        Parent = window,
    })
    corner(content, 8)

    local footer = create("TextLabel", {
        Name = "Footer",
        Size = UDim2.new(1, -20, 0, 18),
        Position = UDim2.new(0, 12, 1, -22),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = THEME.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "TranPhat710 • no key • RightCtrl để ẩn/hiện",
        Parent = window,
    })

    local statusLabel = create("TextLabel", {
        Name = "Status",
        Size = UDim2.new(0, 200, 0, 18),
        Position = UDim2.new(1, -212, 1, -22),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        TextSize = 10,
        TextColor3 = THEME.muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = "",
        Parent = window,
    })
    UI.statusLabel = statusLabel

    -- Trang
    local function newPage(name)
        local page = create("Frame", {
            Name = name,
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false,
            Parent = content,
        })
        local scroll = create("ScrollingFrame", {
            Name = "Scroll",
            Size = UDim2.new(1, -20, 1, -20),
            Position = UDim2.new(0, 10, 0, 10),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Parent = page,
        })
        local layout = create("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
        })
        pcall(function()
            layout.Parent = scroll
        end)
        UI.pages[name] = page
        return scroll
    end

    -- PAGE: MAIN
    local mainScroll = newPage("Main")
    createSectionLabel(mainScroll, "Farm")
    createToggle(mainScroll, "Auto Farm", function()
        return CONFIG.farm.enabled
    end, function(value)
        CONFIG.farm.enabled = value
    end)
    createToggle(mainScroll, "Auto Quest", function()
        return CONFIG.farm.autoQuest
    end, function(value)
        CONFIG.farm.autoQuest = value
    end)
    createToggle(mainScroll, "Bring Mobs", function()
        return CONFIG.farm.bringMobs
    end, function(value)
        CONFIG.farm.bringMobs = value
    end)
    createSlider(mainScroll, "Attack Speed", 0.05, 0.6, function()
        return CONFIG.farm.attackSpeed
    end, function(value)
        CONFIG.farm.attackSpeed = value
    end, 0.01)
    createSlider(mainScroll, "Farm Distance", 100, 2000, function()
        return CONFIG.farm.maxDistance
    end, function(value)
        CONFIG.farm.maxDistance = value
    end, 50)
    createSectionLabel(mainScroll, "Loot")
    createToggle(mainScroll, "Chest Farm", function()
        return CONFIG.loot.chestFarm
    end, function(value)
        CONFIG.loot.chestFarm = value
    end)
    createToggle(mainScroll, "Fruit Sniper", function()
        return CONFIG.loot.fruitSniper
    end, function(value)
        CONFIG.loot.fruitSniper = value
    end)

    -- PAGE: COMBAT
    local combatScroll = newPage("Combat")
    createSectionLabel(combatScroll, "Chiến đấu")
    createToggle(combatScroll, "Auto Stats", function()
        return CONFIG.stats.enabled
    end, function(value)
        CONFIG.stats.enabled = value
    end)
    local statButton = createButton(combatScroll, "Stat: " .. CONFIG.stats.stat, 32, function()
        local index = 1
        for i = 1, #STAT_ORDER do
            if STAT_ORDER[i] == CONFIG.stats.stat then
                index = i
                break
            end
        end
        index = index % #STAT_ORDER + 1
        CONFIG.stats.stat = STAT_ORDER[index]
        statButton.Text = "Stat: " .. CONFIG.stats.stat
        Notify.push("Cộng điểm vào " .. CONFIG.stats.stat, true)
    end, true)
    createButton(combatScroll, "Cộng 1 điểm ngay", 32, function()
        invoke("AddPoint", CONFIG.stats.stat, 1)
        Notify.push("Đã cộng 1 điểm " .. CONFIG.stats.stat, true)
    end)
    createButton(combatScroll, "Bật toàn bộ farm", 32, function()
        CONFIG.farm.enabled = true
        CONFIG.farm.autoQuest = true
        local farmToggle = UI.toggles["Auto Farm"]
        if farmToggle then
            farmToggle.set(true)
        end
        local questToggle = UI.toggles["Auto Quest"]
        if questToggle then
            questToggle.set(true)
        end
        Notify.push("Auto Farm + Auto Quest ON", true)
    end, true)

    -- PAGE: ESP
    local espScroll = newPage("ESP")
    createSectionLabel(espScroll, "Hiển thị")
    createToggle(espScroll, "ESP Enemies", function()
        return CONFIG.esp.enemies
    end, function(value)
        CONFIG.esp.enemies = value
    end)
    createToggle(espScroll, "ESP Chests", function()
        return CONFIG.esp.chests
    end, function(value)
        CONFIG.esp.chests = value
    end)
    createToggle(espScroll, "ESP Fruits", function()
        return CONFIG.esp.fruits
    end, function(value)
        CONFIG.esp.fruits = value
    end)
    createButton(espScroll, "Xoá toàn bộ ESP", 30, function()
        clearESP()
        Notify.push("Đã xoá ESP", true)
    end, true)

    -- PAGE: TELEPORT
    local tpScroll = newPage("Teleport")
    createSectionLabel(tpScroll, "Đảo")
    local islandNames = {}
    for islandName in pairs(CONFIG.waypoints) do
        islandNames[#islandNames + 1] = islandName
    end
    table.sort(islandNames)
    for _, islandName in ipairs(islandNames) do
        createButton(tpScroll, islandName, 26, function()
            travelTo(islandName)
            Notify.push("Teleport: " .. islandName, true)
        end)
    end
    pcall(function()
        local layout = UI.pages["Teleport"].Scroll.UIListLayout
        tpScroll.CanvasSize = UDim2.new(0, 0, 0, #islandNames * 32 + 40)
    end)

    -- PAGE: SETTINGS
    local settingsScroll = newPage("Settings")
    createSectionLabel(settingsScroll, "Nhân vật")
    createToggle(settingsScroll, "Speed Hack", function()
        return CONFIG.player.speedEnabled
    end, function(value)
        CONFIG.player.speedEnabled = value
    end)
    createSlider(settingsScroll, "WalkSpeed", 16, 200, function()
        return CONFIG.player.walkSpeed
    end, function(value)
        CONFIG.player.walkSpeed = value
    end, 1)
    createToggle(settingsScroll, "Jump Boost", function()
        return CONFIG.player.jumpEnabled
    end, function(value)
        CONFIG.player.jumpEnabled = value
    end)
    createSlider(settingsScroll, "JumpPower", 50, 300, function()
        return CONFIG.player.jumpPower
    end, function(value)
        CONFIG.player.jumpPower = value
    end, 1)
    createSectionLabel(settingsScroll, "Hệ thống")
    createToggle(settingsScroll, "Thông báo", function()
        return CONFIG.notify
    end, function(value)
        CONFIG.notify = value
    end)
    createButton(settingsScroll, "Unload script", 30, function()
        state.running = false
        safe(function()
            if UI.screen then
                UI.screen:Destroy()
            end
        end)
    end, true)

    -- Sidebar tabs
    local tabOrder = { "Main", "Combat", "ESP", "Teleport", "Settings" }
    local tabLabels = { Main = "Trang chính", Combat = "Chiến đấu", ESP = "ESP", Teleport = "Teleport", Settings = "Cài đặt" }

    local function selectTab(name)
        for pageName, page in pairs(UI.pages) do
            page.Visible = pageName == name
        end
        for tabName, button in pairs(UI.tabButtons) do
            button.BackgroundColor3 = tabName == name and THEME.panel2 or THEME.panel
            button.TextColor3 = tabName == name and THEME.accent2 or THEME.muted
        end
        UI.activeTab = name
    end

    for index, name in ipairs(tabOrder) do
        local tab = create("TextButton", {
            Name = "Tab" .. name,
            Size = UDim2.new(1, -12, 0, 30),
            Position = UDim2.new(0, 6, 0, 6 + (index - 1) * 34),
            BackgroundColor3 = THEME.panel,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            TextSize = 12,
            TextColor3 = THEME.muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = "  " .. tabLabels[name],
            Parent = sidebar,
        })
        corner(tab, 6)
        tab.MouseButton1Click:Connect(function()
            selectTab(name)
        end)
        UI.tabButtons[name] = tab
    end
    selectTab("Main")

    -- Kéo cửa sổ
    local dragging = false
    local dragStart, startPos = nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = window.Position
        end
    end)
    header.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    if UserInputService then
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or not dragStart then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStart
                safe(function()
                    window.Position = UDim2.new(
                        startPos.X.Scale,
                        startPos.X.Offset + delta.X,
                        startPos.Y.Scale,
                        startPos.Y.Offset + delta.Y
                    )
                end)
            end
        end)
    end

    return window
end

--=========================== FLOAT BUTTON ====================
local function buildFloatButton()
    local parent = guiParent()
    if not parent then
        return nil
    end

    local button = create("ImageButton", {
        Name = "TranPhat710Toggle",
        Size = UDim2.new(0, 48, 0, 48),
        Position = UDim2.new(0, 18, 0.5, -24),
        BackgroundColor3 = THEME.panel2,
        Image = UI.iconAsset or "",
        ImageTransparency = UI.iconAsset and 0 or 1,
        AutoButtonColor = false,
        Parent = parent,
    })
    corner(button, 24)
    stroke(button, THEME.accent, 1.5, 0.15)
    gradient(button, THEME.accent, THEME.accent2, 45)

    local fallback = create("TextLabel", {
        Name = "Fallback",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBlack,
        TextSize = 16,
        TextColor3 = THEME.text,
        Text = "TP",
        TextTransparency = UI.iconAsset and 1 or 0,
        Parent = button,
    })

    local dragging = false
    local dragStart, startPos = nil, nil
    local moved = false

    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = input.Position
            startPos = button.Position
        end
    end)

    button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            if not moved and UI.window then
                UI.window.Visible = not UI.window.Visible
            end
        end
    end)

    if UserInputService then
        UserInputService.InputChanged:Connect(function(input)
            if not dragging or not dragStart then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch then
                local delta = input.Position - dragStart
                if math.abs(delta.X) > 3 or math.abs(delta.Y) > 3 then
                    moved = true
                end
                safe(function()
                    button.Position = UDim2.new(
                        startPos.X.Scale,
                        startPos.X.Offset + delta.X,
                        startPos.Y.Scale,
                        startPos.Y.Offset + delta.Y
                    )
                end)
            end
        end)
    end

    UI.floatButton = button
    return button
end

--=============================================================
-- 9. HOTKEY
--=============================================================
local function bindHotkey()
    if not UserInputService then
        return
    end
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then
            return
        end
        if input.KeyCode == Enum.KeyCode.RightControl and UI.window then
            UI.window.Visible = not UI.window.Visible
        end
    end)
end

--=============================================================
-- 10. VÒNG LẶP
--=============================================================
local function startLoops()
    task.spawn(function()
        while state.running do
            task.wait(CONFIG.loopDelay)
            safe(farmTick)
            if CONFIG.farm.bringMobs then
                safe(bringMobs)
            end
        end
    end)

    task.spawn(function()
        while state.running do
            task.wait(0.5)
            safe(espTick)
        end
    end)

    task.spawn(function()
        while state.running do
            task.wait(1)
            safe(questTick)
            safe(chestFarmTick)
            safe(fruitSniperTick)
            safe(statsTick)
        end
    end)

    task.spawn(function()
        while state.running do
            task.wait(1)
            safe(playerTick)
            if UI.statusLabel then
                local minutes = math.floor((now() - state.startedAt) / 60)
                local seconds = math.floor((now() - state.startedAt) % 60)
                UI.statusLabel.Text = string.format(
                    "Lv %d • %d quái • %d kill • %02d:%02d",
                    getLevel(),
                    #collectEnemies(),
                    state.kills,
                    minutes,
                    seconds
                )
            end
        end
    end)
end

--=============================================================
-- 11. KHỞI ĐỘNG
--=============================================================
local Hub = {
    name = CONFIG.branding.name,
    config = CONFIG,
    quests = QUEST_LIST,
    state = state,
    ui = UI,
    icon = {
        asset = nil,
        error = nil,
        data = nil,
    },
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
        base64decode = base64decode,
    },
    notify = function(text, positive)
        Notify.push(text, positive)
    end,
    buildWindow = buildWindow,
    buildFloatButton = buildFloatButton,
    startLoops = startLoops,
    selectTab = function(name)
        for pageName, page in pairs(UI.pages) do
            page.Visible = pageName == name
        end
    end,
}

local window = buildWindow()
Hub.icon.asset = UI.iconAsset
Hub.icon.error = UI.iconError
buildFloatButton()
bindHotkey()
startLoops()

task.delay(1, function()
    safe(function()
        Notify.push(CONFIG.branding.name .. " loaded • keyless", true)
    end)
end)

return Hub