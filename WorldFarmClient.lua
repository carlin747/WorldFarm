local Fluent = loadstring(game:HttpGet(
    "https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"
))()

local SaveManager = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"
))()

local InterfaceManager = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"
))()

--==================================================
-- WORLDFARM GITHUB
--==================================================

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GitHub = {
    Repository = "https://raw.githubusercontent.com/carlin747/WorldFarm/main/",
    Client = "WorldFarmClient.lua",
    Server = "WorldFarmServer.lua"
}

local ServerURL = GitHub.Repository .. GitHub.Server

-- Endereço da versão do servidor no GitHub.
-- O servidor precisa estar instalado em ServerScriptService.

local Remotes = ReplicatedStorage:WaitForChild(
    "WorldFarmRemotes"
)

local GetData = Remotes:WaitForChild("GetData")
local Teleport = Remotes:WaitForChild("Teleport")

print("[WorldFarm] Cliente conectado.")
print("[WorldFarm] Servidor:", ServerURL)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fluent = require(
    ReplicatedStorage:WaitForChild("Fluent")
)

local Addons = ReplicatedStorage:WaitForChild("FluentAddons")

local SaveManager = require(
    Addons:WaitForChild("SaveManager")
)

local InterfaceManager = require(
    Addons:WaitForChild("InterfaceManager")
)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("WorldFarmRemotes")
local GetData = Remotes:WaitForChild("GetData")
local Teleport = Remotes:WaitForChild("Teleport")

--==================================================
-- WINDOW
--==================================================

local Window = Fluent:CreateWindow({
    Title = "World Farm",
    SubTitle = "Feito por um Goat",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Main = Window:AddTab({Title = "Main", Icon = "home"}),
    Teleporte = Window:AddTab({Title = "Teleporte", Icon = "map-pin"}),
    Farm = Window:AddTab({Title = "Farm", Icon = "swords"}),
    Desempenho = Window:AddTab({Title = "Desempenho", Icon = "gauge"}),
    Settings = Window:AddTab({Title = "Settings", Icon = "settings"})
}

local Options = Fluent.Options

Tabs.Main:AddParagraph({
    Title = "World Farm",
    Content = "Sistema de teleporte, NPCs, Bosses e ferramentas."
})

local Data = {
    NPCs = {},
    Islands = {},
    Bosses = {},
    Tools = {}
}

local selected = {
    Island = nil,
    NPC = nil,
    Boss = nil,
    Tool = nil,
    Mult = {}
}

local active = {
    Island = false,
    NPC = false,
    Boss = false,
    Click = false,
    Skill = false
}

local function notify(title, content)
    Fluent:Notify({
        Title = title,
        Content = content,
        Duration = 3
    })
end

--==================================================
-- DATA
--==================================================

local function refresh()
    local ok, result = pcall(function()
        return GetData:InvokeServer()
    end)

    if not ok or type(result) ~= "table" then
        notify("Erro", "Falha ao consultar o servidor.")
        return
    end

    Data = result

    if Options.Island then
        Options.Island:SetValues(Data.Islands)
    end

    if Options.NPC then
        Options.NPC:SetValues(Data.NPCs)
    end

    if Options.Boss then
        Options.Boss:SetValues(Data.Bosses)
    end

    local toolNames = {}

    for name in pairs(Data.Tools) do
        table.insert(toolNames, name)
    end

    table.sort(toolNames)

    if Options.Tool then
        Options.Tool:SetValues(toolNames)
    end

    if Options.Mult then
        Options.Mult:SetValues(toolNames)
    end

    notify("Atualizado", "Dados carregados.")
end

local function teleport(category, name)
    if not name then return end

    local ok, result, message = pcall(function()
        return Teleport:InvokeServer(category, name)
    end)

    if not ok then
        warn(result)
    elseif not result then
        warn(message)
    end
end

local function addSearch(tab, id, title, placeholder, values, callback)
    tab:AddInput(id .. "Search", {
        Title = title,
        Placeholder = placeholder,
        Default = "",
        Finished = false
    })

    tab:AddDropdown(id, {
        Title = "Selecionar " .. title,
        Values = values,
        Multi = false
    })

    Options[id]:OnChanged(callback)

    Options[id .. "Search"]:OnChanged(function(value)
        local filtered = {}

        for _, name in ipairs(values) do
            if string.find(
                string.lower(name),
                string.lower(value),
                1,
                true
            ) then
                table.insert(filtered, name)
            end
        end

        Options[id]:SetValues(filtered)
    end)
end

--==================================================
-- TELEPORTE
--==================================================

Tabs.Teleporte:AddButton({
    Title = "Atualizar ilhas",
    Callback = refresh
})

addSearch(
    Tabs.Teleporte,
    "Island",
    "Ilha",
    "Pesquisar ilha",
    Data.Islands,
    function(value)
        selected.Island = value
    end
)

Tabs.Teleporte:AddToggle("IslandToggle", {
    Title = "Teleporte automático",
    Default = false
})

Options.IslandToggle:OnChanged(function(value)
    active.Island = value

    if value then
        task.spawn(function()
            while active.Island do
                teleport("Island", selected.Island)
                task.wait(2)
            end
        end)
    end
end)

--==================================================
-- FARM NPC
--==================================================

Tabs.Farm:AddParagraph({
    Title = "NPCs",
    Content = "NPCs encontrados em SpawnsEnemy."
})

addSearch(
    Tabs.Farm,
    "NPC",
    "NPC",
    "Pesquisar NPC",
    Data.NPCs,
    function(value)
        selected.NPC = value
    end
)

Tabs.Farm:AddToggle("NPCToggle", {
    Title = "Teleporte para NPC",
    Default = false
})

Options.NPCToggle:OnChanged(function(value)
    active.NPC = value

    if value then
        task.spawn(function()
            while active.NPC do
                teleport("NPC", selected.NPC)
                task.wait(2)
            end
        end)
    end
end)

--==================================================
-- FARM BOSSES
--==================================================

Tabs.Farm:AddParagraph({
    Title = "Bosses",
    Content = "Bosses encontrados em World > Map > Boss Spawn > Summons."
})

addSearch(
    Tabs.Farm,
    "Boss",
    "Boss",
    "Pesquisar Boss",
    Data.Bosses,
    function(value)
        selected.Boss = value
    end
)

Tabs.Farm:AddToggle("BossToggle", {
    Title = "Teleporte para Boss",
    Default = false
})

Options.BossToggle:OnChanged(function(value)
    active.Boss = value

    if value then
        task.spawn(function()
            while active.Boss do
                teleport("Boss", selected.Boss)
                task.wait(2)
            end
        end)
    end
end)

--==================================================
-- AUTO CLICK E SKILL
--==================================================

local function getTool(name)
    local character = Player.Character
    local backpack = Player:FindFirstChildOfClass("Backpack")

    local tool = character and character:FindFirstChild(name)

    if tool and tool:IsA("Tool") then
        return tool
    end

    tool = backpack and backpack:FindFirstChild(name)

    if tool and tool:IsA("Tool") then
        return tool
    end
end

local function equipTool(name)
    local tool = getTool(name)
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if tool and humanoid and tool.Parent ~= character then
        humanoid:EquipTool(tool)
    end

    return tool
end

Tabs.Farm:AddToggle("AutoClick", {
    Title = "Auto Click",
    Default = false
})

Options.AutoClick:OnChanged(function(value)
    active.Click = value

    if value then
        task.spawn(function()
            while active.Click do
                local tool = selected.Tool and equipTool(selected.Tool)

                if tool then
                    pcall(function()
                        tool:Activate()
                    end)
                end

                task.wait(0.15)
            end
        end)
    end
end)

local skillConnection

Tabs.Farm:AddToggle("AutoSkill", {
    Title = "Auto Skill",
    Description = "Detecta Parts temporárias da Tool.",
    Default = false
})

Options.AutoSkill:OnChanged(function(value)
    active.Skill = value

    if skillConnection then
        skillConnection:Disconnect()
        skillConnection = nil
    end

    if value then
        skillConnection = workspace.DescendantAdded:Connect(function(obj)
            if active.Skill and obj:IsA("BasePart")
                and selected.Tool
                and obj.Name == selected.Tool then

                print("Habilidade detectada:", obj.Name)
            end
        end)
    end
end)

--==================================================
-- SETTINGS: TOOLS
--==================================================

Tabs.Settings:AddButton({
    Title = "Atualizar ferramentas",
    Callback = refresh
})

Tabs.Settings:AddInput("ToolSearch", {
    Title = "Pesquisar Tool",
    Placeholder = "Nome da ferramenta",
    Default = "",
    Finished = false
})

Tabs.Settings:AddDropdown("Tool", {
    Title = "Tool principal",
    Values = {},
    Multi = false
})

Options.Tool:OnChanged(function(value)
    selected.Tool = value
end)

Tabs.Settings:AddDropdown("Mult", {
    Title = "Mult - várias Tools",
    Values = {},
    Multi = true,
    Default = {}
})

Options.Mult:OnChanged(function(value)
    selected.Mult = value or {}
end)

--==================================================
-- DESEMPENHO
--==================================================

local lowGraphics = false
local originals = {}
local connection

local shadows = Lighting.GlobalShadows
local fog = Lighting.FogEnd

local function save(obj, property)
    originals[obj] = originals[obj] or {}

    if originals[obj][property] == nil then
        local ok, value = pcall(function()
            return obj[property]
        end)

        if ok then
            originals[obj][property] = value
        end
    end
end

local function optimize(obj)
    if obj:IsA("ParticleEmitter")
        or obj:IsA("Trail")
        or obj:IsA("Beam")
        or obj:IsA("Fire")
        or obj:IsA("Smoke")
        or obj:IsA("Sparkles") then

        save(obj, "Enabled")

        pcall(function()
            obj.Enabled = false
        end)
    end

    if obj:IsA("BasePart") then
        save(obj, "Material")
        save(obj, "CastShadow")

        pcall(function()
            obj.Material = Enum.Material.SmoothPlastic
            obj.CastShadow = false
        end)
    end
end

local function restore()
    for obj, properties in pairs(originals) do
        if obj and obj.Parent then
            for property, value in pairs(properties) do
                pcall(function()
                    obj[property] = value
                end)
            end
        end
    end

    originals = {}
    Lighting.GlobalShadows = shadows
    Lighting.FogEnd = fog
end

local function activateLowGraphics()
    for _, obj in ipairs(game:GetDescendants()) do
        optimize(obj)
    end

    Lighting.GlobalShadows = false
    Lighting.FogEnd = 100000

    if connection then
        connection:Disconnect()
    end

    connection = game.DescendantAdded:Connect(function(obj)
        if lowGraphics then
            optimize(obj)
        end
    end)
end

Tabs.Desempenho:AddToggle("LowGraphics", {
    Title = "Gráficos baixos",
    Default = false
})

Options.LowGraphics:OnChanged(function(value)
    lowGraphics = value

    if value then
        activateLowGraphics()
    else
        if connection then
            connection:Disconnect()
            connection = nil
        end

        restore()
    end
end)

Tabs.Desempenho:AddToggle("AFK", {
    Title = "Modo AFK de baixo consumo",
    Default = false
})

Tabs.Desempenho:AddButton({
    Title = "Restaurar gráficos",
    Callback = function()
        lowGraphics = false

        if connection then
            connection:Disconnect()
            connection = nil
        end

        restore()
        Options.LowGraphics:SetValue(false)
    end
})

--==================================================
-- SAVE E INTERFACE MANAGER
--==================================================

SaveManager:SetLibrary(Fluent)
InterfaceManager:SetLibrary(Fluent)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})

InterfaceManager:SetFolder("FluentScriptHub")
SaveManager:SetFolder("FluentScriptHub/specific-game")

InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)

--==================================================
-- ÍCONE FLUTUANTE
--==================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WorldFarmIcon"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local Button = Instance.new("ImageButton")
Button.Size = UDim2.fromOffset(60, 60)
Button.Position = UDim2.new(0, 15, 0.5, -30)
Button.BackgroundColor3 = Color3.new(0, 0, 0)
Button.Image = "rbxassetid://110071391795024"
Button.Visible = false
Button.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(1, 0)
Corner.Parent = Button

local Stroke = Instance.new("UIStroke")
Stroke.Thickness = 1.5
Stroke.Color = Color3.new(1, 1, 1)
Stroke.Parent = Button

local dragging = false
local dragInput
local dragStart
local startPosition
local moved = false

Button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        moved = false
        dragStart = input.Position
        startPosition = Button.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

Button.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart

        if math.abs(delta.X) > 5 or math.abs(delta.Y) > 5 then
            moved = true
        end

        Button.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

Button.Activated:Connect(function()
    if moved then
        moved = false
        return
    end

    if Window.Minimized then
        Window:Minimize()
    end
end)

task.spawn(function()
    while ScreenGui.Parent do
        Button.Visible = Window.Minimized == true
        task.wait(0.2)
    end
end)

--==================================================
-- INICIAR
--==================================================

Window:SelectTab(1)

task.spawn(function()
    task.wait(2)
    refresh()

    while task.wait(10) do
        refresh()
    end
end)

Fluent:Notify({
    Title = "World Farm",
    Content = "Interface carregada com sucesso!",
    Duration = 4
})

