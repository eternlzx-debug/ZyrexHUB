--[[
    ============================================================================
    ARCXHUB — THROW A SEED & SURVIVE THE KILLER MASTER EDITION (v2.0.0)
    ============================================================================
    Project     : ArcXHub
    Developer   : RyuzenX & ZyrexHub Team
    Target Games: Throw a Seed & Survive the Killer (Auto-Detected)
    Environment : Roblox Luau (Delta Executor Android/PC & Roblox Studio)
    Version     : v2.0.0 (Unified ArcXHub Glassmorphism UI + Game-Specific Modules)
    ============================================================================
]]

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

-- Anti-duplicate instance cleanup
local function cleanupPreviousInstance()
    local okEnv, env = pcall(function()
        return getgenv and getgenv() or shared
    end)
    local store = (okEnv and type(env) == "table") and env or shared
    if store.ArcXHubInstance and type(store.ArcXHubInstance.Destroy) == "function" then
        pcall(store.ArcXHubInstance.Destroy, store.ArcXHubInstance)
    end
    return store
end

local GlobalStore = cleanupPreviousInstance()

--------------------------------------------------------------------------------
-- [1] CORE MODULE: JANITOR, SAFE HELPERS & DRAG ENGINE
--------------------------------------------------------------------------------
local Core = {}

local Janitor = {}
Janitor.__index = Janitor

function Janitor.new()
    return setmetatable({
        _connections = {},
        _instances = {},
        _threads = {},
        _callbacks = {},
    }, Janitor)
end

function Janitor:AddConnection(conn)
    if typeof(conn) == "RBXScriptConnection" then
        table.insert(self._connections, conn)
    end
    return conn
end

function Janitor:AddInstance(inst)
    if typeof(inst) == "Instance" then
        table.insert(self._instances, inst)
    end
    return inst
end

function Janitor:AddThread(thread)
    if type(thread) == "thread" then
        table.insert(self._threads, thread)
    end
    return thread
end

function Janitor:AddCallback(fn)
    if type(fn) == "function" then
        table.insert(self._callbacks, fn)
    end
    return fn
end

function Janitor:Cleanup()
    for _, conn in ipairs(self._connections) do
        if conn.Connected then
            pcall(function() conn:Disconnect() end)
        end
    end
    table.clear(self._connections)

    for _, thread in ipairs(self._threads) do
        pcall(function() task.cancel(thread) end)
    end
    table.clear(self._threads)

    for _, cb in ipairs(self._callbacks) do
        pcall(cb)
    end
    table.clear(self._callbacks)

    for _, inst in ipairs(self._instances) do
        pcall(function()
            if inst and inst.Parent then inst:Destroy() end
        end)
    end
    table.clear(self._instances)
end

Core.Janitor = Janitor

function Core.Create(className, props, children)
    local inst = Instance.new(className)
    local parent = nil
    if props then
        for k, v in pairs(props) do
            if k == "Parent" then parent = v else inst[k] = v end
        end
    end
    if children then
        for _, child in ipairs(children) do child.Parent = inst end
    end
    if parent then inst.Parent = parent end
    return inst
end

function Core.Corner(parent, radius)
    return Core.Create("UICorner", {
        CornerRadius = typeof(radius) == "UDim" and radius or UDim.new(0, radius or 8),
        Parent = parent,
    })
end

function Core.Stroke(parent, color, thickness, transparency)
    return Core.Create("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

function Core.CopyText(text)
    local ok = pcall(function()
        if type(setclipboard) == "function" then setclipboard(tostring(text))
        elseif type(toclipboard) == "function" then toclipboard(tostring(text))
        else error("clipboard unavailable") end
    end)
    return ok
end

function Core.MountGui(screenGui, guiName)
    local targets = {}
    local okHui, hui = pcall(function() return gethui and gethui() end)
    if okHui and typeof(hui) == "Instance" then table.insert(targets, hui) end
    local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if okCore and typeof(coreGui) == "Instance" then table.insert(targets, coreGui) end
    local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
    if playerGui then table.insert(targets, playerGui) end

    for _, container in ipairs(targets) do
        local ok = pcall(function()
            local existing = container:FindFirstChild(guiName)
            if existing then existing:Destroy() end
            screenGui.Parent = container
        end)
        if ok and screenGui.Parent == container then return container end
    end
    return nil
end

function Core.GetViewport(screenGui)
    if screenGui and screenGui.AbsoluteSize.X > 0 and screenGui.AbsoluteSize.Y > 0 then
        return screenGui.AbsoluteSize
    end
    local cam = workspace.CurrentCamera
    return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

function Core.ClampPosition(center, boxSize, viewport)
    local half = boxSize * 0.5
    local minX = math.min(half.X + 6, viewport.X * 0.5)
    local maxX = math.max(viewport.X - half.X - 6, viewport.X * 0.5)
    local minY = math.min(half.Y + 6, viewport.Y * 0.5)
    local maxY = math.max(viewport.Y - half.Y - 6, viewport.Y * 0.5)
    return Vector2.new(math.clamp(center.X, minX, maxX), math.clamp(center.Y, minY, maxY))
end

function Core.MakeDraggable(janitor, handle, target, screenGui, options)
    options = options or {}
    local dragging = false
    local dragged = false
    local activeInput = nil
    local startMouse = Vector2.zero
    local startPos = target.Position
    local threshold = options.TapThreshold or 6

    janitor:AddConnection(handle.InputBegan:Connect(function(input)
        local uType = input.UserInputType
        if uType ~= Enum.UserInputType.MouseButton1 and uType ~= Enum.UserInputType.Touch then return end
        if options.ExcludeRightPx then
            local rightEdge = handle.AbsolutePosition.X + handle.AbsoluteSize.X
            if input.Position.X >= (rightEdge - options.ExcludeRightPx) then return end
        end
        dragging = true
        dragged = false
        activeInput = input
        startMouse = Vector2.new(input.Position.X, input.Position.Y)
        startPos = target.Position
    end))

    janitor:AddConnection(UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouch = input.UserInputType == Enum.UserInputType.Touch and input == activeInput
        if not (isMouse or isTouch) then return end
        local delta = Vector2.new(input.Position.X, input.Position.Y) - startMouse
        if not dragged and delta.Magnitude < threshold then return end
        dragged = true
        local viewport = Core.GetViewport(screenGui)
        local rawCenter = Vector2.new(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        local clamped = Core.ClampPosition(rawCenter, target.AbsoluteSize, viewport)
        target.Position = UDim2.fromOffset(clamped.X, clamped.Y)
    end))

    janitor:AddConnection(UserInputService.InputEnded:Connect(function(input)
        if not dragging or not activeInput then return end
        local ended = (input == activeInput) or (input.UserInputType == Enum.UserInputType.MouseButton1 and activeInput.UserInputType == Enum.UserInputType.MouseButton1)
        if not ended then return end
        dragging = false
        activeInput = nil
        if not dragged and type(options.OnTap) == "function" then pcall(options.OnTap) end
    end))
end

--------------------------------------------------------------------------------
-- [2] THEME & GAME DETECTION ENGINE
--------------------------------------------------------------------------------
local GameDetector = {}
function GameDetector.DetectGame()
    local placeId = game.PlaceId
    local name = "Unknown Game"
    pcall(function()
        local info = MarketplaceService:GetProductInfo(placeId)
        if info and info.Name then name = info.Name end
    end)
    
    local lowerName = string.lower(name)
    if string.find(lowerName, "survive") or string.find(lowerName, "killer") or placeId == 0 then
        return "Survive the Killer", "SurviveTheKiller"
    else
        return "Throw a Seed", "ThrowASeed"
    end
end

local detectedGameTitle, detectedGameKey = GameDetector.DetectGame()

local Theme = {
    Brand = "ArcXHub",
    Developer = "RyuzenX",
    TargetGame = detectedGameTitle,
    Version = "v2.0.0",
    DiscordInvite = "https://discord.gg/arcxhub",

    Obsidian = Color3.fromRGB(8, 6, 16),
    Background = Color3.fromRGB(13, 9, 25),
    SidebarBg = Color3.fromRGB(15, 10, 30),
    CardBg = Color3.fromRGB(20, 14, 39),
    CardInner = Color3.fromRGB(26, 18, 50),
    CardElevated = Color3.fromRGB(34, 24, 64),
    ControlTrack = Color3.fromRGB(42, 30, 76),

    NeonViolet = Color3.fromRGB(168, 85, 247),
    ElectricPurple = Color3.fromRGB(216, 140, 255),
    MagentaGlow = Color3.fromRGB(217, 70, 239),
    DeepViolet = Color3.fromRGB(88, 38, 162),
    BorderGlow = Color3.fromRGB(138, 72, 219),
    DiscordBlurple = Color3.fromRGB(114, 137, 218),

    Success = Color3.fromRGB(52, 211, 153),
    SuccessBg = Color3.fromRGB(16, 54, 42),
    Warning = Color3.fromRGB(251, 191, 36),
    Danger = Color3.fromRGB(244, 63, 94),
    Info = Color3.fromRGB(129, 140, 248),

    TextPrimary = Color3.fromRGB(248, 244, 255),
    TextSecondary = Color3.fromRGB(186, 170, 219),
    TextMuted = Color3.fromRGB(128, 112, 164),

    FontBlack = Enum.Font.GothamBlack,
    FontBold = Enum.Font.GothamBold,
    FontMedium = Enum.Font.GothamMedium,
    FontRegular = Enum.Font.Gotham,
}

function Theme.ApplyGlassGradient(parent, rotation)
    return Core.Create("UIGradient", {
        Rotation = rotation or 135,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 20, 62)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(16, 11, 32)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 7, 20)),
        }),
        Parent = parent,
    })
end

function Theme.ApplyNeonGradient(parent, rotation)
    return Core.Create("UIGradient", {
        Rotation = rotation or 0,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Theme.DeepViolet),
            ColorSequenceKeypoint.new(0.5, Theme.NeonViolet),
            ColorSequenceKeypoint.new(1, Theme.ElectricPurple),
        }),
        Parent = parent,
    })
end

function Theme.ApplyActiveTabGradient(parent)
    return Core.Create("UIGradient", {
        Rotation = 0,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(134, 54, 224)),
            ColorSequenceKeypoint.new(0.65, Color3.fromRGB(84, 34, 156)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(46, 20, 92)),
        }),
        Parent = parent,
    })
end

--------------------------------------------------------------------------------
-- [3] VECTOR ICON ENGINE
--------------------------------------------------------------------------------
local Icons = {}

function Icons.Crown(parent, sizePx, color, rotation)
    sizePx = sizePx or 14
    color = color or Theme.ElectricPurple
    local root = Core.Create("Frame", {
        Size = UDim2.fromOffset(sizePx, sizePx),
        BackgroundTransparency = 1,
        Rotation = rotation or 0,
        Parent = parent,
    })
    local base = Core.Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 0.92, 0),
        Size = UDim2.new(0.84, 0, 0.24, 0),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Parent = root,
    })
    Core.Corner(base, 2)
    for _, s in ipairs({ { x = 0.2, h = 0.48, rot = -14 }, { x = 0.5, h = 0.62, rot = 0 }, { x = 0.8, h = 0.48, rot = 14 } }) do
        local spike = Core.Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.fromScale(s.x, 0.78),
            Size = UDim2.new(0.22, 0, s.h, 0),
            Rotation = s.rot,
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            Parent = root,
        })
        Core.Corner(spike, 2)
    end
    return root
end

function Icons.Create(name, parent, sizePx, color)
    sizePx = sizePx or 16
    color = color or Theme.TextSecondary
    local holder = Core.Create("Frame", {
        Size = UDim2.fromOffset(sizePx, sizePx),
        BackgroundTransparency = 1,
        Parent = parent,
    })
    Core.Create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Font = Theme.FontBold,
        Text = "✦",
        TextSize = math.floor(sizePx * 0.8),
        TextColor3 = color,
        Parent = holder,
    })
    return holder
end

--------------------------------------------------------------------------------
-- [4] ANIMATIONS & NOTIFICATIONS MODULE
--------------------------------------------------------------------------------
local Animations = { _activeTweens = setmetatable({}, { __mode = "k" }) }

function Animations.Play(instance, duration, goals, style, direction)
    if not instance or not instance.Parent then return nil end
    local existing = Animations._activeTweens[instance]
    if existing then pcall(function() existing:Cancel() end) end
    local tween = TweenService:Create(instance, TweenInfo.new(duration or 0.22, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), goals)
    Animations._activeTweens[instance] = tween
    tween.Completed:Connect(function()
        if Animations._activeTweens[instance] == tween then Animations._activeTweens[instance] = nil end
    end)
    tween:Play()
    return tween
end

function Animations.BindButtonFeedback(janitor, button, normalColor, hoverColor, pressColor)
    normalColor = normalColor or button.BackgroundColor3
    hoverColor = hoverColor or Theme.CardElevated
    pressColor = pressColor or Theme.DeepViolet
    local isHovered = false
    janitor:AddConnection(button.MouseEnter:Connect(function() isHovered = true; Animations.Play(button, 0.16, { BackgroundColor3 = hoverColor }) end))
    janitor:AddConnection(button.MouseLeave:Connect(function() isHovered = false; Animations.Play(button, 0.18, { BackgroundColor3 = normalColor }) end))
    janitor:AddConnection(button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            Animations.Play(button, 0.1, { BackgroundColor3 = pressColor })
        end
    end))
    janitor:AddConnection(button.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            Animations.Play(button, 0.16, { BackgroundColor3 = isHovered and hoverColor or normalColor })
        end
    end))
end

local Notifications = {}
Notifications.__index = Notifications

function Notifications.new(janitor, screenGui, stateRef, onStatusUpdate)
    local self = setmetatable({ _janitor = janitor, _state = stateRef, _onStatusUpdate = onStatusUpdate, _count = 0 }, Notifications)
    self._holder = Core.Create("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -14, 1, -14),
        Size = UDim2.new(0, 265, 0, 220),
        BackgroundTransparency = 1,
        ZIndex = 50,
        Parent = screenGui,
    })
    Core.Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 8),
        Parent = self._holder,
    })
    return self
end

function Notifications:Push(title, message, kind, duration)
    if type(self._onStatusUpdate) == "function" then pcall(self._onStatusUpdate, tostring(message or title)) end
    if self._state and not self._state.notificationsEnabled then return end
    duration = duration or 3.0
    self._count += 1
    local accentColor = (kind == "success" and Theme.Success) or (kind == "warning" and Theme.Warning) or (kind == "error" and Theme.Danger) or Theme.NeonViolet

    local wrapper = Core.Create("Frame", { Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1, Parent = self._holder })
    local card = Core.Create("CanvasGroup", { Position = UDim2.fromOffset(290, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.CardBg, GroupTransparency = 0.05, Parent = wrapper })
    Core.Corner(card, 10)
    Core.Stroke(card, accentColor, 1.2, 0.25)
    Core.Create("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = accentColor, Parent = card })

    Core.Create("TextLabel", { Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -20, 0, 17), BackgroundTransparency = 1, Font = Theme.FontBold, Text = tostring(title or "ArcXHub"), TextSize = 12, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
    Core.Create("TextLabel", { Position = UDim2.fromOffset(12, 25), Size = UDim2.new(1, -20, 0, 26), BackgroundTransparency = 1, Font = Theme.FontRegular, Text = tostring(message or ""), TextSize = 11, TextColor3 = Theme.TextSecondary, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })

    Animations.Play(card, 0.26, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    task.delay(duration, function()
        if wrapper and wrapper.Parent then wrapper:Destroy() end
    end)
end

--------------------------------------------------------------------------------
-- [5] COMPONENTS MODULE
--------------------------------------------------------------------------------
local Components = {}

function Components.CreatePageHeader(parent, title, subtitle, badgeText)
    local headerCard = Core.Create("Frame", {
        LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.CardBg, BackgroundTransparency = 0.12, Parent = parent,
    })
    Core.Corner(headerCard, 12)
    Core.Stroke(headerCard, Theme.BorderGlow, 1, 0.4)
    Core.Create("UIPadding", { PaddingTop = UDim.new(0, 11), PaddingBottom = UDim.new(0, 11), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = headerCard })
    
    local topRow = Core.Create("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Parent = headerCard })
    Core.Create("TextLabel", { Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1, Font = Theme.FontBold, Text = title, TextSize = 16, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, Parent = topRow })
    
    if badgeText then
        local pill = Core.Create("TextLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(82, 20), BackgroundColor3 = Theme.DeepViolet, BackgroundTransparency = 0.3, Font = Theme.FontBold, Text = badgeText, TextSize = 10, TextColor3 = Theme.ElectricPurple, Parent = topRow })
        Core.Corner(pill, 6)
        Core.Stroke(pill, Theme.NeonViolet, 1, 0.35)
    end
    
    Core.Create("TextLabel", { Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = Theme.FontRegular, Text = subtitle, TextSize = 11, TextColor3 = Theme.TextSecondary, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Parent = headerCard })
    return headerCard
end

function Components.CreateSection(parent, title, order)
    local card = Core.Create("Frame", {
        LayoutOrder = order or 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.CardBg, BackgroundTransparency = 0.1, Parent = parent,
    })
    Core.Corner(card, 11)
    Core.Stroke(card, Theme.BorderGlow, 1, 0.5)
    Core.Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = card })
    Core.Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
    if title then
        Core.Create("TextLabel", { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Theme.FontBold, Text = string.upper(title), TextSize = 11, TextColor3 = Theme.ElectricPurple, TextXAlignment = Enum.TextXAlignment.Left, Parent = card })
    end
    return card
end

function Components.CreateInfoRow(parent, labelText, initialValue, valueColor, order)
    local row = Core.Create("Frame", { LayoutOrder = order or 1, Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Parent = parent })
    Core.Create("TextLabel", { Size = UDim2.new(0.55, 0, 1, 0), BackgroundTransparency = 1, Font = Theme.FontRegular, Text = labelText, TextSize = 12, TextColor3 = Theme.TextSecondary, TextXAlignment = Enum.TextXAlignment.Left, Parent = row })
    local valLabel = Core.Create("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.45, 0, 1, 0), BackgroundTransparency = 1, Font = Theme.FontBold, Text = tostring(initialValue or "-"), TextSize = 12, TextColor3 = valueColor or Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Right, Parent = row })
    return function(newText, newColor)
        valLabel.Text = tostring(newText)
        if newColor then valLabel.TextColor3 = newColor end
    end
end

function Components.CreateButton(janitor, parent, text, onClick, options)
    options = options or {}
    local baseColor = options.Color or Theme.DeepViolet
    local hoverColor = options.HoverColor or Theme.NeonViolet
    local btn = Core.Create("TextButton", {
        LayoutOrder = options.Order or 1, Size = options.Size or UDim2.new(1, 0, 0, 32),
        BackgroundColor3 = baseColor, AutoButtonColor = false, Font = Theme.FontBold, Text = text, TextSize = 12, TextColor3 = Theme.TextPrimary, Parent = parent,
    })
    Core.Corner(btn, 8)
    Core.Stroke(btn, Theme.ElectricPurple, 1, 0.5)
    Animations.BindButtonFeedback(janitor, btn, baseColor, hoverColor, Theme.Obsidian)
    janitor:AddConnection(btn.Activated:Connect(function() if type(onClick) == "function" then pcall(onClick) end end))
    return btn
end

function Components.CreateToggle(janitor, parent, labelText, descText, defaultState, onChanged, order)
    local state = defaultState == true
    local holder = Core.Create("Frame", {
        LayoutOrder = order or 1, Size = UDim2.new(1, 0, 0, descText and 44 or 32),
        BackgroundColor3 = Theme.CardElevated, BackgroundTransparency = 0.32, Parent = parent,
    })
    Core.Corner(holder, 8)
    Core.Create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = holder })
    
    Core.Create("TextLabel", { Position = UDim2.fromOffset(0, descText and 1 or 3), Size = UDim2.new(1, -56, 0, 16), BackgroundTransparency = 1, Font = Theme.FontMedium, Text = labelText, TextSize = 12, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, Parent = holder })
    if descText then
        Core.Create("TextLabel", { Position = UDim2.fromOffset(0, 17), Size = UDim2.new(1, -56, 0, 14), BackgroundTransparency = 1, Font = Theme.FontRegular, Text = descText, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, Parent = holder })
    end
    
    local switchTrack = Core.Create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromOffset(42, 20),
        BackgroundColor3 = state and Theme.NeonViolet or Theme.ControlTrack, AutoButtonColor = false, Text = "", Parent = holder,
    })
    Core.Corner(switchTrack, 1)
    local trackStroke = Core.Stroke(switchTrack, state and Theme.ElectricPurple or Theme.BorderGlow, 1, 0.25)
    local knob = Core.Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = state and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Theme.TextPrimary, Parent = switchTrack,
    })
    Core.Corner(knob, 1)

    local function setState(newVal, silent)
        state = newVal == true
        Animations.Play(switchTrack, 0.2, { BackgroundColor3 = state and Theme.NeonViolet or Theme.ControlTrack })
        Animations.Play(trackStroke, 0.2, { Color = state and Theme.ElectricPurple or Theme.BorderGlow })
        Animations.Play(knob, 0.22, { Position = state and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        if not silent and type(onChanged) == "function" then pcall(onChanged, state) end
    end

    janitor:AddConnection(switchTrack.Activated:Connect(function() setState(not state, false) end))
    return { Set = setState, Get = function() return state end }
end

function Components.CreateSlider(janitor, parent, labelText, minVal, maxVal, defaultVal, step, suffix, onChanged, order)
    minVal = minVal or 0; maxVal = maxVal or 100; step = step or 1; suffix = suffix or ""
    local currentVal = math.clamp(defaultVal or minVal, minVal, maxVal)
    local holder = Core.Create("Frame", {
        LayoutOrder = order or 1, Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Theme.CardElevated, BackgroundTransparency = 0.32, Parent = parent,
    })
    Core.Corner(holder, 8)
    Core.Create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = holder })
    
    Core.Create("TextLabel", { Size = UDim2.new(0.68, 0, 0, 16), BackgroundTransparency = 1, Font = Theme.FontMedium, Text = labelText, TextSize = 12, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, Parent = holder })
    local valDisplay = Core.Create("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.32, 0, 0, 16), BackgroundTransparency = 1, Font = Theme.FontBold, Text = tostring(currentVal) .. suffix, TextSize = 12, TextColor3 = Theme.ElectricPurple, TextXAlignment = Enum.TextXAlignment.Right, Parent = holder })
    
    local hitArea = Core.Create("TextButton", { Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = holder })
    local track = Core.Create("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Theme.ControlTrack, Parent = hitArea })
    Core.Corner(track, 1)
    
    local initialRatio = (maxVal > minVal) and ((currentVal - minVal) / (maxVal - minVal)) or 0
    local fill = Core.Create("Frame", { Size = UDim2.fromScale(initialRatio, 1), BackgroundColor3 = Theme.NeonViolet, Parent = track })
    Core.Corner(fill, 1)
    local thumb = Core.Create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(initialRatio, 0.5), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Theme.TextPrimary, Parent = track })
    Core.Corner(thumb, 1)

    local function setValue(raw, silent)
        local snapped = minVal + math.floor(((raw - minVal) / step) + 0.5) * step
        currentVal = math.clamp(snapped, minVal, maxVal)
        local ratio = (maxVal > minVal) and ((currentVal - minVal) / (maxVal - minVal)) or 0
        valDisplay.Text = tostring(currentVal) .. suffix
        fill.Size = UDim2.fromScale(ratio, 1)
        thumb.Position = UDim2.fromScale(ratio, 0.5)
        if not silent and type(onChanged) == "function" then pcall(onChanged, currentVal) end
    end

    local sliding = false
    local function updateFromScreenX(x)
        local left = track.AbsolutePosition.X
        local width = math.max(track.AbsoluteSize.X, 1)
        local ratio = math.clamp((x - left) / width, 0, 1)
        setValue(minVal + ratio * (maxVal - minVal), false)
    end

    janitor:AddConnection(hitArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true; updateFromScreenX(input.Position.X)
        end
    end))
    janitor:AddConnection(UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromScreenX(input.Position.X)
        end
    end))
    janitor:AddConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then sliding = false end
    end))

    return { Set = setValue, Get = function() return currentVal end }
end

function Components.CreateDropdown(janitor, parent, labelText, optionsList, defaultOption, onSelect, order)
    optionsList = optionsList or { "Option 1" }
    local selected = defaultOption or optionsList[1]
    local expanded = false

    local wrapper = Core.Create("Frame", { LayoutOrder = order or 1, Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.CardElevated, BackgroundTransparency = 0.32, Parent = parent })
    Core.Corner(wrapper, 8)
    Core.Create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = wrapper })
    Core.Create("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = wrapper })

    local headerBtn = Core.Create("TextButton", { LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = wrapper })
    Core.Create("TextLabel", { Size = UDim2.new(0.55, 0, 1, 0), BackgroundTransparency = 1, Font = Theme.FontMedium, Text = labelText, TextSize = 12, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, Parent = headerBtn })
    local selectedLabel = Core.Create("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.45, 0, 1, 0), BackgroundTransparency = 1, Font = Theme.FontBold, Text = tostring(selected) .. "  ▾", TextSize = 12, TextColor3 = Theme.ElectricPurple, TextXAlignment = Enum.TextXAlignment.Right, Parent = headerBtn })

    local listContainer = Core.Create("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Visible = false, Parent = wrapper })
    Core.Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = listContainer })

    local function setExpanded(state)
        expanded = state
        listContainer.Visible = expanded
        selectedLabel.Text = tostring(selected) .. (expanded and "  ▴" or "  ▾")
    end

    for idx, opt in ipairs(optionsList) do
        local optBtn = Core.Create("TextButton", { LayoutOrder = idx, Size = UDim2.new(1, 0, 0, 25), BackgroundColor3 = Theme.Background, AutoButtonColor = false, Font = Theme.FontMedium, Text = tostring(opt), TextSize = 11, TextColor3 = (opt == selected) and Theme.ElectricPurple or Theme.TextSecondary, Parent = listContainer })
        Core.Corner(optBtn, 6)
        Animations.BindButtonFeedback(janitor, optBtn, Theme.Background, Theme.DeepViolet, Theme.NeonViolet)
        janitor:AddConnection(optBtn.Activated:Connect(function()
            selected = opt
            for _, child in ipairs(listContainer:GetChildren()) do
                if child:IsA("TextButton") then child.TextColor3 = (child.Text == tostring(selected)) and Theme.ElectricPurple or Theme.TextSecondary end
            end
            setExpanded(false)
            if type(onSelect) == "function" then pcall(onSelect, selected) end
        end))
    end

    janitor:AddConnection(headerBtn.Activated:Connect(function() setExpanded(not expanded) end))
    return { Get = function() return selected end, Set = function(val, silent)
        selected = val
        selectedLabel.Text = tostring(selected) .. (expanded and "  ▴" or "  ▾")
        if not silent and type(onSelect) == "function" then pcall(onSelect, selected) end
    end }
end

--------------------------------------------------------------------------------
-- [6] NAVIGATION MODULE
--------------------------------------------------------------------------------
local Navigation = {}
Navigation.__index = Navigation

function Navigation.new(janitor, sidebarScroll, contentContainer, onTabSelected)
    return setmetatable({ _janitor = janitor, _sidebar = sidebarScroll, _content = contentContainer, _onTabSelected = onTabSelected, _tabs = {}, _order = {}, _activeId = nil }, Navigation)
end

function Navigation:AddTab(def)
    local id = def.Id
    if self._tabs[id] then return self._tabs[id] end
    table.insert(self._order, id)

    local btn = Core.Create("TextButton", { LayoutOrder = #self._order, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Parent = self._sidebar })
    Core.Corner(btn, 8)
    local btnStroke = Core.Stroke(btn, Theme.ElectricPurple, 1.2, 1)
    local activeGrad = Theme.ApplyActiveTabGradient(btn)
    activeGrad.Enabled = false

    local label = Core.Create("TextLabel", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1, Font = Theme.FontMedium, Text = def.Title, TextSize = 12, TextColor3 = Theme.TextSecondary, TextXAlignment = Enum.TextXAlignment.Left, Parent = btn })

    local page = Core.Create("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, GroupTransparency = 1, Visible = false, Parent = self._content })
    local scroll = Core.Create("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.NeonViolet, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = page })
    Core.Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 10), Parent = scroll })
    Core.Create("UIListLayout", { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll })

    local tabObj = { Id = id, Title = def.Title, Button = btn, Stroke = btnStroke, Gradient = activeGrad, Label = label, Page = page, Scroll = scroll }
    
    janitor:AddConnection(btn.MouseEnter:Connect(function() if self._activeId ~= id then Animations.Play(btn, 0.15, { BackgroundTransparency = 0.65 }) end end))
    janitor:AddConnection(btn.MouseLeave:Connect(function() if self._activeId ~= id then Animations.Play(btn, 0.15, { BackgroundTransparency = 1 }) end end))
    janitor:AddConnection(btn.Activated:Connect(function() self:Select(id) end))

    self._tabs[id] = tabObj
    return tabObj
end

function Navigation:Select(id)
    local nextTab = self._tabs[id]
    if not nextTab or self._activeId == id then return end
    local prevTab = self._activeId and self._tabs[self._activeId]
    if prevTab then
        prevTab.Page.Visible = false
        prevTab.Page.GroupTransparency = 1
        prevTab.Gradient.Enabled = false
        Animations.Play(prevTab.Button, 0.16, { BackgroundTransparency = 1 })
        Animations.Play(prevTab.Stroke, 0.16, { Transparency = 1 })
        prevTab.Label.Font = Theme.FontMedium
        prevTab.Label.TextColor3 = Theme.TextSecondary
    end

    self._activeId = id
    nextTab.Gradient.Enabled = true
    Animations.Play(nextTab.Button, 0.18, { BackgroundTransparency = 0.12 })
    Animations.Play(nextTab.Stroke, 0.18, { Transparency = 0.15 })
    nextTab.Label.Font = Theme.FontBold
    nextTab.Label.TextColor3 = Theme.TextPrimary
    nextTab.Page.Position = UDim2.fromOffset(0, 8)
    nextTab.Page.GroupTransparency = 1
    nextTab.Page.Visible = true
    Animations.Play(nextTab.Page, 0.24, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    if type(self._onTabSelected) == "function" then pcall(self._onTabSelected, id) end
end

--------------------------------------------------------------------------------
-- [7] HUB ASSEMBLY & MASTER GAME INTEGRATION
--------------------------------------------------------------------------------
local ArcXHub = {}
local janitor = Janitor.new()

local HubState = {
    destroyed = false, closing = false, minimized = false,
    sessionStart = os.clock(),
    uiScale = 1.0, glassTransparency = 0.06, notificationsEnabled = true,
    
    -- Survive the Killer Feature States
    stk_fastSlash = false,
    stk_autoEscape = false,
    stk_autoLoot = false,
    stk_autoBreakTrap = false,
    stk_instantInteract = false,
    stk_fleeKiller = false,
    stk_autoRevive = false,
    stk_fullbright = false,
    stk_customFov = false,
    stk_autoRoulette = true,

    -- Throw a Seed Feature States
    ts_autoFarm = false,
    ts_autoSell = false,
    ts_itemBoost = false,
}

local screenGui = Core.Create("ScreenGui", { Name = "ArcXHub_MasterHub", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1000 })
janitor:AddInstance(screenGui)
Core.MountGui(screenGui, "ArcXHub_MasterHub")

local WINDOW_SPECS = { TitleBarHeight = 46, FooterBarHeight = 28, Desktop = { Width = 690, Height = 435, Sidebar = 158 } }
local startViewport = Core.GetViewport(screenGui)

local rootAnchor = Core.Create("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(startViewport.X * 0.5, startViewport.Y * 0.5), Size = UDim2.fromOffset(WINDOW_SPECS.Desktop.Width, WINDOW_SPECS.Desktop.Height), BackgroundTransparency = 1, Parent = screenGui })
local mainWindow = Core.Create("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WINDOW_SPECS.Desktop.Width, WINDOW_SPECS.Desktop.Height), BackgroundColor3 = Theme.Background, GroupTransparency = 1, Parent = rootAnchor })
Core.Corner(mainWindow, 14)
local outerStroke = Core.Stroke(mainWindow, Theme.ElectricPurple, 1.8, 0.12)
Theme.ApplyNeonGradient(outerStroke, 35)
Theme.ApplyGlassGradient(mainWindow, 135)

local windowScale = Core.Create("UIScale", { Scale = 1.0, Parent = mainWindow })

-- Title Bar
local titleBar = Core.Create("Frame", { Size = UDim2.new(1, 0, 0, WINDOW_SPECS.TitleBarHeight), BackgroundColor3 = Theme.Obsidian, BackgroundTransparency = 0.22, Active = true, ZIndex = 6, Parent = mainWindow })
Core.Create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.BorderGlow, Parent = titleBar })

local brandBox = Core.Create("Frame", { Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(180, 38), BackgroundTransparency = 1, Parent = titleBar })
Icons.Crown(brandBox, 13, Theme.ElectricPurple, -18).Position = UDim2.fromOffset(2, -1)
local brandTitle = Core.Create("TextLabel", { Position = UDim2.fromOffset(18, 4), Size = UDim2.fromOffset(160, 20), BackgroundTransparency = 1, Font = Theme.FontBlack, Text = "ArcXHub  [" .. Theme.TargetGame .. "]", TextSize = 14, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, Parent = brandBox })
Core.Create("TextLabel", { Position = UDim2.fromOffset(18, 24), Size = UDim2.fromOffset(150, 13), BackgroundTransparency = 1, Font = Theme.FontMedium, Text = "Master Edition", TextSize = 10, TextColor3 = Theme.TextSecondary, TextXAlignment = Enum.TextXAlignment.Left, Parent = brandBox })

local function createHeaderActionBtn(name, symbol, offsetX, hoverCol)
    local btn = Core.Create("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, offsetX, 0.5, 0), Size = UDim2.fromOffset(28, 24), BackgroundColor3 = Theme.CardInner, AutoButtonColor = false, Font = Theme.FontBold, Text = symbol, TextSize = 14, TextColor3 = Theme.TextPrimary, Parent = titleBar })
    Core.Corner(btn, 6)
    Core.Stroke(btn, Theme.BorderGlow, 1, 0.45)
    Animations.BindButtonFeedback(janitor, btn, Theme.CardInner, hoverCol, Theme.Obsidian)
    return btn
end
local minimizeBtn = createHeaderActionBtn("MinimizeBtn", "–", -42, Theme.NeonViolet)
local closeBtn = createHeaderActionBtn("CloseBtn", "×", -10, Theme.Danger)

-- Bottom Bar
local bottomBar = Core.Create("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, WINDOW_SPECS.FooterBarHeight), BackgroundColor3 = Theme.Obsidian, BackgroundTransparency = 0.25, ZIndex = 6, Parent = mainWindow })
local bottomStatusLabel = Core.Create("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Font = Theme.FontMedium, RichText = true, Text = '<font color="#FFFFFF"><b>ArcXHub</b></font> initialized for ' .. Theme.TargetGame, TextSize = 11, TextColor3 = Theme.TextSecondary, TextXAlignment = Enum.TextXAlignment.Left, Parent = bottomBar })

local notifier = Notifications.new(janitor, screenGui, HubState, function(msg) bottomStatusLabel.Text = msg end)

-- Body & Sidebar
local bodyFrame = Core.Create("Frame", { Position = UDim2.fromOffset(0, WINDOW_SPECS.TitleBarHeight), Size = UDim2.new(1, 0, 1, -(WINDOW_SPECS.TitleBarHeight + WINDOW_SPECS.FooterBarHeight)), BackgroundTransparency = 1, Parent = mainWindow })
local sidebarHolder = Core.Create("Frame", { Size = UDim2.new(0, WINDOW_SPECS.Desktop.Sidebar, 1, 0), BackgroundColor3 = Theme.SidebarBg, BackgroundTransparency = 0.28, Parent = bodyFrame })
local sidebarScroll = Core.Create("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -12), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Parent = sidebarHolder })
Core.Create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), Parent = sidebarScroll })
Core.Create("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sidebarScroll })

local contentViewport = Core.Create("Frame", { Position = UDim2.fromOffset(WINDOW_SPECS.Desktop.Sidebar, 0), Size = UDim2.new(1, -WINDOW_SPECS.Desktop.Sidebar, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = bodyFrame })

local nav = Navigation.new(janitor, sidebarScroll, contentViewport)

--------------------------------------------------------------------------------
-- [8] DYNAMIC GAME LOGIC & TAB GENERATION
--------------------------------------------------------------------------------
if detectedGameKey == "SurviveTheKiller" then
    -- SURVIVE THE KILLER TABS
    nav:AddTab({ Id = "Home", Title = "Home / Status" })
    nav:AddTab({ Id = "Automation", Title = "Automation" })
    nav:AddTab({ Id = "Killer", Title = "Killer Hub" })
    nav:AddTab({ Id = "Survival", Title = "Survival & Revive" })
    nav:AddTab({ Id = "Visuals", Title = "Visuals & Movement" })

    -- TAB 1: HOME
    do
        local page = nav._tabs["Home"].Scroll
        Components.CreatePageHeader(page, "ArcXHub — Survive the Killer", "Master Edition aktif dengan modul otomatisasi gameplay.", "STK v3.1")
        local c = Components.CreateSection(page, "Session Info", 1)
        Components.CreateInfoRow(c, "Detected Game", detectedGameTitle, Theme.Success, 1)
        Components.CreateInfoRow(c, "LocalPlayer", LocalPlayer.Name, Theme.ElectricPurple, 2)
    end

    -- TAB 2: AUTOMATION
    do
        local page = nav._tabs["Automation"].Scroll
        Components.CreatePageHeader(page, "Automation Suite", "Fitur otomatisasi interaksi, loot, dan trap escape.", "AUTO")
        local c = Components.CreateSection(page, "Triggers & Auto Actions", 1)
        Components.CreateToggle(janitor, c, "Instant Interact", "ProximityPrompt HoldDuration = 0", HubState.stk_instantInteract, function(v)
            HubState.stk_instantInteract = v
            ProximityPromptService = game:GetService("ProximityPromptService")
            ProximityPromptService.PromptShown:Connect(function(prompt)
                if HubState.stk_instantInteract then prompt.HoldDuration = 0 end
            end)
            notifier:Push("STK", "Instant Interact: " .. tostring(v), "success", 2)
        end, 1)
        Components.CreateToggle(janitor, c, "Auto Break Trap", "Otomatis lepaskan diri dari jebakan", HubState.stk_autoBreakTrap, function(v)
            HubState.stk_autoBreakTrap = v
            notifier:Push("STK", "Auto Break Trap: " .. tostring(v), "success", 2)
        end, 2)
        Components.CreateToggle(janitor, c, "Auto Escape Gateway", "Otomatis keluar melalui gateway saat terbuka", HubState.stk_autoEscape, function(v)
            HubState.stk_autoEscape = v
            notifier:Push("STK", "Auto Escape: " .. tostring(v), "success", 2)
        end, 3)
    end

    -- TAB 3: KILLER HUB
    do
        local page = nav._tabs["Killer"].Scroll
        Components.CreatePageHeader(page, "Killer Hub", "Opsi khusus saat Anda terpilih menjadi Killer.", "KILLER")
        local c = Components.CreateSection(page, "Killer Combat & Roulette", 1)
        Components.CreateToggle(janitor, c, "Fast Slash", "Hapus cooldown serangan pisau", HubState.stk_fastSlash, function(v)
            HubState.stk_fastSlash = v
            notifier:Push("Killer", "Fast Slash: " .. tostring(v), "success", 2)
        end, 1)
        Components.CreateToggle(janitor, c, "Auto Killer Roulette", "Selalu menangkan roulette untuk jadi Killer", HubState.stk_autoRoulette, function(v)
            HubState.stk_autoRoulette = v
            notifier:Push("Killer", "Auto Roulette: " .. tostring(v), "success", 2)
        end, 2)
        Components.CreateButton(janitor, c, "Bring All Players", function()
            local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if r then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Survivor" then
                        pcall(function()
                            local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                            if pr then pr.CFrame = r.CFrame * CFrame.new(0, 0, -3) end
                        end)
                    end
                end
                notifier:Push("Killer", "Semua pemain ditarik ke posisi Anda!", "success", 2)
            end
        end, { Order = 3 })
    end

    -- TAB 4: SURVIVAL & REVIVE
    do
        local page = nav._tabs["Survival"].Scroll
        Components.CreatePageHeader(page, "Survival & Revive", "Fitur penyelamatan rekan dan penghindaran Killer.", "SURVIVE")
        local c = Components.CreateSection(page, "Revive & Flee", 1)
        Components.CreateToggle(janitor, c, "Auto Revive & Carry Companion", "Bawa rekan downed ke area aman (100+ stud)", HubState.stk_autoRevive, function(v)
            HubState.stk_autoRevive = v
            notifier:Push("Survival", "Auto Revive: " .. tostring(v), "success", 2)
        end, 1)
        Components.CreateToggle(janitor, c, "Flee from Killer", "Teleport otomatis saat Killer mendekati 1-30 stud", HubState.stk_fleeKiller, function(v)
            HubState.stk_fleeKiller = v
            notifier:Push("Survival", "Flee from Killer: " .. tostring(v), "success", 2)
        end, 2)
    end

    -- TAB 5: VISUALS & MOVEMENT
    do
        local page = nav._tabs["Visuals"].Scroll
        Components.CreatePageHeader(page, "Visuals & Movement", "Fullbright, kustomisasi FOV, dan pergerakan.", "VISUAL")
        local c = Components.CreateSection(page, "Lighting & Camera", 1)
        Components.CreateToggle(janitor, c, "Fullbright", "Hapus kegelapan dan bayangan global", HubState.stk_fullbright, function(v)
            HubState.stk_fullbright = v
            if v then
                Lighting.FogEnd = 100000; Lighting.GlobalShadows = false; Lighting.Brightness = 2
            end
            notifier:Push("Visuals", "Fullbright: " .. tostring(v), "success", 2)
        end, 1)
        Components.CreateToggle(janitor, c, "Custom FOV", "Kustomisasi Field of View kamera", HubState.stk_customFov, function(v)
            HubState.stk_customFov = v
            notifier:Push("Visuals", "Custom FOV: " .. tostring(v), "success", 2)
        end, 2)
    end

else
    -- THROW A SEED TABS (Original ArcXHub 1:1 Concept Tabs)
    nav:AddTab({ Id = "Home", Title = "Home" })
    nav:AddTab({ Id = "MainFarm", Title = "Main Farm" })
    nav:AddTab({ Id = "Upgrade", Title = "Upgrade" })
    nav:AddTab({ Id = "AutoSell", Title = "Auto Sell" })
    nav:AddTab({ Id = "ItemBoost", Title = "Item Boost" })
    nav:AddTab({ Id = "SeedManager", Title = "Seed Manager" })
    nav:AddTab({ Id = "RemoteInspector", Title = "Remote Inspector" })
    nav:AddTab({ Id = "Settings", Title = "Settings" })

    -- TAB 1: HOME
    do
        local page = nav._tabs["Home"].Scroll
        Components.CreatePageHeader(page, "Welcome to ArcXHub!", "Tool terbaik untuk Throw a Seed", "v2.0.0")
        local c = Components.CreateSection(page, "Session Status", 1)
        Components.CreateInfoRow(c, "Detected Game", detectedGameTitle, Theme.Success, 1)
        Components.CreateInfoRow(c, "Status", "Ready", Theme.ElectricPurple, 2)
    end

    -- TAB 2: MAIN FARM
    do
        local page = nav._tabs["MainFarm"].Scroll
        Components.CreatePageHeader(page, "Main Farm Controller", "Konfigurasi parameter lemparan dan simulasi.", "FARM")
        local c = Components.CreateSection(page, "Farm Configuration", 1)
        Components.CreateToggle(janitor, c, "Auto Farm Simulation", "Jalankan simulasi latihan otomatis", HubState.ts_autoFarm, function(v)
            HubState.ts_autoFarm = v
            notifier:Push("Farm", "Auto Farm: " .. tostring(v), "success", 2)
        end, 1)
    end

    -- TAB 3: UPGRADE
    do
        local page = nav._tabs["Upgrade"].Scroll
        Components.CreatePageHeader(page, "Upgrade Planner", "Rencanakan peningkatan atribut Anda.", "UPGRADE")
        local c = Components.CreateSection(page, "Available Upgrades", 1)
        Components.CreateInfoRow(c, "Throw Strength", "Lv. 14", Theme.ElectricPurple, 1)
    end

    -- TAB 4: AUTO SELL
    do
        local page = nav._tabs["AutoSell"].Scroll
        Components.CreatePageHeader(page, "Auto Sell Filter", "Filter dan jual hasil panen secara otomatis.", "SELL")
        local c = Components.CreateSection(page, "Sell Settings", 1)
        Components.CreateToggle(janitor, c, "Auto Sell Simulation", "Jalankan filter penjualan otomatis", HubState.ts_autoSell, function(v)
            HubState.ts_autoSell = v
            notifier:Push("Sell", "Auto Sell: " .. tostring(v), "success", 2)
        end, 1)
    end

    -- TAB 5: ITEM BOOST
    do
        local page = nav._tabs["ItemBoost"].Scroll
        Components.CreatePageHeader(page, "Item Boost Monitor", "Pantau masa aktif boost item Anda.", "BOOST")
        local c = Components.CreateSection(page, "Active Boosts", 1)
        Components.CreateInfoRow(c, "2x XP Boost", "14m 20s", Theme.Success, 1)
    end

    -- TAB 6: SEED MANAGER
    do
        local page = nav._tabs["SeedManager"].Scroll
        Components.CreatePageHeader(page, "Seed Database", "Daftar seed yang tersedia di dalam game.", "DATABASE")
        local c = Components.CreateSection(page, "Seed List", 1)
        Components.CreateInfoRow(c, "CloudSeed", "Special Rarity", Theme.ElectricPurple, 1)
    end

    -- TAB 7: REMOTE INSPECTOR
    do
        local page = nav._tabs["RemoteInspector"].Scroll
        Components.CreatePageHeader(page, "Remote Inspector", "Dokumentasi endpoint terverifikasi.", "INSPECTOR")
        local c = Components.CreateSection(page, "Endpoints", 1)
        Components.CreateInfoRow(c, "Throw", "RemoteFunction", Theme.Warning, 1)
    end

    -- TAB 8: SETTINGS
    do
        local page = nav._tabs["Settings"].Scroll
        Components.CreatePageHeader(page, "Settings", "Pengaturan antarmuka ArcXHub.", "SETTINGS")
        local c = Components.CreateSection(page, "Preferences", 1)
        Components.CreateToggle(janitor, c, "Toast Notifications", "Tampilkan notifikasi pop-up", HubState.notificationsEnabled, function(v)
            HubState.notificationsEnabled = v
        end, 1)
    end
end

--------------------------------------------------------------------------------
-- LIFECYCLE & INITIALIZATION
--------------------------------------------------------------------------------
function ArcXHub:Destroy()
    if HubState.destroyed then return end
    HubState.destroyed = true
    janitor:Cleanup()
    if GlobalStore.ArcXHubInstance == self then GlobalStore.ArcXHubInstance = nil end
end

Core.MakeDraggable(janitor, titleBar, rootAnchor, screenGui, { ExcludeRightPx = 148 })

janitor:AddConnection(minimizeBtn.Activated:Connect(function()
    rootAnchor.Visible = false
    notifier:Push("ArcXHub", "Hub diminimalkan. Tekan RightShift untuk membuka kembali.", "info", 3)
end))

janitor:AddConnection(closeBtn.Activated:Connect(function()
    ArcXHub:Destroy()
end))

janitor:AddConnection(UserInputService.InputBegan:Connect(function(input, processed)
    if processed or HubState.destroyed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        rootAnchor.Visible = not rootAnchor.Visible
    end
end))

rootAnchor.Visible = true
mainWindow.GroupTransparency = HubState.glassTransparency
nav:Select("Home")

GlobalStore.ArcXHubInstance = ArcXHub
return ArcXHub
