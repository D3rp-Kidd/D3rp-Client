 -- D3rp Client V1.0.7
-- LocalScript for your own Roblox experience.
-- Black / bright-red interface, double outlines, Settings, and smooth dynamic animations.

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()

local RED = Color3.fromRGB(255, 0, 0)
local DARK_RED = Color3.fromRGB(125, 0, 0)
local BLACK = Color3.fromRGB(8, 8, 8)
local WHITE = Color3.fromRGB(255, 255, 255)
local ACCENT = RED
local THEME_TEXT = WHITE
local OWNER_USER_ID = 9638367776

-- Shared state. Declared up front so every function sees the same variables.
local maxWalkSpeed = 200
local walkSpeed, jumpPower, infiniteJump = 16, 50, false
local flySpeed = 50
local setWalkSpeedSlider, setJumpPowerSlider
local hideKeyCode = Enum.KeyCode.Q
local mainHidden = false

local function getCharacter() return player.Character end
local function getHumanoid()
    local character = player.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

-- Remove any previous copy of the client.
for _, name in ipairs({
    "CoolGuiV2", "D3rpHubsGui", "D3rpJustABaseplateHubGui",
    "D3rpTooltipOverlay", "D3rpJoinNotifications", "D3rpStartupIntro",
}) do
    local old = playerGui:FindFirstChild(name)
    if old then old:Destroy() end
end

local gui = Instance.new("ScreenGui")
gui.Name = "CoolGuiV2"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local dynamicAnimations = true
local activeTweens = {}
local normalSizes = {}
local lastWindowSizes = {}
local restPositions = {}

-- Every global connection is tracked so closing the client cleans up fully.
local connections = {}
local extraGuis = {}
local function track(connection)
    table.insert(connections, connection)
    return connection
end

local function addDoubleOutline(object, thickness)
    object.BorderColor3 = ACCENT
    object.BorderSizePixel = thickness or 2
    local stroke = Instance.new("UIStroke")
    stroke.Name = "BrightRedOutline"
    stroke.Color = ACCENT
    stroke.Thickness = 1.5
    stroke.Transparency = 0
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = object
    return stroke
end

-- Registered tween: starting a new one on the same object cancels the old one.
local function tween(object, duration, properties, style, direction)
    if not object or not object.Parent then return nil end
    local old = activeTweens[object]
    if old then old:Cancel() end
    local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out)
    local t = TweenService:Create(object, info, properties)
    activeTweens[object] = t
    t.Completed:Connect(function()
        if activeTweens[object] == t then activeTweens[object] = nil end
    end)
    t:Play()
    return t
end

-- Fire-and-forget tween that never cancels other tweens on the same object.
local function quickTween(object, duration, properties)
    if object and object.Parent then
        TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
    end
end

-- Windows scale around their center and never get stuck invisible.
local function animateWindow(frame, open, finalSize)
    if not frame or not frame.Parent then return end
    if not dynamicAnimations then
        frame.Visible = open
        if open then
            if finalSize then frame.Size = finalSize end
            if restPositions[frame] then frame.Position = restPositions[frame] end
        end
        return
    end

    local function shrunk(size)
        return UDim2.fromOffset(math.max(1, size.X.Offset * 0.9), math.max(1, size.Y.Offset * 0.9))
    end
    local function recentered(pos, full, small)
        return UDim2.new(
            pos.X.Scale, pos.X.Offset + (full.X.Offset - small.X.Offset) / 2,
            pos.Y.Scale, pos.Y.Offset + (full.Y.Offset - small.Y.Offset) / 2
        )
    end

    if open then
        local full = finalSize or lastWindowSizes[frame] or normalSizes[frame] or frame.Size
        local rest = restPositions[frame] or frame.Position
        restPositions[frame] = rest
        lastWindowSizes[frame] = full
        local small = shrunk(full)
        frame.Visible = true
        frame.Size = small
        frame.Position = recentered(rest, full, small)
        frame.BackgroundTransparency = 0.4
        tween(frame, 0.25, {Size = full, Position = rest, BackgroundTransparency = 0},
            Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    else
        local full = frame.Size
        local rest = frame.Position
        if activeTweens[frame] and restPositions[frame] then
            rest = restPositions[frame]
            full = lastWindowSizes[frame] or full
        end
        restPositions[frame] = rest
        lastWindowSizes[frame] = full
        local small = shrunk(full)
        local t = tween(frame, 0.18, {
            Size = small,
            Position = recentered(rest, full, small),
            BackgroundTransparency = 0.4,
        }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        if t then
            t.Completed:Connect(function(state)
                if state == Enum.PlaybackState.Completed and frame.Parent then
                    frame.Visible = false
                    frame.Size = full
                    frame.Position = rest
                    frame.BackgroundTransparency = 0
                end
            end)
        else
            frame.Visible = false
        end
    end
end

local function styleButton(button, text, color)
    button.BackgroundColor3 = BLACK
    button.BorderColor3 = ACCENT
    button.BorderSizePixel = 1
    button.Text = text
    button.TextColor3 = color or THEME_TEXT
    button.Font = Enum.Font.Code
    button.TextSize = 15
    button.AutoButtonColor = false
    addDoubleOutline(button, 1)
    local hoverColor = Color3.fromRGB(35, 0, 0)
    button.MouseEnter:Connect(function()
        if dynamicAnimations then tween(button, 0.1, {BackgroundColor3 = hoverColor}) else button.BackgroundColor3 = hoverColor end
    end)
    button.MouseLeave:Connect(function()
        if dynamicAnimations then tween(button, 0.1, {BackgroundColor3 = BLACK}) else button.BackgroundColor3 = BLACK end
    end)
end

local function makeWindow(name, title, size, position, parent)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.Size = size
    frame.Position = position
    frame.BackgroundColor3 = BLACK
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = parent
    normalSizes[frame] = size
    addDoubleOutline(frame, 3)

    local header = Instance.new("TextLabel")
    header.Name = "Header"
    header.Size = UDim2.new(1, -44, 0, 42)
    header.Position = UDim2.fromOffset(8, 0)
    header.BackgroundTransparency = 1
    header.Text = title
    header.TextColor3 = WHITE
    header.Font = Enum.Font.Code
    header.TextSize = 19
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Active = true
    header.Parent = frame

    local close = Instance.new("TextButton")
    close.Name = "CloseButton"
    close.Size = UDim2.fromOffset(34, 34)
    close.Position = UDim2.new(1, -38, 0, 4)
    styleButton(close, "X", RED)
    close.TextSize = 20
    close.ZIndex = 5
    close.Parent = frame
    return frame, header, close
end

-- Smooth dragging: the window glides toward the cursor and keeps settling after release.
local function makeDraggable(frame, handle)
    handle.Active = true
    local dragging = false
    local dragStart, startPosition, targetPosition, stepConnection

    local function step(dt)
        if not targetPosition then return end
        local alpha = dynamicAnimations and (1 - math.exp(-dt * 22)) or 1
        local p = frame.Position
        local nx = p.X.Offset + (targetPosition.X.Offset - p.X.Offset) * alpha
        local ny = p.Y.Offset + (targetPosition.Y.Offset - p.Y.Offset) * alpha
        if not dragging
            and math.abs(targetPosition.X.Offset - nx) < 0.5
            and math.abs(targetPosition.Y.Offset - ny) < 0.5 then
            frame.Position = targetPosition
            restPositions[frame] = targetPosition
            if stepConnection then stepConnection:Disconnect(); stepConnection = nil end
            return
        end
        frame.Position = UDim2.new(targetPosition.X.Scale, nx, targetPosition.Y.Scale, ny)
        restPositions[frame] = frame.Position
    end

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = frame.Position
            targetPosition = frame.Position
            if not stepConnection then
                stepConnection = RunService.RenderStepped:Connect(step)
            end
        end
    end)
    track(UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            targetPosition = UDim2.new(
                startPosition.X.Scale, startPosition.X.Offset + d.X,
                startPosition.Y.Scale, startPosition.Y.Offset + d.Y
            )
        end
    end))
    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

------------------------------------------------------------------
-- MAIN WINDOW
------------------------------------------------------------------
local main, heading, closeButton = makeWindow("Main", "D3rp Client V1.0.7", UDim2.fromOffset(350, 420), UDim2.new(0.5, -175, 0.5, -210), gui)
makeDraggable(main, heading)

local menuCountLabel = Instance.new("TextLabel")
menuCountLabel.Name = "MenuCountLabel"
menuCountLabel.Position = UDim2.new(1, -140, 0, 0)
menuCountLabel.Size = UDim2.fromOffset(98, 42)
menuCountLabel.BackgroundTransparency = 1
menuCountLabel.Text = "Items: 0"
menuCountLabel.TextColor3 = WHITE
menuCountLabel.Font = Enum.Font.Code
menuCountLabel.TextSize = 12
menuCountLabel.TextXAlignment = Enum.TextXAlignment.Right
menuCountLabel.Parent = main

-- Disconnect, Rejoin, and Reset sit above the main menu.
local disconnectButton = Instance.new("TextButton")
disconnectButton.Name = "DisconnectButton"
disconnectButton.Size = UDim2.new(1/3, -13, 0, 30)
disconnectButton.Position = UDim2.new(0, 10, 0, -36)
styleButton(disconnectButton, "DISCONNECT", RED)
disconnectButton.TextSize = 12
disconnectButton.ZIndex = 10
disconnectButton.Parent = main
disconnectButton.Activated:Connect(function()
    player:Kick("Disconnected by user.")
end)

local rejoinButton = Instance.new("TextButton")
rejoinButton.Name = "RejoinButton"
rejoinButton.Size = UDim2.new(1/3, -13, 0, 30)
rejoinButton.Position = UDim2.new(1/3, 2, 0, -36)
styleButton(rejoinButton, "REJOIN", WHITE)
rejoinButton.TextSize = 12
rejoinButton.ZIndex = 10
rejoinButton.Parent = main
rejoinButton.Activated:Connect(function()
    game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
end)

local resetButton = Instance.new("TextButton")
resetButton.Name = "ResetCharacterButton"
resetButton.Size = UDim2.new(1/3, -13, 0, 30)
resetButton.Position = UDim2.new(2/3, -2, 0, -36)
styleButton(resetButton, "RESET", WHITE)
resetButton.TextSize = 12
resetButton.ZIndex = 10
resetButton.Parent = main
resetButton.Activated:Connect(function()
    local humanoid = getHumanoid()
    if humanoid then humanoid.Health = 0 end
end)

-- Tabs: a tab bar plus one scrolling page per tab.
local TAB_NAMES = {"Movement", "Visuals", "Fun", "Scripts", "Menu"}

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Position = UDim2.fromOffset(10, 48)
tabBar.Size = UDim2.new(1, -20, 0, 32)
tabBar.BackgroundTransparency = 1
tabBar.Parent = main

local tabArea = Instance.new("Frame")
tabArea.Name = "TabArea"
tabArea.Position = UDim2.fromOffset(10, 90)
tabArea.Size = UDim2.new(1, -20, 1, -100)
tabArea.BackgroundTransparency = 1
tabArea.ClipsDescendants = true
tabArea.Parent = main

local tabCount = #TAB_NAMES
local tabIndicator = Instance.new("Frame")
tabIndicator.Name = "TabIndicator"
tabIndicator.Size = UDim2.new(1 / tabCount, -4, 0, 3)
tabIndicator.Position = UDim2.new(0, 2, 1, -3)
tabIndicator.BackgroundColor3 = ACCENT
tabIndicator.BorderSizePixel = 0
tabIndicator.ZIndex = 3
tabIndicator.Parent = tabBar

local tabPages, tabButtons = {}, {}
local activeTab = nil

local function selectTab(name, instant)
    if activeTab == name then return end
    activeTab = name
    for index, tabName in ipairs(TAB_NAMES) do
        local page = tabPages[tabName]
        local button = tabButtons[tabName]
        local isActive = tabName == name
        page.Visible = isActive
        if isActive then
            local indicatorPosition = UDim2.new((index - 1) / tabCount, 2, 1, -3)
            if dynamicAnimations and not instant then
                page.Position = UDim2.fromOffset(18, 0)
                tween(page, 0.22, {Position = UDim2.fromOffset(0, 0)})
                tween(tabIndicator, 0.22, {Position = indicatorPosition})
            else
                page.Position = UDim2.fromOffset(0, 0)
                tabIndicator.Position = indicatorPosition
            end
        end
        if instant then
            button.TextTransparency = isActive and 0 or 0.5
        else
            quickTween(button, 0.15, {TextTransparency = isActive and 0 or 0.5})
        end
    end
end

for index, tabName in ipairs(TAB_NAMES) do
    local page = Instance.new("ScrollingFrame")
    page.Name = tabName .. "Page"
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 5
    page.ScrollBarImageColor3 = RED
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new()
    page.Visible = false
    page.Parent = tabArea
    local pageLayout = Instance.new("UIListLayout")
    pageLayout.Padding = UDim.new(0, 8)
    pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pageLayout.Parent = page
    tabPages[tabName] = page

    local tabButton = Instance.new("TextButton")
    tabButton.Name = tabName .. "Tab"
    tabButton.Position = UDim2.new((index - 1) / tabCount, 2, 0, 0)
    tabButton.Size = UDim2.new(1 / tabCount, -4, 1, -5)
    styleButton(tabButton, tabName, WHITE)
    tabButton.TextSize = 12
    tabButton.Parent = tabBar
    tabButtons[tabName] = tabButton
    tabButton.Activated:Connect(function() selectTab(tabName) end)
end

local movementPage = tabPages.Movement
local visualsPage = tabPages.Visuals
local funPage = tabPages.Fun
local scriptsPage = tabPages.Scripts
local menuPage = tabPages.Menu
local currentPage = movementPage -- addButton puts new buttons on this page
selectTab("Movement", true)

local creditsPage = Instance.new("Frame")
creditsPage.Name = "CreditsPage"
creditsPage.Position = UDim2.fromOffset(10, 52)
creditsPage.Size = UDim2.new(1, -20, 1, -62)
creditsPage.BackgroundColor3 = BLACK
creditsPage.Visible = false
creditsPage.Parent = main
addDoubleOutline(creditsPage, 2)
local creditsText = Instance.new("TextLabel")
creditsText.Size = UDim2.new(1, 0, 0, 140)
creditsText.Position = UDim2.fromOffset(0, 25)
creditsText.BackgroundTransparency = 1
creditsText.Text = "Credits\n\nOwner: Anonymous"
creditsText.TextColor3 = RED
creditsText.TextSize = 22
creditsText.Font = Enum.Font.Code
creditsText.Parent = creditsPage
local backButton = Instance.new("TextButton")
backButton.Size = UDim2.fromOffset(100, 32)
backButton.Position = UDim2.new(0.5, -50, 1, -45)
styleButton(backButton, "Back", RED)
backButton.TextSize = 18
backButton.Parent = creditsPage

-- Leet Speak remembers each label's unmodified text.
local leetEnabled = false
local originalTexts = {}
local function toLeet(text)
    local replacements = {a="4", e="3", i="1", o="0", s="5", t="7", A="4", E="3", I="1", O="0", S="5", T="7"}
    return (text:gsub("[aAeEiIoOsStT]", replacements))
end
local function rememberText(object)
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        if originalTexts[object] == nil then originalTexts[object] = object.Text end
    end
end
local function updateLeet()
    for object, original in pairs(originalTexts) do
        if object and object.Parent then
            object.Text = leetEnabled and toLeet(original) or original
        end
    end
end
local function setButtonText(button, text)
    button.Text = text
    originalTexts[button] = text
    updateLeet()
end
local function addButton(label, callback)
    local button = Instance.new("TextButton")
    button.Name = (label:gsub("[^%w]", "")) .. "Button"
    button.Size = UDim2.new(1, -5, 0, 34)
    styleButton(button, label)
    button.Parent = currentPage
    rememberText(button)
    button.Activated:Connect(function() callback(button) end)
    return button
end

-- Credits page transitions.
local creditsOpenSize = creditsPage.Size
local function creditsShrunk()
    return UDim2.new(creditsOpenSize.X.Scale * 0.92, creditsOpenSize.X.Offset * 0.92,
                     creditsOpenSize.Y.Scale * 0.92, creditsOpenSize.Y.Offset * 0.92)
end
local function openCredits()
    tabArea.Visible = false
    tabBar.Visible = false
    creditsPage.Visible = true
    creditsPage.Size = creditsShrunk()
    creditsPage.BackgroundTransparency = 0.3
    creditsText.TextTransparency = 1
    backButton.TextTransparency = 1
    if dynamicAnimations then
        tween(creditsPage, 0.24, {Size = creditsOpenSize, BackgroundTransparency = 0}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        tween(creditsText, 0.32, {TextTransparency = 0})
        tween(backButton, 0.32, {TextTransparency = 0})
    else
        creditsPage.Size = creditsOpenSize
        creditsPage.BackgroundTransparency = 0
        creditsText.TextTransparency = 0
        backButton.TextTransparency = 0
    end
end
local function closeCredits()
    if dynamicAnimations then
        tween(creditsPage, 0.16, {Size = creditsShrunk(), BackgroundTransparency = 0.3}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        tween(creditsText, 0.12, {TextTransparency = 1})
        tween(backButton, 0.12, {TextTransparency = 1})
        task.delay(0.17, function()
            if creditsPage.Parent then
                creditsPage.Visible = false
                creditsPage.Size = creditsOpenSize
                creditsPage.BackgroundTransparency = 0
                tabArea.Visible = true; tabBar.Visible = true
            end
        end)
    else
        creditsPage.Visible = false
        tabArea.Visible = true; tabBar.Visible = true
    end
end
backButton.Activated:Connect(closeCredits)

------------------------------------------------------------------
-- FLIGHT (velocity eases in and out for smoother movement)
------------------------------------------------------------------
local flying = false
local flyConnection, flyAttachment, flyVelocity, flyOrientation
local function stopFly()
    flying = false
    if flyConnection then flyConnection:Disconnect(); flyConnection = nil end
    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
    if flyOrientation then flyOrientation:Destroy(); flyOrientation = nil end
    if flyAttachment then flyAttachment:Destroy(); flyAttachment = nil end
end
local function startFly()
    local character = getCharacter()
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = getHumanoid()
    if not root or not humanoid then return false end
    stopFly()
    flying = true
    flyAttachment = Instance.new("Attachment")
    flyAttachment.Parent = root
    flyVelocity = Instance.new("LinearVelocity")
    flyVelocity.Attachment0 = flyAttachment
    flyVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
    flyVelocity.MaxForce = math.huge
    flyVelocity.VectorVelocity = Vector3.zero
    flyVelocity.Parent = root
    flyOrientation = Instance.new("AlignOrientation")
    flyOrientation.Attachment0 = flyAttachment
    flyOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
    flyOrientation.Responsiveness = 15
    flyOrientation.Parent = root
    flyConnection = RunService.RenderStepped:Connect(function(dt)
        if not flying or not root.Parent then stopFly(); return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local direction = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then direction += camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then direction -= camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then direction += camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then direction -= camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then direction -= Vector3.yAxis end
        local target = direction.Magnitude > 0 and direction.Unit * flySpeed or Vector3.zero
        flyVelocity.VectorVelocity = flyVelocity.VectorVelocity:Lerp(target, 1 - math.exp(-dt * 12))
        flyOrientation.CFrame = camera.CFrame.Rotation
    end)
    return true
end
addButton("Fly: OFF", function(button)
    if flying then
        stopFly()
        setButtonText(button, "Fly: OFF")
    elseif startFly() then
        setButtonText(button, "Fly: ON")
    end
end)

------------------------------------------------------------------
-- NOCLIP
------------------------------------------------------------------
local noclipEnabled, noclipConnection = false, nil
local function setNoclip(enabled)
    noclipEnabled = enabled
    if noclipConnection then noclipConnection:Disconnect(); noclipConnection = nil end
    if enabled then
        noclipConnection = RunService.Stepped:Connect(function()
            local character = player.Character
            if not character then return end
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end)
    else
        local character = player.Character
        if character then
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = part.Name ~= "HumanoidRootPart" end
            end
        end
    end
end
addButton("Noclip: OFF", function(button)
    setNoclip(not noclipEnabled)
    setButtonText(button, noclipEnabled and "Noclip: ON" or "Noclip: OFF")
end)

------------------------------------------------------------------
-- INVISIBLE (client-side: only you see the change; other players still see you)
------------------------------------------------------------------
local invisibleEnabled = false
local invisibleOriginals = {}
local invisibleConnection

local function hidePart(object)
    if object:IsA("BasePart") or object:IsA("Decal") then
        if object.Name == "HumanoidRootPart" then return end
        if invisibleOriginals[object] == nil then invisibleOriginals[object] = object.Transparency end
        object.Transparency = 1
    end
end
local function clearInvisible()
    if invisibleConnection then invisibleConnection:Disconnect(); invisibleConnection = nil end
    for object, original in pairs(invisibleOriginals) do
        if object.Parent then object.Transparency = original end
        invisibleOriginals[object] = nil
    end
end
local function applyInvisible(character)
    for _, descendant in ipairs(character:GetDescendants()) do hidePart(descendant) end
    -- Catches accessories, tools, and parts that load in after spawning.
    invisibleConnection = character.DescendantAdded:Connect(function(descendant)
        if invisibleEnabled then hidePart(descendant) end
    end)
end
local function setInvisible(enabled)
    invisibleEnabled = enabled
    clearInvisible()
    if enabled and player.Character then applyInvisible(player.Character) end
end
currentPage = visualsPage
addButton("Invisible: OFF", function(button)
    setInvisible(not invisibleEnabled)
    setButtonText(button, invisibleEnabled and "Invisible: ON" or "Invisible: OFF")
end)

------------------------------------------------------------------
-- PLAYER ESP
------------------------------------------------------------------
do
local espEnabled = false
local espFolder = Instance.new("Folder")
espFolder.Name = "D3rpESP"
espFolder.Parent = gui
local highlights = {}
local function removeESP(target)
    if highlights[target] then highlights[target]:Destroy(); highlights[target] = nil end
end
local function addESP(target)
    if target == player or not target.Character then return end
    removeESP(target)
    local highlight = Instance.new("Highlight")
    highlight.Name = "D3rpESPHighlight"
    highlight.Adornee = target.Character
    highlight.FillColor = RED
    highlight.OutlineColor = Color3.fromRGB(255, 40, 40)
    highlight.FillTransparency = 0.5
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = espFolder
    highlights[target] = highlight
end
local function refreshESP()
    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player then
            if espEnabled then addESP(target) else removeESP(target) end
        end
    end
end
local function setupESPPlayer(target)
    track(target.CharacterAdded:Connect(function()
        if espEnabled then task.wait(0.5); addESP(target) end
    end))
end
for _, target in ipairs(Players:GetPlayers()) do setupESPPlayer(target) end
track(Players.PlayerAdded:Connect(function(target)
    setupESPPlayer(target)
    if espEnabled then task.wait(0.5); addESP(target) end
end))
track(Players.PlayerRemoving:Connect(removeESP))
addButton("ESP: OFF", function(button)
    espEnabled = not espEnabled
    setButtonText(button, espEnabled and "ESP: ON" or "ESP: OFF")
    refreshESP()
end)
end

------------------------------------------------------------------
-- ITEM ESP
------------------------------------------------------------------
do
local itemESPEnabled = false
local itemESPFolder = Instance.new("Folder")
itemESPFolder.Name = "D3rpItemESP"
itemESPFolder.Parent = gui
local itemHighlights = {}
local itemKeywords = {
    "item", "tool", "pickup", "pick up", "weapon", "sword", "knife",
    "gun", "ammo", "medkit", "med kit", "health", "bandage", "key",
    "coin", "gem", "collectible", "loot", "battery", "flashlight",
    "food", "drink", "potion", "artifact", "drop",
}
local function looksLikeItem(instance)
    if not instance or not instance:IsDescendantOf(workspace) then return false end
    if instance:IsA("Tool") then return true end
    if not (instance:IsA("Model") or instance:IsA("BasePart")) then return false end
    local lowerName = string.lower(instance.Name)
    for _, keyword in ipairs(itemKeywords) do
        if string.find(lowerName, keyword, 1, true) then return true end
    end
    if instance:IsA("Model") then
        for _, descendant in ipairs(instance:GetDescendants()) do
            if descendant:IsA("Tool") then return true end
        end
    end
    return false
end
local function removeItemHighlight(target)
    local highlight = itemHighlights[target]
    if highlight then highlight:Destroy(); itemHighlights[target] = nil end
end
local function addItemHighlight(target)
    if not itemESPEnabled or not looksLikeItem(target) then return end
    if itemHighlights[target] and itemHighlights[target].Parent then return end
    local highlight = Instance.new("Highlight")
    highlight.Name = "D3rpRedItemHighlight"
    highlight.Adornee = target
    highlight.FillColor = RED
    highlight.OutlineColor = RED
    highlight.FillTransparency = 0.35
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = itemESPFolder
    itemHighlights[target] = highlight
end
local function scanItemESP()
    for _, instance in ipairs(workspace:GetDescendants()) do
        if looksLikeItem(instance) then addItemHighlight(instance) end
    end
end
local function clearItemESP()
    for target, highlight in pairs(itemHighlights) do
        if highlight then highlight:Destroy() end
        itemHighlights[target] = nil
    end
end
track(workspace.DescendantAdded:Connect(function(instance)
    if not itemESPEnabled then return end
    task.defer(function()
        if itemESPEnabled and instance.Parent then
            addItemHighlight(instance)
            if instance:IsA("Model") then
                for _, descendant in ipairs(instance:GetDescendants()) do addItemHighlight(descendant) end
            end
        end
    end)
end))
track(workspace.DescendantRemoving:Connect(removeItemHighlight))
addButton("Item ESP: OFF", function(button)
    itemESPEnabled = not itemESPEnabled
    setButtonText(button, itemESPEnabled and "Item ESP: ON" or "Item ESP: OFF")
    if itemESPEnabled then scanItemESP() else clearItemESP() end
end)
end

currentPage = menuPage
addButton("Credits", openCredits)
currentPage = movementPage

------------------------------------------------------------------
-- MOVEMENT SLIDERS
------------------------------------------------------------------
local function addMovementSlider(labelText, initialValue, onValueChanged, getMaxValue)
    local row = Instance.new("Frame")
    row.Name = (labelText:gsub("%W", "")) .. "SliderRow"
    row.Size = UDim2.new(1, -5, 0, 58)
    row.BackgroundColor3 = BLACK
    row.BorderSizePixel = 1
    row.BorderColor3 = RED
    row.Parent = movementPage
    addDoubleOutline(row, 1)

    local label = Instance.new("TextLabel")
    label.Name = "SliderLabel"
    label.Position = UDim2.fromOffset(8, 2)
    label.Size = UDim2.new(1, -16, 0, 22)
    label.BackgroundTransparency = 1
    label.TextColor3 = WHITE
    label.Font = Enum.Font.Code
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Text = labelText
    label.Parent = row

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Name = "SliderValue"
    valueLabel.Position = UDim2.new(1, -58, 0, 2)
    valueLabel.Size = UDim2.fromOffset(50, 22)
    valueLabel.BackgroundTransparency = 1
    valueLabel.TextColor3 = RED
    valueLabel.Font = Enum.Font.Code
    valueLabel.TextSize = 14
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.Parent = row

    local bar = Instance.new("TextButton")
    bar.Name = "SliderTrack"
    bar.Position = UDim2.new(0, 8, 0, 32)
    bar.Size = UDim2.new(1, -16, 0, 14)
    bar.Text = ""
    bar.AutoButtonColor = false
    bar.BackgroundColor3 = Color3.fromRGB(55, 0, 0)
    bar.BorderSizePixel = 0
    bar.Active = true
    bar.Parent = row
    addDoubleOutline(bar, 1)

    local function maxValue()
        return getMaxValue and getMaxValue() or 200
    end

    local fill = Instance.new("Frame")
    fill.Name = "SliderFill"
    fill.Size = UDim2.new(math.clamp(initialValue / maxValue(), 0, 1), 0, 1, 0)
    fill.BackgroundColor3 = RED
    fill.BorderSizePixel = 0
    fill.Parent = bar

    local value = initialValue
    local dragging = false
    local function setValue(nextValue)
        local maximum = maxValue()
        value = math.clamp(math.floor(nextValue + 0.5), 0, maximum)
        local fraction = value / maximum
        if dynamicAnimations then
            tween(fill, 0.08, {Size = UDim2.new(fraction, 0, 1, 0)}, Enum.EasingStyle.Quad)
        else
            fill.Size = UDim2.new(fraction, 0, 1, 0)
        end
        valueLabel.Text = tostring(value)
        onValueChanged(value)
    end
    local function setFromInput(input)
        local width = math.max(1, bar.AbsoluteSize.X)
        local ratio = math.clamp((input.Position.X - bar.AbsolutePosition.X) / width, 0, 1)
        setValue(ratio * maxValue())
    end
    valueLabel.Text = tostring(value)

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromInput(input)
        end
    end)
    track(UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromInput(input)
        end
    end))
    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
    return setValue
end

setWalkSpeedSlider = addMovementSlider("Walk Speed", walkSpeed, function(value)
    walkSpeed = value
    local humanoid = getHumanoid()
    if humanoid then humanoid.WalkSpeed = walkSpeed end
end, function() return maxWalkSpeed end)

setJumpPowerSlider = addMovementSlider("Jump Power", jumpPower, function(value)
    jumpPower = value
    local humanoid = getHumanoid()
    if humanoid then humanoid.UseJumpPower = true; humanoid.JumpPower = jumpPower end
end)

addButton("Infinite Jump: OFF", function(button)
    infiniteJump = not infiniteJump
    setButtonText(button, infiniteJump and "Infinite Jump: ON" or "Infinite Jump: OFF")
end)
track(UIS.JumpRequest:Connect(function()
    if not infiniteJump then return end
    local humanoid = getHumanoid()
    if humanoid and humanoid.Health > 0 then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

addButton("Reset Movement", function()
    setWalkSpeedSlider(16)
    setJumpPowerSlider(50)
end)

-- Click teleport
local clickTeleportEnabled = false
addButton("Click TP: OFF", function(button)
    clickTeleportEnabled = not clickTeleportEnabled
    setButtonText(button, clickTeleportEnabled and "Click TP: ON" or "Click TP: OFF")
end)
track(UIS.InputBegan:Connect(function(input, processed)
    if processed or not clickTeleportEnabled then return end
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if mouse.Target and root then
        root.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 4, 0))
    end
end))

-- Leet Speak toggle
local leetButton = Instance.new("TextButton")
leetButton.Name = "LeetSpeakButton"
leetButton.Size = UDim2.fromOffset(125, 42)
leetButton.Position = UDim2.new(1, -135, 0.5, -21)
styleButton(leetButton, "Enable Leet Speak", RED)
leetButton.TextWrapped = true
leetButton.Parent = gui
rememberText(leetButton)
leetButton.Activated:Connect(function()
    leetEnabled = not leetEnabled
    originalTexts[leetButton] = leetEnabled and "Disable Leet Speak" or "Enable Leet Speak"
    updateLeet()
end)

------------------------------------------------------------------
-- HIDE / SHOW
------------------------------------------------------------------
local showMainButton = Instance.new("TextButton")
showMainButton.Name = "ShowMainButton"
showMainButton.Size = UDim2.fromOffset(110, 35)
showMainButton.Position = UDim2.new(0, 15, 0.5, 0)
styleButton(showMainButton, "Show GUI", WHITE)
showMainButton.Visible = false
showMainButton.Parent = gui

local function hideMain()
    if mainHidden then return end
    mainHidden = true
    animateWindow(main, false)
    if dynamicAnimations then
        task.delay(0.2, function()
            if mainHidden and showMainButton.Parent then showMainButton.Visible = true end
        end)
    else
        showMainButton.Visible = true
    end
end
local function showMain()
    if not mainHidden then return end
    mainHidden = false
    showMainButton.Visible = false
    animateWindow(main, true)
end
showMainButton.Activated:Connect(showMain)
currentPage = menuPage
addButton("Hide GUI (Q)", hideMain)

------------------------------------------------------------------
-- HUBS WINDOW
------------------------------------------------------------------
local hubsGui = Instance.new("ScreenGui")
hubsGui.Name = "D3rpHubsGui"
hubsGui.ResetOnSpawn = false
hubsGui.DisplayOrder = 10
hubsGui.Parent = playerGui
table.insert(extraGuis, hubsGui)

local hubsFrame, hubsHeader, closeHubs = makeWindow("HubsFrame", "D3rp Client - Hubs", UDim2.fromOffset(300, 250), UDim2.new(0.5, -150, 0.5, -125), hubsGui)
makeDraggable(hubsFrame, hubsHeader)
hubsFrame.Visible = false
closeHubs.Activated:Connect(function() animateWindow(hubsFrame, false) end)

local hubList = Instance.new("ScrollingFrame")
hubList.Size = UDim2.new(1, -20, 1, -60)
hubList.Position = UDim2.fromOffset(10, 50)
hubList.BackgroundTransparency = 1
hubList.BorderSizePixel = 0
hubList.ScrollBarThickness = 4
hubList.ScrollBarImageColor3 = RED
hubList.AutomaticCanvasSize = Enum.AutomaticSize.Y
hubList.CanvasSize = UDim2.new()
hubList.Parent = hubsFrame
local hubLayout = Instance.new("UIListLayout")
hubLayout.Padding = UDim.new(0, 5)
hubLayout.SortOrder = Enum.SortOrder.LayoutOrder
hubLayout.Parent = hubList

local function runRemote(label, url)
    local success, err = pcall(function()
        loadstring(game:HttpGet(url))()
    end)
    if not success then
        warn("Failed to load " .. label .. ": " .. tostring(err))
    end
end

local function addHub(hubName, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -5, 0, 35)
    styleButton(button, hubName)
    button.Parent = hubList
    button.Activated:Connect(callback)
    return button
end
addHub("Infinite Yield", function()
    runRemote("Infinite Yield", "https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source")
end)
addHub("AirHub", function()
    runRemote("AirHub", "https://raw.githubusercontent.com/Exunys/AirHub/main/AirHub.lua")
end)

currentPage = funPage
-- Touch Fling
local touchFlingGuis = {}
local function isTouchFlingName(name)
    name = name:lower()
    return name:find("touchfling", 1, true) or name:find("touch_fling", 1, true) or name:find("touch fling", 1, true)
end
local function destroyTouchFlingGuis()
    for _, instance in ipairs(touchFlingGuis) do
        if instance and instance.Parent then instance:Destroy() end
    end
    table.clear(touchFlingGuis)
    for _, container in ipairs({playerGui, game:GetService("CoreGui")}) do
        local ok, descendants = pcall(function() return container:GetDescendants() end)
        if ok then
            for _, object in ipairs(descendants) do
                if object:IsA("ScreenGui") and isTouchFlingName(object.Name) then
                    pcall(function() object:Destroy() end)
                end
            end
        end
    end
end
addButton("Touch Fling", function()
    destroyTouchFlingGuis()
    local before = {}
    for _, container in ipairs({playerGui, game:GetService("CoreGui")}) do
        pcall(function()
            for _, object in ipairs(container:GetDescendants()) do
                if object:IsA("ScreenGui") then before[object] = true end
            end
        end)
    end
    local success, err = pcall(function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/D3rp-Kidd/Touch-Fling/refs/heads/main/Touch_fling_animated_close_open.lua"))()
    end)
    if success then
        task.wait(0.25)
        for _, container in ipairs({playerGui, game:GetService("CoreGui")}) do
            pcall(function()
                for _, object in ipairs(container:GetDescendants()) do
                    if object:IsA("ScreenGui") and not before[object] and isTouchFlingName(object.Name) then
                        table.insert(touchFlingGuis, object)
                    end
                end
            end)
        end
    else
        warn("Failed to load Touch Fling: " .. tostring(err))
    end
end)
addButton("Destroy All Touch Fling Scripts", destroyTouchFlingGuis)
currentPage = scriptsPage
addButton("Hubs", function() animateWindow(hubsFrame, not hubsFrame.Visible) end)

------------------------------------------------------------------
-- OUR SCRIPTS WINDOW (type a name, paste a script, add a button)
------------------------------------------------------------------
local ourFrame, ourHeader, ourClose = makeWindow("OurScriptsFrame", "D3rp Client - Our Scripts", UDim2.fromOffset(320, 430), UDim2.new(0.5, -120, 0.5, -215), hubsGui)
makeDraggable(ourFrame, ourHeader)
ourFrame.Visible = false
ourClose.Activated:Connect(function() animateWindow(ourFrame, false) end)

local function makeInput(name, placeholder, y, height, multiline)
    local box = Instance.new("TextBox")
    box.Name = name
    box.Position = UDim2.fromOffset(10, y)
    box.Size = UDim2.new(1, -20, 0, height)
    box.BackgroundColor3 = BLACK
    box.BorderColor3 = RED
    box.BorderSizePixel = 1
    box.TextColor3 = WHITE
    box.PlaceholderColor3 = Color3.fromRGB(180, 180, 180)
    box.PlaceholderText = placeholder
    box.Text = ""
    box.ClearTextOnFocus = false
    box.Font = Enum.Font.Code
    box.TextSize = 14
    box.TextXAlignment = Enum.TextXAlignment.Left
    box.TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
    box.MultiLine = multiline or false
    box.TextWrapped = multiline or false
    box.ClipsDescendants = true
    box.Parent = ourFrame
    addDoubleOutline(box, 1)
    return box
end

local ourNameBox = makeInput("ScriptNameBox", "Button name", 50, 32, false)
local ourCodeBox = makeInput("ScriptCodeBox", "Paste your script here (or a link to one)", 90, 120, true)

local ourAddButton = Instance.new("TextButton")
ourAddButton.Name = "AddScriptButton"
ourAddButton.Position = UDim2.fromOffset(10, 218)
ourAddButton.Size = UDim2.new(1, -20, 0, 32)
styleButton(ourAddButton, "Add Script Button", RED)
ourAddButton.Parent = ourFrame

local ourList = Instance.new("ScrollingFrame")
ourList.Name = "OurScriptsList"
ourList.Position = UDim2.fromOffset(10, 260)
ourList.Size = UDim2.new(1, -20, 1, -270)
ourList.BackgroundTransparency = 1
ourList.BorderSizePixel = 0
ourList.ScrollBarThickness = 4
ourList.ScrollBarImageColor3 = RED
ourList.AutomaticCanvasSize = Enum.AutomaticSize.Y
ourList.CanvasSize = UDim2.new()
ourList.Parent = ourFrame
local ourLayout = Instance.new("UIListLayout")
ourLayout.Padding = UDim.new(0, 5)
ourLayout.SortOrder = Enum.SortOrder.LayoutOrder
ourLayout.Parent = ourList

local emptyNotice = Instance.new("TextLabel")
emptyNotice.Name = "EmptyNotice"
emptyNotice.Size = UDim2.new(1, -5, 0, 30)
emptyNotice.LayoutOrder = -1
emptyNotice.BackgroundTransparency = 1
emptyNotice.Text = "No scripts added yet."
emptyNotice.TextColor3 = WHITE
emptyNotice.Font = Enum.Font.Code
emptyNotice.TextSize = 14
emptyNotice.Parent = ourList

local savedCount = 0
local function runSaved(label, code)
    local source = code
    -- If you pasted a link instead of code, download it first.
    if code:match("^%s*https?://") then
        local ok, result = pcall(function() return game:HttpGet((code:gsub("%s+", ""))) end)
        if not ok then warn("Failed to download " .. label .. ": " .. tostring(result)); return end
        source = result
    end
    local fn, compileError = loadstring(source)
    if not fn then warn("Error in " .. label .. ": " .. tostring(compileError)); return end
    local ok, runError = pcall(fn)
    if not ok then warn("Error running " .. label .. ": " .. tostring(runError)) end
end

local function addSavedScript(label, code)
    savedCount += 1
    emptyNotice.Visible = false

    local row = Instance.new("Frame")
    row.Name = "SavedScriptRow"
    row.Size = UDim2.new(1, -5, 0, 35)
    row.LayoutOrder = savedCount
    row.BackgroundTransparency = 1
    row.Parent = ourList

    local run = Instance.new("TextButton")
    run.Name = "RunSavedScriptButton"
    run.Size = UDim2.new(1, -40, 1, 0)
    styleButton(run, label)
    run.Parent = row
    run.Activated:Connect(function() runSaved(label, code) end)

    local remove = Instance.new("TextButton")
    remove.Name = "RemoveSavedScriptButton"
    remove.Size = UDim2.fromOffset(34, 35)
    remove.Position = UDim2.new(1, -34, 0, 0)
    styleButton(remove, "X", RED)
    remove.Parent = row
    remove.Activated:Connect(function()
        row:Destroy()
        local any = false
        for _, child in ipairs(ourList:GetChildren()) do
            if child.Name == "SavedScriptRow" then any = true break end
        end
        emptyNotice.Visible = not any
    end)
end

ourAddButton.Activated:Connect(function()
    local label = ourNameBox.Text
    local code = ourCodeBox.Text
    if label:gsub("%s", "") == "" or code:gsub("%s", "") == "" then
        setButtonText(ourAddButton, "Enter a name and a script")
        task.delay(1.5, function() setButtonText(ourAddButton, "Add Script Button") end)
        return
    end
    addSavedScript(label, code)
    ourNameBox.Text = ""
    ourCodeBox.Text = ""
end)

-- Preloaded scripts
addSavedScript("Role ESP", [==[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local localPlayer = Players.LocalPlayer

local COLORS = {
	Murderer = Color3.fromRGB(255, 0, 0),
	Sheriff = Color3.fromRGB(0, 120, 255),
	Innocent = Color3.fromRGB(0, 255, 0),
}

-- Role is detected by which tool the player holds (equipped or in backpack)
local function getRole(player)
	local function has(toolName)
		local backpack = player:FindFirstChildOfClass("Backpack")
		return (player.Character and player.Character:FindFirstChild(toolName))
			or (backpack and backpack:FindFirstChild(toolName))
	end

	if has("Knife") then return "Murderer" end
	if has("Gun") then return "Sheriff" end
	return "Innocent"
end

local function updateHighlight(player)
	if player == localPlayer then return end
	local char = player.Character
	if not char then return end

	local role = getRole(player)
	local hl = char:FindFirstChild("RoleESP")

	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = "RoleESP"
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- visible through walls
		hl.FillTransparency = 0.5
		hl.Parent = char
	end

	hl.FillColor = COLORS[role]
	hl.OutlineColor = COLORS[role]
end

RunService.Heartbeat:Connect(function()
	for _, player in ipairs(Players:GetPlayers()) do
		updateHighlight(player)
	end
end)
]==])

addSavedScript("Gun ESP", [==[
local Workspace = game:GetService("Workspace")

local GUN_DROP_NAME = "GunDrop" -- change this to match your copy's dropped gun
local GUN_COLOR = Color3.fromRGB(255, 220, 0)

local function highlightGun(obj)
	if obj.Name ~= GUN_DROP_NAME then return end
	if obj:FindFirstChild("GunESP") then return end

	local hl = Instance.new("Highlight")
	hl.Name = "GunESP"
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- visible through walls
	hl.FillColor = GUN_COLOR
	hl.OutlineColor = GUN_COLOR
	hl.FillTransparency = 0.3
	hl.Parent = obj
end

-- Catch any gun drops already in the map
for _, obj in ipairs(Workspace:GetDescendants()) do
	highlightGun(obj)
end

-- Catch new drops as they appear
Workspace.DescendantAdded:Connect(highlightGun)
]==])

addSavedScript("Role + Gun ESP (E)", [==[
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer

-- Config
local TOGGLE_KEY = Enum.KeyCode.E
local SHOW_INNOCENTS = false
local GUN_DROP_NAME = "GunDrop" -- change to match your copy's dropped gun

local COLORS = {
	Murderer = Color3.fromRGB(255, 0, 0),
	Sheriff = Color3.fromRGB(0, 120, 255),
	Innocent = Color3.fromRGB(0, 255, 0),
	Gun = Color3.fromRGB(255, 220, 0),
}

local enabled = true

local function makeHighlight(parent, name, color)
	local hl = parent:FindFirstChild(name)
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = name
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillTransparency = 0.5
		hl.Parent = parent
	end
	hl.FillColor = color
	hl.OutlineColor = color
	hl.Enabled = true
	return hl
end

-- Role detection (tool-based; swap for an attribute if your copy uses one)
local function getRole(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local function has(toolName)
		return (player.Character and player.Character:FindFirstChild(toolName))
			or (backpack and backpack:FindFirstChild(toolName))
	end

	if has("Knife") then return "Murderer" end
	if has("Gun") then return "Sheriff" end
	return "Innocent"
end

local function updatePlayer(player)
	if player == localPlayer then return end
	local char = player.Character
	if not char then return end

	local hl = char:FindFirstChild("RoleESP")
	local role = getRole(player)

	if not enabled or (role == "Innocent" and not SHOW_INNOCENTS) then
		if hl then hl.Enabled = false end
		return
	end

	makeHighlight(char, "RoleESP", COLORS[role])
end

-- Gun drop ESP
local function highlightGun(obj)
	if obj.Name ~= GUN_DROP_NAME then return end
	local hl = makeHighlight(obj, "GunESP", COLORS.Gun)
	hl.FillTransparency = 0.3
	hl.Enabled = enabled
end

for _, obj in ipairs(Workspace:GetDescendants()) do
	highlightGun(obj)
end
Workspace.DescendantAdded:Connect(highlightGun)

-- Toggle key
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == TOGGLE_KEY then
		enabled = not enabled
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj.Name == "GunESP" and obj:IsA("Highlight") then
				obj.Enabled = enabled
			end
		end
	end
end)

-- Update players every frame
RunService.Heartbeat:Connect(function()
	for _, player in ipairs(Players:GetPlayers()) do
		updatePlayer(player)
	end
end)
]==])

addButton("Our Scripts", function() animateWindow(ourFrame, not ourFrame.Visible) end)

------------------------------------------------------------------
-- JUST A BASEPLATE HUB (only in that place)
------------------------------------------------------------------
if game.PlaceId == 123974602339071 then
    local baseplateGui = Instance.new("ScreenGui")
    baseplateGui.Name = "D3rpJustABaseplateHubGui"
    baseplateGui.ResetOnSpawn = false
    baseplateGui.DisplayOrder = 11
    baseplateGui.Parent = playerGui
    table.insert(extraGuis, baseplateGui)

    local baseplateFrame, baseplateHeader, baseplateClose = makeWindow(
        "JustABaseplateHubWindow", "D3rp Just a Baseplate Hub",
        UDim2.fromOffset(350, 260), UDim2.new(0.5, 190, 0.5, -130), baseplateGui
    )
    makeDraggable(baseplateFrame, baseplateHeader)
    baseplateFrame.Visible = false
    baseplateClose.Activated:Connect(function() animateWindow(baseplateFrame, false) end)

    local baseplateList = Instance.new("ScrollingFrame")
    baseplateList.Name = "HubContents"
    baseplateList.BackgroundTransparency = 1
    baseplateList.BorderSizePixel = 0
    baseplateList.ScrollBarThickness = 6
    baseplateList.ScrollBarImageColor3 = RED
    baseplateList.ScrollingDirection = Enum.ScrollingDirection.Y
    baseplateList.Active = true
    baseplateList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    baseplateList.CanvasSize = UDim2.new()
    baseplateList.ClipsDescendants = true
    baseplateList.Position = UDim2.fromOffset(10, 55)
    baseplateList.Size = UDim2.new(1, -20, 1, -65)
    baseplateList.Parent = baseplateFrame

    local baseplateLayout = Instance.new("UIListLayout")
    baseplateLayout.Padding = UDim.new(0, 6)
    baseplateLayout.SortOrder = Enum.SortOrder.LayoutOrder
    baseplateLayout.Parent = baseplateList

    local function addBaseplateButton(order, label, callback)
        local button = Instance.new("TextButton")
        button.Name = (label:gsub("[^%w]", "")) .. "Button"
        button.Size = UDim2.new(1, -8, 0, 36)
        button.LayoutOrder = order
        styleButton(button, label)
        button.Parent = baseplateList
        button.Activated:Connect(callback)
        return button
    end

    -- FE locust sends its setup commands in chat first.
    addBaseplateButton(1, "FE locust", function()
        local messages = {
            "-gh",
            "-gh 105900284766105 89011214394076 80591929991021 74841586768030 79723296413410 71673828053110 18626055142 18625377030 17314457081 17606680159",
            "-sh",
            "-pd",
        }
        local function sendChatMessage(message)
            local textChatService = game:GetService("TextChatService")
            if textChatService.ChatVersion == Enum.ChatVersion.TextChatService then
                local channels = textChatService:FindFirstChild("TextChannels")
                local general = channels and channels:FindFirstChild("RBXGeneral")
                if not general then error("RBXGeneral chat channel was not found") end
                general:SendAsync(message)
            else
                local events = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
                local sayRequest = events and events:FindFirstChild("SayMessageRequest")
                if not sayRequest then error("Legacy chat send event was not found") end
                sayRequest:FireServer(message, "All")
            end
        end
        local success, err = pcall(function()
            for _, message in ipairs(messages) do
                task.wait(1)
                sendChatMessage(message)
            end
            task.wait(1)
            loadstring(game:HttpGet("https://rawscripts.net/raw/UP-Just-a-baseplate.-locust-by-melon-scripter-check-the-description-for-the-hats-223048"))()
        end)
        if not success then warn("FE locust failed: " .. tostring(err)) end
    end)

    -- To add another script: add a { label, url } entry here.
    local baseplateScripts = {
        {"lolita Glicher", "https://raw.githubusercontent.com/Jskfhggjxu/My-Script/refs/heads/main/fe-Lolita-glitcher.lua"},
        {"HackerX", "https://scriptblox.com/raw/UP-Just-a-baseplate.-FE-ServerHcker-X-or-Working-226068"},
        {"FE Admin Noli", "https://raw.githubusercontent.com/Jskfhggjxu/My-Script/refs/heads/main/Admin%20Noli%20-%20Limb%20Reanimation.lua"},
        {"FE Slasher", "https://raw.githubusercontent.com/Jskfhggjxu/My-Script/refs/heads/main/Fe%20Forsaken%20Jason%20-%20Limb%20Reanimation%20v2.lua"},
        {"OpenSource Admin", "https://raw.githubusercontent.com/MelonsStuff/FEVerse/refs/heads/main/OpenSource/Admin.luau"},
        {"FE Terraprisma", "https://scriptblox.com/raw/UP-Just-a-baseplate.-Fe-terraprisma-227130"},
    }
    for index, entry in ipairs(baseplateScripts) do
        addBaseplateButton(index + 1, entry[1], function() runRemote(entry[1], entry[2]) end)
    end

    addButton("Just a Baseplate Hub", function()
        animateWindow(baseplateFrame, not baseplateFrame.Visible)
    end)
end

------------------------------------------------------------------
-- SETTINGS WINDOW
------------------------------------------------------------------
local settingsFrame, settingsHeader, settingsClose = makeWindow("SettingsWindow", "D3rp Client - Settings", UDim2.fromOffset(360, 280), UDim2.new(0.5, 185, 0.5, -140), gui)
settingsFrame.Visible = false
makeDraggable(settingsFrame, settingsHeader)
settingsClose.Activated:Connect(function() animateWindow(settingsFrame, false) end)

local settingsBody = Instance.new("ScrollingFrame")
settingsBody.Name = "SettingsScrollingFrame"
settingsBody.Position = UDim2.fromOffset(10, 55)
settingsBody.Size = UDim2.new(1, -20, 1, -65)
settingsBody.BackgroundTransparency = 1
settingsBody.BorderSizePixel = 0
settingsBody.ScrollBarThickness = 6
settingsBody.ScrollBarImageColor3 = RED
settingsBody.ScrollingDirection = Enum.ScrollingDirection.Y
settingsBody.Active = true
settingsBody.ClipsDescendants = true
settingsBody.AutomaticCanvasSize = Enum.AutomaticSize.None
settingsBody.CanvasSize = UDim2.new(0, 0, 0, 800)
settingsBody.Parent = settingsFrame

local function settingsLabel(name, text, y)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Position = UDim2.fromOffset(0, y)
    label.Size = UDim2.new(1, 0, 0, 22)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = WHITE
    label.Font = Enum.Font.Code
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = settingsBody
    return label
end
local function settingsTextBox(name, placeholder, text, y)
    local box = Instance.new("TextBox")
    box.Name = name
    box.Position = UDim2.fromOffset(0, y)
    box.Size = UDim2.new(1, 0, 0, 32)
    box.BackgroundColor3 = BLACK
    box.BorderColor3 = RED
    box.BorderSizePixel = 1
    box.TextColor3 = WHITE
    box.PlaceholderColor3 = Color3.fromRGB(180, 180, 180)
    box.PlaceholderText = placeholder
    box.Text = text
    box.ClearTextOnFocus = false
    box.Font = Enum.Font.Code
    box.TextSize = 15
    box.Parent = settingsBody
    addDoubleOutline(box, 1)
    return box
end
local function settingsButton(name, text, y, height, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Position = UDim2.fromOffset(0, y)
    button.Size = UDim2.new(1, 0, 0, height or 32)
    styleButton(button, text, color)
    button.TextSize = 13
    button.Parent = settingsBody
    return button
end

-- Dynamic animations toggle
local dynamicButton = settingsButton("DynamicAnimationsButton", "Enable Dynamic animations: ON", 0, 42)
dynamicButton.TextSize = 15
dynamicButton.TextWrapped = true
dynamicButton.Activated:Connect(function()
    dynamicAnimations = not dynamicAnimations
    setButtonText(dynamicButton, "Enable Dynamic animations: " .. (dynamicAnimations and "ON" or "OFF"))
end)
local settingsHint = settingsLabel("SettingsHint", "Smooth dragging and window transitions.\nUtility controls are managed below.", 46)
settingsHint.Size = UDim2.new(1, 0, 0, 42)
settingsHint.TextWrapped = true

-- Fly speed slider
local flySpeedLabel = settingsLabel("FlySpeedLabel", "Fly Speed: " .. tostring(flySpeed), 95)
local flySpeedTrack = Instance.new("TextButton")
flySpeedTrack.Name = "FlySpeedSliderTrack"
flySpeedTrack.Position = UDim2.fromOffset(0, 120)
flySpeedTrack.Size = UDim2.new(1, 0, 0, 18)
flySpeedTrack.Text = ""
flySpeedTrack.BackgroundColor3 = Color3.fromRGB(45, 0, 0)
flySpeedTrack.BorderSizePixel = 1
flySpeedTrack.BorderColor3 = RED
flySpeedTrack.AutoButtonColor = false
flySpeedTrack.Parent = settingsBody

local flySpeedFill = Instance.new("Frame")
flySpeedFill.Name = "Fill"
flySpeedFill.Size = UDim2.new(math.clamp(flySpeed / 200, 0, 1), 0, 1, 0)
flySpeedFill.BackgroundColor3 = RED
flySpeedFill.BorderSizePixel = 0
flySpeedFill.Parent = flySpeedTrack

local flySpeedKnob = Instance.new("Frame")
flySpeedKnob.Name = "Knob"
flySpeedKnob.AnchorPoint = Vector2.new(0.5, 0.5)
flySpeedKnob.Position = UDim2.new(math.clamp(flySpeed / 200, 0, 1), 0, 0.5, 0)
flySpeedKnob.Size = UDim2.fromOffset(10, 24)
flySpeedKnob.BackgroundColor3 = WHITE
flySpeedKnob.BorderColor3 = RED
flySpeedKnob.BorderSizePixel = 1
flySpeedKnob.Parent = flySpeedTrack

local draggingFlySlider = false
local function setFlySpeedFromX(x)
    local width = math.max(1, flySpeedTrack.AbsoluteSize.X)
    local alpha = math.clamp((x - flySpeedTrack.AbsolutePosition.X) / width, 0, 1)
    flySpeed = math.clamp(math.floor(alpha * 200 + 0.5), 1, 200)
    local fraction = flySpeed / 200
    flySpeedLabel.Text = "Fly Speed: " .. tostring(flySpeed)
    if dynamicAnimations then
        tween(flySpeedFill, 0.08, {Size = UDim2.new(fraction, 0, 1, 0)}, Enum.EasingStyle.Quad)
        tween(flySpeedKnob, 0.08, {Position = UDim2.new(fraction, 0, 0.5, 0)}, Enum.EasingStyle.Quad)
    else
        flySpeedFill.Size = UDim2.new(fraction, 0, 1, 0)
        flySpeedKnob.Position = UDim2.new(fraction, 0, 0.5, 0)
    end
end
flySpeedTrack.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingFlySlider = true
        setFlySpeedFromX(input.Position.X)
    end
end)
track(UIS.InputChanged:Connect(function(input)
    if draggingFlySlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        setFlySpeedFromX(input.Position.X)
    end
end))
track(UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        draggingFlySlider = false
    end
end))

-- Window sizing controls
local function addResizeControls(frame, minSize, maxSize, buttonText, y)
    local enabled = false
    local toggle = settingsButton(frame.Name .. "SizableModeButton", buttonText .. ": OFF", y, 32)

    local handle = Instance.new("TextButton")
    handle.Name = frame.Name .. "ResizeHandle"
    handle.Size = UDim2.fromOffset(22, 22)
    handle.Position = UDim2.new(1, -22, 1, -22)
    styleButton(handle, "↘", WHITE)
    handle.Visible = false
    handle.Parent = frame

    local resizing, resizeStart, sizeStart = false, nil, nil
    toggle.Activated:Connect(function()
        enabled = not enabled
        setButtonText(toggle, buttonText .. ": " .. (enabled and "ON" or "OFF"))
        handle.Visible = enabled
    end)
    handle.InputBegan:Connect(function(input)
        if not enabled then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            resizeStart = input.Position
            sizeStart = frame.AbsoluteSize
        end
    end)
    track(UIS.InputChanged:Connect(function(input)
        if not resizing then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - resizeStart
            local newSize = UDim2.fromOffset(
                math.clamp(sizeStart.X + delta.X, minSize.X, maxSize.X),
                math.clamp(sizeStart.Y + delta.Y, minSize.Y, maxSize.Y)
            )
            frame.Size = newSize
            lastWindowSizes[frame] = newSize
        end
    end))
    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = false
        end
    end))
    return toggle, handle
end
addResizeControls(main, Vector2.new(300, 250), Vector2.new(650, 650), "Enable Sizable Mode", 155)

local mainHideButton = settingsButton("MainHideButton", "Hide Main GUI", 195, 32, WHITE)
mainHideButton.Activated:Connect(hideMain)

addResizeControls(settingsFrame, Vector2.new(320, 240), Vector2.new(700, 650), "Enable Settings Resizing", 235)

local resetSizesButton = settingsButton("ResetAllWindowSizesButton", "Reset All Window Sizes", 275, 32, WHITE)
resetSizesButton.Activated:Connect(function()
    for _, frame in ipairs({main, settingsFrame, hubsFrame, ourFrame}) do
        local normalSize = normalSizes[frame]
        if normalSize and frame.Parent then
            lastWindowSizes[frame] = normalSize
            tween(frame, 0.2, {Size = normalSize})
        end
    end
end)

-- (Button Descriptions toggle is added at y = 315 by the tooltip system below.)

-- Max walk speed
local maxSpeedLabel = settingsLabel("MaxWalkSpeedLabel", "Set Max Walk Speed (1-10000)", 398)
local maxSpeedInput = settingsTextBox("MaxWalkSpeedInput", "Type maximum walk speed", tostring(maxWalkSpeed), 423)
local applyMaxSpeedButton = settingsButton("ApplyMaxWalkSpeedButton", "Apply Max Walk Speed", 461, 32)
applyMaxSpeedButton.Activated:Connect(function()
    local number = tonumber(maxSpeedInput.Text)
    if not number or number ~= number then
        maxSpeedLabel.Text = "Enter a valid number from 1 to 10000"
        return
    end
    maxWalkSpeed = math.clamp(math.floor(number + 0.5), 1, 10000)
    maxSpeedInput.Text = tostring(maxWalkSpeed)
    maxSpeedLabel.Text = "Max Walk Speed: " .. tostring(maxWalkSpeed)
    setWalkSpeedSlider(math.min(walkSpeed, maxWalkSpeed))
end)

-- Hide / show keybind
local hideKeyHint = settingsLabel("HideKeybindHint", "Hide/Show keybind (current: Q)", 503)
local hideKeyInput = settingsTextBox("HideKeybindInput", "Type a key, e.g. Q, G, F", "", 528)
local setHideKeyButton = settingsButton("SetHideKeybindButton", "Set Hide Keybind", 566, 32)
setHideKeyButton.Activated:Connect(function()
    local typed = string.lower((hideKeyInput.Text:gsub("%s+", "")))
    local found
    for _, keyCode in ipairs(Enum.KeyCode:GetEnumItems()) do
        if string.lower(keyCode.Name) == typed and keyCode ~= Enum.KeyCode.Unknown then
            found = keyCode
            break
        end
    end
    if not found then
        hideKeyHint.Text = "Invalid key. Try Q, G, F, Space, etc."
        return
    end
    hideKeyCode = found
    hideKeyHint.Text = "Hide/Show keybind (current: " .. found.Name .. ")"
end)

-- Theme presets (colors fade smoothly)
settingsLabel("ThemeTitle", "Interface Theme", 610).TextSize = 16
local themePresets = {
    {name = "Red", color = Color3.fromRGB(255, 0, 0)},
    {name = "Purple", color = Color3.fromRGB(180, 80, 255)},
    {name = "Blue", color = Color3.fromRGB(55, 145, 255)},
    {name = "Green", color = Color3.fromRGB(50, 220, 120)},
    {name = "Gold", color = Color3.fromRGB(255, 195, 45)},
    {name = "Cyan", color = Color3.fromRGB(45, 220, 235)},
}
local function isThemeButtonPart(object)
    if string.find(object.Name, "ThemeButton", 1, true) then return true end
    local parent = object.Parent
    return parent ~= nil and string.find(parent.Name, "ThemeButton", 1, true) ~= nil
end
local function applyTheme(color)
    ACCENT = color
    THEME_TEXT = color
    for _, object in ipairs(gui:GetDescendants()) do
        if not isThemeButtonPart(object) then
            if object.Name == "TabIndicator" then
                quickTween(object, 0.3, {BackgroundColor3 = color})
            elseif object:IsA("UIStroke") and object.Name == "BrightRedOutline" then
                quickTween(object, 0.3, {Color = color})
            elseif object:IsA("GuiObject") and object.BorderSizePixel > 0 then
                quickTween(object, 0.3, {BorderColor3 = color})
            end
            if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
                quickTween(object, 0.3, {TextColor3 = color})
            end
            if object:IsA("ScrollingFrame") then
                object.ScrollBarImageColor3 = color
            end
        end
    end
end
for index, preset in ipairs(themePresets) do
    local column = (index - 1) % 2
    local row = math.floor((index - 1) / 2)
    local themeButton = Instance.new("TextButton")
    themeButton.Name = preset.name .. "ThemeButton"
    themeButton.Position = UDim2.new(column * 0.5, column * 5, 0, 640 + row * 40)
    themeButton.Size = UDim2.new(0.5, -5, 0, 34)
    styleButton(themeButton, preset.name, preset.color)
    themeButton.BorderColor3 = preset.color
    local stroke = themeButton:FindFirstChild("BrightRedOutline")
    if stroke then stroke.Color = preset.color end
    themeButton.Parent = settingsBody
    themeButton.Activated:Connect(function() applyTheme(preset.color) end)
end

currentPage = menuPage
addButton("Settings", function() animateWindow(settingsFrame, not settingsFrame.Visible) end)

------------------------------------------------------------------
-- KEYBINDS / CHARACTER EVENTS
------------------------------------------------------------------
track(UIS.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == hideKeyCode then
        if mainHidden then showMain() else hideMain() end
    end
end))

track(player.CharacterAdded:Connect(function(character)
    stopFly()
    clearInvisible()
    if invisibleEnabled then applyInvisible(character) end
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid then
        -- Only re-apply values you actually changed, so games with their own speeds still work.
        if walkSpeed ~= 16 then humanoid.WalkSpeed = walkSpeed end
        if jumpPower ~= 50 then humanoid.UseJumpPower = true; humanoid.JumpPower = jumpPower end
    end
end))

for _, object in ipairs(gui:GetDescendants()) do rememberText(object) end

-- Order inside each tab.
local orderedItems = {
    -- Movement
    FlyOFFButton = 10,
    NoclipOFFButton = 20,
    WalkSpeedSliderRow = 30,
    JumpPowerSliderRow = 40,
    InfiniteJumpOFFButton = 50,
    ResetMovementButton = 60,
    ClickTPOFFButton = 70,
    -- Visuals
    InvisibleOFFButton = 10,
    ESPOFFButton = 20,
    ItemESPOFFButton = 30,
    -- Fun
    TouchFlingButton = 10,
    DestroyAllTouchFlingScriptsButton = 20,
    -- Scripts
    HubsButton = 10,
    OurScriptsButton = 15,
    JustaBaseplateHubButton = 20,
    -- Menu
    CreditsButton = 10,
    HideGUIQButton = 20,
    SettingsButton = 30,
}
for _, page in pairs(tabPages) do
    for _, item in ipairs(page:GetChildren()) do
        if item:IsA("GuiObject") then
            item.LayoutOrder = orderedItems[item.Name] or 90
        end
    end
end

-- Show how many things are on the menu (buttons and sliders across every tab).
local function updateMenuCount()
    local total = 0
    for _, page in pairs(tabPages) do
        for _, item in ipairs(page:GetChildren()) do
            if item:IsA("GuiObject") then total += 1 end
        end
    end
    setButtonText(menuCountLabel, "Items: " .. total)
end
updateMenuCount()

------------------------------------------------------------------
-- BUTTON TOOLTIPS
------------------------------------------------------------------
local tooltipsEnabled = true

local tooltipDescriptions = {
    ["Settings"] = "Open the settings menu to customize your client.",
    ["Movement"] = "Fly, noclip, speed, jump, and teleport controls.",
    ["Visuals"] = "Invisibility and ESP options.",
    ["Fun"] = "Just-for-fun tools.",
    ["FPS Counter"] = "Show your frames per second on screen (drag it anywhere).",
    ["Scripts"] = "Script hubs and game-specific hubs.",
    ["Menu"] = "Credits, hide GUI, and settings.",
    ["Hubs"] = "Open the available hubs menu.",
    ["Our Scripts"] = "Open our own collection of scripts.",
    ["Credits"] = "View the credits for this client.",
    ["Hide GUI (Q)"] = "Hide the main menu. Press your hide key to show it again.",
    ["DISCONNECT"] = "Leave the current game.",
    ["REJOIN"] = "Reconnect to the current game.",
    ["RESET"] = "Reset your character.",
    ["Noclip"] = "Toggle noclip mode.",
    ["Invisible"] = "Hide your character on your screen (other players can still see you).",
    ["ESP"] = "Toggle player ESP.",
    ["Item ESP"] = "Toggle item ESP.",
    ["Fly"] = "Toggle flight mode (WASD, Space, Shift).",
    ["Infinite Jump"] = "Toggle infinite jumping.",
    ["Reset Movement"] = "Restore your movement settings.",
    ["Click TP"] = "Toggle click teleport.",
    ["Enable Leet Speak"] = "Change text into Leet Speak.",
    ["Disable Leet Speak"] = "Change text back to normal.",
    ["Enable Dynamic animations"] = "Toggle smooth dragging and window transitions.",
    ["Apply Max Walk Speed"] = "Apply the maximum walk speed setting.",
    ["Set Hide Keybind"] = "Choose the key used to hide and show the GUI.",
    ["Reset All Window Sizes"] = "Restore all windows to their original sizes.",
    ["Enable Sizable Mode"] = "Allow the main window to be resized.",
    ["Enable Settings Resizing"] = "Allow the settings window to be resized.",
    ["Hide Main GUI"] = "Hide the main menu.",
    ["Just a Baseplate Hub"] = "Open the Baseplate hub.",
    ["Infinite Yield"] = "Load Infinite Yield.",
    ["AirHub"] = "Load AirHub.",
    ["Add Script Button"] = "Create a button from the name and script you typed.",
    ["Role ESP"] = "Highlight murderer (red), sheriff (blue), and innocents (green).",
    ["Gun ESP"] = "Highlight the dropped gun in yellow, visible through walls.",
    ["Role + Gun ESP (E)"] = "Role and gun drop ESP. Press E to toggle it on and off.",
    ["Back"] = "Return to the previous menu.",
}

local tooltipScreen = Instance.new("ScreenGui")
tooltipScreen.Name = "D3rpTooltipOverlay"
tooltipScreen.ResetOnSpawn = false
tooltipScreen.DisplayOrder = 1000
tooltipScreen.IgnoreGuiInset = true
tooltipScreen.Parent = playerGui
table.insert(extraGuis, tooltipScreen)

local tooltipFrame = Instance.new("Frame")
tooltipFrame.Name = "Tooltip"
tooltipFrame.Size = UDim2.fromOffset(230, 52)
tooltipFrame.BackgroundColor3 = BLACK
tooltipFrame.BorderSizePixel = 0
tooltipFrame.Visible = false
tooltipFrame.ZIndex = 1000
tooltipFrame.Parent = tooltipScreen

local tooltipStroke = Instance.new("UIStroke")
tooltipStroke.Color = RED
tooltipStroke.Thickness = 2
tooltipStroke.Parent = tooltipFrame

local tooltipText = Instance.new("TextLabel")
tooltipText.Size = UDim2.new(1, -14, 1, -10)
tooltipText.Position = UDim2.fromOffset(7, 5)
tooltipText.BackgroundTransparency = 1
tooltipText.TextColor3 = WHITE
tooltipText.Font = Enum.Font.Code
tooltipText.TextSize = 13
tooltipText.TextWrapped = true
tooltipText.TextXAlignment = Enum.TextXAlignment.Left
tooltipText.TextYAlignment = Enum.TextYAlignment.Center
tooltipText.ZIndex = 1001
tooltipText.Parent = tooltipFrame

local tooltipToken = 0

local function moveTooltip()
    if not tooltipFrame.Visible then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local mouseLocation = UIS:GetMouseLocation()
    local viewport = camera.ViewportSize
    local x = math.clamp(mouseLocation.X + 16, 0, viewport.X - 240)
    local y = math.clamp(mouseLocation.Y + 16, 0, viewport.Y - 62)
    tooltipFrame.Position = UDim2.fromOffset(x, y)
end

local function showTooltip(description)
    if not tooltipsEnabled or not description then return end
    tooltipToken += 1
    tooltipText.Text = description
    tooltipFrame.Visible = true
    moveTooltip()
end

local function hideTooltip()
    tooltipToken += 1
    tooltipFrame.Visible = false
end

local tooltipSkipNames = {
    TooltipToggleButton = true,
    ConfirmCloseButton = true,
    CancelCloseButton = true,
}

local function attachTooltip(button)
    if not button:IsA("TextButton") then return end
    if tooltipSkipNames[button.Name] then return end
    if button:GetAttribute("D3rpTooltipConnected") then return end
    button:SetAttribute("D3rpTooltipConnected", true)

    local function getDescription()
        local text = originalTexts[button] or button.Text
        if text == "" then return nil end
        local description = tooltipDescriptions[text]
        if not description then
            local cleanText = (text:gsub(": ON$", ""))
            cleanText = (cleanText:gsub(": OFF$", ""))
            description = tooltipDescriptions[cleanText]
        end
        return description or ("Click to use " .. text .. ".")
    end

    button.MouseEnter:Connect(function() showTooltip(getDescription()) end)
    button.MouseLeave:Connect(hideTooltip)
    button.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then moveTooltip() end
    end)
    -- Mobile: tap to show the description briefly.
    button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            showTooltip(getDescription())
            local thisToken = tooltipToken
            task.delay(2.5, function()
                if tooltipToken == thisToken then hideTooltip() end
            end)
        end
    end)
end

local function watchGui(screenGui)
    for _, object in ipairs(screenGui:GetDescendants()) do attachTooltip(object) end
    screenGui.DescendantAdded:Connect(attachTooltip)
end
watchGui(gui)
watchGui(hubsGui)
local baseplateGuiInstance = playerGui:FindFirstChild("D3rpJustABaseplateHubGui")
if baseplateGuiInstance then watchGui(baseplateGuiInstance) end

-- Button Descriptions toggle (Settings, y = 315)
local tooltipToggle = Instance.new("TextButton")
tooltipToggle.Name = "TooltipToggleButton"
tooltipToggle.Position = UDim2.fromOffset(0, 315)
tooltipToggle.Size = UDim2.new(1, 0, 0, 32)
styleButton(tooltipToggle, "Button Descriptions: ON")
tooltipToggle.TextSize = 14
tooltipToggle.Parent = settingsBody
rememberText(tooltipToggle)
tooltipToggle.Activated:Connect(function()
    tooltipsEnabled = not tooltipsEnabled
    setButtonText(tooltipToggle, "Button Descriptions: " .. (tooltipsEnabled and "ON" or "OFF"))
    if not tooltipsEnabled then hideTooltip() end
end)

------------------------------------------------------------------
-- FPS COUNTER (toggle in Settings)
------------------------------------------------------------------
do
    local fpsEnabled = false
    local frameCount, elapsed = 0, 0

    local fpsFrame = Instance.new("Frame")
    fpsFrame.Name = "FPSCounter"
    fpsFrame.Size = UDim2.fromOffset(92, 28)
    fpsFrame.Position = UDim2.fromOffset(10, 10)
    fpsFrame.BackgroundColor3 = BLACK
    fpsFrame.BorderSizePixel = 0
    fpsFrame.Active = true
    fpsFrame.Visible = false
    fpsFrame.Parent = gui
    addDoubleOutline(fpsFrame, 1)

    local fpsLabel = Instance.new("TextLabel")
    fpsLabel.Name = "FPSLabel"
    fpsLabel.Size = UDim2.fromScale(1, 1)
    fpsLabel.BackgroundTransparency = 1
    fpsLabel.Text = "FPS: --"
    fpsLabel.TextColor3 = WHITE
    fpsLabel.Font = Enum.Font.Code
    fpsLabel.TextSize = 14
    fpsLabel.Parent = fpsFrame
    makeDraggable(fpsFrame, fpsFrame)

    local fpsToggle = settingsButton("FPSCounterToggleButton", "FPS Counter: OFF", 355, 32)
    fpsToggle.TextSize = 14
    rememberText(fpsToggle)
    fpsToggle.Activated:Connect(function()
        fpsEnabled = not fpsEnabled
        setButtonText(fpsToggle, "FPS Counter: " .. (fpsEnabled and "ON" or "OFF"))
        fpsFrame.Visible = fpsEnabled
        frameCount, elapsed = 0, 0
        fpsLabel.Text = "FPS: --"
    end)

    -- Updates twice a second; does nothing while the counter is off.
    track(RunService.RenderStepped:Connect(function(dt)
        if not fpsEnabled then return end
        frameCount += 1
        elapsed += dt
        if elapsed >= 0.5 then
            local fps = math.floor(frameCount / elapsed + 0.5)
            fpsLabel.Text = "FPS: " .. fps
            fpsLabel.TextColor3 = fps >= 50 and Color3.fromRGB(80, 255, 120)
                or (fps >= 30 and Color3.fromRGB(255, 200, 60) or RED)
            frameCount, elapsed = 0, 0
        end
    end))
end

------------------------------------------------------------------
-- CLOSE CONFIRMATION
------------------------------------------------------------------
do
local closeBusy = false

local closeOverlay = Instance.new("Frame")
closeOverlay.Name = "CloseConfirmationOverlay"
closeOverlay.Size = UDim2.fromScale(1, 1)
closeOverlay.BackgroundColor3 = BLACK
closeOverlay.BackgroundTransparency = 1
closeOverlay.BorderSizePixel = 0
closeOverlay.Visible = false
closeOverlay.Active = true
closeOverlay.ZIndex = 100
closeOverlay.Parent = gui

local confirmFrame = Instance.new("Frame")
confirmFrame.Name = "CloseConfirmation"
confirmFrame.AnchorPoint = Vector2.new(0.5, 0.5)
confirmFrame.Position = UDim2.fromScale(0.5, 0.5)
confirmFrame.Size = UDim2.fromOffset(340, 175)
confirmFrame.BackgroundColor3 = BLACK
confirmFrame.BorderSizePixel = 0
confirmFrame.ZIndex = 101
confirmFrame.Parent = closeOverlay
addDoubleOutline(confirmFrame, 3)

local confirmScale = Instance.new("UIScale")
confirmScale.Scale = 0.7
confirmScale.Parent = confirmFrame

local confirmTitle = Instance.new("TextLabel")
confirmTitle.Size = UDim2.new(1, -20, 0, 35)
confirmTitle.Position = UDim2.fromOffset(10, 12)
confirmTitle.BackgroundTransparency = 1
confirmTitle.Text = "ARE YOU SURE?"
confirmTitle.TextColor3 = RED
confirmTitle.Font = Enum.Font.Code
confirmTitle.TextSize = 21
confirmTitle.ZIndex = 102
confirmTitle.Parent = confirmFrame

local confirmDescription = Instance.new("TextLabel")
confirmDescription.Size = UDim2.new(1, -24, 0, 48)
confirmDescription.Position = UDim2.fromOffset(12, 52)
confirmDescription.BackgroundTransparency = 1
confirmDescription.Text = "Are you sure you want to close D3rp Client?"
confirmDescription.TextColor3 = WHITE
confirmDescription.Font = Enum.Font.Code
confirmDescription.TextSize = 14
confirmDescription.TextWrapped = true
confirmDescription.ZIndex = 102
confirmDescription.Parent = confirmFrame

local function makeConfirmButton(name, label, x)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Size = UDim2.fromOffset(135, 35)
    button.Position = UDim2.fromOffset(x, 120)
    button.BackgroundColor3 = BLACK
    button.BorderSizePixel = 0
    button.Text = label
    button.TextColor3 = WHITE
    button.Font = Enum.Font.Code
    button.TextSize = 14
    button.AutoButtonColor = false
    button.ZIndex = 102
    button.Parent = confirmFrame
    addDoubleOutline(button, 1)
    button.MouseEnter:Connect(function() tween(button, 0.12, {BackgroundColor3 = DARK_RED}) end)
    button.MouseLeave:Connect(function() tween(button, 0.12, {BackgroundColor3 = BLACK}) end)
    return button
end
local yesButton = makeConfirmButton("ConfirmCloseButton", "YES, CLOSE", 22)
local cancelButton = makeConfirmButton("CancelCloseButton", "CANCEL", 183)

local function openConfirmation()
    if closeBusy or closeOverlay.Visible then return end
    hideTooltip()
    closeOverlay.Visible = true
    closeOverlay.BackgroundTransparency = 1
    confirmScale.Scale = 0.7
    tween(closeOverlay, 0.2, {BackgroundTransparency = 0.35})
    tween(confirmScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

local function cancelConfirmation()
    if closeBusy or not closeOverlay.Visible then return end
    tween(confirmScale, 0.16, {Scale = 0.75}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    local fade = tween(closeOverlay, 0.18, {BackgroundTransparency = 1})
    if fade then fade.Completed:Wait() end
    if closeOverlay.Parent then closeOverlay.Visible = false end
end

-- Fully shuts the client down: features off, connections disconnected, GUIs destroyed.
local function shutdownClient()
    stopFly()
    setNoclip(false)
    setInvisible(false)
    for _, connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    for _, extra in ipairs(extraGuis) do
        if extra and extra.Parent then extra:Destroy() end
    end
    gui:Destroy()
end

local function closeD3rpClient()
    if closeBusy then return end
    closeBusy = true
    yesButton.Active = false
    cancelButton.Active = false
    closeButton.Active = false

    tween(confirmScale, 0.18, {Scale = 0.8})
    local popupFade = tween(closeOverlay, 0.18, {BackgroundTransparency = 1})
    if popupFade then popupFade.Completed:Wait() end

    local scale = main:FindFirstChild("CloseAnimationScale")
    if not scale then
        scale = Instance.new("UIScale")
        scale.Name = "CloseAnimationScale"
        scale.Scale = 1
        scale.Parent = main
    end
    local shrink = tween(scale, 0.4, {Scale = 0.55}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
    tween(main, 0.32, {BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

    for _, object in ipairs(main:GetDescendants()) do
        if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
            quickTween(object, 0.25, {TextTransparency = 1, BackgroundTransparency = 1})
        elseif object:IsA("UIStroke") then
            quickTween(object, 0.25, {Transparency = 1})
        end
    end

    if shrink then shrink.Completed:Wait() end
    shutdownClient()
end

closeButton.Activated:Connect(openConfirmation)
yesButton.Activated:Connect(closeD3rpClient)
cancelButton.Activated:Connect(cancelConfirmation)
end

------------------------------------------------------------------
-- NOTIFICATIONS (slide in, stack, drag down to dismiss)
------------------------------------------------------------------
do
local joinNoticeGui = Instance.new("ScreenGui")
joinNoticeGui.Name = "D3rpJoinNotifications"
joinNoticeGui.ResetOnSpawn = false
joinNoticeGui.DisplayOrder = 200
joinNoticeGui.Parent = playerGui
table.insert(extraGuis, joinNoticeGui)

local noticeStack = Instance.new("Frame")
noticeStack.Name = "NotificationStack"
noticeStack.AnchorPoint = Vector2.new(1, 0)
noticeStack.Position = UDim2.new(1, -18, 0, 18)
noticeStack.Size = UDim2.fromOffset(300, 500)
noticeStack.BackgroundTransparency = 1
noticeStack.Parent = joinNoticeGui

local notifications = {}
local draggingNotice = nil
local dragStartY = 0
local dragStartPosition
local dragDistance = 0

local function setNoticeTransparency(card, amount)
    amount = math.clamp(amount, 0, 1)
    if not card or not card.Parent then return end
    card.BackgroundTransparency = 0.05 + amount * 0.95
    for _, object in ipairs(card:GetDescendants()) do
        if object:IsA("TextLabel") then
            object.TextTransparency = amount
        elseif object:IsA("UIStroke") then
            object.Transparency = amount
        elseif object:IsA("Frame") then
            object.BackgroundTransparency = amount
        end
    end
end

local function reflowNotices()
    for index, card in ipairs(notifications) do
        if card.Parent and card ~= draggingNotice then
            TweenService:Create(
                card,
                TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                {Position = UDim2.fromOffset(0, (index - 1) * 74)}
            ):Play()
        end
    end
end

local function removeNotice(card)
    for index, existing in ipairs(notifications) do
        if existing == card then
            table.remove(notifications, index)
            break
        end
    end
    if draggingNotice == card then draggingNotice = nil end
    if card and card.Parent then card:Destroy() end
    reflowNotices()
end

local function fadeNotice(card, delay)
    task.delay(delay, function()
        while card.Parent and draggingNotice == card do task.wait(0.1) end
        if not card.Parent then return end
        local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad)
        TweenService:Create(card, info, {BackgroundTransparency = 1}):Play()
        for _, object in ipairs(card:GetDescendants()) do
            if object:IsA("TextLabel") then
                TweenService:Create(object, info, {TextTransparency = 1}):Play()
            elseif object:IsA("UIStroke") then
                TweenService:Create(object, info, {Transparency = 1}):Play()
            elseif object:IsA("Frame") then
                TweenService:Create(object, info, {BackgroundTransparency = 1}):Play()
            end
        end
        task.wait(0.65)
        removeNotice(card)
    end)
end

local function makeNoticeCard(name)
    local card = Instance.new("Frame")
    card.Name = name
    card.Size = UDim2.fromOffset(300, 64)
    card.Position = UDim2.fromOffset(320, 0) -- starts off to the right, then slides in
    card.BackgroundColor3 = BLACK
    card.BackgroundTransparency = 0.05
    card.BorderSizePixel = 0
    card.ClipsDescendants = true
    card.Parent = noticeStack

    local stroke = Instance.new("UIStroke")
    stroke.Name = "NotificationOutline"
    stroke.Color = ACCENT
    stroke.Thickness = 2
    stroke.Parent = card

    card.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingNotice = card
            dragStartY = input.Position.Y
            dragStartPosition = card.Position
            dragDistance = 0
        end
    end)
    return card
end

local function pushNotice(card)
    table.insert(notifications, 1, card)
    reflowNotices()
    fadeNotice(card, 5)
end

local function createJoinNotification(joiningPlayer)
    local card = makeNoticeCard("JoinNotification")

    local accent = Instance.new("Frame")
    accent.Name = "AccentLine"
    accent.Size = UDim2.new(0, 5, 1, 0)
    accent.BackgroundColor3 = ACCENT
    accent.BorderSizePixel = 0
    accent.Parent = card

    local title = Instance.new("TextLabel")
    title.Name = "NotificationTitle"
    title.Position = UDim2.fromOffset(15, 7)
    title.Size = UDim2.new(1, -25, 0, 20)
    title.BackgroundTransparency = 1
    title.Text = "PLAYER JOINED"
    title.TextColor3 = ACCENT
    title.Font = Enum.Font.Code
    title.TextSize = 13
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = card

    local message = Instance.new("TextLabel")
    message.Name = "PlayerName"
    message.Position = UDim2.fromOffset(15, 29)
    message.Size = UDim2.new(1, -25, 0, 25)
    message.BackgroundTransparency = 1
    message.Text = joiningPlayer.DisplayName .. "  (@" .. joiningPlayer.Name .. ")"
    message.TextColor3 = WHITE
    message.Font = Enum.Font.Code
    message.TextSize = 13
    message.TextTruncate = Enum.TextTruncate.AtEnd
    message.TextXAlignment = Enum.TextXAlignment.Left
    message.Parent = card

    pushNotice(card)
end

local function createBannerNotification(name, text, color, font, size)
    local card = makeNoticeCard(name)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -16, 1, 0)
    label.Position = UDim2.fromOffset(8, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color
    label.Font = font
    label.TextSize = size
    label.Parent = card
    pushNotice(card)
end

track(UIS.InputChanged:Connect(function(input)
    if not draggingNotice then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local deltaY = input.Position.Y - dragStartY
        dragDistance = math.max(0, deltaY)
        draggingNotice.Position = UDim2.new(0, 0, 0, dragStartPosition.Y.Offset + deltaY)
        setNoticeTransparency(draggingNotice, math.clamp(dragDistance / 150, 0, 1))
    end
end))

track(UIS.InputEnded:Connect(function(input)
    if not draggingNotice then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        local card = draggingNotice
        draggingNotice = nil
        if dragDistance >= 150 then
            removeNotice(card)
        else
            setNoticeTransparency(card, 0)
            reflowNotices()
        end
    end
end))

track(Players.PlayerAdded:Connect(function(joiningPlayer)
    if joiningPlayer ~= player then createJoinNotification(joiningPlayer) end
end))

-- Owner welcome
if player.UserId == OWNER_USER_ID then
    createBannerNotification("OwnerWelcomeNotification", "WELCOME OWNER", ACCENT, Enum.Font.Code, 19)
end

-- Owner already in the lobby
for _, lobbyPlayer in ipairs(Players:GetPlayers()) do
    if lobbyPlayer.UserId == OWNER_USER_ID and lobbyPlayer ~= player then
        createBannerNotification("OwnerInLobbyNotification", "THE OWNER IS IN YOUR LOBBY", WHITE, Enum.Font.GothamBold, 15)
        break
    end
end
end

------------------------------------------------------------------
-- STARTUP INTRO
-- Red flashes, laugh sound, message card morphs into the main GUI.
-- Audio availability depends on Roblox permissions; change the ID if needed.
------------------------------------------------------------------
do
main.Visible = false
local introGui = Instance.new("ScreenGui")
introGui.Name = "D3rpStartupIntro"
introGui.IgnoreGuiInset = true
introGui.ResetOnSpawn = false
introGui.DisplayOrder = 100
introGui.Parent = playerGui
table.insert(extraGuis, introGui)

local flash = Instance.new("Frame")
flash.Name = "RedFlash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = RED
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Parent = introGui

local introCard = Instance.new("Frame")
introCard.Name = "IntroSquare"
introCard.AnchorPoint = Vector2.new(0.5, 0.5)
introCard.Position = UDim2.fromScale(0.5, 0.5)
introCard.Size = UDim2.fromOffset(30, 30)
introCard.BackgroundColor3 = BLACK
introCard.BorderSizePixel = 0
introCard.ClipsDescendants = true
introCard.Parent = introGui
addDoubleOutline(introCard, 3)

local introText = Instance.new("TextLabel")
introText.Name = "IntroMessage"
introText.Size = UDim2.new(1, -20, 1, -20)
introText.Position = UDim2.fromOffset(10, 10)
introText.BackgroundTransparency = 1
introText.Text = "Thanks For Using D3rp Client"
introText.TextColor3 = WHITE
introText.Font = Enum.Font.Code
introText.TextSize = 20
introText.TextWrapped = true
introText.TextTransparency = 1
introText.Parent = introCard

local laugh = Instance.new("Sound")
laugh.Name = "StartupLaugh"
laugh.SoundId = "rbxassetid://80268147592899"
laugh.Volume = 0.8
laugh.Parent = introGui
pcall(function() laugh:Play() end)

task.spawn(function()
    for _ = 1, 3 do
        tween(flash, 0.22, {BackgroundColor3 = RED, BackgroundTransparency = 0.05})
        task.wait(0.22)
        tween(flash, 0.32, {BackgroundTransparency = 1})
        task.wait(0.12)
    end
    tween(flash, 0.65, {BackgroundColor3 = BLACK, BackgroundTransparency = 0})
    task.wait(0.25)
    tween(introCard, 0.55, {Size = UDim2.fromOffset(320, 150)})
    task.wait(0.3)
    tween(introText, 0.4, {TextTransparency = 0})
    task.wait(1.6)
    tween(introText, 0.35, {TextTransparency = 1})
    tween(introCard, 0.7, {Size = UDim2.fromOffset(350, 420), BackgroundTransparency = 1})
    task.wait(0.72)
    tween(flash, 0.55, {BackgroundTransparency = 1})
    task.wait(0.58)
    if introGui.Parent then introGui:Destroy() end
    if main.Parent then
        main.Visible = true
        animateWindow(main, true, UDim2.fromOffset(350, 420))
    end
end)
end

print("D3rp Client V1.0.7 loaded!")
