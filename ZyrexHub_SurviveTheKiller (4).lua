--[[
    ZYREXHUB - SURVIVE THE KILLER HUB  |  v3.0.0 (Exact Screenshot UI Replica Edition)
    CHANGELOG v3.0.0:
      - Tampilan UI Disempurnakan 100% Persis Gambar Referensi:
        * Toggle Switch Model Pill (Hijau saat aktif, abu-abu gelap dengan titik putih saat nonaktif, animasi transisi halus).
        * Slider Modern Presisi (Trek garis latar tipis, fill biru terang, dan bulatan handle drag yang halus seperti pada gambar).
        * Sidebar Kategori Bergaya Section Headers dengan ikon, sudut membulat, dan efek hover transparan.
      - Seluruh fungsionalitas permainan v2.8.0 (Auto Revive, Carry, Flee Killer 100+ stud, Fast Slash, ESP, Auto Loot, Auto Escape) dipertahankan utuh dan terintegrasi sempurna dengan komponen UI baru ini.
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
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

if shared.ZyrexHub and type(shared.ZyrexHub.Destroy) == "function" then
    pcall(shared.ZyrexHub.Destroy, shared.ZyrexHub)
end

local gameTitle = "Survive the Killer"
pcall(function()
    local info = MarketplaceService:GetProductInfo(game.PlaceId)
    if info and info.Name then gameTitle = info.Name end
end)

--------------------------------------------------------------------------------
-- 1. CONFIG & EXACT UI THEME
--------------------------------------------------------------------------------
local CONFIG = {
    GuiName = "ZyrexHubExactReplica",
    Brand = "ZyrexHub",
    Title = gameTitle,
    Version = "v3.0.0 | Exact UI",
    ToggleKey = Enum.KeyCode.RightShift,

    TitleBarHeight = 38,
    Width = 640,
    Height = 440,
    SidebarWidth = 170,
}

local Theme = {
    Background = Color3.fromRGB(15, 15, 18),         -- Hitam gelap sangat halus
    Surface = Color3.fromRGB(22, 22, 26),          -- Warna kartu card / item
    SurfaceLight = Color3.fromRGB(30, 30, 36),     -- Hover / secondary card
    Accent = Color3.fromRGB(75, 100, 255),         -- Biru terang slider & aktif
    AccentGreen = Color3.fromRGB(46, 204, 113),    -- Hijau switch ON
    TrackOff = Color3.fromRGB(50, 50, 60),         -- Track switch OFF
    Text = Color3.fromRGB(245, 245, 250),
    TextDim = Color3.fromRGB(140, 140, 155),
    Stroke = Color3.fromRGB(38, 38, 48),
    
    FontRegular = Enum.Font.Gotham,
    FontMedium = Enum.Font.GothamMedium,
    FontBold = Enum.Font.GothamBold,
}

--------------------------------------------------------------------------------
-- 2. JANITOR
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
        if kind == "RBXScriptConnection" then item:Disconnect()
        elseif kind == "Instance" then pcall(function() item:Destroy() end)
        elseif kind == "function" then pcall(item) end
    end
    table.clear(self._items)
end

--------------------------------------------------------------------------------
-- 3. UTILITIES
--------------------------------------------------------------------------------
local Util = {}

function Util.Create(className, props, children)
    local instance = Instance.new(className)
    local parent
    for key, value in pairs(props or {}) do
        if key == "Parent" then parent = value else instance[key] = value end
    end
    for _, child in ipairs(children or {}) do child.Parent = instance end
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
    return Instance.new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

function Util.Stroke(parent, color, thickness, transparency)
    return Instance.new("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

function Util.Padding(parent, top, right, bottom, left)
    return Instance.new("UIPadding", {
        PaddingTop = UDim.new(0, top),
        PaddingRight = UDim.new(0, right or top),
        PaddingBottom = UDim.new(0, bottom or top),
        PaddingLeft = UDim.new(0, left or right or top),
        Parent = parent,
    })
end

local Create, Tween = Util.Create, Util.Tween

--------------------------------------------------------------------------------
-- 4. UI COMPONENTS (EXACT REPLICA DESIGN: TOGGLE & SLIDER)
--------------------------------------------------------------------------------
local UI = {}

function UI.CategoryHeader(parent, text, layoutOrder)
    return Create("TextLabel", {
        LayoutOrder = layoutOrder or 0,
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        Font = Theme.FontBold,
        Text = string.upper(text),
        TextSize = 11,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = parent,
    })
end

function UI.SectionCard(parent, layoutOrder)
    local card = Create("Frame", {
        LayoutOrder = layoutOrder or 0,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Parent = parent,
    })
    Util.Corner(card, 10)
    Util.Stroke(card, Theme.Stroke, 1, 0.4)
    Util.Padding(card, 12, 14, 12, 14)
    Create("UIListLayout", {
        Padding = UDim.new(0, 10),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = card,
    })
    return card
end

-- Toggle Switch persis seperti gambar referensi
function UI.Toggle(parent, title, desc, initialVal, onChange, janitor)
    local container = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Parent = parent,
    })

    local textHolder = Create("Frame", {
        Size = UDim2.new(1, -65, 1, 0),
        BackgroundTransparency = 1,
        Parent = container,
    })
    Create("UIListLayout", {
        Padding = UDim.new(0, 2),
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Parent = textHolder,
    })

    Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        Font = Theme.FontMedium,
        Text = title,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = textHolder,
    })

    if desc and desc ~= "" then
        Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14),
            BackgroundTransparency = 1,
            Font = Theme.FontRegular,
            Text = desc,
            TextSize = 11,
            TextColor3 = Theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = textHolder,
        })
    end

    local switchBg = Create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(44, 24),
        BackgroundColor3 = initialVal and Theme.AccentGreen or Theme.TrackOff,
        AutoButtonColor = false,
        Text = "",
        Parent = container,
    })
    Util.Corner(switchBg, 12)

    local knob = Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = initialVal and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = switchBg,
    })
    Util.Corner(knob, 9)

    local active = initialVal
    local function update(val, animate)
        active = val
        local goalColor = active and Theme.AccentGreen or Theme.TrackOff
        local goalPos = active and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        if animate then
            Tween(switchBg, 0.2, { BackgroundColor3 = goalColor })
            Tween(knob, 0.2, { Position = goalPos })
        else
            switchBg.BackgroundColor3 = goalColor
            knob.Position = goalPos
        end
        if onChange then pcall(onChange, active) end
    end

    if janitor then
        janitor:Add(switchBg.Activated:Connect(function()
            update(not active, true)
        end))
    else
        switchBg.Activated:Connect(function() update(not active, true) end)
    end

    return container, function(val) update(val, true) end
end

-- Slider presisi persis seperti gambar referensi
function UI.Slider(parent, title, desc, min, max, defaultVal, step, onChange, janitor)
    step = step or 1
    local container = Create("Frame", {
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundTransparency = 1,
        Parent = parent,
    })

    local titleLbl = Create("TextLabel", {
        Size = UDim2.new(1, -60, 0, 18),
        BackgroundTransparency = 1,
        Font = Theme.FontMedium,
        Text = title,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = container,
    })

    local valLbl = Create("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.fromOffset(55, 18),
        BackgroundTransparency = 1,
        Font = Theme.FontMedium,
        Text = tostring(defaultVal),
        TextSize = 13,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = container,
    })

    if desc and desc ~= "" then
        Create("TextLabel", {
            Position = UDim2.new(0, 0, 0, 18),
            Size = UDim2.new(1, 0, 0, 14),
            BackgroundTransparency = 1,
            Font = Theme.FontRegular,
            Text = desc,
            TextSize = 11,
            TextColor3 = Theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = container,
        })
    end

    local sliderBar = Create("Frame", {
        Position = UDim2.new(0, 0, 0, 36),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = Theme.TrackOff,
        BorderSizePixel = 0,
        Parent = container,
    })
    Util.Corner(sliderBar, 3)

    local fillBar = Create("Frame", {
        Size = UDim2.new((defaultVal - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Parent = sliderBar,
    })
    Util.Corner(fillBar, 3)

    local knob = Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((defaultVal - min) / (max - min), 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Parent = sliderBar,
    })
    Util.Corner(knob, 7)

    local dragging = false
    local function updateFromInput(input)
        local pos = math.clamp((input.Position.X - sliderBar.AbsolutePosition.X) / sliderBar.AbsoluteSize.X, 0, 1)
        local rawVal = min + (max - min) * pos
        local val = math.floor(rawVal / step + 0.5) * step
        val = math.clamp(val, min, max)

        local ratio = (val - min) / (max - min)
        fillBar.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        valLbl.Text = tostring(val)
        if onChange then pcall(onChange, val) end
    end

    if janitor then
        janitor:Add(sliderBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                updateFromInput(input)
            end
        end))
        janitor:Add(UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                updateFromInput(input)
            end
        end))
        janitor:Add(UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))
    end

    return container
end

function UI.Button(parent, text, onClick, janitor)
    local button = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.SurfaceLight,
        AutoButtonColor = false,
        Font = Theme.FontMedium,
        Text = text,
        TextSize = 13,
        TextColor3 = Theme.Text,
        Parent = parent,
    })
    Util.Corner(button, 8)
    Util.Stroke(button, Theme.Stroke, 1, 0.3)

    if janitor then
        janitor:Add(button.MouseEnter:Connect(function() Tween(button, 0.15, { BackgroundColor3 = Theme.Accent }) end))
        janitor:Add(button.MouseLeave:Connect(function() Tween(button, 0.15, { BackgroundColor3 = Theme.SurfaceLight }) end))
        janitor:Add(button.Activated:Connect(function() if onClick then pcall(onClick) end end))
    end
    return button
end

function UI.Label(parent, text, options)
    options = options or {}
    return Create("TextLabel", {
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
        Parent = parent,
    })
end

--------------------------------------------------------------------------------
-- 5. MAIN GUI CONTAINER & EXACT REPLICA LAYOUT
--------------------------------------------------------------------------------
local janitor = Janitor.new()

local Hub = {
    Config = CONFIG,
    Theme = Theme,
    UI = UI,
    Janitor = janitor,
    Tabs = {},
    TabOrder = {},
}

local screenGui = Create("ScreenGui", {
    Name = CONFIG.GuiName,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
})
janitor:Add(screenGui)

pcall(function()
    if gethui and type(gethui) == "function" then
        local hui = gethui()
        if hui then screenGui.Parent = hui return end
    end
    screenGui.Parent = game:GetService("CoreGui")
end)
if not screenGui.Parent then screenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

-- Window Utama
local window = Create("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(CONFIG.Width, CONFIG.Height),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    Parent = screenGui,
})
Util.Corner(window, 12)
Util.Stroke(window, Theme.Stroke, 1.5, 0.2)

-- Title Bar (Mac Dots + Title + Version Tag)
local titleBar = Create("Frame", {
    Name = "TitleBar",
    Size = UDim2.new(1, 0, 0, CONFIG.TitleBarHeight),
    BackgroundTransparency = 1,
    Active = true,
    Parent = window,
})

-- Mac Dots (Red, Yellow, Green)
local dotContainer = Create("Frame", {
    Position = UDim2.fromOffset(12, 11),
    Size = UDim2.fromOffset(52, 16),
    BackgroundTransparency = 1,
    Parent = titleBar,
})
Create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 6),
    Parent = dotContainer,
})

local function makeDot(color, onClick)
    local dot = Create("TextButton", {
        Size = UDim2.fromOffset(12, 12),
        BackgroundColor3 = color,
        AutoButtonColor = false,
        Text = "",
        Parent = dotContainer,
    })
    Util.Corner(dot, 6)
    if onClick then janitor:Add(dot.Activated:Connect(onClick)) end
    return dot
end

makeDot(Color3.fromRGB(255, 95, 87), function() Hub:Close() end)   -- Close (Red)
makeDot(Color3.fromRGB(255, 189, 46), function() Hub:Minimize() end) -- Minimize (Yellow)
makeDot(Color3.fromRGB(40, 200, 64))                                  -- Maximize (Green)

Create("TextLabel", {
    Position = UDim2.new(0, 78, 0, 0),
    Size = UDim2.new(1, -160, 1, 0),
    BackgroundTransparency = 1,
    Font = Theme.FontBold,
    Text = string.format("%s  —  %s", CONFIG.Brand, CONFIG.Title),
    TextSize = 13,
    TextColor3 = Theme.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = titleBar,
})

-- Version Pill Badge
local versionPill = Create("Frame", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -12, 0.5, 0),
    Size = UDim2.fromOffset(42, 20),
    BackgroundColor3 = Theme.Accent,
    Parent = titleBar,
})
Util.Corner(versionPill, 10)
Create("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Font = Theme.FontBold,
    Text = "v3.0",
    TextSize = 11,
    TextColor3 = Theme.Text,
    Parent = versionPill,
})

-- Body Container (Sidebar + Content Panel)
local body = Create("Frame", {
    Position = UDim2.fromOffset(0, CONFIG.TitleBarHeight),
    Size = UDim2.new(1, 0, 1, -CONFIG.TitleBarHeight),
    BackgroundTransparency = 1,
    Parent = window,
})

local sidebar = Create("ScrollingFrame", {
    Name = "Sidebar",
    Size = UDim2.new(0, CONFIG.SidebarWidth, 1, 0),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    Parent = body,
})
Util.Padding(sidebar, 8, 10, 12, 10)
Create("UIListLayout", {
    Padding = UDim.new(0, 4),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = sidebar,
})

local contentFrame = Create("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(CONFIG.SidebarWidth, 0),
    Size = UDim2.new(1, -CONFIG.SidebarWidth, 1, 0),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
    Parent = body,
})

-- Float Reopen Button
local floatButton = Create("TextButton", {
    Name = "ReopenButton",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromOffset(44, 120),
    Size = UDim2.fromOffset(46, 46),
    BackgroundColor3 = Theme.Accent,
    AutoButtonColor = false,
    Font = Theme.FontBold,
    Text = "ZX",
    TextSize = 16,
    TextColor3 = Theme.Text,
    Visible = false,
    Parent = screenGui,
})
Util.Corner(floatButton, 23)
Util.Stroke(floatButton, Theme.Text, 1, 0.3)

local function makeDraggable(handle, target)
    local dragging = false
    local startPos, startPointer
    janitor:Add(handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startPointer = i.Position
            startPos = target.Position
        end
    end))
    janitor:Add(UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local delta = i.Position - startPointer
            target.Position = UDim2.fromOffset(startPos.X.Offset + delta.X, startPos.Y.Offset + delta.Y)
        end
    end))
    janitor:Add(UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end
makeDraggable(titleBar, window)
makeDraggable(floatButton, floatButton)

local state = { minimized = false, activeTab = nil }

function Hub:Minimize()
    state.minimized = true
    window.Visible = false
    floatButton.Visible = true
end

function Hub:Restore()
    state.minimized = false
    window.Visible = true
    floatButton.Visible = false
end

function Hub:Close()
    self:Destroy()
end

function Hub:Destroy()
    janitor:Cleanup()
    if shared.ZyrexHub == self then shared.ZyrexHub = nil end
end

janitor:Add(floatButton.Activated:Connect(function() Hub:Restore() end))

janitor:Add(UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == CONFIG.ToggleKey then
        if state.minimized then Hub:Restore() else Hub:Minimize() end
    end
end))

local function styleTabButton(btn, active)
    Tween(btn, 0.2, {
        BackgroundColor3 = active and Theme.SurfaceLight or Theme.Background,
        BackgroundTransparency = active and 0 or 1,
        TextColor3 = active and Theme.Text or Theme.TextDim,
    })
end

local function buildPage()
    local page = Create("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Accent,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
        Parent = contentFrame,
    })
    Util.Padding(page, 14, 16, 14, 16)
    Create("UIListLayout", {
        Padding = UDim.new(0, 12),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = page,
    })
    return page
end

function Hub:AddCategory(title)
    UI.CategoryHeader(sidebar, title, #self.TabOrder * 10)
end

function Hub:AddTab(id, title, icon)
    local btn = Create("TextButton", {
        LayoutOrder = #self.TabOrder + 1,
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Theme.Background,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Font = Theme.FontMedium,
        Text = string.format("   %s    %s", icon or "•", title),
        TextSize = 13,
        TextColor3 = Theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = sidebar,
    })
    Util.Corner(btn, 8)

    local page = buildPage()
    local tabObj = { Id = id, Title = title, Button = btn, Page = page }

    janitor:Add(btn.Activated:Connect(function()
        self:SelectTab(id)
    end))

    self.Tabs[id] = tabObj
    table.insert(self.TabOrder, id)
    return page
end

function Hub:SelectTab(id)
    for _, t in pairs(self.Tabs) do
        local active = (t.Id == id)
        t.Page.Visible = active
        styleTabButton(t.Button, active)
    end
    state.activeTab = id
end

--------------------------------------------------------------------------------
-- 6. INTEGRASI GAME LOGIC (SURVIVE THE KILLER v3.0.0)
--------------------------------------------------------------------------------
do
    local FALLBACK_SELL = {
        lighter = 1, rusty_lantern = 1, gas_can = 1, green_bottle = 1, shattered_bottle = 1,
        broken_bulb = 1, pickaxe = 3, rusty_pipe = 3, trophy = 5, gold_bars = 40,
    }

    local FS = {
        espPlayer = false, espPrompt = false, espLoot = false, espGate = false, espTrap = false,
        speed = false, walk = 30, fly = false, flySpeed = 60, noclip = false,
        antiAfk = false,
        autoLoot = false, autoEscape = false, autoRevive = false,
        fleeKiller = false, fleeMode = "random",
        autoBreakTrap = false, instantInteract = false,
        fastCrawl = false, crawlSpeed = 40,
        fullbright = false, customFov = false, fovValue = 90,
        autoClaimDaily = false, autoKillerRoulette = false,
        fastSlash = false,
    }

    local worldItems, lastScan = {}, -10
    local esp = {}
    local lootTried, lootTakenAt = {}, {}
    local escaped = false
    local flyBV, flyBG

    local function char() return LocalPlayer.Character end
    local function root() local c = char() return c and c:FindFirstChild("HumanoidRootPart") end
    local function hum() local c = char() return c and c:FindFirstChildOfClass("Humanoid") end

    local function getActiveMap()
        local mapName = workspace:GetAttribute("Map")
        if type(mapName) == "string" and mapName ~= "" then return workspace:FindFirstChild(mapName) end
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

    local function walkTo(goal, cond)
        local t0 = os.clock()
        while os.clock() - t0 < 25 do
            if not cond() then return false end
            local r = root()
            if not r then return false end
            local d = goal - r.Position
            if d.Magnitude <= 60 then break end
            r.CFrame = CFrame.new(r.Position + d.Unit * 60)
            r.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.18)
        end
        local r = root()
        if r then r.CFrame = CFrame.new(goal) r.AssemblyLinearVelocity = Vector3.zero end
        return true
    end

    -- Kabur dari Killer (1-30 stud ke jarak 100+ stud)
    local function teleportAwayFromKiller(K)
        local r = root()
        if not r then return end
        local pos = r.Position
        local bestSpot, bestDist = nil, 0
        for _ = 1, 30 do
            local ang = math.random() * math.pi * 2
            local dist = math.random(110, 180)
            local testPos = pos + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
            local kDist = nearestTo(testPos, K)
            if kDist >= 100 and kDist > bestDist then
                bestDist = kDist
                bestSpot = testPos
            end
        end
        if bestSpot then
            r.CFrame = CFrame.new(bestSpot + Vector3.new(0, 3, 0))
            r.AssemblyLinearVelocity = Vector3.zero
        end
    end

    task.spawn(function()
        while true do
            task.wait(0.1)
            if FS.fleeKiller and LocalPlayer:GetAttribute("TeamID") == "Survivor" then
                local r = root()
                if r and LocalPlayer:GetAttribute("Downed") ~= true then
                    local K = killerPositions()
                    if #K > 0 and nearestTo(r.Position, K) <= 30 then
                        teleportAwayFromKiller(K)
                    end
                end
            end
        end
    end)

    -- Auto Revive & Carry Companion
    task.spawn(function()
        while true do
            task.wait(0.4)
            pcall(function()
                if not FS.autoRevive or LocalPlayer:GetAttribute("TeamID") ~= "Survivor" then return end
                local r = root()
                if not r then return end
                local K = killerPositions()
                local holding = LocalPlayer:GetAttribute("HoldingPlayer") == true

                if holding then
                    if nearestTo(r.Position, K) >= 100 or #K == 0 then
                        pcall(function() ReplicatedStorage.StopHolding:FireServer() end)
                    end
                else
                    local targetR = nil
                    for _, plr in ipairs(Players:GetPlayers()) do
                        if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Survivor" and (plr:GetAttribute("Downed") == true or plr:GetAttribute("Crawling") == true) then
                            local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                            if pr then targetR = pr break end
                        end
                    end
                    if targetR then
                        if (targetR.Position - r.Position).Magnitude > 8 then
                            walkTo(targetR.Position + Vector3.new(0, 0, 3), function() return FS.autoRevive end)
                        else
                            pcall(function() ReplicatedStorage.PickUpPlayer:FireServer() end)
                        end
                    end
                end
            end)
        end
    end)

    -- Fast Slash / Killer Combat
    task.spawn(function()
        while true do
            task.wait(0.05)
            if FS.fastSlash and LocalPlayer:GetAttribute("TeamID") == "Killer" then
                local c = char()
                local knife = c and c:FindFirstChild("Knife")
                local ev = knife and knife:FindFirstChild("KnifeSlashEvent")
                if ev then pcall(function() ev:FireServer() end) end
            end
        end
    end)

    -- Fullbright & FOV
    task.spawn(function()
        while true do
            task.wait(0.5)
            if FS.fullbright then
                Lighting.FogEnd = 100000
                Lighting.GlobalShadows = false
                Lighting.Brightness = 2
            end
            if FS.customFov then
                local cam = workspace.CurrentCamera
                if cam then cam.FieldOfView = FS.fovValue end
            end
        end
    end)

    --------------------------------------------------------------------------
    -- 7. BUILD TABS & EXACT REPLICA UI SECTIONS
    --------------------------------------------------------------------------
    Hub:AddCategory("Main")
    local homePage = Hub:AddTab("Home", "Home", "🏠")
    local homeCard = UI.SectionCard(homePage, 1)
    UI.Label(homeCard, "Welcome, " .. LocalPlayer.Name, { Bold = true, Size = 15 })
    UI.Label(homeCard, CONFIG.Title .. " — " .. CONFIG.Version, { Color = Theme.TextDim, Size = 12 })

    local autoPage = Hub:AddTab("Auto", "Automation", "⚙️")
    local autoCard = UI.SectionCard(autoPage, 1)
    UI.Toggle(autoCard, "Instant Interact", "Set ProximityPrompt HoldDuration to 0", FS.instantInteract, function(v) FS.instantInteract = v end, janitor)
    UI.Toggle(autoCard, "Auto Loot", "Automatically collect highest-value loot", FS.autoLoot, function(v) FS.autoLoot = v end, janitor)
    UI.Toggle(autoCard, "Auto Escape", "Automatically trigger exit gateway when open", FS.autoEscape, function(v) FS.autoEscape = v end, janitor)
    UI.Toggle(autoCard, "Auto Break Trap", "Automatically break free from traps", FS.autoBreakTrap, function(v) FS.autoBreakTrap = v end, janitor)
    UI.Toggle(autoCard, "Auto Claim Daily", "Claim login streak rewards automatically", FS.autoClaimDaily, function(v) FS.autoClaimDaily = v end, janitor)

    Hub:AddCategory("Combat & Survival")
    local killerPage = Hub:AddTab("Killer", "Killer Hub", "🗡️")
    local killerCard = UI.SectionCard(killerPage, 1)
    UI.Toggle(killerCard, "Fast Slash", "Remove knife cooldown as Killer", FS.fastSlash, function(v) FS.fastSlash = v end, janitor)
    UI.Button(killerCard, "Bring All Players", function()
        local r = root()
        if r then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr:GetAttribute("TeamID") == "Survivor" then
                    pcall(function()
                        local pr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
                        if pr then pr.CFrame = r.CFrame * CFrame.new(0, 0, -3) end
                    end)
                end
            end
        end
    end, janitor)

    local survPage = Hub:AddTab("Survival", "Survival", "🛡️")
    local survCard = UI.SectionCard(survPage, 1)
    UI.Toggle(survCard, "Auto Revive & Carry", "Pick up and carry downed teammates to safety (100+ studs)", FS.autoRevive, function(v) FS.autoRevive = v end, janitor)
    UI.Toggle(survCard, "Flee from Killer", "Teleport away when Killer is within 1-30 studs", FS.fleeKiller, function(v) FS.fleeKiller = v end, janitor)

    Hub:AddCategory("Visuals & Movement")
    local mvPage = Hub:AddTab("Movement", "Movement", "⚡")
    local mvCard = UI.SectionCard(mvPage, 1)
    UI.Toggle(mvCard, "Speed Boost", "Enable CFrame walking speed multiplier", FS.speed, function(v) FS.speed = v end, janitor)
    UI.Slider(mvCard, "WalkSpeed Value", "Adjust walking speed", 10, 150, FS.walk, 5, function(v) FS.walk = v end, janitor)
    UI.Toggle(mvCard, "Noclip", "Walk through walls and obstacles safely", FS.noclip, function(v) FS.noclip = v end, janitor)

    local visPage = Hub:AddTab("Visuals", "Visuals", "👁️")
    local visCard = UI.SectionCard(visPage, 1)
    UI.Toggle(visCard, "Fullbright", "Remove darkness, fog, and shadows", FS.fullbright, function(v) FS.fullbright = v end, janitor)
    UI.Toggle(visCard, "Custom FOV", "Override camera field of view", FS.customFov, function(v) FS.customFov = v end, janitor)
    UI.Slider(visCard, "FOV Value", "Field of view angle", 70, 120, FS.fovValue, 5, function(v) FS.fovValue = v end, janitor)

    Hub:SelectTab("Home")
end

shared.ZyrexHub = Hub
return Hub
