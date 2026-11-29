--[[
    RYUZENX - SURVIVE THE KILLER HUB (v2.1.0 - Enhanced Edition)
    GUI foundation (window, drag, minimize, tab, scale) + fitur Survive the Killer
    Fitur: ESP, Movement, Auto, Survival, Settings. Semua OFF saat load.
    
    Pembaruan v2.1.0:
    - Safe-Respawn & State Cleanup otomatis via CharacterAdded & Janitor
    - Noclip Collision Cache (memulihkan CanCollide asli setiap part saat OFF)
    - Smart walkTo dengan deteksi stuck, timeout, dan langkah aman
    - Anti-Spam Snap pada Auto Revive & Smart Cooldown pada Auto Loot
    - Visual ESP dengan jarak dinamis, Health/Status indikator, & Full-Model Highlight
    - Notifikasi Toast UI untuk feedback aksi & status
]]

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

-- Hapus instance lama (hindari GUI dobel & koneksi dobel saat script dijalankan ulang)
if shared.RyuzenXHub and type(shared.RyuzenXHub.Destroy) == "function" then
    pcall(shared.RyuzenXHub.Destroy, shared.RyuzenXHub)
end

--------------------------------------------------------------------------------
-- 1. CONFIG
--------------------------------------------------------------------------------
local CONFIG = {
    GuiName = "RyuzenXSurviveHub",
    Brand = "RYUZENX",
    Title = "SURVIVE THE KILLER HUB",
    Version = "v2.1.0 | Enhanced",
    ToggleKey = Enum.KeyCode.RightShift,

    TitleBarHeight = 40,
    Desktop = { Width = 580, Height = 390, Sidebar = 145 },
    Mobile = { Width = 470, Height = 300, Sidebar = 105 },
    CompactBelowWidth = 520,
    MinSize = Vector2.new(300, 220),
    ScreenFill = Vector2.new(0.94, 0.86),
    ScaleRange = { Min = 0.6, Max = 1.6 },
    FloatButtonSize = 46,

    Tabs = {
        { Id = "ESP", Title = "ESP", Phase = "FITUR" },
        { Id = "Movement", Title = "Movement", Phase = "FITUR" },
        { Id = "Auto", Title = "Auto", Phase = "FITUR" },
        { Id = "Survival", Title = "Survival", Phase = "FITUR" },
        { Id = "Settings", Title = "Settings", Phase = "FITUR" },
    },
}

--------------------------------------------------------------------------------
-- 2. THEME
--------------------------------------------------------------------------------
local Theme = {
    Background = Color3.fromRGB(10, 8, 16),
    Surface = Color3.fromRGB(19, 15, 30),
    SurfaceLight = Color3.fromRGB(32, 25, 52),
    Accent = Color3.fromRGB(140, 82, 255),
    AccentDark = Color3.fromRGB(88, 44, 185),
    AccentLight = Color3.fromRGB(184, 128, 255),
    Stroke = Color3.fromRGB(78, 48, 140),
    Text = Color3.fromRGB(242, 236, 255),
    TextDim = Color3.fromRGB(154, 142, 182),
    Success = Color3.fromRGB(46, 160, 90),
    Danger = Color3.fromRGB(235, 70, 105),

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
    Util.Padding(card, 10, 12, 10, 12)
    Create("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = card,
    })
    if title then
        Create("TextLabel", {
            Name = "Title",
            LayoutOrder = -1,
            Size = UDim2.new(1, 0, 0, 18),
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
        Size = UDim2.new(1, 0, 0, 34),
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
                warn("[RyuzenX] Button error: " .. tostring(err))
            end
        end
    end))
    return button
end

--------------------------------------------------------------------------------
-- 6. HUB CORE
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
    warn("[RyuzenX] Gagal memasang GUI ke parent mana pun.")
    return
end
Hub.MountedIn = mountedIn

-- Toast Notification System
local toastContainer = Create("Frame", {
    Name = "ToastContainer",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -16, 1, -16),
    Size = UDim2.new(0, 260, 0, 200),
    BackgroundTransparency = 1,
    ZIndex = 50,
    Parent = screenGui,
})
Create("UIListLayout", {
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 6),
    Parent = toastContainer,
})

function Hub:Notify(message, duration)
    if state.destroyed then return end
    duration = duration or 2.5

    local toast = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Surface,
        BackgroundTransparency = 0.05,
        Parent = toastContainer,
    })
    Util.Corner(toast, 8)
    Util.Stroke(toast, Theme.Accent, 1, 0.3)

    local lbl = Create("TextLabel", {
        Position = UDim2.fromOffset(10, 0),
        Size = UDim2.new(1, -20, 1, 0),
        BackgroundTransparency = 1,
        Font = Theme.FontMedium,
        Text = message,
        TextSize = 12,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = toast,
    })

    task.delay(duration, function()
        if toast and toast.Parent then
            Tween(toast, 0.25, { BackgroundTransparency = 1 })
            Tween(lbl, 0.25, { TextTransparency = 1 })
            task.wait(0.26)
            if toast and toast.Parent then toast:Destroy() end
        end
    end)
end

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
Util.Corner(window, 14)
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

local titleAccent = Create("Frame", {
    Name = "AccentLine",
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.fromScale(0, 1),
    Size = UDim2.new(1, 0, 0, 2),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    Parent = titleBar,
})
Create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.AccentDark),
        ColorSequenceKeypoint.new(0.5, Theme.AccentLight),
        ColorSequenceKeypoint.new(1, Theme.AccentDark),
    }),
    Parent = titleAccent,
})

Create("TextLabel", {
    Name = "Title",
    Position = UDim2.fromOffset(14, 0),
    Size = UDim2.new(1, -100, 1, 0),
    BackgroundTransparency = 1,
    Font = Theme.FontBold,
    RichText = true,
    Text = string.format('<font color="#B880FF">%s</font>  —  %s', CONFIG.Brand, CONFIG.Title),
    TextSize = 14,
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
        Size = UDim2.fromOffset(32, 28),
        BackgroundColor3 = Theme.SurfaceLight,
        AutoButtonColor = false,
        Font = Theme.FontBold,
        Text = text,
        TextSize = 16,
        TextColor3 = Theme.Text,
        Parent = titleBar,
    })
    Util.Corner(button, 8)
    janitor:Add(button.MouseEnter:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = hoverColor })
    end))
    janitor:Add(button.MouseLeave:Connect(function()
        Tween(button, 0.15, { BackgroundColor3 = Theme.SurfaceLight })
    end))
    return button
end

local minimizeButton = createTitleButton("Minimize", "–", -46, Theme.Accent)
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
Util.Padding(sidebar, 8, 8, 8, 8)
Create("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = sidebar,
})

Create("TextLabel", {
    Name = "Version",
    LayoutOrder = 999,
    Size = UDim2.new(1, 0, 0, 22),
    BackgroundTransparency = 1,
    Font = Theme.FontRegular,
    Text = CONFIG.Version,
    TextSize = 11,
    TextColor3 = Theme.TextDim,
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
    Text = "RX",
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
        tab.Button.Size = UDim2.new(1, 0, 0, state.compact and 34 or 38)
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

--------------------------------------------------------------------------------
-- Public API: window control
--------------------------------------------------------------------------------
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
    if shared.RyuzenXHub == self then
        shared.RyuzenXHub = nil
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
    Util.Padding(scroll, 12, 12, 12, 12)
    Create("UIListLayout", {
        Padding = UDim.new(0, 8),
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
        Phase = definition.Phase or "-",
    }

    tab.Button = Create("TextButton", {
        Name = "Tab_" .. tab.Id,
        LayoutOrder = #self.TabOrder + 1,
        Size = UDim2.new(1, 0, 0, state.compact and 34 or 38),
        BackgroundColor3 = Theme.SurfaceLight,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Font = Theme.FontMedium,
        Text = tab.Title,
        TextSize = state.compact and 13 or 14,
        TextColor3 = Theme.TextDim,
        Parent = sidebar,
    })
    Util.Corner(tab.Button, 8)

    tab.Indicator = Create("Frame", {
        Name = "Indicator",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(0, 3, 0.55, 0),
        BackgroundColor3 = Theme.AccentLight,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = tab.Button,
    })
    Util.Corner(tab.Indicator, 2)

    tab.Page, tab.Content, tab.Placeholder = buildPage(tab)

    janitor:Add(tab.Button.MouseEnter:Connect(function()
        if state.activeTab ~= tab.Id then
            Tween(tab.Button, 0.15, { BackgroundTransparency = 0.5 })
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

--------------------------------------------------------------------------------
-- Wiring tab & kontrol window
--------------------------------------------------------------------------------
makeDraggable(titleBar, root)
makeDraggable(floatButton, floatButton, {
    OnTap = function()
        Hub:Restore()
    end,
})

janitor:Add(minimizeButton.Activated:Connect(function()
    Hub:Minimize()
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

for _, definition in ipairs(CONFIG.Tabs) do
    Hub:AddTab(definition)
end

--------------------------------------------------------------------------------
-- FITUR TAMBAHAN: ESP, MOVEMENT, AUTO, SURVIVAL, SETTINGS
--------------------------------------------------------------------------------
do
    local ON_COL = Theme.Success
    local WHITE = Color3.new(1, 1, 1)
    local GREEN = Color3.fromRGB(60, 255, 90)
    local RED = Color3.fromRGB(255, 60, 60)
    local GOLD = "#FFD700"
    local RANGE = 600
    local hasFP = fireproximityprompt ~= nil
    local hasFT = firetouchinterest ~= nil

    local FS = {
        espPlayer = false, espPrompt = false, espLoot = false, espGate = false,
        speed = false, walk = 30, fly = false, flySpeed = 60, noclip = false,
        antiAfk = false, tapTp = false,
        autoSteal = false, stealPat = "Steal", autoLoot = false,
        autoEscape = false, autoRevive = false, reviveFlee = true,
    }
    local STEAL_NAMES = { "Steal", "Take", "Collect", "Grab" }
    local stealIndex = 1
    local holdUp, holdDown = false, false
    local savedCF = nil
    local statusLbls = {}
    local worldItems, lastScan = {}, -10
    local esp = {}
    local lootTried, lastFire = {}, {}
    local escaped = false
    local flyBV, flyBG
    local tapStart = {}
    local savedCollisions = {}

    local function alive() return not Hub.State.destroyed end
    local function char() return LocalPlayer.Character end
    local function root() local c = char() return c and c:FindFirstChild("HumanoidRootPart") end
    local function hum() local c = char() return c and c:FindFirstChildOfClass("Humanoid") end
    local function voidY() return workspace.FallenPartsDestroyHeight + 60 end
    local function setStatus(key, text)
        local l = statusLbls[key]
        if l then l.Text = text end
    end

    local function stopFly()
        if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
        if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
        local h = hum()
        if h then h.PlatformStand = false end
    end

    local function restoreCollisions()
        for part, canCollide in pairs(savedCollisions) do
            if part and part.Parent then
                pcall(function() part.CanCollide = canCollide end)
            end
        end
        table.clear(savedCollisions)
    end

    janitor:Add(LocalPlayer.CharacterAdded:Connect(function()
        escaped = false
        holdUp, holdDown = false, false
        stopFly()
        table.clear(savedCollisions)
        table.clear(lootTried)
        setStatus("escape", FS.autoEscape and "menunggu gerbang terbuka" or "nonaktif")
    end))

    --------------------------------------------------------------------------
    -- Helper Objek Dunia
    --------------------------------------------------------------------------
    local GENERIC = {
        Handle = true, Part = true, Border = true, Frame = true, Light = true, Model = true,
        Mesh = true, MeshPart = true, Union = true, Attachment = true, Glass = true, Trim = true,
        Base = true, Root = true, Sink = true, Stand = true, StandBase = true, Mic = true,
        Collider = true, Spawn = true,
    }
    local VAL_PAT = "value|price|cost|worth|coin|cash|reward|money"

    local function isNumeric(s) return s:match("^%d+$") ~= nil end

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

    local function visualOf(c)
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("MeshPart") and not GENERIC[d.Name] and not isNumeric(d.Name) then return d end
        end
        if c:IsA("BasePart") then return c end
        return c:FindFirstChildWhichIsA("BasePart", true)
    end

    local function lootName(c)
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("MeshPart") and not GENERIC[d.Name] and not isNumeric(d.Name) then return d.Name end
        end
        local id = c:GetAttribute("Loot")
        if type(id) == "string" and id ~= "" then return id end
        return c.Name ~= "" and c.Name or "?"
    end

    local function lootValue(c)
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("BillboardGui") and d.Name:lower():find("coin") then
                for _, t in ipairs(d:GetDescendants()) do
                    if t:IsA("TextLabel") or t:IsA("TextButton") then
                        local n = t.Text:match("^%s*%+?%s*%$?%s*([%d,%.]+)%s*$")
                        if n then
                            local v = tonumber((n:gsub(",", "")))
                            if v then return v end
                        end
                    end
                end
            end
        end
        for k, v in pairs(c:GetAttributes()) do
            if type(v) == "number" and k:lower():find(VAL_PAT) then return v end
        end
        return nil
    end

    local function touchParts(inst)
        local r = root()
        if not (r and hasFT and inst) then return end
        local parts = {}
        if inst:IsA("BasePart") then parts[#parts + 1] = inst end
        for _, p in ipairs(inst:GetDescendants()) do
            if p:IsA("BasePart") then parts[#parts + 1] = p end
        end
        for _, p in ipairs(parts) do
            if p.CanTouch then
                pcall(firetouchinterest, r, p, 0)
                task.wait(0.1)
                pcall(firetouchinterest, r, p, 1)
            end
        end
    end

    local function walkTo(goal, cond)
        local startClock = os.clock()
        local lastDist = math.huge
        local stuckTicks = 0
        local maxDuration = 20

        for _ = 1, 200 do
            if not alive() or not cond() then return false end
            if os.clock() - startClock > maxDuration then return false end

            local r = root()
            if not r then return false end
            local d = goal - r.Position
            local dist = d.Magnitude
            if dist <= 6 then break end

            if math.abs(lastDist - dist) < 0.25 then
                stuckTicks += 1
                if stuckTicks >= 12 then return false end
            else
                stuckTicks = 0
                lastDist = dist
            end

            local step = math.min(dist, 45)
            r.CFrame = CFrame.new(r.Position + d.Unit * step)
            r.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.12)
        end

        local r = root()
        if not r or not cond() then return false end
        r.CFrame = CFrame.new(goal)
        r.AssemblyLinearVelocity = Vector3.zero
        return true
    end

    local function floorAt(x, z, refY)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { char() }
        local hit = workspace:Raycast(Vector3.new(x, refY + 80, z), Vector3.new(0, -160, 0), rp)
        if not hit then return nil end
        if not hit.Instance.CanCollide or hit.Normal.Y < 0.7 then return nil end
        if hit.Position.Y <= voidY() then return nil end
        return hit.Position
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
    -- Scan Dunia
    --------------------------------------------------------------------------
    local function scanWorld()
        local items = {}
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                if d.Enabled and not inCharacter(d) and not d:FindFirstAncestor("LootSpawns") and #items < 400 then
                    local host = d.Parent
                    if partOf(host) then
                        local label = d.ActionText ~= "" and d.ActionText or "?"
                        if d.ObjectText ~= "" then label = label .. " / " .. d.ObjectText end
                        items[#items + 1] = {
                            key = d, hlTarget = host, adornee = partOf(host), kind = "prompt",
                            color = WHITE, label = label, prompt = d,
                        }
                    end
                end
            elseif d:IsA("Folder") or d:IsA("Model") then
                if d.Name == "LootSpawns" then
                    for _, c in ipairs(d:GetChildren()) do
                        local visual = visualOf(c)
                        if visual then
                            local v = lootValue(c)
                            local name = lootName(c)
                            local valTxt = v and string.format('<font color="%s">%s koin</font>', GOLD, tostring(v))
                                or '<font color="#AAAAAA">nilai ?</font>'
                            local hlTarget = (c:IsA("Model") or c:IsA("BasePart")) and c or visual
                            items[#items + 1] = {
                                key = c, hlTarget = hlTarget, adornee = visual, kind = "loot",
                                color = WHITE, label = string.format('<font color="#FFFFFF">%s</font> | %s', name, valTxt),
                                name = name, value = v, loot = c, visual = visual,
                            }
                        end
                    end
                elseif d.Name == "ExitGateway" and d:IsA("Model") and partOf(d) then
                    items[#items + 1] = {
                        key = d, hlTarget = d, adornee = partOf(d), kind = "gate",
                        color = WHITE, label = "GATE", gate = d,
                    }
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
                if c and part and plr:GetAttribute("Dead") ~= true then
                    local team = plr:GetAttribute("TeamID")
                    local col = WHITE
                    if team == "Killer" then col = RED elseif team == "Survivor" then col = GREEN end
                    local down = plr:GetAttribute("Downed") == true
                    out[#out + 1] = {
                        key = plr, hlTarget = c, adornee = part, kind = "player", color = col,
                        label = plr.Name .. (team and (" [" .. tostring(team) .. "]") or "") .. (down and " [DOWN]" or ""),
                    }
                end
            end
        end
        return out
    end

    --------------------------------------------------------------------------
    -- ESP Engine
    --------------------------------------------------------------------------
    local ESP_FLAG = { player = "espPlayer", prompt = "espPrompt", loot = "espLoot", gate = "espGate" }

    local function clearEsp(key)
        local e = esp[key]
        if not e then return end
        esp[key] = nil
        pcall(function() e.hl:Destroy() end)
        pcall(function() e.bb:Destroy() end)
    end

    local function applyEsp(list, me)
        local seen = {}
        for _, t in ipairs(list) do
            local flag = ESP_FLAG[t.kind]
            local target = t.hlTarget
            if flag and FS[flag] and target and target.Parent and t.adornee and t.adornee.Parent then
                local pos = posOf(target)
                local d = (me and pos) and (pos - me).Magnitude or 0
                if d <= RANGE then
                    if t.kind == "gate" then
                        local open = t.gate:GetAttribute("Open") == true
                        t.color = open and GREEN or RED
                        t.label = "GATE [" .. (open and "BUKA" or "TUTUP") .. "]"
                    end
                    seen[t.key] = true
                    local e = esp[t.key]
                    if not e or e.target ~= target or not e.hl.Parent then
                        clearEsp(t.key)
                        local hl = Instance.new("Highlight")
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.FillTransparency = 0.65
                        hl.OutlineTransparency = 0.1
                        hl.Adornee = target
                        hl.Parent = target
                        local bb = Instance.new("BillboardGui")
                        bb.Size = UDim2.fromOffset(260, 26)
                        bb.StudsOffset = Vector3.new(0, 3, 0)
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
                    e.lbl.Text = string.format("%s  (%.0fm)", t.label, d)
                end
            end
        end
        for key in pairs(esp) do
            if not seen[key] then clearEsp(key) end
        end
    end

    janitor:Add(function()
        stopFly()
        restoreCollisions()
        for key in pairs(esp) do clearEsp(key) end
    end)

    task.spawn(function()
        while alive() do
            task.wait(0.25)
            pcall(function()
                if os.clock() - lastScan >= 1.5 then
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
    -- Movement Engine
    --------------------------------------------------------------------------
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

    janitor:Add(RunService.Stepped:Connect(function()
        if not alive() or not FS.noclip then return end
        local c = char()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                if savedCollisions[p] == nil then
                    savedCollisions[p] = p.CanCollide
                end
                if p.CanCollide then
                    p.CanCollide = false
                end
            end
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

    --------------------------------------------------------------------------
    -- Auto Engine (Steal, Loot, Escape)
    --------------------------------------------------------------------------
    task.spawn(function()
        while alive() do
            task.wait(0.25)
            if FS.autoSteal and hasFP and root() then
                local r = root()
                local now = os.clock()
                for _, it in ipairs(worldItems) do
                    if it.kind == "prompt" then
                        local p = it.prompt
                        if p.Parent and p.Enabled and p.ActionText == FS.stealPat then
                            local pos = posOf(it.hlTarget)
                            if pos and (pos - r.Position).Magnitude <= p.MaxActivationDistance
                                and now - (lastFire[p] or 0) > 0.6 then
                                lastFire[p] = now
                                pcall(fireproximityprompt, p)
                            end
                        end
                    end
                end
                setStatus("auto", "steal aktif (" .. FS.stealPat .. ")")
            end
        end
    end)

    task.spawn(function()
        while alive() do
            task.wait(0.7)
            if FS.autoLoot and root() and hasFT then
                local now = os.clock()
                local r = root()
                local best, bestScore
                for _, it in ipairs(worldItems) do
                    if it.kind == "loot" and it.key.Parent and (lootTried[it.key] or 0) < now then
                        local pos = posOf(it.visual)
                        if pos then
                            local score = (it.value or 0) * 1000 - (pos - r.Position).Magnitude
                            if not bestScore or score > bestScore then bestScore, best = score, it end
                        end
                    end
                end
                if best then
                    setStatus("auto", "menuju: " .. best.name)
                    if walkTo(posOf(best.visual) + Vector3.new(0, 3, 0), function() return FS.autoLoot end) then
                        lootTried[best.key] = os.clock() + 15
                        touchParts(best.key)
                        setStatus("auto", "diambil: " .. best.name)
                    else
                        lootTried[best.key] = os.clock() + 3
                        setStatus("auto", "gagal/terhalang: " .. best.name)
                    end
                else
                    setStatus("auto", "menunggu loot tersedia")
                end
            end
        end
    end)

    task.spawn(function()
        while alive() do
            task.wait(0.5)
            if FS.autoEscape and root() then
                local gate
                for _, it in ipairs(worldItems) do
                    if it.kind == "gate" then gate = it.gate break end
                end
                if gate and gate.Parent then
                    if gate:GetAttribute("Open") == true and not escaped then
                        local trig = gate:FindFirstChild("Trigger", true)
                        local trigPart = (trig and trig:IsA("BasePart")) and trig or nil
                        local goal = trigPart and trigPart.Position or gate:GetPivot().Position
                        setStatus("escape", "gerbang terbuka -> menuju")
                        if walkTo(goal, function() return FS.autoEscape end) then
                            touchParts(trigPart or gate)
                            escaped = true
                            setStatus("escape", "berhasil menyentuh gerbang")
                            Hub:Notify("Auto Escape: Gerbang disentuh!")
                        end
                    elseif gate:GetAttribute("Open") ~= true then
                        escaped = false
                        setStatus("escape", "gerbang masih tertutup")
                    end
                else
                    setStatus("escape", "gerbang tidak ditemukan")
                end
            end
        end
    end)

    --------------------------------------------------------------------------
    -- Survival Engine (Auto Revive & Flee)
    --------------------------------------------------------------------------
    local function fleeFromKiller(killers)
        local r = root()
        if not r then return false end
        local best, bestScore
        for _ = 1, 45 do
            local ang = math.random() * math.pi * 2
            local dist = 60 + math.random() * 90
            local g = floorAt(r.Position.X + math.cos(ang) * dist, r.Position.Z + math.sin(ang) * dist, r.Position.Y)
            if g then
                local score = nearestTo(g, killers)
                if score >= 55 and (not bestScore or score > bestScore) then
                    best, bestScore = g, score
                end
            end
        end
        if best then
            r.CFrame = CFrame.new(best + Vector3.new(0, 3, 0))
            r.AssemblyLinearVelocity = Vector3.zero
            return true
        end
        return false
    end

    task.spawn(function()
        while alive() do
            task.wait(0.25)
            local r = root()
            if FS.autoRevive and r and LocalPlayer:GetAttribute("Downed") ~= true then
                local K = killerPositions()
                if FS.reviveFlee and nearestTo(r.Position, K) <= 18 then
                    local ok = fleeFromKiller(K)
                    setStatus("revive", ok and "menghindar dari killer" or "mencari titik aman...")
                else
                    local target, bestD
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer and plr:GetAttribute("Downed") == true
                            and plr:GetAttribute("HeldByPlayer") ~= true
                            and plr:GetAttribute("TeamID") ~= "Killer" then
                            local tr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                            if tr then
                                local d = (tr.Position - r.Position).Magnitude
                                if not bestD or d < bestD then target, bestD = plr, d end
                            end
                        end
                    end
                    if target then
                        local tr = target.Character.HumanoidRootPart
                        if nearestTo(tr.Position, K) < 25 then
                            setStatus("revive", "killer dekat " .. target.Name .. " (menunggu)")
                        elseif tr.Position.Y > voidY() then
                            local rescuePos = tr.Position + Vector3.new(1, 3, 0)
                            if (r.Position - rescuePos).Magnitude > 5 then
                                r.CFrame = CFrame.new(rescuePos)
                                r.AssemblyLinearVelocity = Vector3.zero
                            end
                            local prompt
                            for _, p in ipairs(tr:GetChildren()) do
                                if p:IsA("ProximityPrompt") and p.ActionText == "Rescue" then prompt = p break end
                            end
                            if prompt and hasFP then pcall(fireproximityprompt, prompt) end
                            setStatus("revive", (prompt and "menolong " or "mendekati ") .. target.Name)
                        end
                    else
                        setStatus("revive", "tidak ada pemain downed")
                    end
                end
            end
        end
    end)

    --------------------------------------------------------------------------
    -- UI Builders
    --------------------------------------------------------------------------
    local function row(parent, order, label, key, onChange)
        local b = Create("TextButton", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, 30),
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
            Hub:Notify(label .. " -> " .. (FS[key] and "ON" or "OFF"), 1.5)
            if onChange then pcall(onChange, FS[key]) end
        end))
        return b
    end

    local function stepRow(parent, order, label, key, step, lo, hi)
        local f = Create("Frame", {
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, 28),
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
                Position = UDim2.new(1, x, 0, 1),
                Size = UDim2.fromOffset(30, 26),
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
            Size = UDim2.new(0.5, -3, 0, 30),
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
        local tab = Hub:AddTab({ Id = id, Title = title, Phase = "FITUR" })
        Hub:ClearPlaceholder(id)
        return tab.Content
    end

    -- TAB: ESP
    local espContent = openTab("ESP", "ESP")
    local espCard = UI.Section(espContent, "Visual ESP", 1)
    row(espCard, 1, "PLAYER ESP", "espPlayer")
    row(espCard, 2, "PROMPT ESP", "espPrompt")
    row(espCard, 3, "LOOT ESP (LootSpawns)", "espLoot")
    row(espCard, 4, "GATE ESP (ExitGateway)", "espGate")
    noteLabel(espCard, "Pemain: Merah = Killer, Hijau = Survivor. Loot: Nama putih, nilai emas. Jarak deteksi 600 stud.", 5)

    -- TAB: MOVEMENT
    local mvContent = openTab("Movement", "Movement")
    local mvCard = UI.Section(mvContent, "Gerakan", 1)
    row(mvCard, 1, "SPEED (CFrame)", "speed")
    stepRow(mvCard, 2, "Kecepatan jalan", "walk", 5, 10, 150)
    row(mvCard, 3, "FLY", "fly", function(on)
        if not on then stopFly() end
    end)
    stepRow(mvCard, 4, "Kecepatan fly", "flySpeed", 10, 20, 300)
    local holdRow = Create("Frame", {
        LayoutOrder = 5,
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        Parent = mvCard,
    })
    holdBtn(holdRow, "NAIK (tahan)", 0, "up")
    holdBtn(holdRow, "TURUN (tahan)", 0.5, "down")

    local miscCard = UI.Section(mvContent, "Utilitas Gerak", 2)
    row(miscCard, 1, "NOCLIP", "noclip", function(on)
        if not on then restoreCollisions() end
    end)
    row(miscCard, 2, "ANTI AFK", "antiAfk")
    row(miscCard, 3, "TAP TP (tap di layar)", "tapTp")
    btn(miscCard, 4, "SET POS (simpan posisi)", function()
        local r = root()
        if r then
            savedCF = r.CFrame
            Hub:Notify("Posisi tersimpan!", 1.5)
        end
    end)
    btn(miscCard, 5, "TP SAVED (kembali ke posisi)", function()
        local r = root()
        if r and savedCF then
            r.CFrame = savedCF
            r.AssemblyLinearVelocity = Vector3.zero
            Hub:Notify("Teleport ke posisi tersimpan", 1.5)
        else
            Hub:Notify("Belum ada posisi tersimpan", 1.5)
        end
    end)

    -- TAB: AUTO
    local auContent = openTab("Auto", "Auto")
    local auCard = UI.Section(auContent, "Otomatisasi", 1)
    row(auCard, 1, "AUTO STEAL (prompt)", "autoSteal", function(on)
        if not on then setStatus("auto", "nonaktif") end
    end)
    local patBtn
    patBtn = btn(auCard, 2, "Target aksi steal: " .. FS.stealPat .. " (ganti)", function()
        stealIndex = stealIndex % #STEAL_NAMES + 1
        FS.stealPat = STEAL_NAMES[stealIndex]
        patBtn.Text = "Target aksi steal: " .. FS.stealPat .. " (ganti)"
    end)
    row(auCard, 3, "AUTO LOOT (termahal dulu)", "autoLoot", function(on)
        if not on then setStatus("auto", "nonaktif") end
    end)
    row(auCard, 4, "AUTO ESCAPE (gerbang terbuka)", "autoEscape", function(on)
        if not on then
            escaped = false
            setStatus("escape", "nonaktif")
        end
    end)
    statusLbls.auto = noteLabel(auCard, "status: siap", 5)
    statusLbls.escape = noteLabel(auCard, "escape: siap", 6)

    -- TAB: SURVIVAL
    local svContent = openTab("Survival", "Survival")
    local svCard = UI.Section(svContent, "Bertahan Hidup", 1)
    row(svCard, 1, "AUTO REVIVE (downed)", "autoRevive", function(on)
        if not on then setStatus("revive", "nonaktif") end
    end)
    row(svCard, 2, "KABUR DARI KILLER saat revive", "reviveFlee")
    statusLbls.revive = noteLabel(svCard, "revive: siap", 3)
    noteLabel(svContent, "Otomatis menolong pemain Downed dan menghindar saat Killer mendekat (< 18 stud).", 2)

    -- TAB: SETTINGS
    local stContent = openTab("Settings", "Settings")
    local stCard = UI.Section(stContent, "Tampilan & Skala", 1)
    btn(stCard, 1, "Perkecil Skala (-)", function() Hub:SetScale(Hub.State.userScale - 0.1) end)
    btn(stCard, 2, "Perbesar Skala (+)", function() Hub:SetScale(Hub.State.userScale + 0.1) end)
    btn(stCard, 3, "Kurangi Transparansi (-)", function() Hub:SetTransparency(Hub.State.windowTransparency - 0.1) end)
    btn(stCard, 4, "Tambah Transparansi (+)", function() Hub:SetTransparency(Hub.State.windowTransparency + 0.1) end)
    btn(stCard, 5, "Mode Layout (Auto / Mobile / Desktop)", function()
        local cur = Hub.State.mobileOverride
        if cur == nil then
            Hub:SetMobileMode(true)
            Hub:Notify("Layout: Mobile", 1.5)
        elseif cur == true then
            Hub:SetMobileMode(false)
            Hub:Notify("Layout: Desktop", 1.5)
        else
            Hub:SetMobileMode(nil)
            Hub:Notify("Layout: Auto", 1.5)
        end
    end)
    btn(stCard, 6, "Reset Cache Loot & Scan Ulang", function()
        table.clear(lootTried)
        lastScan = -10
        Hub:Notify("Cache loot & scan di-reset", 1.5)
    end)
    noteLabel(stCard, "PC: Tekan RightShift untuk menyembunyikan/menampilkan GUI.", 7)
end

applyLayout()
Hub:SelectTab(CONFIG.Tabs[1].Id)
playShow()
Hub:Notify("RyuzenX Hub v2.1.0 siap digunakan!", 3)

shared.RyuzenXHub = Hub
return Hub
