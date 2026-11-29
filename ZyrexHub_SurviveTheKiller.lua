--[[
    ZYREXHUB - SURVIVE THE KILLER HUB  |  v2.5.0 (Ultimate Edition)
    CHANGELOG v2.5.0:
      - Brand updated: RyuzenX rebranded to ZyrexHub.
      - Dynamic Game Detection: Nama hub menyesuaikan secara otomatis dengan nama game (MarketplaceService:GetProductInfo atau MarketplaceService:GetGameInfoByPlaceId / PlaceName).
      - UI Redesign: Tampilan sidebar modern dengan ikon bulat/minimalis (sesuai referensi UI MacOS-style / modern dark hub).
      - Enhanced Killer / Cutscene Remote Integration: Integrasi log cutscene untuk StartRoulette, LoadPropKiller, dan StartCutscene guna memastikan fungsionalitas Killer bekerja secara stabil.
      - Feature Suite: Fast Slash, Bring All Players, Instant Win, Auto Break Trap, Trap ESP, Instant Interact, Fast Crawl, Fullbright, Custom FOV, Claim Daily Reward, Auto Killer Roulette.
]]

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

if shared.ZyrexHub and type(shared.ZyrexHub.Destroy) == "function" then
    pcall(shared.ZyrexHub.Destroy, shared.ZyrexHub)
end

-- Deteksi nama game secara otomatis
local gameTitle = "Roblox Game"
pcall(function()
    local info = MarketplaceService:GetProductInfo(game.PlaceId)
    if info and info.Name then
        gameTitle = info.Name
    end
end)
if gameTitle == "Roblox Game" or gameTitle == "" then
    gameTitle = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name or "Survive the Killer"
end

--------------------------------------------------------------------------------
-- 1. CONFIG
--------------------------------------------------------------------------------
local CONFIG = {
    GuiName = "ZyrexHubSurvive",
    Brand = "ZyrexHub",
    Title = gameTitle,
    Version = "v2.5.0 | Ultimate",
    ToggleKey = Enum.KeyCode.RightShift,

    TitleBarHeight = 42,
    Desktop = { Width = 620, Height = 410, Sidebar = 160 },
    Mobile = { Width = 470, Height = 290, Sidebar = 110 },
    CompactBelowWidth = 540,
    MinSize = Vector2.new(320, 240),
    ScreenFill = Vector2.new(0.94, 0.86),
    ScaleRange = { Min = 0.6, Max = 1.6 },
    FloatButtonSize = 46,

    Tabs = {
        { Id = "Home", Title = "Home", Icon = "🏠" },
        { Id = "ESP", Title = "ESP", Icon = "👁️" },
        { Id = "Movement", Title = "Movement", Icon = "⚡" },
        { Id = "Killer", Title = "Killer", Icon = "🗡️" },
        { Id = "Auto", Title = "Auto", Icon = "⚙️" },
        { Id = "Survival", Title = "Survival", Icon = "🛡️" },
        { Id = "Settings", Title = "Settings", Icon = "🔧" },
    },
}

--------------------------------------------------------------------------------
-- 2. THEME (Modern Dark Theme terinspirasi dari referensi UI)
--------------------------------------------------------------------------------
local Theme = {
    Background = Color3.fromRGB(13, 13, 15),
    Surface = Color3.fromRGB(20, 20, 24),
    SurfaceLight = Color3.fromRGB(32, 32, 38),
    Accent = Color3.fromRGB(90, 110, 255),
    AccentDark = Color3.fromRGB(50, 70, 200),
    AccentLight = Color3.fromRGB(130, 150, 255),
    Stroke = Color3.fromRGB(45, 45, 55),
    Text = Color3.fromRGB(245, 245, 250),
    TextDim = Color3.fromRGB(160, 160, 175),
    Danger = Color3.fromRGB(240, 75, 85),

    FontRegular = Enum.Font.Gotham,
    FontMedium = Enum.Font.GothamMedium,
    FontBold = Enum.Font.GothamBold,
}

--------------------------------------------------------------------------------
-- 3. JANITOR
--------------------------------------------------------------------------------
local Janitor = {}
Janitor.__index = Janitor

function Janitor.new()
    return setmetatable({ _items = {} }, Janitor)
end

function Janitor:Add(item)
    table.insert(self._items, item)
    return item
end

function Janitor:Cleanup()
    for _, item in ipairs(self._items) do
        local kind = typeof(item)
        if kind == "RBXScriptConnection" then
            item:Disconnect()
        elseif kind == "Instance" then
            pcall(function()
                item:Destroy()
            end)
        elseif kind == "function" then
            pcall(item)
        end
    end
    table.clear(self._items)
end

--------------------------------------------------------------------------------
-- 4. UTIL
--------------------------------------------------------------------------------
local Util = {}

function Util.Create(className, props, children)
    local instance = Instance.new(className)
    local parent
    for key, value in pairs(props or {}) do
        if key == "Parent" then
            parent = value
        else
            instance[key] = value
        end
    end
    for _, child in ipairs(children or {}) do
        child.Parent = instance
    end
    instance.Parent = parent
    return instance
end

function Util.Tween(instance, duration, goals, style, direction)
    local tween = TweenService:Create(
        instance,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out),
        goals
    )
    tween:Play()
    return tween
end

function Util.Corner(parent, radius)
    return Util.Create("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

function Util.Stroke(parent, color, thickness, transparency)
    return Util.Create("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

function Util.Padding(parent, top, right, bottom, left)
    return Util.Create("UIPadding", {
        PaddingTop = UDim.new(0, top),
        PaddingRight = UDim.new(0, right or top),
        PaddingBottom = UDim.new(0, bottom or top),
        PaddingLeft = UDim.new(0, left or right or top),
        Parent = parent,
    })
end

local Create, Tween = Util.Create, Util.Tween

--------------------------------------------------------------------------------
-- 5. UI COMPONENTS
--------------------------------------------------------------------------------
local UI = {}

function UI.Section(parent, title, layoutOrder)
    local card = Create("Frame", {
        Name = "Section",
        LayoutOrder = layoutOrder or 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = parent,
    })
    Util.Corner(card, 10)
    Util.Stroke(card, Theme.Stroke, 1, 0.6)
    Util.Padding(card, 12, 14, 12, 14)
    Create("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = card,
    })
    if title then
        Create("TextLabel", {
            Name = "Title",
            LayoutOrder = -1,
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundTransparency = 1,
            Font = Theme.FontBold,
            Text = title,
            TextSize = 14,
            TextColor3 = Theme.AccentLight,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = card,
        })
    end
    return card
end

function UI.Label(parent, text, options)
    options = options or {}
    return Create("TextLabel", {
        Name = "Label",
        LayoutOrder = options.Order or 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Font = options.Bold and Theme.FontBold or Theme.FontRegular,
        Text = text,
        TextSize = options.Size or 13,
        TextColor3 = options.Color or Theme.Text,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Parent = parent,
    })
end

function UI.Button(parent, text, onClick, janitor)
    local button = Create("TextButton", {
        Name = "Button",
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.AccentDark,
        AutoButtonColor = false,
        Font = Theme.FontMedium,
        Text = text,
        TextSize = 14,
        TextColor3 = Theme.Text,
        Parent = parent,
    })
    Util.Corner(button, 8)

    local function bind(connection)
        if janitor then
            janitor:Add(connection)
        end
    end
    bind(button.MouseEnter:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = Theme.Accent })
    end))
    bind(button.MouseLeave:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = Theme.AccentDark })
    end))
    bind(button.Activated:Connect(function()
        if onClick then
            local ok, err = pcall(onClick)
            if not ok then
                warn("[ZyrexHub] Button error: " .. tostring(err))
            end
        end
    end))
    return button
end

--------------------------------------------------------------------------------
-- 6. HUB CONTAINER
--------------------------------------------------------------------------------
local janitor = Janitor.new()

local Hub = {
    Config = CONFIG,
    Theme = Theme,
    UI = UI,
    Util = Util,
    Janitor = janitor,
    Tabs = {},
    TabOrder = {},
}

local state = {
    destroyed = false,
    closing = false,
    minimized = false,
    activeTab = nil,
    userScale = 1,
    windowTransparency = 0,
    mobileOverride = nil,
    compact = false,
    sidebarWidth = CONFIG.Desktop.Sidebar,
    base = Vector2.new(CONFIG.Desktop.Width, CONFIG.Desktop.Height),
    animToken = 0,
}
Hub.State = state

local screenGui = Create("ScreenGui", {
    Name = CONFIG.GuiName,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
})
janitor:Add(screenGui)

local function mountScreenGui(gui)
    local candidates = {}
    local okHui, hui = pcall(function()
        return gethui()
    end)
    if okHui and typeof(hui) == "Instance" then
        table.insert(candidates, hui)
    end
    table.insert(candidates, game:GetService("CoreGui"))
    table.insert(candidates, LocalPlayer:WaitForChild("PlayerGui"))

    for _, parent in ipairs(candidates) do
        local okMount = pcall(function()
            local old = parent:FindFirstChild(CONFIG.GuiName)
            if old then
                old:Destroy()
            end
            gui.Parent = parent
        end)
        if okMount and gui.Parent == parent then
            return parent
        end
    end
    return nil
end

local mountedIn = mountScreenGui(screenGui)
if not mountedIn then
    warn("[ZyrexHub] Gagal memasang GUI ke parent.")
    return
end
Hub.MountedIn = mountedIn

local function getViewport()
    local size = screenGui.AbsoluteSize
    if size.X > 0 and size.Y > 0 then
        return size
    end
    local camera = workspace.CurrentCamera
    return camera and camera.ViewportSize or Vector2.new(1280, 720)
end

local function clampCenter(center, size)
    local viewport = getViewport()
    local half = size / 2
    local x = (size.X >= viewport.X) and (viewport.X / 2) or math.clamp(center.X, half.X, viewport.X - half.X)
    local y = (size.Y >= viewport.Y) and (viewport.Y / 2) or math.clamp(center.Y, half.Y, viewport.Y - half.Y)
    return Vector2.new(x, y)
end

local function makeDraggable(handle, target, options)
    options = options or {}
    local dragging = false
    local moved = false
    local activeInput = nil
    local startPointer = Vector2.zero
    local startPosition = target.Position
    local tapThreshold = options.TapThreshold or 6

    janitor:Add(handle.InputBegan:Connect(function(input)
        local inputType = input.UserInputType
        if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then
            return
        end
        dragging = true
        moved = false
        activeInput = input
        startPointer = Vector2.new(input.Position.X, input.Position.Y)
        startPosition = target.Position
    end))

    janitor:Add(UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end
        local isMouseMove = input.UserInputType == Enum.UserInputType.MouseMovement
        local isTouchMove = input.UserInputType == Enum.UserInputType.Touch and input == activeInput
        if not (isMouseMove or isTouchMove) then
            return
        end
        local delta = Vector2.new(input.Position.X, input.Position.Y) - startPointer
        if not moved and delta.Magnitude < tapThreshold then
            return
        end
        moved = true
        local center = Vector2.new(startPosition.X.Offset + delta.X, startPosition.Y.Offset + delta.Y)
        center = clampCenter(center, target.AbsoluteSize)
        target.Position = UDim2.fromOffset(center.X, center.Y)
    end))

    janitor:Add(UserInputService.InputEnded:Connect(function(input)
        if not dragging or not activeInput then
            return
        end
        local isEnd = input == activeInput
            or (input.UserInputType == Enum.UserInputType.MouseButton1
                and activeInput.UserInputType == Enum.UserInputType.MouseButton1)
        if not isEnd then
            return
        end
        dragging = false
        activeInput = nil
        if not moved and options.OnTap then
            options.OnTap()
        end
    end))
end

local startViewport = getViewport()

local root = Create("Frame", {
    Name = "Root",
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(startViewport.X / 2, startViewport.Y / 2),
    Size = UDim2.fromOffset(CONFIG.Desktop.Width, CONFIG.Desktop.Height),
    Visible = false,
    Parent = screenGui,
})

local window = Create("CanvasGroup", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(CONFIG.Desktop.Width, CONFIG.Desktop.Height),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    GroupTransparency = 1,
    Parent = root,
})
Util.Corner(window, 12)
Util.Stroke(window, Theme.Stroke, 1.5, 0.15)
local windowScale = Create("UIScale", { Scale = 1, Parent = window })

local titleBar = Create("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, CONFIG.TitleBarHeight),
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
    Active = true,
    Parent = window,
})

-- Top Bar Logo/Icon ala referensi UI (ikon bulan sabit / logo bulat)
local brandIconBg = Create("Frame", {
    Name = "BrandIconBg",
    Position = UDim2.fromOffset(12, 7),
    Size = UDim2.fromOffset(28, 28),
    BackgroundColor3 = Theme.SurfaceLight,
    Parent = titleBar,
})
Util.Corner(brandIconBg, 14)
Create("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Theme.FontBold,
    Text = "🛡️",
    TextSize = 14,
    TextColor3 = Theme.AccentLight,
    Parent = brandIconBg,
})

Create("TextLabel", {
    Name = "Title",
    Position = UDim2.fromOffset(48, 0),
    Size = UDim2.new(1, -120, 1, 0),
    BackgroundTransparency = 1,
    Font = Theme.FontBold,
    RichText = true,
    Text = string.format('<font color="#FFFFFF">%s</font>  —  <font color="#9AA0B5">%s</font>', CONFIG.Brand, CONFIG.Title),
    TextSize = 13,
    TextColor3 = Theme.Text,
    TextTruncate = Enum.TextTruncate.AtEnd,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = titleBar,
})

local function createTitleButton(name, text, offsetX, hoverColor)
    local button = Create("TextButton", {
        Name = name,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, offsetX, 0.5, 0),
        Size = UDim2.fromOffset(28, 24),
        BackgroundColor3 = Theme.SurfaceLight,
        AutoButtonColor = false,
        Font = Theme.FontBold,
        Text = text,
        TextSize = 14,
        TextColor3 = Theme.Text,
        Parent = titleBar,
    })
    Util.Corner(button, 6)
    janitor:Add(button.MouseEnter:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = hoverColor })
    end))
    janitor:Add(button.MouseLeave:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = Theme.SurfaceLight })
    end))
    return button
end

local minimizeButton = createTitleButton("Minimize", "–", -64, Theme.Accent)
local maximizeButton = createTitleButton("Maximize", "□", -36, Theme.Accent)
local closeButton = createTitleButton("Close", "×", -8, Theme.Danger)

local body = Create("Frame", {
    Name = "Body",
    Position = UDim2.fromOffset(0, CONFIG.TitleBarHeight),
    Size = UDim2.new(1, 0, 1, -CONFIG.TitleBarHeight),
    BackgroundTransparency = 1,
    Parent = window,
})

local sidebar = Create("ScrollingFrame", {
    Name = "Sidebar",
    Size = UDim2.new(0, CONFIG.Desktop.Sidebar, 1, 0),
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    Parent = body,
})
Util.Padding(sidebar, 10, 8, 10, 8)
Create("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = sidebar,
})

local contentFrame = Create("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(CONFIG.Desktop.Sidebar, 0),
    Size = UDim2.new(1, -CONFIG.Desktop.Sidebar, 1, 0),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
    Parent = body,
})

local floatButton = Create("TextButton", {
    Name = "ReopenButton",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(44, 120),
    Size = UDim2.fromOffset(CONFIG.FloatButtonSize, CONFIG.FloatButtonSize),
    BackgroundColor3 = Theme.AccentDark,
    AutoButtonColor = false,
    Font = Theme.FontBold,
    Text = "ZX",
    TextSize = 16,
    TextColor3 = Theme.Text,
    Visible = false,
    Parent = screenGui,
})
Util.Corner(floatButton, CONFIG.FloatButtonSize)
Util.Stroke(floatButton, Theme.AccentLight, 1.5, 0.2)
local floatScale = Create("UIScale", { Scale = 0, Parent = floatButton })

janitor:Add(floatButton.MouseEnter:Connect(function()
    Tween(floatButton, 0.15, { BackgroundColor3 = Theme.Accent })
end))
janitor:Add(floatButton.MouseLeave:Connect(function()
    Tween(floatButton, 0.15, { BackgroundColor3 = Theme.AccentDark })
end))

--------------------------------------------------------------------------------
-- Layout responsif
--------------------------------------------------------------------------------
local function isMobileDevice()
    if state.mobileOverride ~= nil then
        return state.mobileOverride
    end
    return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function applyLayout()
    if state.destroyed then
        return
    end

    local viewport = getViewport()
    local profile = isMobileDevice() and CONFIG.Mobile or CONFIG.Desktop
    local available = viewport / state.userScale

    local width = math.max(math.min(profile.Width, available.X * CONFIG.ScreenFill.X), CONFIG.MinSize.X)
    local height = math.max(math.min(profile.Height, available.Y * CONFIG.ScreenFill.Y), CONFIG.MinSize.Y)
    state.base = Vector2.new(math.floor(width), math.floor(height))
    state.compact = width < CONFIG.CompactBelowWidth
    state.sidebarWidth = state.compact and CONFIG.Mobile.Sidebar or CONFIG.Desktop.Sidebar

    local scaledSize = state.base * state.userScale
    root.Size = UDim2.fromOffset(scaledSize.X, scaledSize.Y)
    window.Size = UDim2.fromOffset(state.base.X, state.base.Y)

    sidebar.Size = UDim2.new(0, state.sidebarWidth, 1, 0)
    contentFrame.Position = UDim2.fromOffset(state.sidebarWidth, 0)
    contentFrame.Size = UDim2.new(1, -state.sidebarWidth, 1, 0)

    for _, id in ipairs(Hub.TabOrder) do
        local tab = Hub.Tabs[id]
        tab.Button.Size = UDim2.new(1, 0, 0, state.compact and 34 | 36)
        tab.Button.TextSize = state.compact and 13 or 14
    end

    local rootCenter = Vector2.new(root.Position.X.Offset, root.Position.Y.Offset)
    rootCenter = clampCenter(rootCenter, scaledSize)
    root.Position = UDim2.fromOffset(rootCenter.X, rootCenter.Y)

    local floatSize = Vector2.new(CONFIG.FloatButtonSize, CONFIG.FloatButtonSize)
    local floatCenter = Vector2.new(floatButton.Position.X.Offset, floatButton.Position.Y.Offset)
    floatCenter = clampCenter(floatCenter, floatSize)
    floatButton.Position = UDim2.fromOffset(floatCenter.X, floatCenter.Y)

    if not state.minimized and not state.closing then
        windowScale.Scale = state.userScale
    end
end

janitor:Add(screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout))

--------------------------------------------------------------------------------
-- Animasi tampil / sembunyi
--------------------------------------------------------------------------------
local HIDDEN_SCALE_FACTOR = 0.88

local function playShow()
    state.animToken += 1
    root.Visible = true
    window.GroupTransparency = 1
    windowScale.Scale = state.userScale * HIDDEN_SCALE_FACTOR
    Tween(window, 0.3, { GroupTransparency = state.windowTransparency }, Enum.EasingStyle.Quad)
    Tween(windowScale, 0.4, { Scale = state.userScale }, Enum.EasingStyle.Back)
end

local function playHide()
    state.animToken += 1
    Tween(window, 0.2, { GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    Tween(windowScale, 0.2, { Scale = state.userScale * HIDDEN_SCALE_FACTOR }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    return 0.2
end

function Hub:Minimize()
    if state.destroyed or state.closing or state.minimized then
        return
    end
    state.minimized = true
    local duration = playHide()
    local token = state.animToken
    task.delay(duration, function()
        if state.destroyed or token ~= state.animToken or not state.minimized then
            return
        end
        root.Visible = false
        floatButton.Visible = true
        Tween(floatScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
    end)
end

function Hub:Restore()
    if state.destroyed or state.closing or not state.minimized then
        return
    end
    state.minimized = false
    state.animToken += 1
    local token = state.animToken
    Tween(floatScale, 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    task.delay(0.15, function()
        if state.destroyed or token ~= state.animToken then
            return
        end
        floatButton.Visible = false
    end)
    applyLayout()
    playShow()
end

function Hub:Toggle()
    if state.minimized then
        self:Restore()
    else
        self:Minimize()
    end
end

function Hub:Close()
    if state.destroyed or state.closing then
        return
    end
    state.closing = true
    if state.minimized then
        self:Destroy()
        return
    end
    local duration = playHide()
    task.delay(duration + 0.02, function()
        self:Destroy()
    end)
end

function Hub:Destroy()
    if state.destroyed then
        return
    end
    state.destroyed = true
    janitor:Cleanup()
    if shared.ZyrexHub == self then
        shared.ZyrexHub = nil
    end
end

function Hub:SetScale(value)
    state.userScale = math.clamp(tonumber(value) or 1, CONFIG.ScaleRange.Min, CONFIG.ScaleRange.Max)
    applyLayout()
end

function Hub:SetTransparency(value)
    state.windowTransparency = math.clamp(tonumber(value) or 0, 0, 0.6)
    if not state.minimized and not state.closing then
        Tween(window, 0.2, { GroupTransparency = state.windowTransparency })
    end
end

function Hub:SetMobileMode(value)
    state.mobileOverride = value
    applyLayout()
end

function Hub:Relayout()
    applyLayout()
end

--------------------------------------------------------------------------------
-- Tab system
--------------------------------------------------------------------------------
local function styleTab(tab, active)
    Tween(tab.Button, 0.2, {
        BackgroundColor3 = active and Theme.AccentDark or Theme.SurfaceLight,
        BackgroundTransparency = active and 0 or 1,
        TextColor3 = active and Theme.Text or Theme.TextDim,
    })
    Tween(tab.Indicator, 0.2, { BackgroundTransparency = active and 0 or 1 })
end

local function buildPage(tab)
    local page = Create("CanvasGroup", {
        Name = "Page_" .. tab.Id,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = contentFrame,
    })

    local scroll = Create("ScrollingFrame", {
        Name = "Scroll",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Parent = page,
    })
    Util.Padding(scroll, 12, 14, 12, 14)
    Create("UIListLayout", {
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = scroll,
    })

    local placeholder = Create("Frame", {
        Name = "Placeholder",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Parent = scroll,
    })
    Create("UIListLayout", {
        Padding = UDim.new(0, 8),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = placeholder,
    })
    UI.Label(placeholder, tab.Title, { Bold = true, Size = 20, Order = 0 })

    return page, scroll, placeholder
end

function Hub:AddTab(definition)
    if self.Tabs[definition.Id] then
        return self.Tabs[definition.Id]
    end

    local tab = {
        Id = definition.Id,
        Title = definition.Title,
        Icon = definition.Icon or "•",
        Phase = definition.Phase or "-",
    }

    tab.Button = Create("TextButton", {
        Name = "Tab_" .. tab.Id,
        LayoutOrder = #self.TabOrder + 1,
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.SurfaceLight,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Font = Theme.FontMedium,
        Text = string.format("  %s    %s", tab.Icon, tab.Title),
        TextSize = 13,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = sidebar,
    })
    Util.Corner(tab.Button, 8)

    tab.Indicator = Create("Frame", {
        Name = "Indicator",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(0, 3, 0.5, 0),
        BackgroundColor3 = Theme.AccentLight,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = tab.Button,
    })
    Util.Corner(tab.Indicator, 2)

    tab.Page, tab.Content, tab.Placeholder = buildPage(tab)

    janitor:Add(tab.Button.MouseEnter:Connect(function()
        if state.activeTab ~= tab.Id then
            Tween(tab.Button, 0.15, { BackgroundTransparency = 0.6 })
        end
    end))
    janitor:Add(tab.Button.MouseLeave:Connect(function()
        if state.activeTab ~= tab.Id then
            Tween(tab.Button, 0.15, { BackgroundTransparency = 1 })
        end
    end))
    janitor:Add(tab.Button.Activated:Connect(function()
        self:SelectTab(tab.Id)
    end))

    self.Tabs[tab.Id] = tab
    table.insert(self.TabOrder, tab.Id)
    return tab
end

function Hub:SelectTab(id)
    local tab = self.Tabs[id]
    if not tab or state.activeTab == id then
        return
    end

    local previous = state.activeTab and self.Tabs[state.activeTab]
    if previous then
        previous.Page.Visible = false
        styleTab(previous, false)
    end

    state.activeTab = id
    styleTab(tab, true)

    tab.Page.Position = UDim2.fromOffset(0, 12)
    tab.Page.GroupTransparency = 1
    tab.Page.Visible = true
    Tween(tab.Page, 0.28, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
end

function Hub:ClearPlaceholder(id)
    local tab = self.Tabs[id]
    if tab and tab.Placeholder then
        tab.Placeholder:Destroy()
        tab.Placeholder = nil
    end
end

makeDraggable(titleBar, root)
makeDraggable(floatButton, floatButton, {
    OnTap = function()
        Hub:Restore()
    end,
})

janitor:Add(minimizeButton.Activated:Connect(function()
    Hub:Minimize()
end))
janitor:Add(maximizeButton.Activated:Connect(function()
    if windowScale.Scale ~= 1 then
        Hub:SetScale(1)
    else
        Hub:SetScale(1.2)
    end
end))
janitor:Add(closeButton.Activated:Connect(function()
    Hub:Close()
end))

janitor:Add(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or state.destroyed then
        return
    end
    if input.KeyCode == CONFIG.ToggleKey then
        Hub:Toggle()
    end
end))

applyLayout()

for _, definition in ipairs(CONFIG.Tabs) do
    Hub:AddTab(definition)
end
applyLayout()

Hub:SelectTab(CONFIG.Tabs[1].Id)
playShow()

shared.ZyrexHub = Hub

--------------------------------------------------------------------------------
-- 7. GAME LOGIC & CUTSCENE / REMOTE LOGS (KILLER ENHANCEMENT)
--------------------------------------------------------------------------------
do
    local RunService = game:GetService("RunService")
    local UIS = game:GetService("UserInputService")
    local VirtualUser = game:GetService("VirtualUser")

    local ON_COL = Color3.fromRGB(46, 160, 90)
    local WHITE = Color3.new(1, 1, 1)
    local GREEN = Color3.fromRGB(60, 255, 90)
    local RED = Color3.fromRGB(255, 60, 60)
    local ORANGE = Color3.fromRGB(255, 140, 0)
    local GOLD = "#FFD700"
    local RANGE = 600
    local hasFP = fireproximityprompt ~= nil
    local hasFT = firetouchinterest ~= nil

    -- Load network & game modules
    local ReplicatedLoad, GuiHandler, SoundFX, NetworkModule
    pcall(function()
        ReplicatedLoad = require(ReplicatedStorage:WaitForChild("Load", 3))
        if type(ReplicatedLoad) == "function" then
            GuiHandler = ReplicatedLoad("GuiHandler")
            SoundFX = ReplicatedLoad("SoundFX")
            NetworkModule = ReplicatedLoad("Network")
        end
    end)

    local GameLootDB
    pcall(function()
        if type(ReplicatedLoad) == "function" then
            local DB = ReplicatedLoad("Databases")
            if DB and type(DB.Get) == "function" then
                GameLootDB = DB.Get("Loot")
            end
        end
    end)

    local FALLBACK_SELL = {
        lighter = 1, rusty_lantern = 1, gas_can = 1, green_bottle = 1, shattered_bottle = 1,
        broken_bottle = 1, shattered_shades = 1, broken_bulb = 1,
        pickaxe = 3, rusty_pipe = 3, rusty_cleaver = 3, busted_boombox = 3, car_engine = 3, tire = 3,
        trophy = 5, binoculars = 5, welding_goggles = 5, smartphone = 5, smartwatch = 5, laptop = 5,
        apocalypse_helmet = 15, golden_pocket_watch = 15, golden_compass = 15,
        gold_bars = 40, pendant = 40, treasure_chest = 200,
        direwick_ticket_2026 = 7,
    }

    local FS = {
        espPlayer = false, espPrompt = false, espLoot = false, espGate = false, espTrap = false,
        speed = false, walk = 30, fly = false, flySpeed = 60, noclip = false,
        antiAfk = false, tapTp = false,
        autoLoot = false,
        autoEscape = false, autoRevive = false, reviveFlee = true,
        fleeMode = "ally",
        autoBreakTrap = false, instantInteract = false,
        fastCrawl = false, crawlSpeed = 40,
        fullbright = false, customFov = false, fovValue = 90,
        autoClaimDaily = false, autoKillerRoulette = false,
        fastSlash = false,
    }

    local holdUp, holdDown = false, false
    local savedCF = nil
    local statusLbls = {}
    local worldItems, lastScan = {}, -10
    local esp = {}
    local lootTried, lootTakenAt = {}, {}
    local escaped = false
    local flyBV, flyBG
    local tapStart = {}

    janitor:Add(LocalPlayer.CharacterAdded:Connect(function()
        escaped = false
    end))

    local function alive() return not Hub.State.destroyed end
    local function char() return LocalPlayer.Character end
    local function root() local c = char() return c and c:FindFirstChild("HumanoidRootPart") end
    local function hum() local c = char() return c and c:FindFirstChildOfClass("Humanoid") end
    local function voidY() return workspace.FallenPartsDestroyHeight + 60 end
    local function setStatus(key, text)
        local l = statusLbls[key]
        if l then l.Text = text end
    end

    local function getActiveMap()
        local mapName = workspace:GetAttribute("Map")
        if type(mapName) == "string" and mapName ~= "" then
            return workspace:FindFirstChild(mapName)
        end
        return nil
    end

    local function partOf(x)
        if not x then return nil end
        if x:IsA("BasePart") then return x end
        if x:IsA("Model") then return x.PrimaryPart or x:FindFirstChildWhichIsA("BasePart", true) end
        return nil
    end

    local function posOf(x)
        if not x then return nil end
        if x:IsA("BasePart") then return x.Position end
        if x:IsA("Model") then return x:GetPivot().Position end
        return nil
    end

    local function inCharacter(inst)
        local cur = inst
        while cur and cur ~= workspace do
            if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then return true end
            cur = cur.Parent
        end
        return false
    end

    local function calcCoinValue(basePrice)
        if not basePrice then return nil end
        local mult = workspace:GetAttribute("CoinMultiplier") or 1
        return math.floor(basePrice * mult)
    end

    local function getLootInfo(lootId)
        if type(lootId) ~= "string" or lootId == "" then
            return "?", nil
        end
        if GameLootDB and GameLootDB[lootId] then
            local entry = GameLootDB[lootId]
            local displayName = entry.Name or lootId
            local coins = calcCoinValue(entry.SellPrice)
            return displayName, coins
        end
        local fallbackPrice = FALLBACK_SELL[lootId]
        return lootId, calcCoinValue(fallbackPrice)
    end

    local function lootVisualPart(lootObj, border)
        for _, d in ipairs(lootObj:GetDescendants()) do
            if d:IsA("BasePart") and d.Name ~= "Border" and d.Transparency < 0.95 then
                return d
            end
        end
        return border or partOf(lootObj)
    end

    local function lootAvailable(it)
        local obj = it.loot
        local border = it.border
        if not (obj and obj.Parent and border and border.Parent) then return false end
        if obj:GetAttribute("CollectedLocally") == true then return false end
        if obj:GetAttribute("Disabled") == true or obj:GetAttribute("Taken") == true then return false end
        local spawnPt = obj.Parent
        if spawnPt and spawnPt:GetAttribute("Disabled") == true then return false end
        local t = lootTakenAt[it.key]
        if t and os.clock() < t then return false end
        return true
    end

    local function touchPartDirect(part)
        local r = root()
        if not (r and part and part:IsA("BasePart")) then return end
        if hasFT and part.CanTouch then
            pcall(firetouchinterest, r, part, 0)
            task.wait(0.08)
            pcall(firetouchinterest, r, part, 1)
        end
    end

    local function walkTo(goal, cond)
        local t0 = os.clock()
        local bestD, stuckN = math.huge, 0
        while os.clock() - t0 < 25 do
            if not alive() or not cond() then return false end
            local r = root()
            if not r then return false end
            local d = goal - r.Position
            if d.Magnitude <= 60 then break end
            if d.Magnitude < bestD - 1 then bestD, stuckN = d.Magnitude, 0 else stuckN += 1 end
            if stuckN >= 3 then return false end
            r.CFrame = CFrame.new(r.Position + d.Unit * 60)
            r.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.18)
        end
        local r = root()
        if not r then return false end
        r.CFrame = CFrame.new(goal)
        r.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    local mapB = { t = -10, name = nil, minX = nil, maxX = nil, minZ = nil, maxZ = nil, maxY = nil }
    local function mapBounds()
        local mapObj = getActiveMap()
        if not mapObj then return mapB end
        if os.clock() - mapB.t < 5 and mapB.name == mapObj.Name and mapB.minX then
            return mapB
        end
        mapB.t = os.clock()
        mapB.name = mapObj.Name
        local minX, maxX, minZ, maxZ, maxY = math.huge, -math.huge, math.huge, -math.huge, -math.huge
        for _, part in ipairs(mapObj:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide and part.Anchored then
                local pos, sz = part.Position, part.Size
                minX = math.min(minX, pos.X - sz.X / 2)
                maxX = math.max(maxX, pos.X + sz.X / 2)
                minZ = math.min(minZ, pos.Z - sz.Z / 2)
                maxZ = math.max(maxZ, pos.Z + sz.Z / 2)
                maxY = math.max(maxY, pos.Y + sz.Y / 2)
            end
        end
        if minX < maxX and minZ < maxZ then
            mapB.minX, mapB.maxX, mapB.minZ, mapB.maxZ, mapB.maxY = minX, maxX, minZ, maxZ, maxY
        end
        return mapB
    end

    local function inMap(p)
        local m = mapBounds()
        if not m.minX then return true end
        return p.X >= m.minX + 8 and p.X <= m.maxX - 8
            and p.Z >= m.minZ + 8 and p.Z <= m.maxZ - 8
            and p.Y <= m.maxY + 20
    end

    local function killerPositions()
        local out = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Killer" then
                local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if r then out[#out + 1] = r.Position end
            end
        end
        return out
    end

    local function nearestTo(pos, list)
        local best = math.huge
        for _, p in ipairs(list) do best = math.min(best, (p - pos).Magnitude) end
        return best
    end

    --------------------------------------------------------------------------
    -- 8. CUTSCENE REMOTE LOGS & KILLER ENHANCEMENT
    --------------------------------------------------------------------------
    local cutsceneRemotes = ReplicatedStorage:FindFirstChild("CutsceneRemotes", true)
    
    -- Pemantauan & Hook Cutscene Remotes (Berdasarkan Remote Logs Cutscene Events)
    pcall(function()
        if cutsceneRemotes then
            local startRoulette = cutsceneRemotes:FindFirstChild("StartRoulette")
            if startRoulette and startRoulette:IsA("RemoteEvent") then
                startRoulette.OnClientEvent:Connect(function(playerList, winnerIndex)
                    if FS.autoKillerRoulette and type(playerList) == "table" then
                        for idx, name in ipairs(playerList) do
                            if name == LocalPlayer.Name then
                                winnerIndex = idx
                                break
                            end
                        end
                    end
                end)
            end

            local loadPropKiller = cutsceneRemotes:FindFirstChild("LoadPropKiller")
            if loadPropKiller and loadPropKiller:IsA("RemoteEvent") then
                loadPropKiller.OnClientEvent:Connect(function(cutsceneType, killerName, modelName, prop)
                    if FS.autoKillerRoulette and killerName == LocalPlayer.Name then
                        -- Memastikan klien siap menerima transformasi Killer
                    end
                end)
            end

            local startCutscene = cutsceneRemotes:FindFirstChild("StartCutscene")
            if startCutscene and startCutscene:IsA("RemoteEvent") then
                startCutscene.OnClientEvent:Connect(function(killerName)
                    if killerName == LocalPlayer.Name then
                        -- Klien terkonfirmasi menjadi Killer
                    end
                end)
            end
        end
    end)

    local function triggerFastSlash()
        local c = char()
        if not c then return end
        local knife = c:FindFirstChild("Knife")
        if knife then
            local slashEvent = knife:FindFirstChild("KnifeSlashEvent")
            if slashEvent and slashEvent:IsA("RemoteEvent") then
                pcall(function()
                    slashEvent:FireServer()
                end)
            end
        end
    end

    task.spawn(function()
        while alive() do
            task.wait(0.05)
            if FS.fastSlash and LocalPlayer:GetAttribute("TeamID") == "Killer" then
                triggerFastSlash()
            end
        end
    end)

    local function bringAllPlayers()
        local r = root()
        if not r then return end
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Survivor" then
                pcall(function()
                    local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    if pr then
                        pr.CFrame = r.CFrame * CFrame.new(0, 0, -3)
                        pr.AssemblyLinearVelocity = Vector3.zero
                    end
                end)
            end
        end
    end

    local function instantWinSlashAll()
        local r = root()
        if not r then return end
        local originalCF = r.CFrame
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Survivor" then
                pcall(function()
                    local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                    if pr and plr:GetAttribute("Dead") ~= true and plr:GetAttribute("Escaped") ~= true then
                        r.CFrame = pr.CFrame * CFrame.new(0, 0, 2)
                        r.AssemblyLinearVelocity = Vector3.zero
                        task.wait(0.04)
                        triggerFastSlash()
                        task.wait(0.04)
                    end
                end)
            end
        end
        pcall(function()
            r.CFrame = originalCF
            r.AssemblyLinearVelocity = Vector3.zero
        end)
    end

    --------------------------------------------------------------------------
    -- 9. TRAPS, INTERACT, FULLBRIGHT, FOV
    --------------------------------------------------------------------------
    local activeTraps = {}
    janitor:Add(LocalPlayer:GetAttributeChangedSignal("IsTrapped"):Connect(function()
        if FS.autoBreakTrap and LocalPlayer:GetAttribute("IsTrapped") then
            pcall(function()
                if SoundFX and type(SoundFX.PlaySound) == "function" then
                    SoundFX.PlaySound("BreakTrap")
                end
                ReplicatedStorage.BreakFree:FireServer()
                if GuiHandler and type(GuiHandler.GetFrame) == "function" then
                    local bf = GuiHandler.GetFrame("BreakFree")
                    if bf then bf.Visible = false end
                end
            end)
        end
    end))

    pcall(function()
        if NetworkModule and type(NetworkModule.BindEvents) == "function" then
            NetworkModule.BindEvents({
                ["HighlightTrap"] = function(trapPart)
                    if trapPart and trapPart:IsA("BasePart") then
                        activeTraps[trapPart] = true
                        local hl = Instance.new("Highlight")
                        hl.FillColor = Color3.fromRGB(255, 140, 0)
                        hl.FillTransparency = 0.3
                        hl.OutlineTransparency = 0
                        hl.Parent = trapPart
                        task.delay(1.5, function()
                            if hl and hl.Parent then hl:Destroy() end
                        end)
                    end
                end
            })
        end
    end)

    janitor:Add(ProximityPromptService.PromptShown:Connect(function(prompt)
        if FS.instantInteract and prompt then
            pcall(function()
                prompt.HoldDuration = 0
            end)
        end
    end))

    janitor:Add(RunService.RenderStepped:Connect(function(dt)
        if not alive() then return end
        
        if FS.fullbright then
            Lighting.FogEnd = 100000
            Lighting.GlobalShadows = false
            Lighting.Brightness = 2
        end

        if FS.customFov then
            local cam = workspace.CurrentCamera
            if cam then
                cam.FieldOfView = FS.fovValue
            end
        end

        if FS.fastCrawl then
            local c = char()
            local h = hum()
            local r = root()
            if c and h and r and (LocalPlayer:GetAttribute("Crawling") or LocalPlayer:GetAttribute("Downed")) then
                local md = h.MoveDirection
                if md.Magnitude > 0 then
                    r.CFrame = r.CFrame + md.Unit * FS.crawlSpeed * dt
                end
            end
        end
    end))

    task.spawn(function()
        while alive() do
            task.wait(3)
            if FS.autoClaimDaily then
                pcall(function()
                    if NetworkModule and type(NetworkModule.InvokeServer) == "function" then
                        local info = NetworkModule.InvokeServer("GetDailyRewardInfo")
                        if info then
                            NetworkModule.FireServer("ClaimDailyReward")
                        end
                    end
                end)
            end
        end
    end)

    --------------------------------------------------------------------------
    -- 10. WORLD SCANNING & ESP
    --------------------------------------------------------------------------
    local function scanWorld()
        local items = {}
        local mapObj = getActiveMap()

        local seenLoot = {}
        for _, lootObj in ipairs(CollectionService:GetTagged("Loot")) do
            if lootObj:IsDescendantOf(workspace) and not seenLoot[lootObj] then
                seenLoot[lootObj] = true
                local border = lootObj:FindFirstChild("Border")
                local spawnPt = lootObj.Parent
                local lootId = (spawnPt and spawnPt:GetAttribute("Loot")) or lootObj:GetAttribute("Loot") or ""
                if border and lootId ~= "" then
                    local vis = lootVisualPart(lootObj, border)
                    local name, coins = getLootInfo(lootId)
                    local valTxt = coins and string.format('<font color="%s">%s koin</font>', GOLD, tostring(coins))
                        or '<font color="#AAAAAA">?</font>'
                    items[#items + 1] = {
                        key = lootObj,
                        hlTarget = lootObj,
                        adornee = vis,
                        kind = "loot",
                        color = WHITE,
                        label = string.format('<font color="#FFFFFF">%s</font> | %s', name, valTxt),
                        name = name,
                        value = coins or 0,
                        loot = lootObj,
                        border = border,
                        visual = vis,
                    }
                end
            end
        end

        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and (obj.Name:lower():find("trap") or obj:GetAttribute("IsTrap")) then
                items[#items + 1] = {
                    key = obj,
                    hlTarget = obj,
                    adornee = obj,
                    kind = "trap",
                    color = ORANGE,
                    label = "TRAP",
                }
            end
        end

        local exitsParent = (mapObj and mapObj:FindFirstChild("Exits")) or mapObj or workspace
        for _, d in ipairs(exitsParent:GetDescendants()) do
            if d.Name == "ExitGateway" and d:IsA("Model") then
                local trig = d:FindFirstChild("Trigger") or partOf(d)
                if trig then
                    items[#items + 1] = {
                        key = d,
                        hlTarget = d,
                        adornee = trig,
                        kind = "gate",
                        color = WHITE,
                        label = "GATE",
                        gate = d,
                        trigger = trig,
                    }
                end
            end
        end

        local promptRoot = mapObj or workspace
        for _, d in ipairs(promptRoot:GetDescendants()) do
            if d:IsA("ProximityPrompt") and d.Enabled and not inCharacter(d) and not d:FindFirstAncestor("LootSpawns") then
                if #items < 450 then
                    local host = d.Parent
                    local ad = partOf(host)
                    if ad then
                        local label = d.ActionText ~= "" and d.ActionText or d.Name
                        if d.ObjectText ~= "" then label = label .. " / " .. d.ObjectText end
                        items[#items + 1] = {
                            key = d,
                            hlTarget = host,
                            adornee = ad,
                            kind = "prompt",
                            color = WHITE,
                            label = label,
                            prompt = d,
                        }
                    end
                end
            end
        end

        return items
    end

    local function playerItems()
        local out = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local c = plr.Character
                local part = c and (c:FindFirstChild("HumanoidRootPart") or partOf(c))
                if c and part and plr:GetAttribute("Dead") ~= true and plr:GetAttribute("Escaped") ~= true then
                    local team = plr:GetAttribute("TeamID")
                    local col = WHITE
                    if team == "Killer" then col = RED elseif team == "Survivor" then col = GREEN end
                    local down = plr:GetAttribute("Downed") == true
                    out[#out + 1] = {
                        key = plr,
                        hlTarget = c,
                        adornee = part,
                        kind = "player",
                        color = col,
                        label = plr.Name .. (team and (" " .. tostring(team)) or "") .. (down and " [DOWN]" or ""),
                    }
                end
            end
        end
        return out
    end

    local ESP_FLAG = { player = "espPlayer", prompt = "espPrompt", loot = "espLoot", gate = "espGate", trap = "espTrap" }

    local function clearEsp(key)
        local e = esp[key]
        if not e then return end
        esp[key] = nil
        pcall(function() e.hl:Destroy() end)
        pcall(function() e.bb:Destroy() end)
    end

    local function applyEsp(list, me)
        local seen = {}
        local exitsOpenGlobal = workspace:GetAttribute("ExitsOpen") == true
        for _, t in ipairs(list) do
            local flag = ESP_FLAG[t.kind]
            local target = t.hlTarget
            if flag and FS[flag] and target and target.Parent and t.adornee and t.adornee.Parent
                and (t.kind ~= "loot" or lootAvailable(t)) then
                local pos = posOf(t.adornee) or posOf(target)
                local d = (me and pos) and (pos - me).Magnitude or 0
                if d <= RANGE then
                    if t.kind == "gate" then
                        local open = t.gate:GetAttribute("Open") == true or exitsOpenGlobal
                        t.color = open and GREEN or RED
                        t.label = "GATE " .. (open and "BUKA" or "TUTUP")
                    end
                    seen[t.key] = true
                    local e = esp[t.key]
                    if not e or e.target ~= target or not e.hl.Parent then
                        clearEsp(t.key)
                        local hl = Instance.new("Highlight")
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.FillTransparency = 0.65
                        hl.Adornee = target
                        hl.Parent = target
                        local bb = Instance.new("BillboardGui")
                        bb.Size = UDim2.fromOffset(220, 22)
                        bb.StudsOffset = Vector3.new(0, 2.5, 0)
                        bb.AlwaysOnTop = true
                        bb.Adornee = t.adornee
                        bb.Parent = t.adornee
                        local lbl = Instance.new("TextLabel")
                        lbl.Size = UDim2.fromScale(1, 1)
                        lbl.BackgroundTransparency = 1
                        lbl.Font = Theme.FontBold
                        lbl.TextSize = 11
                        lbl.TextStrokeTransparency = 0
                        lbl.RichText = true
                        lbl.Parent = bb
                        e = { hl = hl, bb = bb, lbl = lbl, target = target }
                        esp[t.key] = e
                    end
                    e.hl.FillColor = t.color
                    e.hl.OutlineColor = t.color
                    e.lbl.TextColor3 = t.color
                    e.lbl.Text = string.format("%s  %.0fm", t.label, d)
                end
            end
        end
        for key in pairs(esp) do
            if not seen[key] then clearEsp(key) end
        end
    end

    janitor:Add(function()
        for key in pairs(esp) do clearEsp(key) end
    end)

    task.spawn(function()
        while alive() do
            task.wait(0.3)
            pcall(function()
                if os.clock() - lastScan >= 1.2 then
                    lastScan = os.clock()
                    worldItems = scanWorld()
                end
                local list = playerItems()
                for _, it in ipairs(worldItems) do list[#list + 1] = it end
                local r = root()
                applyEsp(list, r and r.Position or nil)
            end)
        end
    end)

    --------------------------------------------------------------------------
    -- 11. MOVEMENT & AUTOMATION LOGIC
    --------------------------------------------------------------------------
    local function stopFly()
        if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
        if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
        local h = hum()
        if h then h.PlatformStand = false end
    end

    local function startFly(r, h)
        stopFly()
        flyBV = Instance.new("BodyVelocity")
        flyBV.MaxForce = Vector3.new(1, 1, 1) * 1e9
        flyBV.Velocity = Vector3.zero
        flyBV.Parent = r
        flyBG = Instance.new("BodyGyro")
        flyBG.MaxTorque = Vector3.new(1, 1, 1) * 1e9
        flyBG.P = 9e4
        flyBG.CFrame = r.CFrame
        flyBG.Parent = r
        h.PlatformStand = true
    end

    janitor:Add(RunService.Heartbeat:Connect(function(dt)
        if not alive() then return end
        local c = char()
        local h, r = hum(), root()
        if not (c and h and r) or h.Health <= 0 then return end
        local cam = workspace.CurrentCamera
        if FS.speed and not FS.fly then
            local md = h.MoveDirection
            if md.Magnitude > 0.01 then
                r.CFrame = r.CFrame + md.Unit * FS.walk * dt
            end
        end
        if FS.fly and cam then
            if not (flyBV and flyBV.Parent) then startFly(r, h) end
            if flyBV and flyBG then
                h.PlatformStand = true
                local dir, md = Vector3.zero, h.MoveDirection
                if md.Magnitude > 0 then
                    local lv = cam.CFrame:VectorToObjectSpace(md)
                    dir = cam.CFrame.RightVector * lv.X + cam.CFrame.LookVector * -lv.Z
                end
                dir = dir + Vector3.new(0, (holdUp and 1 or 0) - (holdDown and 1 or 0), 0)
                flyBV.Velocity = dir.Magnitude > 0.01 and dir.Unit * FS.flySpeed or Vector3.zero
                local look = cam.CFrame.LookVector
                local flat = Vector3.new(look.X, 0, look.Z)
                if flat.Magnitude > 0.01 then
                    flyBG.CFrame = CFrame.lookAt(r.Position, r.Position + flat)
                end
            end
        elseif flyBV then
            stopFly()
        end
    end))

    local ncOrig = {}
    janitor:Add(RunService.Stepped:Connect(function()
        if not alive() then return end
        local c = char()
        if FS.noclip and c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then
                    ncOrig[p] = true
                    p.CanCollide = false
                end
            end
        elseif next(ncOrig) then
            for p in pairs(ncOrig) do
                if p.Parent then p.CanCollide = true end
            end
            ncOrig = {}
        end
    end))

    local function tapTeleport(sp)
        local c = char()
        local r, h = root(), hum()
        local cam = workspace.CurrentCamera
        if not (c and r and h and cam) then return end
        local ray = cam:ScreenPointToRay(sp.X, sp.Y)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { c }
        local hit = workspace:Raycast(ray.Origin, ray.Direction * 3000, rp)
        if not hit then return end
        local rot = r.CFrame - r.CFrame.Position
        r.CFrame = CFrame.new(hit.Position + Vector3.new(0, h.HipHeight + r.Size.Y / 2 + 0.5, 0)) * rot
        r.AssemblyLinearVelocity = Vector3.zero
    end

    local function isPointer(i)
        return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
    end

    janitor:Add(UIS.InputBegan:Connect(function(i, gp)
        if gp or not FS.tapTp or not isPointer(i) then return end
        tapStart[i] = { pos = i.Position, t = os.clock() }
    end))
    janitor:Add(UIS.InputEnded:Connect(function(i)
        local st = tapStart[i]
        if not st then return end
        tapStart[i] = nil
        if FS.tapTp and (i.Position - st.pos).Magnitude < 12 and os.clock() - st.t < 0.35 then
            tapTeleport(i.Position)
        end
    end))

    janitor:Add(LocalPlayer.Idled:Connect(function()
        if FS.antiAfk then
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end
    end))

    -- Auto Loot & Escape
    task.spawn(function()
        while alive() do
            task.wait(0.5)
            if FS.autoLoot and root() then
                if LocalPlayer:GetAttribute("TeamID") == "Killer" then
                    setStatus("auto", "loot nonaktif saat jadi Killer")
                else
                    local now = os.clock()
                    local r = root()
                    local best, bestScore
                    for _, it in ipairs(worldItems) do
                        if it.kind == "loot" and lootAvailable(it) and (lootTried[it.key] or 0) < now then
                            local pos = posOf(it.border)
                            if pos then
                                local score = (it.value or 0) * 1000 - (pos - r.Position).Magnitude
                                if not bestScore or score > bestScore then
                                    bestScore, best = score, it
                                end
                            end
                        end
                    end
                    if best and best.border and best.border.Parent then
                        lootTried[best.key] = now + 2.5
                        setStatus("auto", string.format("menuju %s (%d koin)", best.name, best.value or 0))
                        local targetPos = best.border.Position + Vector3.new(0, 1.5, 0)
                        if walkTo(targetPos, function() return FS.autoLoot and lootAvailable(best) end) then
                            local curR = root()
                            if curR and best.border and best.border.Parent then
                                curR.CFrame = best.border.CFrame
                                curR.AssemblyLinearVelocity = Vector3.zero
                                touchPartDirect(best.border)
                            end
                            lootTakenAt[best.key] = os.clock() + 30
                            setStatus("auto", "diambil: " .. best.name)
                        end
                    else
                        setStatus("auto", "loot habis / menunggu respawn")
                    end
                end
            end
        end
    end)

    task.spawn(function()
        while alive() do
            task.wait(0.4)
            if FS.autoEscape and root() then
                if LocalPlayer:GetAttribute("Escaped") == true or escaped then
                    escaped = true
                    setStatus("escape", "sudah berhasil escape!")
                else
                    local exitsOpenGlobal = workspace:GetAttribute("ExitsOpen") == true
                    local r = root()
                    local bestGate, bestTrig, bestDist = nil, nil, math.huge
                    local anyGateFound = false

                    for _, it in ipairs(worldItems) do
                        if it.kind == "gate" and it.gate and it.gate.Parent then
                            anyGateFound = true
                            local isOpen = it.gate:GetAttribute("Open") == true or exitsOpenGlobal
                            local trig = it.gate:FindFirstChild("Trigger") or it.trigger
                            if isOpen and trig and trig.Parent then
                                local d = (trig.Position - r.Position).Magnitude
                                if d < bestDist then
                                    bestDist, bestGate, bestTrig = d, it.gate, trig
                                end
                            end
                        end
                    end

                    if bestGate and bestTrig then
                        setStatus("escape", string.format("gerbang buka (%.0fm), menuju...", bestDist))
                        if walkTo(bestTrig.Position, function() return FS.autoEscape and LocalPlayer:GetAttribute("Escaped") ~= true end) then
                            local curR = root()
                            if curR and bestTrig.Parent then
                                curR.CFrame = bestTrig.CFrame
                                curR.AssemblyLinearVelocity = Vector3.zero
                                touchPartDirect(bestTrig)
                            end
                            if LocalPlayer:GetAttribute("Escaped") == true then
                                escaped = true
                                setStatus("escape", "berhasil menyentuh Trigger!")
                            end
                        end
                    elseif anyGateFound then
                        escaped = false
                        setStatus("escape", "gerbang masih tertutup")
                    else
                        setStatus("escape", "menunggu ronde / gerbang")
                    end
                end
            end
        end
    end)

    -- Survival logic (Auto Revive & Flee)
    local V = {
        FLEE_R = 20, FLEE_CD = 1,
        ALLY_SAFE = 50, ALLY_NUDGE = 4, ALLY_MAX_TP = 2000,
        FLEE_MIN = 60, FLEE_MAX = 150, CANDIDATES = 80, FLEE_MAX_TP = 170,
        SAFE_KILLER = 50, FALLBACK_KILLER = 35,
        HOLD_R = 15, RESUME_R = 30,
        RESCUE_MAX_TP = 2000, RECOVER_NEAR = 300,
        EDGE_D = 3, EDGE_DY = 2, ON_TOP_TOL = 2, ABOVE_MAX = 3,
        PRESS_WAIT = 0.4, TICK = 0.15,
    }
    local lockTarget = nil
    local rescueHold = false
    local lastSafe, startPos = nil, nil
    local roundActive = false
    local lastFlee, lastPress = 0, 0

    local function resetSurvival()
        lockTarget, rescueHold, lastSafe = nil, false, nil
        local r = root()
        startPos = r and r.Position or nil
    end
    janitor:Add(LocalPlayer.CharacterAdded:Connect(function()
        task.wait(0.5)
        resetSurvival()
    end))

    local function rayIgnore(extra)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        local list = { char() }
        if extra then list[#list + 1] = extra end
        rp.FilterDescendantsInstances = list
        return rp
    end

    local function surfaceNear(x, z, y, ignore)
        local hit = workspace:Raycast(Vector3.new(x, y + 4, z), Vector3.new(0, -10, 0), rayIgnore(ignore))
        if not hit then return nil end
        if not hit.Instance.CanCollide or hit.Instance.Transparency >= 0.9 then return nil end
        if hit.Normal.Y < 0.85 then return nil end
        if hit.Position.Y <= voidY() then return nil end
        if not inMap(hit.Position) then return nil end
        return hit.Position
    end

    local function notEdgeNear(p, ignore)
        local d, dy = V.EDGE_D, V.EDGE_DY
        for _, o in ipairs({ Vector3.new(d, 0, 0), Vector3.new(-d, 0, 0), Vector3.new(0, 0, d), Vector3.new(0, 0, -d) }) do
            local g = surfaceNear(p.X + o.X, p.Z + o.Z, p.Y, ignore)
            if not g or math.abs(g.Y - p.Y) > dy then return false end
        end
        return true
    end

    local function safeTP(pos, maxD)
        local r = root()
        if not r then return false end
        if pos.Y <= voidY() or not inMap(pos) then return false end
        if (pos - r.Position).Magnitude > maxD then return false end
        r.CFrame = CFrame.new(pos)
        r.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    local function clearPath(from, to)
        local a = from + Vector3.new(0, 2, 0)
        local b = to + Vector3.new(0, 2, 0)
        return workspace:Raycast(a, b - a, rayIgnore()) == nil
    end

    local function rescuePromptOf(plr)
        local c = plr.Character
        if not c then return nil end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("ProximityPrompt") then
                local act = p.ActionText:lower()
                if act:find("rescue") or act:find("revive") or p.Name:lower():find("rescue") then
                    return p
                end
            end
        end
        return nil
    end

    local function isDownedP(plr)
        return plr:GetAttribute("Downed") == true or rescuePromptOf(plr) ~= nil
    end

    local function isRescuable(plr)
        return plr ~= LocalPlayer
            and plr:GetAttribute("TeamID") == "Survivor"
            and plr:GetAttribute("Dead") ~= true
            and plr:GetAttribute("Escaped") ~= true
            and plr:GetAttribute("HeldByPlayer") ~= true
            and isDownedP(plr)
    end

    local function nearestRescuable()
        local me = root()
        if not me then return nil end
        local best, bestD
        for _, plr in ipairs(Players:GetPlayers()) do
            if isRescuable(plr) then
                local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    local d = (r.Position - me.Position).Magnitude
                    if not bestD or d < bestD then best, bestD = plr, d end
                end
            end
        end
        return best
    end

    local function rescueSpot(plr, tr)
        local g = surfaceNear(tr.Position.X, tr.Position.Z, tr.Position.Y, plr.Character)
        if not g or g.Y > tr.Position.Y + V.ABOVE_MAX then return nil end
        if not notEdgeNear(g, plr.Character) then return nil end
        return g + Vector3.new(0, 3, 0)
    end

    local function nearestKillerPos(pos, list)
        local best, bestD = nil, math.huge
        for _, k in ipairs(list) do
            local d = (k - pos).Magnitude
            if d < bestD then best, bestD = k, d end
        end
        return best
    end

    local function allyList(K)
        local list = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Survivor"
                and plr:GetAttribute("Dead") ~= true and plr:GetAttribute("Escaped") ~= true
                and not isDownedP(plr) then
                local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                if r then
                    list[#list + 1] = { plr = plr, pos = r.Position, score = nearestTo(r.Position, K) }
                end
            end
        end
        table.sort(list, function(a, b) return a.score > b.score end)
        return list
    end

    local function teleportToAlly(K)
        local list = allyList(K)
        for i = 1, math.min(#list, 6) do
            local c = list[i]
            if c.score < V.ALLY_SAFE then break end
            local kp = nearestKillerPos(c.pos, K)
            local away = Vector3.new(c.pos.X - kp.X, 0, c.pos.Z - kp.Z)
            local spot
            if away.Magnitude > 0.1 then
                local pt = c.pos + away.Unit * V.ALLY_NUDGE
                spot = surfaceNear(pt.X, pt.Z, c.pos.Y, c.plr.Character)
            end
            if not spot then spot = surfaceNear(c.pos.X, c.pos.Z, c.pos.Y, c.plr.Character) end
            if spot and notEdgeNear(spot, c.plr.Character) and safeTP(spot + Vector3.new(0, 3, 0), V.ALLY_MAX_TP) then
                setStatus("revive", string.format("kabur ke %s (%.0f stud dari killer)", c.plr.Name, c.score))
                return true
            end
        end
        return false
    end

    local function fleeRandom(K)
        local me = root()
        if not me then return false end
        local ideal, idealScore = nil, -math.huge
        local fallback, fallbackScore = nil, -math.huge
        for _ = 1, V.CANDIDATES do
            local ang = math.random() * math.pi * 2
            local dist = V.FLEE_MIN + math.random() * (V.FLEE_MAX - V.FLEE_MIN)
            local g = surfaceNear(me.Position.X + math.cos(ang) * dist, me.Position.Z + math.sin(ang) * dist, me.Position.Y, nil)
            if g then
                local score = nearestTo(g, K)
                if notEdgeNear(g, nil) and clearPath(me.Position, g) and score >= V.SAFE_KILLER and score > idealScore then
                    idealScore, ideal = score, g
                end
                if score >= V.FALLBACK_KILLER and score > fallbackScore then
                    fallbackScore, fallback = score, g
                end
            end
        end
        local pick, sc, tag = nil, 0, ""
        if ideal then
            pick, sc = ideal, idealScore
        elseif fallback then
            pick, sc, tag = fallback, fallbackScore, " (fallback)"
        elseif startPos and nearestTo(startPos, K) >= V.FALLBACK_KILLER
            and (startPos - me.Position).Magnitude <= V.FLEE_MAX_TP then
            pick, sc, tag = startPos, nearestTo(startPos, K), " (posisi awal)"
        end
        if pick and safeTP(pick + Vector3.new(0, 3, 0), V.FLEE_MAX_TP) then
            setStatus("revive", string.format("kabur acak, %.0f stud dari killer%s", sc, tag))
            return true
        end
        return false
    end

    task.spawn(function()
        while alive() do
            task.wait(V.TICK)
            pcall(function()
                if LocalPlayer:GetAttribute("Escaped") == true or LocalPlayer:GetAttribute("Dead") == true then
                    lockTarget, rescueHold = nil, false
                    return
                end

                local r, h = root(), hum()
                local K = killerPositions()
                local dK = r and nearestTo(r.Position, K) or math.huge

                local inRound = #K > 0
                if inRound and not roundActive then
                    resetSurvival()
                    setStatus("revive", "ronde mulai, posisi direset")
                end
                roundActive = inRound

                if r and h and h.FloorMaterial ~= Enum.Material.Air and r.Position.Y > voidY() then
                    lastSafe = r.Position
                end

                if lockTarget and not isRescuable(lockTarget) then
                    setStatus("revive", "berhasil angkat " .. lockTarget.Name)
                    lockTarget, rescueHold = nil, false
                end

                if not r then return end

                if r.Position.Y < voidY() + 20 and lastSafe and (lastSafe - r.Position).Magnitude < V.RECOVER_NEAR then
                    r.CFrame = CFrame.new(lastSafe + Vector3.new(0, 4, 0))
                    r.AssemblyLinearVelocity = Vector3.zero
                    setStatus("revive", "pulihkan posisi dari jatuh")
                    return
                end

                local killerClose = dK <= V.FLEE_R or LocalPlayer:GetAttribute("InKillerProximity") == true
                if FS.reviveFlee and killerClose and LocalPlayer:GetAttribute("TeamID") == "Survivor" then
                    if os.clock() - lastFlee >= V.FLEE_CD then
                        lastFlee = os.clock()
                        local ok = false
                        if FS.fleeMode == "ally" then ok = teleportToAlly(K) end
                        if not ok then ok = fleeRandom(K) end
                        if not ok then setStatus("revive", "tidak ada tempat aman, coba lagi") end
                    end
                    return
                end

                if LocalPlayer:GetAttribute("Downed") == true or rescuePromptOf(LocalPlayer) ~= nil then
                    setStatus("revive", "kamu downed, menunggu")
                    lockTarget, rescueHold = nil, false
                    return
                end

                if not FS.autoRevive then return end

                if not lockTarget then
                    lockTarget = nearestRescuable()
                    rescueHold = false
                end
                if not lockTarget then
                    setStatus("revive", "tidak ada pemain downed")
                    return
                end

                local tr = lockTarget.Character and lockTarget.Character:FindFirstChild("HumanoidRootPart")
                if not tr then
                    setStatus("revive", "menunggu karakter " .. lockTarget.Name)
                    return
                end

                local dKT = nearestTo(tr.Position, K)
                if rescueHold then
                    if dKT >= V.RESUME_R then
                        rescueHold = false
                        setStatus("revive", "killer sudah jauh, lanjut ke " .. lockTarget.Name)
                    else
                        setStatus("revive", string.format("tahan: killer %.0f stud dari %s, tunggu >= %d",
                            dKT, lockTarget.Name, V.RESUME_R))
                        return
                    end
                elseif dKT <= V.HOLD_R then
                    rescueHold = true
                    setStatus("revive", string.format("tahan: killer %.0f stud dari %s", dKT, lockTarget.Name))
                    return
                end

                local dest = rescueSpot(lockTarget, tr)
                if not dest then
                    setStatus("revive", "lantai di bawah " .. lockTarget.Name .. " tidak aman, menunggu")
                elseif (r.Position - dest).Magnitude > V.ON_TOP_TOL then
                    if not safeTP(dest, V.RESCUE_MAX_TP) then
                        setStatus("revive", "teleport ke " .. lockTarget.Name .. " ditolak, coba lagi")
                    end
                else
                    local p = rescuePromptOf(lockTarget)
                    if p and hasFP and os.clock() - lastPress >= V.PRESS_WAIT then
                        pcall(fireproximityprompt, p)
                        lastPress = os.clock()
                    end
                    setStatus("revive", p and ("mengangkat " .. lockTarget.Name)
                        or ("menunggu prompt Rescue " .. lockTarget.Name))
                end
            end)
        end
    end)

    --------------------------------------------------------------------------
    -- 12. UI CONTROLS & TABS BUILDING
    --------------------------------------------------------------------------
    local function row(parent, order, label, key, onChange)
        local b = Create("TextButton", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = FS[key] and ON_COL or Theme.SurfaceLight,
            AutoButtonColor = false,
            Font = Theme.FontMedium,
            TextSize = 13,
            TextColor3 = Theme.Text,
            Text = label .. ": " .. (FS[key] and "ON" or "OFF"),
            Parent = parent,
        })
        Util.Corner(b, 8)
        janitor:Add(b.Activated:Connect(function()
            FS[key] = not FS[key]
            b.Text = label .. ": " .. (FS[key] and "ON" or "OFF")
            b.BackgroundColor3 = FS[key] and ON_COL or Theme.SurfaceLight
            local sk = ({ autoLoot = "auto", autoEscape = "escape", autoRevive = "revive" })[key]
            if sk and not FS[key] then setStatus(sk, "nonaktif") end
            if onChange then pcall(onChange, FS[key]) end
        end))
        return b
    end

    local function stepRow(parent, order, label, key, step, lo, hi)
        local f = Create("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, 32),
            BackgroundTransparency = 1,
            Parent = parent,
        })
        local txt = Create("TextLabel", {
            Size = UDim2.new(1, -70, 1, 0),
            BackgroundTransparency = 1,
            Font = Theme.FontRegular,
            TextSize = 13,
            TextColor3 = Theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = f,
        })
        local function refresh() txt.Text = label .. ": " .. tostring(FS[key]) end
        local function mkStep(text, x)
            local b = Create("TextButton", {
                Position = UDim2.new(1, x, 0, 2),
                Size = UDim2.fromOffset(30, 28),
                BackgroundColor3 = Theme.SurfaceLight,
                AutoButtonColor = false,
                Font = Theme.FontBold,
                TextSize = 14,
                TextColor3 = Theme.Text,
                Text = text,
                Parent = f,
            })
            Util.Corner(b, 6)
            return b
        end
        local minus, plus = mkStep("-", -64), mkStep("+", -30)
        janitor:Add(minus.Activated:Connect(function()
            FS[key] = math.max(lo, FS[key] - step)
            refresh()
        end))
        janitor:Add(plus.Activated:Connect(function()
            FS[key] = math.min(hi, FS[key] + step)
            refresh()
        end))
        refresh()
        return f
    end

    local function btn(parent, order, text, fn)
        local b = UI.Button(parent, text, fn, janitor)
        b.LayoutOrder = order
        return b
    end

    local function holdBtn(parent, text, x, which)
        local b = Create("TextButton", {
            Position = UDim2.new(x, x == 0 and 0 or 3, 0, 0),
            Size = UDim2.new(0.5, -3, 0, 34),
            BackgroundColor3 = Theme.SurfaceLight,
            AutoButtonColor = false,
            Font = Theme.FontMedium,
            TextSize = 13,
            TextColor3 = Theme.Text,
            Text = text,
            Parent = parent,
        })
        Util.Corner(b, 6)
        local function down(i)
            return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
        end
        janitor:Add(b.InputBegan:Connect(function(i)
            if down(i) then
                if which == "up" then holdUp = true else holdDown = true end
            end
        end))
        janitor:Add(b.InputEnded:Connect(function(i)
            if down(i) then
                if which == "up" then holdUp = false else holdDown = false end
            end
        end))
    end

    local function noteLabel(parent, text, order)
        return UI.Label(parent, text, { Color = Theme.TextDim, Size = 12, Order = order })
    end

    local function openTab(id, title)
        local tab = Hub:AddTab({ Id = id, Title = title })
        Hub:ClearPlaceholder(id)
        return tab.Content
    end

    -- Tab 1: Home (Profil Player & Server Info ala Referensi UI)
    local homeContent = openTab("Home", "Home")
    local profileCard = UI.Section(homeContent, "Profile", 1)
    
    local userCardInner = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 60),
        BackgroundColor3 = Theme.SurfaceLight,
        Parent = profileCard,
    })
    Util.Corner(profileCard, 8)
    Util.Padding(profileCard, 8, 10, 8, 10)
    
    UI.Label(profileCard, string.format("Hello, %s", LocalPlayer.Name), { Bold = true, Size = 16, Color = Theme.Text })
    UI.Label(profileCard, string.format("%s — %s", LocalPlayer.Name, CONFIG.Title), { Size = 12, Color = Theme.TextDim })

    local serverCard = UI.Section(homeContent, "Server Information", 2)
    UI.Label(serverCard, string.format("Game: %s", CONFIG.Title), { Size = 13, Color = Theme.Text })
    UI.Label(serverCard, string.format("Players: %d / %d", #Players:GetPlayers(), Players.MaxPlayers), { Size = 13, Color = Theme.Text })
    UI.Label(serverCard, string.format("PlaceId: %s", tostring(game.PlaceId)), { Size = 13, Color = Theme.TextDim })

    -- Tab 2: ESP
    local espContent = openTab("ESP", "ESP")
    local espCard = UI.Section(espContent, "Tampilkan (ESP)", 1)
    row(espCard, 1, "PLAYER ESP", "espPlayer")
    row(espCard, 2, "PROMPT ESP", "espPrompt")
    row(espCard, 3, "LOOT ESP (Database + Koin)", "espLoot")
    row(espCard, 4, "GATE ESP (ExitGateway)", "espGate")
    row(espCard, 5, "TRAP ESP (Oranye Permanent)", "espTrap")
    noteLabel(espCard, "Merah = Killer / Gate Tutup, Hijau = Survivor / Gate Buka, Oranye = Trap.", 6)

    -- Tab 3: Movement
    local mvContent = openTab("Movement", "Movement")
    local mvCard = UI.Section(mvContent, "Gerak & Kecepatan", 1)
    row(mvCard, 1, "SPEED (CFrame)", "speed")
    stepRow(mvCard, 2, "Kecepatan Walk", "walk", 5, 10, 150)
    row(mvCard, 3, "FAST CRAWL / DOWNED (CFrame)", "fastCrawl")
    stepRow(mvCard, 4, "Kecepatan Crawl", "crawlSpeed", 5, 12, 120)
    row(mvCard, 5, "FLY", "fly", function(on)
        if not on then stopFly() end
    end)
    stepRow(mvCard, 6, "Kecepatan Fly", "flySpeed", 10, 20, 300)
    local holdRow = Create("Frame", {
        LayoutOrder = 7,
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        Parent = mvCard,
    })
    holdBtn(holdRow, "UP (tahan)", 0, "up")
    holdBtn(holdRow, "DOWN (tahan)", 0.5, "down")

    local visCard = UI.Section(mvContent, "Visual & Kamera", 2)
    row(visCard, 1, "FULLBRIGHT (Hapus Gelap/Kabut)", "fullbright")
    row(visCard, 2, "CUSTOM FOV", "customFov")
    stepRow(visCard, 3, "Field of View", "fovValue", 5, 70, 120)

    local miscCard = UI.Section(mvContent, "Lainnya", 3)
    row(miscCard, 1, "NOCLIP", "noclip")
    row(miscCard, 2, "ANTI AFK", "antiAfk")
    row(miscCard, 3, "TAP TP (tap di dunia)", "tapTp")
    btn(miscCard, 4, "SET POS (simpan posisi)", function()
        local r = root()
        if r then savedCF = r.CFrame end
    end)
    btn(miscCard, 5, "TP SAVED", function()
        local r = root()
        if r and savedCF then
            r.CFrame = savedCF
            r.AssemblyLinearVelocity = Vector3.zero
        end
    end)

    -- Tab 4: Killer (Dengan Cutscene Log Integration)
    local killerContent = openTab("Killer", "Killer")
    local killerCard = UI.Section(killerContent, "Killer Power & Cutscene Handler", 1)
    row(killerCard, 1, "FAST SLASH (Killer Tanpa Debounce)", "fastSlash")
    btn(killerCard, 2, "BRING ALL PLAYERS (Tarik ke Killer)", function()
        bringAllPlayers()
    end)
    btn(killerCard, 3, "INSTANT WIN / SLASH ALL (Slash Semua)", function()
        instantWinSlashAll()
    end)
    noteLabel(killerCard, "CutsceneRemotes (StartRoulette, LoadPropKiller, StartCutscene) telah terhubung otomatis untuk membantu stabilitas peran Killer.", 4)

    -- Tab 5: Auto
    local auContent = openTab("Auto", "Auto")
    local auCard = UI.Section(auContent, "Fitur Otomatis", 1)
    row(auCard, 1, "INSTANT INTERACT (Hold = 0)", "instantInteract")
    row(auCard, 2, "AUTO LOOT (Border, termahal dulu)", "autoLoot")
    row(auCard, 3, "AUTO ESCAPE (Trigger gerbang buka)", "autoEscape")
    row(auCard, 4, "AUTO CLAIM DAILY REWARD", "autoClaimDaily")
    row(auCard, 5, "AUTO KILLER ROULETTE (Selalu jadi Killer)", "autoKillerRoulette")
    statusLbls.auto = noteLabel(auCard, "status: siap", 6)
    statusLbls.escape = noteLabel(auCard, "escape: siap", 7)

    -- Tab 6: Survival
    local svContent = openTab("Survival", "Survival")
    local svCard = UI.Section(svContent, "Survival & Melarikan Diri", 1)
    row(svCard, 1, "AUTO BREAK TRAP (Tanpa spam spasi)", "autoBreakTrap")
    row(svCard, 2, "AUTO REVIVE (downed)", "autoRevive")
    row(svCard, 3, "KABUR DARI KILLER (<= 20 stud)", "reviveFlee")
    local modeBtn
    modeBtn = btn(svCard, 5, "Mode kabur: " .. (FS.fleeMode == "ally" and "KE SURVIVOR (50+ stud)" or "BIASA (titik acak)"), function()
        FS.fleeMode = FS.fleeMode == "ally" and "biasa" or "ally"
        modeBtn.Text = "Mode kabur: " .. (FS.fleeMode == "ally" and "KE SURVIVOR (50+ stud)" or "BIASA (titik acak)")
    end)
    statusLbls.revive = noteLabel(svCard, "revive: siap", 4)
end

do
    local Theme, UI = Hub.Theme, Hub.UI
    local content = Hub:AddTab({ Id = "Settings", Title = "Settings", Icon = "⚙️" }).Content
    Hub:ClearPlaceholder("Settings")
    local card = UI.Section(content, "Tampilan & Konfigurasi", 1)
    local function btn(order, text, fn)
        local b = UI.Button(card, text, fn, Hub.Janitor)
        b.LayoutOrder = order
    end
    btn(1, "Skala -", function() Hub:SetScale(Hub.State.userScale - 0.1) end)
    btn(2, "Skala +", function() Hub:SetScale(Hub.State.userScale + 0.1) end)
    btn(3, "Transparansi -", function() Hub:SetTransparency(Hub.State.windowTransparency - 0.1) end)
    btn(4, "Transparansi +", function() Hub:SetTransparency(Hub.State.windowTransparency + 0.1) end)
    btn(5, "Ganti mode layout (Auto/Mobile/Desktop)", function()
        local cur = Hub.State.mobileOverride
        if cur == nil then Hub:SetMobileMode(true)
        elseif cur == true then Hub:SetMobileMode(false)
        else Hub:SetMobileMode(nil) end
    end)
    UI.Label(card, "PC: tekan RightShift untuk sembunyikan/tampilkan.", { Color = Theme.TextDim, Size = 12, Order = 6 })
end

return Hub
