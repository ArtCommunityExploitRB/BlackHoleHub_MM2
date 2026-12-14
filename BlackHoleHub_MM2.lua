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

local HUB_NAME, HUB_VERSION = "BlackHole Hub", "v2.0"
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
