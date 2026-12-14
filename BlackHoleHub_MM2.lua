--// ============================================================
--//  BLACKHOLE HUB  |  MURDER MYSTERY 2  |  v2.0
--//  Один скрипт для PC и Mobile (устройство определяется само)
--//  Меню: RightShift (PC)  |  плавающая чёрная дыра (Mobile)
--// ============================================================

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

repeat task.wait() until Players.LocalPlayer
local LocalPlayer = Players.LocalPlayer

local HUB_NAME, HUB_VERSION = "BlackHole Hub", "v2.1 UI"
local FOLDER = "BlackHoleHub_MM2"
local IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- убираем предыдущий запуск
local genv = (getgenv and getgenv()) or _G
if genv.BlackHoleHub and type(genv.BlackHoleHub.Destroy) == "function" then
    pcall(genv.BlackHoleHub.Destroy)
end
pcall(function()
    local old = CoreGui:FindFirstChild("ArtMM2")
    if old then old:Destroy() end
end)

-- что поддерживает эксплойт
local Cap = {
    Drawing = type(Drawing) == "table" and type(Drawing.new) == "function",
    FileIO = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function",
    Touch = type(firetouchinterest) == "function",
    FpsCap = type(setfpscap) == "function",
    Clipboard = type(setclipboard) == "function",
    HiddenProp = type(sethiddenproperty) == "function",
}

--// ------------------------------------------------------------
--//  STATE
--// ------------------------------------------------------------
local State = {
    -- farm
    AutoFarm = false, FarmSpeed = 60, FarmNoclip = true, FarmStatus = "Idle", Coins = 0,
    AutoGun = false, AutoWin = false, AutoFlingMurderer = false, FlingPower = 100,
    AutoRejoin = true, AntiAFK = true,
    -- player
    WalkSpeed = 16, JumpPower = 50, Noclip = false, InfJump = false,
    Fly = false, FlySpeed = 60, AntiFling = false, ZoomUnlock = false,
    -- esp
    ESP = false, ESPChams = true, ESPNames = true, ESPDistance = true, ESPHealth = false,
    ESPTracers = false, ESPOnlyThreats = false, ESPGun = true,
    -- combat
    AimMurderer = false, AimSheriff = false, AimStrength = 100, Prediction = true,
    AutoShoot = false, Hotkeys = not IsMobile,
    -- graphics
    Preset = "Off", Vignette = false, Bars = false, MotionBlur = false,
    SpeedFov = false, FOV = 70, FPSBoost = false, FullBright = false, NoFog = false,
    -- ui
    Watermark = true, Notifications = true,
}
local MenuKey = Enum.KeyCode.RightShift
local StartTime = os.clock()

--// ------------------------------------------------------------
--//  MAID / LOOPS
--// ------------------------------------------------------------
local Running = true
local Connections = {}
local DestroyHub -- объявляется ниже

local function Bind(signal, fn)
    local c = signal:Connect(fn)
    Connections[#Connections + 1] = c
    return c
end

local function safe(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then warn("[BlackHole] " .. tostring(err)) end
end

local function Fire(cb, ...)
    if cb then task.spawn(safe, cb, ...) end
end

local function Spawn(fn)
    task.spawn(safe, fn)
end

local function Loop(interval, fn)
    task.spawn(function()
        while Running do
            local ok, err = pcall(fn)
            if not ok then warn("[BlackHole] " .. tostring(err)) end
            task.wait(interval)
        end
    end)
end

--// ------------------------------------------------------------
--//  UI HELPERS
--// ------------------------------------------------------------
local WHITE = Color3.new(1, 1, 1)
-- UI-only visual refresh: graphite surfaces, cool neon accents, softer contrast.
local Theme = {
    Bg = Color3.fromRGB(7, 10, 18),
    Panel = Color3.fromRGB(12, 17, 29),
    Element = Color3.fromRGB(19, 27, 43),
    ElementHover = Color3.fromRGB(28, 39, 60),
    Off = Color3.fromRGB(39, 51, 72),
    Stroke = Color3.fromRGB(52, 72, 103),
    Text = Color3.fromRGB(239, 246, 255),
    Sub = Color3.fromRGB(142, 161, 188),
    Accent = Color3.fromRGB(54, 218, 255),
    Accent2 = Color3.fromRGB(133, 100, 255),
    Accent3 = Color3.fromRGB(255, 92, 190),
    Good = Color3.fromRGB(83, 232, 174),
    Bad = Color3.fromRGB(255, 100, 119),
}
local AccentSeq = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.Accent),
    ColorSequenceKeypoint.new(0.52, Theme.Accent2),
    ColorSequenceKeypoint.new(1, Theme.Accent3),
})
local RowH = IsMobile and 46 or 42

local function New(class, props, parent)
    local o = Instance.new(class)
    if props then
        for k, v in pairs(props) do o[k] = v end
    end
    if parent then o.Parent = parent end
    return o
end
local function Round(o, r)
    return New("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o)
end
local function Pad(o, l, t, r, b)
    t = t or l; r = r or l; b = b or t
    return New("UIPadding", {
        PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t),
        PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b),
    }, o)
end
local function Stroke(o, color, thick, transp)
    return New("UIStroke", {
        Color = color or WHITE, Thickness = thick or 1, Transparency = transp or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end
local function Gradient(o, rot, seq)
    return New("UIGradient", {Color = seq or AccentSeq, Rotation = rot or 0}, o)
end
local function Tween(obj, t, props, style, dir)
    local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

-- вращающиеся градиенты (аккреционный диск) + мерцающие звёзды
local Spinners, Stars = {}, {}
local function Spin(g, speed)
    Spinners[#Spinners + 1] = {g, speed or 60}
    return g
end

local function MountGui(gui)
    -- Помещаем интерфейс в PlayerGui, не внедряя его в CoreGui.
    -- Это также обходит часть ошибок локализации внутренних модулей Roblox.
    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    gui.Parent = playerGui
end

local Gui = New("ScreenGui", {
    Name = "BH_" .. HttpService:GenerateGUID(false):sub(1, 8),
    ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true, DisplayOrder = 1000,
})
local Overlay = New("ScreenGui", {
    Name = "BHO_" .. HttpService:GenerateGUID(false):sub(1, 8),
    ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true, DisplayOrder = 900,
})
MountGui(Gui)
MountGui(Overlay)

--// ------------------------------------------------------------
--//  NOTIFICATIONS
--// ------------------------------------------------------------
local NotifHolder = New("Frame", {
    Name = "Notifs", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14),
    Size = UDim2.fromOffset(320, 430), BackgroundTransparency = 1,
}, Gui)
New("UIListLayout", {
    Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder,
}, NotifHolder)

local NotifOrder, ActiveNotifs = 0, {}
local function Notify(title, text, duration)
    if not State.Notifications then return end
    duration = duration or 3
    NotifOrder += 1
    local wrap = New("Frame", {Size = UDim2.fromOffset(306, 66), BackgroundTransparency = 1, LayoutOrder = NotifOrder}, NotifHolder)
    local card = New("Frame", {
        Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(330, 0),
        BackgroundColor3 = Theme.Element, BorderSizePixel = 0, ClipsDescendants = true,
    }, wrap)
    Round(card, 12)
    Stroke(card, Theme.Stroke, 1, 0.22)
    Gradient(card, 0, ColorSequence.new(Theme.ElementHover, Theme.Panel))
    local bar = New("Frame", {Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, card)
    Gradient(bar, 90)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(15, 8), Size = UDim2.new(1, -24, 0, 18),
        Text = string.upper(tostring(title)), Font = Enum.Font.GothamBlack, TextSize = 12,
        TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
    }, card)
    Gradient(card:FindFirstChildOfClass("TextLabel"), 0)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(15, 29), Size = UDim2.new(1, -24, 0, 28),
        Text = tostring(text), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
    }, card)
    local prog = New("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    }, card)
    Gradient(prog, 0)
    Tween(card, 0.4, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Back)
    Tween(prog, duration, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)

    ActiveNotifs[#ActiveNotifs + 1] = wrap
    if #ActiveNotifs > 5 then
        local old = table.remove(ActiveNotifs, 1)
        if old then old:Destroy() end
    end
    task.delay(duration, function()
        if wrap.Parent then
            Tween(card, 0.3, {Position = UDim2.fromOffset(330, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            task.wait(0.32)
            wrap:Destroy()
        end
    end)
end

--// ------------------------------------------------------------
--//  CONFIG (флаги + сохранение)
--// ------------------------------------------------------------
local Flags, Setters = {}, {}

local function SaveConfig(quiet)
    if not Cap.FileIO then
        if not quiet then Notify("Config", "Executor has no file API", 3) end
        return
    end
    local ok, err = pcall(function()
        if makefolder and isfolder and not isfolder(FOLDER) then makefolder(FOLDER) end
        writefile(FOLDER .. "/config.json", HttpService:JSONEncode(Flags))
    end)
    if not quiet then
        Notify("Config", ok and "Saved!" or ("Save failed: " .. tostring(err)), 3)
    end
end

local function LoadConfig(quiet)
    if not Cap.FileIO then
        if not quiet then Notify("Config", "Executor has no file API", 3) end
        return
    end
    local path = FOLDER .. "/config.json"
    if not isfile(path) then
        if not quiet then Notify("Config", "No saved config yet", 3) end
        return
    end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok or type(data) ~= "table" then
        if not quiet then Notify("Config", "Config file is broken", 3) end
        return
    end
    for flag, value in pairs(data) do
        local setter = Setters[flag]
        if setter then pcall(setter, value) end
    end
    if not quiet then Notify("Config", "Loaded!", 3) end
end

--// ------------------------------------------------------------
--//  WINDOW
--// ------------------------------------------------------------
local WIN_W, WIN_H = 720, 500
local TOPBAR_H = 54

local function ComputeBaseScale()
    local camera = workspace.CurrentCamera
    if not camera then return 0.6 end
    local vp = camera.ViewportSize
    local safeX = math.max(vp.X - 20, 240)
    local safeY = math.max(vp.Y - 20, 300)
    local s = math.min(1, safeX / WIN_W, safeY / WIN_H)
    return math.max(s, 0.42)
end
local BaseScale, UIScaleMul = ComputeBaseScale(), 1

local Main = New("Frame", {
    Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(WIN_W, WIN_H), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    ClipsDescendants = true, Visible = false,
}, Gui)
Round(Main, 14)
Gradient(Main, 90, ColorSequence.new(Color3.fromRGB(16, 11, 26), Color3.fromRGB(6, 6, 10)))
Spin(Gradient(Stroke(Main, WHITE, 1.6, 0.05), 0), 45)
local MainScale = New("UIScale", {Scale = BaseScale}, Main)
local function ApplyScale() MainScale.Scale = BaseScale * UIScaleMul end

-- звёзды
local StarLayer = New("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0}, Main)
for i = 1, 34 do
    local s = New("Frame", {
        Position = UDim2.fromScale(math.random(), math.random()), Size = UDim2.fromOffset(2, 2),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, BackgroundTransparency = 0.68,
    }, StarLayer)
    Round(s, 1)
    Stars[#Stars + 1] = {s, math.random() * 6.28, 0.6 + math.random() * 1.6}
end
-- свечение сверху
local TopGlow = New("Frame", {Size = UDim2.new(1, 0, 0, 90), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 0}, Main)
Gradient(TopGlow, 90, AccentSeq).Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(1, 1),
})

-- Верхняя панель, навигация и рабочая область
local TopBar = New("Frame", {
    Name = "TopBar", Size = UDim2.new(1, 0, 0, TOPBAR_H),
    BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 3,
}, Main)
Gradient(TopBar, 0, ColorSequence.new(Color3.fromRGB(18, 28, 48), Color3.fromRGB(10, 15, 26)))
local TopLine = New("Frame", {
    Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
    BackgroundColor3 = WHITE, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4,
}, TopBar)
Gradient(TopLine, 0)

local Logo = New("Frame", {
    Position = UDim2.fromOffset(15, 11), Size = UDim2.fromOffset(32, 32),
    BackgroundColor3 = Theme.Bg, BorderSizePixel = 0, ZIndex = 4,
}, TopBar)
Round(Logo, 11)
Spin(Gradient(Stroke(Logo, Theme.Accent, 1.5, 0.05), 0), 55)
New("TextLabel", {
    BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "BH",
    Font = Enum.Font.GothamBlack, TextSize = 12, TextColor3 = Theme.Accent, ZIndex = 5,
}, Logo)

local TitleLbl = New("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(57, 6), Size = UDim2.fromOffset(240, 23),
    Text = "BLACKHOLE", Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = WHITE,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, TopBar)
Spin(Gradient(TitleLbl, 0), 24)
New("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(58, 29), Size = UDim2.fromOffset(250, 14),
    Text = "MURDER MYSTERY 2  /  " .. HUB_VERSION, Font = Enum.Font.GothamMedium, TextSize = 9,
    TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, TopBar)

local LivePill = New("Frame", {
    AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -360, 0.5, 0),
    Size = UDim2.fromOffset(58, 23), BackgroundColor3 = Theme.Element,
    BorderSizePixel = 0, ZIndex = 4,
}, TopBar)
Round(LivePill, 12)
Stroke(LivePill, Theme.Stroke, 1, 0.35)
local LiveDot = New("Frame", {
    Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(7, 7),
    BackgroundColor3 = Theme.Good, BorderSizePixel = 0, ZIndex = 5,
}, LivePill)
Round(LiveDot, 4)
New("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -23, 1, 0),
    Text = "READY", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Theme.Good,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
}, LivePill)

local function TopButton(text, xOff, color)
    local b = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0), Size = UDim2.fromOffset(31, 31),
        BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.12, AutoButtonColor = false,
        Text = text, Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = color, ZIndex = 5,
    }, TopBar)
    Round(b, 10)
    Stroke(b, Theme.Stroke, 1, 0.55)
    b.MouseEnter:Connect(function() Tween(b, 0.15, {BackgroundColor3 = Theme.ElementHover, BackgroundTransparency = 0}) end)
    b.MouseLeave:Connect(function() Tween(b, 0.15, {BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.12}) end)
    return b
end
local CloseBtn = TopButton("✕", -12, Theme.Bad)
local MinBtn = TopButton("—", -50, Theme.Sub)
local StatsLbl = New("TextLabel", {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -91, 0.5, 0), Size = UDim2.fromOffset(170, 20),
    BackgroundTransparency = 1, Text = "-- FPS  /  -- ms", Font = Enum.Font.GothamBold, TextSize = 10,
    TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4,
}, TopBar)

-- Sidebar
local Sidebar = New("ScrollingFrame", {
    Position = UDim2.fromOffset(12, 66), Size = UDim2.new(0, 154, 1, -78),
    BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.08, BorderSizePixel = 0,
    ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.Accent2, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 2,
}, Main)
Round(Sidebar, 14)
Stroke(Sidebar, Theme.Stroke, 1, 0.35)
Pad(Sidebar, 7, 8, 7, 8)
New("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, Sidebar)

local SideBrand = New("Frame", {
    Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = Theme.Element,
    BackgroundTransparency = 0.1, BorderSizePixel = 0, LayoutOrder = -10, ZIndex = 3,
}, Sidebar)
Round(SideBrand, 10)
Stroke(SideBrand, Theme.Stroke, 1, 0.5)
New("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -18, 0, 16),
    Text = "CONTROL CENTER", Font = Enum.Font.GothamBlack, TextSize = 10,
    TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, SideBrand)
New("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 23), Size = UDim2.new(1, -18, 0, 14),
    Text = "UI EDITION  /  2026", Font = Enum.Font.GothamMedium, TextSize = 8,
    TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
}, SideBrand)

local SideFooter = New("TextLabel", {
    Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 100,
    Text = "BLACKHOLE  •  MM2", Font = Enum.Font.GothamMedium, TextSize = 8,
    TextColor3 = Theme.Sub, ZIndex = 3,
}, Sidebar)

-- Main content surface
local Content = New("Frame", {
    Position = UDim2.fromOffset(178, 66), Size = UDim2.new(1, -190, 1, -78),
    BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.08,
    BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2,
}, Main)
Round(Content, 14)
Stroke(Content, Theme.Stroke, 1, 0.35)
Gradient(Content, 90, ColorSequence.new(Color3.fromRGB(14, 21, 36), Color3.fromRGB(10, 15, 26)))

-- вкладки
local Tabs, ActiveTab = {}, nil
local TabH = IsMobile and 42 or 40

local function SelectTab(tab)
    if ActiveTab == tab then return end
    for _, t in ipairs(Tabs) do
        local on = (t == tab)
        t.Page.Visible = on
        Tween(t.Btn, 0.18, {
            BackgroundColor3 = on and Theme.ElementHover or Theme.Element,
            BackgroundTransparency = on and 0.04 or 1,
        })
        Tween(t.Lbl, 0.18, {TextColor3 = on and Theme.Text or Theme.Sub})
        Tween(t.Ind, 0.22, {Size = UDim2.fromOffset(3, on and 21 or 0)})
        Tween(t.Icon, 0.18, {TextColor3 = on and Theme.Accent or Theme.Sub})
    end
    ActiveTab = tab
    tab.Page.Position = UDim2.fromOffset(0, 8)
    Tween(tab.Page, 0.25, {Position = UDim2.fromOffset(0, 0)})
end

local function AddTab(name, icon)
    local btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, TabH), BackgroundColor3 = Theme.Element,
        BackgroundTransparency = 1, AutoButtonColor = false, Text = "",
        BorderSizePixel = 0, LayoutOrder = #Tabs + 1, ZIndex = 3,
    }, Sidebar)
    Round(btn, 10)
    local ind = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(3, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4,
    }, btn)
    Round(ind, 2)
    Gradient(ind, 90)
    local iconLbl = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(24, TabH),
        Text = icon, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Theme.Sub, ZIndex = 4,
    }, btn)
    local lbl = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(39, 0), Size = UDim2.new(1, -45, 1, 0),
        Text = name, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Sub,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, btn)
    local page = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
        ScrollBarImageTransparency = 0.18, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
    }, Content)
    Pad(page, 12, 12, 12, 14)
    local pageHead = New("Frame", {
        Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, LayoutOrder = -100, ZIndex = 3,
    }, page)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -4, 0, 22),
        Text = string.upper(name), Font = Enum.Font.GothamBlack, TextSize = 15,
        TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, pageHead)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 22), Size = UDim2.new(1, -4, 0, 13),
        Text = "BLACKHOLE  /  " .. string.upper(name) .. " PANEL", Font = Enum.Font.GothamMedium, TextSize = 8,
        TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, pageHead)
    New("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    local tab = {Btn = btn, Ind = ind, Lbl = lbl, Icon = iconLbl, Page = page}
    Tabs[#Tabs + 1] = tab
    btn.MouseButton1Click:Connect(function() SelectTab(tab) end)
    btn.MouseEnter:Connect(function()
        if ActiveTab ~= tab then Tween(btn, 0.14, {BackgroundTransparency = 0.55}) end
    end)
    btn.MouseLeave:Connect(function()
        if ActiveTab ~= tab then Tween(btn, 0.14, {BackgroundTransparency = 1}) end
    end)
    return page
end

-- открытие / сворачивание / drag
local UIOpen, Minimized = true, false

local function SetUIOpen(v)
    UIOpen = v
    local target = BaseScale * UIScaleMul
    if v then
        Main.Visible = true
        MainScale.Scale = target * 0.9
        Tween(MainScale, 0.35, {Scale = target}, Enum.EasingStyle.Back)
    else
        Tween(MainScale, 0.2, {Scale = target * 0.9}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.2, function()
            if not UIOpen then Main.Visible = false end
        end)
    end
end
local function ToggleUI() SetUIOpen(not UIOpen) end

local function SetMinimized(v)
    Minimized = v
    local shift = (WIN_H - TOPBAR_H) / 2 * MainScale.Scale
    local p = Main.Position
    Tween(Main, 0.35, {
        Size = UDim2.fromOffset(WIN_W, v and TOPBAR_H or WIN_H),
        Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + (v and -shift or shift)),
    })
end
MinBtn.MouseButton1Click:Connect(function() SetMinimized(not Minimized) end)
CloseBtn.MouseButton1Click:Connect(function()
    if DestroyHub then DestroyHub() end
end)

do
    local dragging, dragStart, startPos = false, nil, nil
    TopBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, Main.Position
        end
    end)
    Bind(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    Bind(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

Bind(UserInputService.InputBegan, function(input, gp)
    if not gp and input.KeyCode == MenuKey then ToggleUI() end
end)
Bind(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
    BaseScale = ComputeBaseScale()
    ApplyScale()
end)

-- плавающая кнопка для телефона
if UserInputService.TouchEnabled then
    local fb = New("TextButton", {
        Name = "Float", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 38, 0.42, 0),
        Size = UDim2.fromOffset(54, 54), BackgroundColor3 = Theme.Bg, Text = "BH", AutoButtonColor = false,
        Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = Theme.Accent,
    }, Gui)
    Round(fb, 27)
    Stroke(fb, Theme.Stroke, 1, 0.2)
    Spin(Gradient(Stroke(fb, Theme.Accent, 2.5, 0), 0), 110)
    local fdrag, fstart, fpos, fmoved = false, nil, nil, false
    fb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            fdrag, fstart, fpos, fmoved = true, input.Position, fb.Position, false
        end
    end)
    Bind(UserInputService.InputChanged, function(input)
        if fdrag and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = input.Position - fstart
            if d.Magnitude > 8 then fmoved = true end
            if fmoved then
                fb.Position = UDim2.new(fpos.X.Scale, fpos.X.Offset + d.X, fpos.Y.Scale, fpos.Y.Offset + d.Y)
            end
        end
    end)
    Bind(UserInputService.InputEnded, function(input)
        if fdrag and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
            fdrag = false
            if not fmoved then ToggleUI() end
        end
    end)
end

-- анимации (звёзды + вращение градиентов)
do
    local lastStar = 0
    Bind(RunService.RenderStepped, function()
        local t = os.clock()
        for _, s in ipairs(Spinners) do
            if s[1].Parent then s[1].Rotation = (t * s[2]) % 360 end
        end
        if t - lastStar > 0.05 and Main.Visible and not Minimized then
            lastStar = t
            for _, s in ipairs(Stars) do
                s[1].BackgroundTransparency = 0.55 + 0.4 * math.sin(t * s[3] + s[2])
            end
        end
    end)
end

--// ------------------------------------------------------------
--//  UI COMPONENTS
--// ------------------------------------------------------------
local Lib = {}

local function Row(page, h)
    local f = New("Frame", {
        Size = UDim2.new(1, 0, 0, h or RowH), BackgroundColor3 = Theme.Element,
        BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 3,
    }, page)
    Round(f, 11)
    Stroke(f, Theme.Stroke, 1, 0.46)
    return f
end

local function RowLabel(parent, text, w)
    return New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(13, 0),
        Size = UDim2.new(w or 1, -22, 0, RowH), Text = text,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
    }, parent)
end

function Lib.Section(page, text)
    local f = New("Frame", {Size = UDim2.new(1, 0, 0, 27), BackgroundTransparency = 1, ZIndex = 3}, page)
    local l = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 0, 18),
        Text = string.upper(text), Font = Enum.Font.GothamBlack, TextSize = 10,
        TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, f)
    local line = New("Frame", {
        Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = Theme.Stroke, BackgroundTransparency = 0.16, BorderSizePixel = 0, ZIndex = 4,
    }, f)
    Gradient(line, 0)
    return f
end

function Lib.Label(page, text, color)
    local f = New("Frame", {
        Size = UDim2.new(1, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 3,
    }, page)
    Round(f, 9)
    local l = New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(11, 7),
        Size = UDim2.new(1, -22, 0, 20), AutomaticSize = Enum.AutomaticSize.Y,
        Text = text, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = color or Theme.Sub,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4,
    }, f)
    return {Frame = f, SetText = function(t) l.Text = t end, Label = l}
end

function Lib.Button(page, o)
    local b = New("TextButton", {
        Size = UDim2.new(1, 0, 0, RowH), BackgroundColor3 = Theme.Element,
        BackgroundTransparency = 0.04, AutoButtonColor = false, Text = "",
        BorderSizePixel = 0, ZIndex = 3,
    }, page)
    Round(b, 11)
    local outline = Stroke(b, Theme.Stroke, 1, 0.42)
    local accent = New("Frame", {
        Position = UDim2.fromOffset(0, 9), Size = UDim2.new(0, 3, 1, -18),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 4,
    }, b)
    Round(accent, 2)
    Gradient(accent, 90)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -48, 1, 0), Text = o.Name,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = o.Color or Theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
    }, b)
    local arrow = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(18, 22), BackgroundTransparency = 1,
        Text = "›", Font = Enum.Font.GothamBold, TextSize = 20, TextColor3 = Theme.Sub, ZIndex = 4,
    }, b)
    b.MouseEnter:Connect(function()
        Tween(b, 0.15, {BackgroundColor3 = Theme.ElementHover})
        Tween(outline, 0.15, {Transparency = 0.1})
        Tween(arrow, 0.15, {TextColor3 = Theme.Accent, Position = UDim2.new(1, -9, 0.5, 0)})
    end)
    b.MouseLeave:Connect(function()
        Tween(b, 0.15, {BackgroundColor3 = Theme.Element})
        Tween(outline, 0.15, {Transparency = 0.42})
        Tween(arrow, 0.15, {TextColor3 = Theme.Sub, Position = UDim2.new(1, -12, 0.5, 0)})
    end)
    b.MouseButton1Click:Connect(function()
        Tween(b, 0.12, {BackgroundColor3 = Theme.ElementHover})
        Fire(o.Callback)
    end)
    return b
end

function Lib.Toggle(page, o)
    local value = o.Default or false
    local f = Row(page, o.Desc and (RowH + 14) or RowH)
    local lbl = RowLabel(f, o.Name, 1)
    lbl.Size = UDim2.new(1, -82, 0, RowH)
    if o.Desc then
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(13, RowH - 7),
            Size = UDim2.new(1, -84, 0, 14), Text = o.Desc,
            Font = Enum.Font.Gotham, TextSize = 9, TextColor3 = Theme.Sub,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
        }, f)
    end
    local sw = New("Frame", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, (RowH - 22) / 2),
        Size = UDim2.fromOffset(44, 22), BackgroundColor3 = Theme.Off, BorderSizePixel = 0, ZIndex = 4,
    }, f)
    Round(sw, 11)
    local fill = New("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5,
    }, sw)
    Round(fill, 11)
    Gradient(fill, 0)
    local knob = New("Frame", {
        AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(16, 16), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 6,
    }, sw)
    Round(knob, 8)
    Stroke(knob, Theme.Panel, 1, 0.45)
    local hit = New("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 7,
    }, f)

    local function render()
        Tween(fill, 0.18, {BackgroundTransparency = value and 0 or 1})
        Tween(knob, 0.18, {Position = value and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)})
    end
    local function set(v, silent)
        value = v and true or false
        render()
        if o.Flag and not o.NoSave then Flags[o.Flag] = value end
        if not silent then Fire(o.Callback, value) end
    end
    hit.MouseEnter:Connect(function() Tween(f, 0.14, {BackgroundColor3 = Theme.ElementHover}) end)
    hit.MouseLeave:Connect(function() Tween(f, 0.14, {BackgroundColor3 = Theme.Element}) end)
    hit.MouseButton1Click:Connect(function()
        set(not value)
        Notify(o.Name, value and "Enabled" or "Disabled", 1.6)
    end)
    render()
    if value then Fire(o.Callback, value) end
    if o.Flag and not o.NoSave then Setters[o.Flag] = function(v) set(v) end end
    return {Set = set, Get = function() return value end, Frame = f}
end

function Lib.Slider(page, o)
    local min, max, step = o.Min, o.Max, o.Step or 1
    local value = math.clamp(o.Default or min, min, max)
    local f = Row(page, 64)
    RowLabel(f, o.Name, 0.6).Size = UDim2.new(0.6, -12, 0, 31)
    local valLbl = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0),
        Size = UDim2.new(0.4, -12, 0, 31), BackgroundTransparency = 1,
        Text = "", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.Accent,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4,
    }, f)
    local bar = New("Frame", {
        Position = UDim2.new(0, 13, 0, 43), Size = UDim2.new(1, -26, 0, 5),
        BackgroundColor3 = Theme.Off, BorderSizePixel = 0, ZIndex = 4,
    }, f)
    Round(bar, 3)
    local fill = New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5}, bar)
    Round(fill, 3)
    Gradient(fill, 0)
    local knob = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 6,
    }, bar)
    Round(knob, 7)
    Stroke(knob, Theme.Accent2, 2, 0)
    local hit = New("TextButton", {
        Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1, Text = "", ZIndex = 7,
    }, f)

    local function fmt(v)
        if step < 1 then return string.format("%.2f", v) end
        return tostring(v)
    end
    local function render()
        local a = (value - min) / math.max(max - min, 0.0001)
        fill.Size = UDim2.fromScale(a, 1)
        knob.Position = UDim2.fromScale(a, 0.5)
        valLbl.Text = fmt(value) .. (o.Suffix or "")
    end
    local function set(v, silent)
        v = math.clamp(v, min, max)
        v = math.floor((v - min) / step + 0.5) * step + min
        v = tonumber(string.format("%.4f", v))
        value = v
        render()
        if o.Flag and not o.NoSave then Flags[o.Flag] = value end
        if not silent then Fire(o.Callback, value) end
    end
    local dragging = false
    local function fromInput(input)
        local a = math.clamp((input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        set(min + (max - min) * a)
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            page.ScrollingEnabled = false
            fromInput(input)
        end
    end)
    Bind(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            fromInput(input)
        end
    end)
    Bind(UserInputService.InputEnded, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            page.ScrollingEnabled = true
        end
    end)
    render()
    if o.Flag and not o.NoSave then Setters[o.Flag] = function(v) set(tonumber(v) or value) end end
    return {Set = set, Get = function() return value end}
end

function Lib.Dropdown(page, o)
    local options = o.Options or {}
    local value = o.Default or options[1]
    local f = Row(page, RowH)
    f.ClipsDescendants = true
    RowLabel(f, o.Name, 0.5).Size = UDim2.new(0.5, -12, 0, RowH)
    local cur = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -31, 0, 0),
        Size = UDim2.new(0.5, -32, 0, RowH), BackgroundTransparency = 1,
        Text = tostring(value or ""), Font = Enum.Font.GothamBold, TextSize = 11,
        TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
    }, f)
    local arrow = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0),
        Size = UDim2.fromOffset(16, RowH), BackgroundTransparency = 1,
        Text = "⌄", Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Theme.Sub, ZIndex = 4,
    }, f)
    local head = New("TextButton", {Size = UDim2.new(1, 0, 0, RowH), BackgroundTransparency = 1, Text = "", ZIndex = 7}, f)
    local holder = New("ScrollingFrame", {
        Position = UDim2.fromOffset(7, RowH), Size = UDim2.new(1, -14, 0, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 5,
    }, f)
    New("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, holder)
    local open, items = false, {}

    local function listHeight() return math.min(#options, 5) * 32 end
    local function setOpen(v)
        open = v
        local lh = listHeight()
        Tween(f, 0.22, {Size = UDim2.new(1, 0, 0, v and (RowH + lh + 9) or RowH)})
        Tween(holder, 0.22, {Size = UDim2.new(1, -14, 0, v and lh or 0)})
        Tween(arrow, 0.22, {Rotation = v and 180 or 0})
    end
    local function paint()
        for name, b in pairs(items) do
            b.TextColor3 = (name == value) and Theme.Accent or Theme.Text
            b.BackgroundColor3 = (name == value) and Theme.ElementHover or Theme.Element
        end
    end
    local function set(v, silent)
        value = v
        cur.Text = tostring(v)
        if o.Flag and not o.NoSave then Flags[o.Flag] = v end
        paint()
        if not silent then Fire(o.Callback, v) end
    end
    local function build()
        for _, b in pairs(items) do b:Destroy() end
        items = {}
        for i, name in ipairs(options) do
            local b = New("TextButton", {
                Size = UDim2.new(1, 0, 0, 29), BackgroundColor3 = Theme.Element,
                AutoButtonColor = false, Text = tostring(name), Font = Enum.Font.GothamMedium,
                TextSize = 11, TextColor3 = Theme.Text, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 6,
            }, holder)
            Round(b, 8)
            b.MouseEnter:Connect(function() Tween(b, 0.12, {BackgroundColor3 = Theme.ElementHover}) end)
            b.MouseButton1Click:Connect(function()
                set(name)
                setOpen(false)
            end)
            items[name] = b
        end
        paint()
    end
    build()
    head.MouseButton1Click:Connect(function() setOpen(not open) end)
    if o.Flag and not o.NoSave then Setters[o.Flag] = function(v) set(v) end end
    return {
        Set = set, Get = function() return value end,
        SetOptions = function(list)
            options = list
            build()
            if open then setOpen(true) end
        end,
    }
end

function Lib.Keybind(page, o)
    local key = o.Default or Enum.KeyCode.RightShift
    local f = Row(page, RowH)
    RowLabel(f, o.Name, 0.6)
    local b = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(102, 27), BackgroundColor3 = Theme.Off,
        Text = key.Name, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Text,
        AutoButtonColor = false, ZIndex = 5,
    }, f)
    Round(b, 8)
    Stroke(b, Theme.Stroke, 1, 0.35)
    local listening = false
    b.MouseButton1Click:Connect(function()
        listening = true
        b.Text = "PRESS KEY..."
        b.TextColor3 = Theme.Accent
    end)
    local function apply(k, silent)
        key = k
        b.Text = k.Name
        b.TextColor3 = Theme.Text
        if o.Flag then Flags[o.Flag] = k.Name end
        if not silent then Fire(o.Callback, k) end
    end
    Bind(UserInputService.InputBegan, function(input)
        if listening and input.UserInputType == Enum.UserInputType.Keyboard then
            listening = false
            apply(input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode or key)
        end
    end)
    if o.Flag then
        Setters[o.Flag] = function(v)
            local ok, k = pcall(function() return Enum.KeyCode[v] end)
            if ok and k then apply(k) end
        end
    end
    return {Get = function() return key end}
end

-- список игроков (single / multi)
function Lib.PlayerList(page, o)
    local f = Row(page, o.Height or 170)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 22),
        Text = o.Name, Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Sub,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, f)
    local scroll = New("ScrollingFrame", {
        Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 1, -36), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 4,
    }, f)
    New("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
    local selected, rows = {}, {}
    local obj = {}

    local function paint(plr)
        local r = rows[plr]
        if not r then return end
        local on = selected[plr] == true
        Tween(r.btn, 0.15, {BackgroundColor3 = on and Color3.fromRGB(70, 30, 70) or Theme.ElementHover})
        r.check.Visible = on
        r.stroke.Transparency = on and 0.1 or 1
    end
    function obj.Get()
        local list = {}
        for plr in pairs(selected) do
            if plr.Parent == Players then list[#list + 1] = plr end
        end
        return list
    end
    function obj.GetFirst() return obj.Get()[1] end
    local function changed() if o.OnChange then Fire(o.OnChange, obj.Get()) end end
    local function rebuild(exclude)
        for _, r in pairs(rows) do r.btn:Destroy() end
        rows = {}
        for plr in pairs(selected) do
            if plr == exclude or plr.Parent ~= Players then selected[plr] = nil end
        end
        local i = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr ~= exclude then
                i += 1
                local btn = New("TextButton", {
                    Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Theme.ElementHover, AutoButtonColor = false,
                    Text = "", BorderSizePixel = 0, LayoutOrder = i, ZIndex = 5,
                }, scroll)
                Round(btn, 9)
                local st = Stroke(btn, Theme.Accent, 1.2, 1)
                New("TextLabel", {
                    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -40, 1, 0),
                    Text = plr.DisplayName .. "  (@" .. plr.Name .. ")", Font = Enum.Font.GothamMedium, TextSize = 12,
                    TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
                }, btn)
                local check = New("TextLabel", {
                    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 0), Size = UDim2.fromOffset(18, 30),
                    BackgroundTransparency = 1, Text = "✓", Font = Enum.Font.GothamBlack, TextSize = 14,
                    TextColor3 = Theme.Good, Visible = false, ZIndex = 6,
                }, btn)
                rows[plr] = {btn = btn, check = check, stroke = st}
                btn.MouseButton1Click:Connect(function()
                    if o.Multi then
                        selected[plr] = (not selected[plr]) or nil
                    else
                        local was = selected[plr]
                        for p in pairs(selected) do selected[p] = nil; paint(p) end
                        if not was then selected[plr] = true end
                    end
                    paint(plr)
                    changed()
                end)
                paint(plr)
            end
        end
        changed()
    end
    function obj.SelectAll()
        for plr in pairs(rows) do selected[plr] = true; paint(plr) end
        changed()
    end
    function obj.Clear()
        for plr in pairs(rows) do selected[plr] = nil; paint(plr) end
        changed()
    end
    Bind(Players.PlayerAdded, function() task.defer(rebuild) end)
    Bind(Players.PlayerRemoving, function(plr) rebuild(plr) end)
    rebuild()
    return obj
end

--// ------------------------------------------------------------
--//  CORE HELPERS
--// ------------------------------------------------------------
local function Cam() return workspace.CurrentCamera end

local function GetChar()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root then return char, root, hum end
end

local function IsAlive(plr)
    local char = plr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
end

local PingMs, FPS = 0, 60
local function ReadPing()
    local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    if ok and v then PingMs = math.floor(v) end
end
Bind(RunService.RenderStepped, function(dt)
    FPS = FPS + ((1 / math.max(dt, 0.001)) - FPS) * 0.08
end)

local function FindTool(name)
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    return (char and char:FindFirstChild(name)) or (bp and bp:FindFirstChild(name))
end
local function Equip(tool)
    local char, _, hum = GetChar()
    if tool and hum and tool.Parent ~= char then pcall(function() hum:EquipTool(tool) end) end
end

--// ------------------------------------------------------------
--//  ROLES
--// ------------------------------------------------------------
local RoleColors = {
    Murderer = Color3.fromRGB(255, 60, 70),
    Sheriff = Color3.fromRGB(60, 150, 255),
    Innocent = Color3.fromRGB(70, 255, 130),
}
local RoleCache, RoleData, RoleRemote, RoleInFlight = {}, nil, nil, false

Spawn(function()
    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteFunction") and v.Name == "GetPlayerData" then RoleRemote = v break end
    end
end)

local function ToolRole(plr)
    local bp = plr:FindFirstChildOfClass("Backpack")
    local ch = plr.Character
    if (bp and bp:FindFirstChild("Knife")) or (ch and ch:FindFirstChild("Knife")) then return "Murderer" end
    if (bp and bp:FindFirstChild("Gun")) or (ch and ch:FindFirstChild("Gun")) then return "Sheriff" end
    return nil
end

local function PollRoleData()
    if not RoleRemote or RoleInFlight then return end
    RoleInFlight = true
    task.spawn(function()
        local ok, res = pcall(function() return RoleRemote:InvokeServer() end)
        if ok and type(res) == "table" then RoleData = res end
        RoleInFlight = false
    end)
end

local function RefreshRoles()
    PollRoleData()
    for _, plr in ipairs(Players:GetPlayers()) do
        local role = ToolRole(plr)
        if not role and RoleData then
            local d = RoleData[plr.Name]
            if type(d) == "table" and type(d.Role) == "string" then
                if d.Role == "Murderer" then role = "Murderer"
                elseif d.Role == "Sheriff" or d.Role == "Hero" then role = "Sheriff" end
            end
        end
        RoleCache[plr] = role or "Innocent"
    end
end

local function GetRolePlayer(role)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and RoleCache[plr] == role and IsAlive(plr) then return plr end
    end
end

--// ------------------------------------------------------------
--//  TRACKING (монеты / выпавший ган)
--// ------------------------------------------------------------
local CoinSet, GunDrops, Visited = {}, {}, {}

local function Track(inst)
    local n = inst.Name
    if n == "GunDrop" then
        GunDrops[inst] = true
    elseif inst:IsA("BasePart") and (n == "Coin_Server" or n == "Coin" or (inst.Parent and inst.Parent.Name == "CoinContainer")) then
        CoinSet[inst] = true
    end
end
Spawn(function()
    for i, d in ipairs(workspace:GetDescendants()) do
        Track(d)
        if i % 4000 == 0 then task.wait() end
    end
end)
Bind(workspace.DescendantAdded, Track)
Bind(workspace.DescendantRemoving, function(inst)
    CoinSet[inst] = nil
    GunDrops[inst] = nil
end)

local function PartPos(inst)
    if inst:IsA("BasePart") then return inst.Position end
    if inst:IsA("Model") then return inst:GetPivot().Position end
end

local function NearestCoin(pos)
    local best, bd = nil, math.huge
    local now = os.clock()
    for coin in pairs(CoinSet) do
        if coin.Parent and coin.Transparency < 0.9 then
            local v = Visited[coin]
            if not v or now - v > 4 then
                local d = (coin.Position - pos).Magnitude
                if d < bd then best, bd = coin, d end
            end
        else
            CoinSet[coin] = nil
        end
    end
    return best, bd
end

local function CoinsLeft()
    for coin in pairs(CoinSet) do
        if coin.Parent and coin.Transparency < 0.9 then return true end
    end
    return false
end

local function FirstGunDrop()
    for d in pairs(GunDrops) do
        if d.Parent then return d end
        GunDrops[d] = nil
    end
end

--// ------------------------------------------------------------
--//  TELEPORTS
--// ------------------------------------------------------------
local function GetMap()
    for _, m in ipairs(workspace:GetChildren()) do
        if m:IsA("Model") and m.Name ~= "Lobby" and (m:FindFirstChild("CoinContainer") or m:FindFirstChild("Spawns")) then
            return m
        end
    end
end

local function RandomPart(folder)
    if not folder then return nil end
    local list = {}
    for _, c in ipairs(folder:GetChildren()) do
        if c:IsA("BasePart") then list[#list + 1] = c end
    end
    if #list > 0 then return list[math.random(#list)] end
end

local function TeleportToMap()
    local char = LocalPlayer.Character
    if not char then return end
    local map = GetMap()
    if not map then Notify("Teleport", "Map not loaded (wait for round)", 2) return end
    local p = RandomPart(map:FindFirstChild("Spawns"))
    if p then char:PivotTo(p.CFrame + Vector3.new(0, 3, 0)) else char:PivotTo(map:GetPivot() + Vector3.new(0, 6, 0)) end
end

local function TeleportToLobby()
    local char = LocalPlayer.Character
    if not char then return end
    local lobby = workspace:FindFirstChild("Lobby")
    local p = RandomPart(lobby and lobby:FindFirstChild("Spawns"))
    if p then char:PivotTo(p.CFrame + Vector3.new(0, 3, 0)) else char:PivotTo(CFrame.new(-108.5, 145, 0.6)) end
end

local Platform, PlatformReturn
local function ToggleSafePlatform()
    local char, root = GetChar()
    if not root then return end
    if Platform and Platform.Parent then
        if PlatformReturn then char:PivotTo(PlatformReturn) end
        Platform:Destroy()
        Platform = nil
    else
        PlatformReturn = root.CFrame
        local pos = Vector3.new(math.random(-400, 400), 3000, math.random(-400, 400))
        Platform = New("Part", {
            Name = "BH_Platform", Anchored = true, Size = Vector3.new(70, 2, 70), Position = pos,
            Material = Enum.Material.Neon, Color = Theme.Accent3, Transparency = 0.45, Parent = workspace,
        })
        char:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 0)))
        Notify("Safe Platform", "Press the button again to return", 3)
    end
end

--// ------------------------------------------------------------
--//  MOVEMENT: Fly / Noclip / Speed / Jump
--// ------------------------------------------------------------
local FlyConn, FlyBV, FlyBG

local function StopFly()
    if FlyConn then FlyConn:Disconnect() FlyConn = nil end
    if FlyBV then FlyBV:Destroy() FlyBV = nil end
    if FlyBG then FlyBG:Destroy() FlyBG = nil end
    local _, _, hum = GetChar()
    if hum then hum.PlatformStand = false end
end

local function StartFly()
    StopFly()
    local _, root, hum = GetChar()
    if not root then return end
    FlyBV = New("BodyVelocity", {MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero}, root)
    FlyBG = New("BodyGyro", {MaxTorque = Vector3.new(1e9, 1e9, 1e9), P = 9e4, CFrame = root.CFrame}, root)
    hum.PlatformStand = true
    FlyConn = Bind(RunService.RenderStepped, function()
        local _, r, h = GetChar()
        if not r or not FlyBV or FlyBV.Parent ~= r then return end
        local cam = Cam()
        local look = cam.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        local move = h.MoveDirection
        local vel = Vector3.zero
        if move.Magnitude > 0 and flat.Magnitude > 0 then
            local fwd = move:Dot(flat.Unit)
            vel = move * State.FlySpeed + Vector3.new(0, look.Y * fwd * State.FlySpeed, 0)
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then vel += Vector3.new(0, State.FlySpeed, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
            vel -= Vector3.new(0, State.FlySpeed, 0)
        end
        FlyBV.Velocity = vel
        if flat.Magnitude > 0 then FlyBG.CFrame = CFrame.new(r.Position, r.Position + flat) end
    end)
end

Bind(LocalPlayer.CharacterAdded, function()
    task.wait(0.6)
    if State.Fly then StartFly() end
end)

-- Infinite jump
Bind(UserInputService.JumpRequest, function()
    if State.InfJump then
        local _, _, hum = GetChar()
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

-- Noclip + Anti-Fling (каждый physics-шаг)
local FlingBusy, FlingActive = false, false
Bind(RunService.Stepped, function()
    local char = LocalPlayer.Character
    if char and (State.Noclip or State.Fly or (State.AutoFarm and State.FarmNoclip) or FlingBusy) then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
        end
    end
    if State.AntiFling and not FlingBusy then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                for _, p in ipairs(plr.Character:GetDescendants()) do
                    if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
                end
            end
        end
        local _, root = GetChar()
        if root and root.AssemblyLinearVelocity.Magnitude > 450 then
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end
    end
end)

-- WalkSpeed / JumpPower (перебивают сброс от игры)
Loop(0.1, function()
    local _, _, hum = GetChar()
    if not hum then return end
    if State.WalkSpeed ~= 16 and hum.WalkSpeed ~= State.WalkSpeed then hum.WalkSpeed = State.WalkSpeed end
    if State.JumpPower ~= 50 then
        if hum.UseJumpPower then
            if hum.JumpPower ~= State.JumpPower then hum.JumpPower = State.JumpPower end
        else
            local h = (State.JumpPower ^ 2) / (2 * workspace.Gravity)
            if math.abs(hum.JumpHeight - h) > 0.05 then hum.JumpHeight = h end
        end
    end
end)

--// ------------------------------------------------------------
--//  FLING
--// ------------------------------------------------------------
local FPDH = workspace.FallenPartsDestroyHeight
local OldPos = nil

local function FlingOne(target, duration)
    local char, root, hum = GetChar()
    if not root then return false end
    local tChar = target.Character
    local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
    if not tHum or tHum.Health <= 0 or tHum.Sit then return false end
    local tHead = tChar:FindFirstChild("Head")
    local part = tHum.RootPart or tChar:FindFirstChild("HumanoidRootPart") or tHead
    if not part then return false end

    local cam = Cam()
    local reenable = {}
    for _, p in ipairs(tChar:GetDescendants()) do
        if p:IsA("BasePart") and not p.CanCollide then
            p.CanCollide = true
            reenable[#reenable + 1] = p
        end
    end
    cam.CameraSubject = tHead or tHum
    workspace.FallenPartsDestroyHeight = 0 / 0
    local bv = New("BodyVelocity", {MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.new(9e8, 9e8, 9e8)}, root)
    pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)

    local power = State.FlingPower / 100
    local offsets = {Vector3.new(0, 1.5, 0), Vector3.new(0, -1.5, 0), Vector3.new(2.25, 1.5, -2.25), Vector3.new(-2.25, -1.5, 2.25)}
    local t0, i = os.clock(), 0
    local ok, err = pcall(function()
        while FlingActive and Running and os.clock() - t0 < duration do
            if not part.Parent or tHum.Health <= 0 then break end
            i = i % #offsets + 1
            local lead = tHum.MoveDirection * (part.AssemblyLinearVelocity.Magnitude / 1.25)
            root.CFrame = CFrame.new(part.Position) * CFrame.new(offsets[i] + lead) * CFrame.Angles(math.rad(90 * (i % 2)), 0, 0)
            root.AssemblyLinearVelocity = Vector3.new(9e7, 9e8, 9e7) * power
            root.AssemblyAngularVelocity = Vector3.new(9e8, 9e8, 9e8) * power
            task.wait()
        end
    end)
    if not ok then warn("[BlackHole] fling: " .. tostring(err)) end

    bv:Destroy()
    pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end)
    cam.CameraSubject = hum
    workspace.FallenPartsDestroyHeight = FPDH
    for _, p in ipairs(reenable) do
        if p.Parent then p.CanCollide = false end
    end
    -- возвращаемся на место
    if OldPos then
        local r0 = os.clock()
        repeat
            root.CFrame = OldPos * CFrame.new(0, 0.5, 0)
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            for _, p in ipairs(char:GetChildren()) do
                if p:IsA("BasePart") then
                    p.AssemblyLinearVelocity = Vector3.zero
                    p.AssemblyAngularVelocity = Vector3.zero
                end
            end
            task.wait()
        until (root.Position - OldPos.Position).Magnitude < 25 or os.clock() - r0 > 2
    end
    return true
end

local function RunFling(getTargets, loopMode)
    if FlingBusy then Notify("Fling", "Already running", 2) return end
    local _, root = GetChar()
    if not root then return end
    FlingBusy, FlingActive = true, true
    OldPos = root.CFrame
    Spawn(function()
        local ok, err = pcall(function()
            repeat
                local list = getTargets()
                if #list == 0 then Notify("Fling", "No targets", 2) break end
                for _, plr in ipairs(list) do
                    if not FlingActive then break end
                    FlingOne(plr, 2.2)
                    task.wait(0.1)
                end
                task.wait(0.3)
            until not loopMode or not FlingActive
        end)
        if not ok then warn("[BlackHole] " .. tostring(err)) end
        FlingActive, FlingBusy = false, false
    end)
end
local function StopFling() FlingActive = false end

--// ------------------------------------------------------------
--//  SHOOT / STAB / WIN
--// ------------------------------------------------------------
local RayParams = RaycastParams.new()
RayParams.FilterType = Enum.RaycastFilterType.Exclude

local function CanSee(targetChar, from, to)
    RayParams.FilterDescendantsInstances = {LocalPlayer.Character}
    local res = workspace:Raycast(from, to - from, RayParams)
    return res == nil or res.Instance:IsDescendantOf(targetChar)
end

local function PredictedPos(part)
    local lead = part.AssemblyLinearVelocity * (PingMs / 1000 + 0.05)
    return part.Position + lead
end

local function FindShootRemote(gun)
    local r = gun:FindFirstChild("Shoot") or gun:FindFirstChild("ShootGun")
    if r and r:IsA("RemoteEvent") then return r end
    for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
        if v:IsA("RemoteEvent") and (v.Name == "ShootGun" or v.Name == "Shoot") then return v end
    end
end

-- Бьёт из ствола несколькими способами (названия ремоутов у MM2 иногда меняются)
local function ShootAt(pos)
    local gun = FindTool("Gun")
    if not gun then return false end
    Equip(gun)
    task.spawn(function()
        local done = false
        pcall(function()
            local kl = gun:FindFirstChild("KnifeLocal")
            local cb = kl and kl:FindFirstChild("CreateBeam")
            local rf = cb and cb:FindFirstChild("RemoteFunction")
            if rf then
                rf:InvokeServer(1, pos, "AH2")
                done = true
            end
        end)
        if not done then
            pcall(function()
                local r = FindShootRemote(gun)
                if r then r:FireServer(pos) done = true end
            end)
        end
        if not done then pcall(function() gun:Activate() end) end
    end)
    return true
end

local function StabTarget(targetRoot)
    local knife = FindTool("Knife")
    if not knife then return false end
    Equip(knife)
    local handle = knife:FindFirstChild("Handle")
    pcall(function() knife:Activate() end)
    pcall(function()
        local r = knife:FindFirstChild("Stab")
        if r and r:IsA("RemoteEvent") then r:FireServer("Slash") end
    end)
    pcall(function()
        if Cap.Touch and handle then
            firetouchinterest(handle, targetRoot, 0)
            firetouchinterest(handle, targetRoot, 1)
        end
    end)
    return true
end

local function SheriffShoot()
    local char, root = GetChar()
    if not root then return end
    if not FindTool("Gun") then Notify("Win", "You have no gun", 2) return end
    local murderer = GetRolePlayer("Murderer")
    if not murderer then Notify("Win", "Murderer not found", 2) return end
    local back = root.CFrame
    local mRoot = murderer.Character.HumanoidRootPart
    char:PivotTo(mRoot.CFrame * CFrame.new(0, 0, 9))
    task.wait(0.15)
    for _ = 1, 4 do
        if not IsAlive(murderer) then break end
        local pos = PredictedPos(mRoot)
        Cam().CFrame = CFrame.lookAt(Cam().CFrame.Position, pos)
        ShootAt(pos)
        task.wait(0.35)
    end
    char:PivotTo(back)
    Notify("Win", "Shots fired at the murderer", 2)
end

local function KillAll()
    local char, root = GetChar()
    if not root then return end
    if not FindTool("Knife") then Notify("Win", "You have no knife", 2) return end
    local back = root.CFrame
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and IsAlive(plr) and Running then
            local tRoot = plr.Character.HumanoidRootPart
            for _ = 1, 3 do
                if not IsAlive(plr) then break end
                local behind = tRoot.CFrame * CFrame.new(0, 0, 2.5)
                char:PivotTo(CFrame.lookAt(behind.Position, tRoot.Position))
                StabTarget(tRoot)
                task.wait(0.12)
            end
        end
    end
    char:PivotTo(back)
    Notify("Win", "Round sweep finished", 2)
end

local GrabBusy = false
local function GrabGun(drop)
    if GrabBusy then return end
    local char, root = GetChar()
    if not root then return end
    drop = drop or FirstGunDrop()
    if not drop then Notify("Gun", "No dropped gun", 2) return end
    GrabBusy = true
    local back = root.CFrame
    local pos = PartPos(drop)
    if pos then
        char:PivotTo(CFrame.new(pos + Vector3.new(0, 2, 0)))
        pcall(function()
            if Cap.Touch and drop:IsA("BasePart") then
                firetouchinterest(root, drop, 0)
                firetouchinterest(root, drop, 1)
            end
        end)
        local t0 = os.clock()
        while drop.Parent and os.clock() - t0 < 1.4 do task.wait(0.05) end
    end
    local _, r2 = GetChar()
    if r2 then LocalPlayer.Character:PivotTo(back) end
    GrabBusy = false
end

local LastWin = 0
local function AutoWinStep()
    if not State.AutoWin or FlingBusy or os.clock() - LastWin < 8 then return end
    if State.AutoFarm and CoinsLeft() then return end
    if not GetMap() then return end
    local role = RoleCache[LocalPlayer]
    if role == "Murderer" then
        LastWin = os.clock()
        KillAll()
    elseif role == "Sheriff" and GetRolePlayer("Murderer") then
        LastWin = os.clock()
        SheriffShoot()
    end
end

--// ------------------------------------------------------------
--//  AUTO FARM
--// ------------------------------------------------------------
local function FarmStep()
    local _, root = GetChar()
    if not root then State.FarmStatus = "No character" task.wait(0.5) return end
    local coin, dist = NearestCoin(root.Position)
    if not coin then
        State.FarmStatus = "Waiting for coins"
        task.wait(0.35)
        return
    end
    State.FarmStatus = "Collecting"
    Visited[coin] = os.clock()
    local t = math.clamp(dist / math.max(State.FarmSpeed, 5), 0.03, 4)
    local tw = TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = coin.CFrame})
    tw:Play()
    local t0 = os.clock()
    while os.clock() - t0 < t + 0.15 do
        if not State.AutoFarm or not coin.Parent or FlingBusy then tw:Cancel() break end
        task.wait()
    end
    root.AssemblyLinearVelocity = Vector3.zero
    pcall(function()
        if Cap.Touch then
            firetouchinterest(root, coin, 0)
            firetouchinterest(root, coin, 1)
        end
    end)
    task.wait(0.1)
    if not coin.Parent or coin.Transparency >= 0.9 then State.Coins += 1 end
end

--// ------------------------------------------------------------
--//  ESP
--// ------------------------------------------------------------
local ESPData, Tracers, GunESP = {}, {}, {}

local function ClearESPFor(plr)
    local d = ESPData[plr]
    if not d then return end
    if d.hl then d.hl:Destroy() end
    if d.bb then d.bb:Destroy() end
    ESPData[plr] = nil
end

local function UpdateESP()
    if not State.ESP then
        for plr in pairs(ESPData) do ClearESPFor(plr) end
        return
    end
    local _, myRoot = GetChar()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            local head = char and char:FindFirstChild("Head")
            local role = RoleCache[plr] or "Innocent"
            if hum and root and head and hum.Health > 0 and not (State.ESPOnlyThreats and role == "Innocent") then
                local d = ESPData[plr]
                if d and d.char ~= char then ClearESPFor(plr) d = nil end
                if not d then
                    d = {char = char}
                    d.hl = New("Highlight", {
                        Name = "BH_ESP", Adornee = char, FillTransparency = 0.55, OutlineTransparency = 0,
                        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
                    }, char)
                    d.bb = New("BillboardGui", {
                        Name = "BH_Tag", Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(170, 36),
                        StudsOffset = Vector3.new(0, 2.7, 0), LightInfluence = 0,
                    }, head)
                    d.nameL = New("TextLabel", {
                        BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.GothamBold,
                        TextSize = 14, TextStrokeTransparency = 0.35,
                    }, d.bb)
                    d.infoL = New("TextLabel", {
                        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 16),
                        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = WHITE, TextStrokeTransparency = 0.45,
                    }, d.bb)
                    ESPData[plr] = d
                end
                local color = RoleColors[role]
                d.hl.FillColor, d.hl.OutlineColor, d.hl.Enabled = color, WHITE, State.ESPChams
                d.bb.Enabled = State.ESPNames
                d.nameL.Text, d.nameL.TextColor3 = plr.DisplayName, color
                local txt = role
                if State.ESPDistance and myRoot then
                    txt ..= "  •  " .. math.floor((myRoot.Position - root.Position).Magnitude) .. "m"
                end
                if State.ESPHealth then txt ..= "  •  " .. math.floor(hum.Health) .. "hp" end
                d.infoL.Text = txt
            else
                ClearESPFor(plr)
            end
        end
    end
end

local function UpdateGunESP()
    for drop, d in pairs(GunESP) do
        if not (State.ESPGun and drop.Parent) then
            d.hl:Destroy()
            d.bb:Destroy()
            GunESP[drop] = nil
        end
    end
    if not State.ESPGun then return end
    for drop in pairs(GunDrops) do
        if drop.Parent and not GunESP[drop] then
            local hl = New("Highlight", {
                Name = "BH_GunESP", Adornee = drop, FillColor = Theme.Accent, OutlineColor = WHITE,
                FillTransparency = 0.35, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
            }, drop)
            local bb = New("BillboardGui", {
                Name = "BH_GunTag", Adornee = drop, AlwaysOnTop = true, Size = UDim2.fromOffset(120, 22),
                StudsOffset = Vector3.new(0, 2.5, 0), LightInfluence = 0,
            }, drop)
            New("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "🔫 GUN DROP",
                Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = Theme.Accent, TextStrokeTransparency = 0.3,
            }, bb)
            GunESP[drop] = {hl = hl, bb = bb}
        end
    end
end

Bind(Players.PlayerRemoving, function(plr)
    ClearESPFor(plr)
    local t = Tracers[plr]
    if t then pcall(function() t:Remove() end) Tracers[plr] = nil end
end)

Bind(RunService.RenderStepped, function()
    if not Cap.Drawing then return end
    local cam = Cam()
    local vp = cam.ViewportSize
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local line = Tracers[plr]
            local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
            local role = RoleCache[plr] or "Innocent"
            if State.ESP and State.ESPTracers and root and IsAlive(plr) and not (State.ESPOnlyThreats and role == "Innocent") then
                if not line then
                    line = Drawing.new("Line")
                    line.Thickness = 1.5
                    line.Transparency = 1
                    Tracers[plr] = line
                end
                local pos, on = cam:WorldToViewportPoint(root.Position)
                if on then
                    line.From = Vector2.new(vp.X / 2, vp.Y)
                    line.To = Vector2.new(pos.X, pos.Y)
                    line.Color = RoleColors[role]
                    line.Visible = true
                else
                    line.Visible = false
                end
            elseif line then
                line.Visible = false
            end
        end
    end
end)

--// ------------------------------------------------------------
--//  COMBAT: aim + auto shoot + camera effects
--// ------------------------------------------------------------
local HeldAim, LastShot = nil, 0

Bind(UserInputService.InputBegan, function(input, gp)
    if gp or not State.Hotkeys then return end
    if input.KeyCode == Enum.KeyCode.E then HeldAim = "Murderer"
    elseif input.KeyCode == Enum.KeyCode.Q then HeldAim = "Sheriff" end
end)
Bind(UserInputService.InputEnded, function(input)
    if (input.KeyCode == Enum.KeyCode.E and HeldAim == "Murderer") or (input.KeyCode == Enum.KeyCode.Q and HeldAim == "Sheriff") then
        HeldAim = nil
    end
end)

Bind(RunService.RenderStepped, function(dt)
    if not (HeldAim or State.AimMurderer or State.AimSheriff) then return end
    local plr
    if HeldAim then
        plr = GetRolePlayer(HeldAim)
    else
        if State.AimMurderer then plr = GetRolePlayer("Murderer") end
        if not plr and State.AimSheriff then plr = GetRolePlayer("Sheriff") end
    end
    local head = plr and plr.Character and plr.Character:FindFirstChild("Head")
    if not head then return end
    local cam = Cam()
    local pos = State.Prediction and PredictedPos(head) or head.Position
    local goal = CFrame.lookAt(cam.CFrame.Position, pos)
    local alpha = 1 - (1 - math.clamp(State.AimStrength / 100, 0.02, 1)) ^ (dt * 60)
    cam.CFrame = cam.CFrame:Lerp(goal, alpha)

    if State.AutoShoot and RoleCache[plr] == "Murderer" and FindTool("Gun") and os.clock() - LastShot > 0.7 then
        if CanSee(plr.Character, cam.CFrame.Position, pos) then
            LastShot = os.clock()
            ShootAt(pos)
        end
    end
end)

-- FOV / Speed FOV / Motion Blur
local MotionBlurFx, LastLook = nil, nil
local function SetMotionBlur(on)
    if on then
        MotionBlurFx = Lighting:FindFirstChild("BH_Blur") or New("BlurEffect", {Name = "BH_Blur", Size = 0}, Lighting)
    else
        if MotionBlurFx then MotionBlurFx:Destroy() MotionBlurFx = nil end
        local b = Lighting:FindFirstChild("BH_Blur")
        if b then b:Destroy() end
        LastLook = nil
    end
end

Bind(RunService.RenderStepped, function(dt)
    local cam = Cam()
    local _, root = GetChar()
    if State.FOV ~= 70 or State.SpeedFov then
        local extra = 0
        if State.SpeedFov and root then
            local v = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
            extra = math.clamp(v - 18, 0, 90) * 0.22
        end
        cam.FieldOfView = cam.FieldOfView + ((State.FOV + extra) - cam.FieldOfView) * math.min(1, dt * 8)
    end
    if State.MotionBlur and MotionBlurFx then
        local look = cam.CFrame.LookVector
        local rate = 0
        if LastLook then
            rate = math.acos(math.clamp(look:Dot(LastLook), -1, 1)) / math.max(dt, 1 / 240)
        end
        LastLook = look
        local target = math.clamp(rate * 5, 0, 20)
        MotionBlurFx.Size = MotionBlurFx.Size + (target - MotionBlurFx.Size) * math.min(1, dt * 12)
    end
end)

--// ------------------------------------------------------------
--//  GRAPHICS (GTA-style presets)
--// ------------------------------------------------------------
local LightingProps = {
    "Brightness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "ClockTime",
    "ExposureCompensation", "GlobalShadows", "FogEnd", "FogStart", "FogColor",
    "EnvironmentDiffuseScale", "EnvironmentSpecularScale",
}
local LightingSnap, AtmoSnap = nil, nil

local function SaveLighting()
    if LightingSnap then return end
    LightingSnap = {}
    for _, p in ipairs(LightingProps) do
        pcall(function() LightingSnap[p] = Lighting[p] end)
    end
end

local function GetFx(class, name)
    local fx = Lighting:FindFirstChild(name)
    if fx and fx.ClassName ~= class then fx:Destroy() fx = nil end
    if not fx then fx = New(class, {Name = name}, Lighting) end
    return fx
end

local function GetAtmo()
    local a = Lighting:FindFirstChildOfClass("Atmosphere")
    if a and a.Name ~= "BH_Atmo" and not AtmoSnap then
        AtmoSnap = {Obj = a, Density = a.Density, Offset = a.Offset, Color = a.Color, Decay = a.Decay, Glare = a.Glare, Haze = a.Haze}
    end
    return a or New("Atmosphere", {Name = "BH_Atmo"}, Lighting)
end

local function SetProps(obj, props)
    if not props then return end
    for k, v in pairs(props) do
        pcall(function() obj[k] = v end)
    end
end

local C3 = Color3.fromRGB
local Presets = {
    ["GTA VI Sunset"] = {
        Lighting = {ClockTime = 17.7, Brightness = 2.6, ExposureCompensation = 0.35, Ambient = C3(90, 70, 90), OutdoorAmbient = C3(150, 115, 120),
            ColorShift_Top = C3(255, 175, 95), ColorShift_Bottom = C3(120, 70, 160), EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, GlobalShadows = true},
        CC = {Brightness = 0.02, Contrast = 0.2, Saturation = 0.32, TintColor = C3(255, 228, 205)},
        Bloom = {Intensity = 0.6, Size = 40, Threshold = 0.8},
        Sun = {Intensity = 0.3, Spread = 0.9},
        DOF = {FarIntensity = 0.18, FocusDistance = 80, InFocusRadius = 55, NearIntensity = 0},
        Atmo = {Density = 0.33, Offset = 0.25, Color = C3(255, 190, 150), Decay = C3(255, 110, 80), Glare = 0.6, Haze = 1.8},
    },
    ["Vice City Neon"] = {
        Lighting = {ClockTime = 19.5, Brightness = 2.2, ExposureCompensation = 0.3, Ambient = C3(60, 40, 90), OutdoorAmbient = C3(110, 80, 150),
            ColorShift_Top = C3(255, 90, 200), ColorShift_Bottom = C3(60, 120, 255), EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1},
        CC = {Brightness = 0.03, Contrast = 0.25, Saturation = 0.45, TintColor = C3(255, 205, 255)},
        Bloom = {Intensity = 0.9, Size = 48, Threshold = 0.7},
        Sun = {Intensity = 0.12, Spread = 0.8},
        DOF = {FarIntensity = 0.15, FocusDistance = 90, InFocusRadius = 60, NearIntensity = 0},
        Atmo = {Density = 0.38, Offset = 0.2, Color = C3(255, 110, 200), Decay = C3(80, 90, 255), Glare = 0.3, Haze = 2.2},
    },
    ["Golden Hour"] = {
        Lighting = {ClockTime = 18.2, Brightness = 2.8, ExposureCompensation = 0.25, Ambient = C3(100, 85, 75), OutdoorAmbient = C3(160, 135, 110),
            ColorShift_Top = C3(255, 200, 120), EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1},
        CC = {Brightness = 0.02, Contrast = 0.12, Saturation = 0.2, TintColor = C3(255, 235, 200)},
        Bloom = {Intensity = 0.5, Size = 32, Threshold = 0.85},
        Sun = {Intensity = 0.25, Spread = 0.8},
        DOF = {FarIntensity = 0.1, FocusDistance = 100, InFocusRadius = 70, NearIntensity = 0},
        Atmo = {Density = 0.28, Offset = 0.2, Color = C3(255, 215, 170), Decay = C3(255, 150, 90), Glare = 0.5, Haze = 1.4},
    },
    ["Cold Noir"] = {
        Lighting = {ClockTime = 21, Brightness = 1.8, ExposureCompensation = 0.1, Ambient = C3(50, 58, 80), OutdoorAmbient = C3(80, 92, 125),
            ColorShift_Top = C3(150, 175, 255), EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1},
        CC = {Brightness = 0, Contrast = 0.3, Saturation = -0.35, TintColor = C3(190, 205, 235)},
        Bloom = {Intensity = 0.35, Size = 28, Threshold = 0.9},
        Sun = {Intensity = 0.05, Spread = 0.6},
        DOF = {FarIntensity = 0.2, FocusDistance = 70, InFocusRadius = 50, NearIntensity = 0},
        Atmo = {Density = 0.45, Offset = 0.1, Color = C3(150, 165, 200), Decay = C3(60, 70, 100), Glare = 0.1, Haze = 2},
    },
    ["Hyper Realistic"] = {
        Lighting = {ClockTime = 14.5, Brightness = 3, ExposureCompensation = 0.15, Ambient = C3(110, 115, 125), OutdoorAmbient = C3(150, 158, 170),
            ColorShift_Top = C3(255, 245, 230), EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, GlobalShadows = true},
        CC = {Brightness = 0, Contrast = 0.15, Saturation = 0.12, TintColor = C3(255, 250, 242)},
        Bloom = {Intensity = 0.35, Size = 28, Threshold = 1},
        Sun = {Intensity = 0.15, Spread = 0.7},
        DOF = {FarIntensity = 0.08, FocusDistance = 120, InFocusRadius = 80, NearIntensity = 0},
        Atmo = {Density = 0.25, Offset = 0.1, Color = C3(199, 210, 230), Decay = C3(106, 112, 125), Glare = 0.2, Haze = 1.2},
    },
}
local PresetNames = {"Off"}
for _, n in ipairs({"GTA VI Sunset", "Vice City Neon", "Golden Hour", "Cold Noir", "Hyper Realistic"}) do
    PresetNames[#PresetNames + 1] = n
end

local function RestoreGraphics()
    if LightingSnap then
        for prop, val in pairs(LightingSnap) do
            pcall(function() Lighting[prop] = val end)
        end
    end
    for _, n in ipairs({"BH_CC", "BH_Bloom", "BH_Sun", "BH_DOF", "BH_Atmo"}) do
        local o = Lighting:FindFirstChild(n)
        if o then o:Destroy() end
    end
    if AtmoSnap and AtmoSnap.Obj and AtmoSnap.Obj.Parent then
        for k, v in pairs(AtmoSnap) do
            if k ~= "Obj" then pcall(function() AtmoSnap.Obj[k] = v end) end
        end
    end
    State.Preset = "Off"
end

local function ApplyPreset(name)
    local p = Presets[name]
    if not p then
        RestoreGraphics()
        return
    end
    SaveLighting()
    SetProps(Lighting, p.Lighting)
    SetProps(GetFx("ColorCorrectionEffect", "BH_CC"), p.CC)
    SetProps(GetFx("BloomEffect", "BH_Bloom"), p.Bloom)
    SetProps(GetFx("SunRaysEffect", "BH_Sun"), p.Sun)
    SetProps(GetFx("DepthOfFieldEffect", "BH_DOF"), p.DOF)
    SetProps(GetAtmo(), p.Atmo)
    State.Preset = name
end

-- держим эффекты, если игра их стёрла
Loop(3, function()
    if State.Preset ~= "Off" and Presets[State.Preset] and not Lighting:FindFirstChild("BH_CC") then
        ApplyPreset(State.Preset)
    end
end)

local function SetFullBright(on)
    SaveLighting()
    if on then
        Lighting.Brightness = 3
        Lighting.ClockTime = 14
        Lighting.GlobalShadows = false
        Lighting.Ambient = C3(178, 178, 178)
        Lighting.OutdoorAmbient = C3(178, 178, 178)
    elseif State.Preset == "Off" and LightingSnap then
        for _, p in ipairs({"Brightness", "ClockTime", "GlobalShadows", "Ambient", "OutdoorAmbient"}) do
            pcall(function() Lighting[p] = LightingSnap[p] end)
        end
    else
        ApplyPreset(State.Preset)
    end
end

local function SetNoFog(on)
    SaveLighting()
    if on then
        Lighting.FogEnd = 1e6
        local a = Lighting:FindFirstChildOfClass("Atmosphere")
        if a then GetAtmo().Density = 0 end
    else
        if LightingSnap then pcall(function() Lighting.FogEnd = LightingSnap.FogEnd end) end
        if AtmoSnap and AtmoSnap.Obj and AtmoSnap.Obj.Parent and State.Preset == "Off" then
            AtmoSnap.Obj.Density = AtmoSnap.Density
        elseif State.Preset ~= "Off" then
            ApplyPreset(State.Preset)
        end
    end
end

local OrigQuality, OrigShadows
local function SetFPSBoost(on)
    if on then
        OrigShadows = Lighting.GlobalShadows
        pcall(function()
            OrigQuality = settings().Rendering.QualityLevel
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        Lighting.GlobalShadows = false
    else
        if OrigShadows ~= nil then Lighting.GlobalShadows = OrigShadows end
        pcall(function() if OrigQuality then settings().Rendering.QualityLevel = OrigQuality end end)
    end
end

local function SetFuture(on)
    if not Cap.HiddenProp then Notify("Graphics", "Executor can't change lighting tech", 3) return end
    pcall(function() sethiddenproperty(Lighting, "Technology", on and Enum.Technology.Future or Enum.Technology.ShadowMap) end)
end

local function Fx(class, name, prop, value)
    SaveLighting()
    pcall(function() GetFx(class, name)[prop] = value end)
end

-- оверлеи: виньетка + кинематографичные полосы
local Vignette = New("Folder", {Name = "Vignette"}, Overlay)
do
    local function edge(size, pos, anchor, rot)
        local f = New("Frame", {Size = size, Position = pos, AnchorPoint = anchor, BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Visible = false}, Vignette)
        New("UIGradient", {
            Rotation = rot,
            Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1)}),
        }, f)
        return f
    end
    edge(UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0), Vector2.new(0, 0), 90)
    edge(UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 1), Vector2.new(0, 1), 270)
    edge(UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), Vector2.new(0, 0), 0)
    edge(UDim2.fromScale(0.22, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180)
end
local function SetVignette(on)
    for _, f in ipairs(Vignette:GetChildren()) do f.Visible = on end
end

local BarTop = New("Frame", {Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5}, Overlay)
local BarBot = New("Frame", {AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5}, Overlay)
local function SetBars(on)
    local h = on and 0.11 or 0
    Tween(BarTop, 0.6, {Size = UDim2.new(1, 0, h, 0)})
    Tween(BarBot, 0.6, {Size = UDim2.new(1, 0, h, 0)})
end

--// ------------------------------------------------------------
--//  MISC
--// ------------------------------------------------------------
local function ServerHop()
    Notify("Server Hop", "Searching for a server...", 3)
    Spawn(function()
        local ok, body = pcall(function()
            return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
        end)
        if not ok then Notify("Server Hop", "HttpGet is not available", 3) return end
        local ok2, data = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok2 or type(data) ~= "table" or not data.data then Notify("Server Hop", "Bad server list", 3) return end
        local choices = {}
        for _, s in ipairs(data.data) do
            if s.id ~= game.JobId and s.playing < s.maxPlayers - 1 then choices[#choices + 1] = s end
        end
        if #choices == 0 then Notify("Server Hop", "No free servers found", 3) return end
        local pick = choices[math.random(#choices)]
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LocalPlayer) end)
    end)
end

local function Rejoin()
    pcall(function()
        if #Players:GetPlayers() <= 1 then
            LocalPlayer:Kick("\nRejoining...")
            task.wait()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        else
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end
    end)
end

-- Anti-AFK
Bind(LocalPlayer.Idled, function()
    if State.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- Auto-rejoin при кике / дисконнекте
Spawn(function()
    local gui = CoreGui:WaitForChild("RobloxPromptGui", 10)
    local overlay = gui and gui:WaitForChild("promptOverlay", 10)
    if not overlay then return end
    Bind(overlay.ChildAdded, function(child)
        if child.Name == "ErrorPrompt" and State.AutoRejoin then
            Notify("Auto Rejoin", "Disconnected - rejoining...", 4)
            task.wait(2)
            pcall(function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
        end
    end)
end)

local function BuildTabs()
    --// ------------------------------------------------------------
    --//  TABS
    --// ------------------------------------------------------------
    local HomeP = AddTab("Home", "🏠")
    local PlayerP = AddTab("Player", "🏃")
    local FarmP = AddTab("Farm", "💰")
    local EspP = AddTab("ESP", "👁")
    local CombatP = AddTab("Combat", "🎯")
    local WinP = AddTab("Win", "🏆")
    local FlingP = AddTab("Fling", "🌀")
    local GfxP = AddTab("Graphics", "🎬")
    local SetP = AddTab("Settings", "⚙")

    --// ---------------- HOME ----------------
    local Profile = New("Frame", {Size = UDim2.new(1, 0, 0, 90), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, HomeP)
    Round(Profile, 12)
    Gradient(Profile, 25, ColorSequence.new(C3(52, 28, 70), C3(16, 16, 26)))
    Stroke(Profile, Theme.Stroke, 1, 0.4)
    local Avatar = New("ImageLabel", {
        Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 4,
    }, Profile)
    Round(Avatar, 32)
    Spin(Gradient(Stroke(Avatar, WHITE, 3, 0), 0), 100)
    Spawn(function()
        Avatar.Image = Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    end)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(92, 18), Size = UDim2.new(1, -104, 0, 24),
        Text = LocalPlayer.DisplayName, Font = Enum.Font.GothamBlack, TextSize = 19, TextColor3 = WHITE,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
    }, Profile)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(92, 44), Size = UDim2.new(1, -104, 0, 16),
        Text = "@" .. LocalPlayer.Name .. "   •   ID " .. LocalPlayer.UserId, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
    }, Profile)
    New("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(92, 62), Size = UDim2.new(1, -104, 0, 16),
        Text = IsMobile and "Mobile mode  •  tap the black hole to toggle" or "PC mode  •  RightShift toggles the menu",
        Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
    }, Profile)

    local Grid = New("Frame", {Size = UDim2.new(1, 0, 0, 106), BackgroundTransparency = 1, ZIndex = 3}, HomeP)
    New("UIGridLayout", {
        CellSize = UDim2.new(1 / 3, -5, 0, 50), CellPadding = UDim2.fromOffset(7, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    }, Grid)
    local function Stat(title, order)
        local f = New("Frame", {BackgroundColor3 = Theme.Element, BorderSizePixel = 0, LayoutOrder = order, ZIndex = 3}, Grid)
        Round(f, 9)
        Stroke(f, Theme.Stroke, 1, 0.55)
        New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6), Size = UDim2.new(1, -20, 0, 14), Text = title,
            Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4,
        }, f)
        return New("TextLabel", {
            BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 22), Size = UDim2.new(1, -20, 0, 22), Text = "-",
            Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
        }, f)
    end
    local StatRole, StatPing, StatFps = Stat("ROLE", 1), Stat("PING", 2), Stat("FPS", 3)
    local StatCoins, StatPlayers, StatSession = Stat("COINS FARMED", 4), Stat("PLAYERS", 5), Stat("SESSION", 6)

    Lib.Section(HomeP, "Quick toggles")
    Lib.Toggle(HomeP, {Name = "Anti-AFK", Default = true, Flag = "AntiAFK", Desc = "Не кикает за бездействие", Callback = function(v) State.AntiAFK = v end})
    Lib.Toggle(HomeP, {Name = "Auto Rejoin on Kick", Default = true, Flag = "AutoRejoin", Desc = "Перезаходит при дисконнекте", Callback = function(v) State.AutoRejoin = v end})
    Lib.Label(HomeP, "Подсказка: роли определяются по ножу/пистолету. Если игра обновит структуру — часть функций может потребовать правок.")

    --// ---------------- PLAYER ----------------
    Lib.Section(PlayerP, "Movement")
    Lib.Slider(PlayerP, {Name = "WalkSpeed", Min = 16, Max = 200, Default = 16, Flag = "WalkSpeed", Callback = function(v)
        State.WalkSpeed = v
        local _, _, hum = GetChar()
        if hum and v == 16 then hum.WalkSpeed = 16 end
    end})
    Lib.Slider(PlayerP, {Name = "JumpPower", Min = 50, Max = 250, Default = 50, Flag = "JumpPower", Callback = function(v)
        State.JumpPower = v
        local _, _, hum = GetChar()
        if hum and v == 50 then
            if hum.UseJumpPower then hum.JumpPower = 50 else hum.JumpHeight = 7.2 end
        end
    end})
    Lib.Toggle(PlayerP, {Name = "Noclip", Flag = "Noclip", Callback = function(v) State.Noclip = v end})
    Lib.Toggle(PlayerP, {Name = "Infinite Jump", Flag = "InfJump", Callback = function(v) State.InfJump = v end})
    Lib.Toggle(PlayerP, {Name = "Fly", Flag = "Fly", Desc = IsMobile and "Лети туда, куда смотришь + джойстик" or "WASD + Space / Shift (или куда смотришь)", Callback = function(v)
        State.Fly = v
        if v then StartFly() else StopFly() end
    end})
    Lib.Slider(PlayerP, {Name = "Fly Speed", Min = 10, Max = 200, Default = 60, Flag = "FlySpeed", Callback = function(v) State.FlySpeed = v end})

    Lib.Section(PlayerP, "Utility")
    Lib.Toggle(PlayerP, {Name = "Anti-Fling", Flag = "AntiFling", Desc = "Отключает коллизии с другими игроками", Callback = function(v) State.AntiFling = v end})
    Lib.Toggle(PlayerP, {Name = "Unlock Camera Zoom", Flag = "ZoomUnlock", Callback = function(v)
        State.ZoomUnlock = v
        LocalPlayer.CameraMaxZoomDistance = v and 1000 or 128
    end})
    Lib.Button(PlayerP, {Name = "Sky Safe Platform (toggle)", Callback = ToggleSafePlatform})
    Lib.Button(PlayerP, {Name = "Reset Character", Color = Theme.Bad, Callback = function()
        local _, _, hum = GetChar()
        if hum then hum.Health = 0 end
    end})

    --// ---------------- FARM ----------------
    local FarmStatus = Lib.Label(FarmP, "Status: Idle", Theme.Text)
    Lib.Section(FarmP, "Coin farm")
    Lib.Toggle(FarmP, {Name = "Auto Farm Coins", NoSave = true, Desc = "Летает к ближайшей монете", Callback = function(v)
        State.AutoFarm = v
        State.FarmStatus = v and "Starting" or "Idle"
        if v then Notify("Auto Farm", "Started • coins appear during a round", 3) else Notify("Auto Farm", "Stopped • " .. State.Coins .. " coins", 3) end
    end})
    Lib.Slider(FarmP, {Name = "Farm Speed", Min = 20, Max = 200, Default = 60, Suffix = " st/s", Flag = "FarmSpeed", Callback = function(v) State.FarmSpeed = v end})
    Lib.Toggle(FarmP, {Name = "Noclip while farming", Default = true, Flag = "FarmNoclip", Callback = function(v) State.FarmNoclip = v end})
    Lib.Toggle(FarmP, {Name = "Auto Win (after coins)", NoSave = true, Desc = "Murderer: sweep • Sheriff: shoot", Callback = function(v) State.AutoWin = v end})
    Lib.Section(FarmP, "Teleports")
    Lib.Button(FarmP, {Name = "Teleport to Map", Callback = TeleportToMap})
    Lib.Button(FarmP, {Name = "Teleport to Lobby", Callback = TeleportToLobby})
    Lib.Button(FarmP, {Name = "Reset Coin Counter", Callback = function() State.Coins = 0 end})
    Lib.Button(FarmP, {Name = "Force Rejoin", Color = Theme.Bad, Callback = Rejoin})

    --// ---------------- ESP ----------------
    Lib.Section(EspP, "Players")
    Lib.Toggle(EspP, {Name = "Enable Roles ESP", Flag = "ESP", Callback = function(v) State.ESP = v end})
    Lib.Toggle(EspP, {Name = "Chams (Highlight)", Default = true, Flag = "ESPChams", Callback = function(v) State.ESPChams = v end})
    Lib.Toggle(EspP, {Name = "Name + Role tags", Default = true, Flag = "ESPNames", Callback = function(v) State.ESPNames = v end})
    Lib.Toggle(EspP, {Name = "Show distance", Default = true, Flag = "ESPDistance", Callback = function(v) State.ESPDistance = v end})
    Lib.Toggle(EspP, {Name = "Show health", Flag = "ESPHealth", Callback = function(v) State.ESPHealth = v end})
    Lib.Toggle(EspP, {Name = "Tracers", Flag = "ESPTracers", Desc = Cap.Drawing and "Линии до игроков" or "Нужен Drawing API (не поддерживается)", Callback = function(v) State.ESPTracers = v end})
    Lib.Toggle(EspP, {Name = "Only Murderer / Sheriff", Flag = "ESPOnlyThreats", Callback = function(v) State.ESPOnlyThreats = v end})
    Lib.Section(EspP, "World")
    Lib.Toggle(EspP, {Name = "Gun Drop ESP", Default = true, Flag = "ESPGun", Callback = function(v) State.ESPGun = v end})
    Lib.Label(EspP, "🔴 Murderer    🔵 Sheriff    🟢 Innocent")

    --// ---------------- COMBAT ----------------
    Lib.Section(CombatP, "Aim assist")
    Lib.Toggle(CombatP, {Name = "Auto Aim: Murderer", Flag = "AimMurderer", Callback = function(v) State.AimMurderer = v end})
    Lib.Toggle(CombatP, {Name = "Auto Aim: Sheriff", Flag = "AimSheriff", Callback = function(v) State.AimSheriff = v end})
    Lib.Slider(CombatP, {Name = "Aim Strength", Min = 5, Max = 100, Default = 100, Suffix = "%", Flag = "AimStrength", Callback = function(v) State.AimStrength = v end})
    Lib.Toggle(CombatP, {Name = "Movement Prediction", Default = true, Flag = "Prediction", Callback = function(v) State.Prediction = v end})
    Lib.Toggle(CombatP, {Name = "Auto Shoot (Gun)", Flag = "AutoShoot", Desc = "Стреляет в убийцу, если он на виду", Callback = function(v) State.AutoShoot = v end})
    if not IsMobile then
        Lib.Toggle(CombatP, {Name = "Hold E / Q hotkeys", Default = true, Flag = "Hotkeys", Desc = "E = навестись на Murderer, Q = на Sheriff", Callback = function(v) State.Hotkeys = v end})
    end

    Lib.Section(CombatP, "Target")
    local TargetList = Lib.PlayerList(CombatP, {Name = "Select player", Multi = false, Height = 150})
    Lib.Button(CombatP, {Name = "Teleport to Selected", Callback = function()
        local plr = TargetList.GetFirst()
        local char = LocalPlayer.Character
        if plr and IsAlive(plr) and char then
            char:PivotTo(plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3))
        else
            Notify("Target", "No valid target", 2)
        end
    end})
    Lib.Toggle(CombatP, {Name = "Spectate Selected", NoSave = true, Callback = function(v)
        local plr = TargetList.GetFirst()
        local _, _, hum = GetChar()
        if v and plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then
            Cam().CameraSubject = plr.Character:FindFirstChildOfClass("Humanoid")
        elseif hum then
            Cam().CameraSubject = hum
        end
    end})
    Lib.Button(CombatP, {Name = "Teleport to Murderer", Callback = function()
        local plr, char = GetRolePlayer("Murderer"), LocalPlayer.Character
        if plr and char then char:PivotTo(plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4)) else Notify("Target", "Murderer not found", 2) end
    end})
    Lib.Button(CombatP, {Name = "Teleport to Sheriff", Callback = function()
        local plr, char = GetRolePlayer("Sheriff"), LocalPlayer.Character
        if plr and char then char:PivotTo(plr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 4)) else Notify("Target", "Sheriff not found", 2) end
    end})

    --// ---------------- WIN ----------------
    Lib.Section(WinP, "Sheriff")
    Lib.Button(WinP, {Name = "Sheriff: Shoot Murderer", Callback = SheriffShoot})
    Lib.Section(WinP, "Murderer")
    Lib.Button(WinP, {Name = "Murderer: Kill All (teleport + stab)", Callback = KillAll})
    Lib.Section(WinP, "Gun")
    Lib.Button(WinP, {Name = "Teleport to Gun (+ return)", Callback = function() GrabGun() end})
    Lib.Toggle(WinP, {Name = "Auto Grab Gun", Flag = "AutoGun", Desc = "Хватает ган, как только он выпал", Callback = function(v) State.AutoGun = v end})

    --// ---------------- FLING ----------------
    local FlingList = Lib.PlayerList(FlingP, {Name = "Select targets (multi)", Multi = true, Height = 170})
    Lib.Slider(FlingP, {Name = "Fling Power", Min = 50, Max = 300, Default = 100, Suffix = "%", Flag = "FlingPower", Callback = function(v) State.FlingPower = v end})
    Lib.Button(FlingP, {Name = "Select All", Callback = function() FlingList.SelectAll() end})
    Lib.Button(FlingP, {Name = "Deselect All", Callback = function() FlingList.Clear() end})
    Lib.Button(FlingP, {Name = "Start Fling (selected, loop)", Callback = function()
        RunFling(function() return FlingList.Get() end, true)
    end})
    Lib.Button(FlingP, {Name = "Fling Murderer", Callback = function()
        RunFling(function()
            local m = GetRolePlayer("Murderer")
            return m and {m} or {}
        end, false)
    end})
    Lib.Button(FlingP, {Name = "Fling Sheriff", Callback = function()
        RunFling(function()
            local m = GetRolePlayer("Sheriff")
            return m and {m} or {}
        end, false)
    end})
    Lib.Button(FlingP, {Name = "Fling Everyone", Callback = function()
        RunFling(function()
            local list = {}
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer then list[#list + 1] = p end
            end
            return list
        end, false)
    end})
    Lib.Button(FlingP, {Name = "Stop Fling", Color = Theme.Bad, Callback = StopFling})
    Lib.Toggle(FlingP, {Name = "Auto Fling Murderer", NoSave = true, Callback = function(v) State.AutoFlingMurderer = v end})

    --// ---------------- GRAPHICS ----------------
    Lib.Section(GfxP, "Cinematic presets")
    local PresetDD = Lib.Dropdown(GfxP, {Name = "Preset", Options = PresetNames, Default = "Off", Flag = "Preset", Callback = function(v)
        ApplyPreset(v)
        if v ~= "Off" then Notify("Graphics", v .. " applied", 2.5) end
    end})
    Lib.Button(GfxP, {Name = "Reset All Graphics", Callback = function()
        RestoreGraphics()
        PresetDD.Set("Off", true)
    end})
    Lib.Toggle(GfxP, {Name = "Future Lighting", Desc = "Максимум теней/света (если эксплойт позволяет)", Flag = "Future", Callback = SetFuture})

    Lib.Section(GfxP, "Fine tuning")
    Lib.Slider(GfxP, {Name = "Time of Day", Min = 0, Max = 24, Step = 0.1, Default = math.clamp(Lighting.ClockTime, 0, 24), NoSave = true,
        Callback = function(v) SaveLighting() Lighting.ClockTime = v end})
    Lib.Slider(GfxP, {Name = "Exposure", Min = -2, Max = 3, Step = 0.05, Default = 0, NoSave = true,
        Callback = function(v) SaveLighting() Lighting.ExposureCompensation = v end})
    Lib.Slider(GfxP, {Name = "Saturation", Min = -1, Max = 1, Step = 0.05, Default = 0, NoSave = true,
        Callback = function(v) Fx("ColorCorrectionEffect", "BH_CC", "Saturation", v) end})
    Lib.Slider(GfxP, {Name = "Contrast", Min = -0.5, Max = 1, Step = 0.05, Default = 0, NoSave = true,
        Callback = function(v) Fx("ColorCorrectionEffect", "BH_CC", "Contrast", v) end})
    Lib.Slider(GfxP, {Name = "Bloom", Min = 0, Max = 2, Step = 0.05, Default = 0, NoSave = true,
        Callback = function(v) Fx("BloomEffect", "BH_Bloom", "Intensity", v) end})
    Lib.Slider(GfxP, {Name = "Sun Rays", Min = 0, Max = 1, Step = 0.05, Default = 0, NoSave = true,
        Callback = function(v) Fx("SunRaysEffect", "BH_Sun", "Intensity", v) end})

    Lib.Section(GfxP, "Camera & screen")
    Lib.Toggle(GfxP, {Name = "Vignette", Flag = "Vignette", Callback = function(v) State.Vignette = v SetVignette(v) end})
    Lib.Toggle(GfxP, {Name = "Cinematic Bars", Flag = "Bars", Callback = function(v) State.Bars = v SetBars(v) end})
    Lib.Toggle(GfxP, {Name = "Motion Blur", Flag = "MotionBlur", Desc = "Размытие при резких поворотах камеры", Callback = function(v)
        State.MotionBlur = v
        SetMotionBlur(v)
    end})
    Lib.Toggle(GfxP, {Name = "Speed FOV", Flag = "SpeedFov", Desc = "Поле зрения растёт со скоростью", Callback = function(v) State.SpeedFov = v end})
    Lib.Slider(GfxP, {Name = "Field of View", Min = 40, Max = 120, Default = 70, Flag = "FOV", Callback = function(v) State.FOV = v end})

    Lib.Section(GfxP, "Performance")
    Lib.Toggle(GfxP, {Name = "Full Bright", Flag = "FullBright", Callback = function(v) State.FullBright = v SetFullBright(v) end})
    Lib.Toggle(GfxP, {Name = "No Fog", Flag = "NoFog", Callback = function(v) State.NoFog = v SetNoFog(v) end})
    Lib.Toggle(GfxP, {Name = "FPS Boost (low quality)", Flag = "FPSBoost", Callback = function(v) State.FPSBoost = v SetFPSBoost(v) end})
    Lib.Slider(GfxP, {Name = "FPS Cap", Min = 30, Max = 360, Default = 60, Step = 10, NoSave = true, Callback = function(v)
        if Cap.FpsCap then setfpscap(v) else Notify("FPS", "Executor has no setfpscap", 2) end
    end})

    --// ---------------- SETTINGS ----------------
    Lib.Section(SetP, "Interface")
    if not IsMobile then
        Lib.Keybind(SetP, {Name = "Menu key", Default = Enum.KeyCode.RightShift, Flag = "MenuKey", Callback = function(k) MenuKey = k end})
    end
    Lib.Slider(SetP, {Name = "UI Scale", Min = 0.6, Max = 1.3, Step = 0.05, Default = 1, Flag = "UIScale", Callback = function(v)
        UIScaleMul = v
        ApplyScale()
    end})
    Lib.Toggle(SetP, {Name = "Watermark HUD", Default = true, Flag = "Watermark", Callback = function(v) State.Watermark = v end})
    Lib.Toggle(SetP, {Name = "Notifications", Default = true, Flag = "Notifications", Callback = function(v) State.Notifications = v end})

    Lib.Section(SetP, "Config")
    Lib.Button(SetP, {Name = "Save Config", Callback = function() SaveConfig() end})
    Lib.Button(SetP, {Name = "Load Config", Callback = function() LoadConfig() end})

    Lib.Section(SetP, "Server")
    Lib.Button(SetP, {Name = "Server Hop", Callback = ServerHop})
    Lib.Button(SetP, {Name = "Rejoin Server", Callback = Rejoin})
    Lib.Button(SetP, {Name = "Copy Server JobId", Callback = function()
        if Cap.Clipboard then
            setclipboard(game.JobId)
            Notify("Server", "JobId copied", 2)
        else
            Notify("Server", "Executor has no setclipboard", 2)
        end
    end})

    Lib.Section(SetP, "Danger zone")
    Lib.Button(SetP, {Name = "Destroy BlackHole Hub", Color = Theme.Bad, Callback = function() DestroyHub() end})
    Lib.Label(SetP, HUB_NAME .. " " .. HUB_VERSION .. "  •  made for Murder Mystery 2")

    return {
        FarmStatus = FarmStatus,
        StatRole = StatRole,
        StatPing = StatPing,
        StatFps = StatFps,
        StatCoins = StatCoins,
        StatPlayers = StatPlayers,
        StatSession = StatSession,
    }
end
local UIRefs = BuildTabs()

--// ------------------------------------------------------------
--//  WATERMARK HUD
--// ------------------------------------------------------------
local WM = New("TextLabel", {
    Name = "Watermark", Position = UDim2.fromOffset(IsMobile and 82 or 14, 14), Size = UDim2.fromOffset(0, 30),
    AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.15,
    BorderSizePixel = 0, Text = "BLACKHOLE", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.Text, ZIndex = 20,
}, Gui)
Round(WM, 10)
Stroke(WM, Theme.Stroke, 1, 0.25)
Pad(WM, 13, 0, 13, 0)
local WMLine = New("Frame", {
    AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2),
    BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 21,
}, WM)
Round(WMLine, 1)
Spin(Gradient(WMLine, 0), 80)

--// ------------------------------------------------------------
--//  BACKGROUND LOOPS
--// ------------------------------------------------------------
local GrabTried = {}

Loop(0.5, ReadPing)
Loop(0.4, RefreshRoles)
Loop(0.1, UpdateESP)
Loop(0.35, UpdateGunESP)
Loop(0.03, function()
    if State.AutoFarm and not FlingBusy then FarmStep() end
end)
Loop(0.5, AutoWinStep)
Loop(0.3, function()
    if not State.AutoGun or GrabBusy or FlingBusy then return end
    if FindTool("Gun") or FindTool("Knife") then return end
    local d = FirstGunDrop()
    if d and (not GrabTried[d] or os.clock() - GrabTried[d] > 6) then
        GrabTried[d] = os.clock()
        GrabGun(d)
    end
end)
Loop(1.5, function()
    if State.AutoFlingMurderer and not FlingBusy then
        local m = GetRolePlayer("Murderer")
        if m then RunFling(function() return {m} end, false) end
    end
end)

local function FormatTime(s)
    s = math.floor(s)
    return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
end

Loop(0.25, function()
    local role = RoleCache[LocalPlayer] or "Innocent"
    local fps = math.floor(FPS + 0.5)
    StatsLbl.Text = fps .. " FPS  |  " .. PingMs .. " ms"
    UIRefs.StatRole.Text = role
    UIRefs.StatRole.TextColor3 = RoleColors[role]
    UIRefs.StatPing.Text = PingMs .. " ms"
    UIRefs.StatFps.Text = tostring(fps)
    UIRefs.StatCoins.Text = tostring(State.Coins)
    UIRefs.StatPlayers.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
    UIRefs.StatSession.Text = FormatTime(os.clock() - StartTime)
    UIRefs.FarmStatus.SetText("Status: " .. State.FarmStatus .. "   •   Coins: " .. State.Coins .. "   •   Coins on map: " .. (function()
        local n = 0
        for c in pairs(CoinSet) do
            if c.Parent and c.Transparency < 0.9 then n += 1 end
        end
        return n
    end)())
    WM.Visible = State.Watermark
    WM.Text = "BLACKHOLE  |  " .. fps .. " FPS  |  " .. PingMs .. " ms  |  " .. role
end)

--// ------------------------------------------------------------
--//  DESTROY
--// ------------------------------------------------------------
DestroyHub = function()
    if not Running then return end
    Running = false
    FlingActive = false
    pcall(StopFly)
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    for plr in pairs(ESPData) do ClearESPFor(plr) end
    for _, d in pairs(GunESP) do pcall(function() d.hl:Destroy() d.bb:Destroy() end) end
    for _, l in pairs(Tracers) do pcall(function() l:Remove() end) end
    SetMotionBlur(false)
    if LightingSnap then RestoreGraphics() end
    if State.FPSBoost then SetFPSBoost(false) end
    workspace.FallenPartsDestroyHeight = FPDH
    pcall(function()
        local cam = Cam()
        cam.FieldOfView = 70
        local _, _, hum = GetChar()
        if hum then
            cam.CameraSubject = hum
            hum.PlatformStand = false
            if State.WalkSpeed ~= 16 then hum.WalkSpeed = 16 end
        end
        if Platform then Platform:Destroy() end
        LocalPlayer.CameraMaxZoomDistance = 128
    end)
    pcall(function() Gui:Destroy() end)
    pcall(function() Overlay:Destroy() end)
    genv.BlackHoleHub = nil
end
genv.BlackHoleHub = {Destroy = DestroyHub, Version = HUB_VERSION}

--// ------------------------------------------------------------
--//  SPLASH + BOOT
--// ------------------------------------------------------------
local function ShowSplash()
    local cg = New("CanvasGroup", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 100,
    }, Gui)
    for _ = 1, 70 do
        local s = New("Frame", {
            Position = UDim2.fromScale(math.random(), math.random()), Size = UDim2.fromOffset(2, 2),
            BackgroundColor3 = WHITE, BackgroundTransparency = math.random() * 0.7, BorderSizePixel = 0, ZIndex = 101,
        }, cg)
        Round(s, 1)
    end
    local function ring(size, thick, transp, speed)
        local r = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(size, size),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = thick > 4 and 0 or 1, BorderSizePixel = 0, ZIndex = 102,
        }, cg)
        Round(r, size / 2)
        Spin(Gradient(Stroke(r, WHITE, thick, transp), 0), speed)
        return r
    end
    ring(150, 2, 0.5, -70)
    ring(118, 3, 0.25, 90)
    ring(84, 7, 0, 240)
    local title = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(400, 40),
        BackgroundTransparency = 1, Text = "BLACKHOLE", Font = Enum.Font.GothamBlack, TextSize = 32, TextColor3 = WHITE, ZIndex = 103,
    }, cg)
    title.Position = UDim2.new(0.5, 0, 0.42, 100)
    Spin(Gradient(title, 0), 50)
    local status = New("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 142), Size = UDim2.fromOffset(400, 18),
        BackgroundTransparency = 1, Text = "Bending spacetime...", Font = Enum.Font.GothamMedium, TextSize = 12,
        TextColor3 = Theme.Sub, ZIndex = 103,
    }, cg)
    local barBg = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 168), Size = UDim2.fromOffset(240, 4),
        BackgroundColor3 = Theme.Off, BorderSizePixel = 0, ZIndex = 103,
    }, cg)
    Round(barBg, 2)
    local bar = New("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 104}, barBg)
    Round(bar, 2)
    Gradient(bar, 0)
    Tween(bar, 1.9, {Size = UDim2.fromScale(1, 1)}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
    for _, msg in ipairs({"Bending spacetime...", "Crossing the event horizon...", "Calibrating accretion disk...", "Ready."}) do
        status.Text = msg
        task.wait(0.5)
    end
    Tween(cg, 0.5, {GroupTransparency = 1})
    task.wait(0.55)
    cg:Destroy()
end

Spawn(function()
    -- автозагрузка конфига
    if Cap.FileIO then pcall(function() LoadConfig(true) end) end
    ShowSplash()
    if not Running then return end
    Main.Visible = true
    MainScale.Scale = BaseScale * UIScaleMul * 0.88
    Tween(MainScale, 0.55, {Scale = BaseScale * UIScaleMul}, Enum.EasingStyle.Back)
    SelectTab(Tabs[1])
    Notify(HUB_NAME .. " " .. HUB_VERSION, IsMobile and "Loaded • tap the black hole to open/close" or "Loaded • press RightShift to hide/show", 5)
end)
