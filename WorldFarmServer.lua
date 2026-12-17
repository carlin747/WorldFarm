
-- WorldFarmServer.lua
-- Coloque este script em ServerScriptService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = workspace:WaitForChild("World")
local Map = World:WaitForChild("Map")

local Spawns = workspace:WaitForChild("Spawns")
local EnemySpawns = Spawns:WaitForChild("SpawnsEnemy")

local BossSpawn = Map:WaitForChild("Boss Spawn")
local Summons = BossSpawn:WaitForChild("Summons")

local VFX = ReplicatedStorage:WaitForChild("VFX")

-- Criar comunicação automaticamente
local Remotes = ReplicatedStorage:FindFirstChild("WorldFarmRemotes")

if not Remotes then
    Remotes = Instance.new("Folder")
    Remotes.Name = "WorldFarmRemotes"
    Remotes.Parent = ReplicatedStorage
end

local function createFunction(name)
    local remote = Remotes:FindFirstChild(name)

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
    if not character then return nil end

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
        if not container then return end

        for _, object in ipairs(container:GetChildren()) do
            if object:IsA("Tool") and not found[object.Name] then
                found[object.Name] = true
                table.insert(tools, object.Name)
            end
        end
    end

    scan(player:FindFirstChild("Backpack"))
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
    local tools = getPlayerTools(player)
    local vfxNames = getVFXNames()
    local result = {}

    local vfxLookup = {}

    for _, name in ipairs(vfxNames) do
        vfxLookup[name] = true
    end

    for _, toolName in ipairs(tools) do
        if vfxLookup[toolName] then
            table.insert(result, toolName)
        end
    end

    return result
end

-- Descoberta dos objetos
local function getIslands()
    local folder = Map:FindFirstChild("Island")
    return getNames(folder)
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

-- Teleporte validado pelo servidor
local function findTarget(folder, targetName)
    if typeof(targetName) ~= "string" then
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

    local part = target.PrimaryPart
        or target:FindFirstChild("HumanoidRootPart")
        or target:FindFirstChildWhichIsA("BasePart", true)

    return part and part.Position or nil
end

Teleport.OnServerInvoke = function(player, category, targetName)
    local root = getRoot(player)

    if not root then
        return false, "Personagem não encontrado."
    end

    if typeof(category) ~= "string"
        or typeof(targetName) ~= "string" then
        return false, "Pedido inválido."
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
        return false, "Pasta não encontrada."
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

-- Atualização quando o jogador entra
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(1)
        getPlayerTools(player)
    end)
end)

print("[WorldFarm] Servidor iniciado com sucesso.")

