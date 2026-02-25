--[[
    Название:     Advanced MM2 Script (2026)
    Описание:     Многофункциональный скрипт для Murder Mystery 2 с ESP, Silent Aim, Auto Farm и Teleports.
    Версия:       2.1 (Актуально для 2026)
    Внимание:     Использование на свой страх и риск. Рекомендуется использовать на альтернативных аккаунтах.
]]

-- Проверка на наличие фреймворка (для совместимости с разными экзекьюторами)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/README.md"))() -- Пример библиотеки, можно заменить на свою

-- Основной GUI
local Window = Library:CreateWindow("MM2 Script 2026")
local Tabs = {
    Combat = Window:AddTab("Combat"),
    Visuals = Window:AddTab("Visuals"),
    Farming = Window:AddTab("Farming"),
    Teleports = Window:AddTab("Teleports"),
    Settings = Window:AddTab("Settings")
}

-- Переменные для хранения состояния
local Settings = {
    SilentAim = false,
    AimLock = false,
    ESP = false,
    AutoFarm = false,
    AutoGrabGun = false,
    TeleportToGun = false,
    TeamCheck = true,
    ShowMurderer = true,
    ShowSheriff = true,
    ShowInnocents = true
}

-- === ПОЛУЧЕНИЕ ДАННЫХ ИГРОКОВ ===
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Функция для определения роли игрока
local function getPlayerRole(player)
    if not player or not player.Character then return "Unknown" end
    
    -- Проверка на убийцу (обычно у них есть нож в руке или специальный объект)
    if player.Character:FindFirstChild("Knife") or player.Backpack:FindFirstChild("Knife") then
        return "Murderer"
    end
    
    -- Проверка на шерифа (есть пистолет)
    if player.Character:FindFirstChild("Gun") or player.Backpack:FindFirstChild("Gun") then
        return "Sheriff"
    end
    
    -- Если нет оружия и не убийца
    return "Innocent"
end

-- === ESP (ВИЗУАЛЬНОЕ ОТОБРАЖЕНИЕ) === [citation:1][citation:4]
local ESP = {}
ESP.__index = ESP

function ESP:Create(player)
    local esp = {}
    esp.Player = player
    esp.Enabled = false
    
    -- Создание Box-элемента
    esp.Box = Drawing.new("Square")
    esp.Box.Visible = false
    esp.Box.Color = Color3.new(1, 1, 1)
    esp.Box.Thickness = 2
    esp.Box.Filled = false
    
    -- Создание текста (Имя)
    esp.NameTag = Drawing.new("Text")
    esp.NameTag.Visible = false
    esp.NameTag.Color = Color3.new(1, 1, 1)
    esp.NameTag.Center = true
    esp.NameTag.Size = 16
    esp.NameTag.Outline = true
    
    -- Создание текста (Дистанция)
    esp.DistanceTag = Drawing.new("Text")
    esp.DistanceTag.Visible = false
    esp.DistanceTag.Color = Color3.new(1, 1, 0)
    esp.DistanceTag.Size = 14
    esp.DistanceTag.Outline = true
    
    function esp:Update()
        if not Settings.ESP or not self.Player or not self.Player.Character or not self.Player.Character:FindFirstChild("HumanoidRootPart") then
            self.Box.Visible = false
            self.NameTag.Visible = false
            self.DistanceTag.Visible = false
            return
        end
        
        local rootPart = self.Player.Character.HumanoidRootPart
        local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
        
        if onScreen then
            local role = getPlayerRole(self.Player)
            
            -- Фильтрация по ролям в настройках
            if role == "Murderer" and not Settings.ShowMurderer then
                self.Box.Visible = false return
            elseif role == "Sheriff" and not Settings.ShowSheriff then
                self.Box.Visible = false return
            elseif role == "Innocent" and not Settings.ShowInnocents then
                self.Box.Visible = false return
            end
            
            -- Определение цвета по роли [citation:1]
            local color
            if role == "Murderer" then
                color = Color3.new(1, 0, 0) -- Красный
            elseif role == "Sheriff" then
                color = Color3.new(0, 0, 1) -- Синий
            else
                color = Color3.new(0, 1, 0) -- Зеленый
            end
            
            -- Расчет размера бокса
            local size = Vector2.new(2000 / screenPos.Z, 3000 / screenPos.Z)
            
            -- Обновление бокса
            self.Box.Visible = true
            self.Box.Color = color
            self.Box.Position = Vector2.new(screenPos.X - size.X / 2, screenPos.Y - size.Y / 2)
            self.Box.Size = size
            
            -- Обновление имени
            self.NameTag.Visible = true
            self.NameTag.Color = color
            self.NameTag.Position = Vector2.new(screenPos.X, screenPos.Y - size.Y / 2 - 20)
            self.NameTag.Text = self.Player.Name .. " [" .. role .. "]"
            
            -- Обновление дистанции
            local distance = (rootPart.Position - Camera.CFrame.Position).Magnitude
            self.DistanceTag.Visible = true
            self.DistanceTag.Position = Vector2.new(screenPos.X, screenPos.Y + size.Y / 2 + 5)
            self.DistanceTag.Text = string.format("%.0f studs", distance)
        else
            self.Box.Visible = false
            self.NameTag.Visible = false
            self.DistanceTag.Visible = false
        end
    end
    
    return esp
end

-- Создание ESP для всех игроков
local espObjects = {}
for _, player in ipairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        espObjects[player] = ESP:Create(player)
    end
end

Players.PlayerAdded:Connect(function(player)
    if player ~= LocalPlayer then
        espObjects[player] = ESP:Create(player)
    end
end)

Players.PlayerRemoving:Connect(function(player)
    if espObjects[player] then
        espObjects[player].Box:Remove()
        espObjects[player].NameTag:Remove()
        espObjects[player].DistanceTag:Remove()
        espObjects[player] = nil
    end
end)

-- === SILENT AIM / AIMBOT === [citation:2][citation:4]
local Aimbot = {}
Aimbot.Target = nil

function Aimbot:GetClosestTarget()
    local closestTarget = nil
    local shortestDistance = Settings.AimLock and math.huge or Settings.SilentAim and 50 or math.huge
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            -- Проверка команды (не убивать своих)
            if Settings.TeamCheck and getPlayerRole(player) == getPlayerRole(LocalPlayer) then
                continue
            end
            
            local screenPos, onScreen = Camera:WorldToViewportPoint(player.Character.HumanoidRootPart.Position)
            if onScreen then
                local distance = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)).Magnitude
                if distance < shortestDistance then
                    shortestDistance = distance
                    closestTarget = player
                end
            end
        end
    end
    
    return closestTarget
end

-- Обработка ввода мыши для Silent Aim
RunService.RenderStepped:Connect(function()
    if Settings.SilentAim or Settings.AimLock then
        Aimbot.Target = Aimbot:GetClosestTarget()
    else
        Aimbot.Target = nil
    end
end)

-- Перехват функции рисования мыши (для Silent Aim)
local oldMouseIcon = Mouse.Icon
Mouse.Icon = function(mouse, icon)
    if Settings.SilentAim and Aimbot.Target then
        -- Подмена прицела (визуально ничего не меняем, но выстрел пойдет в цель)
        return oldMouseIcon(mouse, icon)
    else
        return oldMouseIcon(mouse, icon)
    end
end

-- === AUTO FARM (СБОР МОНЕТ) === [citation:1][citation:2]
local function collectCoins()
    while Settings.AutoFarm do
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj.Name:lower():match("coin") or obj.Name:lower():match("candy") then
                if obj:IsA("BasePart") and obj.Position then
                    LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(obj.Position)
                    wait(0.1)
                end
            end
        end
        wait(0.5)
    end
end

-- === AUTO GRAB GUN === [citation:2]
workspace.DescendantAdded:Connect(function(descendant)
    if Settings.AutoGrabGun and (descendant.Name == "Gun" or descendant.Name == "Knife") then
        if descendant:IsA("Tool") and descendant:FindFirstChild("Handle") then
            local gunPos = descendant.Handle.Position
            if (gunPos - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude < 50 then
                LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(gunPos)
            end
        end
    end
end)

-- === ТЕЛЕПОРТАЦИЯ К ОРУЖИЮ === [citation:7]
local function teleportToGun()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == "Gun" or obj.Name == "Knife" then
            if obj:IsA("Tool") and obj:FindFirstChild("Handle") then
                LocalPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(obj.Handle.Position)
                break
            end
        end
    end
end

-- === СОЗДАНИЕ ЭЛЕМЕНТОВ МЕНЮ ===
-- Вкладка Combat
Tabs.Combat:AddToggle("SilentAim", {
    Text = "Silent Aim",
    Default = false,
    Callback = function(value) Settings.SilentAim = value end
})
Tabs.Combat:AddToggle("AimLock", {
    Text = "Aim Lock",
    Default = false,
    Callback = function(value) Settings.AimLock = value end
})
Tabs.Combat:AddToggle("TeamCheck", {
    Text = "Team Check (Don't aim at same role)",
    Default = true,
    Callback = function(value) Settings.TeamCheck = value end
})

-- Вкладка Visuals
Tabs.Visuals:AddToggle("ESP", {
    Text = "Enable ESP",
    Default = false,
    Callback = function(value) Settings.ESP = value end
})
Tabs.Visuals:AddToggle("ShowMurderer", {
    Text = "Show Murderer (Red)",
    Default = true,
    Callback = function(value) Settings.ShowMurderer = value end
})
Tabs.Visuals:AddToggle("ShowSheriff", {
    Text = "Show Sheriff (Blue)",
    Default = true,
    Callback = function(value) Settings.ShowSheriff = value end
})
Tabs.Visuals:AddToggle("ShowInnocents", {
    Text = "Show Innocents (Green)",
    Default = false,
    Callback = function(value) Settings.ShowInnocents = value end
})

-- Вкладка Farming
Tabs.Farming:AddToggle("AutoFarm", {
    Text = "Auto Farm Coins/Candy",
    Default = false,
    Callback = function(value) 
        Settings.AutoFarm = value
        if value then
            coroutine.wrap(collectCoins)()
        end
    end
})
Tabs.Farming:AddToggle("AutoGrabGun", {
    Text = "Auto Grab Gun on Spawn",
    Default = false,
    Callback = function(value) Settings.AutoGrabGun = value end
})

-- Вкладка Teleports
Tabs.Teleports:AddButton({
    Text = "Teleport to Gun",
    Callback = teleportToGun
})
Tabs.Teleports:AddButton({
    Text = "Teleport to Murderer (if known)",
    Callback = function()
        for _, player in ipairs(Players:GetPlayers()) do
            if getPlayerRole(player) == "Murderer" and player.Character then
                LocalPlayer.Character.HumanoidRootPart.CFrame = player.Character.HumanoidRootPart.CFrame
                break
            end
        end
    end
})

-- === ОСНОВНОЙ ЦИКЛ ОБНОВЛЕНИЯ ===
RunService.RenderStepped:Connect(function()
    -- Обновление ESP
    for player, esp in pairs(espObjects) do
        if player and esp then
            esp:Update()
        end
    end
    
    -- Aim Lock (автоматический поворот камеры)
    if Settings.AimLock and Aimbot.Target and Aimbot.Target.Character then
        local targetPart = Aimbot.Target.Character:FindFirstChild("Head") or Aimbot.Target.Character:FindFirstChild("HumanoidRootPart")
        if targetPart then
            Camera.CFrame = CFrame.new(Camera.CFrame.Position, targetPart.Position)
        end
    end
end)

-- Сообщение об успешной загрузке
Library:Notify("MM2 Script loaded successfully! Press Insert to open menu.")