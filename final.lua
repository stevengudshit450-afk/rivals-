-- Venn Rivals Script with UI & password protection
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

-- CONFIG
local UI_PASSWORD = "subscribe to venn recap"
local UI_TITLE = "Venn Rivals"
local ESP_COLOR = Color3.new(1, 1, 1) -- white
local ESP_TRANSPARENCY = 0.5
local TELEPORT_DEBOUNCE_TIME = 1
local CROSSHAIR_SMOOTHNESS = 0.2

-- State
local teleportDebounce = false
local espObjects = {}
local crosshairGui = nil
local targetEnemy = nil
local featureToggles = {
ESP = true,
Crosshair = true,
Teleport = true,
}

local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ============================
-- Utility Functions
-- ============================
local function createEspForCharacter(character)
if espObjects[character] then return espObjects[character] end

local espFolder = Instance.new("Folder")  
espFolder.Name = "ESPFolder"  
espFolder.Parent = workspace  

for _, part in pairs(character:GetChildren()) do  
    if part:IsA("BasePart") then  
        local box = Instance.new("BoxHandleAdornment")  
        box.Adornee = part  
        box.AlwaysOnTop = true  
        box.ZIndex = 10  
        box.Size = part.Size  
        box.Transparency = ESP_TRANSPARENCY  
        box.Color3 = ESP_COLOR  
        box.Parent = espFolder  
    end  
end  

espObjects[character] = espFolder  
return espFolder  

end

local function removeEspForCharacter(character)
local espFolder = espObjects[character]
if espFolder then
espFolder:Destroy()
espObjects[character] = nil
end
end

local function updateEsp(character)
local espFolder = espObjects[character]
if not espFolder then return end
for _, adornment in pairs(espFolder:GetChildren()) do
if adornment:IsA("BoxHandleAdornment") and adornment.Adornee and adornment.Adornee.Parent == character then
adornment.Size = adornment.Adornee.Size
end
end
end

local function getClosestEnemy()
local closestDist = math.huge
local closestCharacter = nil
local localRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
if not localRoot then return nil end

for _, player in pairs(Players:GetPlayers()) do  
    if player ~= LocalPlayer and player.Character and player.Character:FindFirstChild("HumanoidRootPart") and player.Character:FindFirstChildOfClass("Humanoid") and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 then  
        local rootPart = player.Character.HumanoidRootPart  
        local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)  
        if onScreen then  
            local dist = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(Mouse.X, Mouse.Y)).Magnitude  
            if dist < closestDist then  
                closestDist = dist  
                closestCharacter = player.Character  
            end  
        end  
    end  
end  
return closestCharacter  

end

local function createCrosshair()
if crosshairGui then return end
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CrosshairGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = PlayerGui

local crosshair = Instance.new("Frame")  
crosshair.Name = "Crosshair"  
crosshair.Size = UDim2.new(0, 20, 0, 20)  
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)  
crosshair.Position = UDim2.new(0.5, 0, 0.5, 0)  
crosshair.BackgroundTransparency = 1  
crosshair.Parent = screenGui  

local lineThickness = 2  
local lineLength = 10  
local color = Color3.new(1, 0, 0)  

local function createLine(size, pos, rotation)  
    local line = Instance.new("Frame")  
    line.Size = size  
    line.Position = pos  
    line.BackgroundColor3 = color  
    line.BorderSizePixel = 0  
    line.AnchorPoint = Vector2.new(0.5, 0.5)  
    line.Rotation = rotation  
    line.Parent = crosshair  
end  

createLine(UDim2.new(0, lineLength, 0, lineThickness), UDim2.new(0.5, 0, 0, 0), 0)  
createLine(UDim2.new(0, lineThickness, 0, lineLength), UDim2.new(0, 0, 0.5, 0), 0)  

crosshairGui = screenGui  

end

local function updateCrosshairPosition(targetCharacter)
if not crosshairGui then return end
local crosshair = crosshairGui:FindFirstChild("Crosshair")
if not crosshair then return end
if not targetCharacter or not targetCharacter:FindFirstChild("HumanoidRootPart") then
local tween = TweenService:Create(crosshair, TweenInfo.new(CROSSHAIR_SMOOTHNESS), {Position = UDim2.new(0.5, 0, 0.5, 0)})
tween:Play()
return
end

local rootPart = targetCharacter.HumanoidRootPart  
local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)  
if onScreen then  
    local targetPos = UDim2.new(0, screenPos.X, 0, screenPos.Y)  
    local tween = TweenService:Create(crosshair, TweenInfo.new(CROSSHAIR_SMOOTHNESS), {Position = targetPos})  
    tween:Play()  
else  
    local tween = TweenService:Create(crosshair, TweenInfo.new(CROSSHAIR_SMOOTHNESS), {Position = UDim2.new(0.5, 0, 0.5, 0)})  
    tween:Play()  
end  

end

local function teleportToTarget(targetCharacter)
if teleportDebounce then return end
if not targetCharacter or not targetCharacter:FindFirstChild("HumanoidRootPart") then return end
local localChar = LocalPlayer.Character
if not localChar or not localChar:FindFirstChild("HumanoidRootPart") then return end

teleportDebounce = true  
local targetPos = targetCharacter.HumanoidRootPart.Position + Vector3.new(0, 3, 0)  
local tweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)  
local tween = TweenService:Create(localChar.HumanoidRootPart, tweenInfo, {CFrame = CFrame.new(targetPos)})  
tween:Play()  
tween.Completed:Connect(function() teleportDebounce = false end)  

end

-- ============================
-- UI Setup
-- ============================
local function promptPassword()
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PasswordGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = PlayerGui

local frame = Instance.new("Frame")  
frame.Size = UDim2.new(0, 300, 0, 150)  
frame.Position = UDim2.new(0.5, -150, 0.5, -75)  
frame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)  
frame.Parent = screenGui  

local textBox = Instance.new("TextBox")  
textBox.Size = UDim2.new(0, 280, 0, 50)  
textBox.Position = UDim2.new(0, 10, 0, 20)  
textBox.PlaceholderText = "Enter password..."  
textBox.Text = ""  
textBox.Parent = frame  

local submit = Instance.new("TextButton")  
submit.Size = UDim2.new(0, 280, 0, 50)  
submit.Position = UDim2.new(0, 10, 0, 80)  
submit.Text = "Submit"  
submit.Parent = frame  

local function checkPassword()  
    if textBox.Text == UI_PASSWORD then  
        screenGui:Destroy()  
    else  
        textBox.Text = ""  
        textBox.PlaceholderText = "Wrong password!"  
    end  
end  

submit.MouseButton1Click:Connect(checkPassword)  
textBox.FocusLost:Connect(function(enter)  
    if enter then checkPassword() end  
end)  

end

local function createMainUI()
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VennRivalsUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = PlayerGui

local frame = Instance.new("Frame")  
frame.Size = UDim2.new(0, 250, 0, 300)  
frame.Position = UDim2.new(0, 50, 0, 50)  
frame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)  
frame.Name = "MainFrame"  
frame.Parent = screenGui  

local title = Instance.new("TextLabel")  
title.Size = UDim2.new(1, 0, 0, 30)  
title.Text = UI_TITLE  
title.TextColor3 = Color3.fromRGB(255, 255, 255)  
title.BackgroundTransparency = 1  
title.Parent = frame  

local minimizeBtn = Instance.new("TextButton")  
minimizeBtn.Size = UDim2.new(0, 30, 0, 30)  
minimizeBtn.Position = UDim2.new(1, -35, 0, 0)  
minimizeBtn.Text = "-"  
minimizeBtn.Parent = frame  

minimizeBtn.MouseButton1Click:Connect(function()  
    for _, child in pairs(frame:GetChildren()) do  
        if child:IsA("TextButton") or child:IsA("TextLabel") then  
            if child ~= title and child ~= minimizeBtn then  
                child.Visible = not child.Visible  
            end  
        end  
    end  
end)  

local yPos = 40  
for featureName, state in pairs(featureToggles) do  
    local toggleBtn = Instance.new("TextButton")  
    toggleBtn.Size = UDim2.new(1, -20, 0, 30)  
    toggleBtn.Position = UDim2.new(0, 10, 0, yPos)  
    toggleBtn.Text = featureName .. ": " .. (state and "ON" or "OFF")  
    toggleBtn.Parent = frame  

    toggleBtn.MouseButton1Click:Connect(function()  
        featureToggles[featureName] = not featureToggles[featureName]  
        toggleBtn.Text = featureName .. ": " .. (featureToggles[featureName] and "ON" or "OFF")  
    end)  

    yPos = yPos + 35  
end  

end

-- ============================
-- Main Loop
-- ============================
promptPassword()
createMainUI()
createCrosshair()

RunService.RenderStepped:Connect(function()
targetEnemy = getClosestEnemy()

for _, player in pairs(Players:GetPlayers()) do  
    if player ~= LocalPlayer and player.Character and player.Character:FindFirstChildOfClass("Humanoid") and player.Character:FindFirstChildOfClass("Humanoid").Health > 0 then  
        if featureToggles.ESP then  
            createEspForCharacter(player.Character)  
            updateEsp(player.Character)  
        else  
            removeEspForCharacter(player.Character)  
        end  
    else  
        if player.Character then removeEspForCharacter(player.Character) end  
    end  
end  

if featureToggles.Crosshair then updateCrosshairPosition(targetEnemy) end  

end)

UserInputService.InputBegan:Connect(function(input, processed)
if processed then return end
if featureToggles.Teleport then
if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.E then
if targetEnemy then teleportToTarget(targetEnemy) end
elseif input.UserInputType == Enum.UserInputType.Touch and UserInputService:GetTouchCount() == 2 then
if targetEnemy then teleportToTarget(targetEnemy) end
end
end
end)

Players.PlayerRemoving:Connect(function(player)
if player.Character then removeEspForCharacter(player.Character) end
end)
