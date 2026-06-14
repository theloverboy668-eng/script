--[[
  Grow a Garden 2 — Full Pentest Suite
  Paste this entire script into your executor and press Execute
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera
local localPlayer = Players.LocalPlayer

--=============================================================================
-- PART 1: Remote Event Enumeration
--=============================================================================
print("=== Enumeration of Remote Events/Functions ===")

local function scanForRemotes(container, depth)
    depth = depth or 0
    local indent = string.rep("  ", depth)
    for _, obj in ipairs(container:GetChildren()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") or obj:IsA("UnreliableRemoteEvent") then
            print(string.format("%s[%s] %s", indent, obj.ClassName, obj:GetFullName()))
        end
        if #obj:GetChildren() > 0 then
            scanForRemotes(obj, depth + 1)
        end
    end
end
scanForRemotes(ReplicatedStorage)

--=============================================================================
-- PART 2: Remote Call Hooking (log every FireServer/InvokeServer)
--=============================================================================
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    local args = {...}
    if self:IsA("RemoteEvent") and method == "FireServer" then
        warn(string.format("[FIRE] %s | Args: %s", self:GetFullName(), table.concat(args, ", ")))
    elseif self:IsA("RemoteFunction") and method == "InvokeServer" then
        warn(string.format("[INVOKE] %s | Args: %s", self:GetFullName(), table.concat(args, ", ")))
    end
    return oldNamecall(self, ...)
end)

--=============================================================================
-- PART 3: Remote Probing
--=============================================================================
local remotes = {}
local function findRemotes(container)
    for _, obj in ipairs(container:GetChildren()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            local name = obj.Name:lower()
            table.insert(remotes, {name = obj.Name, fullName = obj:GetFullName(), instance = obj, isFunction = obj:IsA("RemoteFunction")})
            if name:find("water") or name:find("grow") or name:find("plant") then
                print(string.format("[PLANT REMOTE] %s", obj:GetFullName()))
            elseif name:find("buy") or name:find("sell") or name:find("purchase") or name:find("shop") then
                print(string.format("[ECONOMY REMOTE] %s", obj:GetFullName()))
            elseif name:find("harvest") or name:find("pick") or name:find("collect") then
                print(string.format("[HARVEST REMOTE] %s", obj:GetFullName()))
            elseif name:find("steal") or name:find("hit") or name:find("attack") or name:find("shovel") then
                print(string.format("[PVP REMOTE] %s", obj:GetFullName()))
            elseif name:find("tp") or name:find("teleport") or name:find("warp") then
                print(string.format("[TELEPORT REMOTE] %s", obj:GetFullName()))
            elseif name:find("pet") or name:find("egg") or name:find("hatch") then
                print(string.format("[PET REMOTE] %s", obj:GetFullName()))
            end
        end
        if #obj:GetChildren() > 0 then findRemotes(obj) end
    end
end
findRemotes(ReplicatedStorage)
print(string.format("\nFound %d total remotes\n", #remotes))

-- Probe remotes with common argument patterns
for _, remote in ipairs(remotes) do
    local name = remote.name:lower()
    if name:find("water") then
        local s, r = pcall(function() remote.instance:FireServer(localPlayer, "Plot1") end)
        if s then print("[+] Water remote accepted (player, plotId)") else
            s, r = pcall(function() remote.instance:FireServer(1) end)
            if s then print("[+] Water remote accepted (number)") end
        end
    end
    if name:find("grow") or name:find("harvest") then
        local s, r = pcall(function() remote.instance:FireServer(localPlayer.Character or localPlayer) end)
        if s then print(string.format("[+] Remote %s accepted (player)", remote.name)) end
    end
    if name:find("buy") or name:find("purchase") then
        local s, r = pcall(function() remote.instance:FireServer("Seed1", 1) end)
        if s then print("[+] Economy remote accepted (itemId, quantity)") end
    end
end

--=============================================================================
-- PART 4: ESP
--=============================================================================
local espObjects = {}
local function createESP(target)
    if target == localPlayer then return end
    local obj = {
        box = Drawing.new("Square"),
        name = Drawing.new("Text"),
        health = Drawing.new("Text"),
        target = target
    }
    obj.box.Thickness = 2; obj.box.Color = Color3.fromRGB(255,50,50); obj.box.Filled = false
    obj.name.Size = 14; obj.name.Center = true; obj.name.Outline = true; obj.name.OutlineColor = Color3.new(0,0,0); obj.name.Color = Color3.fromRGB(255,255,255)
    obj.health.Size = 12; obj.health.Center = true; obj.health.Outline = true; obj.health.OutlineColor = Color3.new(0,0,0)
    return obj
end
for _, p in ipairs(Players:GetPlayers()) do espObjects[p] = createESP(p) end
Players.PlayerAdded:Connect(function(p) espObjects[p] = createESP(p) end)
Players.PlayerRemoving:Connect(function(p) if espObjects[p] then espObjects[p].box:Remove(); espObjects[p].name:Remove(); espObjects[p].health:Remove(); espObjects[p] = nil end end)

--=============================================================================
-- PART 5: Speed / Noclip / Teleport
--=============================================================================
local speedEnabled = false; local speedMult = 2.0; local noclipEnabled = false

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.F2 then
        speedEnabled = not speedEnabled; print("Speed:", speedEnabled and "ON" or "OFF")
    elseif input.KeyCode == Enum.KeyCode.F3 then
        noclipEnabled = not noclipEnabled; print("Noclip:", noclipEnabled and "ON" or "OFF")
        if noclipEnabled and localPlayer.Character then
            for _, part in ipairs(localPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
    elseif input.KeyCode == Enum.KeyCode.F4 then
        if localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart") then
            local mouse = localPlayer:GetMouse()
            if mouse and mouse.Hit then
                local pos = mouse.Hit.Position
                localPlayer.Character.HumanoidRootPart.CFrame = CFrame.new(pos.X, pos.Y + 3, pos.Z)
            end
        end
    elseif input.KeyCode == Enum.KeyCode.F5 then
        autoEnabled = not autoEnabled; print("Auto-farm:", autoEnabled and "ON" or "OFF")
    end
end)

RunService.RenderStepped:Connect(function()
    -- Speed
    if speedEnabled and localPlayer.Character and localPlayer.Character:FindFirstChild("Humanoid") then
        localPlayer.Character.Humanoid.WalkSpeed = 16 * speedMult
    elseif not speedEnabled and localPlayer.Character and localPlayer.Character:FindFirstChild("Humanoid") then
        localPlayer.Character.Humanoid.WalkSpeed = 16
    end
    -- ESP
    for player, obj in pairs(espObjects) do
        local char = player.Character
        if not char or not char:FindFirstChild("HumanoidRootPart") or not char:FindFirstChildOfClass("Humanoid") then
            obj.box.Visible = false; obj.name.Visible = false; obj.health.Visible = false; continue
        end
        local root = char.HumanoidRootPart; local hum = char:FindFirstChildOfClass("Humanoid")
        local pos, onScreen = Camera:WorldToScreenPoint(root.Position)
        if not onScreen then obj.box.Visible = false; obj.name.Visible = false; obj.health.Visible = false; continue end
        local size = root.Size
        local corners = {
            Camera:WorldToScreenPoint(root.Position + Vector3.new(-size.X, size.Y*2, 0)),
            Camera:WorldToScreenPoint(root.Position + Vector3.new( size.X, size.Y*2, 0)),
            Camera:WorldToScreenPoint(root.Position + Vector3.new( size.X, -size.Y, 0)),
            Camera:WorldToScreenPoint(root.Position + Vector3.new(-size.X, -size.Y, 0))
        }
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        for _, c in ipairs(corners) do minX = math.min(minX, c.X); minY = math.min(minY, c.Y); maxX = math.max(maxX, c.X); maxY = math.max(maxY, c.Y) end
        obj.box.Position = Vector2.new(minX, minY); obj.box.Size = Vector2.new(maxX-minX, maxY-minY); obj.box.Visible = true
        obj.name.Position = Vector2.new(pos.X, minY-18); obj.name.Text = player.Name; obj.name.Visible = true
        local hpPct = hum.Health / hum.MaxHealth
        obj.health.Position = Vector2.new(pos.X, maxY+2); obj.health.Text = string.format("[%d HP]", math.floor(hum.Health))
        obj.health.Color = Color3.fromRGB(math.floor((1-hpPct)*255), math.floor(hpPct*255), 0); obj.health.Visible = true
    end
    -- Noclip maintain
    if noclipEnabled and localPlayer.Character then
        for _, part in ipairs(localPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end)

--=============================================================================
-- PART 6: Auto-farm loop
--=============================================================================
local autoEnabled = false
-- After probing, manually add working remote paths here
-- Example: local waterRemote = ReplicatedStorage:FindFirstChild("RemoteEvents"):FindFirstChild("WaterPlant")

spawn(function()
    while task.wait(5) do
        if not autoEnabled then continue end
        -- Example: if waterRemote then pcall(function() waterRemote:FireServer(localPlayer.Character.HumanoidRootPart.Position) end) end
    end
end)

print("\n=== Grow a Garden 2 Pentest Suite Loaded ===")
print("F2 = Speed Toggle | F3 = Noclip | F4 = Teleport to Mouse | F5 = Auto-Farm")