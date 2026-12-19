--// =========================================================================
--//   Solana v2.3 | Premium Script (LinoriaLib)
--//   Role ESP + Dropped Gun, Pro Visuals, Config Import/Export & High-FPS ESP
--// =========================================================================

--// Clean up previous instance if re-executed
local Env = (getgenv and getgenv()) or _G
if type(Env.SolanaUnload) == "function" then
    pcall(Env.SolanaUnload)
end

local repo = "https://raw.githubusercontent.com/violin-suzutsuki/LinoriaLib/main/"

local function SafeLoad(url)
    local src = game:HttpGet(url)
    local fn, err = loadstring(src)
    assert(fn, "[Solana] Failed to compile module: " .. tostring(err))
    return fn()
end

local Library = SafeLoad(repo .. "Library.lua")
local ThemeManager = SafeLoad(repo .. "addons/ThemeManager.lua")
local SaveManager = SafeLoad(repo .. "addons/SaveManager.lua")

--// =========================================================================
--// SERVICES & REFERENCES
--// =========================================================================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local Camera = Workspace.CurrentCamera
local Connections = {}
local function Track(conn)
    table.insert(Connections, conn)
    return conn
end

Track(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if Workspace.CurrentCamera then
        Camera = Workspace.CurrentCamera
    end
end))

local function GetCamera()
    return Camera or Workspace.CurrentCamera
end

--// Capability detection
local HasDrawing = typeof(Drawing) == "table" and type(Drawing.new) == "function"
local HasHooks = type(hookmetamethod) == "function"
    and type(getnamecallmethod) == "function"
    and type(checkcaller) == "function"
local WrapC = type(newcclosure) == "function" and newcclosure or function(f) return f end
local HasMouseMove = type(mousemoverel) == "function"

local FontMap = {
    UI = (HasDrawing and Drawing.Fonts and Drawing.Fonts.UI) or 0,
    System = (HasDrawing and Drawing.Fonts and Drawing.Fonts.System) or 1,
    Plex = (HasDrawing and Drawing.Fonts and Drawing.Fonts.Plex) or 2,
    Monospace = (HasDrawing and Drawing.Fonts and Drawing.Fonts.Monospace) or 3,
}

local function NewDrawing(kind, props)
    local obj = Drawing.new(kind)
    if props then
        for k, v in pairs(props) do
            obj[k] = v
        end
    end
    return obj
end

local HasTextBounds = false
if HasDrawing then
    pcall(function()
        local probe = Drawing.new("Text")
        probe.Visible = false
        probe.Text = "100"
        HasTextBounds = typeof(probe.TextBounds) == "Vector2"
        probe:Remove()
    end)
end

--// =========================================================================
--// ORIGINAL STATE SNAPSHOTS (RESTORED CLEANLY ON UNLOAD / DISABLE)
--// =========================================================================
local function WeakTable()
    return setmetatable({}, { __mode = "k" })
end

local OriginalLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
    FogColor = Lighting.FogColor,
    ColorShift_Top = Lighting.ColorShift_Top,
    ColorShift_Bottom = Lighting.ColorShift_Bottom,
    EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
    EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
    GlobalShadows = Lighting.GlobalShadows,
    ExposureCompensation = Lighting.ExposureCompensation,
}
local OriginalFOV = GetCamera() and GetCamera().FieldOfView or 70
local OriginalCameraMode = LocalPlayer.CameraMode
local OriginalZoom = {
    Min = LocalPlayer.CameraMinZoomDistance,
    Max = LocalPlayer.CameraMaxZoomDistance,
}

local SavedAtmospheres = WeakTable()
local SavedPostEffects = WeakTable()
local SavedSkies = WeakTable()
local SavedMaterials = WeakTable()
local SavedDecals = WeakTable()
local SavedShadows = WeakTable()
local SavedParticles = WeakTable()
local SavedCollisions = WeakTable()

--// Vibrance & Custom Bloom Effects
local VibranceEffect = Instance.new("ColorCorrectionEffect")
VibranceEffect.Name = "SolanaVibrance"
VibranceEffect.Enabled = false
VibranceEffect.Saturation = 0
VibranceEffect.Contrast = 0
VibranceEffect.Brightness = 0
VibranceEffect.TintColor = Color3.new(1, 1, 1)
VibranceEffect.Parent = Lighting

local SolanaBloom = Instance.new("BloomEffect")
SolanaBloom.Name = "SolanaBloom"
SolanaBloom.Enabled = false
SolanaBloom.Intensity = 0.65
SolanaBloom.Size = 24
SolanaBloom.Threshold = 1.2
SolanaBloom.Parent = Lighting

local SolanaSky = nil

--// Chams Container
local ChamsFolder = Instance.new("Folder")
ChamsFolder.Name = "SolanaChams"
pcall(function()
    if typeof(gethui) == "function" then
        ChamsFolder.Parent = gethui()
    else
        ChamsFolder.Parent = game:GetService("CoreGui")
    end
end)
if not ChamsFolder.Parent then
    ChamsFolder.Parent = Lighting
end

local SelfHighlight = Instance.new("Highlight")
SelfHighlight.Name = "SolanaSelfChams"
SelfHighlight.Enabled = false
SelfHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
SelfHighlight.Parent = ChamsFolder

--// =========================================================================
--// CONFIGURATION
--// =========================================================================
local Config = {
    -- Aimbot
    AimbotEnabled = false,
    AimbotMode = "Camera", -- Camera, Mouse
    AimbotTeamCheck = true,
    AimbotVisibleCheck = false,
    AimbotSticky = true,
    AimbotPart = "Head",
    AimbotOrigin = "Center",
    AimbotFOV = 150,
    AimbotMaxDistance = 1500,
    AimbotSmoothness = 5,
    AimbotPrediction = false,
    AimbotPredictionAmount = 0.13,
    ShowAimbotFOV = false,
    AimbotFOVFilled = false,
    AimbotFOVColor = Color3.fromRGB(153, 69, 255),
    ShowTargetLine = false,
    TargetLineColor = Color3.fromRGB(20, 241, 149),

    -- Silent Aim
    SilentAimEnabled = false,
    SilentAimTeamCheck = true,
    SilentAimVisibleCheck = false,
    SilentAimPart = "Head",
    SilentAimOrigin = "Center",
    SilentAimFOV = 180,
    SilentAimMaxDistance = 1500,
    SilentAimHitChance = 100,
    SilentAimPrediction = false,
    SilentAimPredictionAmount = 0.13,
    SilentAimFullRange = false,
    ShowSilentFOV = false,
    SilentFOVColor = Color3.fromRGB(20, 241, 149),

    -- Anti-Aim
    AntiAimEnabled = false,
    AntiAimMode = "Spinbot",
    AntiAimSpeed = 30,
    AntiAimJitterAngle = 90,
    AntiAimYawOffset = 180,

    -- CS:GO ESP
    ESPEnabled = false,
    ESPTeamCheck = true,
    ESPShowTeam = false,
    ESPMaxDistance = 2000,
    ESPFont = "Plex",
    ESPTextSize = 13,
    ESPUppercase = false,
    ESPDisplayNames = false,

    ESPBoxStyle = "Corner", -- Corner, Full, None
    ESPBoxColor = Color3.fromRGB(255, 255, 255),
    ESPTeamColor = Color3.fromRGB(90, 175, 255),
    ESPTargetColor = Color3.fromRGB(20, 241, 149),
    ESPBoxFill = false,
    ESPBoxFillTransparency = 0.18,

    ESPHealthBar = true,
    ESPHealthText = true,
    ESPNames = true,
    ESPDistance = true,
    ESPWeapon = true,
    ESPFlags = true,
    ESPSkeleton = false,
    ESPSkeletonOutline = true,
    ESPSkeletonThickness = 1.2,
    ESPSkeletonColor = Color3.fromRGB(235, 235, 255),
    ESPHeadDot = false,
    ESPHeadDotColor = Color3.fromRGB(255, 95, 115),
    ESPTracers = false,
    ESPTracerOrigin = "Bottom",
    ESPTracerColor = Color3.fromRGB(153, 69, 255),
    ESPOffscreen = false,
    ESPOffscreenRadius = 220,
    ESPOffscreenSize = 12,
    ESPOffscreenColor = Color3.fromRGB(255, 90, 120),

    -- Role ESP
    RoleESPEnabled = false,
    RoleDetectionMode = "Auto (All)", -- Auto (All), Tools & Backpack, Attributes & Values, Teams Only
    RoleLabelPosition = "Above Name", -- Above Name, Below Box, Right Flag
    RoleBoxes = true,
    RoleChams = true,
    RoleDistance = true,
    RoleColorOverride = true,
    RoleChamsOverride = true,
    RoleHideInnocents = false,
    RoleShowUnassigned = false,
    RoleIgnoreTeamCheck = true,
    RoleNotifyAlerts = false,
    DroppedGunESP = true,
    DroppedGunColor = Color3.fromRGB(255, 225, 65),
    RoleMurdererColor = Color3.fromRGB(255, 55, 75),
    RoleSheriffColor = Color3.fromRGB(55, 155, 255),
    RoleInnocentColor = Color3.fromRGB(60, 230, 130),
    RoleCustomColor = Color3.fromRGB(255, 195, 65),

    -- Chams
    ChamsEnabled = false,
    ChamsTeamCheck = true,
    ChamsAlwaysOnTop = true,
    ChamsFillColor = Color3.fromRGB(153, 69, 255),
    ChamsFillTransparency = 0.65,
    ChamsOutlineColor = Color3.fromRGB(255, 255, 255),
    ChamsOutlineTransparency = 0.1,

    -- Jewish Crosshair (Star of David)
    CrosshairEnabled = false,
    CrosshairOutline = true,
    CrosshairCenterDot = true,
    CrosshairFollowMouse = false,
    CrosshairSpin = true,
    CrosshairSpinSpeed = 90,
    CrosshairPulse = false,
    CrosshairRainbow = false,
    CrosshairSize = 13,
    CrosshairThickness = 1.6,
    CrosshairColor = Color3.fromRGB(20, 241, 149),

    -- Visuals
    FOVChangerEnabled = false,
    CameraFOV = 95,
    FOVZoomEnabled = false,
    FOVZoomAmount = 35,
    AspectRatioEnabled = false,
    AspectRatioValue = 0.85,
    AmbientEnabled = false,
    AmbientColor = Color3.fromRGB(130, 115, 195),
    OutdoorAmbientColor = Color3.fromRGB(115, 105, 170),
    ColorShiftEnabled = false,
    ColorShiftTop = Color3.fromRGB(165, 110, 255),
    ColorShiftBottom = Color3.fromRGB(65, 45, 130),
    FullbrightEnabled = false,
    FullbrightBrightness = 2.2,
    NoShadowsEnabled = false,
    NoFogEnabled = false,
    CustomFogEnabled = false,
    CustomFogColor = Color3.fromRGB(140, 110, 210),
    CustomFogStart = 0,
    CustomFogEnd = 650,
    TimeEnabled = false,
    ClockTime = 14,
    SkyboxPreset = "Default",
    LowTexturesEnabled = false,
    DisableParticles = false,
    DisablePostEffects = false,
    DisableReflections = false,
    VibranceEnabled = false,
    VibranceSaturation = 0.45,
    VibranceContrast = 0.15,
    VibranceBrightness = 0,
    VibranceTint = Color3.fromRGB(255, 255, 255),
    CustomBloomEnabled = false,
    CustomBloomIntensity = 0.65,
    CustomBloomSize = 24,
    CustomBloomThreshold = 1.2,
    SelfChamsEnabled = false,
    SelfChamsRainbow = false,
    SelfChamsFillColor = Color3.fromRGB(153, 69, 255),
    SelfChamsFillTransparency = 0.55,
    SelfChamsOutlineColor = Color3.fromRGB(255, 255, 255),

    -- Misc
    ThirdPersonEnabled = false,
    ThirdPersonDistance = 12,
    CameraOffsetEnabled = false,
    CameraOffsetX = 0,
    CameraOffsetY = 0,
    NoclipEnabled = false,

    -- UI
    ShowWatermark = true,
    ShowKeybinds = true,
}

--// =========================================================================
--// CUSTOM SOLANA THEME & WINDOW
--// =========================================================================
if type(ThemeManager.BuiltInThemes) == "table" then
    ThemeManager.BuiltInThemes["Solana"] = {
        0,
        {
            FontColor = "f2f2f7",
            MainColor = "14141d",
            AccentColor = "9945ff",
            BackgroundColor = "0c0c12",
            OutlineColor = "2b2b3d",
        },
    }
    ThemeManager.BuiltInThemes["Solana Teal"] = {
        0.5,
        {
            FontColor = "eefdf8",
            MainColor = "11181c",
            AccentColor = "14f195",
            BackgroundColor = "0a0f12",
            OutlineColor = "22333b",
        },
    }
end

local function ApplySolanaPalette()
    Library.FontColor = Color3.fromRGB(242, 242, 247)
    Library.MainColor = Color3.fromRGB(20, 20, 29)
    Library.BackgroundColor = Color3.fromRGB(12, 12, 18)
    Library.AccentColor = Color3.fromRGB(153, 69, 255)
    Library.OutlineColor = Color3.fromRGB(43, 43, 61)
    if type(Library.GetDarkerColor) == "function" then
        Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
    end
    if type(Library.UpdateColorsUsingRegistry) == "function" then
        Library:UpdateColorsUsingRegistry()
    end
end

local Window = Library:CreateWindow({
    Title = "Solana  |  Premium  v2.3",
    Center = true,
    AutoShow = true,
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

ApplySolanaPalette()

Library:SetWatermarkVisibility(Config.ShowWatermark)
Library:SetWatermark("Solana v2.3 | Initializing...")
if Library.KeybindFrame then
    Library.KeybindFrame.Visible = Config.ShowKeybinds
end

local Tabs = {
    Combat = Window:AddTab("Combat"),
    ESP = Window:AddTab("ESP"),
    Visuals = Window:AddTab("Visuals"),
    Misc = Window:AddTab("Misc"),
    Settings = Window:AddTab("UI Settings"),
}

--// =========================================================================
--// COMBAT TAB
--// =========================================================================
local AimbotTabbox = Tabs.Combat:AddLeftTabbox()
local AimMain = AimbotTabbox:AddTab("Aimbot")
local AimFOVTab = AimbotTabbox:AddTab("FOV & Lead")

AimMain:AddToggle("AimbotEnabled", {
    Text = "Enable Aimbot",
    Default = false,
    Tooltip = "Locks onto the closest valid target inside the FOV circle.",
    Callback = function(v) Config.AimbotEnabled = v end,
}):AddKeyPicker("AimbotKey", {
    Default = "MB2",
    Mode = "Hold",
    Text = "Aimbot",
    NoUI = false,
})

AimMain:AddDropdown("AimbotMode", {
    Values = { "Camera", "Mouse" },
    Default = 1,
    Multi = false,
    Text = "Aim Mode",
    Tooltip = "Camera uses smooth CFrame lerping; Mouse uses mousemoverel.",
    Callback = function(v)
        if v == "Mouse" and not HasMouseMove then
            Library:Notify("Executor lacks mousemoverel; using Camera mode.", 3)
            Config.AimbotMode = "Camera"
            return
        end
        Config.AimbotMode = v
    end,
})

AimMain:AddDropdown("AimbotPart", {
    Values = { "Head", "HumanoidRootPart", "Torso", "LowerTorso", "Closest Part" },
    Default = 1,
    Multi = false,
    Text = "Target Part",
    Callback = function(v) Config.AimbotPart = v end,
})

AimMain:AddDropdown("AimbotOrigin", {
    Values = { "Center", "Mouse" },
    Default = 1,
    Multi = false,
    Text = "FOV Origin",
    Callback = function(v) Config.AimbotOrigin = v end,
})

AimMain:AddToggle("AimbotTeamCheck", {
    Text = "Team Check",
    Default = true,
    Callback = function(v) Config.AimbotTeamCheck = v end,
})

AimMain:AddToggle("AimbotVisibleCheck", {
    Text = "Visible Check",
    Default = false,
    Tooltip = "Ignores targets behind solid walls.",
    Callback = function(v) Config.AimbotVisibleCheck = v end,
})

AimMain:AddToggle("AimbotSticky", {
    Text = "Sticky Target",
    Default = true,
    Tooltip = "Stays locked onto your current target while holding the aim key.",
    Callback = function(v) Config.AimbotSticky = v end,
})

AimMain:AddSlider("AimbotSmoothness", {
    Text = "Smoothness",
    Default = 5,
    Min = 1,
    Max = 20,
    Rounding = 1,
    Tooltip = "1 = instant snap, higher = smoother FPS-independent tracking.",
    Callback = function(v) Config.AimbotSmoothness = v end,
})

AimFOVTab:AddToggle("ShowAimbotFOV", {
    Text = "Show FOV Circle",
    Default = false,
    Callback = function(v) Config.ShowAimbotFOV = v end,
}):AddColorPicker("AimbotFOVColor", {
    Default = Config.AimbotFOVColor,
    Title = "Aimbot FOV Color",
    Callback = function(v) Config.AimbotFOVColor = v end,
})

AimFOVTab:AddToggle("AimbotFOVFilled", {
    Text = "Filled FOV Circle",
    Default = false,
    Callback = function(v) Config.AimbotFOVFilled = v end,
})

AimFOVTab:AddToggle("ShowTargetLine", {
    Text = "Target Snapline",
    Default = false,
    Callback = function(v) Config.ShowTargetLine = v end,
}):AddColorPicker("TargetLineColor", {
    Default = Config.TargetLineColor,
    Title = "Target Line Color",
    Callback = function(v) Config.TargetLineColor = v end,
})

AimFOVTab:AddSlider("AimbotFOV", {
    Text = "FOV Radius",
    Default = 150,
    Min = 20,
    Max = 700,
    Rounding = 0,
    Suffix = "px",
    Callback = function(v) Config.AimbotFOV = v end,
})

AimFOVTab:AddSlider("AimbotMaxDistance", {
    Text = "Max Distance",
    Default = 1500,
    Min = 50,
    Max = 5000,
    Rounding = 0,
    Suffix = "m",
    Callback = function(v) Config.AimbotMaxDistance = v end,
})

AimFOVTab:AddToggle("AimbotPrediction", {
    Text = "Velocity Prediction",
    Default = false,
    Tooltip = "Leads moving targets based on AssemblyLinearVelocity.",
    Callback = function(v) Config.AimbotPrediction = v end,
})

AimFOVTab:AddSlider("AimbotPredictionAmount", {
    Text = "Prediction Factor",
    Default = 0.13,
    Min = 0.01,
    Max = 0.5,
    Rounding = 2,
    Callback = function(v) Config.AimbotPredictionAmount = v end,
})

local CombatRight = Tabs.Combat:AddRightTabbox()
local SilentTab = CombatRight:AddTab("Silent Aim")
local AntiAimTab = CombatRight:AddTab("Anti-Aim")

SilentTab:AddToggle("SilentAimEnabled", {
    Text = "Enable Silent Aim",
    Default = false,
    Tooltip = "Redirects Raycast, FindPartOnRay, and Mouse.Hit/Target to the target.",
    Callback = function(v)
        if v and not HasHooks then
            Library:Notify("Executor lacks hookmetamethod; Silent Aim unavailable.", 4)
        end
        Config.SilentAimEnabled = v
    end,
}):AddKeyPicker("SilentAimKey", {
    Default = "None",
    Mode = "Toggle",
    Text = "Silent Aim",
    Callback = function(v)
        if Options.SilentAimKey.Value ~= "None" then
            Toggles.SilentAimEnabled:SetValue(v)
        end
    end,
})

SilentTab:AddDropdown("SilentAimPart", {
    Values = { "Head", "HumanoidRootPart", "Torso", "LowerTorso", "Closest Part", "Random" },
    Default = 1,
    Multi = false,
    Text = "Target Part",
    Callback = function(v) Config.SilentAimPart = v end,
})

SilentTab:AddDropdown("SilentAimOrigin", {
    Values = { "Center", "Mouse" },
    Default = 1,
    Multi = false,
    Text = "FOV Origin",
    Callback = function(v) Config.SilentAimOrigin = v end,
})

SilentTab:AddToggle("SilentAimTeamCheck", {
    Text = "Team Check",
    Default = true,
    Callback = function(v) Config.SilentAimTeamCheck = v end,
})

SilentTab:AddToggle("SilentAimVisibleCheck", {
    Text = "Visible Check",
    Default = false,
    Callback = function(v) Config.SilentAimVisibleCheck = v end,
})

SilentTab:AddToggle("SilentAimFullRange", {
    Text = "Extend Ray Range",
    Default = false,
    Tooltip = "Preserves original ray distance when off; extends to 2000 studs when on.",
    Callback = function(v) Config.SilentAimFullRange = v end,
})

SilentTab:AddToggle("ShowSilentFOV", {
    Text = "Show Silent FOV",
    Default = false,
    Callback = function(v) Config.ShowSilentFOV = v end,
}):AddColorPicker("SilentFOVColor", {
    Default = Config.SilentFOVColor,
    Title = "Silent FOV Color",
    Callback = function(v) Config.SilentFOVColor = v end,
})

SilentTab:AddSlider("SilentAimFOV", {
    Text = "Silent FOV",
    Default = 180,
    Min = 20,
    Max = 700,
    Rounding = 0,
    Suffix = "px",
    Callback = function(v) Config.SilentAimFOV = v end,
})

SilentTab:AddSlider("SilentAimMaxDistance", {
    Text = "Max Distance",
    Default = 1500,
    Min = 50,
    Max = 5000,
    Rounding = 0,
    Suffix = "m",
    Callback = function(v) Config.SilentAimMaxDistance = v end,
})

SilentTab:AddSlider("SilentAimHitChance", {
    Text = "Hit Chance",
    Default = 100,
    Min = 1,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Callback = function(v) Config.SilentAimHitChance = v end,
})

SilentTab:AddToggle("SilentAimPrediction", {
    Text = "Velocity Prediction",
    Default = false,
    Callback = function(v) Config.SilentAimPrediction = v end,
})

SilentTab:AddSlider("SilentAimPredictionAmount", {
    Text = "Prediction Factor",
    Default = 0.13,
    Min = 0.01,
    Max = 0.5,
    Rounding = 2,
    Callback = function(v) Config.SilentAimPredictionAmount = v end,
})

AntiAimTab:AddToggle("AntiAimEnabled", {
    Text = "Enable Anti-Aim",
    Default = false,
    Tooltip = "Modifies character yaw orientation without breaking movement.",
    Callback = function(v)
        Config.AntiAimEnabled = v
        if not v then
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.AutoRotate = true end
        end
    end,
}):AddKeyPicker("AntiAimKey", {
    Default = "None",
    Mode = "Toggle",
    Text = "Anti-Aim",
    Callback = function(v)
        if Options.AntiAimKey.Value ~= "None" then
            Toggles.AntiAimEnabled:SetValue(v)
        end
    end,
})

AntiAimTab:AddDropdown("AntiAimMode", {
    Values = { "Spinbot", "Jitter", "Backwards", "Random", "Static" },
    Default = 1,
    Multi = false,
    Text = "Yaw Mode",
    Callback = function(v) Config.AntiAimMode = v end,
})

AntiAimTab:AddSlider("AntiAimSpeed", {
    Text = "Spin Speed",
    Default = 30,
    Min = 5,
    Max = 120,
    Rounding = 0,
    Suffix = "°/f",
    Callback = function(v) Config.AntiAimSpeed = v end,
})

AntiAimTab:AddSlider("AntiAimJitterAngle", {
    Text = "Jitter Angle",
    Default = 90,
    Min = 15,
    Max = 180,
    Rounding = 0,
    Suffix = "°",
    Callback = function(v) Config.AntiAimJitterAngle = v end,
})

AntiAimTab:AddSlider("AntiAimYawOffset", {
    Text = "Static / Base Yaw",
    Default = 180,
    Min = -180,
    Max = 180,
    Rounding = 0,
    Suffix = "°",
    Callback = function(v) Config.AntiAimYawOffset = v end,
})

--// =========================================================================
--// ESP TAB
--// =========================================================================
local ESPLeft = Tabs.ESP:AddLeftTabbox()
local ESPPlayers = ESPLeft:AddTab("Players")
local ESPStyle = ESPLeft:AddTab("Style & Extras")

ESPPlayers:AddToggle("ESPEnabled", {
    Text = "Enable ESP",
    Default = false,
    Callback = function(v) Config.ESPEnabled = v end,
})

ESPPlayers:AddToggle("ESPTeamCheck", {
    Text = "Enemy Only (Team Check)",
    Default = true,
    Callback = function(v) Config.ESPTeamCheck = v end,
})

ESPPlayers:AddToggle("ESPShowTeam", {
    Text = "Show Team (Team Color)",
    Default = false,
    Callback = function(v) Config.ESPShowTeam = v end,
}):AddColorPicker("ESPTeamColor", {
    Default = Config.ESPTeamColor,
    Title = "Team Color",
    Callback = function(v) Config.ESPTeamColor = v end,
})

ESPPlayers:AddDropdown("ESPBoxStyle", {
    Values = { "Corner", "Full", "None" },
    Default = 1,
    Multi = false,
    Text = "Box Style",
    Callback = function(v) Config.ESPBoxStyle = v end,
})

ESPPlayers:AddLabel("Enemy Box Color"):AddColorPicker("ESPBoxColor", {
    Default = Config.ESPBoxColor,
    Title = "Enemy Box Color",
    Callback = function(v) Config.ESPBoxColor = v end,
})

ESPPlayers:AddLabel("Locked Target Color"):AddColorPicker("ESPTargetColor", {
    Default = Config.ESPTargetColor,
    Title = "Locked Target Color",
    Callback = function(v) Config.ESPTargetColor = v end,
})

ESPPlayers:AddToggle("ESPBoxFill", {
    Text = "Box Fill",
    Default = false,
    Callback = function(v) Config.ESPBoxFill = v end,
})

ESPPlayers:AddSlider("ESPBoxFillTransparency", {
    Text = "Fill Opacity",
    Default = 0.18,
    Min = 0.05,
    Max = 0.7,
    Rounding = 2,
    Callback = function(v) Config.ESPBoxFillTransparency = v end,
})

ESPPlayers:AddToggle("ESPHealthBar", {
    Text = "Health Bar",
    Default = true,
    Callback = function(v) Config.ESPHealthBar = v end,
})

ESPPlayers:AddToggle("ESPHealthText", {
    Text = "Health Number (When Hurt)",
    Default = true,
    Callback = function(v) Config.ESPHealthText = v end,
})

ESPPlayers:AddToggle("ESPNames", {
    Text = "Names",
    Default = true,
    Callback = function(v) Config.ESPNames = v end,
})

ESPPlayers:AddToggle("ESPDistance", {
    Text = "Distance",
    Default = true,
    Callback = function(v) Config.ESPDistance = v end,
})

ESPPlayers:AddToggle("ESPWeapon", {
    Text = "Weapon / Tool",
    Default = true,
    Callback = function(v) Config.ESPWeapon = v end,
})

ESPPlayers:AddToggle("ESPFlags", {
    Text = "CS:GO Flags (AIR / FF / LOCK)",
    Default = true,
    Callback = function(v) Config.ESPFlags = v end,
})

ESPStyle:AddToggle("ESPDisplayNames", {
    Text = "Use Display Names",
    Default = false,
    Callback = function(v) Config.ESPDisplayNames = v end,
})

ESPStyle:AddToggle("ESPUppercase", {
    Text = "Uppercase Text",
    Default = false,
    Callback = function(v) Config.ESPUppercase = v end,
})

ESPStyle:AddDropdown("ESPFont", {
    Values = { "Plex", "Monospace", "UI", "System" },
    Default = 1,
    Multi = false,
    Text = "ESP Font",
    Callback = function(v) Config.ESPFont = v end,
})

ESPStyle:AddSlider("ESPTextSize", {
    Text = "Text Size",
    Default = 13,
    Min = 10,
    Max = 18,
    Rounding = 0,
    Callback = function(v) Config.ESPTextSize = v end,
})

ESPStyle:AddSlider("ESPMaxDistance", {
    Text = "Max Distance",
    Default = 2000,
    Min = 100,
    Max = 5000,
    Rounding = 0,
    Suffix = "m",
    Callback = function(v) Config.ESPMaxDistance = v end,
})

ESPStyle:AddToggle("ESPSkeleton", {
    Text = "Skeleton ESP (R6/R15)",
    Default = false,
    Callback = function(v) Config.ESPSkeleton = v end,
}):AddColorPicker("ESPSkeletonColor", {
    Default = Config.ESPSkeletonColor,
    Title = "Skeleton Color",
    Callback = function(v) Config.ESPSkeletonColor = v end,
})

ESPStyle:AddToggle("ESPSkeletonOutline", {
    Text = "Skeleton Outline",
    Default = true,
    Callback = function(v) Config.ESPSkeletonOutline = v end,
})

ESPStyle:AddSlider("ESPSkeletonThickness", {
    Text = "Skeleton Thickness",
    Default = 1.2,
    Min = 1,
    Max = 3,
    Rounding = 1,
    Callback = function(v) Config.ESPSkeletonThickness = v end,
})

ESPStyle:AddToggle("ESPHeadDot", {
    Text = "Head Dot",
    Default = false,
    Callback = function(v) Config.ESPHeadDot = v end,
}):AddColorPicker("ESPHeadDotColor", {
    Default = Config.ESPHeadDotColor,
    Title = "Head Dot Color",
    Callback = function(v) Config.ESPHeadDotColor = v end,
})

ESPStyle:AddToggle("ESPTracers", {
    Text = "Snaplines / Tracers",
    Default = false,
    Callback = function(v) Config.ESPTracers = v end,
}):AddColorPicker("ESPTracerColor", {
    Default = Config.ESPTracerColor,
    Title = "Tracer Color",
    Callback = function(v) Config.ESPTracerColor = v end,
})

ESPStyle:AddDropdown("ESPTracerOrigin", {
    Values = { "Bottom", "Center", "Top", "Mouse" },
    Default = 1,
    Multi = false,
    Text = "Tracer Origin",
    Callback = function(v) Config.ESPTracerOrigin = v end,
})

ESPStyle:AddToggle("ESPOffscreen", {
    Text = "Off-Screen Arrows",
    Default = false,
    Tooltip = "Draws directional arrows toward off-screen enemies.",
    Callback = function(v) Config.ESPOffscreen = v end,
}):AddColorPicker("ESPOffscreenColor", {
    Default = Config.ESPOffscreenColor,
    Title = "Arrow Color",
    Callback = function(v) Config.ESPOffscreenColor = v end,
})

ESPStyle:AddSlider("ESPOffscreenRadius", {
    Text = "Arrow Radius",
    Default = 220,
    Min = 80,
    Max = 450,
    Rounding = 0,
    Suffix = "px",
    Callback = function(v) Config.ESPOffscreenRadius = v end,
})

ESPStyle:AddSlider("ESPOffscreenSize", {
    Text = "Arrow Size",
    Default = 12,
    Min = 6,
    Max = 24,
    Rounding = 0,
    Callback = function(v) Config.ESPOffscreenSize = v end,
})

local ESPRight = Tabs.ESP:AddRightTabbox()
local RoleTab = ESPRight:AddTab("Role ESP")
local ChamsTab = ESPRight:AddTab("Chams")
local CrosshairTab = ESPRight:AddTab("Crosshair")

local RoleAlertCache = {}
local ForceRoleRefresh = false

RoleTab:AddToggle("RoleESPEnabled", {
    Text = "Enable Role ESP",
    Default = false,
    Tooltip = "Detects Murderer/Sheriff/Innocent/Teams via attributes, teams, tools & holsters.",
    Callback = function(v)
        Config.RoleESPEnabled = v
        if v then
            ForceRoleRefresh = true
        else
            table.clear(RoleAlertCache)
        end
    end,
})

RoleTab:AddDropdown("RoleDetectionMode", {
    Values = { "Auto (All)", "Tools & Backpack", "Attributes & Values", "Teams Only" },
    Default = 1,
    Multi = false,
    Text = "Detection Mode",
    Callback = function(v)
        Config.RoleDetectionMode = v
        ForceRoleRefresh = true
    end,
})

RoleTab:AddDropdown("RoleLabelPosition", {
    Values = { "Above Name", "Below Box", "Right Flag" },
    Default = 1,
    Multi = false,
    Text = "Label Placement",
    Callback = function(v) Config.RoleLabelPosition = v end,
})

RoleTab:AddToggle("RoleBoxes", {
    Text = "Draw Role Boxes",
    Default = true,
    Tooltip = "Draws boxes on players with Role ESP even if main Enable ESP is off.",
    Callback = function(v) Config.RoleBoxes = v end,
})

RoleTab:AddToggle("RoleChams", {
    Text = "Draw Role Chams (Highlights)",
    Default = true,
    Tooltip = "Highlights detected roles through walls even if main Chams is off.",
    Callback = function(v) Config.RoleChams = v end,
})

RoleTab:AddToggle("RoleDistance", {
    Text = "Show Distance",
    Default = true,
    Callback = function(v) Config.RoleDistance = v end,
})

RoleTab:AddToggle("RoleColorOverride", {
    Text = "Color ESP by Role",
    Default = true,
    Tooltip = "Applies the role color to Boxes, Skeleton, Head Dot, Tracers & Arrows.",
    Callback = function(v) Config.RoleColorOverride = v end,
})

RoleTab:AddToggle("RoleChamsOverride", {
    Text = "Color Chams by Role",
    Default = true,
    Callback = function(v) Config.RoleChamsOverride = v end,
})

RoleTab:AddToggle("RoleHideInnocents", {
    Text = "Hide Innocents",
    Default = false,
    Tooltip = "Hides ESP & Chams for Innocent/Civilian players so key roles stand out.",
    Callback = function(v) Config.RoleHideInnocents = v end,
})

RoleTab:AddToggle("RoleShowUnassigned", {
    Text = "Tag Unassigned as Innocent",
    Default = false,
    Tooltip = "When off, Innocent tags only show when active roles exist in the server.",
    Callback = function(v)
        Config.RoleShowUnassigned = v
        ForceRoleRefresh = true
    end,
})

RoleTab:AddToggle("RoleIgnoreTeamCheck", {
    Text = "Ignore Lobby Team Check",
    Default = true,
    Tooltip = "Shows roles even if all players share a single round/lobby team.",
    Callback = function(v) Config.RoleIgnoreTeamCheck = v end,
})

RoleTab:AddToggle("RoleNotifyAlerts", {
    Text = "Round Role Notifications",
    Default = false,
    Tooltip = "Notifies once when a Murderer or Sheriff/Hero is detected.",
    Callback = function(v)
        Config.RoleNotifyAlerts = v
        if not v then table.clear(RoleAlertCache) end
    end,
})

RoleTab:AddToggle("DroppedGunESP", {
    Text = "Dropped Gun ESP",
    Default = true,
    Tooltip = "Highlights dropped Sheriff guns / GunDrop pickups in Workspace.",
    Callback = function(v) Config.DroppedGunESP = v end,
}):AddColorPicker("DroppedGunColor", {
    Default = Config.DroppedGunColor,
    Title = "Dropped Gun Color",
    Callback = function(v) Config.DroppedGunColor = v end,
})

RoleTab:AddLabel("Murderer / Killer Color"):AddColorPicker("RoleMurdererColor", {
    Default = Config.RoleMurdererColor,
    Title = "Murderer Color",
    Callback = function(v) Config.RoleMurdererColor = v end,
})

RoleTab:AddLabel("Sheriff / Hero Color"):AddColorPicker("RoleSheriffColor", {
    Default = Config.RoleSheriffColor,
    Title = "Sheriff Color",
    Callback = function(v) Config.RoleSheriffColor = v end,
})

RoleTab:AddLabel("Innocent / Civilian Color"):AddColorPicker("RoleInnocentColor", {
    Default = Config.RoleInnocentColor,
    Title = "Innocent Color",
    Callback = function(v) Config.RoleInnocentColor = v end,
})

RoleTab:AddLabel("Custom / Team Role Color"):AddColorPicker("RoleCustomColor", {
    Default = Config.RoleCustomColor,
    Title = "Custom Role Color",
    Callback = function(v) Config.RoleCustomColor = v end,
})

ChamsTab:AddToggle("ChamsEnabled", {
    Text = "Enable Chams (Highlight)",
    Default = false,
    Tooltip = "Renders up to 30 closest enemies with Roblox Highlight chams.",
    Callback = function(v) Config.ChamsEnabled = v end,
}):AddColorPicker("ChamsFillColor", {
    Default = Config.ChamsFillColor,
    Title = "Chams Fill Color",
    Callback = function(v) Config.ChamsFillColor = v end,
})

ChamsTab:AddToggle("ChamsTeamCheck", {
    Text = "Enemy Only",
    Default = true,
    Callback = function(v) Config.ChamsTeamCheck = v end,
})

ChamsTab:AddToggle("ChamsAlwaysOnTop", {
    Text = "Through Walls (AlwaysOnTop)",
    Default = true,
    Callback = function(v) Config.ChamsAlwaysOnTop = v end,
})

ChamsTab:AddSlider("ChamsFillTransparency", {
    Text = "Fill Transparency",
    Default = 0.65,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(v) Config.ChamsFillTransparency = v end,
})

ChamsTab:AddLabel("Outline Color"):AddColorPicker("ChamsOutlineColor", {
    Default = Config.ChamsOutlineColor,
    Title = "Chams Outline Color",
    Callback = function(v) Config.ChamsOutlineColor = v end,
})

ChamsTab:AddSlider("ChamsOutlineTransparency", {
    Text = "Outline Transparency",
    Default = 0.1,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(v) Config.ChamsOutlineTransparency = v end,
})

CrosshairTab:AddToggle("CrosshairEnabled", {
    Text = "Jewish Crosshair",
    Default = false,
    Tooltip = "6-pointed Star of David crosshair with crisp outline.",
    Callback = function(v) Config.CrosshairEnabled = v end,
}):AddColorPicker("CrosshairColor", {
    Default = Config.CrosshairColor,
    Title = "Crosshair Color",
    Callback = function(v) Config.CrosshairColor = v end,
})

CrosshairTab:AddToggle("CrosshairOutline", {
    Text = "Black Outline",
    Default = true,
    Callback = function(v) Config.CrosshairOutline = v end,
})

CrosshairTab:AddToggle("CrosshairCenterDot", {
    Text = "Center Dot",
    Default = true,
    Callback = function(v) Config.CrosshairCenterDot = v end,
})

CrosshairTab:AddToggle("CrosshairFollowMouse", {
    Text = "Follow Mouse",
    Default = false,
    Callback = function(v) Config.CrosshairFollowMouse = v end,
})

CrosshairTab:AddToggle("CrosshairSpin", {
    Text = "Spin Star",
    Default = true,
    Callback = function(v) Config.CrosshairSpin = v end,
})

CrosshairTab:AddSlider("CrosshairSpinSpeed", {
    Text = "Spin Speed",
    Default = 90,
    Min = -360,
    Max = 360,
    Rounding = 0,
    Suffix = "°/s",
    Callback = function(v) Config.CrosshairSpinSpeed = v end,
})

CrosshairTab:AddToggle("CrosshairPulse", {
    Text = "Pulse / Breathe",
    Default = false,
    Callback = function(v) Config.CrosshairPulse = v end,
})

CrosshairTab:AddToggle("CrosshairRainbow", {
    Text = "Rainbow Color",
    Default = false,
    Callback = function(v) Config.CrosshairRainbow = v end,
})

CrosshairTab:AddSlider("CrosshairSize", {
    Text = "Size",
    Default = 13,
    Min = 5,
    Max = 45,
    Rounding = 0,
    Suffix = "px",
    Callback = function(v) Config.CrosshairSize = v end,
})

CrosshairTab:AddSlider("CrosshairThickness", {
    Text = "Thickness",
    Default = 1.6,
    Min = 1,
    Max = 5,
    Rounding = 1,
    Callback = function(v) Config.CrosshairThickness = v end,
})

--// =========================================================================
--// VISUALS TAB
--// =========================================================================
local function SnapshotLighting()
    if not Config.AmbientEnabled then
        OriginalLighting.Ambient = Lighting.Ambient
        OriginalLighting.OutdoorAmbient = Lighting.OutdoorAmbient
    end
    if not Config.ColorShiftEnabled then
        OriginalLighting.ColorShift_Top = Lighting.ColorShift_Top
        OriginalLighting.ColorShift_Bottom = Lighting.ColorShift_Bottom
    end
    if not Config.FullbrightEnabled then
        OriginalLighting.Brightness = Lighting.Brightness
        OriginalLighting.ExposureCompensation = Lighting.ExposureCompensation
    end
    if not Config.FullbrightEnabled and not Config.NoShadowsEnabled then
        OriginalLighting.GlobalShadows = Lighting.GlobalShadows
    end
    if not Config.TimeEnabled and not Config.FullbrightEnabled then
        OriginalLighting.ClockTime = Lighting.ClockTime
    end
    if not Config.NoFogEnabled and not Config.CustomFogEnabled then
        OriginalLighting.FogEnd = Lighting.FogEnd
        OriginalLighting.FogStart = Lighting.FogStart
        OriginalLighting.FogColor = Lighting.FogColor
    end
    if not Config.DisableReflections then
        OriginalLighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
        OriginalLighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
    end
end

local function ApplyAtmosphereNoFog(enabled)
    if enabled then
        for _, child in ipairs(Lighting:GetChildren()) do
            if child:IsA("Atmosphere") and not SavedAtmospheres[child] then
                SavedAtmospheres[child] = {
                    Density = child.Density,
                    Haze = child.Haze,
                    Glare = child.Glare,
                    Offset = child.Offset,
                }
            end
        end
        for atm in pairs(SavedAtmospheres) do
            if atm and atm.Parent then
                atm.Density = 0
                atm.Haze = 0
                atm.Glare = 0
                atm.Offset = 0
            end
        end
    else
        for atm, vals in pairs(SavedAtmospheres) do
            if atm and atm.Parent then
                atm.Density = vals.Density
                atm.Haze = vals.Haze
                atm.Glare = vals.Glare
                atm.Offset = vals.Offset
            end
        end
        table.clear(SavedAtmospheres)
    end
end

local function ApplyPostEffects(disabled)
    if disabled then
        for _, child in ipairs(Lighting:GetChildren()) do
            if child ~= VibranceEffect and child ~= SolanaBloom and (
                child:IsA("BloomEffect")
                or child:IsA("BlurEffect")
                or child:IsA("DepthOfFieldEffect")
                or child:IsA("SunRaysEffect")
            ) then
                if SavedPostEffects[child] == nil then
                    SavedPostEffects[child] = child.Enabled
                end
                child.Enabled = false
            end
        end
    else
        for eff, wasEnabled in pairs(SavedPostEffects) do
            if eff and eff.Parent then
                eff.Enabled = wasEnabled
            end
        end
        table.clear(SavedPostEffects)
    end
end

local function ApplySkyboxPreset(preset)
    if preset == "Default" then
        if SolanaSky then
            pcall(function() SolanaSky:Destroy() end)
            SolanaSky = nil
        end
        for sky, origParent in pairs(SavedSkies) do
            if sky then
                pcall(function() sky.Parent = origParent or Lighting end)
            end
        end
        table.clear(SavedSkies)
        return
    end

    for _, child in ipairs(Lighting:GetChildren()) do
        if child:IsA("Sky") and child ~= SolanaSky then
            SavedSkies[child] = child.Parent
            child.Parent = nil
        end
    end

    if not SolanaSky or not SolanaSky.Parent then
        SolanaSky = Instance.new("Sky")
        SolanaSky.Name = "SolanaSky"
        SolanaSky.Parent = Lighting
    end

    local blank = "rbxassetid://0"
    SolanaSky.SkyboxBk = blank
    SolanaSky.SkyboxDn = blank
    SolanaSky.SkyboxFt = blank
    SolanaSky.SkyboxLf = blank
    SolanaSky.SkyboxRt = blank
    SolanaSky.SkyboxUp = blank

    if preset == "Void Black" then
        SolanaSky.StarCount = 0
        SolanaSky.CelestialBodiesShown = false
    elseif preset == "Starfield Night" then
        SolanaSky.StarCount = 5000
        SolanaSky.CelestialBodiesShown = true
    elseif preset == "Deep Space" then
        SolanaSky.StarCount = 2200
        SolanaSky.CelestialBodiesShown = false
    end
end

local function StripObjectTextures(obj)
    if obj:IsA("BasePart") then
        if Config.LowTexturesEnabled then
            if SavedMaterials[obj] == nil then
                SavedMaterials[obj] = obj.Material
            end
            obj.Material = Enum.Material.SmoothPlastic
            if SavedShadows[obj] == nil then
                SavedShadows[obj] = obj.CastShadow
            end
            obj.CastShadow = false
        end
    elseif obj:IsA("Texture") or obj:IsA("Decal") then
        if Config.LowTexturesEnabled and obj.Transparency < 1 then
            if SavedDecals[obj] == nil then
                SavedDecals[obj] = obj.Transparency
            end
            obj.Transparency = 1
        end
    elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
        if Config.DisableParticles then
            if SavedParticles[obj] == nil then
                SavedParticles[obj] = obj.Enabled
            end
            obj.Enabled = false
        end
    end
end

local function ApplyLowTextures(enabled)
    if enabled then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            StripObjectTextures(obj)
        end
    else
        for obj, mat in pairs(SavedMaterials) do
            if obj and obj.Parent then obj.Material = mat end
        end
        for obj, tr in pairs(SavedDecals) do
            if obj and obj.Parent then obj.Transparency = tr end
        end
        for obj, sh in pairs(SavedShadows) do
            if obj and obj.Parent then obj.CastShadow = sh end
        end
        table.clear(SavedMaterials)
        table.clear(SavedDecals)
        table.clear(SavedShadows)
    end
end

local function ApplyDisableParticles(enabled)
    if enabled then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            StripObjectTextures(obj)
        end
    else
        for obj, wasEnabled in pairs(SavedParticles) do
            if obj and obj.Parent then obj.Enabled = wasEnabled end
        end
        table.clear(SavedParticles)
    end
end

Track(Workspace.DescendantAdded:Connect(function(obj)
    if Config.LowTexturesEnabled or Config.DisableParticles then
        StripObjectTextures(obj)
    end
end))

Track(Lighting.ChildAdded:Connect(function(child)
    if Config.NoFogEnabled and child:IsA("Atmosphere") then
        ApplyAtmosphereNoFog(true)
    elseif Config.DisablePostEffects and child ~= VibranceEffect and child ~= SolanaBloom then
        ApplyPostEffects(true)
    elseif Config.SkyboxPreset ~= "Default" and child:IsA("Sky") and child ~= SolanaSky then
        SavedSkies[child] = child.Parent
        task.defer(function()
            if Config.SkyboxPreset ~= "Default" and child and child.Parent == Lighting then
                child.Parent = nil
            end
        end)
    end
end))

local VisualLeft = Tabs.Visuals:AddLeftTabbox()
local CameraTab = VisualLeft:AddTab("Camera & View")
local WorldTab = VisualLeft:AddTab("World & Sky")

CameraTab:AddToggle("FOVChangerEnabled", {
    Text = "FOV Changer",
    Default = false,
    Callback = function(v)
        if v and not Config.FOVChangerEnabled and GetCamera() then
            OriginalFOV = GetCamera().FieldOfView
        end
        Config.FOVChangerEnabled = v
        if not v and not Config.FOVZoomEnabled and GetCamera() then
            GetCamera().FieldOfView = OriginalFOV
        end
    end,
})

CameraTab:AddSlider("CameraFOV", {
    Text = "Field of View",
    Default = 95,
    Min = 40,
    Max = 120,
    Rounding = 0,
    Suffix = "°",
    Callback = function(v) Config.CameraFOV = v end,
})

CameraTab:AddToggle("FOVZoomEnabled", {
    Text = "Zoom Key (ADS)",
    Default = false,
    Tooltip = "Hold key to zoom camera FOV in smoothly.",
    Callback = function(v)
        Config.FOVZoomEnabled = v
        if not v and not Config.FOVChangerEnabled and GetCamera() then
            GetCamera().FieldOfView = OriginalFOV
        end
    end,
}):AddKeyPicker("FOVZoomKey", {
    Default = "C",
    Mode = "Hold",
    Text = "FOV Zoom",
    NoUI = false,
})

CameraTab:AddSlider("FOVZoomAmount", {
    Text = "Zoom FOV",
    Default = 35,
    Min = 15,
    Max = 70,
    Rounding = 0,
    Suffix = "°",
    Callback = function(v) Config.FOVZoomAmount = v end,
})

CameraTab:AddDivider()

CameraTab:AddToggle("AspectRatioEnabled", {
    Text = "Aspect Ratio (Stretch Res)",
    Default = false,
    Tooltip = "Stretches camera vertical projection like 4:3 stretched.",
    Callback = function(v) Config.AspectRatioEnabled = v end,
})

CameraTab:AddSlider("AspectRatioValue", {
    Text = "Aspect Ratio",
    Default = 0.85,
    Min = 0.50,
    Max = 1.50,
    Rounding = 2,
    Callback = function(v) Config.AspectRatioValue = v end,
})

WorldTab:AddToggle("AmbientEnabled", {
    Text = "Custom Ambient",
    Default = false,
    Callback = function(v)
        if v and not Config.AmbientEnabled then
            OriginalLighting.Ambient = Lighting.Ambient
            OriginalLighting.OutdoorAmbient = Lighting.OutdoorAmbient
        end
        Config.AmbientEnabled = v
        if not v then
            Lighting.Ambient = OriginalLighting.Ambient
            Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
        end
    end,
}):AddColorPicker("AmbientColor", {
    Default = Config.AmbientColor,
    Title = "Indoor Ambient",
    Callback = function(v) Config.AmbientColor = v end,
})

WorldTab:AddLabel("Outdoor Ambient"):AddColorPicker("OutdoorAmbientColor", {
    Default = Config.OutdoorAmbientColor,
    Title = "Outdoor Ambient",
    Callback = function(v) Config.OutdoorAmbientColor = v end,
})

WorldTab:AddToggle("ColorShiftEnabled", {
    Text = "ColorShift Tint",
    Default = false,
    Tooltip = "Tints highlights and shadowed surfaces for stylized atmosphere.",
    Callback = function(v)
        if v and not Config.ColorShiftEnabled then
            OriginalLighting.ColorShift_Top = Lighting.ColorShift_Top
            OriginalLighting.ColorShift_Bottom = Lighting.ColorShift_Bottom
        end
        Config.ColorShiftEnabled = v
        if not v then
            Lighting.ColorShift_Top = OriginalLighting.ColorShift_Top
            Lighting.ColorShift_Bottom = OriginalLighting.ColorShift_Bottom
        end
    end,
}):AddColorPicker("ColorShiftTop", {
    Default = Config.ColorShiftTop,
    Title = "ColorShift Top",
    Callback = function(v) Config.ColorShiftTop = v end,
})

WorldTab:AddLabel("ColorShift Bottom"):AddColorPicker("ColorShiftBottom", {
    Default = Config.ColorShiftBottom,
    Title = "ColorShift Bottom",
    Callback = function(v) Config.ColorShiftBottom = v end,
})

WorldTab:AddToggle("FullbrightEnabled", {
    Text = "Fullbright",
    Default = false,
    Callback = function(v)
        if v and not Config.FullbrightEnabled then
            SnapshotLighting()
        end
        Config.FullbrightEnabled = v
        if not v then
            Lighting.Brightness = OriginalLighting.Brightness
            if not Config.TimeEnabled then
                Lighting.ClockTime = OriginalLighting.ClockTime
            end
            if not Config.NoShadowsEnabled then
                Lighting.GlobalShadows = OriginalLighting.GlobalShadows
            end
            Lighting.ExposureCompensation = OriginalLighting.ExposureCompensation
        end
    end,
})

WorldTab:AddSlider("FullbrightBrightness", {
    Text = "Brightness",
    Default = 2.2,
    Min = 1,
    Max = 5,
    Rounding = 1,
    Callback = function(v) Config.FullbrightBrightness = v end,
})

WorldTab:AddToggle("NoShadowsEnabled", {
    Text = "Disable Shadows",
    Default = false,
    Callback = function(v)
        if v and not Config.NoShadowsEnabled and not Config.FullbrightEnabled then
            OriginalLighting.GlobalShadows = Lighting.GlobalShadows
        end
        Config.NoShadowsEnabled = v
        if not v and not Config.FullbrightEnabled then
            Lighting.GlobalShadows = OriginalLighting.GlobalShadows
        end
    end,
})

WorldTab:AddToggle("NoFogEnabled", {
    Text = "No Fog (+ Atmosphere)",
    Default = false,
    Tooltip = "Removes legacy FogEnd/FogStart and modern Lighting.Atmosphere haze.",
    Callback = function(v)
        if v and not Config.NoFogEnabled and not Config.CustomFogEnabled then
            OriginalLighting.FogEnd = Lighting.FogEnd
            OriginalLighting.FogStart = Lighting.FogStart
        end
        Config.NoFogEnabled = v
        ApplyAtmosphereNoFog(v)
        if not v and not Config.CustomFogEnabled then
            Lighting.FogEnd = OriginalLighting.FogEnd
            Lighting.FogStart = OriginalLighting.FogStart
        end
    end,
})

WorldTab:AddToggle("CustomFogEnabled", {
    Text = "Custom Fog",
    Default = false,
    Tooltip = "Applies custom fog color and range (overridden if No Fog is on).",
    Callback = function(v)
        if v and not Config.CustomFogEnabled and not Config.NoFogEnabled then
            OriginalLighting.FogEnd = Lighting.FogEnd
            OriginalLighting.FogStart = Lighting.FogStart
            OriginalLighting.FogColor = Lighting.FogColor
        end
        Config.CustomFogEnabled = v
        if not v and not Config.NoFogEnabled then
            Lighting.FogEnd = OriginalLighting.FogEnd
            Lighting.FogStart = OriginalLighting.FogStart
            Lighting.FogColor = OriginalLighting.FogColor
        end
    end,
}):AddColorPicker("CustomFogColor", {
    Default = Config.CustomFogColor,
    Title = "Fog Color",
    Callback = function(v) Config.CustomFogColor = v end,
})

WorldTab:AddSlider("CustomFogStart", {
    Text = "Fog Start",
    Default = 0,
    Min = 0,
    Max = 500,
    Rounding = 0,
    Callback = function(v) Config.CustomFogStart = v end,
})

WorldTab:AddSlider("CustomFogEnd", {
    Text = "Fog End",
    Default = 650,
    Min = 50,
    Max = 2500,
    Rounding = 0,
    Callback = function(v) Config.CustomFogEnd = v end,
})

WorldTab:AddToggle("TimeEnabled", {
    Text = "Override Time of Day",
    Default = false,
    Callback = function(v)
        if v and not Config.TimeEnabled then
            OriginalLighting.ClockTime = Lighting.ClockTime
        end
        Config.TimeEnabled = v
        if not v and not Config.FullbrightEnabled then
            Lighting.ClockTime = OriginalLighting.ClockTime
        end
    end,
})

WorldTab:AddSlider("ClockTime", {
    Text = "Clock Time",
    Default = 14,
    Min = 0,
    Max = 24,
    Rounding = 1,
    Suffix = "h",
    Callback = function(v) Config.ClockTime = v end,
})

WorldTab:AddDropdown("SkyboxPreset", {
    Values = { "Default", "Void Black", "Starfield Night", "Deep Space" },
    Default = 1,
    Multi = false,
    Text = "Skybox Changer",
    Callback = function(v)
        Config.SkyboxPreset = v
        ApplySkyboxPreset(v)
    end,
})

local VisualRight = Tabs.Visuals:AddRightTabbox()
local GraphicsBox = VisualRight:AddTab("Graphics & Vibrance")
local SelfPresetsTab = VisualRight:AddTab("Self & Presets")

GraphicsBox:AddToggle("LowTexturesEnabled", {
    Text = "Low Textures (FPS Boost)",
    Default = false,
    Tooltip = "SmoothPlastic materials, hides decals/textures, disables part shadows.",
    Callback = function(v)
        Config.LowTexturesEnabled = v
        ApplyLowTextures(v)
    end,
})

GraphicsBox:AddToggle("DisableParticles", {
    Text = "Disable Particles & Trails",
    Default = false,
    Callback = function(v)
        Config.DisableParticles = v
        ApplyDisableParticles(v)
    end,
})

GraphicsBox:AddToggle("DisablePostEffects", {
    Text = "Disable Game Blur / Bloom / Rays",
    Default = false,
    Callback = function(v)
        Config.DisablePostEffects = v
        ApplyPostEffects(v)
    end,
})

GraphicsBox:AddToggle("DisableReflections", {
    Text = "Disable Environment Reflections",
    Default = false,
    Tooltip = "Zeroes EnvironmentDiffuseScale and EnvironmentSpecularScale.",
    Callback = function(v)
        if v and not Config.DisableReflections then
            OriginalLighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
            OriginalLighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
        end
        Config.DisableReflections = v
        if not v then
            Lighting.EnvironmentDiffuseScale = OriginalLighting.EnvironmentDiffuseScale
            Lighting.EnvironmentSpecularScale = OriginalLighting.EnvironmentSpecularScale
        end
    end,
})

GraphicsBox:AddDivider()

GraphicsBox:AddToggle("VibranceEnabled", {
    Text = "Vibrance",
    Default = false,
    Callback = function(v)
        Config.VibranceEnabled = v
        VibranceEffect.Enabled = v
    end,
}):AddColorPicker("VibranceTint", {
    Default = Config.VibranceTint,
    Title = "Color Tint",
    Callback = function(v)
        Config.VibranceTint = v
        VibranceEffect.TintColor = v
    end,
})

GraphicsBox:AddSlider("VibranceSaturation", {
    Text = "Saturation",
    Default = 0.45,
    Min = -1,
    Max = 2,
    Rounding = 2,
    Callback = function(v)
        Config.VibranceSaturation = v
        VibranceEffect.Saturation = v
    end,
})

GraphicsBox:AddSlider("VibranceContrast", {
    Text = "Contrast",
    Default = 0.15,
    Min = -0.5,
    Max = 1,
    Rounding = 2,
    Callback = function(v)
        Config.VibranceContrast = v
        VibranceEffect.Contrast = v
    end,
})

GraphicsBox:AddSlider("VibranceBrightness", {
    Text = "Exposure Brightness",
    Default = 0,
    Min = -0.5,
    Max = 0.5,
    Rounding = 2,
    Callback = function(v)
        Config.VibranceBrightness = v
        VibranceEffect.Brightness = v
    end,
})

GraphicsBox:AddDivider()

GraphicsBox:AddToggle("CustomBloomEnabled", {
    Text = "Custom Bloom Glow",
    Default = false,
    Callback = function(v)
        Config.CustomBloomEnabled = v
        SolanaBloom.Enabled = v
    end,
})

GraphicsBox:AddSlider("CustomBloomIntensity", {
    Text = "Bloom Intensity",
    Default = 0.65,
    Min = 0,
    Max = 2,
    Rounding = 2,
    Callback = function(v)
        Config.CustomBloomIntensity = v
        SolanaBloom.Intensity = v
    end,
})

GraphicsBox:AddSlider("CustomBloomSize", {
    Text = "Bloom Size",
    Default = 24,
    Min = 4,
    Max = 56,
    Rounding = 0,
    Callback = function(v)
        Config.CustomBloomSize = v
        SolanaBloom.Size = v
    end,
})

GraphicsBox:AddSlider("CustomBloomThreshold", {
    Text = "Bloom Threshold",
    Default = 1.2,
    Min = 0.5,
    Max = 3,
    Rounding = 2,
    Callback = function(v)
        Config.CustomBloomThreshold = v
        SolanaBloom.Threshold = v
    end,
})

SelfPresetsTab:AddToggle("SelfChamsEnabled", {
    Text = "Self Chams (Highlight)",
    Default = false,
    Callback = function(v)
        Config.SelfChamsEnabled = v
        if not v then SelfHighlight.Enabled = false end
    end,
}):AddColorPicker("SelfChamsFillColor", {
    Default = Config.SelfChamsFillColor,
    Title = "Self Fill Color",
    Callback = function(v) Config.SelfChamsFillColor = v end,
})

SelfPresetsTab:AddLabel("Self Outline Color"):AddColorPicker("SelfChamsOutlineColor", {
    Default = Config.SelfChamsOutlineColor,
    Title = "Self Outline Color",
    Callback = function(v) Config.SelfChamsOutlineColor = v end,
})

SelfPresetsTab:AddSlider("SelfChamsFillTransparency", {
    Text = "Self Fill Transparency",
    Default = 0.55,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(v) Config.SelfChamsFillTransparency = v end,
})

SelfPresetsTab:AddToggle("SelfChamsRainbow", {
    Text = "Rainbow Self Chams",
    Default = false,
    Callback = function(v) Config.SelfChamsRainbow = v end,
})

SelfPresetsTab:AddDivider()

local function ResetAllVisualSettings()
    Toggles.AmbientEnabled:SetValue(false)
    Toggles.ColorShiftEnabled:SetValue(false)
    Toggles.FullbrightEnabled:SetValue(false)
    Toggles.NoShadowsEnabled:SetValue(false)
    Toggles.NoFogEnabled:SetValue(false)
    Toggles.CustomFogEnabled:SetValue(false)
    Toggles.TimeEnabled:SetValue(false)
    Options.SkyboxPreset:SetValue("Default")
    Toggles.LowTexturesEnabled:SetValue(false)
    Toggles.DisableParticles:SetValue(false)
    Toggles.DisablePostEffects:SetValue(false)
    Toggles.DisableReflections:SetValue(false)
    Toggles.VibranceEnabled:SetValue(false)
    Toggles.CustomBloomEnabled:SetValue(false)
end

SelfPresetsTab:AddButton({
    Text = "Preset: Cyber Violet",
    Func = function()
        ResetAllVisualSettings()
        Toggles.AmbientEnabled:SetValue(true)
        Options.AmbientColor:SetValueRGB(Color3.fromRGB(115, 80, 210))
        Options.OutdoorAmbientColor:SetValueRGB(Color3.fromRGB(85, 65, 165))
        Toggles.ColorShiftEnabled:SetValue(true)
        Options.ColorShiftTop:SetValueRGB(Color3.fromRGB(175, 110, 255))
        Options.ColorShiftBottom:SetValueRGB(Color3.fromRGB(45, 25, 95))
        Toggles.TimeEnabled:SetValue(true)
        Options.ClockTime:SetValue(21.5)
        Options.SkyboxPreset:SetValue("Starfield Night")
        Toggles.CustomFogEnabled:SetValue(true)
        Options.CustomFogColor:SetValueRGB(Color3.fromRGB(95, 65, 175))
        Options.CustomFogStart:SetValue(30)
        Options.CustomFogEnd:SetValue(900)
        Toggles.VibranceEnabled:SetValue(true)
        Options.VibranceSaturation:SetValue(0.55)
        Options.VibranceContrast:SetValue(0.2)
        Toggles.CustomBloomEnabled:SetValue(true)
        Options.CustomBloomIntensity:SetValue(0.7)
        Library:Notify("Applied Cyber Violet preset.", 3)
    end,
})

SelfPresetsTab:AddButton({
    Text = "Preset: Midnight Neon",
    Func = function()
        ResetAllVisualSettings()
        Toggles.AmbientEnabled:SetValue(true)
        Options.AmbientColor:SetValueRGB(Color3.fromRGB(60, 150, 185))
        Options.OutdoorAmbientColor:SetValueRGB(Color3.fromRGB(45, 110, 145))
        Toggles.ColorShiftEnabled:SetValue(true)
        Options.ColorShiftTop:SetValueRGB(Color3.fromRGB(40, 235, 185))
        Options.ColorShiftBottom:SetValueRGB(Color3.fromRGB(20, 45, 85))
        Toggles.TimeEnabled:SetValue(true)
        Options.ClockTime:SetValue(0)
        Options.SkyboxPreset:SetValue("Deep Space")
        Toggles.VibranceEnabled:SetValue(true)
        Options.VibranceSaturation:SetValue(0.5)
        Options.VibranceContrast:SetValue(0.25)
        Toggles.CustomBloomEnabled:SetValue(true)
        Library:Notify("Applied Midnight Neon preset.", 3)
    end,
})

SelfPresetsTab:AddButton({
    Text = "Preset: Golden Sunset",
    Func = function()
        ResetAllVisualSettings()
        Toggles.AmbientEnabled:SetValue(true)
        Options.AmbientColor:SetValueRGB(Color3.fromRGB(190, 130, 105))
        Options.OutdoorAmbientColor:SetValueRGB(Color3.fromRGB(165, 110, 95))
        Toggles.ColorShiftEnabled:SetValue(true)
        Options.ColorShiftTop:SetValueRGB(Color3.fromRGB(255, 175, 110))
        Options.ColorShiftBottom:SetValueRGB(Color3.fromRGB(120, 75, 115))
        Toggles.TimeEnabled:SetValue(true)
        Options.ClockTime:SetValue(17.8)
        Toggles.CustomFogEnabled:SetValue(true)
        Options.CustomFogColor:SetValueRGB(Color3.fromRGB(220, 150, 125))
        Options.CustomFogStart:SetValue(50)
        Options.CustomFogEnd:SetValue(1200)
        Toggles.VibranceEnabled:SetValue(true)
        Options.VibranceSaturation:SetValue(0.45)
        Options.VibranceContrast:SetValue(0.15)
        Library:Notify("Applied Golden Sunset preset.", 3)
    end,
})

SelfPresetsTab:AddButton({
    Text = "Preset: Competitive Clear",
    Func = function()
        ResetAllVisualSettings()
        Toggles.FullbrightEnabled:SetValue(true)
        Toggles.NoShadowsEnabled:SetValue(true)
        Toggles.NoFogEnabled:SetValue(true)
        Toggles.LowTexturesEnabled:SetValue(true)
        Toggles.DisableParticles:SetValue(true)
        Toggles.DisablePostEffects:SetValue(true)
        Toggles.DisableReflections:SetValue(true)
        Toggles.VibranceEnabled:SetValue(true)
        Options.VibranceSaturation:SetValue(0.35)
        Options.VibranceContrast:SetValue(0.1)
        Library:Notify("Applied Competitive Clear preset.", 3)
    end,
})

SelfPresetsTab:AddButton({
    Text = "Reset All Visuals",
    Func = function()
        ResetAllVisualSettings()
        Toggles.FOVChangerEnabled:SetValue(false)
        Toggles.FOVZoomEnabled:SetValue(false)
        Toggles.AspectRatioEnabled:SetValue(false)
        Toggles.SelfChamsEnabled:SetValue(false)
        Library:Notify("Reset all visuals to default.", 3)
    end,
})

--// =========================================================================
--// MISC TAB
--// =========================================================================
local MoveBox = Tabs.Misc:AddLeftGroupbox("Camera & Movement")

local LocalNoclipParts = {}
local LocalNoclipConn = nil

local function BindLocalCharacter(char)
    table.clear(SavedCollisions)
    table.clear(LocalNoclipParts)
    if LocalNoclipConn then
        pcall(function() LocalNoclipConn:Disconnect() end)
        LocalNoclipConn = nil
    end
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        if obj:IsA("BasePart") then
            table.insert(LocalNoclipParts, obj)
        end
    end
    LocalNoclipConn = Track(char.DescendantAdded:Connect(function(obj)
        if obj:IsA("BasePart") then
            table.insert(LocalNoclipParts, obj)
        end
    end))
end

local function RestoreCollisions()
    for part, canCollide in pairs(SavedCollisions) do
        if part and part.Parent then
            part.CanCollide = canCollide
        end
    end
    table.clear(SavedCollisions)
end

if LocalPlayer.Character then
    BindLocalCharacter(LocalPlayer.Character)
end
Track(LocalPlayer.CharacterAdded:Connect(BindLocalCharacter))

MoveBox:AddToggle("ThirdPersonEnabled", {
    Text = "Third-Person",
    Default = false,
    Tooltip = "Unlocks LockFirstPerson camera mode and sets third-person zoom distance.",
    Callback = function(v)
        if v and not Config.ThirdPersonEnabled then
            OriginalCameraMode = LocalPlayer.CameraMode
            OriginalZoom.Min = LocalPlayer.CameraMinZoomDistance
            OriginalZoom.Max = LocalPlayer.CameraMaxZoomDistance
        end
        Config.ThirdPersonEnabled = v
        if not v then
            LocalPlayer.CameraMode = OriginalCameraMode
            LocalPlayer.CameraMinZoomDistance = OriginalZoom.Min
            LocalPlayer.CameraMaxZoomDistance = OriginalZoom.Max
        end
    end,
}):AddKeyPicker("ThirdPersonKey", {
    Default = "None",
    Mode = "Toggle",
    Text = "Third-Person",
    Callback = function(v)
        if Options.ThirdPersonKey.Value ~= "None" then
            Toggles.ThirdPersonEnabled:SetValue(v)
        end
    end,
})

MoveBox:AddSlider("ThirdPersonDistance", {
    Text = "Third-Person Distance",
    Default = 12,
    Min = 5,
    Max = 45,
    Rounding = 0,
    Suffix = " studs",
    Callback = function(v) Config.ThirdPersonDistance = v end,
})

MoveBox:AddToggle("CameraOffsetEnabled", {
    Text = "Camera Offset",
    Default = false,
    Callback = function(v)
        Config.CameraOffsetEnabled = v
        if not v then
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then hum.CameraOffset = Vector3.zero end
        end
    end,
})

MoveBox:AddSlider("CameraOffsetX", {
    Text = "Offset Right / Left",
    Default = 0,
    Min = -6,
    Max = 6,
    Rounding = 1,
    Callback = function(v) Config.CameraOffsetX = v end,
})

MoveBox:AddSlider("CameraOffsetY", {
    Text = "Offset Up / Down",
    Default = 0,
    Min = -4,
    Max = 6,
    Rounding = 1,
    Callback = function(v) Config.CameraOffsetY = v end,
})

MoveBox:AddDivider()

MoveBox:AddToggle("NoclipEnabled", {
    Text = "Noclip",
    Default = false,
    Tooltip = "Disables collisions on your character and restores them when turned off.",
    Callback = function(v)
        Config.NoclipEnabled = v
        if not v then
            RestoreCollisions()
        end
    end,
}):AddKeyPicker("NoclipKey", {
    Default = "N",
    Mode = "Toggle",
    Text = "Noclip",
    Callback = function(v)
        Toggles.NoclipEnabled:SetValue(v)
    end,
})

local UtilBox = Tabs.Misc:AddRightGroupbox("Utilities")

UtilBox:AddButton({
    Text = "Reset Character",
    Func = function()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = 0 end
    end,
})

UtilBox:AddButton({
    Text = "Rejoin Server",
    Func = function()
        if #Players:GetPlayers() <= 1 then
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        else
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end
    end,
})

UtilBox:AddButton({
    Text = "Copy Job ID",
    Func = function()
        if type(setclipboard) == "function" then
            setclipboard(game.JobId)
            Library:Notify("Copied Job ID to clipboard.", 3)
        else
            Library:Notify("Clipboard not supported by executor.", 3)
        end
    end,
})

--// =========================================================================
--// UI SETTINGS TAB + CONFIG IMPORT / EXPORT / AUTOLOAD
--// =========================================================================
local B64Chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local function Base64Encode(data)
    local out = {}
    local len = #data
    for i = 1, len, 3 do
        local b1, b2, b3 = string.byte(data, i, i + 2)
        local n = (b1 * 65536) + ((b2 or 0) * 256) + (b3 or 0)
        local c1 = math.floor(n / 262144) % 64 + 1
        local c2 = math.floor(n / 4096) % 64 + 1
        local c3 = math.floor(n / 64) % 64 + 1
        local c4 = n % 64 + 1
        out[#out + 1] = string.sub(B64Chars, c1, c1)
            .. string.sub(B64Chars, c2, c2)
            .. (b2 and string.sub(B64Chars, c3, c3) or "=")
            .. (b3 and string.sub(B64Chars, c4, c4) or "=")
    end
    return table.concat(out)
end

local B64Lookup = {}
for i = 1, #B64Chars do
    B64Lookup[string.sub(B64Chars, i, i)] = i - 1
end

local function Base64Decode(str)
    str = string.gsub(str, "[^A-Za-z0-9+/=]", "")
    local out = {}
    for i = 1, #str, 4 do
        local a = B64Lookup[string.sub(str, i, i)]
        local b = B64Lookup[string.sub(str, i + 1, i + 1)]
        local cChar = string.sub(str, i + 2, i + 2)
        local dChar = string.sub(str, i + 3, i + 3)
        if not a or not b then break end
        local c = B64Lookup[cChar] or 0
        local d = B64Lookup[dChar] or 0
        local n = (a * 262144) + (b * 4096) + (c * 64) + d
        local b1 = math.floor(n / 65536) % 256
        local b2 = math.floor(n / 256) % 256
        local b3 = n % 256
        out[#out + 1] = string.char(b1)
        if cChar ~= "=" and cChar ~= "" then out[#out + 1] = string.char(b2) end
        if dChar ~= "=" and dChar ~= "" then out[#out + 1] = string.char(b3) end
    end
    return table.concat(out)
end

local function SerializeConfigJSON()
    local data = { objects = {} }
    local parser = SaveManager.Parser
    local ignore = SaveManager.Ignore or {}

    for idx, toggle in pairs(Toggles) do
        if not ignore[idx] and toggle.Type == "Toggle" then
            if parser and parser.Toggle then
                table.insert(data.objects, parser.Toggle.Save(idx, toggle))
            else
                table.insert(data.objects, { type = "Toggle", idx = idx, value = toggle.Value })
            end
        end
    end

    for idx, option in pairs(Options) do
        if not ignore[idx] and option.Type then
            if parser and parser[option.Type] then
                table.insert(data.objects, parser[option.Type].Save(idx, option))
            elseif option.Type == "ColorPicker" then
                table.insert(data.objects, {
                    type = "ColorPicker",
                    idx = idx,
                    value = option.Value:ToHex(),
                    transparency = option.Transparency,
                })
            elseif option.Type == "KeyPicker" then
                table.insert(data.objects, {
                    type = "KeyPicker",
                    idx = idx,
                    key = option.Value,
                    mode = option.Mode,
                })
            else
                table.insert(data.objects, {
                    type = option.Type,
                    idx = idx,
                    value = option.Value,
                })
            end
        end
    end

    return HttpService:JSONEncode(data)
end

local function RefreshSaveManagerDropdown()
    pcall(function()
        if Options.SaveManager_ConfigList and type(SaveManager.RefreshConfigList) == "function" then
            Options.SaveManager_ConfigList:SetValues(SaveManager:RefreshConfigList())
            Options.SaveManager_ConfigList:SetValue(nil)
        end
    end)
end

local function DecodeConfigPayload(rawText)
    local trimmed = string.gsub(rawText or "", "^%s*(.-)%s*$", "%1")
    if trimmed == "" then
        return nil, "Config string is empty."
    end

    local jsonText = trimmed
    if string.sub(trimmed, 1, 11) == "SOLANA_CFG:" then
        jsonText = Base64Decode(string.sub(trimmed, 12))
    elseif string.sub(trimmed, 1, 1) ~= "{" then
        jsonText = Base64Decode(trimmed)
    end

    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(jsonText)
    end)
    if not ok or type(decoded) ~= "table" or type(decoded.objects) ~= "table" then
        return nil, "Invalid config format."
    end
    return jsonText, decoded
end

local function ApplyDecodedConfig(decoded)
    local parser = SaveManager.Parser
    local ignore = SaveManager.Ignore or {}
    local applied = 0

    for _, item in ipairs(decoded.objects) do
        local idx = item.idx
        local kind = item.type
        if idx and kind and not ignore[idx] then
            if parser and parser[kind] and type(parser[kind].Load) == "function" then
                local ok = pcall(parser[kind].Load, idx, item)
                if ok then applied += 1 end
            elseif kind == "Toggle" and Toggles[idx] then
                Toggles[idx]:SetValue(item.value)
                applied += 1
            elseif kind == "ColorPicker" and Options[idx] then
                local okCol, col = pcall(Color3.fromHex, item.value)
                if okCol and col then
                    Options[idx]:SetValueRGB(col, item.transparency)
                    applied += 1
                end
            elseif kind == "KeyPicker" and Options[idx] then
                Options[idx]:SetValue({ item.key, item.mode })
                applied += 1
            elseif Options[idx] and item.value ~= nil then
                Options[idx]:SetValue(item.value)
                applied += 1
            end
        end
    end
    return applied
end

local MenuGroup = Tabs.Settings:AddLeftGroupbox("Menu")

MenuGroup:AddToggle("ShowWatermark", {
    Text = "Show Watermark",
    Default = true,
    Callback = function(v)
        Config.ShowWatermark = v
        Library:SetWatermarkVisibility(v)
    end,
})

MenuGroup:AddToggle("ShowKeybinds", {
    Text = "Show Keybind List",
    Default = true,
    Callback = function(v)
        Config.ShowKeybinds = v
        if Library.KeybindFrame then
            Library.KeybindFrame.Visible = v
        end
    end,
})

MenuGroup:AddLabel("Menu Bind"):AddKeyPicker("MenuKeybind", {
    Default = "RightShift",
    NoUI = true,
    Text = "Menu Keybind",
})

MenuGroup:AddButton({
    Text = "Unload Solana",
    DoubleClick = true,
    Tooltip = "Double-click to cleanly unload and restore all game settings.",
    Func = function() Library:Unload() end,
})

local ConfigIOBox = Tabs.Settings:AddLeftGroupbox("Config Import / Export")

ConfigIOBox:AddInput("ConfigTransferBox", {
    Default = "",
    Numeric = false,
    Finished = false,
    Text = "Config String",
    Placeholder = "Paste SOLANA_CFG:... or JSON here",
})

ConfigIOBox:AddButton({
    Text = "Export Config (Copy + Box)",
    Func = function()
        local ok, json = pcall(SerializeConfigJSON)
        if not ok or not json then
            Library:Notify("Failed to serialize config.", 3)
            return
        end
        local exported = "SOLANA_CFG:" .. Base64Encode(json)
        if Options.ConfigTransferBox then
            Options.ConfigTransferBox:SetValue(exported)
        end
        if type(setclipboard) == "function" then
            setclipboard(exported)
            Library:Notify("Exported config & copied to clipboard!", 4)
        else
            Library:Notify("Exported config into the Config String box.", 4)
        end
    end,
})

ConfigIOBox:AddButton({
    Text = "Import & Apply Config",
    Func = function()
        local raw = Options.ConfigTransferBox and Options.ConfigTransferBox.Value or ""
        local _, decodedOrErr = DecodeConfigPayload(raw)
        if type(decodedOrErr) ~= "table" then
            Library:Notify("Import failed: " .. tostring(decodedOrErr), 4)
            return
        end
        local count = ApplyDecodedConfig(decodedOrErr)
        Library:Notify(string.format("Imported & applied %d settings!", count), 4)
    end,
})

ConfigIOBox:AddButton({
    Text = "Save Imported as Config File",
    Tooltip = "Saves the pasted Config String into Solana/configs using the Config Name field.",
    Func = function()
        if type(writefile) ~= "function" then
            Library:Notify("Executor lacks writefile support.", 3)
            return
        end
        local raw = Options.ConfigTransferBox and Options.ConfigTransferBox.Value or ""
        local jsonText, decodedOrErr = DecodeConfigPayload(raw)
        if not jsonText or type(decodedOrErr) ~= "table" then
            Library:Notify("Save failed: " .. tostring(decodedOrErr), 4)
            return
        end
        local name = (Options.SaveManager_ConfigName and Options.SaveManager_ConfigName.Value) or ""
        name = string.gsub(name, "[^%w_%-%s]", "")
        if name == "" then name = "imported" end
        local okWrite, writeErr = pcall(writefile, "Solana/configs/" .. name .. ".json", jsonText)
        if okWrite then
            RefreshSaveManagerDropdown()
            Library:Notify("Saved imported config as '" .. name .. "'!", 4)
        else
            Library:Notify("Write failed: " .. tostring(writeErr), 4)
        end
    end,
})

ConfigIOBox:AddButton({
    Text = "Delete Selected Config",
    DoubleClick = true,
    Tooltip = "Double-click to delete the currently selected config file.",
    Func = function()
        if type(delfile) ~= "function" then
            Library:Notify("Executor lacks delfile support.", 3)
            return
        end
        local selected = Options.SaveManager_ConfigList and Options.SaveManager_ConfigList.Value
        if not selected or selected == "" then
            Library:Notify("No config selected.", 3)
            return
        end
        local path = "Solana/configs/" .. tostring(selected) .. ".json"
        if type(isfile) == "function" and isfile(path) then
            delfile(path)
            RefreshSaveManagerDropdown()
            Library:Notify("Deleted config '" .. tostring(selected) .. "'.", 3)
        else
            Library:Notify("Config file not found.", 3)
        end
    end,
})

ConfigIOBox:AddButton({
    Text = "Clear Autoload",
    Func = function()
        local autoPath = "Solana/configs/settings/autoload.txt"
        if type(isfile) == "function" and type(delfile) == "function" and isfile(autoPath) then
            delfile(autoPath)
            if SaveManager.AutoloadLabel then
                SaveManager.AutoloadLabel:SetText("Current autoload config: none")
            end
            Library:Notify("Cleared autoload config.", 3)
        else
            Library:Notify("No autoload config is set.", 3)
        end
    end,
})

Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "SaveManager_ConfigList", "SaveManager_ConfigName", "ConfigTransferBox" })
ThemeManager:SetFolder("Solana")
SaveManager:SetFolder("Solana/configs")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

local hasSavedTheme = false
pcall(function()
    if type(isfile) == "function" and isfile("Solana/themes/default.txt") then
        hasSavedTheme = true
    end
end)
if not hasSavedTheme then
    pcall(function() ThemeManager:ApplyTheme("Solana") end)
    ApplySolanaPalette()
end

--// =========================================================================
--// ROLE DETECTION & TARGETING HELPERS
--// =========================================================================
local R15CoreParts = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}

local R6CoreParts = {
    "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
}

-- Lean subset for fast, accurate bounding box calculation (including crouching/prone)
local R15BoundsParts = { "Head", "UpperTorso", "LowerTorso", "LeftHand", "RightHand", "LeftFoot", "RightFoot" }
local R6BoundsParts  = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local R15Bones = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

local R6Bones = {
    { "Head", "Torso" },
    { "Torso", "Left Arm" },
    { "Torso", "Right Arm" },
    { "Torso", "Left Leg" },
    { "Torso", "Right Leg" },
}

local MurdererKeywords = {
    "knife", "murder", "killer", "beast", "slasher", "impostor", "imposter",
    "traitor", "infected", "zombie", "monster", "seeker", "criminal", "robber",
    "mafia", "godfather", "serial", "assassin", "executioner", "vampire",
    "cultist", "bandit", "outlaw", "terrorist", "dagger", "machete", "scythe",
}
local ToolScriptMurdererHints = {
    "knife", "stab", "slash", "throwknife", "murder", "killer", "beast",
}
local SheriffKeywords = {
    "sheriff", "hero", "detective", "gun", "revolver", "pistol",
    "deagle", "police", "cop", "guard", "swat", "medic", "doctor",
    "taser", "vigilante", "mayor", "bodyguard", "warden", "marshal",
}
local ToolScriptSheriffHints = {
    "gun", "revolver", "shoot", "sheriff", "hero", "taser", "bullet",
}
local InnocentKeywords = {
    "innocent", "civilian", "citizen", "survivor", "bystander",
    "hider", "crewmate", "villager", "town", "human", "runner",
}
local GenericTeamNames = {
    neutral = true, playing = true, players = true, lobby = true,
    default = true, ingame = true, ["in-game"] = true, spectators = true,
    spectator = true, waiting = true, choosing = true,
}
local RoleStringKeys = {
    role = true, gamerole = true, playerrole = true, teamrole = true,
    class = true, playerclass = true, job = true, faction = true,
    side = true, allegiance = true, alignment = true,
}
local BoolRoleFlags = {
    { keys = { "ismurderer", "murderer", "iskiller", "killer", "isbeast", "beast", "isimpostor", "impostor", "istraitor", "traitor", "isinfected", "infected", "ismonster", "monster" }, label = "Murderer", cat = "Murderer" },
    { keys = { "issheriff", "sheriff", "ishero", "hero", "isdetective", "detective", "ispolice", "police", "ismedic", "medic", "isguard", "guard" }, label = "Sheriff", cat = "Sheriff" },
    { keys = { "isinnocent", "innocent", "issurvivor", "survivor", "iscrewmate", "crewmate" }, label = "Innocent", cat = "Innocent" },
}
local PlayerSubfolders = {
    "leaderstats", "Data", "PlayerData", "Stats", "Status",
    "Values", "Information", "DataFolder", "TempPlayerStatsModule",
    "GameStats", "RoundData",
}

local MM2PlaceId = 142823291
local MM2GameId = 66654135
local MM2DataCache = {}
local MM2LastPoll = 0
local MM2Polling = false
local RepRoleFolders = { "Roles", "PlayerRoles", "RoundRoles", "PlayerData", "GameData", "RoundData" }

local function PollMM2Data()
    if (game.PlaceId ~= MM2PlaceId and game.GameId ~= MM2GameId) or MM2Polling then return end
    if (tick() - MM2LastPoll) < 1.25 then return end
    MM2Polling = true
    MM2LastPoll = tick()
    task.spawn(function()
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local gameplay = remotes and remotes:FindFirstChild("Gameplay")
            local getPlayerData = gameplay and gameplay:FindFirstChild("GetPlayerData")
            if getPlayerData and getPlayerData:IsA("RemoteFunction") then
                local data = getPlayerData:InvokeServer()
                if type(data) == "table" then
                    MM2DataCache = data
                end
            end
        end)
        MM2Polling = false
    end)
end

local function MatchKeywords(str, keywords)
    local lower = string.lower(str)
    for _, kw in ipairs(keywords) do
        if string.find(lower, kw, 1, true) then
            return true
        end
    end
    return false
end

local function ClassifyRoleString(raw)
    if type(raw) ~= "string" or raw == "" then return nil end
    local lower = string.lower(raw)
    if GenericTeamNames[lower] then return nil end

    if MatchKeywords(lower, MurdererKeywords) then
        return raw, "Murderer", Config.RoleMurdererColor
    elseif MatchKeywords(lower, SheriffKeywords) then
        return raw, "Sheriff", Config.RoleSheriffColor
    elseif MatchKeywords(lower, InnocentKeywords) then
        return raw, "Innocent", Config.RoleInnocentColor
    end
    return raw, "Custom", Config.RoleCustomColor
end

local function MatchBoolFlagKey(lowerKey)
    for _, entry in ipairs(BoolRoleFlags) do
        for _, k in ipairs(entry.keys) do
            if lowerKey == k then
                local col = entry.cat == "Murderer" and Config.RoleMurdererColor
                    or (entry.cat == "Sheriff" and Config.RoleSheriffColor or Config.RoleInnocentColor)
                return entry.label, entry.cat, col
            end
        end
    end
    return nil
end

local InspectedToolCache = WeakTable()

local function InspectToolForRole(tool)
    local cached = InspectedToolCache[tool]
    if cached ~= nil then
        return cached or nil
    end

    local nameLower = string.lower(tool.Name)
    local tipLower = ""
    pcall(function() tipLower = string.lower(tool.ToolTip or "") end)

    if MatchKeywords(nameLower, MurdererKeywords) or (tipLower ~= "" and MatchKeywords(tipLower, MurdererKeywords)) then
        InspectedToolCache[tool] = "Murderer"
        return "Murderer"
    elseif MatchKeywords(nameLower, SheriffKeywords) or (tipLower ~= "" and MatchKeywords(tipLower, SheriffKeywords)) then
        InspectedToolCache[tool] = "Sheriff"
        return "Sheriff"
    end

    -- Check attributes on Tool (catches skinned tools with metadata)
    for attrName, attrVal in pairs(tool:GetAttributes()) do
        local ak = string.lower(attrName)
        if type(attrVal) == "boolean" and attrVal then
            if ak == "isknife" or ak == "knife" or ak == "murderer" or ak == "ismurderer" then
                InspectedToolCache[tool] = "Murderer"
                return "Murderer"
            elseif ak == "isgun" or ak == "gun" or ak == "sheriff" or ak == "issheriff" then
                InspectedToolCache[tool] = "Sheriff"
                return "Sheriff"
            end
        elseif type(attrVal) == "string" then
            local _, cat = ClassifyRoleString(attrVal)
            if cat == "Murderer" or cat == "Sheriff" then
                InspectedToolCache[tool] = cat
                return cat
            end
        end
    end

    -- Check children/descendants of Tool once (catches MM2/modded custom skins like "Icebreaker" / "Luger")
    local count = 0
    for _, desc in ipairs(tool:GetDescendants()) do
        count += 1
        if count > 40 then break end
        if desc:IsA("LocalScript") or desc:IsA("Script") or desc:IsA("RemoteEvent") or desc:IsA("RemoteFunction") or desc:IsA("Sound") or desc:IsA("BasePart") then
            local dn = string.lower(desc.Name)
            if MatchKeywords(dn, ToolScriptMurdererHints) then
                InspectedToolCache[tool] = "Murderer"
                return "Murderer"
            elseif MatchKeywords(dn, ToolScriptSheriffHints) then
                InspectedToolCache[tool] = "Sheriff"
                return "Sheriff"
            end
        end
    end

    InspectedToolCache[tool] = false
    return nil
end

local HolsterWeaponHints = { "knife", "gun", "revolver", "pistol", "murder", "sheriff", "dagger", "machete" }

local function ScanToolsForRole(player)
    local containers = {}
    if player.Character then table.insert(containers, player.Character) end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp then table.insert(containers, bp) end

    local foundSheriff = false
    for _, container in ipairs(containers) do
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                local roleCat = InspectToolForRole(item)
                if roleCat == "Murderer" then
                    return "Murderer", "Murderer", Config.RoleMurdererColor
                elseif roleCat == "Sheriff" then
                    foundSheriff = true
                end
            elseif container == player.Character and (item:IsA("Model") or item:IsA("BasePart")) and not item:IsA("Accessory") then
                -- Holstered weapons welded onto character (never scan UGC Accessory hats/wings)
                local itemName = string.lower(item.Name)
                if MatchKeywords(itemName, HolsterWeaponHints) then
                    if MatchKeywords(itemName, MurdererKeywords) then
                        return "Murderer", "Murderer", Config.RoleMurdererColor
                    elseif MatchKeywords(itemName, SheriffKeywords) then
                        foundSheriff = true
                    end
                end
            end
        end
    end

    if foundSheriff then
        return "Sheriff", "Sheriff", Config.RoleSheriffColor
    end
    return nil
end

local function ScanObjectMetadata(target)
    if not target then return nil end

    -- Case-insensitive attribute scan
    for attrName, attrVal in pairs(target:GetAttributes()) do
        local lowerKey = string.lower(attrName)
        if type(attrVal) == "string" and attrVal ~= "" and RoleStringKeys[lowerKey] then
            local label, cat, col = ClassifyRoleString(attrVal)
            if label then return label, cat, col end
        elseif type(attrVal) == "boolean" and attrVal == true then
            local label, cat, col = MatchBoolFlagKey(lowerKey)
            if label then return label, cat, col end
        end
    end

    -- Child StringValue / BoolValue scan
    for _, child in ipairs(target:GetChildren()) do
        local lowerKey = string.lower(child.Name)
        if child:IsA("StringValue") and child.Value ~= "" and RoleStringKeys[lowerKey] then
            local label, cat, col = ClassifyRoleString(child.Value)
            if label then return label, cat, col end
        elseif child:IsA("BoolValue") and child.Value == true then
            local label, cat, col = MatchBoolFlagKey(lowerKey)
            if label then return label, cat, col end
        end
    end

    return nil
end

local function ScanAttributesAndValues(player)
    local targets = { player, player.Character }
    for _, folderName in ipairs(PlayerSubfolders) do
        local sub = player:FindFirstChild(folderName)
        if sub then table.insert(targets, sub) end
    end
    for _, folderName in ipairs(RepRoleFolders) do
        local rf = ReplicatedStorage:FindFirstChild(folderName)
        local pEntry = rf and rf:FindFirstChild(player.Name)
        if pEntry then
            if pEntry:IsA("StringValue") and pEntry.Value ~= "" then
                local label, cat, col = ClassifyRoleString(pEntry.Value)
                if label then return label, cat, col end
            else
                table.insert(targets, pEntry)
            end
        end
    end

    for _, target in ipairs(targets) do
        local label, cat, col = ScanObjectMetadata(target)
        if label then return label, cat, col end
    end

    -- CollectionService Tags on player & character
    for _, tagTarget in ipairs({ player, player.Character }) do
        if tagTarget then
            for _, tag in ipairs(CollectionService:GetTags(tagTarget)) do
                local lowerTag = string.lower(tag)
                local label, cat, col = MatchBoolFlagKey(lowerTag)
                if label then return label, cat, col end
                if MatchKeywords(lowerTag, MurdererKeywords) then
                    return tag, "Murderer", Config.RoleMurdererColor
                elseif MatchKeywords(lowerTag, SheriffKeywords) then
                    return tag, "Sheriff", Config.RoleSheriffColor
                elseif MatchKeywords(lowerTag, InnocentKeywords) then
                    return tag, "Innocent", Config.RoleInnocentColor
                end
            end
        end
    end

    return nil
end

local function DetectPlayerRole(player)
    if not Config.RoleESPEnabled then return nil end

    local mode = Config.RoleDetectionMode

    -- 0. MM2 direct GetPlayerData cache when playing MM2
    if mode == "Auto (All)" and (game.PlaceId == MM2PlaceId or game.GameId == MM2GameId) then
        PollMM2Data()
        local entry = MM2DataCache[player.Name]
        if type(entry) == "table" and not entry.Dead and not entry.Killed and type(entry.Role) == "string" and entry.Role ~= "" then
            local label, cat, col = ClassifyRoleString(entry.Role)
            if label then return label, cat, col end
        end
    end

    -- 1. Explicit Attributes, ValueObjects, ReplicatedStorage Role Folders & Tags
    if mode == "Auto (All)" or mode == "Attributes & Values" then
        local l, c, col = ScanAttributesAndValues(player)
        if l then return l, c, col end
    end

    -- 2. Explicit Non-Generic Team (checked before weapons so team games don't misclassify)
    if mode == "Auto (All)" or mode == "Teams Only" then
        if player.Team then
            local l, c, col = ClassifyRoleString(player.Team.Name)
            if l then
                if c == "Custom" and player.TeamColor then
                    col = player.TeamColor.Color
                end
                return l, c, col
            end
        end
    end

    -- 3. Tools, Tool Descendants & Holstered Character Weapons
    if mode == "Auto (All)" or mode == "Tools & Backpack" then
        local l, c, col = ScanToolsForRole(player)
        if l then return l, c, col end
    end

    return nil
end

local function GetOriginPoint(mode)
    local cam = GetCamera()
    if mode == "Mouse" then
        return UserInputService:GetMouseLocation()
    end
    return Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
end

local function IsAlive(player)
    local char = player.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    return hum ~= nil and hum.Health > 0 and hrp ~= nil
end

local function IsTeammate(player)
    if player == LocalPlayer then return true end
    if LocalPlayer.Team ~= nil and player.Team ~= nil then
        return LocalPlayer.Team == player.Team
    end
    return false
end

local function ShouldTarget(player, teamCheck)
    if player == LocalPlayer then return false end
    if teamCheck and IsTeammate(player) then return false end
    return true
end

local VisParams = RaycastParams.new()
VisParams.FilterType = Enum.RaycastFilterType.Exclude
VisParams.IgnoreWater = true

local function IsVisible(part)
    local cam = GetCamera()
    local origin = cam.CFrame.Position
    local targetPos = part.Position
    local ignoreList = { LocalPlayer.Character, cam, ChamsFolder }

    for _ = 1, 3 do
        VisParams.FilterDescendantsInstances = ignoreList
        local result = Workspace:Raycast(origin, targetPos - origin, VisParams)
        if not result then
            return true
        end
        if result.Instance:IsDescendantOf(part.Parent) then
            return true
        end
        -- Step past fully invisible non-collidable clip parts / hitboxes
        if result.Instance.Transparency >= 0.95 and not result.Instance.CanCollide then
            table.insert(ignoreList, result.Instance)
        else
            return false
        end
    end
    return false
end

local function GetTargetPart(char, selection, origin2D)
    local cam = GetCamera()
    if selection == "Closest Part" then
        local bestPart, bestDist = nil, math.huge
        local list = char:FindFirstChild("UpperTorso") and R15CoreParts or R6CoreParts
        for _, name in ipairs(list) do
            local p = char:FindFirstChild(name)
            if p and p:IsA("BasePart") then
                local sp, onScreen = cam:WorldToViewportPoint(p.Position)
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - origin2D).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = p
                    end
                end
            end
        end
        return bestPart or char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    elseif selection == "Random" then
        local pool = {}
        local list = char:FindFirstChild("UpperTorso") and { "Head", "UpperTorso", "LowerTorso" } or { "Head", "Torso" }
        for _, name in ipairs(list) do
            local p = char:FindFirstChild(name)
            if p then table.insert(pool, p) end
        end
        return #pool > 0 and pool[math.random(1, #pool)] or char:FindFirstChild("Head")
    elseif selection == "Torso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    elseif selection == "LowerTorso" then
        return char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    end
    return char:FindFirstChild(selection) or char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
end

local function GetPredictedPosition(part, enabled, amount)
    if not enabled then return part.Position end
    local vel = Vector3.zero
    pcall(function()
        vel = part.AssemblyLinearVelocity
    end)
    if vel.Magnitude == 0 then
        pcall(function() vel = part.Velocity end)
    end
    return part.Position + (vel * amount)
end

local GetAliveEntry

local function FindClosestTarget(partSelection, fovRadius, maxDist, teamCheck, visCheck, originMode)
    local cam = GetCamera()
    local origin2D = GetOriginPoint(originMode)
    local bestPart, bestPlayer, bestDist = nil, nil, fovRadius

    for _, player in ipairs(Players:GetPlayers()) do
        if ShouldTarget(player, teamCheck) then
            local entry = GetAliveEntry(player)
            if entry then
                local char = entry.Char
                local hrp = entry.HRP
                local worldDist = (cam.CFrame.Position - hrp.Position).Magnitude
                if worldDist <= maxDist then
                    local part = GetTargetPart(char, partSelection, origin2D)
                    if part then
                        local sp, onScreen = cam:WorldToViewportPoint(part.Position)
                        if onScreen and sp.Z >= 0.5 then
                            local screenDist = (Vector2.new(sp.X, sp.Y) - origin2D).Magnitude
                            if screenDist <= bestDist then
                                if not visCheck or IsVisible(part) then
                                    bestDist = screenDist
                                    bestPart = part
                                    bestPlayer = player
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPart, bestPlayer
end

--// =========================================================================
--// FAST CHARACTER PART CACHE & 3-POINT BOUNDING BOX
--// =========================================================================
local CharCache = {}

local function ClearCharEntry(entry)
    if entry.ConnAdd then pcall(function() entry.ConnAdd:Disconnect() end) end
    if entry.ConnRem then pcall(function() entry.ConnRem:Disconnect() end) end
    entry.ConnAdd = nil
    entry.ConnRem = nil
    entry.Char = nil
    entry.Humanoid = nil
    entry.HRP = nil
    entry.Head = nil
    entry.FootL = nil
    entry.FootR = nil
    entry.Tool = nil
    entry.HasFF = false
    if entry.Parts then table.clear(entry.Parts) end
end

local function PopulateCharCache(player)
    local char = player.Character
    local entry = CharCache[player]
    if not char then
        if entry then ClearCharEntry(entry) end
        return nil
    end
    if entry and entry.Char == char then
        return entry
    end

    if not entry then
        entry = { Parts = {} }
        CharCache[player] = entry
    else
        ClearCharEntry(entry)
    end

    entry.Char = char
    local parts = entry.Parts

    local function OnChildAdded(child)
        if child:IsA("BasePart") then
            local n = child.Name
            parts[n] = child
            if n == "HumanoidRootPart" then
                entry.HRP = child
            elseif n == "Head" then
                entry.Head = child
            elseif n == "LeftFoot" or n == "Left Leg" then
                entry.FootL = child
            elseif n == "RightFoot" or n == "Right Leg" then
                entry.FootR = child
            elseif n == "UpperTorso" then
                entry.IsR15 = true
            end
        elseif child:IsA("Humanoid") then
            entry.Humanoid = child
        elseif child:IsA("Tool") then
            entry.Tool = child
        elseif child:IsA("ForceField") then
            entry.HasFF = true
        end
    end

    local function OnChildRemoved(child)
        if child == entry.Tool then
            entry.Tool = char:FindFirstChildOfClass("Tool")
        elseif child:IsA("ForceField") then
            entry.HasFF = char:FindFirstChildOfClass("ForceField") ~= nil
        elseif child:IsA("BasePart") and parts[child.Name] == child then
            parts[child.Name] = nil
        end
    end

    for _, child in ipairs(char:GetChildren()) do
        OnChildAdded(child)
    end

    entry.ConnAdd = Track(char.ChildAdded:Connect(OnChildAdded))
    entry.ConnRem = Track(char.ChildRemoved:Connect(OnChildRemoved))
    return entry
end

GetAliveEntry = function(player)
    local entry = PopulateCharCache(player)
    if not entry then return nil end
    local hum = entry.Humanoid
    local hrp = entry.HRP
    if hum and hum.Health > 0 and hrp and hrp.Parent then
        return entry
    end
    return nil
end

--// Fast 3-point CS:GO bounding box (0 table allocations, ~9x fewer WorldToViewportPoint calls)
local function ComputeCharacterBoundsFast(entry, cam, vp)
    local hrp = entry.HRP
    local rootSP, rootOnScreen = cam:WorldToViewportPoint(hrp.Position)

    if rootSP.Z <= 0.5 or rootSP.X < -vp.X * 0.45 or rootSP.X > vp.X * 1.45 or rootSP.Y < -vp.Y * 0.45 or rootSP.Y > vp.Y * 1.45 then
        return nil, nil, nil, nil, false
    end

    local head = entry.Head
    local topWorld = head and (head.Position + Vector3.new(0, 0.85, 0)) or (hrp.Position + Vector3.new(0, 2.8, 0))
    local foot = entry.FootL or entry.FootR
    local botWorld = foot and (foot.Position - Vector3.new(0, 0.35, 0)) or (hrp.Position - Vector3.new(0, 3.1, 0))

    local topSP = cam:WorldToViewportPoint(topWorld)
    local botSP = cam:WorldToViewportPoint(botWorld)
    if topSP.Z < 0.5 or botSP.Z < 0.5 then
        return nil, nil, nil, nil, false
    end

    local h = math.abs(botSP.Y - topSP.Y)
    if h < 6 then
        return nil, nil, nil, nil, rootOnScreen
    end

    local w = math.max(h * 0.6, 4)
    local x = rootSP.X - w * 0.5
    local y = math.min(topSP.Y, botSP.Y)

    if (x + w) < 0 or x > vp.X or (y + h) < 0 or y > vp.Y then
        return nil, nil, nil, nil, false
    end

    return x, y, w, h, true
end

--// =========================================================================
--// OVERLAY DRAWINGS (FOV, TARGET LINE, STAR OF DAVID CROSSHAIR)
--// =========================================================================
local AimFOVOutline = HasDrawing and NewDrawing("Circle", { Visible = false, Thickness = 3, NumSides = 64, Filled = false, Color = Color3.new(0, 0, 0) })
local AimFOVCircle = HasDrawing and NewDrawing("Circle", { Visible = false, Thickness = 1.4, NumSides = 64, Filled = false })
local AimFOVFill = HasDrawing and NewDrawing("Circle", { Visible = false, Thickness = 0, NumSides = 64, Filled = true, Transparency = 0.08 })
local AimFOVShown, AimFillShown = false, false

local SilentFOVOutline = HasDrawing and NewDrawing("Circle", { Visible = false, Thickness = 3, NumSides = 64, Filled = false, Color = Color3.new(0, 0, 0) })
local SilentFOVCircle = HasDrawing and NewDrawing("Circle", { Visible = false, Thickness = 1.4, NumSides = 64, Filled = false })
local SilentFOVShown = false

local TargetSnapOutline = HasDrawing and NewDrawing("Line", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0) })
local TargetSnapLine = HasDrawing and NewDrawing("Line", { Visible = false, Thickness = 1.4 })
local SnapLineShown = false

local CrosshairOutlines = {}
local CrosshairLines = {}
local CrosshairDotOutline, CrosshairDot
local CrosshairShown, CrosshairDotShown, CrosshairOutShown = false, false, false
if HasDrawing then
    for i = 1, 6 do
        CrosshairOutlines[i] = NewDrawing("Line", { Visible = false, Color = Color3.new(0, 0, 0) })
        CrosshairLines[i] = NewDrawing("Line", { Visible = false })
    end
    CrosshairDotOutline = NewDrawing("Circle", { Visible = false, Filled = true, NumSides = 16, Color = Color3.new(0, 0, 0) })
    CrosshairDot = NewDrawing("Circle", { Visible = false, Filled = true, NumSides = 16 })
end

--// =========================================================================
--// LAZY ESP & CHAMS OBJECT POOLS (0 IDLE DRAWING CALLS)
--// =========================================================================
local ESPPool = {}
local ChamsPool = {}
local ChamsState = {}
local RoleCache = {}

local function SafeRemove(d)
    if d then pcall(function() d:Remove() end) end
end

local function SetBoxVisible(obj, v)
    if obj._boxShown == v then return end
    obj._boxShown = v
    if obj.BoxOutline then obj.BoxOutline.Visible = v end
    if obj.Box then obj.Box.Visible = v end
end

local function SetCornerVisible(obj, v)
    if obj._cornerShown == v then return end
    obj._cornerShown = v
    if obj.CornerOutlines then
        for i = 1, 8 do obj.CornerOutlines[i].Visible = v end
    end
    if obj.Corners then
        for i = 1, 8 do obj.Corners[i].Visible = v end
    end
end

local function SetFillVisible(obj, v)
    if obj._fillShown == v then return end
    obj._fillShown = v
    if obj.BoxFill then obj.BoxFill.Visible = v end
end

local function SetHealthVisible(obj, v)
    if obj._healthShown == v then return end
    obj._healthShown = v
    if obj.HealthOutline then obj.HealthOutline.Visible = v end
    if obj.HealthBar then obj.HealthBar.Visible = v end
end

local function SetHealthTextVisible(obj, v)
    if obj._hpTextShown == v then return end
    obj._hpTextShown = v
    if obj.HealthText then obj.HealthText.Visible = v end
end

local function SetNameVisible(obj, v)
    if obj._nameShown == v then return end
    obj._nameShown = v
    if obj.Name then obj.Name.Visible = v end
end

local function SetRoleVisible(obj, v)
    if obj._roleShown == v then return end
    obj._roleShown = v
    if obj.Role then obj.Role.Visible = v end
end

local function SetDistVisible(obj, v)
    if obj._distShown == v then return end
    obj._distShown = v
    if obj.Distance then obj.Distance.Visible = v end
end

local function SetWeaponVisible(obj, v)
    if obj._weaponShown == v then return end
    obj._weaponShown = v
    if obj.Weapon then obj.Weapon.Visible = v end
end

local function SetFlagsVisible(obj, v)
    if obj._flagsShown == v then return end
    obj._flagsShown = v
    if obj.Flags then obj.Flags.Visible = v end
end

local function SetHeadDotVisible(obj, v)
    if obj._headShown == v then return end
    obj._headShown = v
    if obj.HeadDotOutline then obj.HeadDotOutline.Visible = v end
    if obj.HeadDot then obj.HeadDot.Visible = v end
end

local function SetTracerVisible(obj, v)
    if obj._tracerShown == v then return end
    obj._tracerShown = v
    if obj.TracerOutline then obj.TracerOutline.Visible = v end
    if obj.Tracer then obj.Tracer.Visible = v end
end

local function SetOffscreenVisible(obj, v)
    if obj._offShown == v then return end
    obj._offShown = v
    if obj.OffscreenOutline then obj.OffscreenOutline.Visible = v end
    if obj.Offscreen then obj.Offscreen.Visible = v end
end

local function SetSkeletonVisible(obj, v)
    if obj._skelShown == v then return end
    obj._skelShown = v
    if obj.SkeletonOutlines then
        for i = 1, 14 do obj.SkeletonOutlines[i].Visible = v end
    end
    if obj.Skeleton then
        for i = 1, 14 do obj.Skeleton[i].Visible = v end
    end
end

local function HideESP(obj)
    if not obj._anyVisible then return end
    obj._anyVisible = false
    SetBoxVisible(obj, false)
    SetCornerVisible(obj, false)
    SetFillVisible(obj, false)
    SetHealthVisible(obj, false)
    SetHealthTextVisible(obj, false)
    SetNameVisible(obj, false)
    SetRoleVisible(obj, false)
    SetDistVisible(obj, false)
    SetWeaponVisible(obj, false)
    SetFlagsVisible(obj, false)
    SetHeadDotVisible(obj, false)
    SetTracerVisible(obj, false)
    SetOffscreenVisible(obj, false)
    SetSkeletonVisible(obj, false)
end

--// Lazy per-feature Drawing allocators
local function EnsureBox(obj)
    if not obj.Box then
        obj.BoxOutline = NewDrawing("Square", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0), Filled = false })
        obj.Box = NewDrawing("Square", { Visible = false, Thickness = 1, Filled = false })
    end
end

local function EnsureCorners(obj)
    if not obj.Corners then
        obj.CornerOutlines = {}
        obj.Corners = {}
        for i = 1, 8 do
            obj.CornerOutlines[i] = NewDrawing("Line", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0) })
            obj.Corners[i] = NewDrawing("Line", { Visible = false, Thickness = 1 })
        end
    end
end

local function EnsureBoxFill(obj)
    if not obj.BoxFill then
        obj.BoxFill = NewDrawing("Square", { Visible = false, Filled = true, Thickness = 0 })
    end
end

local function EnsureHealth(obj)
    if not obj.HealthBar then
        obj.HealthOutline = NewDrawing("Square", { Visible = false, Filled = true, Color = Color3.new(0, 0, 0), Thickness = 0 })
        obj.HealthBar = NewDrawing("Square", { Visible = false, Filled = true, Thickness = 0 })
    end
end

local function EnsureHealthText(obj)
    if not obj.HealthText then
        obj.HealthText = NewDrawing("Text", { Visible = false, Center = false, Outline = true, Color = Color3.new(1, 1, 1) })
    end
end

local function EnsureName(obj)
    if not obj.Name then
        obj.Name = NewDrawing("Text", { Visible = false, Center = true, Outline = true, Color = Color3.new(1, 1, 1) })
    end
end

local function EnsureRole(obj)
    if not obj.Role then
        obj.Role = NewDrawing("Text", { Visible = false, Center = true, Outline = true, Color = Color3.new(1, 1, 1) })
    end
end

local function EnsureDistance(obj)
    if not obj.Distance then
        obj.Distance = NewDrawing("Text", { Visible = false, Center = true, Outline = true, Color = Color3.fromRGB(220, 220, 230) })
    end
end

local function EnsureWeapon(obj)
    if not obj.Weapon then
        obj.Weapon = NewDrawing("Text", { Visible = false, Center = true, Outline = true, Color = Color3.fromRGB(235, 235, 245) })
    end
end

local function EnsureFlags(obj)
    if not obj.Flags then
        obj.Flags = NewDrawing("Text", { Visible = false, Center = false, Outline = true, Color = Color3.fromRGB(255, 255, 255) })
    end
end

local function EnsureHeadDot(obj)
    if not obj.HeadDot then
        obj.HeadDotOutline = NewDrawing("Circle", { Visible = false, Thickness = 3, NumSides = 18, Filled = false, Color = Color3.new(0, 0, 0) })
        obj.HeadDot = NewDrawing("Circle", { Visible = false, Thickness = 1.4, NumSides = 18, Filled = false })
    end
end

local function EnsureTracer(obj)
    if not obj.Tracer then
        obj.TracerOutline = NewDrawing("Line", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0) })
        obj.Tracer = NewDrawing("Line", { Visible = false, Thickness = 1 })
    end
end

local function EnsureOffscreen(obj)
    if not obj.Offscreen then
        obj.OffscreenOutline = NewDrawing("Triangle", { Visible = false, Filled = false, Thickness = 2, Color = Color3.new(0, 0, 0) })
        obj.Offscreen = NewDrawing("Triangle", { Visible = false, Filled = true, Thickness = 1 })
    end
end

local function EnsureSkeleton(obj)
    if not obj.Skeleton then
        obj.SkeletonOutlines = {}
        obj.Skeleton = {}
        for i = 1, 14 do
            obj.SkeletonOutlines[i] = NewDrawing("Line", { Visible = false, Thickness = 3, Color = Color3.new(0, 0, 0) })
            obj.Skeleton[i] = NewDrawing("Line", { Visible = false, Thickness = 1.2 })
        end
    end
end

local function PruneSkeleton(obj)
    if obj.Skeleton then
        SetSkeletonVisible(obj, false)
        for i = 1, 14 do
            SafeRemove(obj.SkeletonOutlines[i])
            SafeRemove(obj.Skeleton[i])
        end
        obj.SkeletonOutlines = nil
        obj.Skeleton = nil
    end
end

local function CreateESP(player)
    if not HasDrawing or player == LocalPlayer or ESPPool[player] then return end
    ESPPool[player] = { _anyVisible = false }
end

local function RemoveESP(player)
    local obj = ESPPool[player]
    if obj then
        SafeRemove(obj.BoxOutline)
        SafeRemove(obj.Box)
        SafeRemove(obj.BoxFill)
        if obj.CornerOutlines then
            for i = 1, 8 do SafeRemove(obj.CornerOutlines[i]) end
            for i = 1, 8 do SafeRemove(obj.Corners[i]) end
        end
        SafeRemove(obj.HealthOutline)
        SafeRemove(obj.HealthBar)
        SafeRemove(obj.HealthText)
        SafeRemove(obj.Name)
        SafeRemove(obj.Role)
        SafeRemove(obj.Distance)
        SafeRemove(obj.Weapon)
        SafeRemove(obj.Flags)
        SafeRemove(obj.HeadDotOutline)
        SafeRemove(obj.HeadDot)
        SafeRemove(obj.TracerOutline)
        SafeRemove(obj.Tracer)
        SafeRemove(obj.OffscreenOutline)
        SafeRemove(obj.Offscreen)
        PruneSkeleton(obj)
        ESPPool[player] = nil
    end

    local entry = CharCache[player]
    if entry then
        ClearCharEntry(entry)
        CharCache[player] = nil
    end

    local hl = ChamsPool[player]
    if hl then
        pcall(function() hl:Destroy() end)
        ChamsPool[player] = nil
    end
    ChamsState[player] = nil
    RoleCache[player] = nil
    RoleAlertCache[player] = nil
end

for _, player in ipairs(Players:GetPlayers()) do
    CreateESP(player)
end
Track(Players.PlayerAdded:Connect(CreateESP))
Track(Players.PlayerRemoving:Connect(RemoveESP))

--// =========================================================================
--// SILENT AIM HOOK (O(1) CACHED TARGET, SAFE & RECURSION-FREE)
--// =========================================================================
local CachedSilentTarget = nil
local CachedSilentPlayer = nil
local ActiveAimbotTarget = nil
local ActiveAimbotPlayer = nil

if HasHooks then
    local oldNamecall
    local oldIndex

    oldNamecall = hookmetamethod(game, "__namecall", WrapC(function(self, ...)
        if Library.Unloaded or not Config.SilentAimEnabled or checkcaller() then
            return oldNamecall(self, ...)
        end

        if self == Workspace then
            local method = getnamecallmethod()
            local isRaycast = method == "Raycast"
            local isLegacyRay = (not isRaycast) and (
                method == "FindPartOnRayWithIgnoreList"
                or method == "FindPartOnRayWithWhitelist"
                or method == "FindPartOnRay"
            )
            if isRaycast or isLegacyRay then
                local target = CachedSilentTarget
                if target and target.Parent and math.random(1, 100) <= Config.SilentAimHitChance then
                    local args = { ... }
                    if isRaycast then
                        local origin = args[1]
                        local dir = args[2]
                        if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
                            local aimPos = GetPredictedPosition(target, Config.SilentAimPrediction, Config.SilentAimPredictionAmount)
                            local dist = Config.SilentAimFullRange and math.max(dir.Magnitude, 2000) or dir.Magnitude
                            args[2] = (aimPos - origin).Unit * dist
                            return oldNamecall(self, table.unpack(args))
                        end
                    else
                        local ray = args[1]
                        if typeof(ray) == "Ray" then
                            local aimPos = GetPredictedPosition(target, Config.SilentAimPrediction, Config.SilentAimPredictionAmount)
                            local dist = Config.SilentAimFullRange and math.max(ray.Direction.Magnitude, 2000) or ray.Direction.Magnitude
                            args[1] = Ray.new(ray.Origin, (aimPos - ray.Origin).Unit * dist)
                            return oldNamecall(self, table.unpack(args))
                        end
                    end
                end
            end
        end

        return oldNamecall(self, ...)
    end))

    oldIndex = hookmetamethod(game, "__index", WrapC(function(self, key)
        if Library.Unloaded or not Config.SilentAimEnabled or checkcaller() then
            return oldIndex(self, key)
        end

        if (key == "Hit" or key == "Target" or key == "UnitRay") and self == Mouse then
            local target = CachedSilentTarget
            if target and target.Parent and math.random(1, 100) <= Config.SilentAimHitChance then
                if key == "Hit" then
                    local aimPos = GetPredictedPosition(target, Config.SilentAimPrediction, Config.SilentAimPredictionAmount)
                    return CFrame.new(aimPos)
                elseif key == "UnitRay" then
                    local cam = GetCamera()
                    local origin = cam and cam.CFrame.Position or oldIndex(self, "Origin")
                    local aimPos = GetPredictedPosition(target, Config.SilentAimPrediction, Config.SilentAimPredictionAmount)
                    return Ray.new(origin, (aimPos - origin).Unit)
                else
                    return target
                end
            end
        end

        return oldIndex(self, key)
    end))
end

--// =========================================================================
--// RENDER & PHYSICS LOOPS
--// =========================================================================
local CrosshairAngle = 0
local SpinAngle = 0
local JitterFlip = false
local HueTick = 0
local FrameTimer = tick()
local FrameCount = 0
local CurrentFPS = 60
local RoleTimer = 0

local function FormatText(str)
    return Config.ESPUppercase and string.upper(str) or str
end

local function DrawCornerBox(obj, x, y, w, h, color)
    local lw = math.max(4, math.floor(w * 0.28))
    local lh = math.max(4, math.floor(h * 0.25))
    local x2, y2 = x + w, y + h
    local out = obj.CornerOutlines
    local fg = obj.Corners

    local p1, p2, p3, p4 = Vector2.new(x, y), Vector2.new(x + lw, y), Vector2.new(x, y + lh), Vector2.new(x2, y)
    local p5, p6, p7, p8 = Vector2.new(x2 - lw, y), Vector2.new(x2, y + lh), Vector2.new(x, y2), Vector2.new(x + lw, y2)
    local p9, p10, p11, p12 = Vector2.new(x, y2 - lh), Vector2.new(x2, y2), Vector2.new(x2 - lw, y2), Vector2.new(x2, y2 - lh)

    out[1].From = p1; out[1].To = p2; fg[1].From = p1; fg[1].To = p2; fg[1].Color = color
    out[2].From = p1; out[2].To = p3; fg[2].From = p1; fg[2].To = p3; fg[2].Color = color
    out[3].From = p4; out[3].To = p5; fg[3].From = p4; fg[3].To = p5; fg[3].Color = color
    out[4].From = p4; out[4].To = p6; fg[4].From = p4; fg[4].To = p6; fg[4].Color = color
    out[5].From = p7; out[5].To = p8; fg[5].From = p7; fg[5].To = p8; fg[5].Color = color
    out[6].From = p7; out[6].To = p9; fg[6].From = p7; fg[6].To = p9; fg[6].Color = color
    out[7].From = p10; out[7].To = p11; fg[7].From = p10; fg[7].To = p11; fg[7].Color = color
    out[8].From = p10; out[8].To = p12; fg[8].From = p10; fg[8].To = p12; fg[8].Color = color

    if not obj._cornerShown then
        obj._cornerShown = true
        for i = 1, 8 do
            out[i].Visible = true
            fg[i].Visible = true
        end
    end
end

local function GetLiveRoleColor(roleInfo)
    if not roleInfo then return nil end
    if roleInfo.Category == "Murderer" then
        return Config.RoleMurdererColor
    elseif roleInfo.Category == "Sheriff" then
        return Config.RoleSheriffColor
    elseif roleInfo.Category == "Innocent" then
        return Config.RoleInnocentColor
    end
    return roleInfo.CustomTeamColor or Config.RoleCustomColor
end

local DroppedGunTarget = nil
local DroppedGunPart = nil
local DroppedGunShown = false
local DroppedGunText = HasDrawing and NewDrawing("Text", { Visible = false, Center = true, Outline = true, Size = 13, Font = FontMap.Plex })
local DroppedGunHighlight = Instance.new("Highlight")
DroppedGunHighlight.Name = "SolanaDroppedGun"
DroppedGunHighlight.Enabled = false
DroppedGunHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
DroppedGunHighlight.Parent = ChamsFolder

local function ExtractModelAnchor(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") or obj:IsA("Tool") then
        return obj.PrimaryPart or obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
    end
    return nil
end

local function ScanDroppedGun()
    if not (Config.RoleESPEnabled and Config.DroppedGunESP) then
        DroppedGunTarget = nil
        DroppedGunPart = nil
        DroppedGunHighlight.Enabled = false
        return
    end

    -- Fast search: top-level Workspace + active Map container (e.g. MM2 GunDrop)
    local foundObj = Workspace:FindFirstChild("GunDrop") or Workspace:FindFirstChild("DroppedGun")
    if not foundObj then
        for _, child in ipairs(Workspace:GetChildren()) do
            if child:IsA("Tool") then
                local n = string.lower(child.Name)
                if MatchKeywords(n, SheriffKeywords) then
                    foundObj = child
                    break
                end
            elseif child:IsA("Model") or child:IsA("Folder") then
                local gd = child:FindFirstChild("GunDrop") or child:FindFirstChild("DroppedGun")
                if gd then
                    foundObj = gd
                    break
                end
            end
        end
    end

    if foundObj then
        local anchor = ExtractModelAnchor(foundObj)
        if anchor then
            DroppedGunTarget = foundObj
            DroppedGunPart = anchor
            DroppedGunHighlight.Adornee = foundObj
            DroppedGunHighlight.FillColor = Config.DroppedGunColor
            DroppedGunHighlight.OutlineColor = Color3.new(1, 1, 1)
            DroppedGunHighlight.FillTransparency = 0.45
            DroppedGunHighlight.Enabled = true
            return
        end
    end

    DroppedGunTarget = nil
    DroppedGunPart = nil
    DroppedGunHighlight.Enabled = false
end

local function RefreshRoles()
    if not Config.RoleESPEnabled then
        table.clear(RoleCache)
        DroppedGunTarget = nil
        DroppedGunPart = nil
        DroppedGunHighlight.Enabled = false
        return
    end

    ScanDroppedGun()

    local pending = {}
    local serverHasActiveRoles = false

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local label, cat, col = DetectPlayerRole(player)
            if label then
                serverHasActiveRoles = true
                local teamCol = (cat == "Custom" and player.TeamColor and col ~= Config.RoleCustomColor) and col or nil
                RoleCache[player] = { Label = label, Category = cat, CustomTeamColor = teamCol }
                if Config.RoleNotifyAlerts and (cat == "Murderer" or cat == "Sheriff") then
                    if RoleAlertCache[player] ~= cat then
                        RoleAlertCache[player] = cat
                        Library:Notify(string.format("[Role] %s -> %s", player.Name, label), 4)
                    end
                end
            else
                table.insert(pending, player)
            end
        end
    end

    local allowInnocentFallback = (Config.RoleDetectionMode == "Auto (All)" or Config.RoleDetectionMode == "Tools & Backpack")
        and (serverHasActiveRoles or Config.RoleShowUnassigned)

    for _, player in ipairs(pending) do
        if allowInnocentFallback and GetAliveEntry(player) then
            RoleCache[player] = { Label = "Innocent", Category = "Innocent", CustomTeamColor = nil }
        else
            RoleCache[player] = nil
        end
        RoleAlertCache[player] = nil
    end
end

local ChamsTimer = 0
local LastLockedPlayer = nil

local function UpdateChams(lockedPlayer, dt)
    local roleChamsActive = Config.RoleESPEnabled and Config.RoleChams
    if not Config.ChamsEnabled and not roleChamsActive then
        if next(ChamsPool) ~= nil then
            for player, hl in pairs(ChamsPool) do
                local st = ChamsState[player]
                if not st or st.Enabled then
                    hl.Enabled = false
                    ChamsState[player] = { Enabled = false }
                end
            end
        end
        return
    end

    ChamsTimer += dt
    if ChamsTimer < 0.1 and lockedPlayer == LastLockedPlayer then
        return
    end
    ChamsTimer = 0
    LastLockedPlayer = lockedPlayer

    local cam = GetCamera()
    local camPos = cam.CFrame.Position
    local candidates = {}
    local bypassTeam = Config.RoleESPEnabled and Config.RoleIgnoreTeamCheck

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local entry = GetAliveEntry(player)
            if entry then
                local roleInfo = Config.RoleESPEnabled and RoleCache[player] or nil
                local isInnocentHidden = Config.RoleESPEnabled and Config.RoleHideInnocents and roleInfo and roleInfo.Category == "Innocent"
                if not isInnocentHidden then
                    local include = false
                    if Config.ChamsEnabled then
                        include = bypassTeam or ShouldTarget(player, Config.ChamsTeamCheck)
                    elseif roleChamsActive and roleInfo ~= nil then
                        include = bypassTeam or ShouldTarget(player, Config.ChamsTeamCheck)
                    end

                    if include then
                        local dist = (camPos - entry.HRP.Position).Magnitude
                        table.insert(candidates, { player = player, char = entry.Char, dist = dist, role = roleInfo })
                    end
                end
            end
        end
    end

    -- Respect Roblox's 31 Highlight cap by prioritizing closest threats
    table.sort(candidates, function(a, b) return a.dist < b.dist end)
    local activeSet = {}
    local limit = math.min(#candidates, 30)
    local depthMode = Config.ChamsAlwaysOnTop and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded

    for i = 1, limit do
        local item = candidates[i]
        local player = item.player
        local roleInfo = item.role
        activeSet[player] = true

        local hl = ChamsPool[player]
        if not hl or not hl.Parent then
            hl = Instance.new("Highlight")
            hl.Parent = ChamsFolder
            ChamsPool[player] = hl
            ChamsState[player] = nil
        end

        local fillCol = Config.ChamsFillColor
        local outCol = Config.ChamsOutlineColor
        if player == lockedPlayer then
            fillCol = Config.ESPTargetColor
            outCol = Config.ESPTargetColor
        elseif Config.RoleESPEnabled and (Config.RoleChamsOverride or not Config.ChamsEnabled) and roleInfo then
            local liveCol = GetLiveRoleColor(roleInfo)
            fillCol = liveCol
            outCol = liveCol
        end

        local st = ChamsState[player]
        if not st then
            st = {}
            ChamsState[player] = st
        end

        if st.Adornee ~= item.char then
            hl.Adornee = item.char
            st.Adornee = item.char
        end
        if st.DepthMode ~= depthMode then
            hl.DepthMode = depthMode
            st.DepthMode = depthMode
        end
        if st.FillColor ~= fillCol then
            hl.FillColor = fillCol
            st.FillColor = fillCol
        end
        if st.FillT ~= Config.ChamsFillTransparency then
            hl.FillTransparency = Config.ChamsFillTransparency
            st.FillT = Config.ChamsFillTransparency
        end
        if st.OutColor ~= outCol then
            hl.OutlineColor = outCol
            st.OutColor = outCol
        end
        if st.OutT ~= Config.ChamsOutlineTransparency then
            hl.OutlineTransparency = Config.ChamsOutlineTransparency
            st.OutT = Config.ChamsOutlineTransparency
        end
        if st.Enabled ~= true then
            hl.Enabled = true
            st.Enabled = true
        end
    end

    for player, hl in pairs(ChamsPool) do
        if not activeSet[player] then
            local st = ChamsState[player]
            if not st or st.Enabled then
                hl.Enabled = false
                if st then st.Enabled = false end
            end
        end
    end
end

local WasZooming = false

Track(RunService.RenderStepped:Connect(function(dt)
    if Library.Unloaded then return end

    local cam = GetCamera()
    if not cam then return end

    HueTick = (HueTick + dt * 0.35) % 1
    FrameCount += 1
    if (tick() - FrameTimer) >= 0.5 then
        CurrentFPS = math.floor(FrameCount / (tick() - FrameTimer) + 0.5)
        FrameCount = 0
        FrameTimer = tick()

        if Config.ShowWatermark then
            local ping = 0
            pcall(function()
                ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
            end)
            Library:SetWatermark(string.format("Solana v2.3  |  %d FPS  |  %d ms  |  %s", CurrentFPS, ping, os.date("%H:%M:%S")))
        end
    end

    -- Refresh Role ESP every ~0.35s (or immediately when toggled/changed)
    if Config.RoleESPEnabled then
        RoleTimer += dt
        if ForceRoleRefresh or RoleTimer >= 0.35 then
            ForceRoleRefresh = false
            RoleTimer = 0
            RefreshRoles()
        end
    elseif next(RoleCache) ~= nil then
        table.clear(RoleCache)
        DroppedGunTarget = nil
        DroppedGunPart = nil
        DroppedGunHighlight.Enabled = false
    end

    -- Refresh Silent Aim cache (once per frame, recursion-free)
    if Config.SilentAimEnabled then
        CachedSilentTarget, CachedSilentPlayer = FindClosestTarget(
            Config.SilentAimPart,
            Config.SilentAimFOV,
            Config.SilentAimMaxDistance,
            Config.SilentAimTeamCheck,
            Config.SilentAimVisibleCheck,
            Config.SilentAimOrigin
        )
    else
        CachedSilentTarget, CachedSilentPlayer = nil, nil
    end

    -- Aimbot update
    local aimHeld = Config.AimbotEnabled and Options.AimbotKey and Options.AimbotKey:GetState()
    if aimHeld then
        local validSticky = false
        if Config.AimbotSticky and ActiveAimbotPlayer and ActiveAimbotTarget and ActiveAimbotTarget.Parent then
            if GetAliveEntry(ActiveAimbotPlayer) and ShouldTarget(ActiveAimbotPlayer, Config.AimbotTeamCheck) then
                local sp, onScreen = cam:WorldToViewportPoint(ActiveAimbotTarget.Position)
                local dist = (Vector2.new(sp.X, sp.Y) - GetOriginPoint(Config.AimbotOrigin)).Magnitude
                local worldDist = (cam.CFrame.Position - ActiveAimbotTarget.Position).Magnitude
                if onScreen and dist <= Config.AimbotFOV * 1.15 and worldDist <= Config.AimbotMaxDistance then
                    if not Config.AimbotVisibleCheck or IsVisible(ActiveAimbotTarget) then
                        validSticky = true
                    end
                end
            end
        end

        if not validSticky then
            ActiveAimbotTarget, ActiveAimbotPlayer = FindClosestTarget(
                Config.AimbotPart,
                Config.AimbotFOV,
                Config.AimbotMaxDistance,
                Config.AimbotTeamCheck,
                Config.AimbotVisibleCheck,
                Config.AimbotOrigin
            )
        end

        if ActiveAimbotTarget then
            local aimPos = GetPredictedPosition(ActiveAimbotTarget, Config.AimbotPrediction, Config.AimbotPredictionAmount)
            if Config.AimbotMode == "Mouse" and HasMouseMove then
                local sp = cam:WorldToViewportPoint(aimPos)
                local mousePos = UserInputService:GetMouseLocation()
                local delta = Vector2.new(sp.X, sp.Y) - mousePos
                local factor = Config.AimbotSmoothness <= 1 and 1 or (1 - math.exp(-(22 - Config.AimbotSmoothness) * dt))
                local stepX = math.clamp(delta.X * factor, -250, 250)
                local stepY = math.clamp(delta.Y * factor, -250, 250)
                mousemoverel(stepX, stepY)
            else
                local targetCF = CFrame.new(cam.CFrame.Position, aimPos)
                local alpha = Config.AimbotSmoothness <= 1 and 1 or math.clamp(1 - math.exp(-(22 - Config.AimbotSmoothness) * dt), 0.02, 1)
                cam.CFrame = cam.CFrame:Lerp(targetCF, alpha)
            end
        end
    else
        ActiveAimbotTarget, ActiveAimbotPlayer = nil, nil
    end

    local lockedPlayer = ActiveAimbotPlayer or CachedSilentPlayer
    local lockedPart = ActiveAimbotTarget or CachedSilentTarget

    -- Visuals enforcement (dirty-checked so Roblox Lighting/FOV doesn't rebuild every frame)
    local zoomHeld = Config.FOVZoomEnabled and Options.FOVZoomKey and Options.FOVZoomKey:GetState()
    if zoomHeld then
        if not WasZooming and not Config.FOVChangerEnabled then
            OriginalFOV = cam.FieldOfView
        end
        WasZooming = true
        local targetFov = Config.FOVZoomAmount
        if math.abs(cam.FieldOfView - targetFov) > 0.1 then
            cam.FieldOfView = cam.FieldOfView + (targetFov - cam.FieldOfView) * math.clamp(1 - math.exp(-16 * dt), 0.1, 1)
        end
    elseif Config.FOVChangerEnabled then
        local targetFov = Config.CameraFOV
        if math.abs(cam.FieldOfView - targetFov) > 0.1 then
            cam.FieldOfView = WasZooming
                and (cam.FieldOfView + (targetFov - cam.FieldOfView) * math.clamp(1 - math.exp(-16 * dt), 0.1, 1))
                or targetFov
        else
            WasZooming = false
        end
    elseif WasZooming then
        if math.abs(cam.FieldOfView - OriginalFOV) > 0.15 then
            cam.FieldOfView = cam.FieldOfView + (OriginalFOV - cam.FieldOfView) * math.clamp(1 - math.exp(-16 * dt), 0.1, 1)
        else
            cam.FieldOfView = OriginalFOV
            WasZooming = false
        end
    end

    if Config.AmbientEnabled then
        if Lighting.Ambient ~= Config.AmbientColor then
            Lighting.Ambient = Config.AmbientColor
        end
        if Lighting.OutdoorAmbient ~= Config.OutdoorAmbientColor then
            Lighting.OutdoorAmbient = Config.OutdoorAmbientColor
        end
    end
    if Config.ColorShiftEnabled then
        if Lighting.ColorShift_Top ~= Config.ColorShiftTop then
            Lighting.ColorShift_Top = Config.ColorShiftTop
        end
        if Lighting.ColorShift_Bottom ~= Config.ColorShiftBottom then
            Lighting.ColorShift_Bottom = Config.ColorShiftBottom
        end
    end
    if Config.FullbrightEnabled then
        if Lighting.Brightness ~= Config.FullbrightBrightness then
            Lighting.Brightness = Config.FullbrightBrightness
        end
        if Lighting.GlobalShadows ~= false then
            Lighting.GlobalShadows = false
        end
        if Lighting.ExposureCompensation ~= 0 then
            Lighting.ExposureCompensation = 0
        end
        if not Config.TimeEnabled and Lighting.ClockTime ~= 14 then
            Lighting.ClockTime = 14
        end
    elseif Config.NoShadowsEnabled and Lighting.GlobalShadows ~= false then
        Lighting.GlobalShadows = false
    end
    if Config.TimeEnabled and Lighting.ClockTime ~= Config.ClockTime then
        Lighting.ClockTime = Config.ClockTime
    end
    if Config.NoFogEnabled then
        if Lighting.FogEnd < 9e5 then Lighting.FogEnd = 1e6 end
        if Lighting.FogStart < 9e5 then Lighting.FogStart = 1e6 end
    elseif Config.CustomFogEnabled then
        if Lighting.FogColor ~= Config.CustomFogColor then Lighting.FogColor = Config.CustomFogColor end
        if Lighting.FogStart ~= Config.CustomFogStart then Lighting.FogStart = Config.CustomFogStart end
        if Lighting.FogEnd ~= Config.CustomFogEnd then Lighting.FogEnd = Config.CustomFogEnd end
    end
    if Config.DisableReflections then
        if Lighting.EnvironmentDiffuseScale ~= 0 then Lighting.EnvironmentDiffuseScale = 0 end
        if Lighting.EnvironmentSpecularScale ~= 0 then Lighting.EnvironmentSpecularScale = 0 end
    end

    -- Self Chams
    if Config.SelfChamsEnabled and LocalPlayer.Character then
        if SelfHighlight.Adornee ~= LocalPlayer.Character then
            SelfHighlight.Adornee = LocalPlayer.Character
        end
        local selfFill = Config.SelfChamsRainbow and Color3.fromHSV(HueTick, 0.85, 1) or Config.SelfChamsFillColor
        if SelfHighlight.FillColor ~= selfFill then SelfHighlight.FillColor = selfFill end
        if SelfHighlight.OutlineColor ~= Config.SelfChamsOutlineColor then SelfHighlight.OutlineColor = Config.SelfChamsOutlineColor end
        if SelfHighlight.FillTransparency ~= Config.SelfChamsFillTransparency then SelfHighlight.FillTransparency = Config.SelfChamsFillTransparency end
        if not SelfHighlight.Enabled then SelfHighlight.Enabled = true end
    elseif SelfHighlight.Enabled then
        SelfHighlight.Enabled = false
    end

    -- Third-person & camera offset (dirty-checked)
    if Config.ThirdPersonEnabled then
        if LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
            LocalPlayer.CameraMode = Enum.CameraMode.Classic
        end
        if LocalPlayer.CameraMinZoomDistance ~= Config.ThirdPersonDistance then
            LocalPlayer.CameraMinZoomDistance = Config.ThirdPersonDistance
        end
        if LocalPlayer.CameraMaxZoomDistance ~= Config.ThirdPersonDistance then
            LocalPlayer.CameraMaxZoomDistance = Config.ThirdPersonDistance
        end
    end
    if Config.CameraOffsetEnabled then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            local targetOff = Vector3.new(Config.CameraOffsetX, Config.CameraOffsetY, 0)
            if hum.CameraOffset ~= targetOff then
                hum.CameraOffset = targetOff
            end
        end
    end

    -- Update Chams (10 Hz throttled + dirty checked)
    UpdateChams(lockedPlayer, dt)

    -- Drawing Overlays
    if HasDrawing then
        -- Aimbot FOV Circle (dirty checked)
        local aimOrigin = nil
        if Config.ShowAimbotFOV then
            aimOrigin = GetOriginPoint(Config.AimbotOrigin)
            if not AimFOVShown then
                AimFOVShown = true
                AimFOVOutline.Visible = true
                AimFOVCircle.Visible = true
            end
            AimFOVOutline.Position = aimOrigin
            AimFOVOutline.Radius = Config.AimbotFOV
            AimFOVCircle.Position = aimOrigin
            AimFOVCircle.Radius = Config.AimbotFOV
            AimFOVCircle.Color = Config.AimbotFOVColor
            if Config.AimbotFOVFilled then
                if not AimFillShown then
                    AimFillShown = true
                    AimFOVFill.Visible = true
                end
                AimFOVFill.Position = aimOrigin
                AimFOVFill.Radius = Config.AimbotFOV
                AimFOVFill.Color = Config.AimbotFOVColor
            elseif AimFillShown then
                AimFillShown = false
                AimFOVFill.Visible = false
            end
        elseif AimFOVShown then
            AimFOVShown = false
            AimFOVOutline.Visible = false
            AimFOVCircle.Visible = false
            if AimFillShown then
                AimFillShown = false
                AimFOVFill.Visible = false
            end
        end

        -- Silent Aim FOV Circle (dirty checked)
        local silentOrigin = nil
        if Config.ShowSilentFOV then
            silentOrigin = GetOriginPoint(Config.SilentAimOrigin)
            if not SilentFOVShown then
                SilentFOVShown = true
                SilentFOVOutline.Visible = true
                SilentFOVCircle.Visible = true
            end
            SilentFOVOutline.Position = silentOrigin
            SilentFOVOutline.Radius = Config.SilentAimFOV
            SilentFOVCircle.Position = silentOrigin
            SilentFOVCircle.Radius = Config.SilentAimFOV
            SilentFOVCircle.Color = Config.SilentFOVColor
        elseif SilentFOVShown then
            SilentFOVShown = false
            SilentFOVOutline.Visible = false
            SilentFOVCircle.Visible = false
        end

        -- Target Snapline (dirty checked)
        local snapDrawn = false
        if Config.ShowTargetLine and lockedPart and lockedPart.Parent then
            local sp, onScreen = cam:WorldToViewportPoint(lockedPart.Position)
            if onScreen and sp.Z >= 0.5 then
                local fromPos = ActiveAimbotTarget
                    and (aimOrigin or GetOriginPoint(Config.AimbotOrigin))
                    or (silentOrigin or GetOriginPoint(Config.SilentAimOrigin))
                local toPos = Vector2.new(sp.X, sp.Y)
                if not SnapLineShown then
                    SnapLineShown = true
                    TargetSnapOutline.Visible = true
                    TargetSnapLine.Visible = true
                end
                TargetSnapOutline.From = fromPos
                TargetSnapOutline.To = toPos
                TargetSnapLine.From = fromPos
                TargetSnapLine.To = toPos
                TargetSnapLine.Color = Config.TargetLineColor
                snapDrawn = true
            end
        end
        if not snapDrawn and SnapLineShown then
            SnapLineShown = false
            TargetSnapOutline.Visible = false
            TargetSnapLine.Visible = false
        end

        -- Jewish Crosshair (Star of David, dirty checked)
        if Config.CrosshairEnabled then
            local chCenter = Config.CrosshairFollowMouse
                and UserInputService:GetMouseLocation()
                or Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)

            if Config.CrosshairSpin then
                CrosshairAngle = (CrosshairAngle + math.rad(Config.CrosshairSpinSpeed) * dt) % (math.pi * 2)
            else
                CrosshairAngle = 0
            end

            local r = Config.CrosshairSize
            if Config.CrosshairPulse then
                r = r * (0.85 + 0.25 * math.sin(tick() * 4))
            end

            local chColor = Config.CrosshairRainbow and Color3.fromHSV(HueTick, 0.85, 1) or Config.CrosshairColor
            local t1, t2 = {}, {}
            for i = 0, 2 do
                local a1 = CrosshairAngle + (i * (2 * math.pi / 3)) - math.pi * 0.5
                local a2 = a1 + math.pi
                t1[i + 1] = chCenter + Vector2.new(math.cos(a1) * r, math.sin(a1) * r)
                t2[i + 1] = chCenter + Vector2.new(math.cos(a2) * r, math.sin(a2) * r)
            end

            local segs = {
                { t1[1], t1[2] }, { t1[2], t1[3] }, { t1[3], t1[1] },
                { t2[1], t2[2] }, { t2[2], t2[3] }, { t2[3], t2[1] },
            }
            local needOut = Config.CrosshairOutline
            for i = 1, 6 do
                local out = CrosshairOutlines[i]
                local fg = CrosshairLines[i]
                if needOut then
                    if not CrosshairOutShown then out.Visible = true end
                    out.From = segs[i][1]
                    out.To = segs[i][2]
                    out.Thickness = Config.CrosshairThickness + 2
                elseif CrosshairOutShown then
                    out.Visible = false
                end
                if not CrosshairShown then fg.Visible = true end
                fg.From = segs[i][1]
                fg.To = segs[i][2]
                fg.Color = chColor
                fg.Thickness = Config.CrosshairThickness
            end
            CrosshairOutShown = needOut
            CrosshairShown = true

            if Config.CrosshairCenterDot then
                local dotR = math.max(1.8, Config.CrosshairThickness * 0.85)
                if not CrosshairDotShown then
                    CrosshairDotShown = true
                    CrosshairDot.Visible = true
                end
                CrosshairDotOutline.Position = chCenter
                CrosshairDotOutline.Radius = dotR + 1
                CrosshairDotOutline.Visible = needOut
                CrosshairDot.Position = chCenter
                CrosshairDot.Radius = dotR
                CrosshairDot.Color = chColor
            elseif CrosshairDotShown then
                CrosshairDotShown = false
                CrosshairDotOutline.Visible = false
                CrosshairDot.Visible = false
            end
        elseif CrosshairShown then
            CrosshairShown = false
            CrosshairOutShown = false
            CrosshairDotShown = false
            for i = 1, 6 do
                CrosshairOutlines[i].Visible = false
                CrosshairLines[i].Visible = false
            end
            CrosshairDotOutline.Visible = false
            CrosshairDot.Visible = false
        end

        -- Dropped Gun ESP Overlay (MM2 / GunDrop)
        local gunDrawn = false
        if Config.RoleESPEnabled and Config.DroppedGunESP and DroppedGunPart and DroppedGunPart.Parent then
            local gsp, gon = cam:WorldToViewportPoint(DroppedGunPart.Position)
            if gon and gsp.Z >= 0.5 then
                local gDist = (cam.CFrame.Position - DroppedGunPart.Position).Magnitude
                DroppedGunText.Font = FontMap[Config.ESPFont] or FontMap.Plex
                DroppedGunText.Size = Config.ESPTextSize
                DroppedGunText.Color = Config.DroppedGunColor
                DroppedGunText.Text = FormatText(string.format("[DROPPED GUN] %dm", math.floor(gDist + 0.5)))
                DroppedGunText.Position = Vector2.new(gsp.X, gsp.Y - 10)
                if not DroppedGunShown then
                    DroppedGunShown = true
                    DroppedGunText.Visible = true
                end
                gunDrawn = true
            end
        end
        if not gunDrawn and DroppedGunShown then
            DroppedGunShown = false
            DroppedGunText.Visible = false
        end

        -- CS:GO + Role ESP Rendering (fast cached lookup + lazy per-feature allocation)
        local espActive = Config.ESPEnabled or Config.RoleESPEnabled
        if not espActive then
            for _, obj in pairs(ESPPool) do
                HideESP(obj)
                if obj.Skeleton then PruneSkeleton(obj) end
            end
            return
        end

        local vp = cam.ViewportSize
        local camPos = cam.CFrame.Position
        local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
        local fontId = FontMap[Config.ESPFont] or FontMap.Plex
        local textSize = Config.ESPTextSize
        local tracerFrom = center
        if Config.ESPTracerOrigin == "Bottom" then
            tracerFrom = Vector2.new(vp.X * 0.5, vp.Y)
        elseif Config.ESPTracerOrigin == "Top" then
            tracerFrom = Vector2.new(vp.X * 0.5, 0)
        elseif Config.ESPTracerOrigin == "Mouse" then
            tracerFrom = UserInputService:GetMouseLocation()
        end

        local bypassTeam = Config.RoleESPEnabled and Config.RoleIgnoreTeamCheck
        local maxDistSq = Config.ESPMaxDistance * Config.ESPMaxDistance
        local skelEnabled = Config.ESPEnabled and Config.ESPSkeleton

        for player, obj in pairs(ESPPool) do
            if not skelEnabled and obj.Skeleton then
                PruneSkeleton(obj)
            end

            local rendered = false
            local entry = GetAliveEntry(player)
            if entry then
                local isMate = IsTeammate(player)
                local allow = bypassTeam or (not isMate) or Config.ESPShowTeam or (not Config.ESPTeamCheck)
                local roleInfo = Config.RoleESPEnabled and RoleCache[player] or nil

                if allow and Config.RoleESPEnabled and Config.RoleHideInnocents and roleInfo and roleInfo.Category == "Innocent" then
                    allow = false
                end

                if allow then
                    local hrp = entry.HRP
                    local hum = entry.Humanoid
                    local diff = camPos - hrp.Position
                    local distSq = diff:Dot(diff)

                    if distSq <= maxDistSq then
                        local dist = math.sqrt(distSq)
                        local x, y, w, h, isOnScreen = ComputeCharacterBoundsFast(entry, cam, vp)
                        local isLocked = (player == lockedPlayer)
                        local roleCol = GetLiveRoleColor(roleInfo)
                        local baseColor = isMate and Config.ESPTeamColor or Config.ESPBoxColor
                        if Config.RoleESPEnabled and Config.RoleColorOverride and roleCol then
                            baseColor = roleCol
                        end
                        local mainColor = isLocked and Config.ESPTargetColor or baseColor

                        if x then
                            rendered = true
                            obj._anyVisible = true
                            SetOffscreenVisible(obj, false)

                            local drawBox = (Config.ESPEnabled or (Config.RoleESPEnabled and Config.RoleBoxes and roleInfo ~= nil))
                            if Config.ESPEnabled and Config.ESPBoxFill and Config.ESPBoxStyle ~= "None" then
                                EnsureBoxFill(obj)
                                obj.BoxFill.Position = Vector2.new(x, y)
                                obj.BoxFill.Size = Vector2.new(w, h)
                                obj.BoxFill.Color = mainColor
                                obj.BoxFill.Transparency = Config.ESPBoxFillTransparency
                                SetFillVisible(obj, true)
                            else
                                SetFillVisible(obj, false)
                            end

                            -- Boxes
                            if drawBox and Config.ESPBoxStyle == "Full" then
                                SetCornerVisible(obj, false)
                                EnsureBox(obj)
                                obj.BoxOutline.Position = Vector2.new(x, y)
                                obj.BoxOutline.Size = Vector2.new(w, h)
                                obj.Box.Position = Vector2.new(x, y)
                                obj.Box.Size = Vector2.new(w, h)
                                obj.Box.Color = mainColor
                                SetBoxVisible(obj, true)
                            elseif drawBox and Config.ESPBoxStyle == "Corner" then
                                SetBoxVisible(obj, false)
                                EnsureCorners(obj)
                                DrawCornerBox(obj, x, y, w, h, mainColor)
                                obj._cornerShown = true
                            else
                                SetBoxVisible(obj, false)
                                SetCornerVisible(obj, false)
                            end

                            -- Health Bar + HP text
                            local maxHp = math.max(hum.MaxHealth, 1)
                            local hpRatio = math.clamp(hum.Health / maxHp, 0, 1)
                            if Config.ESPEnabled and Config.ESPHealthBar then
                                EnsureHealth(obj)
                                local barH = math.max(1, h * hpRatio)
                                obj.HealthOutline.Position = Vector2.new(x - 6, y - 1)
                                obj.HealthOutline.Size = Vector2.new(4, h + 2)
                                obj.HealthBar.Position = Vector2.new(x - 5, y + (h - barH))
                                obj.HealthBar.Size = Vector2.new(2, barH)
                                obj.HealthBar.Color = Color3.fromRGB(math.floor(255 * (1 - hpRatio)), math.floor(255 * hpRatio), 30)
                                SetHealthVisible(obj, true)

                                if Config.ESPHealthText and hpRatio < 0.99 then
                                    EnsureHealthText(obj)
                                    local hpStr = tostring(math.floor(hum.Health + 0.5))
                                    local hpSz = math.max(10, textSize - 2)
                                    if obj._hpFont ~= fontId then obj.HealthText.Font = fontId; obj._hpFont = fontId end
                                    if obj._hpSize ~= hpSz then obj.HealthText.Size = hpSz; obj._hpSize = hpSz end
                                    obj.HealthText.Text = hpStr
                                    local textW = HasTextBounds and obj.HealthText.TextBounds.X or (#hpStr * hpSz * 0.55)
                                    if textW <= 0 then textW = (#hpStr * hpSz * 0.55) end
                                    obj.HealthText.Position = Vector2.new(x - 8 - textW, y + (h - barH) - 6)
                                    SetHealthTextVisible(obj, true)
                                else
                                    SetHealthTextVisible(obj, false)
                                end
                            else
                                SetHealthVisible(obj, false)
                                SetHealthTextVisible(obj, false)
                            end

                            -- Name
                            local showNames = (Config.ESPEnabled and Config.ESPNames) or (Config.RoleESPEnabled and roleInfo ~= nil)
                            if showNames then
                                EnsureName(obj)
                                if obj._nameFont ~= fontId then obj.Name.Font = fontId; obj._nameFont = fontId end
                                if obj._nameSize ~= textSize then obj.Name.Size = textSize; obj._nameSize = textSize end
                                local rawName = Config.ESPDisplayNames and player.DisplayName or player.Name
                                obj.Name.Text = FormatText(rawName)
                                obj.Name.Color = isLocked and Config.ESPTargetColor or Color3.new(1, 1, 1)
                                obj.Name.Position = Vector2.new(x + w * 0.5, y - textSize - 3)
                                SetNameVisible(obj, true)
                            else
                                SetNameVisible(obj, false)
                            end

                            -- Bottom stack (Weapon, Role, Distance)
                            local bottomY = y + h + 2
                            local tool = entry.Tool
                            if Config.ESPEnabled and Config.ESPWeapon and tool then
                                EnsureWeapon(obj)
                                local wSz = math.max(10, textSize - 1)
                                if obj._wepFont ~= fontId then obj.Weapon.Font = fontId; obj._wepFont = fontId end
                                if obj._wepSize ~= wSz then obj.Weapon.Size = wSz; obj._wepSize = wSz end
                                obj.Weapon.Text = FormatText(tool.Name)
                                obj.Weapon.Position = Vector2.new(x + w * 0.5, bottomY)
                                SetWeaponVisible(obj, true)
                                bottomY += textSize
                            else
                                SetWeaponVisible(obj, false)
                            end

                            -- Role Label
                            local showRoleText = Config.RoleESPEnabled and roleInfo ~= nil
                            if showRoleText and Config.RoleLabelPosition ~= "Right Flag" then
                                EnsureRole(obj)
                                local rSz = math.max(10, textSize - 1)
                                if obj._roleFont ~= fontId then obj.Role.Font = fontId; obj._roleFont = fontId end
                                if obj._roleSize ~= rSz then obj.Role.Size = rSz; obj._roleSize = rSz end
                                obj.Role.Text = FormatText("[" .. roleInfo.Label .. "]")
                                obj.Role.Color = isLocked and Config.ESPTargetColor or roleCol
                                if Config.RoleLabelPosition == "Above Name" then
                                    local offsetTop = showNames and (textSize * 2 + 4) or (textSize + 3)
                                    obj.Role.Position = Vector2.new(x + w * 0.5, y - offsetTop)
                                else
                                    obj.Role.Position = Vector2.new(x + w * 0.5, bottomY)
                                    bottomY += textSize
                                end
                                SetRoleVisible(obj, true)
                            else
                                SetRoleVisible(obj, false)
                            end

                            local showDist = (Config.ESPEnabled and Config.ESPDistance) or (Config.RoleESPEnabled and Config.RoleDistance and roleInfo ~= nil)
                            if showDist then
                                EnsureDistance(obj)
                                local dSz = math.max(10, textSize - 1)
                                if obj._distFont ~= fontId then obj.Distance.Font = fontId; obj._distFont = fontId end
                                if obj._distSize ~= dSz then obj.Distance.Size = dSz; obj._distSize = dSz end
                                obj.Distance.Text = string.format("%dm", math.floor(dist + 0.5))
                                obj.Distance.Position = Vector2.new(x + w * 0.5, bottomY)
                                SetDistVisible(obj, true)
                            else
                                SetDistVisible(obj, false)
                            end

                            -- Right-side CS:GO Flags (+ optional Role Flag)
                            if (Config.ESPEnabled and Config.ESPFlags) or (showRoleText and Config.RoleLabelPosition == "Right Flag") then
                                local flags = {}
                                if showRoleText and Config.RoleLabelPosition == "Right Flag" then
                                    table.insert(flags, FormatText(roleInfo.Label))
                                end
                                if Config.ESPEnabled and Config.ESPFlags then
                                    if isLocked then table.insert(flags, "LOCK") end
                                    if isMate and not bypassTeam then table.insert(flags, "TEAM") end
                                    if entry.HasFF then table.insert(flags, "FF") end
                                    local state = hum:GetState()
                                    if state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
                                        table.insert(flags, "AIR")
                                    end
                                    if hpRatio <= 0.25 then
                                        table.insert(flags, "LOW")
                                    end
                                end
                                if #flags > 0 then
                                    EnsureFlags(obj)
                                    local fSz = math.max(10, textSize - 2)
                                    if obj._flagFont ~= fontId then obj.Flags.Font = fontId; obj._flagFont = fontId end
                                    if obj._flagSize ~= fSz then obj.Flags.Size = fSz; obj._flagSize = fSz end
                                    obj.Flags.Color = isLocked and Config.ESPTargetColor
                                        or ((showRoleText and Config.RoleLabelPosition == "Right Flag") and roleCol or Color3.fromRGB(220, 220, 235))
                                    obj.Flags.Text = table.concat(flags, "\n")
                                    obj.Flags.Position = Vector2.new(x + w + 4, y)
                                    SetFlagsVisible(obj, true)
                                else
                                    SetFlagsVisible(obj, false)
                                end
                            else
                                SetFlagsVisible(obj, false)
                            end

                            -- Head Dot
                            local head = entry.Head
                            if Config.ESPEnabled and Config.ESPHeadDot and head then
                                local hsp, hon = cam:WorldToViewportPoint(head.Position)
                                if hon and hsp.Z >= 0.5 then
                                    EnsureHeadDot(obj)
                                    local dotR = math.clamp(w * 0.14, 2.5, 9)
                                    local dotCol = isLocked and Config.ESPTargetColor
                                        or ((Config.RoleESPEnabled and Config.RoleColorOverride and roleCol) and roleCol or Config.ESPHeadDotColor)
                                    obj.HeadDotOutline.Position = Vector2.new(hsp.X, hsp.Y)
                                    obj.HeadDotOutline.Radius = dotR
                                    obj.HeadDot.Position = Vector2.new(hsp.X, hsp.Y)
                                    obj.HeadDot.Radius = dotR
                                    obj.HeadDot.Color = dotCol
                                    SetHeadDotVisible(obj, true)
                                else
                                    SetHeadDotVisible(obj, false)
                                end
                            else
                                SetHeadDotVisible(obj, false)
                            end

                            -- Skeleton ESP (lazy allocated, cached parts)
                            if skelEnabled then
                                EnsureSkeleton(obj)
                                local bones = entry.IsR15 and R15Bones or R6Bones
                                local partsMap = entry.Parts
                                local skelCol = isLocked and Config.ESPTargetColor
                                    or ((Config.RoleESPEnabled and Config.RoleColorOverride and roleCol) and roleCol or Config.ESPSkeletonColor)
                                local skelThick = Config.ESPSkeletonThickness
                                obj._skelShown = true
                                for i = 1, 14 do
                                    local outLine = obj.SkeletonOutlines[i]
                                    local line = obj.Skeleton[i]
                                    local pair = bones[i]
                                    if pair then
                                        local p1 = partsMap[pair[1]]
                                        local p2 = partsMap[pair[2]]
                                        if p1 and p2 then
                                            local s1 = cam:WorldToViewportPoint(p1.Position)
                                            local s2 = cam:WorldToViewportPoint(p2.Position)
                                            if s1.Z >= 0.5 and s2.Z >= 0.5 then
                                                local v1 = Vector2.new(s1.X, s1.Y)
                                                local v2 = Vector2.new(s2.X, s2.Y)
                                                if Config.ESPSkeletonOutline then
                                                    outLine.From = v1
                                                    outLine.To = v2
                                                    outLine.Thickness = skelThick + 2
                                                    outLine.Visible = true
                                                else
                                                    outLine.Visible = false
                                                end
                                                line.From = v1
                                                line.To = v2
                                                line.Thickness = skelThick
                                                line.Color = skelCol
                                                line.Visible = true
                                            else
                                                outLine.Visible = false
                                                line.Visible = false
                                            end
                                        else
                                            outLine.Visible = false
                                            line.Visible = false
                                        end
                                    else
                                        outLine.Visible = false
                                        line.Visible = false
                                    end
                                end
                            else
                                SetSkeletonVisible(obj, false)
                            end

                            -- Tracer / Snapline
                            if Config.ESPEnabled and Config.ESPTracers then
                                EnsureTracer(obj)
                                local toPos = Vector2.new(x + w * 0.5, y + h)
                                local trCol = isLocked and Config.ESPTargetColor
                                    or ((Config.RoleESPEnabled and Config.RoleColorOverride and roleCol) and roleCol or Config.ESPTracerColor)
                                obj.TracerOutline.From = tracerFrom
                                obj.TracerOutline.To = toPos
                                obj.Tracer.From = tracerFrom
                                obj.Tracer.To = toPos
                                obj.Tracer.Color = trCol
                                SetTracerVisible(obj, true)
                            else
                                SetTracerVisible(obj, false)
                            end
                        elseif Config.ESPEnabled and Config.ESPOffscreen and not isOnScreen and (bypassTeam or not isMate) then
                            -- Off-screen directional arrow
                            HideESP(obj)
                            rendered = true
                            obj._anyVisible = true
                            EnsureOffscreen(obj)
                            local rel = cam.CFrame:PointToObjectSpace(hrp.Position)
                            local angle = (math.abs(rel.X) < 1e-4 and math.abs(rel.Y) < 1e-4)
                                and (-math.pi * 0.5)
                                or math.atan2(rel.Y, rel.X)
                            local dir = Vector2.new(math.cos(angle), -math.sin(angle))
                            local sz = Config.ESPOffscreenSize
                            local rawPos = center + dir * Config.ESPOffscreenRadius
                            local pos = Vector2.new(
                                math.clamp(rawPos.X, sz + 12, vp.X - sz - 12),
                                math.clamp(rawPos.Y, sz + 12, vp.Y - sz - 12)
                            )
                            local perp = Vector2.new(-dir.Y, dir.X)

                            local pA = pos + dir * sz
                            local pB = pos - dir * (sz * 0.6) + perp * (sz * 0.65)
                            local pC = pos - dir * (sz * 0.6) - perp * (sz * 0.65)

                            local arrowCol = isLocked and Config.ESPTargetColor
                                or ((Config.RoleESPEnabled and Config.RoleColorOverride and roleCol) and roleCol or Config.ESPOffscreenColor)

                            obj.OffscreenOutline.PointA = pA
                            obj.OffscreenOutline.PointB = pB
                            obj.OffscreenOutline.PointC = pC
                            obj.Offscreen.PointA = pA
                            obj.Offscreen.PointB = pB
                            obj.Offscreen.PointC = pC
                            obj.Offscreen.Color = arrowCol
                            SetOffscreenVisible(obj, true)
                        end
                    end
                end
            end

            if not rendered then
                HideESP(obj)
            end
        end
    end
end))

Track(RunService.Stepped:Connect(function()
    if Library.Unloaded then return end

    local char = LocalPlayer.Character
    if not char then return end

    -- Noclip (zero GetDescendants calls; iterates cached BaseParts)
    if Config.NoclipEnabled then
        for i = 1, #LocalNoclipParts do
            local part = LocalNoclipParts[i]
            if part and part.Parent then
                if SavedCollisions[part] == nil then
                    SavedCollisions[part] = part.CanCollide
                end
                if part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end

    -- Anti-Aim (safe yaw-only rotation; pauses automatically while seated/climbing/swimming)
    if Config.AntiAimEnabled then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        local cam = GetCamera()
        if hrp and hum and cam then
            local state = hum:GetState()
            if hum.Sit or state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Swimming then
                hum.AutoRotate = true
                return
            end
            hum.AutoRotate = false
            local vel = hrp.AssemblyLinearVelocity
            local yawRad = 0
            if Config.AntiAimMode == "Spinbot" then
                SpinAngle = (SpinAngle + Config.AntiAimSpeed) % 360
                yawRad = math.rad(SpinAngle)
            elseif Config.AntiAimMode == "Jitter" then
                JitterFlip = not JitterFlip
                local look = cam.CFrame.LookVector
                local base = math.atan2(-look.X, -look.Z) + math.rad(Config.AntiAimYawOffset)
                yawRad = base + math.rad(JitterFlip and Config.AntiAimJitterAngle or -Config.AntiAimJitterAngle)
            elseif Config.AntiAimMode == "Backwards" then
                local look = cam.CFrame.LookVector
                yawRad = math.atan2(-look.X, -look.Z) + math.pi
            elseif Config.AntiAimMode == "Random" then
                yawRad = math.rad(math.random(-180, 180))
            elseif Config.AntiAimMode == "Static" then
                local look = cam.CFrame.LookVector
                yawRad = math.atan2(-look.X, -look.Z) + math.rad(Config.AntiAimYawOffset)
            end
            hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, yawRad, 0)
            hrp.AssemblyLinearVelocity = vel
        end
    end
end))

RunService:BindToRenderStep("SolanaAspectRatio", Enum.RenderPriority.Last.Value, function()
    if Library.Unloaded or not Config.AspectRatioEnabled then return end
    local cam = GetCamera()
    if cam and math.abs(cam.CFrame.UpVector.Magnitude - 1) < 0.02 then
        cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, Config.AspectRatioValue, 0, 0, 0, 1)
    end
end)

--// =========================================================================
--// CLEAN UNLOAD HANDLER
--// =========================================================================
local function CleanupAll()
    pcall(function() RunService:UnbindFromRenderStep("SolanaAspectRatio") end)

    for _, conn in ipairs(Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(Connections)

    if HasDrawing then
        pcall(function()
            AimFOVOutline:Remove()
            AimFOVCircle:Remove()
            AimFOVFill:Remove()
            SilentFOVOutline:Remove()
            SilentFOVCircle:Remove()
            TargetSnapOutline:Remove()
            TargetSnapLine:Remove()
            DroppedGunText:Remove()
            for i = 1, 6 do
                CrosshairOutlines[i]:Remove()
                CrosshairLines[i]:Remove()
            end
            CrosshairDotOutline:Remove()
            CrosshairDot:Remove()
        end)
    end

    for player in pairs(ESPPool) do
        RemoveESP(player)
    end
    for player, entry in pairs(CharCache) do
        ClearCharEntry(entry)
        CharCache[player] = nil
    end
    table.clear(LocalNoclipParts)
    for player, hl in pairs(ChamsPool) do
        pcall(function() hl:Destroy() end)
        ChamsPool[player] = nil
    end
    table.clear(ChamsState)
    pcall(function() SelfHighlight:Destroy() end)
    pcall(function() DroppedGunHighlight:Destroy() end)
    pcall(function() ChamsFolder:Destroy() end)
    pcall(function() VibranceEffect:Destroy() end)
    pcall(function() SolanaBloom:Destroy() end)

    ApplySkyboxPreset("Default")
    ApplyLowTextures(false)
    ApplyDisableParticles(false)
    ApplyAtmosphereNoFog(false)
    ApplyPostEffects(false)
    RestoreCollisions()

    Lighting.Ambient = OriginalLighting.Ambient
    Lighting.OutdoorAmbient = OriginalLighting.OutdoorAmbient
    Lighting.ColorShift_Top = OriginalLighting.ColorShift_Top
    Lighting.ColorShift_Bottom = OriginalLighting.ColorShift_Bottom
    Lighting.Brightness = OriginalLighting.Brightness
    Lighting.ClockTime = OriginalLighting.ClockTime
    Lighting.FogEnd = OriginalLighting.FogEnd
    Lighting.FogStart = OriginalLighting.FogStart
    Lighting.FogColor = OriginalLighting.FogColor
    Lighting.EnvironmentDiffuseScale = OriginalLighting.EnvironmentDiffuseScale
    Lighting.EnvironmentSpecularScale = OriginalLighting.EnvironmentSpecularScale
    Lighting.GlobalShadows = OriginalLighting.GlobalShadows
    Lighting.ExposureCompensation = OriginalLighting.ExposureCompensation

    if GetCamera() then
        GetCamera().FieldOfView = OriginalFOV
    end
    LocalPlayer.CameraMode = OriginalCameraMode
    LocalPlayer.CameraMinZoomDistance = OriginalZoom.Min
    LocalPlayer.CameraMaxZoomDistance = OriginalZoom.Max

    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.AutoRotate = true
        hum.CameraOffset = Vector3.zero
    end

    Env.SolanaUnload = nil
end

Library:OnUnload(CleanupAll)
Env.SolanaUnload = function()
    if not Library.Unloaded then
        Library:Unload()
    else
        CleanupAll()
    end
end

pcall(function() SaveManager:LoadAutoloadConfig() end)
if Config.RoleESPEnabled then
    ForceRoleRefresh = true
end
Library:Notify("Solana v2.3 loaded  |  Press " .. tostring(Options.MenuKeybind.Value) .. " to toggle", 5)
