-- ============================================
-- RIVALS МЕНЮ - ВСЕ ФУНКЦИИ ВКЛЮЧЕНЫ СРАЗУ
-- ============================================

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Camera = workspace.CurrentCamera
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

-- ============================================
-- НАСТРОЙКИ (ВСЁ ВКЛЮЧЕНО ПО УМОЛЧАНИЮ)
-- ============================================
local Settings = {
    -- Запросы
    autoQueue = true,
    autoVote = true,
    autoPickWeapons = true,
    
    -- Aimbot
    aimbotEnabled = true,
    aimbotDistance = 300,
    aimbotSmoothness = 0.7,
    aimbotTargetPart = "Head",
    aimbotIgnoreWalls = true,
    
    -- Triggerbot
    triggerbotEnabled = true,
    currentTriggerDelay = 150,
    
    -- Teleport Cycle
    tpCycleEnabled = true,
}

-- ============================================
-- ПЕРЕМЕННЫЕ ДЛЯ ПОТОКОВ
-- ============================================
local RunningThreads = {}
local StopFlags = {}

-- ============================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ============================================
local function updateStatus(text) 
    print("[Rivals] " .. text) 
end

-- БЕЗ TEAM CHECK - ВСЕ ИГРОКИ КРОМЕ СЕБЯ СЧИТАЮТСЯ ВРАГАМИ
local function isEnemy(targetPlayer)
    if targetPlayer == player then return false end
    return true
end

local function canSee(targetPart)
    if Settings.aimbotIgnoreWalls then return true end
    local origin = Camera.CFrame.Position
    local direction = (targetPart.Position - origin).Unit * 1000
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = {character, Camera}
    params.FilterType = Enum.RaycastFilterType.Blacklist
    local result = Workspace:Raycast(origin, direction, params)
    if result and result.Instance then
        local hitChar = result.Instance:FindFirstAncestorOfClass("Model")
        if hitChar and hitChar == targetPart.Parent then return true end
        return false
    end
    return true
end

local function getTargetPart(char)
    if Settings.aimbotTargetPart == "Head" then 
        return char:FindFirstChild("Head")
    else 
        return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") 
    end
end

local function findBestTarget()
    if not character or not character:FindFirstChild("HumanoidRootPart") then 
        return nil, nil 
    end
    
    local myPos = character.HumanoidRootPart.Position
    local candidates = {}
    
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Character and isEnemy(other) then
            local targetChar = other.Character
            local hum = targetChar:FindFirstChild("Humanoid")
            if hum and hum.Health > 0 then
                local part = getTargetPart(targetChar)
                if part and canSee(part) then
                    local dist = (part.Position - myPos).Magnitude
                    if dist <= Settings.aimbotDistance then
                        table.insert(candidates, {
                            player = other, 
                            part = part, 
                            dist = dist, 
                            health = hum.Health
                        })
                    end
                end
            end
        end
    end
    
    if #candidates == 0 then 
        return nil, nil 
    end
    
    table.sort(candidates, function(a, b) 
        return a.dist < b.dist 
    end)
    local best = candidates[1]
    return best.player, best.part
end

-- ============================================
-- 1. ВКЛАДКА "ЗАПРОСЫ" (ИЗ РАБОЧЕГО КОДА)
-- ============================================

-- 1.1 АВТОПОДКЛЮЧЕНИЕ 1v1
function ToggleAutoQueue(state)
    Settings.autoQueue = state
    
    if state then
        StopFlags.autoQueue = false
        RunningThreads.autoQueue = spawn(function()
            while not StopFlags.autoQueue do
                pcall(function()
                    local args = {[1] = "1v1"}
                    game:GetService("ReplicatedStorage").Remotes.Matchmaking.JoinQueue:InvokeServer(unpack(args))
                    updateStatus("Запрос 1v1 отправлен")
                end)
                wait(1.1)
            end
        end)
    else
        StopFlags.autoQueue = true
        if RunningThreads.autoQueue then
            coroutine.close(RunningThreads.autoQueue)
            RunningThreads.autoQueue = nil
        end
    end
end

-- 1.2 ВЫБОР КАРТЫ ARENA
function ToggleAutoVote(state)
    Settings.autoVote = state
    
    if state then
        StopFlags.autoVote = false
        RunningThreads.autoVote = spawn(function()
            while not StopFlags.autoVote do
                pcall(function()
                    local args = {[1] = "Arena"}
                    game:GetService("ReplicatedStorage").Remotes.Duels.VoteMap:FireServer(unpack(args))
                    updateStatus("Голос за Arena отправлен")
                end)
                wait(0.5)
            end
        end)
    else
        StopFlags.autoVote = true
        if RunningThreads.autoVote then
            coroutine.close(RunningThreads.autoVote)
            RunningThreads.autoVote = nil
        end
    end
end

-- 1.3 АВТОВЫБОР SHOTGUN (РАБОЧИЙ ПУТЬ ИЗ ВАШЕГО КОДА)
function ToggleAutoPickWeapons(state)
    Settings.autoPickWeapons = state
    
    if state then
        StopFlags.autoPickWeapons = false
        RunningThreads.autoPickWeapons = spawn(function()
            while not StopFlags.autoPickWeapons do
                pcall(function()
                    -- ТОЧНО РАБОТАЕТ - путь из вашего кода с заменой Assault Rifle на Shotgun
                    local args = {
                        [1] = {
                            [1] = "Shotgun",
                            [2] = "Handgun",
                            [3] = "Fists",
                            [4] = "Grenade"
                        }
                    }
                    game:GetService("ReplicatedStorage").Remotes.Replication.Fighter.PickWeapons:FireServer(unpack(args))
                    updateStatus("✅ Выбран Shotgun!")
                end)
                wait(1.1)
            end
        end)
    else
        StopFlags.autoPickWeapons = true
        if RunningThreads.autoPickWeapons then
            coroutine.close(RunningThreads.autoPickWeapons)
            RunningThreads.autoPickWeapons = nil
        end
    end
end

-- ============================================
-- 2. ВКЛАДКА "БОЕВЫЕ"
-- ============================================

-- 2.1 AIMBOT
local aimTarget = nil
local aimbotConnection, cameraConnection

local function aimAt(part)
    if not Camera or not part then return end
    local newCFrame = CFrame.lookAt(Camera.CFrame.Position, part.Position)
    Camera.CFrame = Camera.CFrame:Lerp(newCFrame, Settings.aimbotSmoothness)
end

function startAimbot()
    if aimbotConnection then aimbotConnection:Disconnect() end
    if cameraConnection then cameraConnection:Disconnect() end
    
    aimbotConnection = RunService.Heartbeat:Connect(function()
        if Settings.aimbotEnabled then
            local _, part = findBestTarget()
            if part then 
                aimAt(part)
                aimTarget = part
            else 
                aimTarget = nil 
            end
        end
    end)
end

local function toggleAimbot(s)
    Settings.aimbotEnabled = s
    if s then 
        startAimbot() 
    else 
        if aimbotConnection then aimbotConnection:Disconnect() end
        if cameraConnection then cameraConnection:Disconnect() end
        aimTarget = nil
    end
end

-- 2.2 TRIGGERBOT
local triggerbotConnection, lastShot = nil, 0

local function getTargetFromCam()
    local mousePos = UserInputService:GetMouseLocation()
    local ray = Camera:ScreenPointToRay(mousePos.X, mousePos.Y)
    local params = RaycastParams.new()
    params.FilterDescendantsInstances = {character, Camera}
    params.FilterType = Enum.RaycastFilterType.Blacklist
    local res = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    
    if res and res.Instance then
        local char = res.Instance:FindFirstAncestorOfClass("Model")
        if char and char:FindFirstChild("Humanoid") then
            local plr = Players:GetPlayerFromCharacter(char)
            if plr and isEnemy(plr) then 
                return plr 
            end
        end
    end
    return nil
end

function startTriggerbot()
    if triggerbotConnection then triggerbotConnection:Disconnect() end
    
    triggerbotConnection = RunService.Heartbeat:Connect(function()
        if not Settings.triggerbotEnabled then return end
        
        local now = tick() * 1000
        if now - lastShot < Settings.currentTriggerDelay then return end
        
        local target = getTargetFromCam()
        if target then
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
            task.wait()
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
            lastShot = tick() * 1000
        end
    end)
end

local function toggleTriggerbot(s)
    Settings.triggerbotEnabled = s
    if s then 
        startTriggerbot() 
    else 
        if triggerbotConnection then 
            triggerbotConnection:Disconnect() 
        end
    end
end

-- 2.3 ЦИКЛИЧЕСКИЙ ТЕЛЕПОРТ (10 стад над врагом 0.5с → 1000 стад над врагом 1с)
local tpCycleConnection = nil
local tpRunning = false

local function getNearestEnemy()
    if not character then return nil end
    local myRoot = character:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end
    
    local nearest, nearestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and isEnemy(plr) then
            local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character and plr.Character:FindFirstChild("Humanoid")
            if root and hum and hum.Health > 0 then
                local dist = (root.Position - myRoot.Position).Magnitude
                if dist < nearestDist then
                    nearestDist = dist
                    nearest = root
                end
            end
        end
    end
    return nearest
end

local function teleportCycle()
    tpRunning = true
    
    while tpRunning and Settings.tpCycleEnabled do
        local target = getNearestEnemy()
        if not target then 
            wait(0.1)
            continue 
        end
        
        local myRoot = character and character:FindFirstChild("HumanoidRootPart")
        if not myRoot then 
            wait(0.1)
            continue 
        end
        
        local targetPos = target.Position
        
        -- Режим 1: 10 стад над врагом (0.5 сек)
        myRoot.CFrame = CFrame.new(targetPos + Vector3.new(0, 10, 0), targetPos)
        wait(0.5)
        
        -- Проверяем, не отключили ли функцию
        if not tpRunning or not Settings.tpCycleEnabled then break end
        
        -- Обновляем цель
        target = getNearestEnemy()
        if not target then 
            wait(0.1)
            continue 
        end
        
        myRoot = character and character:FindFirstChild("HumanoidRootPart")
        if not myRoot then 
            wait(0.1)
            continue 
        end
        
        targetPos = target.Position
        
        -- Режим 2: 1000 стад над врагом (1 сек)
        myRoot.CFrame = CFrame.new(targetPos + Vector3.new(0, 1000, 0), targetPos)
        wait(1)
    end
    
    tpRunning = false
end

local function startTeleportCycle()
    if tpCycleConnection then 
        coroutine.close(tpCycleConnection)
        tpCycleConnection = nil
    end
    tpRunning = false
    tpCycleConnection = coroutine.create(teleportCycle)
    coroutine.resume(tpCycleConnection)
end

local function stopTeleportCycle()
    tpRunning = false
    if tpCycleConnection then
        coroutine.close(tpCycleConnection)
        tpCycleConnection = nil
    end
end

local function toggleTeleportCycle(state)
    Settings.tpCycleEnabled = state
    if state then 
        startTeleportCycle() 
    else 
        stopTeleportCycle() 
    end
end

-- ============================================
-- GUI МЕНЮ (FLUENT)
-- ============================================
local Window = Fluent:CreateWindow({
    Title = "Rivals Menu",
    SubTitle = "Все функции ВКЛЮЧЕНЫ",
    TabWidth = 120,
    Size = UDim2.fromOffset(480, 480),
    Acrylic = false,
    MinimizeKey = Enum.KeyCode.RightShift
})

-- ============================================
-- ВКЛАДКА 1: ЗАПРОСЫ
-- ============================================
local RequestsTab = Window:AddTab({ Title = "Запросы", Icon = "send" })

local reqSec = RequestsTab:AddSection("Автоматические запросы")

reqSec:AddToggle("autoQueue", {
    Title = "Автоподключение 1v1",
    Description = "Автоматически ищет матч 1 на 1",
    Default = true,
    Callback = ToggleAutoQueue
})

reqSec:AddToggle("autoVote", {
    Title = "Автоголосование за карту Arena",
    Description = "Автоматически голосует за карту Arena",
    Default = true,
    Callback = ToggleAutoVote
})

reqSec:AddToggle("autoPickWeapons", {
    Title = "Автовыбор Shotgun",
    Description = "Выбирает дробовик (рабочий путь из вашего кода)",
    Default = true,
    Callback = ToggleAutoPickWeapons
})

-- Информация
reqSec:AddParagraph({
    Title = "Информация",
    Content = "Все функции ВКЛЮЧЕНЫ по умолчанию!\nОтключайте ненужные вручную."
})

-- ============================================
-- ВКЛАДКА 2: БОЕВЫЕ
-- ============================================
local CombatTab = Window:AddTab({ Title = "Боевые", Icon = "crosshair" })

-- Aimbot секция
local aimSec = CombatTab:AddSection("Aimbot")

aimSec:AddToggle("aimbotToggle", {
    Title = "Aimbot",
    Description = "Наводит на ближайшего врага",
    Default = true,
    Callback = toggleAimbot
})

aimSec:AddSlider("aimbotDistSlider", {
    Title = "Дистанция",
    Min = 10,
    Max = 10000,
    Default = 300,
    Rounding = 0,
    Callback = function(v) Settings.aimbotDistance = v end
})

aimSec:AddSlider("aimbotStrengthSlider", {
    Title = "Сглаживание",
    Min = 0.1,
    Max = 1,
    Default = 0.7,
    Precision = 2,
    Rounding = 2,
    Callback = function(v) Settings.aimbotSmoothness = v end
})

aimSec:AddDropdown("aimPartDropdown", {
    Title = "Часть тела",
    Values = { "Head", "Torso" },
    Default = 1,
    Callback = function(v) Settings.aimbotTargetPart = v end
})

aimSec:AddToggle("wallCheckToggle", {
    Title = "Проверка стен",
    Default = true,
    Callback = function(v) Settings.aimbotIgnoreWalls = v end
})

-- Triggerbot секция
local trigSec = CombatTab:AddSection("Triggerbot")

trigSec:AddToggle("triggerbotToggle", {
    Title = "Triggerbot",
    Description = "Автострельба при наведении на врага",
    Default = true,
    Callback = toggleTriggerbot
})

trigSec:AddSlider("triggerDelaySlider", {
    Title = "Задержка (мс)",
    Min = 50,
    Max = 500,
    Default = 150,
    Rounding = 0,
    Callback = function(v) Settings.currentTriggerDelay = v end
})

-- Teleport секция
local tpSec = CombatTab:AddSection("Циклический Телепорт")

tpSec:AddToggle("tpCycleToggle", {
    Title = "Циклический Телепорт",
    Description = "10 стад над врагом (0.5с) ↔ 1000 стад над врагом (1с)",
    Default = true,
    Callback = toggleTeleportCycle
})

tpSec:AddParagraph({
    Title = "Режимы телепорта",
    Content = "Режим 1: 10 стад над врагом (0.5 сек)\nРежим 2: 1000 стад над врагом (1 сек)\nЦикл повторяется бесконечно"
})

-- ============================================
-- АВТОМАТИЧЕСКИЙ ЗАПУСК ВСЕХ ФУНКЦИЙ
-- ============================================
local function startAllFunctions()
    print("🚀 ЗАПУСК ВСЕХ ФУНКЦИЙ...")
    
    -- Запросы
    ToggleAutoQueue(true)
    ToggleAutoVote(true)
    ToggleAutoPickWeapons(true)
    
    -- Боевые
    toggleAimbot(true)
    toggleTriggerbot(true)
    toggleTeleportCycle(true)
    
    print("✅ ВСЕ ФУНКЦИИ ЗАПУЩЕНЫ!")
    updateStatus("🔥 ВСЕ ФУНКЦИИ ВКЛЮЧЕНЫ!")
end

-- ============================================
-- КЛАВИША ДЛЯ ОТКРЫТИЯ МЕНЮ
-- ============================================
local windowVisible = true
UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.RightShift then
        windowVisible = not windowVisible
        Window:SetVisible(windowVisible)
    end
end)

-- ============================================
-- ОБРАБОТЧИК РЕСПАВНА
-- ============================================
player.CharacterAdded:Connect(function(newChar)
    character = newChar
    humanoid = newChar:WaitForChild("Humanoid")
    task.wait(0.5)
    
    if Settings.aimbotEnabled then startAimbot() end
    if Settings.triggerbotEnabled then startTriggerbot() end
    if Settings.tpCycleEnabled then startTeleportCycle() end
end)

-- ============================================
-- ЗАПУСК
-- ============================================
print("=========================================")
print("🔫 RIVALS МЕНЮ ЗАГРУЖЕНО!")
print("🔥 ВСЕ ФУНКЦИИ ВКЛЮЧЕНЫ ПО УМОЛЧАНИЮ!")
print("🔄 Right Shift - открыть меню")
print("✅ Автовыбор Shotgun - рабочий путь")
print("=========================================")

-- АВТОМАТИЧЕСКИ ЗАПУСКАЕМ ВСЕ ФУНКЦИИ
task.wait(1)
startAllFunctions()
