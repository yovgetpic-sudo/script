-- UnnamedHub/main.lua
-- Rebranded build, powered by WindUI
-- MM2 utility suite

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Core = {}

-- */ WindUI loader (from scriptsuper.txt / official Footagesus repo) /* --
local cloneref = (cloneref or clonereference or function(instance)
    return instance
end)

local WindUI
do
    local ok, result = pcall(function()
        return require("./src/Init")
    end)

    if ok then
        WindUI = result
    else
        if cloneref(game:GetService("RunService")):IsStudio() then
            WindUI = require(cloneref(game:GetService("ReplicatedStorage"):WaitForChild("WindUI"):WaitForChild("Init")))
        else
            WindUI =
                loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
        end
    end
end

local queue_on_teleport = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport) or function(...) end

-- */ Cleanup any previous session /* --
if getgenv().UnnamedHub_Connections then
    for i, conn in pairs(getgenv().UnnamedHub_Connections) do
        if conn then
            pcall(function() conn:Disconnect() end)
        end
        getgenv().UnnamedHub_Connections[i] = nil
    end
end
getgenv().UnnamedHub_Connections = {}

for _, gui in ipairs(CoreGui:GetChildren()) do
    if gui.Name == "UnnamedHub" or gui.Name == "UnnamedESP" or string.match(gui.Name, "^UnnamedBtn_") or gui.Name == "UnnamedTimerGUI" then
        gui:Destroy()
    end
end

for _, player in ipairs(Players:GetPlayers()) do
    if player.Character then
        local artifacts = {
            player.Character:FindFirstChild("UnnamedHighlight"),
            player.Character:FindFirstChild("Head") and player.Character.Head:FindFirstChild("NameESP")
        }
        for _, artifact in ipairs(artifacts) do
            if artifact then artifact:Destroy() end
        end
    end
end

for _, obj in ipairs(Workspace:GetDescendants()) do
    if obj.Name == "UnnamedGunHighlight" or obj.Name == "UnnamedGunLabel" then
        obj:Destroy()
    end
end

if Core and Core.RootPart then
    local v = Core.RootPart:FindFirstChild("UnnamedVel")
    if v then v:Destroy() end
end

if getgenv().FPDH then
    Workspace.FallenPartsDestroyHeight = getgenv().FPDH
end

local function TrackConnection(conn)
    local connections = getgenv().UnnamedHub_Connections
    for i = #connections, 1, -1 do
        local c = connections[i]
        if not c or not c.Connected then
            table.remove(connections, i)
        end
    end
    table.insert(connections, conn)
    return conn
end

local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")

local Player = Players.LocalPlayer
local GetMouse = Player:GetMouse()
local PlayerGui = Player:FindFirstChildWhichIsA("PlayerGui")
local PlaceId, JobId = game.PlaceId, game.JobId

local writefile = writefile or nil
local readfile = readfile or nil
local firetouchinterest = firetouchinterest or nil

Core.Player = Player
Core.GetMouse = GetMouse
Core.PlayerGui = PlayerGui
Core.PlaceId = PlaceId
Core.JobId = JobId
Core.RunService = RunService
Core.UserInputService = UserInputService
Core.Lighting = Lighting
Core.SoundService = SoundService
Core.Workspace = Workspace
Core.ReplicatedStorage = ReplicatedStorage
Core.HttpService = HttpService
Core.StarterGui = StarterGui
Core.TextChatService = TextChatService

Core.Config = {
    GodMode = false,
    AntiFling = false,
    AntiAfk = false,
    EnableWalkSpeed = false,
    WalkSpeed = 16,
    EnableJumpPower = false,
    JumpPower = 50,
    Noclip = false,
    InfiniteJump = false,
    AutoGrabGun = false,
    AutoKill = false,
    KnifeAura = false,
    AuraRadius = 10,
    EspPlayers = false,
    ShowNames = false,
    EspDroppedGun = false,
    EspTrap = false,
    RemoveTraps = false,
    SilentThrow = false,
    AutoShootMurderer = false,
    PredictionAmount = 0.185,
    AutoQueue = true,
    QueueUrl = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/UnnamedHub/UnnamedHub/refs/heads/main/main.lua"))()',
    NotifyMurderer = false,
    NotifySheriff = false,
    NotifyGunDropped = false,

    ButtonsLocked = false
}

Core.PlayerData = {}
Core.MobileButtons = {}

local function refreshCharacterRefs(character)
    Core.Character = character

    if character then
        local hum = character:FindFirstChildOfClass("Humanoid")
        if not hum then
            hum = character:WaitForChild("Humanoid", 5)
        end

        Core.Humanoid = hum
        Core.Backpack = Core.Player:FindFirstChild("Backpack")
        Core.RootPart = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
        Core.Camera = Workspace.CurrentCamera
    else
        Core.Humanoid = nil
        Core.RootPart = nil
    end
end

if Core.Player then
    if Core.Player.Character then
        refreshCharacterRefs(Core.Player.Character)
    end

    TrackConnection(Core.Player.CharacterAdded:Connect(function(character)
        refreshCharacterRefs(character)
    end))

    TrackConnection(Core.Player.CharacterRemoving:Connect(function()
        refreshCharacterRefs(nil)
    end))

    TrackConnection(Players.PlayerRemoving:Connect(function(p)
        if p and p.Name and Core.PlayerData[p.Name] then
            Core.PlayerData[p.Name] = nil
        end
    end))
end

function Core.GetService(name)
    local ok, s = pcall(function()
        return game:GetService(name)
    end)
    return ok and s or nil
end

do
    local antiFlingConn = nil

    function Core.SetAntiFling(enable)
        Core.Config.AntiFling = enable

        if antiFlingConn then
            antiFlingConn:Disconnect()
            antiFlingConn = nil
        end

        if enable then
            antiFlingConn = TrackConnection(RunService.Stepped:Connect(function()
                if not Core.Character then return end

                for _, otherPlayer in ipairs(Players:GetPlayers()) do
                    if otherPlayer ~= Core.Player and otherPlayer.Character then
                        for _, part in ipairs(otherPlayer.Character:GetChildren()) do
                            if part:IsA("BasePart") and part.CanCollide then
                                part.CanCollide = false
                                if part.Name == "HumanoidRootPart" then
                                    part.Velocity = Vector3.new(0, 0, 0)
                                    part.RotVelocity = Vector3.new(0, 0, 0)
                                end
                            end
                        end
                    end
                end
            end))
        end
    end
end

function Core.QueueTeleport()
    if Core.Config.AutoQueue and Core.Config.QueueUrl and Core.Config.QueueUrl ~= "" then
        if queue_on_teleport then
            queue_on_teleport(Core.Config.QueueUrl)
        end
    end
end

function Core.RejoinServer()
    if not TeleportService then return end
    if not Core.Player then return end

    Core.QueueTeleport()

    pcall(function()
        TeleportService:TeleportToPlaceInstance(
            game.PlaceId,
            game.JobId,
            Core.Player
        )
    end)
end

function Core.HopServer()
    if not TeleportService or not Core.Player then return end

    Core.QueueTeleport()

    local url = "https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100"

    local success, result = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(url))
    end)

    if success and result and result.data then
        for _, server in ipairs(result.data) do
            if server.id ~= game.JobId and server.playing < server.maxPlayers then
                TeleportService:TeleportToPlaceInstance(
                    game.PlaceId,
                    server.id,
                    Core.Player
                )
                return
            end
        end
    end

    TeleportService:Teleport(game.PlaceId, Core.Player)
end

local function resolveMap()
    for _, o in ipairs(workspace:GetChildren()) do
        if o:FindFirstChild("CoinContainer") and o:FindFirstChild("Spawns") then
            return o
        end
    end
    return nil
end

function Core.GotoMap()
    local character = Core.Character or (Core.RootPart and Core.RootPart.Parent)
    if not character then return end

    local map = resolveMap()
    if not map then return end

    local spawns = map:FindFirstChild("Spawns")
    if not spawns then return end

    local spawnList = {}
    for _, v in ipairs(spawns:GetChildren()) do
        if v:IsA("BasePart") then
            table.insert(spawnList, v)
        end
    end

    local spawn
    if #spawnList > 0 then
        spawn = spawnList[math.random(1, #spawnList)]
    end

    if not spawn then
        spawn = spawns:FindFirstChild("Spawn") or spawns:FindFirstChild("PlayerSpawn")
    end

    if spawn and spawn:IsA("BasePart") then
        character:PivotTo(spawn.CFrame * CFrame.new(0, 5, 0))
    end
end

local function resolveLobby()
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:FindFirstChild("Lobby") then
            return obj.Lobby
        end
        if obj.Name:lower() == "lobby" then
            return obj
        end
    end
    return nil
end

function Core.GotoLobby()
    local character = Core.Character or (Core.RootPart and Core.RootPart.Parent)
    if not character then return end

    local lobby = resolveLobby()
    if not lobby then return end

    local spawns = lobby:FindFirstChild("Spawns")
    if not spawns then return end

    local spawnList = {}
    for _, v in ipairs(spawns:GetChildren()) do
        if v:IsA("BasePart") then
            table.insert(spawnList, v)
        end
    end

    local spawn
    if #spawnList > 0 then
        spawn = spawnList[math.random(1, #spawnList)]
    end

    if not spawn then
        spawn = spawns:FindFirstChild("SpawnLocation")
    end

    if spawn and spawn:IsA("BasePart") then
        character:PivotTo(spawn.CFrame * CFrame.new(0, 5, 0))
    end
end

local function resolveCoinContainer()
    local map = resolveMap()
    if map then return map:FindFirstChild("CoinContainer") end
    return nil
end

function Core.GetPlayerByName(name)
    if not name then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Name:lower() == name:lower() then
            return p
        end
    end
    return nil
end

function Core.LocateMurderer()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr:FindFirstChild("Backpack") and plr.Backpack:FindFirstChild("Knife") then
            return plr
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and plr.Character:FindFirstChild("Knife") then
            return plr
        end
    end

    if Core.PlayerData then
        for playerName, data in pairs(Core.PlayerData) do
            if data and (data.Role == "Murderer" or data.role == "Murderer") then
                local found = Players:FindFirstChild(playerName)
                if found then return found end
            end
        end
    end

    return nil
end

function Core.LocateSheriff()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr:FindFirstChild("Backpack") and plr.Backpack:FindFirstChild("Gun") then
            return plr
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr.Character and plr.Character:FindFirstChild("Gun") then
            return plr
        end
    end

    if Core.PlayerData then
        for playerName, data in pairs(Core.PlayerData) do
            if data and (data.Role == "Sheriff" or data.role == "Sheriff") then
                local found = Players:FindFirstChild(playerName)
                if found then return found end
            end
        end
    end

    return nil
end

function Core.LocateOtherSheriff()
    local localplayer = Players.LocalPlayer

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= localplayer and plr:FindFirstChild("Backpack") and plr.Backpack:FindFirstChild("Gun") then
            return plr
        end
    end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= localplayer and plr.Character and plr.Character:FindFirstChild("Gun") then
            return plr
        end
    end

    if Core.PlayerData then
        for playerName, data in pairs(Core.PlayerData) do
            if data and (data.Role == "Sheriff" or data.role == "Sheriff") then
                local found = Players:FindFirstChild(playerName)
                if found and found ~= localplayer then
                    return found
                end
            end
        end
    end

    return nil
end

do
    local success, remotes = pcall(function()
        return Core.ReplicatedStorage and Core.ReplicatedStorage:WaitForChild("Remotes", 5)
    end)

    if success and remotes then
        local gameplay = remotes:FindFirstChild("Gameplay") or remotes:FindFirstChild("Gameplay", true)
        if gameplay then
            local pdEvent = gameplay:FindFirstChild("PlayerDataChanged")
            if pdEvent and pdEvent:IsA("RemoteEvent") then
                TrackConnection(pdEvent.OnClientEvent:Connect(function(data)
                    if type(data) == "table" then
                        Core.PlayerData = data
                    end
                end))
            end
        end
    end

    local getPD = nil
    if Core.ReplicatedStorage then
        getPD = Core.ReplicatedStorage:FindFirstChild("GetPlayerData", true)
    end

    if getPD and typeof(getPD.InvokeServer) == "function" then
        pcall(function()
            local ok, res = pcall(function() return getPD:InvokeServer() end)
            if ok and type(res) == "table" then
                Core.PlayerData = res
            end
        end)
    end
end

local VoidFling = function(TargetPlayer)
    if not TargetPlayer or not TargetPlayer.Character then return end

    local Character = Player and Player.Character
    local Humanoid = Character and (Character:FindFirstChildOfClass("Humanoid") or Character:FindFirstChild("Humanoid"))
    local RootPart = Character and (Character:FindFirstChild("HumanoidRootPart") or Character.PrimaryPart)

    local TCharacter = TargetPlayer and TargetPlayer.Character
    local THumanoid
    local TRootPart
    local THead
    local Accessory
    local Handle

    if TCharacter and TCharacter:FindFirstChildOfClass("Humanoid") then
        THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    end
    if THumanoid then
        TRootPart = TCharacter:FindFirstChild("HumanoidRootPart") or TCharacter.PrimaryPart or THumanoid.RootPart
    end
    if TCharacter and TCharacter:FindFirstChild("Head") then
        THead = TCharacter.Head
    end
    if TCharacter and TCharacter:FindFirstChildOfClass("Accessory") then
        Accessory = TCharacter:FindFirstChildOfClass("Accessory")
    end
    if Accessory and Accessory:FindFirstChild("Handle") then
        Handle = Accessory.Handle
    end

    if Character and Humanoid and RootPart then
        if RootPart.Velocity.Magnitude < 50 then
            getgenv().OldPos = RootPart.CFrame
        end

        local CurrentCam = workspace.CurrentCamera
        if THead then
            CurrentCam.CameraSubject = THead
        elseif not THead and Handle then
            CurrentCam.CameraSubject = Handle
        elseif THumanoid and TRootPart then
            CurrentCam.CameraSubject = THumanoid
        end
        if not (TCharacter and TCharacter:FindFirstChildWhichIsA("BasePart")) then
            return
        end

        local FPos = function(BasePart, Pos, Ang)
            RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
            pcall(function()
                if Character and Character.PrimaryPart then
                    Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
                end
            end)
            RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
            RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
        end

        local SpinBasePart = function(BasePart)
            local TimeToWait = 2
            local Time = tick()
            local Angle = 0

            repeat
                if RootPart and THumanoid then
                    if BasePart.Velocity.Magnitude < 50 then
                        Angle = Angle + 100

                        FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle),0 ,0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection,CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection,CFrame.Angles(math.rad(Angle), 0, 0))
                        task.wait()
                    else
                        FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, 1.5, TRootPart and TRootPart.Velocity.Magnitude / 1.25 or 0), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, -(TRootPart and TRootPart.Velocity.Magnitude / 1.25 or 0)), CFrame.Angles(0, 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, 1.5, TRootPart and TRootPart.Velocity.Magnitude / 1.25 or 0), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5 ,0), CFrame.Angles(math.rad(-90), 0, 0))
                        task.wait()

                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                        task.wait()
                    end
                else
                    break
                end
            until BasePart.Velocity.Magnitude > 500 or BasePart.Parent ~= TargetPlayer.Character or TargetPlayer.Parent ~= Players or TargetPlayer.Character ~= TCharacter or (THumanoid and THumanoid.Sit) or (Humanoid and Humanoid.Health <= 0) or tick() > Time + TimeToWait
        end

        if not getgenv().FPDH then
             getgenv().FPDH = workspace.FallenPartsDestroyHeight
        end

        workspace.FallenPartsDestroyHeight = 0/0

        local BV = Instance.new("BodyVelocity")
        BV.Name = "UnnamedVel"
        BV.Parent = RootPart
        BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
        BV.MaxForce = Vector3.new(1/0, 1/0, 1/0)

        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

        if TRootPart and THead then
            if (TRootPart.CFrame.p - THead.CFrame.p).Magnitude > 5 then
                SpinBasePart(THead)
            else
                SpinBasePart(TRootPart)
            end
        elseif TRootPart and not THead then
            SpinBasePart(TRootPart)
        elseif not TRootPart and THead then
            SpinBasePart(THead)
        elseif not TRootPart and not THead and Accessory and Handle then
            SpinBasePart(Handle)
        end

        if BV and BV.Parent then BV:Destroy() end
        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
        workspace.CurrentCamera.CameraSubject = Humanoid

        repeat
            if getgenv().OldPos then
                RootPart.CFrame = getgenv().OldPos * CFrame.new(0, .5, 0)
                pcall(function()
                    if Character and Character.PrimaryPart then
                        Character:SetPrimaryPartCFrame(getgenv().OldPos * CFrame.new(0, .5, 0))
                    end
                end)
            end
            Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            for _, x in ipairs(Character:GetChildren()) do
                if x:IsA("BasePart") then
                    x.Velocity, x.RotVelocity = Vector3.new(), Vector3.new()
                end
            end
            task.wait()
        until not getgenv().OldPos or (RootPart.Position - getgenv().OldPos.p).Magnitude < 25

        if getgenv().FPDH then
            workspace.FallenPartsDestroyHeight = getgenv().FPDH
        end
    end
end

function Core.PredictPosition(player)
    if not player or not player.Character then return Vector3.new(0,0,0) end
    local hrp = player.Character:FindFirstChild("HumanoidRootPart") or player.Character.PrimaryPart
    if not hrp then return Vector3.new(0,0,0) end

    local vel = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.new(0,0,0)

    -- Velocity-lead prediction driven by the Prediction Amount slider (P_COEF)
    local coef = Core.Config.PredictionAmount or 0.185

    return hrp.Position + vel * coef
end

function Core.FireAtMurderer()
    local localplayer = Core.Player
    if not localplayer or not localplayer.Character then return end
    local char = localplayer.Character
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    local target = Core.LocateMurderer() or Core.LocateOtherSheriff()
    if not target or not target.Character then return end
    local mHRP = target.Character:FindFirstChild("HumanoidRootPart")
    local lHRP = char:FindFirstChild("HumanoidRootPart")
    if not mHRP or not lHRP then return end

    -- Equip the gun from the backpack if it isn't already held
    if not char:FindFirstChild("Gun") then
        local tool = localplayer.Backpack and localplayer.Backpack:FindFirstChild("Gun")
        if tool then
            pcall(function() hum:EquipTool(tool) end)
            task.wait(0.05)
        end
    end

    local gun = char:FindFirstChild("Gun")
    if not gun then return end

    -- New shoot logic: fire the Shoot RemoteEvent with aimed CFrames
    local ev = gun:FindFirstChild("Shoot") or ReplicatedStorage:FindFirstChild("Shoot")
    if ev and ev:IsA("RemoteEvent") then
        local origin = (gun:FindFirstChild("Handle") and gun.Handle.Position) or lHRP.Position
        local pred = Core.PredictPosition(target)
        pcall(function()
            ev:FireServer(CFrame.new(origin, pred), CFrame.new(pred))
        end)
    end
end

do
    local autoShootConn = nil
    function Core.SetAutoShoot(enable)
        Core.Config.AutoShootMurderer = enable
        if autoShootConn then
            autoShootConn:Disconnect()
            autoShootConn = nil
        end

        if not enable then return end

        autoShootConn = TrackConnection(Core.RunService.Heartbeat:Connect(function()
            pcall(function()
                if Core.Config.AutoShootMurderer and Core.LocateSheriff() == Core.Player then
                    Core.FireAtMurderer()
                end
            end)
        end))
    end
end

do
function Core.GotoPlayer(targetPlayer)
    if not Core.RootPart then
        return false
    end
    if not (targetPlayer and targetPlayer.Character and targetPlayer.Character.PrimaryPart) then
        return false
    end

    local ok = pcall(function()
        local targetCFrame = targetPlayer.Character.PrimaryPart.CFrame
        Core.Character:SetPrimaryPartCFrame(targetCFrame * CFrame.new(0, 3, 0))
    end)

    return ok
end
end

do
    local _godConn = nil
    function Core.SetGodMode(enable)
        Core.Config.GodMode = enable
        if _godConn then
            _godConn:Disconnect()
            _godConn = nil
        end
        if not enable then return end
        local function protectHumanoid(h)
            if not h then return end
            local healthConn
            healthConn = h.HealthChanged:Connect(function(newHealth)
                if Core.Config.GodMode and newHealth < h.MaxHealth then
                    h.Health = h.MaxHealth
                end
            end)
            task.spawn(function()
                while Core.Config.GodMode and h and h.Parent do
                    if h.Health < h.MaxHealth then
                        h.Health = h.MaxHealth
                    end
                    if h:GetState() == Enum.HumanoidStateType.Dead then
                        h:ChangeState(Enum.HumanoidStateType.GettingUp)
                        h.Health = h.MaxHealth
                    end
                    task.wait(0.2)
                end
                if healthConn then healthConn:Disconnect() end
            end)
        end
        if Core.Humanoid then
            protectHumanoid(Core.Humanoid)
        end
        _godConn = TrackConnection(Core.Player.CharacterAdded:Connect(function(character)
            local hum = character:WaitForChild("Humanoid", 5)
            if hum then
                task.wait(0.5)
                protectHumanoid(hum)
            end
        end))
    end
end

do
local _speedConnection = nil
local _originalSpeed = 16
function Core.SetWalkSpeedEnabled(enable)
    Core.Config.EnableWalkSpeed = enable
    if enable then
        if _speedConnection then _speedConnection:Disconnect() end
        _speedConnection = TrackConnection(RunService.Heartbeat:Connect(function()
            if Core.Humanoid and Core.Humanoid.WalkSpeed ~= Core.Config.WalkSpeed then
                Core.Humanoid.WalkSpeed = Core.Config.WalkSpeed
            end
        end))
    else
        if _speedConnection then
            _speedConnection:Disconnect()
            _speedConnection = nil
        end
        if Core.Humanoid then
            Core.Humanoid.WalkSpeed = _originalSpeed
        end
    end
end

function Core.ApplyWalkSpeed(value)
    Core.Config.WalkSpeed = math.clamp(value, 16, 200)
    if Core.Config.EnableWalkSpeed and Core.Humanoid then
        Core.Humanoid.WalkSpeed = Core.Config.WalkSpeed
    end
end
end

do
local _jumpConnection = nil
local _originalJumpPower = 50
function Core.SetJumpPowerEnabled(enable)
    Core.Config.EnableJumpPower = enable
    if enable then
        if _jumpConnection then _jumpConnection:Disconnect() end
        _jumpConnection = TrackConnection(RunService.Heartbeat:Connect(function()
            if Core.Humanoid and Core.Humanoid.JumpPower ~= Core.Config.JumpPower then
                Core.Humanoid.JumpPower = Core.Config.JumpPower
            end
        end))
    else
        if _jumpConnection then
            _jumpConnection:Disconnect()
            _jumpConnection = nil
        end
        if Core.Humanoid then
            Core.Humanoid.JumpPower = _originalJumpPower
        end
    end
end

function Core.ApplyJumpPower(value)
    Core.Config.JumpPower = math.clamp(value, 50, 300)
    if Core.Config.EnableJumpPower and Core.Humanoid then
        Core.Humanoid.JumpPower = Core.Config.JumpPower
    end
end
end

do
local _noclipConn = nil
local _savedCanCollide = {}
function Core.SetNoclip(enable)
    Core.Config.Noclip = enable
    if enable then
        if Core.Character then
            for _, part in ipairs(Core.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    _savedCanCollide[part] = part.CanCollide
                    part.CanCollide = false
                end
            end
        end
        if _noclipConn then _noclipConn:Disconnect() end
        _noclipConn = TrackConnection(RunService.Stepped:Connect(function()
            if not Core.Character then return end
            for _, part in ipairs(Core.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end))
    else
        if _noclipConn then
            _noclipConn:Disconnect()
            _noclipConn = nil
        end
        for part, state in pairs(_savedCanCollide) do
            if part and part.Parent then
                part.CanCollide = state
            end
        end
        _savedCanCollide = {}
    end
end
end

do
local _infJumpConn = nil
function Core.SetInfiniteJump(enabled)
    Core.Config.InfiniteJump = enabled
    if enabled then
        if _infJumpConn then _infJumpConn:Disconnect() end
        _infJumpConn = TrackConnection(UserInputService.JumpRequest:Connect(function()
            if Core.Humanoid then
                Core.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end))
    else
        if _infJumpConn then
            _infJumpConn:Disconnect()
            _infJumpConn = nil
        end
    end
end
end

do
local grabGunConn = nil
function Core.CollectGun()
    local root = Core.RootPart
    if not root or not root.Parent then return end

    local map = resolveMap()
    if not map then return end

    local gunDrop = map:FindFirstChild("GunDrop")
    if gunDrop and gunDrop:IsA("BasePart") then
        pcall(function()
            firetouchinterest(gunDrop, root, 1)
            firetouchinterest(gunDrop, root, 0)
        end)
    end
end

function Core.SetAutoCollectGun(enable)
    Core.Config.AutoGrabGun = enable

    if grabGunConn then
        grabGunConn:Disconnect()
        grabGunConn = nil
    end

    if enable then
        grabGunConn = TrackConnection(RunService.Heartbeat:Connect(Core.CollectGun))
    end
end
end

do
function Core.EliminateAll()
    if not Core.Backpack or not Core.Character or not Core.Humanoid then return end

    local Knife = Core.Backpack:FindFirstChild("Knife") or Core.Character:FindFirstChild("Knife")
    local Humanoid = Core.Humanoid

    if not Knife then return end

    if Knife.Parent == Core.Backpack then
        Humanoid:EquipTool(Knife)
        task.wait(0.1)
        Knife = Core.Character:FindFirstChild("Knife")
    end

    if not Knife then return end

    local Handle = Knife:FindFirstChild("Handle")
    local Stab = Knife:FindFirstChild("Stab")

    if Knife:IsA("Tool") then
        Knife.Parent = Core.Character

        for _, v in ipairs(Players:GetPlayers()) do
            local EnemyRoot = v.Character and (v.Character:FindFirstChild("HumanoidRootPart") or v.Character.PrimaryPart)
            if v ~= Core.Player and EnemyRoot and Handle then
                firetouchinterest(Handle, EnemyRoot, 1)
                firetouchinterest(Handle, EnemyRoot, 0)

                if Stab and typeof(Stab.FireServer) == "function" then
                    Stab:FireServer(EnemyRoot.Position)
                end
                task.wait(0.1)
            end
        end
    end
end
end

do
local autoKillConn = nil
function Core.SetAutoEliminate(enable)
    Core.Config.AutoKill = enable

    if autoKillConn then
        autoKillConn:Disconnect()
        autoKillConn = nil
    end

    if enable then
        autoKillConn = TrackConnection(RunService.Heartbeat:Connect(function()
            if Core.Config.AutoKill and Core.Backpack and Core.Character then
                local Knife = Core.Backpack:FindFirstChild("Knife") or Core.Character:FindFirstChild("Knife")
                if Knife and Knife:IsA("Tool") then
                    Core.EliminateAll()
                end
            end
        end))
    end
end
end

do
local BladeAuraConnection = nil
function Core.BladeAura(enabled)
    Core.Config.KillAura = enabled
    if BladeAuraConnection then
        BladeAuraConnection:Disconnect()
        BladeAuraConnection = nil
    end

    if not enabled then
        return
    end

    BladeAuraConnection = TrackConnection(RunService.Heartbeat:Connect(function()
        local Knife = Core.Character and Core.Character:FindFirstChild("Knife")

        if not Knife or not Knife:IsA("Tool") then
            return
        end

        local Handle = Knife:FindFirstChild("Handle")
        local Stab = Knife:FindFirstChild("Stab")
        local RootPart = Core.RootPart
        local Character = Core.Character

        if not Handle or not RootPart or not Character then
            return
        end

        if Knife.Parent ~= Character then
            return
        end

        local range = math.max(1, tonumber(Core.Config.AuraRadius) or 10)

        for _, v in ipairs(Players:GetPlayers()) do
            if v ~= Core.Player and v.Character and v.Character:FindFirstChildOfClass("Humanoid") and v.Character.Humanoid.Health > 0 then
                local EnemyRoot = v.Character:FindFirstChild("HumanoidRootPart") or v.Character.PrimaryPart
                if EnemyRoot then
                    local dist = (EnemyRoot.Position - RootPart.Position).Magnitude
                    if dist <= range then
                        firetouchinterest(Handle, EnemyRoot, 1)
                        firetouchinterest(Handle, EnemyRoot, 0)

                        if Stab and typeof(Stab.FireServer) == "function" then
                            Stab:FireServer(EnemyRoot.Position)
                        end
                        break
                    end
                end
            end
        end
    end))
end
end

do
    Core.Config.NotifyGunDropped = false

    local _notifyConn = nil
    local _lastNotified = nil

    local function notifyGun(gunPart)
        if not gunPart or not gunPart.Parent then return end
        if _lastNotified == gunPart then return end
        _lastNotified = gunPart

        pcall(function()
            if WindUI and typeof(WindUI.Notify) == "function" then
                WindUI:Notify({
                    Title = "Gun Dropped",
                    Content = "A gun has been dropped in the map.",
                    Icon = "crosshair",
                    Duration = 5,
                    TitleColor = Color3.fromHex("#A56ABD"),
                    ContentColor = Color3.fromHex("#F5EBFA"),
                    IconColor = Color3.fromHex("#E7DBEF"),
                    BackgroundColor = Color3.fromHex("#1B0E24"),
                    ProgressBarColor = Color3.fromHex("#A56ABD"),
                    CloseButtonColor = Color3.fromHex("#A56ABD"),
                })
            end
        end)
    end

    local function findExistingGun()
        local map = resolveMap()
        if not map then return nil end
        local g = map:FindFirstChild("GunDrop", true)
        if g and g:IsA("BasePart") then
            return g
        end
        return nil
    end

    function Core.SetGunDropAlert(enable)
        Core.Config.NotifyGunDropped = enable

        if _notifyConn then
            _notifyConn:Disconnect()
            _notifyConn = nil
        end

        _lastNotified = nil

        if not enable then return end

        pcall(function()
            local existing = findExistingGun()
            if existing then
                notifyGun(existing)
            end
        end)

        _notifyConn = TrackConnection(Workspace.DescendantAdded:Connect(function(desc)
            if not Core.Config.NotifyGunDropped then return end
            if not desc or not desc.Parent then return end
            if desc.Name == "GunDrop" and desc:IsA("BasePart") then
                notifyGun(desc)
            end
        end))

        task.spawn(function()
            while Core.Config.NotifyGunDropped do
                pcall(function()
                    if _lastNotified and (not _lastNotified.Parent) then
                        _lastNotified = nil
                    end
                end)
                task.wait(1)
            end
        end)
    end
end

do
    function Core.TriggerEmote(emoteName)
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        if remotes and remotes:FindFirstChild("PlayEmote") then
            remotes.PlayEmote:Fire(emoteName)
        elseif ReplicatedStorage:FindFirstChild("PlayEmote", true) then
            ReplicatedStorage:FindFirstChild("PlayEmote", true):Fire(emoteName)
        end
    end
end

do
    local silentThrowConn = nil

    function Core.ThrowAtNearest()
        local knife = Core.Backpack:FindFirstChild("Knife") or (Core.Character and Core.Character:FindFirstChild("Knife"))

        if knife and knife.Parent == Core.Backpack and Core.Humanoid then
            Core.Humanoid:EquipTool(knife)
            task.wait(0.1)
            knife = Core.Character:FindFirstChild("Knife")
        end

        if not knife or not knife:FindFirstChild("Throw") then return end

        local myPos = Core.RootPart.Position
        local target = nil
        local dist = 1000

        for _, v in ipairs(Players:GetPlayers()) do
            if v ~= Core.Player and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
                local h = v.Character:FindFirstChild("Humanoid")
                if h and h.Health > 0 then
                    local root = v.Character.HumanoidRootPart
                    local mag = (myPos - root.Position).Magnitude
                    if mag < dist then
                        dist = mag
                        target = root
                    end
                end
            end
        end

        if target then
            local prediction = target.Position + (target.AssemblyLinearVelocity * 0.05 * (dist / 100))
            local throwCFrame = CFrame.new(myPos, prediction)
            knife.Throw:FireServer(throwCFrame, prediction)
        end
    end

    function Core.SetAutoThrow(enable)
        Core.Config.SilentThrow = enable

        if silentThrowConn then
            task.cancel(silentThrowConn)
            silentThrowConn = nil
        end

        if enable then
            silentThrowConn = task.spawn(function()
                while Core.Config.SilentThrow do
                    local isMurderer = Core.LocateMurderer() == Core.Player
                    if isMurderer then
                        Core.ThrowAtNearest()
                    end
                    task.wait(0.8)
                end
            end)
        end
    end
end

function Core.RevealRoles()
    local murderer = Core.LocateMurderer()
    local sheriff = Core.LocateSheriff()

    local mName = murderer and murderer.Name or "Unknown"
    local sName = sheriff and sheriff.Name or "Unknown"

    local msg = "UnnamedHub >> Murderer: " .. mName .. " | Sheriff: " .. sName

    if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
        local chan = TextChatService:FindFirstChild("TextChannels")
        if chan and chan:FindFirstChild("RBXGeneral") then
            chan.RBXGeneral:SendAsync(msg)
        end
    else
        local es = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
        if es and es:FindFirstChild("SayMessageRequest") then
            es.SayMessageRequest:FireServer(msg, "Normal")
        end
    end
end

do
    local timerConn = nil
    local timerGui = nil

    local function secondsToMinutes(seconds)
        if not seconds or seconds == -1 then
            return ""
        end
        local minutes = math.floor(seconds / 60)
        local remainingSeconds = seconds % 60
        return string.format("%dm %ds", minutes, remainingSeconds)
    end

    function Core.SetRoundTimer(enable)
        Core.Config.RoundTimer = enable

        if timerGui then
            timerGui:Destroy()
            timerGui = nil
        end

        if timerConn then
            pcall(task.cancel, timerConn)
            timerConn = nil
        end

        if not enable then
            return
        end

        timerGui = Instance.new("ScreenGui")
        timerGui.Name = "UnnamedTimerGUI"
        timerGui.ResetOnSpawn = false
        timerGui.IgnoreGuiInset = true
        timerGui.Parent = CoreGui

        local label = Instance.new("TextLabel")
        label.Size = UDim2.fromOffset(200, 50)
        label.Position = UDim2.fromScale(0.5, 0.15)
        label.AnchorPoint = Vector2.new(0.5, 0.5)
        label.BackgroundTransparency = 1
        label.Font = Enum.Font.GothamBold
        label.TextScaled = true
        label.TextColor3 = Color3.fromHex("#F5EBFA")
        label.TextStrokeColor3 = Color3.fromHex("#000000")
        label.TextStrokeTransparency = 0
        label.Text = "Loading..."
        label.Parent = timerGui

        timerConn = task.spawn(function()
            while timerGui and timerGui.Parent do
                local ok, timeLeft = pcall(function()
                    return game.ReplicatedStorage.Remotes.Extras.GetTimer:InvokeServer()
                end)

                if ok then
                    label.Text = secondsToMinutes(timeLeft)
                else
                    label.Text = "—"
                end

                task.wait(0.5)
            end
        end)
    end
end

do
    local roleMonitorTask = nil
    local notifiedMurd = false
    local notifiedSher = false

    local function loopRoleMonitor()
        while true do
            local ok, seconds = pcall(function()
                return game.ReplicatedStorage.Remotes.Extras.GetTimer:InvokeServer()
            end)

            if not ok or (type(seconds) == "number" and seconds <= 1) then
                 notifiedMurd = false
                 notifiedSher = false
            elseif ok and type(seconds) == "number" and seconds > 1 then
                if Core.Config.NotifyMurderer and not notifiedMurd then
                    local p = Core.LocateMurderer()
                    if p then
                         notifiedMurd = true
                         pcall(function()
                             WindUI:Notify({
                                Title = "Murderer Detected!",
                                Content = p.Name,
                                Icon = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150",
                                Duration = 8,
                                TitleColor = Color3.fromRGB(255, 0, 0),
                                IconColor = Color3.fromRGB(255, 255, 255),
                                BackgroundColor = Color3.fromHex("#1B0E24"),
                                CloseButtonColor = Color3.fromHex("#A56ABD"),
                             })
                         end)
                    end
                end

                if Core.Config.NotifySheriff and not notifiedSher then
                    local p = Core.LocateSheriff()
                    if p then
                         notifiedSher = true
                         pcall(function()
                             WindUI:Notify({
                                Title = "Sheriff Detected!",
                                Content = p.Name,
                                Icon = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150",
                                Duration = 8,
                                TitleColor = Color3.fromRGB(0, 0, 255),
                                IconColor = Color3.fromRGB(255, 255, 255),
                                BackgroundColor = Color3.fromHex("#1B0E24"),
                                CloseButtonColor = Color3.fromHex("#A56ABD"),
                             })
                         end)
                    end
                end
            end
            task.wait(1)
        end
    end

    function Core.RefreshRoleAlerts()
         if roleMonitorTask then task.cancel(roleMonitorTask) roleMonitorTask = nil end
         if Core.Config.NotifyMurderer or Core.Config.NotifySheriff then
             roleMonitorTask = task.spawn(loopRoleMonitor)
         end
    end
end

do
    function Core.SpawnFloatingButton(id, settings, callback)
        if Core.MobileButtons[id] then
            if Core.MobileButtons[id].Parent then Core.MobileButtons[id]:Destroy() end
            Core.MobileButtons[id] = nil
        end

        if not settings.Enabled then return end

        local screenGui = Instance.new("ScreenGui")
        screenGui.Name = "UnnamedBtn_" .. id
        screenGui.Parent = CoreGui
        screenGui.ResetOnSpawn = false
        screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

        Core.MobileButtons[id] = screenGui

        local buttonCount = 0
        for _, gui in pairs(Core.MobileButtons) do
            if gui and gui.Parent then buttonCount = buttonCount + 1 end
        end

        local btn = nil
        if settings.Type == "Text" then
            btn = Instance.new("TextButton")
            btn.Text = settings.Text or id
            btn.TextColor3 = settings.TextColor or Color3.new(1,1,1)
            btn.TextScaled = true
            btn.Font = Enum.Font.GothamBold
        else
            btn = Instance.new("ImageButton")
            btn.Image = settings.Icon or ""
            btn.ImageColor3 = settings.ImageColor or Color3.fromHex("#F5EBFA")
        end

        btn.Name = "ActionBtn"
        btn.Size = UDim2.fromOffset(60, 60)
        local initialY = 0.45 + (buttonCount * 0.08)
        if initialY > 0.8 then initialY = 0.45 end
        btn.Position = UDim2.new(0.9, -20, initialY, 0)

        btn.BackgroundColor3 = Color3.fromHex("#49225B")
        btn.BackgroundTransparency = 0.3
        btn.AutoButtonColor = true
        btn.Parent = screenGui

        local uiCorner = Instance.new("UICorner")
        uiCorner.CornerRadius = UDim.new(1, 0)
        uiCorner.Parent = btn

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromHex("#A56ABD")
        stroke.Thickness = 2.5
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = btn

        local dragging = false
        local dragStart
        local startPos
        local hasMoved = false

        btn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                hasMoved = false
                dragStart = input.Position
                startPos = btn.Position
            end
        end)

        btn.InputChanged:Connect(function(input)
            if (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) and dragging then
                if Core.Config.ButtonsLocked then return end

                local delta = input.Position - dragStart
                if delta.Magnitude > 3 then
                    hasMoved = true
                end

                local viewportSize = workspace.CurrentCamera.ViewportSize
                local startX = startPos.X.Scale * viewportSize.X + startPos.X.Offset
                local startY = startPos.Y.Scale * viewportSize.Y + startPos.Y.Offset

                btn.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end)

        btn.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false

                if not hasMoved or Core.Config.ButtonsLocked then
                    if callback then
                        local originalColor = stroke.Color
                        stroke.Color = Color3.fromHex("#F5EBFA")
                        task.spawn(callback)
                        task.delay(0.15, function()
                             if stroke and stroke.Parent then stroke.Color = originalColor end
                        end)
                    end
                end
            end
        end)
    end
end

-- */ Theme + Window /* --
WindUI:AddTheme({
    Name = "UnnamedTheme",
    Accent = Color3.fromHex("#A56ABD"),
    Dialog = Color3.fromHex("#1B0E24"),
    Outline = Color3.fromHex("#6E3482"),
    Text = Color3.fromHex("#F5EBFA"),
    Placeholder = Color3.fromHex("#A56ABD"),
    Background = Color3.fromHex("#1B0E24"),
    Button = Color3.fromHex("#49225B"),
    Icon = Color3.fromHex("#E7DBEF")
})

local Window = WindUI:CreateWindow({
    Title = "UnnamedHub",
    Author = "by robloxscripting",
    Folder = "UnnamedHub",
    Theme = "UnnamedTheme",
    Icon = "solar:shield-bold-duotone",
    IconSize = 30,
    NewElements = true,
    OpenButton = {
        Title = "UnnamedHub",
        CornerRadius = UDim.new(1, 0),
        StrokeThickness = 3,
        Enabled = true,
        Draggable = true,
        OnlyMobile = true,
        Color = ColorSequence.new(
            Color3.fromHex("#6E3482"),
            Color3.fromHex("#A56ABD")
        )
    }
})

Window:Tag({
    Title = "Status : Working",
    Icon = "solar:check-circle-bold",
    Color = Color3.fromHex("#241130"),
    Border = true,
})

Window.ConfigManager:CreateConfig("Default")

local Main = Window:Tab({
    Title = "Home",
    Icon = "house",
})

local Movement = Window:Tab({
    Title = "Movement",
    Icon = "footprints",
})

local Combat = Window:Tab({
    Title = "Combat",
    Icon = "swords",
})

local Visuals = Window:Tab({
    Title = "Visuals",
    Icon = "eye",
})

local Buttons = Window:Tab({
    Title = "Buttons",
    Icon = "square-mouse-pointer",
})

local Teleports = Window:Tab({
    Title = "Teleports",
    Icon = "map-pin",
})

local Misc = Window:Tab({
    Title = "Misc",
    Icon = "box",
})

local Farming = Window:Tab({
    Title = "Farming",
    Icon = "dollar-sign",
})

local Settings = Window:Tab({
    Title = "Settings",
    Icon = "settings",
})


Main:Paragraph({
    Title = "Welcome to UnnamedHub!",
    Desc = "Thanks for using UnnamedHub. Subscribe to my channel for new scripts and updates.",
    Buttons = {
        {
            Title = "Subscribe to my channel",
            Icon = "solar:shield-warning-bold",
            Callback = function()
                if setclipboard then
                    setclipboard("https://youtube.com/@youvget")
                    Window:Dialog({
                        Title = "Youtube Link Copied",
                        Icon = "geist:logo-discord",
                        Content = "The Youtube link has been copied to your clipboard.",
                        Buttons = {
                            { Title = "OK", Icon="check" }
                        }
                    })
                end
            end
        }
    }
})

Main:Space()

Main:Code({
    Title = "Changelog 1.0.0",
    Code = [[
[UnnamedHub]
+ 1.0.0 released!

+ Rebuilt on WindUI
+ Remaked ui
+ Clean, reorganized interface with mobile buttons

+ Save/Load Config
+ Auto Knife Throw & manual Throw Knife
+ Reworked ESP (players, roles, dropped guns)
+ Optimized God Mode, Anti-Fling, Noclip
+ Reworked Blade Aura, Eliminate All & Auto Eliminate
+ Optimized Auto Fire at Murderer
+ More features coming soon
    ]]
})

Main:Space()

Main:Paragraph({
    Title = "Did you find any error?",
    Desc = "-- For any bugs or errors, contact us on Discord. --",
})

-- Compatibility helpers for the official WindUI build
-- (replaces the fork-only MultiSection / ButtonKeybind elements)
local function BuildSectionGroup(tab, cfg)
    local group = {}
    for _, def in ipairs(cfg.Sections) do
        local name, icon = def[1], def[2]
        group[name] = tab:Section({
            Title = name,
            Icon = icon,
            TextXAlignment = "Center",
            Opened = true,
        })
    end
    return group
end

local function SpawnHotkeyButton(section, cfg)
    local button = section:Button({
        Title = cfg.Key and (cfg.Title .. " [" .. cfg.Key .. "]") or cfg.Title,
        Desc = cfg.Desc,
        Icon = cfg.Icon,
        Callback = cfg.Callback,
    })

    if cfg.Key then
        local boundKey = Enum.KeyCode[cfg.Key]
        if boundKey then
            TrackConnection(UserInputService.InputBegan:Connect(function(input, gameProcessed)
                if gameProcessed then return end
                if input.KeyCode == boundKey then
                    task.spawn(cfg.Callback)
                end
            end))
        end
    end

    return button
end

do
    local CharacterSection = Movement:Section({
        Title = "Movement",
        Desc = "Modify your character's movement",
        Icon = "footprints",
        TextXAlignment = "Center",
        Opened = true,
    })

    CharacterSection:Toggle({
        Title = "Enable WalkSpeed",
        Desc = "Allow custom WalkSpeed",
        Flag = "EnableWalkspeedToggle",
        Callback = Core.SetWalkSpeedEnabled
    })

    CharacterSection:Slider({
        Title = "WalkSpeed",
        Desc = "Set your WalkSpeed",
        Flag = "WalkspeedSlider",
        Value = {
            Min = 16,
            Max = 200,
            Default = Core.Config.WalkSpeed
        },
        Callback = Core.ApplyWalkSpeed
    })

    CharacterSection:Space()

    CharacterSection:Toggle({
        Title = "Enable JumpPower",
        Desc = "Allow custom JumpPower",
        Flag = "EnableJumppowerToggle",
        Callback = Core.SetJumpPowerEnabled
    })

    CharacterSection:Slider({
        Title = "Jump Power",
        Desc = "Set your JumpPower",
        Flag = "JumppowerSlider",
        Value = {
            Min = 50,
            Max = 300,
            Default = Core.Config.JumpPower
        },
        Callback = Core.ApplyJumpPower
    })

    CharacterSection:Space()

    CharacterSection:Toggle({
        Title = "Enable Noclip",
        Desc = "Walk through walls",
        Flag = "NoclipToggle",
        Callback = Core.SetNoclip
    })

    CharacterSection:Toggle({
        Title = "Infinite Jump",
        Desc = "Jump infinitely",
        Flag = "InfiniteJumpToggle",
        Callback = Core.SetInfiniteJump
    })

    CharacterSection:Button({
        Title = "Reset Character",
        Desc = "Respawn your character",
        Icon = "refresh-cw",
        Callback = function()
            if Core.Character then
                Core.Character:BreakJoints()
            end
        end
    })
end

do
    local CombatSection = BuildSectionGroup(Combat, {
        Sections = {
            {"General", "backpack"},
            {"Murderer", "skull"},
            {"Sheriff", "shield"}
        },
    })

    SpawnHotkeyButton(CombatSection.General, {
        Title = "Grab Gun",
        Desc = "Picks up gun from the map",
        Key = "G",
        Icon = "hand",
        Callback = Core.CollectGun,
    })

    CombatSection.General:Toggle({
        Title = "Auto Grab Gun",
        Desc = "Automatically grab gun from the map",
        Flag = "AutoGrabGunToggle",
        Callback = Core.SetAutoCollectGun
    })

    CombatSection.General:Space()

    CombatSection.General:Toggle({
        Title = "God Mode",
        Desc = "Grants an extra life",
        Flag = "GodModeToggle",
        Callback = function(enabled)
            Core.SetGodMode(enabled)
        end
    })

    CombatSection.General:Toggle({
        Title = "Anti-Fling",
        Desc = "Prevents players from flinging you",
        Flag = "AntiFlingToggle",
        Callback = Core.SetAntiFling
    })

    SpawnHotkeyButton(CombatSection.Murderer, {
        Title = "Eliminate All",
        Desc = "Eliminate all players in the round",
        Key = "K",
        Icon = "skull",
        Callback = Core.EliminateAll,
    })

    CombatSection.Murderer:Toggle({
        Title = "Auto Eliminate All",
        Desc = "Automatically eliminate players",
        Flag = "AutoKillToggle",
        Callback = function(state)
            Core.SetAutoEliminate(state)
        end
    })

    CombatSection.Murderer:Space()

    CombatSection.Murderer:Toggle({
        Title = "Blade Aura",
        Desc = "Eliminate players within a certain radius",
        Flag = "KillAuraToggle",
        Callback = function(enabled)
            Core.BladeAura(enabled)
        end
    })

    CombatSection.Murderer:Slider({
        Title = "Blade Aura Radius",
        Desc = "Sets the detection radius",
        Flag = "AuraRadiusSlider",
        Value = {
            Min = 5,
            Max = 100,
            Default = Core.Config.AuraRadius
        },
        Callback = function(value)
            Core.Config.AuraRadius = value
        end
    })

    CombatSection.Murderer:Space()

    CombatSection.Murderer:Toggle({
        Title = "Auto Knife Throw",
        Desc = "Automatically throws a knife at the nearest player",
        Flag = "ThrowKnifeFlag",
        Callback = function(enabled)
            Core.SetAutoThrow(enabled)
        end
    })

    SpawnHotkeyButton(CombatSection.Murderer, {
        Title = "Throw Knife",
        Desc = "Throws the knife at the nearest player",
        Icon = "crosshair",
        Key = "Q",
        Callback = function()
            Core.ThrowAtNearest()
        end
    })

    CombatSection.Sheriff:Toggle({
        Title = "Auto Fire at Murderer",
        Desc = "Automatically fires at the murderer",
        Flag = "AutoShootMurderer",
        Callback = function(state)
            Core.SetAutoShoot(state)
        end
    })

    CombatSection.Sheriff:Slider({
        Title = "Prediction Amount",
        Desc = "Aim lead for shooting. 0.185 is optimal for standard ping",
        Flag = "PredictionAmountSlider",
        Value = {
            Min = 0,
            Max = 0.5,
            Default = Core.Config.PredictionAmount
        },
        Callback = function(value)
            Core.Config.PredictionAmount = value
        end
    })

    SpawnHotkeyButton(CombatSection.Sheriff, {
        Title = "Fire at Murderer",
        Desc = "Press to fire at murderer",
        Icon = "crosshair",
        Key = "E",
        Callback = function()
            Core.FireAtMurderer()
        end
    })

end

do
    local ESP_Folder = CoreGui:FindFirstChild("UnnamedESP")
    if not ESP_Folder then
        ESP_Folder = Instance.new("Folder")
        ESP_Folder.Name = "UnnamedESP"
        ESP_Folder.Parent = CoreGui
    end

    local function CreateBillboard(targetHead)
        local bg = Instance.new("BillboardGui")
        bg.Name = "NameESP"
        bg.Adornee = targetHead
        bg.Size = UDim2.new(0, 200, 0, 50)
        bg.StudsOffset = Vector3.new(0, 3, 0)
        bg.AlwaysOnTop = true

        local text = Instance.new("TextLabel")
        text.BackgroundTransparency = 1
        text.Size = UDim2.new(1, 0, 1, 0)
        text.TextSize = 16
        text.TextScaled = false
        text.Font = Enum.Font.SourceSansBold
        text.TextColor3 = Color3.new(1,1,1)
        text.TextStrokeTransparency = 0
        text.TextStrokeColor3 = Color3.new(0,0,0)
        text.Parent = bg
        return bg
    end

    local function RefreshESPState()
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= Core.Player and plr.Character then
                local espColor = Color3.fromRGB(0, 255, 0)
                local espRole = "Innocent"

                local isMurderer = (Core.LocateMurderer() == plr)
                local isSheriff = (Core.LocateSheriff() == plr)

                if Core.PlayerData[plr.Name] then
                    local data = Core.PlayerData[plr.Name]
                    if data.Role == "Hero" then
                        espColor = Color3.fromRGB(255, 255, 0)
                        espRole = "Hero"
                    end
                end

                if isMurderer then
                    espColor = Color3.fromRGB(255, 0, 0)
                    espRole = "Murderer"
                elseif isSheriff then
                    espColor = Color3.fromRGB(0, 0, 255)
                    espRole = "Sheriff"
                end

                local char = plr.Character
                if Core.Config.EspPlayers then
                    if not char:FindFirstChild("UnnamedHighlight") then
                        local hl = Instance.new("Highlight")
                        hl.Name = "UnnamedHighlight"
                        hl.FillTransparency = 0.85
                        hl.OutlineTransparency = 0
                        hl.Parent = char
                    end
                    local hl = char:FindFirstChild("UnnamedHighlight")
                    if hl then
                        hl.FillColor = espColor
                        hl.OutlineColor = espColor
                        hl.Enabled = true
                    end
                else
                    if char:FindFirstChild("UnnamedHighlight") then
                        char.UnnamedHighlight:Destroy()
                    end
                end

                if Core.Config.ShowNames then
                    local head = char:FindFirstChild("Head")
                    if head then
                        if not head:FindFirstChild("NameESP") then
                            local bg = CreateBillboard(head)
                            bg.Parent = head
                        end
                        local bg = head:FindFirstChild("NameESP")
                        local label = bg and bg:FindFirstChild("TextLabel")

                        local root = Core.RootPart
                        local enemyRoot = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart
                        local dist = "Unknown"

                        if root and enemyRoot then
                            dist = math.floor((root.Position - enemyRoot.Position).Magnitude)
                        end

                        if label then
                            label.Text = string.format("%s\n[%s] [%s]", plr.Name, espRole, tostring(dist))
                            label.TextColor3 = espColor
                        end
                    end
                else
                    if char:FindFirstChild("Head") and char.Head:FindFirstChild("NameESP") then
                        char.Head.NameESP:Destroy()
                    end
                end
            end
        end
    end

    local espLoop = nil
    local function SetPlayerESP(enabled)
        if enabled then
            if not espLoop then
                espLoop = TrackConnection(RunService.RenderStepped:Connect(RefreshESPState))
            end
        else
            if not Core.Config.EspPlayers and not Core.Config.ShowNames then
                if espLoop then
                    espLoop:Disconnect()
                    espLoop = nil
                end
                for _, p in ipairs(Players:GetPlayers()) do
                    if p.Character then
                        if p.Character:FindFirstChild("UnnamedHighlight") then p.Character.UnnamedHighlight:Destroy() end
                        if p.Character:FindFirstChild("Head") and p.Character.Head:FindFirstChild("NameESP") then p.Character.Head.NameESP:Destroy() end
                    end
                end
            end
        end
    end

    local gunESPConnection = nil

    local function RemoveGunESP()
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj.Name == "GunDrop" then
                if obj:FindFirstChild("UnnamedGunHighlight") then obj.UnnamedGunHighlight:Destroy() end
                if obj:FindFirstChild("UnnamedGunLabel") then obj.UnnamedGunLabel:Destroy() end
            end
        end
    end

    local function AddGunESP(gun)
        if not gun or not gun:IsA("BasePart") then return end

        if gun:FindFirstChild("UnnamedGunHighlight") then gun.UnnamedGunHighlight:Destroy() end
        if gun:FindFirstChild("UnnamedGunLabel") then gun.UnnamedGunLabel:Destroy() end

        local hl = Instance.new("Highlight")
        hl.Name = "UnnamedGunHighlight"
        hl.Adornee = gun
        hl.FillColor = Color3.fromRGB(0, 255, 255)
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.FillTransparency = 0.5
        hl.OutlineTransparency = 0
        hl.Parent = gun

        local bg = Instance.new("BillboardGui")
        bg.Name = "UnnamedGunLabel"
        bg.Adornee = gun
        bg.Size = UDim2.new(0, 150, 0, 50)
        bg.StudsOffset = Vector3.new(0, 2, 0)
        bg.AlwaysOnTop = true

        local text = Instance.new("TextLabel")
        text.BackgroundTransparency = 1
        text.Size = UDim2.new(1, 0, 1, 0)
        text.TextSize = 14
        text.Font = Enum.Font.GothamBold
        text.Text = "DROPPED GUN"
        text.TextColor3 = Color3.fromRGB(0, 255, 255)
        text.TextStrokeTransparency = 0
        text.TextStrokeColor3 = Color3.new(0,0,0)
        text.Parent = bg

        bg.Parent = gun
    end

    function Core.SetGunESP(enable)
        Core.Config.EspDroppedGun = enable

        if gunESPConnection then
            gunESPConnection:Disconnect()
            gunESPConnection = nil
        end

        if enable then
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v.Name == "GunDrop" then
                    AddGunESP(v)
                end
            end

            gunESPConnection = TrackConnection(Workspace.DescendantAdded:Connect(function(v)
                if v.Name == "GunDrop" then
                    task.wait()
                    AddGunESP(v)
                end
            end))
        else
            RemoveGunESP()
        end
    end

    local VisualsSection = BuildSectionGroup(Visuals, {
        Sections = {
            {"ESP", "eye"},
            {"Notify", "bell"}
        },
    })

    VisualsSection.ESP:Toggle({
        Title = "ESP Players",
        Desc = "Highlight players in round",
        Flag = "EspToggle",
        Callback = function(state)
            Core.Config.EspPlayers = state
            SetPlayerESP(state or Core.Config.ShowNames)
        end
    })

    VisualsSection.ESP:Toggle({
        Title = "Show Informations",
        Desc = "Show name, role and distance",
        Flag = "ShowNamesToggle",
        Callback = function(state)
            Core.Config.ShowNames = state
            SetPlayerESP(state or Core.Config.EspPlayers)
        end
    })

    VisualsSection.ESP:Toggle({
        Title = "ESP Dropped Gun",
        Desc = "Highlights gun and shows text when dropped",
        Flag = "EspGunToggle",
        Callback = function(state)
            Core.SetGunESP(state)
        end
    })

    VisualsSection.ESP:Space()

    VisualsSection.ESP:Toggle({
        Title = "Round Timer",
        Desc = "Displays the round timer",
        Flag = "RoundTimerToggle",
        Callback = function(state)
            Core.SetRoundTimer(state)
        end
    })

    VisualsSection.Notify:Toggle({
        Title = "Notify Gun Dropped",
        Desc = "Get notified when a gun is dropped",
        Flag = "NotifyGunDroppedToggle",
        Callback = function(state)
            Core.SetGunDropAlert(state)
        end
    })

    VisualsSection.Notify:Toggle({
        Title = "Notify Murderer",
        Desc = "Alert and show picture when Murderer spawns",
        Flag = "NotifyMurdererToggle",
        Callback = function(state)
            Core.Config.NotifyMurderer = state
            Core.RefreshRoleAlerts()
        end
    })

    VisualsSection.Notify:Toggle({
        Title = "Notify Sheriff",
        Desc = "Alert and show picture when Sheriff spawns",
        Flag = "NotifySheriffToggle",
        Callback = function(state)
            Core.Config.NotifySheriff = state
            Core.RefreshRoleAlerts()
        end
    })
end

do
    local buttonsSection = Buttons:Section({
        Title = "Buttons",
        Subtitle = "Customize your action Buttons",
        Opened = true,
        TextXAlignment = "Center",
        Icon = "square-mouse-pointer",
    })

    buttonsSection:Toggle({
        Title = "Lock Buttons",
        Desc = "Lock mobile button positions.",
        Flag = "lock_buttons",
        Callback = function(locked)
            Core.Config.ButtonsLocked = locked
        end
    })

    buttonsSection:Space()

    buttonsSection:Toggle({
        Title = "Show Fire Button",
        Desc = "Adds fire image button.",
        Flag = "show_shoot_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "Fire",
                {
                    Enabled = enabled,
                    Type = "Image",
                    Icon = "rbxassetid://139650104834071",
                },
                Core.FireAtMurderer
            )
        end
    })

    buttonsSection:Space()

    buttonsSection:Toggle({
        Title = "Fling Murderer Button",
        Desc = "Fling the murderer.",
        Flag = "show_fmurderer_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "FlingMurderer",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Fling Murderer",
                    TextColor = Color3.fromRGB(255, 255, 255),
                },
                function()
                    local murderer = Core.LocateMurderer()
                    if murderer and murderer.Character then
                        VoidFling(murderer)
                    end
                end
            )
        end
    })

    buttonsSection:Toggle({
        Title = "Fling Sheriff Button",
        Desc = "Fling the sheriff.",
        Flag = "show_fsheriff_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "FlingSheriff",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Fling Sheriff",
                    TextColor = Color3.fromRGB(255, 255, 255),
                },
                function()
                    local sheriff = Core.LocateSheriff()
                    if sheriff and sheriff.Character then
                        VoidFling(sheriff)
                    end
                end
            )
        end
    })

    buttonsSection:Toggle({
        Title = "Fling Hero Button",
        Desc = "Fling the Hero player.",
        Flag = "show_fhero_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "FlingHero",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Fling Hero",
                    TextColor = Color3.fromRGB(255, 255, 255),
                },
                function()
                    if Core.PlayerData then
                        for name, data in pairs(Core.PlayerData) do
                            if data and (data.Role == "Hero" or data.role == "Hero") then
                                local pl = Players:FindFirstChild(name)
                                if pl and pl.Character then
                                    VoidFling(pl)
                                    return
                                end
                            end
                        end
                    end
                end
            )
        end
    })

    buttonsSection:Space()

    buttonsSection:Toggle({
        Title = "Show Eliminate Button",
        Desc = "Adds Eliminate All button.",
        Flag = "show_kill_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "Eliminate",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Eliminate All",
                    TextColor = Color3.fromRGB(255, 255, 255),
                },
                Core.EliminateAll
            )
        end
    })

    buttonsSection:Toggle({
        Title = "Show Throw Knife Button",
        Desc = "Throw a knife at nearest.",
        Flag = "show_throw_knife_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "ThrowKnife",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Throw Knife",
                },
                Core.ThrowAtNearest
            )
        end
    })

    buttonsSection:Space()

    buttonsSection:Toggle({
        Title = "Show Grab Gun Button",
        Desc = "Grab or pick up a gun.",
        Flag = "show_grab_gun_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "GrabGun",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Grab Gun",
                },
                Core.CollectGun
            )
        end
    })

    buttonsSection:Space()

    buttonsSection:Toggle({
        Title = "Show Teleport Map Button",
        Desc = "Teleport to current map.",
        Flag = "show_teleport_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "Teleport",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Teleport to Map",
                },
                Core.GotoMap
            )
        end
    })

    buttonsSection:Toggle({
        Title = "Show Teleport Lobby Button",
        Desc = "Teleport back to lobby.",
        Flag = "show_teleport_lobby_button",
        Callback = function(enabled)
            Core.SpawnFloatingButton(
                "TeleportLobby",
                {
                    Enabled = enabled,
                    Type = "Text",
                    Text = "Teleport to Lobby",
                },
                Core.GotoLobby
            )
        end
    })
end

do
    local TeleportsSection = BuildSectionGroup(Teleports, {
        Sections = {
            {"Players", "user"},
            {"Roles", "crown"},
            {"Locations", "map-pin"}
        },
    })

    local selectedPlayer = nil
    local playerDropdown = TeleportsSection.Players:Dropdown({
        Title = "Select Player",
        Desc = "Choose a player to teleport to",
        Callback = function(option)
            selectedPlayer = Core.GetPlayerByName(option.Title)
        end
    })

    local function refreshPlayerList()
        local items = {}

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= Core.Player then
                table.insert(items, {
                    Title = p.Name,
                    Icon = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
                })
            end
        end

        playerDropdown:Refresh(items)
    end

    refreshPlayerList()

    TrackConnection(Players.PlayerAdded:Connect(refreshPlayerList))
    TrackConnection(Players.PlayerRemoving:Connect(refreshPlayerList))

    TeleportsSection.Players:Button({
        Title = "Teleport to Player",
        Desc = "Teleport to the selected player",
        Icon = "arrow-right",
        Callback = function()
            if selectedPlayer then
                Core.GotoPlayer(selectedPlayer)
            end
        end
    })

    TeleportsSection.Roles:Button({
        Title = "Teleport to Murderer",
        Desc = "Teleport to the murderer",
        Icon = "skull",
        Callback = function()
            local murderer = Core.LocateMurderer()
            if murderer then Core.GotoPlayer(murderer) end
        end
    })

    TeleportsSection.Roles:Button({
        Title = "Teleport to Sheriff",
        Desc = "Teleport to the sheriff",
        Icon = "shield",
        Callback = function()
            local sheriff = Core.LocateSheriff()
            if sheriff then Core.GotoPlayer(sheriff) end
        end
    })

    TeleportsSection.Roles:Button({
        Title = "Teleport to Hero",
        Desc = "Teleport to the hero",
        Icon = "star",
        Callback = function()
            if Core.PlayerData then
                for name, data in pairs(Core.PlayerData) do
                    if data and (data.Role == "Hero" or data.role == "Hero") then
                        local pl = Players:FindFirstChild(name)
                        if pl then Core.GotoPlayer(pl) return end
                    end
                end
            end
        end
    })

    TeleportsSection.Locations:Button({
        Title = "Lobby",
        Desc = "Return to the main lobby",
        Icon = "house",
        Callback = Core.GotoLobby
    })

    TeleportsSection.Locations:Button({
        Title = "Teleport to Map",
        Desc = "Teleports you to the current Map",
        Icon = "map",
        Callback = Core.GotoMap
    })
end

do
    local MiscSection = BuildSectionGroup(Misc, {
        Sections = {
            {"Fling", "wind"},
            {"Emotes", "smile"},
            {"Chat", "message-square"}
        },
    })

    local selectedFlingPlayer = nil
    local flingDropdown = MiscSection.Fling:Dropdown({
        Title = "Select Player",
        Desc = "Choose a player",
        Callback = function(option)
            selectedFlingPlayer = Players:FindFirstChild(option.Title)
        end
    })

    local function updateDropdown()
        local items = {}

        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= Core.Player then
                table.insert(items, {
                    Title = p.Name,
                    Icon = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
                })
            end
        end

        flingDropdown:Refresh(items)
    end

    updateDropdown()

    TrackConnection(Players.PlayerAdded:Connect(updateDropdown))
    TrackConnection(Players.PlayerRemoving:Connect(updateDropdown))

    MiscSection.Fling:Button({
        Title = "Fling Player",
        Desc = "Fling the selected player into the air",
        Icon = "wind",
        Callback = function()
            if selectedFlingPlayer and selectedFlingPlayer.Character then
                VoidFling(selectedFlingPlayer)
            end
        end
    })

    MiscSection.Fling:Button({
        Title = "Fling All Players",
        Desc = "Fling all players in the game",
        Icon = "wind",
        Callback = function()
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= Core.Player and p.Character then
                    VoidFling(p)
                end
            end
        end
    })

    MiscSection.Fling:Space()

    MiscSection.Fling:Button({
        Title = "Fling Murderer",
        Desc = "Fling the murderer into the air",
        Icon = "skull",
        Callback = function()
            local murderer = Core.LocateMurderer()
            if murderer and murderer.Character then
                VoidFling(murderer)
            end
        end
    })

    MiscSection.Fling:Button({
        Title = "Fling Sheriff",
        Desc = "Fling the sheriff into the air",
        Icon = "shield",
        Callback = function()
            local sheriff = Core.LocateSheriff()
            if sheriff and sheriff.Character then
                VoidFling(sheriff)
            end
        end
    })

    MiscSection.Fling:Button({
        Title = "Fling Hero",
        Desc = "Fling the hero into the air",
        Icon = "star",
        Callback = function()
            if Core.PlayerData then
                for name, data in pairs(Core.PlayerData) do
                    if data and (data.Role == "Hero" or data.role == "Hero") then
                        local pl = Players:FindFirstChild(name)
                        if pl and pl.Character then
                            VoidFling(pl)
                            return
                        end
                    end
                end
            end
        end
    })

    local selectedEmote = nil

    local EmoteDropdown = MiscSection.Emotes:Dropdown({
        Title = "Select Emote",
        Desc = "Choose an emote to play",
        Flag = "EmoteSelectDropdown",
        Values = {"sit", "zombie", "ninja", "zen", "floss", "dab"},
        Callback = function(v)
            selectedEmote = v
        end
    })

    MiscSection.Emotes:Button({
        Title = "Play Emote",
        Desc = "Plays the selected emote",
        Icon = "play",
        Callback = function()
            if selectedEmote then
                Core.TriggerEmote(selectedEmote)
            end
        end
    })

    MiscSection.Chat:Button({
        Title = "Expose Roles in Chat",
        Desc = "Says Murderer/Sheriff name in chat",
        Icon = "message-circle",
        Callback = Core.RevealRoles
    })
end

do
    local SettingsSection = BuildSectionGroup(Settings, {
        Sections = {
            {"Config", "save"},
            {"Theme", "paintbrush"}
        },
    })

    Settings:Space()

    SettingsSection.Config:Button({
        Title = "Save Config",
        Desc = "Saves your current settings",
        Icon = "save",
        Callback = function()
            Window.CurrentConfig:Save()
            WindUI:Notify({
                Title="Success",
                Content="Configuration saved!",
                Icon = "save",
                Duration = 5,
                TitleColor = Color3.fromHex("#A56ABD"),
                ContentColor = Color3.fromHex("#F5EBFA"),
                IconColor = Color3.fromHex("#E7DBEF"),
                BackgroundColor = Color3.fromHex("#1B0E24"),
                ProgressBarColor = Color3.fromHex("#A56ABD"),
                CloseButtonColor = Color3.fromHex("#A56ABD"),
            })
        end
    })

    SettingsSection.Config:Button({
        Title = "Load Config",
        Desc = "Loads your previously saved settings",
        Icon = "folder-open",
        Callback = function()
            Window.CurrentConfig:Load()
            WindUI:Notify({
                Title="Success",
                Content="Configuration loaded!",
                Icon = "loader",
                Duration = 5,
                TitleColor = Color3.fromHex("#A56ABD"),
                ContentColor = Color3.fromHex("#F5EBFA"),
                IconColor = Color3.fromHex("#E7DBEF"),
                BackgroundColor = Color3.fromHex("#1B0E24"),
                ProgressBarColor = Color3.fromHex("#A56ABD"),
                CloseButtonColor = Color3.fromHex("#A56ABD"),
            })
        end
    })

    SettingsSection.Theme:Keybind({
        Title = "Toggle Keybind",
        Desc = "Keybind to open/close the UI",
        Value = "RightControl",
        Callback = function(v)
            Window:SetToggleKey(Enum.KeyCode[v])
        end
    })

    SettingsSection.Theme:Toggle({
        Title = "Transparency",
        Desc = "Make the interface semi-transparent",
        Flag = "UiTransparencyToggle",
        Value = false,
        Callback = function(state)
            Window:ToggleTransparency(state)
        end
    })
end

do
    local ServerSection = Settings:Section({
        Title = "Server",
        Desc = "Server related actions",
        Icon = "server",
        TextXAlignment = "Center",
        Opened = true,
    })

    ServerSection:Button({
        Title = "Rejoin Server",
        Desc = "Rejoins the current server",
        Icon = "refresh-cw",
        Callback = function()
            Window:Dialog({
                Title = "Confirm Rejoin",
                Content = "Are you sure you want to rejoin the server?",
                Buttons = {
                    { Title = "Cancel", Variant = "Secondary" },
                    { Title = "Rejoin", Icon = "check", Callback = Core.RejoinServer }
                }
            })
        end
    })

    ServerSection:Button({
        Title = "Server Hop",
        Desc = "Joins a different server",
        Icon = "shuffle",
        Callback = function()
            Window:Dialog({
                Title = "Confirm Server Hop",
                Content = "Are you sure you want to server hop?",
                Buttons = {
                    { Title = "Cancel", Variant = "Secondary" },
                    { Title = "Server Hop", Icon = "check", Callback = Core.HopServer }
                }
            })
        end
    })

    ServerSection:Space()

    ServerSection:Toggle({
        Title = "Queue on Teleport",
        Desc = "Executes the script automatically when queuing",
        Flag = "AutoQueueToggle",
        Value = Core.Config.AutoQueue,
        Callback = function(state)
            Core.Config.AutoQueue = state
        end
    })
end

do
    local FarmingSection = Farming:Section({
        Title = "Farming",
        Desc = "Automate gameplay for rewards",
        Icon = "dollar-sign",
        TextXAlignment = "Center"
    })

    FarmingSection:Paragraph({
        Title = "Nothing here yet",
        Desc = "Farming features are not yet implemented.",
        Icon = "alert-circle",
    })
end

Window:SelectTab(1)
