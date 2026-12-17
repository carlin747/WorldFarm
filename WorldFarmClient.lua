
-- WorldFarmClient.lua
-- Cliente principal do WorldFarm

--==================================================
-- FLUENT
--==================================================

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
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--==================================================
-- REMOTES
--==================================================

local Remotes = ReplicatedStorage:WaitForChild("WorldFarmRemotes", 30)

if not Remotes then
    warn("[WorldFarm] WorldFarmRemotes não encontrado.")
    return
end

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
    Main = Window:AddTab({
        Title = "Main",
        Icon = "home"
    }),

    Teleporte = Window:AddTab({
        Title = "Teleporte",
        Icon = "map-pin"
    }),

    Farm = Window:AddTab({
        Title = "Farm",
        Icon = "swords"
    }),

    Desempenho = Window:AddTab({
        Title = "Desempenho",
        Icon = "gauge"
    }),

    Settings = Window:AddTab({
        Title = "Settings",
        Icon = "settings"
    })
}

local Options = Fluent.Options

--==================================================
-- DATA
--==================================================

local Data = {
    Islands = {},
    NPCs = {},
    Bosses = {},
    Tools = {},
    VFX = {},
    ToolVFX = {}
}

local Selected = {
    Island = nil,
    NPC = nil,
    Boss = nil,
    Tool = nil,
    Mult = {},
    VFX = nil,
    ToolVFX = nil
}

local Active = {
    Island = false,
    NPC = false,
    Boss = false,
    Click = false
}

local Search = {}

local function notify(title, content)
    Fluent:Notify({
        Title = title,
        Content = content,
        Duration = 3
    })
end

--==================================================
-- MAIN
--==================================================

Tabs.Main:AddParagraph({
    Title = "World Farm",
    Content = "Sistema de teleporte, ferramentas e desempenho."
})

Tabs.Main:AddParagraph({
    Title = "Informação",
    Content = "Entre no portal do jogo antes de utilizar as funções de farm."
})

Tabs.Main:AddButton({
    Title = "Atualizar dados",
    Callback = function()
        -- A função refresh será executada depois da sua definição.
        task.spawn(function()
            if _G.WorldFarmRefresh then
                _G.WorldFarmRefresh()
            end
        end)
    end
})

--==================================================
-- DATA REFRESH
--==================================================

local function refresh(silent)
    local success, result = pcall(function()
        return GetData:InvokeServer()
    end)

    if not success or type(result) ~= "table" then
        if not silent then
            notify("Erro", "Não foi possível carregar os dados.")
        end

        warn("[WorldFarm] Falha ao atualizar:", result)
        return false
    end

    for key in pairs(Data) do
        if type(result[key]) == "table" then
            Data[key] = result[key]
        else
            Data[key] = {}
        end
    end

    local function update(id, key)
        if Options[id] then
            Options[id]:SetValues(Data[key])
        end
    end

    update("Island", "Islands")
    update("NPC", "NPCs")
    update("Boss", "Bosses")
    update("Tool", "Tools")
    update("Mult", "Tools")
    update("VFX", "VFX")
    update("ToolVFX", "ToolVFX")

    if not silent then
        notify("World Farm", "Dados atualizados.")
    end

    return true
end

_G.WorldFarmRefresh = refresh

--==================================================
-- TELEPORT
--==================================================

local function teleport(category, targetName)
    if not targetName then
        return false
    end

    local success, result, message = pcall(function()
        return Teleport:InvokeServer(category, targetName)
    end)

    if not success then
        warn("[WorldFarm] Erro de teleporte:", result)
        return false
    end

    if not result then
        warn("[WorldFarm] Teleporte recusado:", message)
        return false
    end

    return true
end

--==================================================
-- SEARCH
--==================================================

local function addSearch(tab, id, title, dataKey, callback)
    Search[id] = ""

    tab:AddInput(id .. "Search", {
        Title = "Pesquisar " .. title,
        Placeholder = "Digite o nome...",
        Default = "",
        Finished = false
    })

    tab:AddDropdown(id, {
        Title = "Selecionar " .. title,
        Values = {},
        Multi = false
    })

    Options[id]:OnChanged(function(value)
        callback(value)
    end)

    Options[id .. "Search"]:OnChanged(function(value)
        Search[id] = string.lower(value or "")

        local filtered = {}

        for _, name in ipairs(Data[dataKey] or {}) do
            if string.find(
                string.lower(name),
                Search[id],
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
-- TELEPORTE: ILHAS
--==================================================

Tabs.Teleporte:AddButton({
    Title = "Atualizar ilhas",
    Callback = function()
        refresh(false)
    end
})

addSearch(
    Tabs.Teleporte,
    "Island",
    "Ilha",
    "Islands",
    function(value)
        Selected.Island = value
    end
)

Tabs.Teleporte:AddToggle("IslandToggle", {
    Title = "Teleporte automático",
    Default = false
})

Options.IslandToggle:OnChanged(function(value)
    Active.Island = value

    if value then
        task.spawn(function()
            while Active.Island do
                if Selected.Island then
                    teleport("Island", Selected.Island)
                end

                task.wait(2)
            end
        end)
    end
end)

--==================================================
-- FARM: NPC
--==================================================

Tabs.Farm:AddParagraph({
    Title = "Farm NPC",
    Content = "NPCs encontrados na pasta SpawnEnemy."
})

addSearch(
    Tabs.Farm,
    "NPC",
    "NPC",
    "NPCs",
    function(value)
        Selected.NPC = value
    end
)

Tabs.Farm:AddToggle("NPCToggle", {
    Title = "Teleporte automático para NPC",
    Default = false
})

Options.NPCToggle:OnChanged(function(value)
    Active.NPC = value

    if value then
        task.spawn(function()
            while Active.NPC do
                if Selected.NPC then
                    teleport("NPC", Selected.NPC)
                end

                task.wait(2)
            end
        end)
    end
end)

--==================================================
-- FARM: BOSS
--==================================================

Tabs.Farm:AddParagraph({
    Title = "Farm Boss",
    Content = "Bosses encontrados na pasta Summons."
})

addSearch(
    Tabs.Farm,
    "Boss",
    "Boss",
    "Bosses",
    function(value)
        Selected.Boss = value
    end
)

Tabs.Farm:AddToggle("BossToggle", {
    Title = "Teleporte automático para Boss",
    Default = false
})

Options.BossToggle:OnChanged(function(value)
    Active.Boss = value

    if value then
        task.spawn(function()
            while Active.Boss do
                if Selected.Boss then
                    teleport("Boss", Selected.Boss)
                end

                task.wait(2)
            end
        end)
    end
end)

--==================================================
-- TOOLS
--==================================================

local function getTool(name)
    if not name then
        return nil
    end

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

    return nil
end

local function equipTool(name)
    local tool = getTool(name)
    local character = Player.Character

    local humanoid = character
        and character:FindFirstChildOfClass("Humanoid")

    if tool and humanoid and tool.Parent ~= character then
        humanoid:EquipTool(tool)
    end

    return tool
end

--==================================================
-- AUTO CLICK
--==================================================

Tabs.Farm:AddToggle("AutoClick", {
    Title = "Auto Click",
    Default = false
})

Options.AutoClick:OnChanged(function(value)
    Active.Click = value

    if value then
        task.spawn(function()
            while Active.Click do
                local tool = equipTool(Selected.Tool)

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

--==================================================
-- AUTO SKILL
--==================================================

Tabs.Farm:AddToggle("AutoSkill", {
    Title = "Auto Skill",
    Default = false
})

Options.AutoSkill:OnChanged(function(value)
    if value then
        notify(
            "Auto Skill",
            "Aguardando integração com os remotes reais de Skills."
        )

        task.defer(function()
            Options.AutoSkill:SetValue(false)
        end)
    end
end)

--==================================================
-- SETTINGS: TOOLS
--==================================================

Tabs.Settings:AddButton({
    Title = "Atualizar ferramentas",
    Callback = function()
        refresh(false)
    end
})

Tabs.Settings:AddInput("ToolSearch", {
    Title = "Pesquisar Tool",
    Placeholder = "Digite o nome...",
    Default = "",
    Finished = false
})

Tabs.Settings:AddDropdown("Tool", {
    Title = "Selecionar Tool principal",
    Values = {},
    Multi = false
})

Options.Tool:OnChanged(function(value)
    Selected.Tool = value
end)

Options.ToolSearch:OnChanged(function(value)
    local filtered = {}
    local query = string.lower(value or "")

    for _, name in ipairs(Data.Tools) do
        if string.find(string.lower(name), query, 1, true) then
            table.insert(filtered, name)
        end
    end

    Options.Tool:SetValues(filtered)
end)

Tabs.Settings:AddDropdown("Mult", {
    Title = "Mult Tools",
    Values = {},
    Multi = true,
    Default = {}
})

Options.Mult:OnChanged(function(value)
    Selected.Mult = value or {}
end)

--==================================================
-- SETTINGS: VFX
--==================================================

Tabs.Settings:AddParagraph({
    Title = "VFX",
    Content = "Efeitos encontrados em ReplicatedStorage.VFX."
})

Tabs.Settings:AddInput("VFXSearch", {
    Title = "Pesquisar VFX",
    Placeholder = "Nome do efeito...",
    Default = "",
    Finished = false
})

Tabs.Settings:AddDropdown("VFX", {
    Title = "Selecionar VFX",
    Values = {},
    Multi = false
})

Options.VFX:OnChanged(function(value)
    Selected.VFX = value
end)

Options.VFXSearch:OnChanged(function(value)
    local filtered = {}
    local query = string.lower(value or "")

    for _, name in ipairs(Data.VFX) do
        if string.find(string.lower(name), query, 1, true) then
            table.insert(filtered, name)
        end
    end

    Options.VFX:SetValues(filtered)
end)

Tabs.Settings:AddDropdown("ToolVFX", {
    Title = "VFX correspondente à Tool",
    Values = {},
    Multi = false
})

Options.ToolVFX:OnChanged(function(value)
    Selected.ToolVFX = value
end)

--==================================================
-- DESEMPENHO
--==================================================

local lowGraphics = false
local originals = {}
local graphicsConnection

local originalShadows = Lighting.GlobalShadows
local originalFog = Lighting.FogEnd

local function saveProperty(object, property)
    originals[object] = originals[object] or {}

    if originals[object][property] ~= nil then
        return
    end

    local success, value = pcall(function()
        return object[property]
    end)

    if success then
        originals[object][property] = value
    end
end

local function optimize(object)
    if object:IsA("ParticleEmitter")
        or object:IsA("Trail")
        or object:IsA("Beam")
        or object:IsA("Fire")
        or object:IsA("Smoke")
        or object:IsA("Sparkles") then

        saveProperty(object, "Enabled")

        pcall(function()
            object.Enabled = false
        end)
    end

    if object:IsA("BasePart") then
        saveProperty(object, "Material")
        saveProperty(object, "CastShadow")

        pcall(function()
            object.Material = Enum.Material.SmoothPlastic
            object.CastShadow = false
        end)
    end
end

local function restoreGraphics()
    for object, properties in pairs(originals) do
        if object and object.Parent then
            for property, value in pairs(properties) do
                pcall(function()
                    object[property] = value
                end)
            end
        end
    end

    originals = {}

    Lighting.GlobalShadows = originalShadows
    Lighting.FogEnd = originalFog
end

local function activateLowGraphics()
    for _, object in ipairs(game:GetDescendants()) do
        optimize(object)
    end

    Lighting.GlobalShadows = false
    Lighting.FogEnd = 100000

    if graphicsConnection then
        graphicsConnection:Disconnect()
    end

    graphicsConnection = game.DescendantAdded:Connect(function(object)
        if lowGraphics then
            optimize(object)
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
        if graphicsConnection then
            graphicsConnection:Disconnect()
            graphicsConnection = nil
        end

        restoreGraphics()
    end
end)

Tabs.Desempenho:AddButton({
    Title = "Restaurar gráficos",
    Callback = function()
        lowGraphics = false

        if graphicsConnection then
            graphicsConnection:Disconnect()
            graphicsConnection = nil
        end

        restoreGraphics()
        Options.LowGraphics:SetValue(false)
    end
})

Tabs.Desempenho:AddToggle("AFK", {
    Title = "Modo AFK",
    Default = false
})

Options.AFK:OnChanged(function(value)
    if value then
        notify("AFK", "A rotina AFK ainda não foi configurada.")

        task.defer(function()
            Options.AFK:SetValue(false)
        end)
    end
end)

--==================================================
-- SAVE MANAGER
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
-- FLOATING ICON
--==================================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "WorldFarmIcon"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = PlayerGui

local Button = Instance.new("ImageButton")
Button.Name = "OpenButton"
Button.Size = UDim2.fromOffset(60, 60)
Button.Position = UDim2.new(0, 15, 0.5, -30)
Button.BackgroundColor3 = Color3.new(0, 0, 0)
Button.Image = "rbxassetid://110071391795024"
Button.Visible = false
Button.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(1, 0)
Corner.Parent = Button

local dragging = false
local dragStart
local startPosition

Button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = Button.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then

        local delta = input.Position - dragStart

        Button.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        dragging = false
    end
end)

Button.Activated:Connect(function()
    if Window.Minimized then
        Window:Minimize()
    end
end)

--==================================================
-- INITIALIZATION
--==================================================

Window:SelectTab(1)

task.spawn(function()
    task.wait(2)

    refresh(true)

    while task.wait(15) do
        refresh(true)
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        Button.Visible = Window.Minimized == true
    end
end)

Fluent:Notify({
    Title = "World Farm",
    Content = "Interface carregada.",
    Duration = 4
})

print("[WorldFarm] Cliente iniciado.")
