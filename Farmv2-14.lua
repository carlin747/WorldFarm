if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(5)

-- mensagens no console desligadas; para depurar um erro, apague a linha abaixo
local function warn() end

--==================================================
-- 1. BIBLIOTECAS E SERVIÇOS
--==================================================
local function Carregar(Url)
    local Erro
    for Tentativa = 1, 5 do
        local Ok, Resultado = pcall(function()
            return loadstring(game:HttpGet(Url))()
        end)
        if Ok and Resultado then return Resultado end
        Erro = Resultado
        warn("Falha ao baixar, tentativa " .. Tentativa .. ":", Erro)
        task.wait(Tentativa * 2 + math.random())
    end
    error("Não foi possível baixar a interface: " .. tostring(Erro))
end

local Fluent = Carregar("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua")
local SaveManager = Carregar("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua")

-- avisos na tela desligados (do script, da interface e do salvamento)
Fluent.Notify = function() end

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local Player = Players.LocalPlayer

-- espera no máximo 10 s; se a pasta não existir (cópia do jogo), segue sem travar
local function Esperar(Raiz, ...)
    for _, Nome in ipairs({ ... }) do
        Raiz = Raiz and Raiz:WaitForChild(Nome, 10)
    end
    if not Raiz then warn("Pasta não encontrada:", table.concat({ ... }, ".")) end
    return Raiz
end

local DropFolder = Esperar(Workspace, "Runtime", "Drop")
local ItemsFolder = Esperar(RS, "VFX", "Visuals", "ItemModels", "Items")
local Inventory = Esperar(RS, "Network", "RemoteFunctions", "Inventory")

--==================================================
-- 2. IDIOMA E UTILITÁRIOS
--==================================================
local ArquivoIdioma = "WorldFarm_idioma.txt"
local Idioma = "Português"
pcall(function()
    if isfile(ArquivoIdioma) then Idioma = readfile(ArquivoIdioma) end
end)

local function T(Pt, En)
    return Idioma == "English" and En or Pt
end

local function Notificar(Titulo, Texto)
    Fluent:Notify({ Title = Titulo, Content = Texto, Duration = 3 })
end

local function GetHumanoid()
    local Char = Player.Character
    return Char and Char:FindFirstChildOfClass("Humanoid")
end

local function GetMyRoot()
    local Char = Player.Character
    return Char and Char:FindFirstChild("HumanoidRootPart")
end

local function GetRoot(Model)
    if not Model then return nil end
    if Model:IsA("BasePart") then return Model end
    return (Model:IsA("Model") and Model.PrimaryPart)
        or Model:FindFirstChild("HumanoidRootPart")
        or Model:FindFirstChildWhichIsA("BasePart", true)
end

local function Mover(Root, CF)
    Root.AssemblyLinearVelocity = Vector3.zero
    Root.AssemblyAngularVelocity = Vector3.zero
    Root.CFrame = CF
end

local function Orbitar(Root, Centro, Angulo, Raio, Altura)
    local Alvo = Centro + Vector3.new(math.cos(Angulo) * Raio, Altura, math.sin(Angulo) * Raio)
    Mover(Root, CFrame.lookAt(Alvo, Centro))
end

-- Estado compartilhado entre as partes
local Estado = { PegandoBau = false, FarmDungeon = false, Boss = false }

local function EstaNaDungeon()
    local Run = Player:GetAttribute("DungeonRun")
    return Run ~= nil and Run ~= ""
end

-- Busca uma sequência de pastas: Buscar(Workspace, "World", "Map")
local function Buscar(Raiz, ...)
    for _, Nome in ipairs({ ... }) do
        Raiz = Raiz and Raiz:FindFirstChild(Nome)
    end
    return Raiz
end

local function Posicao(Obj)
    if not Obj then return nil end
    if Obj:IsA("BasePart") then return Obj.Position end
    if Obj:IsA("Model") then return Obj:GetPivot().Position end
    local Parte = Obj:FindFirstChildWhichIsA("BasePart", true)
    return Parte and Parte.Position
end

-- Nomes sem repetição, em ordem alfabética
local function Nomes(Lista)
    local Saida, Vistos = {}, {}
    for _, Obj in ipairs(Lista) do
        if not Vistos[Obj.Name] then
            Vistos[Obj.Name] = true
            table.insert(Saida, Obj.Name)
        end
    end
    table.sort(Saida)
    return Saida
end

-- se uma parte der erro, as outras abas continuam carregando
local function Secao(Nome, Montar)
    local Ok, Erro = xpcall(Montar, debug.traceback)
    if not Ok then
        warn("Erro na parte " .. Nome .. ":", Erro)
        Notificar("WorldFarm", "Erro: " .. Nome)
    end
end

--==================================================
-- 3. JANELA E ABAS
--==================================================
local Window = Fluent:CreateWindow({
    Title = "WorldFarm",
    SubTitle = "Slaman - v12",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Inicio = Window:AddTab({ Title = T("Início", "Home"), Icon = "home" }),
    Farm = Window:AddTab({ Title = "Farmzin", Icon = "box" }),
    Bosses = Window:AddTab({ Title = "Bosses", Icon = "skull" }),
    Teleport = Window:AddTab({ Title = "Teleport", Icon = "map-pin" }),
    Dungeon = Window:AddTab({ Title = "Farm Dungeon", Icon = "castle" }),
    Webhook = Window:AddTab({ Title = "Webhook", Icon = "send" }),
    Config = Window:AddTab({ Title = T("Configurações", "Settings"), Icon = "settings" })
}

-- Ícone flutuante
Secao("Ícone", function()
    local Botao = Instance.new("ImageButton")
    Botao.Name = "OpenInterface"
    Botao.Size = UDim2.fromOffset(55, 55)
    Botao.Position = UDim2.new(0, 20, 0.5, -27)
    Botao.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    Botao.BorderSizePixel = 0
    Botao.Image = "rbxthumb://type=Asset&id=110130741609463&w=420&h=420"
    Botao.ScaleType = Enum.ScaleType.Fit
    Botao.Visible = false
    Botao.ZIndex = 10000
    Botao.Parent = Fluent.GUI
    Instance.new("UICorner", Botao).CornerRadius = UDim.new(0, 12)
    local Borda = Instance.new("UIStroke", Botao)
    Borda.Color = Color3.fromRGB(255, 255, 255)
    Borda.Thickness = 2

    local Arrastando, Inicio, Origem = false, nil, nil

    Botao.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1
            or Input.UserInputType == Enum.UserInputType.Touch then
            Arrastando, Inicio, Origem = true, Input.Position, Botao.Position
            Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End then Arrastando = false end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(Input)
        if Arrastando and (Input.UserInputType == Enum.UserInputType.MouseMovement
            or Input.UserInputType == Enum.UserInputType.Touch) then
            local D = Input.Position - Inicio
            Botao.Position = UDim2.new(Origem.X.Scale, Origem.X.Offset + D.X,
                Origem.Y.Scale, Origem.Y.Offset + D.Y)
        end
    end)

    Botao.Activated:Connect(function()
        if Window.Minimized then Window:Minimize() end
    end)

    task.spawn(function()
        while not Fluent.Unloaded do
            Botao.Visible = Window.Minimized
            task.wait(0.1)
        end
    end)
end)

--==================================================
-- 4. INÍCIO (idioma, tema e autosave)
--==================================================
local AutoSave = false
Secao("Início", function()
    Tabs.Inicio:AddDropdown("Idioma", {
        Title = T("Idioma", "Language"),
        Values = { "Português", "English" },
        Default = Idioma,
        Callback = function(Value)
            if Value == Idioma then return end
            pcall(writefile, ArquivoIdioma, Value)
            Notificar("WorldFarm", "Execute o script novamente / Run the script again")
        end
    })

    Tabs.Inicio:AddDropdown("Tema", {
        Title = T("Tema", "Theme"),
        Values = Fluent.Themes,
        Default = "Dark",
        Callback = function(Value) Fluent:SetTheme(Value) end
    })

    Tabs.Inicio:AddToggle("AutoSave", {
        Title = "Auto Save",
        Description = T("Salva suas opções a cada 10 segundos", "Saves your options every 10 seconds"),
        Default = false,
        Callback = function(Value)
            local EstavaLigado = AutoSave
            AutoSave = Value
            -- a biblioteca chama isto também ao criar o toggle; só apaga se você desligar
            if EstavaLigado and not Value then
                -- tira o autoload para a opção desligada não voltar ligada
                pcall(function()
                    local Arquivo = "WorldFarm/settings/autoload.txt"
                    if isfile(Arquivo) and readfile(Arquivo) == "autosave" then delfile(Arquivo) end
                end)
            end
        end
    })

    -- configurações salvas: montadas aqui para o Início vir completo
    SaveManager:SetLibrary(Fluent)
    SaveManager:SetIgnoreIndexes({ "Idioma", "TP_Ilha", "TPAtivo_Ilha", "TP_Loja", "TPAtivo_Loja" })
    SaveManager:SetFolder("WorldFarm")
    SaveManager:BuildConfigSection(Tabs.Inicio)
    Window:SelectTab(1)
end)

--==================================================
-- 5. FARMZIN (NPC, baú, storage, servidor)
--==================================================
local ContarItens, NotificarGuardados -- o envio é definido na parte do Webhook
local Avisar = function() end -- também definido no Webhook

ContarItens = function()
    local Contagem = {}
    local function Contar(Container)
        if not Container then return end
        for _, Tool in ipairs(Container:GetChildren()) do
            if Tool:IsA("Tool") and ItemsFolder and ItemsFolder:FindFirstChild(Tool.Name) then
                Contagem[Tool.Name] = (Contagem[Tool.Name] or 0) + 1
            end
        end
    end
    Contar(Player:FindFirstChild("Backpack"))
    Contar(Player.Character)
    return Contagem
end

Secao("Farmzin", function()
    -- FARM DE NPC (voa e gira em volta, como na Dungeon)
    local Selecionado, FarmNPC = nil, false
    local Inimigo, ProximaBusca, Angulo = nil, 0, 0

    local function Spawns()
        local Pasta = Buscar(Workspace, "Spawns", "SpawnEnemy")
        return Pasta and Pasta:GetChildren() or {}
    end

    local function Vivo(Model)
        local Hum = Model and Model.Parent and Model:FindFirstChildOfClass("Humanoid")
        return Hum ~= nil and Hum.Health > 0
    end

    local function MaisPerto(Lista, Origem)
        local Melhor, Menor = nil, math.huge
        for _, Obj in ipairs(Lista) do
            local Pos = Posicao(Obj)
            if Pos and (Pos - Origem).Magnitude < Menor then
                Melhor, Menor = Obj, (Pos - Origem).Magnitude
            end
        end
        return Melhor
    end

    -- só NPCs: personagens de jogadores são ignorados
    local function ProcurarInimigo(Origem)
        local Lista = {}
        for _, Obj in ipairs(Workspace:GetDescendants()) do
            if Obj:IsA("Model") and Obj.Name == Selecionado and Vivo(Obj)
                and not Players:GetPlayerFromCharacter(Obj) then
                table.insert(Lista, Obj)
            end
        end
        return MaisPerto(Lista, Origem)
    end

    RunService.Heartbeat:Connect(function(Delta)
        if not FarmNPC or not Selecionado or Estado.PegandoBau or Estado.Boss
            or Estado.FarmDungeon then return end

        local Root, Hum = GetMyRoot(), GetHumanoid()
        if not Root or not Hum or Hum.Health <= 0 then return end

        if (not Vivo(Inimigo) or Inimigo.Name ~= Selecionado) and os.clock() >= ProximaBusca then
            ProximaBusca = os.clock() + 1
            Inimigo = ProcurarInimigo(Root.Position)
        end

        local Centro
        if Vivo(Inimigo) and Inimigo.Name == Selecionado then
            Centro = Posicao(Inimigo)
        else
            -- nenhum vivo: espera no ponto de spawn mais próximo
            local Pontos = {}
            for _, Ponto in ipairs(Spawns()) do
                if Ponto.Name == Selecionado then table.insert(Pontos, Ponto) end
            end
            Centro = Posicao(MaisPerto(Pontos, Root.Position))
        end

        if Centro then
            Angulo += 1.5 * Delta
            Orbitar(Root, Centro, Angulo, 18, 20)
        end
    end)

    local ListaNPC = Tabs.Farm:AddDropdown("NPCSelecionado", {
        Title = T("Selecionar NPC", "Select NPC"),
        Values = Nomes(Spawns()),
        Callback = function(Value)
            Selecionado, Inimigo, ProximaBusca = Value, nil, 0
        end
    })

    Tabs.Farm:AddButton({
        Title = T("Atualizar lista de NPC", "Refresh NPC list"),
        Callback = function() ListaNPC:SetValues(Nomes(Spawns())) end
    })

    Tabs.Farm:AddToggle("FarmNPC", {
        Title = "Farm NPC",
        Default = false,
        Callback = function(Value) FarmNPC = Value end
    })

    local AutoChest, ChestRunning = false, false
    local AutoStorage, StorageRunning, Guardando = false, false, false
    local TrocarAtivo, GuardouItem = false, false
    local TempoSemBau = 5

    local function FindChest()
        for Numero = 1, 18 do
            local Chest = DropFolder and DropFolder:FindFirstChild(tostring(Numero))
            local Prompt = Chest and Chest:FindFirstChildWhichIsA("ProximityPrompt", true)
            if Prompt and Prompt.Enabled then
                Prompt.RequiresLineOfSight = false
                return Chest, Prompt
            end
        end
    end

    local function Coletado(Chest, Prompt)
        return not Chest.Parent or not Prompt.Parent or not Prompt.Enabled
    end

    local function ColetarBau(Chest, Prompt)
        local Char = Player.Character
        local Parte = GetRoot(Chest)
        if not Char or not Parte then return end

        Char:PivotTo(CFrame.new(Parte.Position + Vector3.new(0, 3, 0)))
        task.wait(0.5)

        for _ = 1, 5 do
            if not AutoChest or Coletado(Chest, Prompt) then return end

            pcall(function() Prompt:InputHoldBegin() end)
            task.wait(math.max(Prompt.HoldDuration, 0.1))
            pcall(function() Prompt:InputHoldEnd() end)

            local Inicio = os.clock()
            while AutoChest and not Coletado(Chest, Prompt) and os.clock() - Inicio < 1.5 do
                task.wait(0.1)
            end
            task.wait(0.5)
        end
    end

    local function StartAutoChest()
        if ChestRunning then return end
        ChestRunning = true

        task.spawn(function()
            while AutoChest do
                local Chest, Prompt = FindChest()
                if Chest then
                    Prompt.MaxActivationDistance = 100000
                    Estado.PegandoBau = true
                    local Ok, Erro = pcall(ColetarBau, Chest, Prompt)
                    if not Ok then warn("Erro Auto Chest:", Erro) end
                    Estado.PegandoBau = false
                else
                    task.wait(1)
                end
                task.wait(0.2)
            end
            Estado.PegandoBau = false
            ChestRunning = false
        end)
    end

    local function TrocarServidor()
        local Arquivo = "worldfarm_servidores.json"
        local Visitados = {}
        pcall(function()
            if isfile(Arquivo) then Visitados = HttpService:JSONDecode(readfile(Arquivo)) end
        end)

        if not table.find(Visitados, game.JobId) then table.insert(Visitados, game.JobId) end
        while #Visitados > 50 do table.remove(Visitados, 1) end
        pcall(function() writefile(Arquivo, HttpService:JSONEncode(Visitados)) end)

        local Ok, Dados = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(
                "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?limit=100"))
        end)
        if not Ok or not Dados.data then return warn("Não foi possível listar os servidores") end

        local ComVaga, Novos = {}, {}
        for _, Server in ipairs(Dados.data) do
            if Server.id ~= game.JobId and Server.playing < Server.maxPlayers then
                table.insert(ComVaga, Server.id)
                if not table.find(Visitados, Server.id) then table.insert(Novos, Server.id) end
            end
        end

        local Opcoes = #Novos > 0 and Novos or ComVaga
        if #Opcoes == 0 then return warn("Nenhum outro servidor com vaga") end

        local Sucesso, Erro = pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, Opcoes[math.random(#Opcoes)], Player)
        end)
        if not Sucesso then warn("Erro ao teleportar:", Erro) end
    end

    local function AutoStore()
        if Guardando or Estado.PegandoBau or not ItemsFolder or not Inventory then return end
        Guardando = true

        local Ok, Erro = xpcall(function()
            local Char = Player.Character or Player.CharacterAdded:Wait()
            local Hum = Char:WaitForChild("Humanoid")
            local Backpack = Player:WaitForChild("Backpack")
            local Antes = ContarItens()

            for _, Item in ipairs(ItemsFolder:GetChildren()) do
                if not AutoStorage or Estado.PegandoBau then break end

                local Tool = Backpack:FindFirstChild(Item.Name) or Char:FindFirstChild(Item.Name)
                if Tool and Tool:IsA("Tool") then
                    Hum:EquipTool(Tool)
                    task.wait(0.3)

                    if Estado.PegandoBau then
                        pcall(function() Hum:UnequipTools() end)
                        break
                    end

                    Inventory:InvokeServer("Add", Item.Name, 1)
                    task.wait(0.3)

                    if Tool.Parent ~= Backpack and Tool.Parent ~= Char then GuardouItem = true end
                end
            end

            if not Estado.PegandoBau then Inventory:InvokeServer("StoreAll") end
            task.wait(0.5)
            if Hum.Health > 0 and NotificarGuardados then NotificarGuardados(Antes) end
        end, debug.traceback)

        Guardando = false
        if not Ok then warn("Erro no AutoStorage:", Erro) end
    end

    local function StartAutoStorage()
        if StorageRunning then return end
        StorageRunning = true

        task.spawn(function()
            while AutoStorage do
                if not Estado.PegandoBau then
                    Estado.Guardando = true
                    AutoStore()
                    Estado.Guardando = false
                end

                if TrocarAtivo and GuardouItem and not Estado.PegandoBau and not FindChest() then
                    GuardouItem = false
                    task.wait(3)
                    TrocarServidor()
                end

                task.wait(2)
            end
            StorageRunning = false
        end)
    end

    Tabs.Farm:AddToggle("AutoChest", {
        Title = T("Auto Baú", "Auto Chest"),
        Description = T("Teleporta até os baús e coleta", "Teleports to chests and collects them"),
        Default = false,
        Callback = function(Value)
            AutoChest = Value
            if Value then StartAutoChest() else Estado.PegandoBau = false end
        end
    })

    Tabs.Farm:AddToggle("AutoStorage", {
        Title = "Auto Storage",
        Description = T("Guarda os itens no inventário", "Stores items in the inventory"),
        Default = false,
        Callback = function(Value)
            AutoStorage = Value
            if Value then StartAutoStorage() end
        end
    })

    Tabs.Farm:AddToggle("TrocarServidor", {
        Title = T("Trocar de servidor", "Server hop"),
        Description = T("Troca após guardar itens ou quando não há baú", "Hops after storing items or when there is no chest"),
        Default = false,
        Callback = function(Value)
            TrocarAtivo = Value
            GuardouItem = false
        end
    })

    task.spawn(function()
        local SemBauDesde = nil
        while true do
            if TrocarAtivo and AutoChest and not FindChest() then
                SemBauDesde = SemBauDesde or os.clock()
                if os.clock() - SemBauDesde >= TempoSemBau then
                    TrocarServidor()
                    SemBauDesde = os.clock()
                end
            else
                SemBauDesde = nil
            end
            task.wait(1)
        end
    end)
end)

--==================================================
-- 6. BOSSES
--==================================================
Secao("Bosses", function()
    -- Ajuste os nomes se forem diferentes no jogo (basta um trecho do nome)
    local Lista = { "Leviathor", "Krampus", "Sea-Pinning Pillar", "Stone Monkey" }
    local Ativos = {}
    local Escolhidos, FarmSelecionado = {}, false
    local VidaSegura, VidaRetorno = 50, 90
    local EmSeguranca = false
    local Angulo = 0
    local UltimoLeave, SaiuEm = 0, -100

    local function GetMap()
        local World = Workspace:FindFirstChild("World")
        return World and World:FindFirstChild("Map")
    end

    local Achados, UltimaBusca = {}, {}

    -- ignora maiúsculas, espaços, "_" e "-": "Stone_Monkey" = "Stone Monkey"
    local function Limpo(Texto)
        return (Texto:lower():gsub("[%s_%-]", ""))
    end

    local function Serve(Obj, Nome)
        if not Obj:IsA("Model") or not Limpo(Obj.Name):find(Limpo(Nome), 1, true) then return false end
        local Hum = Obj:FindFirstChildOfClass("Humanoid")
        return not Hum or Hum.Health > 0
    end

    local function EncontrarBoss(Nome)
        local Antigo = Achados[Nome]
        if Antigo and Antigo:IsDescendantOf(Workspace) and Serve(Antigo, Nome) then
            return GetRoot(Antigo)
        end

        -- procura no máximo uma vez por segundo, para não pesar
        if os.clock() - (UltimaBusca[Nome] or 0) < 1 then return nil end
        UltimaBusca[Nome] = os.clock()
        Achados[Nome] = nil

        -- 1º na pasta Summons
        local Summons = Buscar(Workspace, "World", "Map", "Boss Spawn", "Summons")
        for _, Obj in ipairs(Summons and Summons:GetDescendants() or {}) do
            if Serve(Obj, Nome) and GetRoot(Obj) then
                Achados[Nome] = Obj
                return GetRoot(Obj)
            end
        end

        -- 2º nas pastas de boss e de Natal, mesmo sem Humanoid
        for _, Pasta in pairs({
            Buscar(Workspace, "World", "Map", "Boss Spawn"),
            Buscar(Workspace, "World", "Christmas")
        }) do
            for _, Obj in ipairs(Pasta:GetDescendants()) do
                if Serve(Obj, Nome) and GetRoot(Obj) then
                    Achados[Nome] = Obj
                    return GetRoot(Obj)
                end
            end
        end

        -- 3º no resto do Workspace: só modelos vivos, sem jogadores e sem a loja
        local Loja = Buscar(Workspace, "World", "Map", "Shop")
        for _, Obj in ipairs(Workspace:GetDescendants()) do
            if Serve(Obj, Nome) and Obj:FindFirstChildOfClass("Humanoid")
                and not Players:GetPlayerFromCharacter(Obj)
                and not (Loja and Obj:IsDescendantOf(Loja)) and GetRoot(Obj) then
                Achados[Nome] = Obj
                return GetRoot(Obj)
            end
        end
    end

    -- primeiro os escolhidos no seletor; depois os toggles ligados
    local function Alvo()
        if FarmSelecionado then
            local Ordem = {}
            for Nome, Marcado in pairs(Escolhidos) do
                if Marcado then table.insert(Ordem, Nome) end
            end
            table.sort(Ordem)
            for _, Nome in ipairs(Ordem) do
                local Root = EncontrarBoss(Nome)
                if Root then return Root end
            end
        end
        for _, Nome in ipairs(Lista) do
            if Ativos[Nome] then
                local Root = EncontrarBoss(Nome)
                if Root then return Root end
            end
        end
    end

    local function PosicaoSegura()
        local Map = GetMap()
        local Ilhas = Map and Map:FindFirstChild("Island")
        local Ilha = Ilhas and Ilhas:FindFirstChild("Starter Island")
        if not Ilha or not Ilha:IsA("Model") then return nil end

        local CF, Size = Ilha:GetBoundingBox()
        return Vector3.new(CF.Position.X, CF.Position.Y + Size.Y / 2 + 20, CF.Position.Z)
    end

    RunService.Heartbeat:Connect(function(Delta)
        Estado.Boss = false
        if not next(Ativos) and not FarmSelecionado then
            EmSeguranca = false
            return
        end
        if Estado.PegandoBau then return end

        -- dentro da Dungeon, um boss com o toggle ligado interrompe
        local Urgente = nil
        if Estado.FarmDungeon and EstaNaDungeon() then
            for _, Nome in ipairs(Lista) do
                Urgente = Ativos[Nome] and EncontrarBoss(Nome)
                if Urgente then break end
            end
            if not Urgente then return end

            -- sai da partida primeiro; vai ao boss quando já estiver fora
            Estado.Boss = true
            if os.clock() - SaiuEm > 10 then
                Avisar("saida", "🚪 Saída da Dungeon", "Saindo da partida para ir a um boss")
            end
            SaiuEm = os.clock()
            if os.clock() - UltimoLeave >= 3 then
                UltimoLeave = os.clock()
                local Vote = Buscar(RS, "Dungeon", "Vote")
                if Vote then
                    pcall(function() Vote:FireServer("Leave") end)
                else
                    warn("Farm Boss: Dungeon.Vote não encontrado")
                end
            end
            return
        end

        local Root, Hum = GetMyRoot(), GetHumanoid()
        if not Root or not Hum or Hum.Health <= 0 or Hum.MaxHealth <= 0 then return end

        local Boss = Alvo()
        if not Boss then
            EmSeguranca = false
            -- dá tempo do boss carregar depois da saída, sem voltar ao portal
            Estado.Boss = os.clock() - SaiuEm < 10
            return
        end

        local Vida = Hum.Health / Hum.MaxHealth * 100
        if Vida <= VidaSegura then
            EmSeguranca = true
        elseif Vida >= VidaRetorno then
            EmSeguranca = false
        end

        if EmSeguranca then
            Estado.Boss = true
            local Pos = PosicaoSegura()
            if Pos then Mover(Root, CFrame.new(Pos)) end
            return
        end

        Estado.Boss = true
        Angulo += 1.5 * Delta
        Orbitar(Root, Boss.Position, Angulo, 8, 15)
    end)

    -- bosses que estão no mapa agora
    local function Aparecendo()
        local Summons = Buscar(Workspace, "World", "Map", "Boss Spawn", "Summons")
        local Models = {}
        if Summons then
            for _, Obj in ipairs(Summons:GetDescendants()) do
                if Obj:IsA("Model") and (Obj.Parent == Summons or Obj:FindFirstChildOfClass("Humanoid")) then
                    table.insert(Models, Obj)
                end
            end
        end
        return Nomes(Models)
    end

    local Seletor = Tabs.Bosses:AddDropdown("BossSelecionado", {
        Title = T("Selecionar Boss", "Select Boss"),
        Values = { table.unpack(Lista) },
        Multi = true,
        Default = {},
        Callback = function(Value) Escolhidos = Value or {} end
    })

    -- só acrescenta nomes novos; nenhum é removido
    local Conhecidos = { table.unpack(Lista) }

    Tabs.Bosses:AddButton({
        Title = "Refresh",
        Callback = function()
            for _, Nome in ipairs(Aparecendo()) do
                local Existe = false
                for _, Antigo in ipairs(Conhecidos) do
                    if Nome:lower():find(Antigo:lower(), 1, true) then Existe = true end
                end
                if not Existe then table.insert(Conhecidos, Nome) end
            end
            Seletor:SetValues(Conhecidos)
        end
    })

    Tabs.Bosses:AddToggle("FarmBossSelecionado", {
        Title = T("Farm Bosses selecionados", "Farm selected Bosses"),
        Default = false,
        Callback = function(Value) FarmSelecionado = Value end
    })

    for _, Nome in ipairs(Lista) do
        local Id = Nome == "Leviathor" and "AutoSafeOrbit" or ("Boss_" .. Nome:gsub(" ", ""))
        Tabs.Bosses:AddToggle(Id, {
            Title = Nome,
            Default = false,
            Callback = function(Value) Ativos[Nome] = Value or nil end
        })
    end

    Tabs.Bosses:AddButton({
        Title = T("Copiar estrutura dos Bosses", "Copy Boss structure"),
        Callback = function()
            local Linhas = {}
            for _, Pasta in pairs({
                Buscar(Workspace, "World", "Map", "Boss Spawn"),
                Buscar(Workspace, "World", "Christmas")
            }) do
                for _, Obj in ipairs(Pasta:GetDescendants()) do
                    if Obj:IsA("Model") and #Linhas < 200 then
                        table.insert(Linhas, Obj:GetFullName())
                    end
                end
            end
            if setclipboard then setclipboard(table.concat(Linhas, "\n")) end
        end
    })

    Tabs.Bosses:AddButton({
        Title = T("Verificar Bosses", "Check Bosses"),
        Callback = function()
            local Vistos = {}
            for _, Nome in ipairs(Lista) do
                UltimaBusca[Nome] = nil
                if EncontrarBoss(Nome) then table.insert(Vistos, Nome) end
            end
            Notificar("Bosses", #Vistos > 0 and table.concat(Vistos, ", ")
                or T("Nenhum boss encontrado", "No boss found"))
        end
    })

    Tabs.Bosses:AddSlider("SafeHealth", {
        Title = T("Vida para Zona Segura (%)", "Safe Zone Health (%)"),
        Default = 50, Min = 10, Max = 90, Rounding = 0,
        Callback = function(Value)
            VidaSegura = Value
            if VidaRetorno <= VidaSegura then VidaRetorno = math.min(VidaSegura + 10, 100) end
        end
    })

    Tabs.Bosses:AddSlider("ReturnHealth", {
        Title = T("Vida para Retornar (%)", "Return Health (%)"),
        Default = 90, Min = 20, Max = 100, Rounding = 0,
        Callback = function(Value)
            VidaRetorno = Value
            if VidaRetorno <= VidaSegura then VidaSegura = math.max(VidaRetorno - 10, 10) end
        end
    })
end)

--==================================================
-- TELEPORT (ilhas e NPC)
--==================================================
Secao("Teleport", function()
    local function Filhos(...)
        local Pasta = Buscar(Workspace, "World", "Map", ...)
        return Pasta and Pasta:GetChildren() or {}
    end

    local function Ilhas()
        return Filhos("Island")
    end

    -- se houver pastas dentro de Shop, lista o que está dentro delas
    local function Lojas()
        local Saida = {}
        for _, Obj in ipairs(Filhos("Shop")) do
            if Obj:IsA("Folder") then
                for _, Filho in ipairs(Obj:GetChildren()) do table.insert(Saida, Filho) end
            else
                table.insert(Saida, Obj)
            end
        end
        return Saida
    end

    local function Criar(Id, Titulo, Obter, Altura)
        local Escolha, Ligado = nil, false

        local function Ir()
            if not Ligado or not Escolha then return end
            for _, Obj in ipairs(Obter()) do
                if Obj.Name == Escolha then
                    local Pos = Posicao(Obj)
                    if Obj:IsA("Model") then
                        local CF, Size = Obj:GetBoundingBox()
                        if Id == "Ilha" then
                            Pos = CF.Position + Vector3.new(0, Size.Y / 2, 0)
                        end
                    end
                    local Root = GetMyRoot()
                    if Root and Pos then
                        Mover(Root, CFrame.new(Pos + Vector3.new(0, Altura, 0)))
                        return
                    end
                end
            end
            Notificar("Teleport", T("Destino não carregado", "Destination not loaded"))
        end

        local Lista = Tabs.Teleport:AddDropdown("TP_" .. Id, {
            Title = Titulo,
            Values = Nomes(Obter()),
            Callback = function(Value)
                Escolha = Value
                Ir()
            end
        })

        Tabs.Teleport:AddToggle("TPAtivo_" .. Id, {
            Title = "Teleport: " .. Titulo,
            Default = false,
            Callback = function(Value)
                Ligado = Value
                Ir()
            end
        })

        Tabs.Teleport:AddButton({
            Title = T("Atualizar: ", "Refresh: ") .. Titulo,
            Callback = function() Lista:SetValues(Nomes(Obter())) end
        })
    end

    Criar("Ilha", T("Selecionar Ilha", "Select Island"), Ilhas, 5)
    Criar("Loja", T("Selecionar NPC", "Select NPC"), Lojas, 3)
end)

--==================================================
-- 7. FARM DUNGEON
--==================================================
Secao("Farm Dungeon", function()
    local DungeonMode = "Normal"
    local SkipQuantidade, UsarSkipQuantidade = 1, false
    local WaveLimite, PausadoPorWave = 50, false
    local AutoModeDungeon, AutoSkipDungeon, RetornarDungeon = false, false, false
    local ModeLoopId, SkipLoopId, FarmLoopId = 0, 0, 0
    local OrbitConnection, OrbitAngle = nil, 0
    local OrbitHeight, OrbitRadius, OrbitSpeed = 20, 18, 1.5
    local DungeonTab = Tabs.Dungeon

    local function EnviarDungeonVote(...)
        local Folder = RS:FindFirstChild("Dungeon")
        local Vote = Folder and Folder:FindFirstChild("Vote")
        if not Vote then return false end

        local Args = table.pack(...)
        return (pcall(function()
            Vote:FireServer(table.unpack(Args, 1, Args.n))
        end))
    end

    local function GetDungeonRun()
        local RunName = Player:GetAttribute("DungeonRun")
        local Folder = RS:FindFirstChild("Dungeon")
        return RunName and Folder and Folder:FindFirstChild(tostring(RunName))
    end

    local function IrAtePortal()
        local Portal = Buscar(Workspace, "World", "Map", "Portal", "DungeonPortal")
        local Root = GetMyRoot()
        if not Portal or not Portal:IsA("BasePart") or not Root then
            warn("Farm Dungeon: portal ou personagem não encontrado")
            return false
        end

        local Prompt = Portal:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not Prompt or not Prompt.Enabled then
            warn("Farm Dungeon: botão do portal indisponível")
            return false
        end

        Mover(Root, Portal.CFrame * CFrame.new(0, 0, -4))
        task.wait(0.5)

        if typeof(fireproximityprompt) ~= "function" then return false end
        return (pcall(fireproximityprompt, Prompt))
    end

    -- centro do inimigo vivo mais próximo
    local function GetDungeonCenter()
        local Folder = Buscar(Workspace, "DungeonArena_1", "DungeonEnemies")
        local PlayerRoot = GetMyRoot()
        if not Folder or not PlayerRoot then return nil end

        local MelhorRoot, MenorDistancia = nil, math.huge
        for _, Enemy in ipairs(Folder:GetChildren()) do
            if Enemy:IsA("Model") then
                local Humanoid = Enemy:FindFirstChildOfClass("Humanoid")
                local EnemyRoot = GetRoot(Enemy)

                if EnemyRoot and (not Humanoid or Humanoid.Health > 0) then
                    local Distancia = (PlayerRoot.Position - EnemyRoot.Position).Magnitude
                    if Distancia < MenorDistancia then
                        MelhorRoot, MenorDistancia = EnemyRoot, Distancia
                    end
                end
            end
        end
        return MelhorRoot and MelhorRoot.Position or nil
    end

    local function PararDungeonOrbit()
        if OrbitConnection then
            OrbitConnection:Disconnect()
            OrbitConnection = nil
        end
    end

    local function IniciarDungeonOrbit()
        if OrbitConnection then return end

        OrbitConnection = RunService.Heartbeat:Connect(function(DeltaTime)
            if not Estado.FarmDungeon or PausadoPorWave or Estado.Boss or Estado.PegandoBau then
                return
            end

            local Root, Center = GetMyRoot(), GetDungeonCenter()
            if not Root or not Center then return end

            OrbitAngle += OrbitSpeed * DeltaTime
            Orbitar(Root, Center, OrbitAngle, OrbitRadius, OrbitHeight)
        end)
    end

    local function IniciarFarmDungeon()
        FarmLoopId += 1
        local MeuId = FarmLoopId

        task.spawn(function()
            while Estado.FarmDungeon and MeuId == FarmLoopId do
                if Estado.Boss then
                    warn("Farm Dungeon: pausado pelo farm de Boss")
                    PararDungeonOrbit()
                    task.wait(1)
                elseif EstaNaDungeon() then
                    IniciarDungeonOrbit()
                    task.wait(1)
                else
                    PararDungeonOrbit()

                    if IrAtePortal() then
                        local Timeout = os.clock() + 15
                        while Estado.FarmDungeon and MeuId == FarmLoopId
                            and not EstaNaDungeon() and os.clock() < Timeout do
                            task.wait(0.25)
                        end
                    else
                        task.wait(3)
                    end
                end
            end
        end)
    end

    DungeonTab:AddDropdown("DungeonMode", {
        Title = T("Modo da Dungeon", "Dungeon Mode"),
        Values = { "Normal", "Infinity", "Nightmare", "NightmareInfinity" },
        Default = DungeonMode,
        Callback = function(Value) DungeonMode = Value end
    })

    DungeonTab:AddToggle("AutoModeDungeon", {
        Title = "Auto Mode",
        Default = false,
        Callback = function(Value)
            AutoModeDungeon = Value
            ModeLoopId += 1
            if not Value then return end
            local MeuId = ModeLoopId

            task.spawn(function()
                local UltimoRun, UltimaFase = nil, nil
                local PrecisaEnviar, UltimoEnvio = true, 0

                while AutoModeDungeon and MeuId == ModeLoopId do
                    local Run = GetDungeonRun()

                    if not Run then
                        UltimoRun, UltimaFase = nil, nil
                        PrecisaEnviar, UltimoEnvio = true, 0
                    else
                        local Fase = Run:GetAttribute("Phase")

                        if Run ~= UltimoRun then
                            UltimoRun, UltimaFase = Run, Fase
                            PrecisaEnviar, UltimoEnvio = true, 0
                        end

                        if Fase == "Result" then
                            PrecisaEnviar = true
                        elseif UltimaFase == "Result" then
                            PrecisaEnviar, UltimoEnvio = true, 0
                        end

                        UltimaFase = Fase
                        local ModoAceito = Run:GetAttribute("Mode")

                        if PrecisaEnviar or ModoAceito ~= DungeonMode then
                            if os.clock() - UltimoEnvio >= 3 then
                                EnviarDungeonVote(DungeonMode)
                                UltimoEnvio = os.clock()
                            end
                            if ModoAceito == DungeonMode then PrecisaEnviar = false end
                        end
                    end

                    task.wait(0.25)
                end
            end)
        end
    })

    DungeonTab:AddDropdown("DungeonSkipAmount", {
        Title = T("Quantidade de Skip", "Skip Amount"),
        Values = { "1", "10", "100" },
        Default = tostring(SkipQuantidade),
        Callback = function(Value) SkipQuantidade = tonumber(Value) or 1 end
    })

    DungeonTab:AddToggle("UsarSkipQuantidade", {
        Title = T("Usar Quantidade de Skip", "Use Skip Amount"),
        Default = false,
        Callback = function(Value) UsarSkipQuantidade = Value end
    })

    DungeonTab:AddToggle("AutoSkipDungeon", {
        Title = "Auto Skip",
        Default = false,
        Callback = function(Value)
            AutoSkipDungeon = Value
            SkipLoopId += 1
            if not Value then return end
            local MeuId = SkipLoopId

            task.spawn(function()
                while AutoSkipDungeon and MeuId == SkipLoopId do
                    local Run = GetDungeonRun()
                    if Run and Run:GetAttribute("CanSkip") and not PausadoPorWave then
                        EnviarDungeonVote("Skip", UsarSkipQuantidade and SkipQuantidade or 1)
                    end
                    task.wait(1)
                end
            end)
        end
    })

    DungeonTab:AddToggle("RetornarDungeon", {
        Title = T("Retornar automaticamente", "Auto Retry"),
        Default = false,
        Callback = function(Value) RetornarDungeon = Value end
    })

    DungeonTab:AddDropdown("DungeonWaveLimite", {
        Title = T("Parar depois da wave", "Stop after wave"),
        Values = { "10", "20", "30", "40", "50", "60", "70", "80", "90", "100" },
        Default = tostring(WaveLimite),
        Callback = function(Value) WaveLimite = tonumber(Value) or WaveLimite end
    })

    DungeonTab:AddInput("DungeonWaveCustom", {
        Title = T("Wave personalizada", "Custom wave"),
        Default = "",
        Placeholder = "Ex: 250",
        Numeric = true,
        Finished = true,
        Callback = function(Value)
            local Numero = tonumber(Value)
            if Numero and Numero >= 1 then
                WaveLimite = math.floor(Numero)
                Notificar("Farm Dungeon", "Wave limite: " .. WaveLimite)
            end
        end
    })

    task.spawn(function()
        local UltimoRetry = 0
        while true do
            local Run = GetDungeonRun()
            local Wave = Run and tonumber(Run:GetAttribute("Wave"))
            PausadoPorWave = Wave ~= nil and Wave > WaveLimite

            if RetornarDungeon and Run and Run:GetAttribute("Phase") == "Result"
                and not Estado.Boss and os.clock() - UltimoRetry >= 5 then
                EnviarDungeonVote("Retry")
                UltimoRetry = os.clock()
            end
            task.wait(1)
        end
    end)

    DungeonTab:AddToggle("FarmDungeon", {
        Title = "Farm Dungeon",
        Description = T("farmzinho apenas", "farm only"),
        Default = false,
        Callback = function(Value)
            Estado.FarmDungeon = Value
            if Value then
                IniciarFarmDungeon()
            else
                FarmLoopId += 1
                PararDungeonOrbit()
            end
        end
    })
end)

--==================================================
-- 8. WEBHOOK
--==================================================
Secao("Webhook", function()
    local URL, Ativo, MonitorId = "", false, 0
    local Request = request or http_request or (syn and syn.request)
    local Cores = { itens = 0x2ECC71, inventario = 0x3498DB, teste = 0xF1C40F, desconexao = 0xE74C3C,
        boss = 0x9B59B6, saida = 0xE67E22, resultado = 0x1ABC9C,
        morte = 0x7F8C8D, reconexao = 0x2ECC71, status = 0x3498DB }

    -- banner: mesma imagem do ícone flutuante
    -- o Discord não abre rbxassetid, então pede ao Roblox o link da imagem
    local BannerId = "110130741609463"
    local BannerUrl = nil

    local function Banner()
        if not BannerUrl then
            pcall(function()
                local Dados = HttpService:JSONDecode(game:HttpGet(
                    "https://thumbnails.roblox.com/v1/assets?assetIds=" .. BannerId
                    .. "&size=420x420&format=Png"))
                local Item = Dados.data and Dados.data[1]
                if Item and Item.state == "Completed" then BannerUrl = Item.imageUrl end
            end)
        end
        return BannerUrl and { url = BannerUrl } or nil
    end

    local function Enviar(Tipo, Titulo, Mensagem)
        if not Ativo or URL == "" or not Request then return false end

        local Body = HttpService:JSONEncode({
            embeds = { {
                author = { name = "👤 " .. Player.DisplayName .. " (@" .. Player.Name .. ")" },
                title = Titulo,
                description = string.sub(Mensagem, 1, 4000),
                color = Cores[Tipo],
                image = Banner(),
                footer = { text = "WorldFarm" },
                timestamp = DateTime.now():ToIsoDate()
            } }
        })

        for Tentativa = 1, 3 do
            local Ok, Res = pcall(Request, {
                Url = URL, Method = "POST",
                Headers = { ["Content-Type"] = "application/json" },
                Body = Body
            })
            local Status = Ok and Res and Res.StatusCode
            if Status and Status >= 200 and Status < 300 then return true end
            warn("Falha no Webhook:", Status or Res)
            task.wait(Tentativa * 2)
        end
        return false
    end

    -- avisa quando o Roblox mostra a mensagem de desconexão ou de expulsão
    local Avisado = false

    game:GetService("GuiService").ErrorMessageChanged:Connect(function(Mensagem)
        if Avisado or not Ativo or not Mensagem or Mensagem == "" then return end
        Avisado = true
        pcall(writefile, "WorldFarm_caiu.txt", "1") -- para avisar quando voltar
        Enviar("desconexao", T("Desconectado", "Disconnected"), Mensagem)
    end)

    local Guardados = 0
    local Comecou = os.clock()

    Avisar = function(Tipo, Titulo, Mensagem)
        task.spawn(Enviar, Tipo, Titulo, Mensagem)
    end

    -- avisos de boss, resultado, morte, reconexão e status
    task.spawn(function()
        local BossesAvisados = {}
        local ResultadoAvisado, MorteAvisada = nil, nil
        local UltimoStatus = os.clock()
        local IntervaloStatus = 30 * 60

        while not Fluent.Unloaded do
            if Ativo and URL ~= "" then
                local Caiu = false
                pcall(function() Caiu = isfile("WorldFarm_caiu.txt") end)
                if Caiu then
                    pcall(delfile, "WorldFarm_caiu.txt")
                    Avisar("reconexao", "🔄 Reconectado", "O script voltou a abrir depois da queda")
                end

                local Summons = Buscar(Workspace, "World", "Map", "Boss Spawn", "Summons")
                for _, Nome in ipairs({ "Leviathor", "Krampus", "Sea-Pinning Pillar", "Stone Monkey" }) do
                    local Presente = false
                    for _, Obj in ipairs(Summons and Summons:GetDescendants() or {}) do
                        if Obj:IsA("Model") and Obj.Name:lower():find(Nome:lower(), 1, true) then
                            Presente = true
                            break
                        end
                    end
                    if Presente and not BossesAvisados[Nome] then
                        Avisar("boss", "👹 Boss apareceu", "**" .. Nome .. "** está no mapa")
                    end
                    BossesAvisados[Nome] = Presente
                end

                local RunName = Player:GetAttribute("DungeonRun")
                local Pasta = RS:FindFirstChild("Dungeon")
                local Run = RunName and Pasta and Pasta:FindFirstChild(tostring(RunName))
                if Run and Run:GetAttribute("Phase") == "Result" then
                    if ResultadoAvisado ~= Run then
                        ResultadoAvisado = Run
                        Avisar("resultado", "🏰 Fim da Dungeon",
                            "Wave: **" .. tostring(Run:GetAttribute("Wave") or "?")
                            .. "**\nModo: **" .. tostring(Run:GetAttribute("Mode") or "?") .. "**")
                    end
                else
                    ResultadoAvisado = nil
                end

                local Hum = GetHumanoid()
                if Hum and Hum.Health <= 0 and MorteAvisada ~= Player.Character then
                    MorteAvisada = Player.Character
                    Avisar("morte", "💀 Você morreu", "O personagem foi derrotado")
                end

                if os.clock() - UltimoStatus >= IntervaloStatus then
                    UltimoStatus = os.clock()
                    local Minutos = math.floor((os.clock() - Comecou) / 60)
                    Avisar("status", "📊 Status do farm",
                        "⏱️ Rodando há **" .. Minutos .. " min**\n📥 Itens guardados: **" .. Guardados .. "**")
                end
            end
            task.wait(2)
        end
    end)

    NotificarGuardados = function(Antes)
        local Depois, Linhas = ContarItens(), {}
        for Nome, Qtd in pairs(Antes) do
            local N = Qtd - (Depois[Nome] or 0)
            if N > 0 then
                Guardados += N
                table.insert(Linhas, "📥 **" .. Nome .. "** x" .. N)
            end
        end
        if #Linhas > 0 then
            Enviar("itens", T("Itens guardados", "Items stored"), table.concat(Linhas, "\n"))
        end
    end

    local function Monitorar()
        MonitorId += 1
        local Meu = MonitorId
        task.spawn(function()
            local Anterior, Personagem = {}, Player.Character
            while Ativo and Meu == MonitorId do
                local Char, Hum = Player.Character, GetHumanoid()
                if Hum and Hum.Health > 0 then
                    if Char ~= Personagem then
                        Personagem = Char
                        task.wait(5)
                    else
                        local Atual, Linhas = ContarItens(), {}
                        for Nome, Qtd in pairs(Atual) do
                            local N = Qtd - (Anterior[Nome] or 0)
                            if N > 0 then table.insert(Linhas, "📦 +" .. N .. " **" .. Nome .. "**") end
                        end
                        if #Linhas == 0 or Enviar("inventario", T("Inventário", "Inventory"), table.concat(Linhas, "\n")) then
                            Anterior = Atual
                        end
                    end
                end
                task.wait(3)
            end
        end)
    end

    Tabs.Webhook:AddInput("DiscordWebhookURL", {
        Title = T("URL do Webhook", "Webhook URL"),
        Default = "",
        Placeholder = "https://discord.com/api/webhooks/...",
        Finished = true,
        Callback = function(Value) URL = string.match(Value, "^%s*(.-)%s*$") end
    })

    Tabs.Webhook:AddToggle("WebhookEnabled", {
        Title = T("Ativar Webhook", "Enable Webhook"),
        Default = false,
        Callback = function(Value)
            Ativo = Value
            MonitorId += 1
            if not Value then return end
            if not Request then
                Ativo = false
                return Notificar("Webhook", T("Requisição HTTP indisponível", "HTTP request unavailable"))
            end
            Monitorar()
        end
    })

    Tabs.Webhook:AddButton({
        Title = T("Testar Webhook", "Test Webhook"),
        Callback = function()
            local Ok = Enviar("teste", T("Teste de conexão", "Connection test"), "OK!")
            Notificar("Webhook", Ok and T("Mensagem enviada!", "Message sent!")
                or T("Falha: ative e confira a URL", "Failed: enable it and check the URL"))
        end
    })
end)

--==================================================
-- 9. CONFIGURAÇÕES (tools, skills, gráfico, auto execute)
--==================================================
Secao("Configurações", function()
    local Tab = Tabs.Config
    -- as seções aparecem na ordem em que são criadas
    local Conexao = Tab:AddSection(T("Conexão", "Connection"))
    local SecTool = Tab:AddSection("Tool")
    local SecSkills = Tab:AddSection("Skills")
    local SecRenascer = Tab:AddSection(T("Ao renascer", "On respawn"))
    local SecDesempenho = Tab:AddSection(T("Desempenho", "Performance"))

    -- AUTO RECONNECT
    local Reconectar, Reconectando, LinkVIP = false, false, ""

    local function Voltar()
        local Codigo = LinkVIP:match("privateServerLinkCode=([%w%-_]+)")
        if Codigo then
            -- entrar por link depende do executor permitir
            local Ok, Erro = pcall(function()
                game:GetService("ExperienceService"):LaunchExperience({
                    placeId = game.PlaceId,
                    linkCode = Codigo
                })
            end)
            if not Ok then warn("Não foi possível usar o link VIP:", Erro) end
        else
            local Ok, Erro = pcall(function()
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Player)
            end)
            if not Ok then warn("Erro ao reconectar:", Erro) end
        end
    end

    game:GetService("GuiService").ErrorMessageChanged:Connect(function(Mensagem)
        if not Reconectar or Reconectando or not Mensagem or Mensagem == "" then return end

        -- falha de teleporte não é desconexão
        local Ok, Tipo = pcall(function()
            return game:GetService("GuiService"):GetErrorType()
        end)
        if Ok and tostring(Tipo):find("Teleport") then return end

        Reconectando = true
        task.spawn(function()
            local Tentativa = 0
            while Reconectar do
                task.wait(10)
                if not Reconectar then break end
                Tentativa += 1
                warn("Auto Reconnect: tentativa " .. Tentativa)

                -- limpa a tentativa que falhou, senão a próxima pode ser ignorada
                pcall(function() TeleportService:TeleportCancel() end)
                task.wait(1)

                -- cada tentativa roda separada: se uma travar, o ciclo continua
                task.spawn(Voltar)
            end
            Reconectando = false
        end)
    end)

    -- ANTI-AFK: responde quando o Roblox avisa que você está parado
    local AntiAFK = false

    Player.Idled:Connect(function(TempoParado)
        -- só age depois de 10 minutos parado (600 segundos)
        if not AntiAFK or TempoParado < 600 then return end
        local Ok, Erro = pcall(function()
            local VirtualUser = game:GetService("VirtualUser")
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
        if not Ok then warn("Anti-AFK:", Erro) end
    end)

    Conexao:AddToggle("AntiAFK", {
        Title = "Anti-AFK",
        Description = T("Evita a expulsão por inatividade", "Prevents the idle kick"),
        Default = false,
        Callback = function(Value) AntiAFK = Value end
    })

    Conexao:AddToggle("AutoReconnect", {
        Title = "Auto Reconnect",
        Description = T("Volta ao jogo se desconectar", "Rejoins if disconnected"),
        Default = false,
        Callback = function(Value) Reconectar = Value end
    })

    Conexao:AddInput("LinkServidorVIP", {
        Title = T("Link do servidor VIP", "VIP server link"),
        Default = "",
        Placeholder = "...?privateServerLinkCode=...",
        Finished = true,
        Callback = function(Value)
            LinkVIP = Value:match("^%s*(.-)%s*$")
            if LinkVIP ~= "" and not LinkVIP:match("privateServerLinkCode=") then
                Notificar("Auto Reconnect", T("Link sem privateServerLinkCode", "Link has no privateServerLinkCode"))
            end
        end
    })
    local Selecionada, AutoEquip, EquipRodando = nil, false, false

    local Dropdown = SecTool:AddDropdown("ToolSelector", {
        Title = T("Selecione sua Tool", "Select your Tool"),
        Values = {},
        Multi = false,
        Callback = function(Value) Selecionada = Value end
    })

    local function Atualizar()
        local Tools, Vistas = {}, {}
        local function Buscar(Container)
            if not Container then return end
            for _, Obj in ipairs(Container:GetChildren()) do
                if Obj:IsA("Tool") and not Vistas[Obj.Name] then
                    Vistas[Obj.Name] = true
                    table.insert(Tools, Obj.Name)
                end
            end
        end
        Buscar(Player:FindFirstChild("Backpack"))
        Buscar(Player.Character)
        table.sort(Tools)
        Dropdown:SetValues(Tools)
    end

    local function Equipar()
        local Hum = GetHumanoid()
        local Backpack = Player:FindFirstChild("Backpack")
        local Tool = Selecionada and Backpack and Backpack:FindFirstChild(Selecionada)
        if Hum and Hum.Health > 0 and Tool and Tool:IsA("Tool") then Hum:EquipTool(Tool) end
    end

    SecTool:AddButton({ Title = "Refresh", Callback = Atualizar })
    SecTool:AddButton({ Title = T("Equipar Tool selecionada", "Equip selected Tool"), Callback = Equipar })

    SecTool:AddToggle("AutoEquip", {
        Title = T("Auto Equipar", "Auto Equip"),
        Default = false,
        Callback = function(Value)
            AutoEquip = Value
            if not Value or EquipRodando then return end
            EquipRodando = true
            task.spawn(function()
                while AutoEquip do
                    if not Estado.Guardando then Equipar() end
                    task.wait(1)
                end
                EquipRodando = false
            end)
        end
    })

    Atualizar()

    -- Skills
    local Teclas = { "Z", "X", "C", "V", "B", "N", "M" }
    local Ligadas = {}
    local TeclaRenascer, RenascerAtiva = "Z", false

    local function PodeUsar()
        local Hum = GetHumanoid()
        return Hum ~= nil and Hum.Health > 0 and not UserInputService:GetFocusedTextBox()
    end

    local function Apertar(Nome)
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode[Nome], false, game)
        task.wait(0.2)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode[Nome], false, game)
    end

    -- Auto Click: ativa a Tool na mão, sem simular mouse ou toque,
    -- então não clica no chat nem nos botões da tela
    local AutoClick, ClickId = false, 0

    SecSkills:AddToggle("AutoClick", {
        Title = "Auto Click",
        Description = T("Usa a Tool equipada", "Uses the equipped Tool"),
        Default = false,
        Callback = function(Value)
            AutoClick = Value
            ClickId += 1
            if not Value then return end
            local Meu = ClickId

            task.spawn(function()
                while AutoClick and Meu == ClickId and not Fluent.Unloaded do
                    local Char = Player.Character
                    local Tool = Char and Char:FindFirstChildOfClass("Tool")

                    if Tool and PodeUsar() and not Estado.Guardando then
                        Tool:Activate()
                    end
                    task.wait(0.15)
                end
            end)
        end
    })

    for _, Tecla in ipairs(Teclas) do
        SecSkills:AddToggle("AutoSkill_" .. Tecla, {
            Title = "Auto " .. Tecla,
            Default = false,
            Callback = function(Value) Ligadas[Tecla] = Value end
        })
    end

    SecRenascer:AddDropdown("SkillRenascerTecla", {
        Title = T("Skill ao renascer", "Respawn skill"),
        Values = Teclas,
        Default = TeclaRenascer,
        Callback = function(Value) TeclaRenascer = Value end
    })

    SecRenascer:AddToggle("SkillRenascerAtiva", {
        Title = T("Ativar skill ao renascer", "Use skill on respawn"),
        Default = false,
        Callback = function(Value) RenascerAtiva = Value end
    })

    task.spawn(function()
        while true do
            for _, Tecla in ipairs(Teclas) do
                if Ligadas[Tecla] and not (RenascerAtiva and Tecla == TeclaRenascer) and PodeUsar() then
                    Apertar(Tecla)
                    task.wait(0.2)
                end
            end
            task.wait(1)
        end
    end)

    -- depois de morrer e renascer: equipa a Tool e usa a skill uma única vez
    local Tentativas = 1

    task.spawn(function()
        -- já começa armada: usa ao executar o script, assim que houver Tool
        local Restam, Morreu, Proxima = Tentativas, false, os.clock() + 2
        while not Fluent.Unloaded do
            local Char, Hum = Player.Character, GetHumanoid()
            -- só conta morte: trocar de personagem ao transformar não reinicia
            if Hum and Hum.Health <= 0 then
                Morreu, Restam = true, 0
            elseif Morreu and Hum then
                Morreu, Restam, Proxima = false, Tentativas, os.clock() + 10
            end

            if Restam > 0 and RenascerAtiva and os.clock() >= Proxima and PodeUsar() then
                if Selecionada and not Char:FindFirstChild(Selecionada) then
                    Equipar()
                    task.wait(1)
                end

                if Player.Character == Char and PodeUsar() and Char:FindFirstChildOfClass("Tool") then
                    -- guardado fora do script: duas cópias abertas não apertam em seguida
                    local Global = getgenv and getgenv() or _G
                    local Vida = Player.Character
                    if Global.WorldFarmSkillEm ~= Vida then
                        Global.WorldFarmSkillEm = Vida
                        warn("Skill ao renascer: apertando " .. TeclaRenascer)
                        Apertar(TeclaRenascer)
                    end
                    Restam -= 1
                    Proxima = os.clock() + 10
                end
            end
            task.wait(0.5)
        end
    end)

    -- Gráfico
    local Reduzido, Originais = false, {}

    local function Definir(Obj, Prop, Valor)
        local Ok, Original = pcall(function() return Obj[Prop] end)
        if not Ok then return end
        Originais[Obj] = Originais[Obj] or {}
        if Originais[Obj][Prop] == nil then Originais[Obj][Prop] = Original end
        pcall(function() Obj[Prop] = Valor end)
    end

    local function Otimizar(Obj)
        if not Reduzido then return end
        if Obj:IsA("ParticleEmitter") or Obj:IsA("Trail") or Obj:IsA("Beam") or Obj:IsA("Fire")
            or Obj:IsA("Smoke") or Obj:IsA("Sparkles") or Obj:IsA("PostEffect") then
            Definir(Obj, "Enabled", false)
        end
        if Obj:IsA("BasePart") then
            Definir(Obj, "CastShadow", false)
            Definir(Obj, "Reflectance", 0)
            Definir(Obj, "Material", Enum.Material.SmoothPlastic)
        end
        if Obj:IsA("Decal") or Obj:IsA("Texture") then Definir(Obj, "Transparency", 1) end
        if Obj:IsA("MeshPart") then Definir(Obj, "RenderFidelity", Enum.RenderFidelity.Performance) end
    end

    Workspace.DescendantAdded:Connect(Otimizar)
    Lighting.DescendantAdded:Connect(Otimizar)

    SecDesempenho:AddToggle("DiminuiGrafico", {
        Title = T("Diminuir gráfico", "Low graphics"),
        Default = false,
        Callback = function(Value)
            Reduzido = Value
            if Value then
                Definir(Lighting, "GlobalShadows", false)
                Definir(Lighting, "EnvironmentDiffuseScale", 0)
                Definir(Lighting, "EnvironmentSpecularScale", 0)
                local Terrain = Workspace:FindFirstChildOfClass("Terrain")
                if Terrain then Definir(Terrain, "Decoration", false) end
                for _, Raiz in ipairs({ Workspace, Lighting }) do
                    for i, Obj in ipairs(Raiz:GetDescendants()) do
                        Otimizar(Obj)
                        if i % 100 == 0 then task.wait() end
                    end
                end
            else
                for Obj, Props in pairs(Originais) do
                    for Prop, Original in pairs(Props) do
                        pcall(function() Obj[Prop] = Original end)
                    end
                end
                Originais = {}
            end
        end
    })

    -- Auto Execute
    local NaFila = false
    local Fila = queue_on_teleport or (syn and syn.queue_on_teleport)

    Conexao:AddToggle("AutoExecute", {
        Title = "Auto Execute",
        Description = T("Reabre o script após trocar de servidor", "Reopens the script after server hop"),
        Default = false,
        Callback = function(Value)
            if not Value or NaFila then return end
            if not Fila then
                return Notificar("Auto Execute", T("Executor sem queue_on_teleport", "No queue_on_teleport"))
            end
            NaFila = true
            Fila([[
                if not game:IsLoaded() then game.Loaded:Wait() end
                task.wait(5)
                loadstring(game:HttpGet("https://raw.githubusercontent.com/carlin747/WorldFarm/main/Farmv2"))()
            ]])
        end
    })
end)

--==================================================
-- 10. SALVAMENTO E AUTOLOAD (tudo na aba Início)
--==================================================

task.defer(function()
    task.wait(1)
    local TemAutoload = isfile("WorldFarm/settings/autoload.txt")
    SaveManager:LoadAutoloadConfig()

    if TemAutoload then
        task.wait(1)
        Window:Minimize()
    end

    while not Fluent.Unloaded do
        task.wait(10)
        if AutoSave and SaveManager:Save("autosave") then
            pcall(writefile, "WorldFarm/settings/autoload.txt", "autosave")
        end
    end
end)
