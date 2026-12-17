
-- WorldFarmServer.lua
-- Local: ServerScriptService

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = workspace:WaitForChild("World")
local Map = World:WaitForChild("Map")

local Spawns = workspace:WaitForChild("Spawns")
local BossSpawn = Map:WaitForChild("Boss Spawn")
local VFX = ReplicatedStorage:WaitForChild("VFX")

-- Localiza pastas aceitando nomes alternativos
local EnemySpawns =
    Spawns:FindFirstChild("SpawnEnemy")
    or Spawns:FindFirstChild("SpawnsEnemy")

local Summons =
    BossSpawn:FindFirstChild("Summons")
    or BossSpawn:FindFirstChild("Summon")

-- Cria a comunicação
local Remotes = ReplicatedStorage:FindFirstChild("WorldFarmRemotes")

if not Remotes then
    Remotes = Instance.new("Folder")
    Remotes.Name = "WorldFarmRemotes"
    Remotes.Parent = ReplicatedStorage
end

local function createFunction(name)
    local remote = Remotes:FindFirstChild(name)

    if remote and not remote:IsA("RemoteFunction") then
        remote:Destroy()
        remote = nil
    end

    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = name
        remote.Parent = Remotes
    end

    return remote
end

local GetData = createFunction("GetData")
local Teleport = createFunction("Teleport")

-- Utilidades
local function getRoot(player)
    local character = player.Character
    if not character then
        return nil
    end

    return character:FindFirstChild("HumanoidRootPart")
end

local function getNames(folder)
    local names = {}

    if not folder then
        return names
    end

    for _, object in ipairs(folder:GetChildren()) do
        if object:IsA("Model") or object:IsA("BasePart") then
            table.insert(names, object.Name)
        end
    end

    table.sort(names)
    return names
end

local function getPlayerTools(player)
    local tools = {}
    local found = {}

    local function scan(container)
        if not container then
            return
        end

        for _, object in ipairs(container:GetChildren()) do
            if object:IsA("Tool") and not found[object.Name] then
                found[object.Name] = true
                table.insert(tools, object.Name)
            end
        end
    end

    scan(player:FindFirstChildOfClass("Backpack"))
    scan(player.Character)

    table.sort(tools)
    return tools
end

local function getVFXNames()
    local names = {}
    local found = {}

    for _, object in ipairs(VFX:GetDescendants()) do
        if (object:IsA("Model") or object:IsA("BasePart"))
            and not found[object.Name] then

            found[object.Name] = true
            table.insert(names, object.Name)
        end
    end

    table.sort(names)
    return names
end

local function getToolVFX(player)
    local toolLookup = {}

    for _, name in ipairs(getPlayerTools(player)) do
        toolLookup[name] = true
    end

    local result = {}

    for _, name in ipairs(getVFXNames()) do
        if toolLookup[name] then
            table.insert(result, name)
        end
    end

    return result
end

-- Descoberta dos objetos
local function getIslands()
    return getNames(Map:FindFirstChild("Island"))
end

local function getNPCs()
    return getNames(EnemySpawns)
end

local function getBosses()
    return getNames(Summons)
end

-- Dados enviados ao cliente
GetData.OnServerInvoke = function(player)
    return {
        Islands = getIslands(),
        NPCs = getNPCs(),
        Bosses = getBosses(),
        Tools = getPlayerTools(player),
        VFX = getVFXNames(),
        ToolVFX = getToolVFX(player)
    }
end

-- Procura um destino válido
local function findTarget(folder, targetName)
    if not folder or typeof(targetName) ~= "string" then
        return nil
    end

    for _, object in ipairs(folder:GetChildren()) do
        if object.Name == targetName
            and (object:IsA("Model") or object:IsA("BasePart")) then

            return object
        end
    end

    return nil
end

local function getTargetPosition(target)
    if target:IsA("BasePart") then
        return target.Position
    end

    local part =
        target.PrimaryPart
        or target:FindFirstChild("HumanoidRootPart")
        or target:FindFirstChildWhichIsA("BasePart", true)

    return part and part.Position or nil
end

-- Limite simples de chamadas de teleporte
local lastTeleport = {}

Teleport.OnServerInvoke = function(player, category, targetName)
    if typeof(category) ~= "string"
        or typeof(targetName) ~= "string" then

        return false, "Pedido inválido."
    end

    local now = os.clock()

    if lastTeleport[player] and now - lastTeleport[player] < 0.5 then
        return false, "Aguarde antes de teleportar novamente."
    end

    lastTeleport[player] = now

    local root = getRoot(player)

    if not root then
        return false, "Personagem não encontrado."
    end

    local folder

    if category == "Island" then
        folder = Map:FindFirstChild("Island")

    elseif category == "NPC" then
        folder = EnemySpawns

    elseif category == "Boss" then
        folder = Summons

    else
        return false, "Categoria inválida."
    end

    if not folder then
        return false, "Pasta do destino não encontrada."
    end

    local target = findTarget(folder, targetName)

    if not target then
        return false, "Destino não encontrado."
    end

    local position = getTargetPosition(target)

    if not position then
        return false, "Destino sem posição válida."
    end

    root.CFrame = CFrame.new(position + Vector3.new(0, 5, 0))

    return true, "Teleporte realizado."
end

Players.PlayerRemoving:Connect(function(player)
    lastTeleport[player] = nil
end)

print("[WorldFarm] Servidor iniciado.")

if not EnemySpawns then
    warn("[WorldFarm] Pasta SpawnEnemy/SpawnsEnemy não encontrada.")
end

if not Summons then
    warn("[WorldFarm] Pasta Summons/Summon não encontrada.")
end
