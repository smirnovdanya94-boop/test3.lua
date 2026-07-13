--[[
    ███╗   ███╗███╗   ███╗██████╗     ██╗  ██╗██╗   ██╗██████╗
    ████╗ ████║████╗ ████║██╔══██╗    ██║  ██║██║   ██║██╔══██╗
    ██╔████╔██║██╔████╔██║██████╔╝    ███████║██║   ██║██████╔╝
    ██║╚██╔╝██║██║╚██╔╝██║██╔═══╝     ██╔══██║██║   ██║██╔══██╗
    ██║ ╚═╝ ██║██║ ╚═╝ ██║██║         ██║  ██║╚██████╔╝██████╔╝
    ╚═╝     ╚═╝╚═╝     ╚═╝╚═╝         ╚═╝  ╚═╝ ╚═════╝ ╚═════╝
    
    MM2 Hub — Roblox Murder Mystery 2 Script
    Target: Roblox MM2, July 2026
    Executor: KRNL / Synapse X / Fluxus / Delta
    UI: Custom Orion-inspired dark theme
]]

-- ═══════════════════════════════════════════════════════════════
-- SERVICES & UTILITIES
-- ═══════════════════════════════════════════════════════════════

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

-- Protect GUI from screen capture / basic detection
local function GetHiddenUI()
    if gethui then
        return gethui()
    elseif syn and syn.protect_gui then
        local gui = Instance.new("ScreenGui")
        syn.protect_gui(gui)
        gui.Parent = game:GetService("CoreGui")
        return gui
    else
        local gui = Instance.new("ScreenGui")
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
        return gui
    end
end

local HubGui = GetHiddenUI()
HubGui.Name = HttpService:GenerateGUID(false)

-- Anti-detection string obfuscation
local function Obf(str)
    local result = ""
    for i = 1, #str do
        result = result .. string.char(string.byte(str, i) + 1)
    end
    return result
end

local function Deobf(str)
    local result = ""
    for i = 1, #str do
        result = result .. string.char(string.byte(str, i) - 1)
    end
    return result
end

-- Safe pcall wrapper
local function SafeCall(func, ...)
    local success, result = pcall(func, ...)
    if not success then
        warn("[MM2Hub] Error: " .. tostring(result))
    end
    return success, result
end

-- ═══════════════════════════════════════════════════════════════
-- CONFIGURATION SYSTEM
-- ═══════════════════════════════════════════════════════════════

local Config = {
    ESP = {
        Enabled = true,
        BoxESP = true,
        TracerESP = true,
        NameESP = true,
        Chams = true,
        ItemESP = true,
        MurdererAlert = true,
        MurdererColor = Color3.fromRGB(255, 0, 0),
        SheriffColor = Color3.fromRGB(0, 100, 255),
        InnocentColor = Color3.fromRGB(0, 255, 100),
        HeroColor = Color3.fromRGB(255, 255, 0),
        ItemColor = Color3.fromRGB(255, 215, 0),
        MaxDistance = 2000,
        BoxThickness = 1,
        TracerOrigin = "Bottom" -- Bottom, Center, Mouse
    },
    Combat = {
        AutoShoot = false,
        SilentAim = false,
        GunGrabber = true,
        KnifeReach = false,
        ReachDistance = 20,
        FOV = 150
    },
    Movement = {
        SpeedEnabled = false,
        SpeedValue = 100,
        JumpEnabled = false,
        JumpValue = 100,
        FlyEnabled = false,
        FlySpeed = 50,
        Noclip = false,
        AutoFarmCoins = false,
        AutoFarmXP = false
    },
    Misc = {
        Fullbright = false,
        XRay = false,
        GodMode = false,
        AntiAFK = true,
        ServerHop = false
    },
    Theme = {
        Primary = Color3.fromRGB(25, 25, 35),
        Secondary = Color3.fromRGB(35, 35, 50),
        Accent = Color3.fromRGB(147, 51, 234),
        Text = Color3.fromRGB(230, 230, 240),
        DarkText = Color3.fromRGB(150, 150, 170),
        Success = Color3.fromRGB(0, 255, 128),
        Error = Color3.fromRGB(255, 50, 50),
        Warning = Color3.fromRGB(255, 200, 0)
    }
}

-- Load saved config if exists
local function LoadConfig()
    local success, saved = pcall(function()
        if readfile then
            return HttpService:JSONDecode(readfile("MM2Hub_Config.json"))
        end
        return nil
    end)
    if success and saved then
        for category, values in pairs(saved) do
            if Config[category] then
                for key, value in pairs(values) do
                    Config[category][key] = value
                end
            end
        end
    end
end

local function SaveConfig()
    pcall(function()
        if writefile then
            writefile("MM2Hub_Config.json", HttpService:JSONEncode(Config))
        end
    end)
end

LoadConfig()

-- ═══════════════════════════════════════════════════════════════
-- NOTIFICATION SYSTEM
-- ═══════════════════════════════════════════════════════════════

local Notifications = {}
local NotifFrame

local function InitNotifications()
    NotifFrame = Instance.new("Frame")
    NotifFrame.Name = "Notifications"
    NotifFrame.Size = UDim2.new(0, 320, 0, 400)
    NotifFrame.Position = UDim2.new(1, -340, 0, 20)
    NotifFrame.BackgroundTransparency = 1
    NotifFrame.Parent = HubGui
    
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    layout.Padding = UDim.new(0, 8)
    layout.Parent = NotifFrame
end

local function Notify(title, text, type, duration)
    duration = duration or 3
    type = type or "info"
    
    local colors = {
        info = Config.Theme.Accent,
        success = Config.Theme.Success,
        error = Config.Theme.Error,
        warning = Config.Theme.Warning
    }
    
    local notif = Instance.new("Frame")
    notif.Size = UDim2.new(0, 300, 0, 70)
    notif.BackgroundColor3 = Config.Theme.Secondary
    notif.BorderSizePixel = 0
    notif.Parent = NotifFrame
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = notif
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = colors[type]
    stroke.Thickness = 1.5
    stroke.Parent = notif
    
    local icon = Instance.new("TextLabel")
    icon.Size = UDim2.new(0, 30, 0, 30)
    icon.Position = UDim2.new(0, 10, 0, 10)
    icon.BackgroundTransparency = 1
    icon.Text = type == "success" and "✓" or type == "error" and "✗" or type == "warning" and "!" or "ℹ"
    icon.TextColor3 = colors[type]
    icon.TextSize = 20
    icon.Font = Enum.Font.GothamBold
    icon.Parent = notif
    
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Size = UDim2.new(0, 240, 0, 20)
    titleLabel.Position = UDim2.new(0, 45, 0, 8)
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = title
    titleLabel.TextColor3 = Config.Theme.Text
    titleLabel.TextSize = 14
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.Parent = notif
    
    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(0, 240, 0, 35)
    textLabel.Position = UDim2.new(0, 45, 0, 28)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = text
    textLabel.TextColor3 = Config.Theme.DarkText
    textLabel.TextSize = 12
    textLabel.Font = Enum.Font.Gotham
    textLabel.TextXAlignment = Enum.TextXAlignment.Left
    textLabel.TextWrapped = true
    textLabel.Parent = notif
    
    notif.Size = UDim2.new(0, 300, 0, 0)
    TweenService:Create(notif, TweenInfo.new(0.3), {Size = UDim2.new(0, 300, 0, 70)}):Play()
    
    task.delay(duration, function()
        local tween = TweenService:Create(notif, TweenInfo.new(0.3), {Size = UDim2.new(0, 300, 0, 0)})
        tween:Play()
        tween.Completed:Wait()
        notif:Destroy()
    end)
end

InitNotifications()

-- ═══════════════════════════════════════════════════════════════
-- ROLE DETECTION SYSTEM
-- ═══════════════════════════════════════════════════════════════

local RoleSystem = {
    Murderer = nil,
    Sheriff = nil,
    Hero = nil,
    Innocents = {},
    Roles = {}
}

local function GetPlayerRole(player)
    if not player or not player.Character then return "Unknown" end
    
    local backpack = player:FindFirstChild("Backpack")
    local character = player.Character
    
    -- Check for knife (Murderer)
    if backpack and backpack:FindFirstChild("Knife") then
        return "Murderer"
    end
    if character:FindFirstChild("Knife") then
        return "Murderer"
    end
    
    -- Check for gun (Sheriff)
    if backpack and backpack:FindFirstChild("Gun") then
        return "Sheriff"
    end
    if character:FindFirstChild("Gun") then
        return "Sheriff"
    end
    
    -- Check for hero (has gun after sheriff dies)
    -- In MM2, hero gets gun when sheriff dies
    if player.Name ~= LocalPlayer.Name then
        -- Additional checks for hero status
        local status = player:FindFirstChild("Status")
        if status and status:FindFirstChild("Role") then
            return status.Role.Value
        end
    end
    
    return "Innocent"
end

local function UpdateRoles()
    RoleSystem.Murderer = nil
    RoleSystem.Sheriff = nil
    RoleSystem.Hero = nil
    RoleSystem.Innocents = {}
    RoleSystem.Roles = {}
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        
        local role = GetPlayerRole(player)
        RoleSystem.Roles[player] = role
        
        if role == "Murderer" then
            RoleSystem.Murderer = player
            if Config.ESP.MurdererAlert and not RoleSystem.MurdererNotified then
                RoleSystem.MurdererNotified = true
                Notify("Murderer Detected!", player.Name .. " is the Murderer!", "error", 5)
            end
        elseif role == "Sheriff" then
            RoleSystem.Sheriff = player
        elseif role == "Hero" then
            RoleSystem.Hero = player
        else
            table.insert(RoleSystem.Innocents, player)
        end
    end
end

-- Role detection loop
task.spawn(function()
    while true do
        SafeCall(UpdateRoles)
        task.wait(0.5)
    end
end)

-- ═══════════════════════════════════════════════════════════════
-- ESP SYSTEM
-- ═══════════════════════════════════════════════════════════════

local ESPSystem = {
    Drawings = {},
    Highlights = {},
    ItemDrawings = {},
    Connections = {}
}

local function WorldToScreen(position)
    local screenPos, onScreen = Camera:WorldToViewportPoint(position)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen, screenPos.Z
end

local function GetBoundingBox(character)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    
    local head = character:FindFirstChild("Head")
    if not head then return nil end
    
    local rootPos = hrp.Position
    local headPos = head.Position
    local size = character:GetExtentsSize()
    
    local top = WorldToScreen(headPos + Vector3.new(0, 1, 0))
    local bottom = WorldToScreen(rootPos - Vector3.new(0, 3, 0))
    
    if not top or not bottom then return nil end
    
    local height = math.abs(top.Y - bottom.Y)
    local width = height * 0.6
    
    return {
        TopLeft = Vector2.new(top.X - width/2, top.Y),
        TopRight = Vector2.new(top.X + width/2, top.Y),
        BottomLeft = Vector2.new(bottom.X - width/2, bottom.Y),
        BottomRight = Vector2.new(bottom.X + width/2, bottom.Y),
        Center = Vector2.new(top.X, (top.Y + bottom.Y) / 2),
        Height = height,
        Width = width,
        Distance = (rootPos - Camera.CFrame.Position).Magnitude
    }
end

local function GetRoleColor(role)
    if role == "Murderer" then return Config.ESP.MurdererColor
    elseif role == "Sheriff" then return Config.ESP.SheriffColor
    elseif role == "Hero" then return Config.ESP.HeroColor
    else return Config.ESP.InnocentColor end
end

local function CreateDrawing(type, props)
    local drawing = Drawing.new(type)
    for prop, value in pairs(props) do
        drawing[prop] = value
    end
    return drawing
end

local function CreatePlayerESP(player)
    if ESPSystem.Drawings[player] then return end
    
    local drawings = {
        Box = CreateDrawing("Square", {
            Visible = false,
            Thickness = Config.ESP.BoxThickness,
            Filled = false,
            Transparency = 0.8
        }),
        Tracer = CreateDrawing("Line", {
            Visible = false,
            Thickness = 1,
            Transparency = 0.6
        }),
        Name = CreateDrawing("Text", {
            Visible = false,
            Size = 13,
            Center = true,
            Outline = true,
            OutlineColor = Color3.new(0, 0, 0),
            Font = Drawing.Fonts.UI
        }),
        HealthBar = CreateDrawing("Square", {
            Visible = false,
            Thickness = 1,
            Filled = true,
            Transparency = 0.8
        }),
        HealthBarOutline = CreateDrawing("Square", {
            Visible = false,
            Thickness = 1,
            Filled = false,
            Transparency = 0.5
        })
    }
    
    ESPSystem.Drawings[player] = drawings
    
    -- Chams (Highlight)
    local highlight = Instance.new("Highlight")
    highlight.Name = HttpService:GenerateGUID(false)
    highlight.FillTransparency = 0.7
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = HubGui
    ESPSystem.Highlights[player] = highlight
end

local function RemovePlayerESP(player)
    local drawings = ESPSystem.Drawings[player]
    if drawings then
        for _, drawing in pairs(drawings) do
            drawing:Remove()
        end
        ESPSystem.Drawings[player] = nil
    end
    
    local highlight = ESPSystem.Highlights[player]
    if highlight then
        highlight:Destroy()
        ESPSystem.Highlights[player] = nil
    end
end

local function UpdateESP()
    if not Config.ESP.Enabled then
        for player, drawings in pairs(ESPSystem.Drawings) do
            for _, drawing in pairs(drawings) do
                drawing.Visible = false
            end
        end
        for _, highlight in pairs(ESPSystem.Highlights) do
            highlight.Enabled = false
        end
        return
    end
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        
        local character = player.Character
        if not character then
            local drawings = ESPSystem.Drawings[player]
            if drawings then
                for _, drawing in pairs(drawings) do
                    drawing.Visible = false
                end
            end
            local highlight = ESPSystem.Highlights[player]
            if highlight then highlight.Enabled = false end
            continue
        end
        
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local hrp = character:FindFirstChild("HumanoidRootPart")
        
        if not humanoid or not hrp or humanoid.Health <= 0 then
            local drawings = ESPSystem.Drawings[player]
            if drawings then
                for _, drawing in pairs(drawings) do
                    drawing.Visible = false
                end
            end
            local highlight = ESPSystem.Highlights[player]
            if highlight then highlight.Enabled = false end
            continue
        end
        
        local role = RoleSystem.Roles[player] or "Innocent"
        local color = GetRoleColor(role)
        local box = GetBoundingBox(character)
        
        if not box then continue end
        if box.Distance > Config.ESP.MaxDistance then
            local drawings = ESPSystem.Drawings[player]
            if drawings then
                for _, drawing in pairs(drawings) do
                    drawing.Visible = false
                end
            end
            continue
        end
        
        CreatePlayerESP(player)
        local drawings = ESPSystem.Drawings[player]
        local highlight = ESPSystem.Highlights[player]
        
        -- Update chams
        if Config.ESP.Chams and highlight then
            highlight.Enabled = true
            highlight.Adornee = character
            highlight.FillColor = color
            highlight.OutlineColor = color
        elseif highlight then
            highlight.Enabled = false
        end
        
        -- Box ESP
        if Config.ESP.BoxESP then
            drawings.Box.Visible = true
            drawings.Box.Position = box.TopLeft
            drawings.Box.Size = Vector2.new(box.Width, box.Height)
            drawings.Box.Color = color
        else
            drawings.Box.Visible = false
        end
        
        -- Tracer ESP
        if Config.ESP.TracerESP then
            drawings.Tracer.Visible = true
            local origin
            if Config.ESP.TracerOrigin == "Bottom" then
                origin = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
            elseif Config.ESP.TracerOrigin == "Center" then
                origin = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
            else
                origin = Vector2.new(Mouse.X, Mouse.Y)
            end
            drawings.Tracer.From = origin
            drawings.Tracer.To = box.Center
            drawings.Tracer.Color = color
        else
            drawings.Tracer.Visible = false
        end
        
        -- Name ESP
        if Config.ESP.NameESP then
            drawings.Name.Visible = true
            drawings.Name.Position = Vector2.new(box.Center.X, box.TopLeft.Y - 15)
            drawings.Name.Text = string.format("%s [%s] [%.0fm]", player.Name, role, box.Distance)
            drawings.Name.Color = color
        else
            drawings.Name.Visible = false
        end
        
        -- Health bar
        local healthPercent = humanoid.Health / humanoid.MaxHealth
        drawings.HealthBarOutline.Visible = true
        drawings.HealthBarOutline.Position = Vector2.new(box.TopLeft.X - 6, box.TopLeft.Y)
        drawings.HealthBarOutline.Size = Vector2.new(4, box.Height)
        drawings.HealthBarOutline.Color = Color3.new(0, 0, 0)
        
        drawings.HealthBar.Visible = true
        drawings.HealthBar.Position = Vector2.new(box.TopLeft.X - 5, box.TopLeft.Y + box.Height * (1 - healthPercent))
        drawings.HealthBar.Size = Vector2.new(2, box.Height * healthPercent)
        drawings.HealthBar.Color = Color3.fromRGB(255 * (1 - healthPercent), 255 * healthPercent, 0)
    end
end

-- Item ESP
local function UpdateItemESP()
    -- Clear old item drawings
    for _, drawing in pairs(ESPSystem.ItemDrawings) do
        drawing:Remove()
    end
    ESPSystem.ItemDrawings = {}
    
    if not Config.ESP.ItemESP then return end
    
    -- Gun drop ESP
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("Part") or obj:IsA("MeshPart") then
            local name = obj.Name:lower()
            
            -- Gun detection
            if name:find("gun") or name:find("revolver") or name:find("pistol") then
                local pos = obj:IsA("Model") and (obj:FindFirstChild("Handle") and obj.Handle.Position or obj:GetPivot().Position) or obj.Position
                local screenPos, onScreen = WorldToScreen(pos)
                
                if onScreen then
                    local text = CreateDrawing("Text", {
                        Visible = true,
                        Position = screenPos,
                        Text = "🔫 GUN DROP",
                        Size = 14,
                        Center = true,
                  
