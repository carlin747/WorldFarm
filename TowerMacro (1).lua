--[[
    TowerMacro | Anime Guardians
    Os textos que começam com -- são comentários: não executam e não aparecem na Gui.

    PARA MUDAR VALORES: procure o bloco "ALTERAR AQUI", logo abaixo.

    ÍNDICE
      0. ALTERAR AQUI (cor do embed e tempos de espera)
      1. Carregamento (biblioteca, módulos e configuração)
      2. Janela e abas
      3. Funções do jogo (usadas por várias abas)
      4. ABA INÍCIO
      5. ABA MACRO
      6. ABA DISCORD
      7. ABA CÓDIGOS
      8. ABA AJUSTES
      9. Finalização
]]

--==================================================================
-- 0. ALTERAR AQUI  (só mude os números depois do sinal =)
--==================================================================

local AlterarAqui = {
    CorEmbedMacro    = 0x2ECC71, -- cor do embed do Enviar ao Discord (verde)
    EsperaReplay     = 1,        -- segundos depois do fim antes de pedir o Replay/Next
    EsperaRecompensa = 6,        -- máximo de segundos esperando as recompensas aparecerem
    EsperaWebhook    = 15,       -- máximo de segundos que o Replay espera o webhook sair
}

--==================================================================
-- 1. CARREGAMENTO
--==================================================================

if not game:IsLoaded() then game.Loaded:Wait() end

-- se a Gui já estiver aberta, mantém ela ativa e não cria outra
-- o script não escreve nada no console (F9)
local function warn() end
local function print() end

local Genv = (getgenv and getgenv()) or _G
local Antiga = Genv.TowerMacro
if Antiga and not Antiga.Unloaded then
    if Antiga.Themes then return end -- já está aberta com a Fluent
    pcall(function() Antiga:Destroy() end) -- fecha a interface antiga
end
if Genv.TowerCarregando and os.clock() - Genv.TowerCarregando < 20 then return end
Genv.TowerCarregando = os.clock()

-- Fluent original + temas extras (cores definidas aqui)
local Extras, NomesExtras = {}, {}
for Nome, Cores in ([[
AMOLED=000000 080808 121212 707070 ffffff 919191
Crimson=160a0d 230f13 34161c dc374b fff0f2 b4878e
Cyberpunk=0d0c1c 17132b 241b3a ff41be f5f0ff a591be
Dracula=181620 242130 312c40 9d6fe0 f8f8f2 aaa5b9
Emerald=091612 11241d 193328 1f9e64 ebfaf2 8cb49e
Gold=19150c 292212 3a2f19 b88a2a fff8e1 b9a578
Ocean=0a131d 11202f 192f41 1f88b0 ebf9ff 8cafc3
Sunset=1e1016 30181e 412027 d9603f fff2eb c3968c
Snow=e1e5ec f5f7fa d5dbe6 55739b 1c222d 646e7d
Orange=1d120a 2e1c0f 3e2714 c96a1c fff6e8 be9b78
Amber=1e1709 30250d 423211 b98408 fff9e1 c3aa73
Galaxy=0d0c1d 191631 262044 6e69eb f2f0ff 9b96c3
Aurora=0a1819 112727 1a3735 25997c ebfff9 8cbeb4
RoseGold=1d1316 2f1e22 41292d b4746a fff5f2 be9b96
Sapphire=0a111f 111c31 192944 417deb eef5ff 91aacd
Neon=0c1214 141e20 1d2b2d 169c60 f0fff8 91b9aa
Blood=18080b 270c11 371117 a5192d ffeef0 af7d84
]]):gmatch("(%a+)=([%x ]+)") do
    local C = {}
    for Hex in Cores:gmatch("%x+") do table.insert(C, Color3.fromHex(Hex)) end
    local Fundo, Painel, Item, Destaque, Texto, Apagado = table.unpack(C)
    local T = {
        Name = Nome, Accent = Destaque, Text = Texto, SubText = Apagado, Hover = Apagado, HoverChange = 0.07,
        AcrylicMain = Fundo, AcrylicBorder = Item, AcrylicGradient = ColorSequence.new(Fundo, Fundo),
        AcrylicNoise = 1, TitleBarLine = Item, Tab = Apagado, Element = Apagado, ElementTransparency = 0.88,
        ElementBorder = Fundo, InElementBorder = Item, ToggleSlider = Apagado, ToggleToggled = Fundo,
        SliderRail = Apagado, DropdownFrame = Apagado, DropdownHolder = Painel, DropdownBorder = Item,
        DropdownOption = Apagado, Keybind = Apagado, Input = Apagado, InputFocused = Fundo,
        InputIndicator = Apagado, Dialog = Painel, DialogHolder = Fundo, DialogHolderLine = Item,
        DialogButton = Painel, DialogButtonBorder = Item, DialogBorder = Item, DialogInput = Item,
        DialogInputLine = Apagado,
    }
    Extras[Nome] = T
    table.insert(NomesExtras, Nome)
end
Genv.CoresExtras, Genv.CoresNomes = Extras, NomesExtras

local Fonte = game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/download/1.1.0/main.lua")
local Marca = "Names={'Dark','Darker','Light','Aqua','Amethyst','Rose'}}"
local Inicio, Fim = Fonte:find(Marca, 1, true)
if Inicio then -- registra os temas extras dentro da Fluent
    Fonte = Fonte:sub(1, Fim)
        .. " local G=(getgenv and getgenv()) or _G for _,n in ipairs(G.CoresNomes) do af[n]=G.CoresExtras[n] table.insert(af.Names,n) end "
        .. Fonte:sub(Fim + 1)
end
-- cria a tela no PlayerGui: assim as abas continuam montando depois dos require do jogo
local CoreParent = "Parent=i:IsStudio()and j.PlayerGui or game:GetService'CoreGui'"
local De, Ate = Fonte:find(CoreParent, 1, true)
if De then Fonte = Fonte:sub(1, De - 1) .. "ResetOnSpawn=false,Parent=j.PlayerGui" .. Fonte:sub(Ate + 1) end
local Fluent = loadstring(Fonte)()

local AoFechar, Flutuante = {}, nil
function Fluent:OnUnload(Fn) table.insert(AoFechar, Fn) end
local Destruir = Fluent.Destroy
function Fluent:Destroy()
    self.Unloaded = true
    for _, Fn in ipairs(AoFechar) do pcall(Fn) end
    if Flutuante then Flutuante:Destroy() end
    Destruir(self)
end

-- ajustes para os elementos da Fluent funcionarem com este script
local function Adaptar(Alvo)
    local P = {}
    local Vazio = { SetValue = function() end, SetValues = function() end, SetTitle = function() end }
    local function Criar(Nome, Montar)
        local Ok, R = pcall(Montar)
        if Ok then return R end
        warn("[TowerMacro] erro em " .. tostring(Nome) .. ": " .. tostring(R))
        return Vazio
    end
    function P:AddToggle(Id, Info)
        local Original, Ultimo = Info.Callback, false
        local Copia = table.clone(Info)
        Copia.Default = Info.Default == true
        Copia.Callback = function(V)
            if V == Ultimo then return end -- só avisa quando muda
            Ultimo = V
            if Original then task.defer(Original, V) end
        end
        return Criar(Id, function() return Alvo:AddToggle(Id, Copia) end)
    end
    function P:AddInput(Id, Info)
        local Copia = table.clone(Info)
        Copia.Finished = false -- salva enquanto digita (bom no celular)
        return Criar(Id, function() return Alvo:AddInput(Id, Copia) end)
    end
    function P:AddDropdown(Id, Info)
        if not Info.Multi then return Criar(Id, function() return Alvo:AddDropdown(Id, Info) end) end
        -- a Fluent espera { nome = true }; entregar a lista salva misturava os dois formatos
        local Marcados = {}
        for Chave, Valor in pairs(Info.Default or {}) do
            if type(Valor) == "string" then Marcados[Valor] = true
            elseif Valor then Marcados[Chave] = true end
        end
        local Copia = table.clone(Info)
        Copia.Default = {}
        local Lista = Criar(Id, function() return Alvo:AddDropdown(Id, Copia) end)
        Lista:SetValue(Marcados)
        return Lista
    end
    function P:AddButton(Info) return Criar(Info.Title, function() return Alvo:AddButton(Info) end) end
    function P:AddSection(Nome) return Adaptar(Alvo:AddSection(Nome)) end
    return P
end
Genv.TowerMacro = Fluent -- marca já aqui, para não abrir duas cópias

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Player = Players.LocalPlayer

local Falhas = {} -- motivo de cada módulo que não carregou
local function Modulo(...)
    local Obj = RS
    for _, Nome in ipairs({ ... }) do
        Obj = Obj and Obj:WaitForChild(Nome, 10)
    end
    local Ler = getthreadidentity or getidentity
    local Definir = setthreadidentity or setidentity
    local Nivel = Ler and Ler()
    local Ok, Resultado = pcall(require, Obj)
    if Definir and Nivel then pcall(Definir, Nivel) end
    if not Ok then
        local Nome = select(select("#", ...), ...)
        Falhas[Nome] = tostring(Resultado)
        warn("[TowerMacro] " .. Nome .. " não carregou: " .. tostring(Resultado))
    end
    return Ok and Resultado or nil
end

local Blink = Modulo("Network", "BlinkClient")
local Gameplay = Modulo("Features", "GamePlay", "Client", "ClientGameplay")
local GameState = Modulo("Core", "State", "GameState")
local MatchState = Modulo("Features", "GamePlay", "Shared", "MatchStateShared")
local GameObject = Modulo("Features", "Agent", "Shared", "Data", "GameObject")
local UserSave = Modulo("Features", "Save", "Client", "UserSave")
local Owned = Modulo("Features", "Save", "Shared", "Owned")
local UnitConfig = Modulo("Configs", "UnitConfig")
local Sala = Modulo("Features", "GamePlay", "Client", "RoomClient")
local Catalogo = Modulo("Features", "GamePlay", "Shared", "StageCatalog")
local Lugar = Modulo("Core", "PlaceID")

---------------------------------------------------------------- salvamento automático

local ArquivoConfig = "tower_config.json"
local Config = { Macros = {}, Atual = nil, URL = "", Slot = "1",
    Start = false, Repetir = false, Votar = true, Proximo = false, AutoUpgrade = false, Avisar = false, Grafico = false,
    Mapa = nil, Dificuldade = nil, AutoChallenger = false, AutoElemental = false, AutoDoors = false, AutoStartSala = false, Reconectar = false, AutoQuests = false, LobbyId = nil, AutoExecute = false, ColocarAtivo = false }

local Leu = pcall(function()
    for Chave, Valor in pairs(HttpService:JSONDecode(readfile(ArquivoConfig))) do Config[Chave] = Valor end
end)
if not Leu then -- config com problema: guarda uma cópia antes de salvar outra
    pcall(function() writefile(ArquivoConfig .. ".bak", readfile(ArquivoConfig)) end)
end
Config.Apagados = Config.Apagados or {}
-- recoloca na lista os macros que existem em arquivo
pcall(function()
    for _, Caminho in ipairs(listfiles("")) do
        local Nome = Caminho:match("tower_macro_([^/\\]+)%.json$")
        if Nome and not Config.Apagados[Nome] and not table.find(Config.Macros, Nome) then table.insert(Config.Macros, Nome) end
    end
end)

-- "Ativar macro" fica salvo: só o jogador desliga
Config.AutoDetectMacros = Config.AutoDetectMacros or {}
if Config.AutoDetectIniciar then Config.Start = false end

-- a reprodução roda com "Ativar macro" OU com o "Iniciar" do Auto Detect
local function Ligado() return Config.Start or Config.AutoDetectIniciar end

local function Salvar()
    pcall(function() writefile(ArquivoConfig, HttpService:JSONEncode(Config)) end)
end
Salvar()

---------------------------------------------------------------- auto execute

-- abre a Gui sozinha depois de trocar de servidor, só com o toggle "Auto Execute" ligado
local function ArmarAutoExecute()
    local NaFila = queue_on_teleport or (syn and syn.queue_on_teleport)
    if not NaFila then return false end
    if Genv.TowerFila then return true end -- já está armado neste servidor
    Genv.TowerFila = true
    -- o código confere o arquivo salvo na hora: se o toggle foi desligado, não abre
    NaFila([[
        if not game:IsLoaded() then game.Loaded:Wait() end
        local Ok, Config = pcall(function()
            return game:GetService("HttpService"):JSONDecode(readfile("tower_config.json"))
        end)
        if not (Ok and Config.AutoExecute) then return end
        if isfile and isfile("TowerMacro.lua") then
            loadstring(readfile("TowerMacro.lua"))()
        else
            loadstring(game:HttpGet("https://raw.githubusercontent.com/carlin747/WorldFarm/refs/heads/main/TowerMacro.lua"))()
        end
    ]])
    return true
end
if Config.AutoExecute then ArmarAutoExecute() end

--==================================================================
-- 2. JANELA E ABAS
--==================================================================

local Tela = workspace.CurrentCamera.ViewportSize
local Window = Fluent:CreateWindow({
    Title = "TowerMacro", SubTitle = "Anime Guardians | Slaman",
    TabWidth = 130, Size = UDim2.fromOffset(math.min(580, Tela.X - 20), math.min(460, Tela.Y - 40)),
    Acrylic = false, Theme = "Dark", MinimizeKey = Enum.KeyCode.RightControl,
})
local CriarAba = Window.AddTab
Window.AddTab = function(Janela, Info) return Adaptar(CriarAba(Janela, Info)) end

-- botão flutuante para esconder/mostrar (celular)
Flutuante = Instance.new("ScreenGui")
Flutuante.Name, Flutuante.ResetOnSpawn, Flutuante.DisplayOrder = "TowerMacroBotao", false, 999999
local Botao = Instance.new("TextButton")
Botao.Position, Botao.Size = UDim2.fromOffset(12, 90), UDim2.fromOffset(46, 46)
Botao.BackgroundColor3, Botao.TextColor3 = Color3.fromRGB(30, 30, 36), Color3.new(1, 1, 1)
Botao.Text, Botao.TextSize, Botao.Font = "TM", 16, Enum.Font.GothamBold -- aparece se o ícone falhar
Botao.Parent = Flutuante
Instance.new("UICorner", Botao)
local Icone = Instance.new("ImageLabel")
Icone.Size, Icone.BackgroundTransparency = UDim2.fromScale(1, 1), 1
Icone.Image = "rbxthumb://type=Asset&id=110130741609463&w=420&h=420"
Icone.Parent = Botao
Instance.new("UICorner", Icone)
task.spawn(function()
    for _ = 1, 20 do
        if Icone.IsLoaded then Botao.Text = "" break end
        task.wait(0.5)
    end
end)
Botao.Activated:Connect(function() Window:Minimize() end)
-- fica acima das telas do jogo; se o executor não deixar, usa o PlayerGui
local Ok = pcall(function() Flutuante.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not Ok then Flutuante.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end

local TabInicio = Window:AddTab({ Title = "Início", Icon = "home" })
local TabMacro = Window:AddTab({ Title = "Macro", Icon = "play" })
local TabDiscord = Window:AddTab({ Title = "Discord", Icon = "send" })
local TabCodigos = Window:AddTab({ Title = "Códigos", Icon = "gift" })
local TabAjustes = Window:AddTab({ Title = "Ajustes", Icon = "settings" })

Window:SelectTab(1) -- mostra o conteúdo sem esperar o resto carregar

-- só estes aparecem na tela: importar, gravar, Discord e códigos
local function Notificar(Texto)
    Fluent:Notify({ Title = "Macro", Content = Texto, Duration = 4 })
end

-- os demais avisos ficam só no console (F9)
local function Aviso(Texto)
    warn("[TowerMacro] " .. tostring(Texto))
end

local Montou, ErroMontagem = xpcall(function()

-- o PlaceID do jogo pode não ter isLobby: nesse caso usa isGamePlay
local function NoLobby()
    local Ok, R = pcall(function()
        if Lugar.isLobby then return Lugar.isLobby() end
        return not Lugar.isGamePlay()
    end)
    return Ok and R == true
end

-- se uma parte falhar, mostra o erro e as outras abas continuam carregando
local function Parte(Nome, Montar)
    local Ok, Erro = pcall(Montar)
    if not Ok then
        warn(Nome .. ": " .. tostring(Erro))
        Aviso("Erro em " .. Nome .. ": " .. tostring(Erro))
    end
end

-- cria um toggle que fica salvo no arquivo de configuração
-- toggle que faz a ação uma vez e desliga sozinho
local function Acao(Onde, Id, Info)
    local Toggle, Ocupado = nil, false
    Toggle = Onde:AddToggle(Id, {
        Title = Info.Title, Description = Info.Description, Default = false,
        Callback = function(V)
            if not V or Ocupado then return end
            Ocupado = true
            task.spawn(function()
                local Ok, Erro = pcall(Info.Callback)
                if not Ok then warn("[Macro] " .. tostring(Erro)) end
                task.wait(0.3)
                Ocupado = false
                Toggle:SetValue(false)
            end)
        end
    })
    return Toggle
end

local function Opcao(Onde, Id, Titulo, Extra)
    Onde:AddToggle(Id, {
        Title = Titulo, Default = Config[Id],
        Callback = function(V)
            Config[Id] = V
            Salvar()
            if Extra then Extra(V) end
        end
    })
end

--==================================================================
-- 3. FUNÇÕES DO JOGO (usadas por várias abas)
--==================================================================

local function Resumo()
    local Ok, R = pcall(function() return Gameplay.GetStageSummary() end)
    return Ok and R or {}
end

local function Estado()
    local Ok, D = pcall(function() return MatchState.GetData() end)
    return Ok and D and tostring(D.State) or "none"
end

local function Acabou()
    local E = Estado():lower()
    -- o jogo usa "Ended" com wave 0 enquanto a partida está começando
    if E == "ended" then return (tonumber(Resumo().Wave) or 0) > 0 end
    for _, P in ipairs({ "ended", "result", "gameover", "finished", "victory", "defeat", "completed" }) do
        if E:find(P, 1, true) then return true end
    end
    local R = Resumo()
    return (tonumber(R.MaxBaseHealth) or 0) > 0 and (tonumber(R.BaseHealth) or 1) <= 0
end

local function Unidades()
    local Saida = {}
    local Ok, Lista = pcall(function() return Gameplay.GetLocalPlacedUnits() end)
    if not Ok then return Saida end
    for _, U in pairs(Lista) do
        if not U.IsPhantom and U.Entity and U.Model then
            table.insert(Saida, {
                Entity = U.Entity,
                Dados = U, -- dados originais, para identificar a unidade
                Model = U.Model,
                Tier = U.Tier,
                Priority = U.Priority,
                Custo = U.UpgradeCost,
                Max = U.MaxTier,
                Pos = U.Model:GetPivot().Position
            })
        end
    end
    return Saida
end

-- dinheiro da partida; nil se o jogo não informar
local function Dinheiro()
    local Ok, Valor = pcall(function() return Gameplay.UnitClient.getLocalPlayerMoney() end)
    return Ok and tonumber(Valor) or nil
end

-- só é falso quando dá para ter certeza de que não há dinheiro
local function Paga(Custo)
    local Tem = Dinheiro()
    return not (Tem and tonumber(Custo) and Tem < tonumber(Custo))
end

local Stats = Modulo("Features", "Agent", "Shared", "Stats", "UnitStats")
local Caminho = Modulo("Features", "Agent", "Shared", "Data", "Path")

local function PrecoColocar(Uuid)
    local Ok, Preco = pcall(function()
        return Stats.getCalculatedUnitConfig(Player.UserId, Uuid).Upgrades[0].Price
    end)
    return Ok and tonumber(Preco) or nil
end

local Recusado = setmetatable({}, { __mode = "k" }) -- dinheiro na última recusa

-- acha o chão onde dá para colocar; se o filtro do jogo vier vazio, usa o mapa direto
local function Chao(Pos)
    local Origem, Direcao = Pos + Vector3.new(0, 10, 0), Vector3.new(0, -400, 0)
    local Ok, Raio = pcall(function()
        return workspace:Raycast(Origem, Direcao, GameObject.Parameter.UnitPlacementParam)
    end)
    if Ok and Raio then return Raio end
    local Achado
    pcall(function()
        local Partes = {}
        for _, Filho in ipairs(workspace.GamePlay.Match.Map:GetChildren()) do
            if Filho.Name ~= "Path" then table.insert(Partes, Filho) end
        end
        local Filtro = RaycastParams.new()
        Filtro.FilterType = Enum.RaycastFilterType.Include
        Filtro.FilterDescendantsInstances = Partes
        Achado = workspace:Raycast(Origem, Direcao, Filtro)
    end)
    return Achado
end

local function Perto(Pos)
    local Melhor, Menor = nil, 3
    for _, U in ipairs(Unidades()) do
        local D = (Vector3.new(U.Pos.X, 0, U.Pos.Z) - Vector3.new(Pos.X, 0, Pos.Z)).Magnitude
        if D < Menor then Melhor, Menor = U, D end
    end
    return Melhor
end

local Votado = false
-- o voto liga e desliga, então é enviado só uma vez por partida
local function VotarInicio()
    if Config.Votar and not Votado and not Acabou() then
        -- se o jogo ainda não estiver pronto e der erro, tenta de novo depois
        Votado = pcall(function() Gameplay.VoteStart() end)
    end
end

--==================================================================
-- 4. ABA INÍCIO
--    Auto Start, Auto Replay, Auto Next, Auto Upgrade,
--    Vender tudo, Auto Reconnect, Mapa, Dificuldade e Start
--==================================================================

-- a ordem das seções na tela é a ordem em que são criadas
---------------------------------------------------------------- auto challenger e elemental

-- nomes, limites e tempos vêm do GameModeConfig do jogo
local Eventos = {}
do
    local Fases = {
        { "Regular", "AutoChallenger", 1, 1800 },
        { "Regular 2", "AutoChallenger", 1, 1800 },
        { "Regular 3", "AutoChallenger", 1, 1800 },
        { "Daily", "AutoChallenger", 1, 86400 },
        { "Weekly", "AutoChallenger", 3, 604800, 345600 },
        { "Elemental Rift", "AutoElemental", 10, 86400 },
        -- evento: o jogo controla os tickets; se recusar, tenta de novo em 30 minutos
        { "Twenty Doors", "AutoDoors", 999, 1800 }
    }
    -- troca a lista acima pelos dados atuais do jogo; se falhar, ela continua valendo
    do
        local Modos = Modulo("Configs", "GameModeConfig")
        local Ok, Erro = pcall(function()
            local Novas = {}
            local function Juntar(Stage, Opcao, Limite, Chave)
                -- duração e início do período, calculados pelo próprio jogo
                local _, Fim = Modos.Rotation(Chave, workspace:GetServerTimeNow())
                local _, Seguinte = Modos.Rotation(Chave, Fim)
                local Duracao = Seguinte - Fim
                table.insert(Novas, { Stage, Opcao, Limite, Duracao, Fim % Duracao })
            end
            for _, S in ipairs(Modos.Modes.Challenge.Stages) do
                Juntar(S.Stage, "AutoChallenger", Modos.ChallengeWins[S.Kind] or 1, S.Kind)
            end
            local Rift = Modos.Modes["Elemental Rift"]
            for _, S in ipairs(Rift.Stages) do
                Juntar(S.Stage, "AutoElemental", Rift.Runs, S.Stage)
            end
            -- Twenty Doors não tem limite no GameModeConfig
            for _, F in ipairs(Fases) do
                if F[2] == "AutoDoors" then table.insert(Novas, F) end
            end
            Fases = Novas
        end)
        if not Ok then warn("[TowerMacro] GameModeConfig: " .. tostring(Erro)) end
    end
    Config.Entradas = Config.Entradas or {}
    Config.Recusados = Config.Recusados or {}
    local Espera = Config.Recusados -- recusado (cooldown): fica salvo por 30 min

    local function Achar(Stage)
        for _, F in ipairs(Fases) do
            if F[1] == Stage then return F end
        end
    end
    local function Periodo(F)
        return math.floor((workspace:GetServerTimeNow() - (F[5] or 0)) / F[4])
    end
    local function Feitas(F)
        local R = Config.Entradas[F[1]]
        return (R and R.P == Periodo(F)) and R.N or 0
    end
    local function Marcar(F, N)
        Config.Entradas[F[1]] = { P = Periodo(F), N = N }
        Salvar()
    end
    local function Recusado(F)
        local R = Espera[F[1]]
        return type(R) == "table" and R.P == Periodo(F) and os.time() < R.Ate
    end
    local function Recusar(F)
        Espera[F[1]] = { P = Periodo(F), Ate = os.time() + 1800 }
        Salvar()
    end
    local function Pode(F)
        return F ~= nil and Config[F[2]] and Feitas(F) < F[3] and not Recusado(F)
    end
    local function Proxima()
        for _, F in ipairs(Fases) do
            if Pode(F) then return F end
        end
    end
    local function Atual()
        if not NoLobby() then
            local R = Resumo()
            if R.Map and R.Map ~= "Baseplate" then return R.Map, R.Difficulty end
        end
        local Ok, M = pcall(function() return Sala.mine() end)
        if Ok and M and M.stage then return M.stage, M.difficulty end
        return Config.Indo, Config.IndoDif or "Nightmare"
    end

    function Eventos.Ativo()
        return Sala ~= nil and (Config.AutoChallenger or Config.AutoElemental or Config.AutoDoors or false)
    end

    -- true = o lobby está sendo usado pelos eventos
    function Eventos.Ocupado()
        return Eventos.Ativo() and (Proxima() ~= nil or Config.Voltar ~= nil)
    end

    -- chamado uma vez quando a partida termina: "sair" ou nil (segue o normal)
    function Eventos.Fim(Venceu)
        local Stage, Dificuldade = Atual()
        local F = Achar(Stage)
        warn("[Diag] fim: fase=" .. tostring(Stage) .. " venceu=" .. tostring(Venceu)
            .. " challenger=" .. tostring(Config.AutoChallenger) .. " elemental=" .. tostring(Config.AutoElemental)
            .. " doors=" .. tostring(Config.AutoDoors))
        for _, E in ipairs(Fases) do
            warn("[Diag] " .. E[1] .. ": usadas " .. Feitas(E) .. "/" .. E[3] .. (Pode(E) and " (disponível)" or "") .. (Recusado(E) and " (recusado)" or ""))
        end
        if F then
            -- a Elemental gasta a tentativa mesmo perdendo
            if Venceu or F[2] == "AutoElemental" then
                Marcar(F, Feitas(F) + 1)
            elseif F[1] ~= "Twenty Doors" then
                Config.Perdas = Config.Perdas or {}
                local R = Config.Perdas[F[1]]
                local N = (R and R.P == Periodo(F)) and R.N + 1 or 1
                Config.Perdas[F[1]] = { P = Periodo(F), N = N }
                if N >= 3 then Marcar(F, F[3]) end
                Salvar()
            end
            -- Challenger e Elemental repetem direto enquanto ainda forem os próximos da fila
            if F[1] ~= "Twenty Doors" and Proxima() == F then return "repetir" end
            return "sair"
        end
        if Proxima() then
            -- guarda onde o jogador estava, para voltar depois
            if not Stage then Stage, Dificuldade = Config.Mapa, Config.Dificuldade end
            if Stage and Dificuldade then
                Config.Voltar = { Stage = Stage, Dificuldade = Dificuldade }
                Salvar()
            end
            return "sair"
        end
    end

    -- o jogo pode ficar preso em "teleportando" depois de recusar uma entrada,
    -- e aí o EnterStage dele não faz mais nada: nesse caso envia direto
    local function Entrar(Stage, Dificuldade)
        if Sala.starting() then
            Blink.Room.EnterStage.Fire({ stage = Stage, difficulty = Dificuldade })
        else
            Sala.EnterStage(Stage, Dificuldade)
        end
    end

    function Eventos.TemOutro()
        return Proxima() ~= nil or (Config.Voltar ~= nil and (Config.Voltar.Falhas or 0) < 3)
    end

    -- troca de fase dentro da partida (sem teleporte): o mesmo pedido que o jogo envia
    function Eventos.Trocar()
        local F = Proxima()
        local Volta = not F and Config.Voltar or nil
        local Stage = F and F[1] or (Volta and Volta.Stage)
        local Dificuldade = F and "Nightmare" or (Volta and Volta.Dificuldade)
        if not Stage then return false end

        local Antes = Resumo().Map
        -- já está onde estava antes: não há o que trocar
        if Volta and Antes == Stage then
            Config.Voltar = nil
            Salvar()
            return false
        end
        local SoDono = false
        pcall(function() SoDono = Sala.mine().friendsOnly end)
        warn("[Diag] trocando de " .. tostring(Antes) .. " para " .. Stage)

        local Mudou = false
        for Tentativa = 1, 2 do
            local Ok, Erro = pcall(function()
                if Antes == Stage then
                    Blink.GameResult.Replay.Fire() -- mesma fase: é só repetir
                else
                    Blink.Room.Create.Fire({ stage = Stage, difficulty = Dificuldade, friendsOnly = SoDono })
                end
            end)
            if not Ok then warn("[Diag] erro no envio: " .. tostring(Erro)) end
            local Limite = os.clock() + 6
            repeat
                task.wait(1)
                Mudou = Resumo().Map == Stage and (Antes ~= Stage or not Acabou())
            until Mudou or os.clock() > Limite
            if Mudou then break end
            warn("[Diag] tentativa " .. Tentativa .. " sem resposta; mapa=" .. tostring(Resumo().Map)
                .. " estado=" .. Estado())
        end

        if not Mudou then
            if Volta then
                Volta.Falhas = (Volta.Falhas or 0) + 1
                Salvar()
            end
            -- passa para o próximo da fila e tenta este de novo depois
            if F then
                Recusar(F)
                warn("[Diag] " .. F[1] .. " recusado (cooldown?): passando para o próximo")
            end
            return false
        end
        Config.Indo = Stage
        if Volta then Config.Voltar = nil end
        Salvar()
        return true
    end

    -- no lobby, anota a sala em que o jogador está (mesmo aberta à mão),
    -- para saber de onde ele saiu quando a partida terminar
    task.spawn(function()
        while Sala and not Fluent.Unloaded do
            if NoLobby() then
                pcall(function()
                    local M = Sala.mine()
                    if M and M.stage and (M.stage ~= Config.Indo or M.difficulty ~= Config.IndoDif) then
                        Config.Indo, Config.IndoDif = M.stage, M.difficulty
                        Salvar()
                    end
                end)
            end
            task.wait(1)
        end
    end)

    task.spawn(function()
        task.wait(6)
        while not Fluent.Unloaded do
            if Eventos.Ativo() and NoLobby() then
                local Certo, Erro = pcall(function()
                    if Sala.pending() then return end
                    if Sala.Teamless() then return Aviso("Evento parado: Sala.Teamless() retornou true") end
                    if Sala.mine() and not Sala.hosting() then return Aviso("Saia do grupo: você não é o dono da sala") end
                    local F = Proxima()
                    if F then
                        Config.Indo = F[1]
                        Salvar()
                        Aviso("Entrando em " .. F[1])
                        local Entrou, Falha = pcall(Entrar, F[1], "Nightmare")
                        if not Entrou then warn("[Macro] EnterStage " .. F[1] .. ": " .. tostring(Falha)) end
                        task.wait(5)
                        -- sala pronta no mapa certo mas parada: dá o Start
                        local M = Sala.mine()
                        if NoLobby() and M and M.stage == F[1] and Sala.hosting() and not Sala.starting() then
                            Sala.Start(true)
                        end
                        task.wait(25)
                        if NoLobby() then
                            Recusar(F)
                            -- sem ticket: fica salvo por 30 min, para não voltar ao lobby toda partida
                            if F[1] == "Twenty Doors" then Marcar(F, F[3]) end
                            Aviso("Não entrou em " .. F[1] .. (Entrou and "" or ": " .. tostring(Falha)) .. (F[1] == "Twenty Doors" and " (tento de novo em até 30 min)" or " (tento de novo em 30 min)"))
                        end
                    elseif Config.Voltar then
                        local V = Config.Voltar
                        Config.Voltar, Config.Indo = nil, V.Stage
                        Salvar()
                        Entrar(V.Stage, V.Dificuldade)
                        task.wait(30)
                        -- não voltou: guarda o destino para tentar de novo (até 3 vezes)
                        if NoLobby() then
                            V.Falhas = (V.Falhas or 0) + 1
                            if V.Falhas < 3 then
                                Config.Voltar = V
                                Salvar()
                            else
                                Aviso("Não consegui voltar para " .. V.Stage)
                            end
                        end
                    end
                end)
                if not Certo then warn("[Macro] Eventos: " .. tostring(Erro)) end
            end
            task.wait(5)
        end
    end)
end

local SecMapa = TabInicio:AddSection("Mapa")

Parte("Mapa e Dificuldade", function()
if Sala and Catalogo and Lugar then
    -- save vazio: serve só para listar todos os mapas (os bloqueados o jogo recusa)
    local Vazio = { Stages = { Clears = {}, Stars = {}, Best = {}, Waves = {}, InfinityWaves = {}, WaveRewards = {} } }

    local Modos, PorModo, ModoDoMapa, Dificuldades = {}, {}, {}, {}
    local Ok, Lista = pcall(Catalogo.List, Vazio)
    if Ok then
        for _, Fase in ipairs(Lista) do
            if not Fase.Hidden then
                local Modo = Fase.Mode or "Story" -- o jogo deixa vazio no Story
                if not PorModo[Modo] then
                    PorModo[Modo] = {}
                    table.insert(Modos, Modo)
                end
                table.insert(PorModo[Modo], Fase.Stage)
                ModoDoMapa[Fase.Stage] = Modo
                Dificuldades[Fase.Stage] = Fase.Difficulties
            end
        end
    else
        Aviso("Não consegui listar os mapas")
        warn(Lista)
    end

    -- o modo do mapa salvo tem prioridade
    Config.Modo = ModoDoMapa[Config.Mapa] or (PorModo[Config.Modo] and Config.Modo) or Modos[1]

    local ListaMapa, ListaDificuldade
    SecMapa:AddDropdown("Modo", {
        Title = "Modo", Values = Modos, Default = Config.Modo,
        Callback = function(V)
            if not PorModo[V] then return end
            Config.Modo = V
            if ListaMapa then
                ListaMapa:SetValues(PorModo[V])
                if not table.find(PorModo[V], Config.Mapa) then
                    ListaMapa:SetValue(PorModo[V][1])
                end
            end
            Salvar()
        end
    })
    ListaMapa = SecMapa:AddDropdown("Mapa", {
        Title = "Mapa", Values = PorModo[Config.Modo] or {}, Default = Config.Mapa,
        Callback = function(V)
            Config.Mapa = V
            local Opcoes = Dificuldades[V] or Catalogo.DIFFICULTIES
            if ListaDificuldade then
                ListaDificuldade:SetValues(Opcoes)
                if not table.find(Opcoes, Config.Dificuldade) then
                    ListaDificuldade:SetValue(Opcoes[1])
                end
            end
            Salvar()
        end
    })
    ListaDificuldade = SecMapa:AddDropdown("Dificuldade", {
        Title = "Dificuldade",
        Values = Dificuldades[Config.Mapa] or Catalogo.DIFFICULTIES,
        Default = Config.Dificuldade,
        Callback = function(V)
            Config.Dificuldade = V
            Salvar()
        end
    })
    Opcao(SecMapa, "AutoStartSala", "Start")

    task.spawn(function()
        task.wait(5) -- tempo para desligar o Start, se quiser
        local Avisou = false
        local function AvisarUmaVez(Texto)
            if not Avisou then Avisou = true; Aviso(Texto) end
        end
        while not Fluent.Unloaded do
            if Config.AutoStartSala and NoLobby() and not Eventos.Ocupado() then
                local Certo, Erro = pcall(function()
                    if not (Config.Mapa and Config.Dificuldade) then
                        return AvisarUmaVez("Escolha o mapa e a dificuldade")
                    end
                    if Sala.pending() or Sala.starting() then return end

                    local Atual = Sala.mine()
                    if not Atual then
                        Sala.Ensure() -- cria a sua sala
                    elseif not Sala.hosting() then
                        AvisarUmaVez("Saia do grupo: você não é o dono da sala")
                    elseif Atual.stage ~= Config.Mapa or Atual.difficulty ~= Config.Dificuldade then
                        Sala.Create(Config.Mapa, Config.Dificuldade, true) -- true = só amigos
                    else
                        Sala.Start(true)
                    end
                end)
                if not Certo then warn("Lobby:", Erro) end
            else
                Avisou = false
            end
            task.wait(3)
        end
    end)
end
end)

local SecOpcoes = TabInicio:AddSection("Opções")

Opcao(SecOpcoes, "Votar", "Auto Start")
Opcao(SecOpcoes, "Repetir", "Auto Replay")
Opcao(SecOpcoes, "Proximo", "Auto Next")
Opcao(SecOpcoes, "AutoUpgrade", "Auto Upgrade")
Opcao(SecOpcoes, "AutoChallenger", "Auto Challenger")
Opcao(SecOpcoes, "AutoElemental", "Auto Elemental")
Opcao(SecOpcoes, "AutoDoors", "Auto Twenty Doors")

---------------------------------------------------------------- auto coletar quests

Opcao(SecOpcoes, "AutoQuests", "Auto Coletar Quests")

Parte("Coletar Quests", function()
    local Status = Modulo("Features", "Quests", "Client", "QuestStatus")
    local Resgate = Modulo("Features", "Quests", "Client", "QuestClaims")
    assert(Status and Resgate, "não achei os módulos de quests")

    local Tentado = {} -- evita repetir um pedido recusado sem parar

    task.spawn(function()
        while not Fluent.Unloaded do
            if Config.AutoQuests then
                local Ok, Erro = pcall(function()
                    local Prontas = {}
                    local function Juntar(Id)
                        if Id and not Status.Claimed(Id) and os.clock() - (Tentado[Id] or -60) >= 60 then
                            table.insert(Prontas, Id)
                        end
                    end
                    for _, Id in ipairs(Status.claimable()) do Juntar(Id) end
                    Juntar(Status.order()) -- quest de pedido (evento), se estiver pronta

                    if #Prontas > 0 and Resgate.Claim("TowerMacro", Prontas) then
                        for _, Id in ipairs(Prontas) do Tentado[Id] = os.clock() end
                    end
                end)
                if not Ok then warn("[Macro] Quests: " .. tostring(Erro)) end
            end
            task.wait(5)
        end
    end)
end)

-- não fica salvo, para nunca vender tudo sozinho quando o script abrir
local VenderTudo = false
SecOpcoes:AddToggle("VenderTudo", {
    Title = "Vender tudo", Default = false,
    Callback = function(V) VenderTudo = V end
})

---------------------------------------------------------------- auto upgrade e vender tudo

task.spawn(function()
    while not Fluent.Unloaded do
        if not Acabou() then
            local Lista = Unidades()
            if VenderTudo then
                if #Lista > 0 then
                    pcall(function() Gameplay.SellAllPlacedUnits() end)
                end
            elseif Config.AutoUpgrade then
                for _, U in ipairs(Lista) do
                    if not Config.AutoUpgrade or VenderTudo then break end
                    local NoMaximo = U.Max and U.Tier and U.Tier >= U.Max
                    if not NoMaximo and Paga(U.Custo) then
                        pcall(function() Gameplay.UpgradePlacedUnit(U.Entity) end)
                        task.wait(0.3)
                    end
                end
            end
        end
        task.wait(1)
    end
end)

---------------------------------------------------------------- auto start, replay e next

local function AcharProximo()
    for Nome, Item in pairs(Blink and Blink.GameResult or {}) do
        if type(Item) == "table" and tostring(Nome):lower():find("next") then
            return Item.Fire or Item.Invoke
        end
    end
    -- sem envio de Next: pede a próxima fase do catálogo pela sala (só o dono)
    local Ok, Envio = pcall(function()
        local Atual = Sala.mine()
        if not (Atual and Sala.hosting()) or Atual.lock then return nil end
        local Prox = Catalogo.Next(Atual.stage, Atual.difficulty)
        if not (Prox and Prox.Map) then return nil end
        return function()
            assert(Sala.Create(Prox.Map, Atual.difficulty, Atual.friendsOnly), "sala ocupada")
        end
    end)
    return Ok and Envio or nil
end

local WebhookFeito = false -- a aba Discord marca quando o aviso já saiu

task.spawn(function()
    local Enviado, EnviadoEm = false, 0
    local Contado, Destino = false, nil -- eventos: conta cada partida uma vez
    task.wait(3) -- espera a partida carregar
    while not Fluent.Unloaded do
        if not Acabou() then
            Enviado = false
            Contado, Destino = false, nil
            WebhookFeito = false
            VotarInicio()
        else
            Votado = false
            if not Enviado and (Config.Repetir or Config.Proximo or Eventos.Ativo()) then
                task.wait(AlterarAqui.EsperaReplay)
                -- com webhook ligado, espera o aviso com as recompensas sair
                local Limite = os.clock() + AlterarAqui.EsperaWebhook
                while Config.Avisar and Config.URL ~= "" and not WebhookFeito and os.clock() < Limite do
                    task.wait(0.2)
                end
                if Acabou() and not Fluent.Unloaded then
                    local Venceu = (tonumber(Resumo().BaseHealth) or 0) > 0
                    if not Contado then
                        Contado = true
                        Destino = Eventos.Ativo() and Eventos.Fim(Venceu) or nil
                    end
                    local Proximo = not Destino and Config.Proximo and Venceu and AcharProximo()
                    if Destino == "repetir" then
                        Enviado = pcall(function() Blink.GameResult.Replay.Fire() end)
                        Destino = "sair" -- se o jogo não repetir em 10s, sai
                    elseif Destino == "sair" then
                        if Eventos.Trocar() then
                            Enviado = true
                        else
                            Aviso("Não consegui trocar de fase (veja o F9)")
                            -- se ainda há outro evento, tenta ele; senão segue o Replay/Next
                            if not Eventos.TemOutro() then Destino = nil end
                            Enviado = false
                        end
                    elseif Proximo then
                        Enviado = pcall(Proximo)
                    elseif Config.Repetir then
                        Enviado = pcall(function() Blink.GameResult.Replay.Fire() end)
                    elseif Config.Proximo and Venceu then
                        Enviado = true
                        Aviso("Sem próxima fase (ou você não é o dono da sala)")
                    end
                    -- sem botão de Next, avisa uma vez só; nos outros casos pode tentar de novo
                    local SemNext = not Destino and Config.Proximo and Venceu and not Proximo and not Config.Repetir
                    EnviadoEm = SemNext and math.huge or os.clock()
                end
            elseif Enviado and os.clock() - EnviadoEm > 10 then
                Enviado = false -- o jogo não respondeu: tenta de novo
            end
        end
        task.wait(0.5)
    end
end)

---------------------------------------------------------------- auto reconnect

-- guarda o lugar do lobby, para saber para onde voltar
if Lugar and NoLobby() then
    Config.LobbyId = game.PlaceId
    Salvar()
end

Opcao(SecOpcoes, "Reconectar", "Auto Reconnect")

Parte("Auto Reconnect", function()
    local GuiService = game:GetService("GuiService")
    local TeleportService = game:GetService("TeleportService")
    local Tentando = false

    local function Reconectar(Mensagem)
        if Tentando or Mensagem == "" or not Config.Reconectar or Fluent.Unloaded then return end
        Tentando = true
        task.spawn(function()
            -- tenta a cada 10 s enquanto a mensagem de desconexão continuar na tela
            while Config.Reconectar and not Fluent.Unloaded and GuiService:GetErrorMessage() ~= "" do
                task.wait(10)
                pcall(function() TeleportService:Teleport(Config.LobbyId or game.PlaceId, Player) end)
            end
            Tentando = false
        end)
    end

    local Conexao = GuiService.ErrorMessageChanged:Connect(Reconectar)
    Fluent:OnUnload(function() Conexao:Disconnect() end)
end)

---------------------------------------------------------------- lobby: mapa, dificuldade e start

--==================================================================
-- 5. ABA MACRO
--    Criar, selecionar, gravar, ativar e compartilhar macros
--==================================================================

local Passos, Gravando, Tocando = {}, false, false
local GravacaoId, ToqueId = 0, 0
local NomeNovo, ListaMacros = "", nil
local MapaGravado = nil
local NomeGravacao = nil -- macro que vai receber a gravação
local ListaAutoDetect = nil

---------------------------------------------------------------- arquivos

local function Arquivo(Nome) return "tower_macro_" .. Nome .. ".json" end

local function LimparNome(Nome)
    return (Nome:gsub('[\\/:*?"<>|%c]', ""):match("^%s*(.-)%s*$"))
end

-- true se o arquivo do macro tem pelo menos uma ação
local function TemAcoes(Nome)
    local Ok, Lista = pcall(function() return HttpService:JSONDecode(readfile(Arquivo(Nome))) end)
    return Ok and type(Lista) == "table" and #Lista > 0
end

local function SalvarMacro(Nome, Lista)
    -- cópia da gravação anterior com o mesmo nome
    pcall(function()
        if TemAcoes(Nome) then writefile(Arquivo(Nome) .. ".bak", readfile(Arquivo(Nome))) end
    end)
    local Ok = pcall(function()
        writefile(Arquivo(Nome), HttpService:JSONEncode(Lista))
        assert(#HttpService:JSONDecode(readfile(Arquivo(Nome))) == #Lista)
    end)

    if not Ok then
        return Aviso("Seu executor não conseguiu salvar o arquivo")
    end

    Config.Apagados = Config.Apagados or {}
    Config.Apagados[Nome] = nil
    if not table.find(Config.Macros, Nome) then
        table.insert(Config.Macros, Nome)
    end

    Config.Atual = Nome
    Salvar()

    ListaMacros:SetValues(Config.Macros)
    ListaMacros:SetValue(Nome)

    if ListaAutoDetect then
        ListaAutoDetect:SetValues(Config.Macros)
    end

    Aviso(Nome .. ": " .. #Lista .. " ações salvas")
    return true
end

local function NomeLivre(Base)
    local Nome, N = Base, 1
    while table.find(Config.Macros, Nome) do
        N += 1
        Nome = Base .. " (" .. N .. ")"
    end
    return Nome
end

local function CarregarMacro()
    local Ok, Lista = pcall(function()
        return HttpService:JSONDecode(readfile(Arquivo(Config.Atual)))
    end)

    return Ok and type(Lista) == "table" and Lista or {}
end

---------------------------------------------------------------- gravação

local function SlotSelecionado()
    local Ok, Sel = pcall(function() return GameState.SelectedHotbar() end)
    if Ok and type(Sel) == "number" then return Sel end
    if not Ok or type(Sel) ~= "table" then return nil end
    for Chave, Valor in pairs(Sel) do
        local Nome = tostring(Chave):lower()
        if type(Valor) == "number" and (Nome:find("slot") or Nome:find("index")) then return Valor end
    end
end

-- nome da unidade que está no slot (nil se não achar)
local function NomeDaUnidade(Slot)
    local Ok, Nome = pcall(function()
        local Item = Owned.ById(UserSave.Owned, "Unit", UserSave.UnitPackage["U" .. tostring(Slot)])
        local Dados = UnitConfig and UnitConfig.Get(Item.Name)
        return tostring(Dados and Dados.DisplayName or Item.Name)
    end)
    return Ok and Nome or nil
end

-- textos que o jogo guarda na unidade colocada (nome, código etc.)
local function TextosDaUnidade(U)
    local Textos = {}
    local function Juntar(V)
        if type(V) == "string" then Textos[V:lower()] = true end
    end
    pcall(function()
        for _, V in pairs(U.Dados) do
            Juntar(V)
            if type(V) == "table" then
                for _, W in pairs(V) do Juntar(W) end
            end
        end
    end)
    pcall(function()
        Juntar(U.Model.Name)
        for _, V in pairs(U.Model:GetAttributes()) do Juntar(V) end
    end)
    return Textos
end

-- descobre de qual slot saiu a unidade: 1º código, 2º nome, 3º preço, 4º slot selecionado
local function SlotDaUnidade(U, Selecionado, Gasto)
    local Textos = TextosDaUnidade(U)
    local PorNome, PorPreco = {}, {}
    for i = 1, 6 do
        local Ok, Uuid = pcall(function() return UserSave.UnitPackage["U" .. i] end)
        if Ok and type(Uuid) == "string" and Uuid ~= "" then
            if Textos[Uuid:lower()] then return i end
            local Nome = NomeDaUnidade(i)
            local _, Interno = pcall(function() return Owned.ById(UserSave.Owned, "Unit", Uuid).Name end)
            if (Nome and Textos[Nome:lower()]) or (type(Interno) == "string" and Textos[Interno:lower()]) then
                table.insert(PorNome, i)
            end
            if Gasto and PrecoColocar(Uuid) == Gasto then table.insert(PorPreco, i) end
        end
    end
    for _, Lista in ipairs({ PorNome, PorPreco }) do
        if #Lista > 0 then
            return table.find(Lista, Selecionado) and Selecionado or Lista[1]
        end
    end
    return Selecionado
end

local function MapaAtual()
    local R = Resumo()
    if R.Map == nil then return nil end
    local Nome = tostring(R.Map)
    -- Challenger e Elemental trocam de mundo: o nome inclui o cenário
    if (Nome:match("^Regular") or Nome == "Daily" or Nome == "Weekly" or Nome == "Elemental Rift" or Nome == "Twenty Doors")
        and type(R.Scene) == "string" and R.Scene ~= "" then
        Nome = Nome:gsub(" %d+$", "") .. " - " .. R.Scene
    end

    return table.concat({
        Nome,
        tostring(R.Mode),
        tostring(R.Difficulty)
    }, "|")
end

-- só o nome do mapa conta: modo, dificuldade, Act, Infinity, Mastery e Raid são ignorados
local function NomeCompleto(Texto)
    return Texto and Texto:match("^[^|]*"):lower()
end

local function SoMapa(Texto)
    local Nome = NomeCompleto(Texto)
    return Nome and (Nome:gsub("^twenty doors %- ", ""):gsub("^beyond journey", "xyrus academy"):gsub(" act %d+$", ""):gsub(" infinity$", ""):gsub(" mastery$", ""):gsub(" raid$", ""):gsub("^elemental rift.*", "elemental rift"):gsub("^regular.*", "challenger"):gsub("^daily.*", "challenger"):gsub("^weekly.*", "challenger"))
end

-- Challenger, Elemental e Twenty Doors: o mapa é reconhecido só pelo chão
local function Evento(Texto)
    local Nome = NomeCompleto(Texto)
    if not Nome then return false end
    for _, Inicio in ipairs({ "regular", "daily", "weekly", "elemental rift", "twenty doors" }) do
        if Nome:sub(1, #Inicio) == Inicio then return true end
    end
    return false
end

local function MesmoMapa(Salvo, Atual)
    return Salvo ~= nil and not Evento(Atual) and SoMapa(Salvo) == SoMapa(Atual)
end

-- "Baseplate" é o que o jogo informa antes de carregar: não conta como mapa
local function MapaValido(Texto)
    if type(Texto) ~= "string" then return false end
    local Nome = SoMapa(Texto)
    return Nome ~= "" and Nome ~= "nil" and Nome ~= "baseplate"
end

local function MapaDoMacro(Nome)
    local Salvo = (Config.Mapas or {})[Nome]
    if MapaValido(Salvo) then return Salvo end
    local Ok, M = pcall(function() return HttpService:JSONDecode(readfile("tower_macro_" .. Nome .. ".json"))[1].M end)
    return Ok and MapaValido(M) and M or nil
end

-- procura entre os macros marcados um que seja deste mapa
local function AcharDoMapa(Atual)
    if not Atual then return nil end
    local Achado, Melhor = nil, 0
    for _, Nome in ipairs(Config.AutoDetectMacros or {}) do
        local Mapa = MapaDoMacro(Nome)
        if table.find(Config.Macros, Nome) and MesmoMapa(Mapa, Atual) and TemAcoes(Nome) then
            -- só o mapa conta; se houver mais de um macro, mantém o atual
            local Pontos = Nome == Config.Atual and 2 or 1
            if Pontos > Melhor then Achado, Melhor = Nome, Pontos end
        end
    end
    if Achado then return Achado end

    -- Dimension Trial sem macro do mapa: usa outro marcado de Dimension Trial
    local function Trial(Texto)
        return type(Texto) == "string" and Texto:find("|Dimension Trial Mode|", 1, true) ~= nil
    end
    -- o selecionado, se for deste mapa, continua tendo preferência
    if not Trial(Atual) or MesmoMapa(MapaDoMacro(Config.Atual), Atual) then return nil end
    for _, Nome in ipairs(Config.AutoDetectMacros or {}) do
        if table.find(Config.Macros, Nome) and Trial(MapaDoMacro(Nome)) and TemAcoes(Nome) then
            if Nome == Config.Atual then return Nome end
            Achado = Achado or Nome
        end
    end
    return Achado
end

-- macro marcado sem mapa (ou com "Baseplate"): usa se for o único cujas posições têm chão aqui
local function AcharSemMapa(Atual)
    if not Atual or SoMapa(Atual) == "baseplate" then return nil end
    local Servem = {}
    for _, Nome in ipairs(Config.AutoDetectMacros or {}) do
        local Salvo = MapaDoMacro(Nome)
        if table.find(Config.Macros, Nome) and (not Salvo or SoMapa(Salvo) == "baseplate") then
            local Ok, Serve = pcall(function()
                local Total = 0
                for _, Passo in ipairs(HttpService:JSONDecode(readfile("tower_macro_" .. Nome .. ".json"))) do
                    if Passo.A == "place" then
                        local Raio = Chao(Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3]))
                        if not Raio or math.abs(Raio.Position.Y - Passo.P[2]) > 8 then return false end
                        Total += 1
                    end
                end
                return Total > 0
            end)
            if Ok and Serve then table.insert(Servem, Nome) end
        end
    end
    -- com mais de um candidato não dá para saber qual é o certo
    return #Servem == 1 and Servem[1] or nil
end

-- eventos: escolhe, entre os macros marcados, o que melhor encaixa no chão
local function AcharPeloChao(Atual, Explicar)
    local Servem = {}
    for _, Nome in ipairs(Config.AutoDetectMacros or {}) do
        if table.find(Config.Macros, Nome) then
            local Ok, Total, Certas, Erro = pcall(function()
                local Total, Certas, Erro = 0, 0, 0
                for _, Passo in ipairs(HttpService:JSONDecode(readfile("tower_macro_" .. Nome .. ".json"))) do
                    if Passo.A == "place" then
                        Total += 1
                        local Raio = Chao(Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3]))
                        local Altura = Raio and math.abs(Raio.Position.Y - Passo.P[2])
                        if Altura and Altura <= 8 then
                            Certas += 1
                            Erro += Altura
                        end
                    end
                end
                return Total, Certas, Erro
            end)
            if Explicar then
                warn("[TowerMacro] Chão " .. Nome .. ": " .. (Ok and (Certas .. "/" .. Total .. " posições") or tostring(Total)))
            end
            if Ok and Total > 0 and Certas / Total >= 0.9 then
                table.insert(Servem, { Nome = Nome, Nota = Erro / Certas + (1 - Certas / Total) * 10,
                    Mapa = SoMapa(MapaDoMacro(Nome) or Nome) })
            end
        end
    end
    table.sort(Servem, function(A, B) return A.Nota < B.Nota end)
    local Melhor = Servem[1]
    if not Melhor then return nil end
    for _, Outro in ipairs(Servem) do
        -- outro mapa encaixa quase igual: não dá para saber qual é
        if Outro.Mapa ~= Melhor.Mapa and Outro.Nota - Melhor.Nota < 0.5 then return nil end
    end
    return Melhor.Nome
end

-- mostra o mapa lido e o mapa salvo em cada macro marcado
local function ExplicarMapas(Atual)
    local Linhas = { "Mapa atual: " .. (Atual and Atual:match("^[^|]*") or "não consegui ler") }
    for _, Nome in ipairs(Config.AutoDetectMacros or {}) do
        table.insert(Linhas, Nome .. ": " .. ((MapaDoMacro(Nome) or "sem mapa salvo"):match("^[^|]*")))
    end
    warn("[TowerMacro] " .. table.concat(Linhas, " | "))
end

local function Gravar()
    MapaGravado = MapaAtual()
    local Lista, Inicio, UltimoSlot = {}, os.clock(), nil
    local Saldo = Dinheiro()
    -- cada unidade é reconhecida pela POSIÇÃO: o código dela pode mudar (evolução, modelo recarregando)
    local Conhecidas = {}
    local function Anotar(U)
        return { Pos = U.Pos, Tier = U.Tier, Priority = U.Priority }
    end
    for _, U in ipairs(Unidades()) do table.insert(Conhecidas, Anotar(U)) end
    if #Conhecidas > 0 then
        Aviso("Já há " .. #Conhecidas .. " unidade(s) no mapa: elas não entram no macro. Grave desde o começo da partida")
    end
    local function Procurar(Pos, Usadas)
        for _, V in ipairs(Conhecidas) do
            local Dx, Dz = V.Pos.X - Pos.X, V.Pos.Z - Pos.Z
            if not Usadas[V] and Dx * Dx + Dz * Dz < 2.25 then return V end
        end
    end
    Passos = Lista
    GravacaoId += 1
    local Meu = GravacaoId

    task.spawn(function()
        local Jogou = false -- só encerra uma partida que chegou a ser jogada
        while Gravando and Meu == GravacaoId do
            if not MapaValido(MapaGravado) then MapaGravado = MapaAtual() end
            UltimoSlot = SlotSelecionado() or UltimoSlot
            local T, Usadas = os.clock() - Inicio, {}
            local Agora = Dinheiro()
            local Gasto = Saldo and Agora and Saldo > Agora and Saldo - Agora or nil
            Saldo = Agora

            for _, U in ipairs(Unidades()) do
                local P = { U.Pos.X, U.Pos.Y, U.Pos.Z }
                local V = Procurar(U.Pos, Usadas)
                if not V then
                    local Slot = SlotDaUnidade(U, UltimoSlot, Gasto)
                    if not Slot then
                        Slot = tonumber(Config.Slot)
                        Aviso("Não identifiquei a unidade colocada: salvei o slot " .. Slot)
                    else
                        Aviso("Gravado: colocar " .. (NomeDaUnidade(Slot) or "unidade") .. " (slot " .. Slot .. ")")
                    end
                    table.insert(Lista, { A = "place", T = T, P = P, S = Slot, C = Gasto, N = NomeDaUnidade(Slot) })
                    V = Anotar(U)
                    table.insert(Conhecidas, V)
                elseif U.Tier and V.Tier and U.Tier > V.Tier then
                    for Nivel = V.Tier + 1, U.Tier do table.insert(Lista, { A = "upgrade", T = T, P = P, V = Nivel }) end
                    V.Tier = U.Tier
                    Aviso("Gravado: evoluir")
                elseif U.Priority ~= V.Priority then
                    table.insert(Lista, { A = "priority", T = T, P = P, V = U.Priority })
                    V.Priority = U.Priority
                end
                V.Sumiu = nil
                Usadas[V] = true
            end

            -- só é venda se a unidade ficar 2 s fora e a partida continuar
            local Fim = Acabou()
            for i = #Conhecidas, 1, -1 do
                local V = Conhecidas[i]
                if not Usadas[V] and not Fim then
                    V.Sumiu = V.Sumiu or os.clock()
                    if os.clock() - V.Sumiu >= 2 then
                        table.insert(Lista, { A = "sell", T = T, P = { V.Pos.X, V.Pos.Y, V.Pos.Z } })
                        table.remove(Conhecidas, i)
                        Aviso("Gravado: vender")
                    end
                end
            end

            if not Fim then
                Jogou = true
            elseif Jogou then
                Aviso("Partida terminou: salvando a gravação")
                Fluent.Options.Gravar:SetValue(false)
                break
            end
            task.wait(0.2)
        end
    end)
end

-- conserta macros antigos só na memória (o arquivo salvo não muda)
local function SemVendasFalsas(Lista)
    local function Junto(A, B)
        return (A.P[1] - B.P[1]) ^ 2 + (A.P[3] - B.P[3]) ^ 2 < 2.25
    end
    local Limpa, Colocadas, Tiradas, Fora = {}, {}, 0, {}
    local function Achar(Passo)
        for i, Q in ipairs(Colocadas) do
            if Junto(Q, Passo) then return i end
        end
    end
    for n, Passo in ipairs(Lista) do
        if Fora[n] then continue end
        local Onde = Achar(Passo)
        if Onde and (Passo.A == "place" or Passo.A == "sell") then
            -- a gravação antiga anotava "colocar + vender" quando a unidade só piscava
            local Par
            for m = n + 1, #Lista do
                local Outro = Lista[m]
                if math.abs((tonumber(Outro.T) or 0) - (tonumber(Passo.T) or 0)) > 1.5 then break end
                if not Fora[m] and Junto(Passo, Outro) and Outro.A ~= Passo.A
                    and (Outro.A == "place" or Outro.A == "sell")
                    and (not Passo.N or not Outro.N or Passo.N == Outro.N) then
                    Par = m
                    break
                end
            end
            if Par then
                Fora[Par] = true
                Tiradas += 1
                continue
            end
        end
        if Passo.A == "place" then
            if not Onde then
                table.insert(Colocadas, Passo)
                table.insert(Limpa, Passo)
            end
        elseif Onde then
            if Passo.A == "sell" then table.remove(Colocadas, Onde) end
            table.insert(Limpa, Passo)
        elseif Passo.A == "sell" then
            Tiradas += 1
        else
            table.insert(Limpa, Passo)
        end
    end
    return Limpa, Tiradas
end

---------------------------------------------------------------- reprodução

-- diz se o passo é de uma unidade que o jogador não tem (e deve ser pulado)
local function CriarFiltro(Avisar)
    local Puladas, Avisadas = {}, {}
    local function Posicao(P)
        for i, Q in ipairs(Puladas) do
            if (P[1] - Q[1]) ^ 2 + (P[3] - Q[3]) ^ 2 < 9 then return i end
        end
    end
    return function(Passo)
        local Onde = Posicao(Passo.P)
        if Passo.A ~= "place" then return Onde ~= nil end
        if Onde then table.remove(Puladas, Onde) end

        local Nomes, Leu = {}, false
        for i = 1, 6 do
            local Nome = NomeDaUnidade(i)
            if Nome then Nomes[Nome], Leu = true, true end
        end
        -- se não conseguiu ler nenhuma unidade, não pula nada
        if not Leu then return false end
        local Falta
        if Passo.N then Falta = not Nomes[Passo.N] else Falta = NomeDaUnidade(Passo.S) == nil end
        if not Falta then return false end

        table.insert(Puladas, Passo.P)
        local Quem = Passo.N or ("do slot " .. tostring(Passo.S))
        if not Avisadas[Quem] then
            Avisadas[Quem] = true
            Avisar("Pulando a unidade " .. Quem .. ": não está equipada")
        end
        return true
    end
end

-- nomes das unidades do macro, sem repetir, na ordem em que são colocadas
local function UnidadesDoMacro(Lista)
    local Vistas, Nomes = {}, {}
    for _, Passo in ipairs(Lista) do
        if Passo.A == "place" then
            -- macros antigos não têm o nome salvo: usa a unidade que está no slot agora
            local Nome = Passo.N or NomeDaUnidade(Passo.S) or ("Slot " .. tostring(Passo.S))
            if not Vistas[Nome] then
                Vistas[Nome] = true
                table.insert(Nomes, Nome)
            end
        end
    end
    return #Nomes > 0 and table.concat(Nomes, ", "):sub(1, 1024) or "Nenhuma unidade"
end

-- macros já salvos: se o preço pago na gravação mostra que o slot está errado,
-- corrige só na memória (o arquivo salvo não muda)
local function AjustarSlots(Lista)
    for _, Passo in ipairs(Lista) do
        if Passo.A == "place" and tonumber(Passo.C) then
            local Certos, Gravado = {}, false
            for i = 1, 6 do
                local Ok, Uuid = pcall(function() return UserSave.UnitPackage["U" .. i] end)
                if Ok and type(Uuid) == "string" and Uuid ~= "" and PrecoColocar(Uuid) == Passo.C then
                    table.insert(Certos, i)
                    if NomeDaUnidade(i) == Passo.N then Gravado = true end
                end
            end
            -- só troca quando existe uma única unidade com aquele preço
            if not Gravado and #Certos == 1 then
                Passo.S, Passo.N = Certos[1], NomeDaUnidade(Certos[1])
            end
        end
    end
end

local function Executar(Passo)
    local Pos = Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3])

    if Passo.A == "place" then
        -- já há uma unidade exatamente aqui: o passo está feito
        local Ja = Perto(Pos)
        if Ja and (Vector3.new(Ja.Pos.X, 0, Ja.Pos.Z) - Vector3.new(Pos.X, 0, Pos.Z)).Magnitude < 1.5 then return true end

        -- não envia o pedido ao jogo enquanto os dados da unidade não existirem
        local Slot = Passo.S
        if Passo.N and NomeDaUnidade(Slot) ~= Passo.N then
            Slot = nil
            for i = 1, 6 do
                if NomeDaUnidade(i) == Passo.N then Slot = i break end
            end
            if not Slot then return false, "equipe a unidade " .. Passo.N end
        end
        local OkDados, Uuid, Possui = pcall(function()
            local Pacote = UserSave and UserSave.UnitPackage
            local Id = type(Pacote) == "table" and Pacote["U" .. tostring(Slot)]
            if type(Id) ~= "string" or Id == "" then return nil, false end
            return Id, Owned and Owned.ById(UserSave.Owned, "Unit", Id) ~= nil
        end)
        if not OkDados or not Uuid or not Possui then return false, "não achei a unidade no slot " .. tostring(Slot) end

        if not Blink then return false, "BlinkClient não carregou: " .. tostring(Falhas.BlinkClient) end

        local Raio = Chao(Pos)
        if not Raio then return false, "posição não existe neste mapa" end

        -- não envia sem dinheiro, para o jogo não ficar avisando
        local Custo = PrecoColocar(Uuid) or Passo.C
        local Tem = Dinheiro()
        if not Paga(Custo) then
            Passo.Espera = Passo.Espera or os.clock()
            if not (Tem == 0 and os.clock() - Passo.Espera > 20) then
                return false, "esperando dinheiro (tem " .. tostring(Tem) .. ", precisa " .. tostring(Custo) .. ")"
            end
        end
        if not Custo and Recusado[Passo] and Tem and Tem <= Recusado[Passo] then return false, "esperando dinheiro" end
        Recusado[Passo] = Tem
        Blink.Action.PlaceUnit.Fire({ uuid = Uuid, position = Raio.Position, rotation = 0 })
        local Limite = os.clock() + 3 -- com ping alto, 1 s não bastava
        repeat task.wait(0.2) until Perto(Pos) or os.clock() > Limite
        return Perto(Pos) ~= nil, "o jogo não colocou a unidade"
    end

    local U = Perto(Pos)
    if not U then
        if Passo.A == "sell" then -- nada para vender aqui: não trava o macro
            Passo.SemUnidade = Passo.SemUnidade or os.clock()
            if os.clock() - Passo.SemUnidade > 5 then
                Aviso("Não há unidade para vender nessa posição: pulando")
                return true
            end
        end
        return false, "não há unidade nessa posição"
    end

    if Passo.A == "upgrade" then
        -- já está no nível gravado (ex.: o Auto Upgrade subiu antes)
        if Passo.V and U.Tier >= Passo.V then return true end
        -- já está no máximo: não há o que evoluir
        if U.Max and U.Tier >= U.Max then return true end
        if not Paga(U.Custo) then return false, "esperando dinheiro" end
        -- false = o jogo recusou
        if Gameplay.UnitClient.upgrade(U.Entity) == false then return false, "o jogo recusou a evolução" end
        task.wait(1)
        local Depois = Perto(Pos)
        return Depois ~= nil and Depois.Tier > U.Tier
    elseif Passo.A == "sell" then
        local function Vendeu()
            local Limite = os.clock() + 3
            repeat
                task.wait(0.2)
                local Existe = false
                for _, Outra in ipairs(Unidades()) do
                    if Outra.Entity == U.Entity then Existe = true break end
                end
                if not Existe then return true end
            until os.clock() > Limite
            return false
        end

        -- 1º jeito: a função do próprio jogo
        local Ok, Certo, Motivo = pcall(Gameplay.UnitClient.sell, U.Entity)
        if Ok and Certo ~= false and Vendeu() then return true end
        -- 2º jeito: envia direto o código da unidade no servidor
        local NoServidor = U.Dados and U.Dados.ServerEntity
        if Blink and NoServidor then
            pcall(function() Blink.Action.SellUnit.Fire(NoServidor) end)
            if Vendeu() then return true end
        end

        local Razao = tostring((not Ok and Certo) or Motivo or "o jogo não removeu a unidade")
        Passo.Falhas = (Passo.Falhas or 0) + 1
        if Passo.Falhas >= 3 then
            warn("[TowerMacro] venda pulada: " .. Razao)
            Aviso("Não consegui vender (" .. Razao .. "): pulando")
            return true
        end
        return false, "a unidade não foi vendida: " .. Razao
    elseif Passo.A == "priority" then
        Gameplay.UnitClient.setPriority(U.Entity, Passo.V)
    end
    return true
end

-- para só a tarefa: o toggle e o valor salvo continuam como o jogador deixou
local function PararReproducao()
    Tocando = false
    ToqueId += 1
end

-- vale para qualquer modo: se há uma base na partida, não é o lobby
local function NoLobbyDeVerdade()
    if (tonumber(Resumo().MaxBaseHealth) or 0) > 0 then return false end
    return Lugar ~= nil and NoLobby()
end

local function Tocar(EsperarProxima)
    -- o Toggle pode ter sido desligado antes desta função rodar
    if not Ligado() or Tocando then return end
    if Gravando then return end -- volta sozinho quando a gravação terminar
    local Lista = {}
    Tocando = true
    ToqueId += 1
    local Meu = ToqueId
    local function Ativa() return Tocando and Meu == ToqueId end

    task.spawn(function()
        -- aguarda o save do jogador antes de tentar reproduzir as unidades
        local function DadosProntos()
            local Ok, Pronto = pcall(function()
                return type(UserSave) == "table"
                    and type(UserSave.UnitPackage) == "table"
                    and type(UserSave.Owned) == "table"
            end)
            return Ok and Pronto
        end
        -- espera o tempo que for preciso, sem desligar o toggle
        local AvisoEm = os.clock() + 5
        while Ativa() and (not DadosProntos() or NoLobbyDeVerdade()) do
            if os.clock() > AvisoEm then
                AvisoEm = os.clock() + 30
                Aviso(not DadosProntos() and "Esperando os dados das suas unidades" or "Esperando entrar na partida")
            end
            task.wait(1)
        end
        if not Ativa() then return end

        -- depois de gravar, só começa na próxima partida
        if EsperarProxima then
            if not Acabou() then Aviso("O macro começa na próxima partida") end
            while Ativa() and not Acabou() do task.wait(1) end
        end

        local Aprendeu = false -- só a primeira partida depois de ligar ensina o mapa

        -- repete a cada partida, até o toggle ser desligado
        while Ativa() do
            Lista = CarregarMacro()
            local AvisoFim = os.clock() + 5
            while Ativa() and Acabou() do
                if os.clock() > AvisoFim then
                    AvisoFim = os.clock() + 30
                    Aviso("Esperando nova partida (estado do jogo: " .. Estado() .. ")")
                end
                task.wait(1)
            end

            -- AUTO DETECT MAP
local LimiteMapa = os.clock() + 30
while Ativa() and not MapaValido(MapaAtual()) and os.clock() < LimiteMapa do task.wait(0.5) end
if not Ativa() then return end
local Mapa, Mapas = MapaAtual(), Config.Mapas or {}

if Config.AutoDetectIniciar then
    local Achou = AcharDoMapa(Mapa)
    if not Achou and Mapa and MesmoMapa(Mapas[Config.Atual], Mapa) then Achou = Config.Atual end
    if Evento(Mapa) then
        Achou = AcharPeloChao(Mapa, true)
    elseif not Achou then
        Achou = AcharSemMapa(Mapa)
    end

    if Achou then
        Config.Atual = Achou
        ListaMacros:SetValue(Achou)
        Salvar()
        Lista = CarregarMacro()

        Aviso("Macro detectado: " .. Achou)
    else
        Lista = {}
        ExplicarMapas(Mapa)
    end

else
    -- MODO MANUAL: usa exatamente o macro que o jogador selecionou
    if #Lista == 0 then
        Aviso("O macro selecionado não tem ações gravadas")
    elseif Mapa and SoMapa(Mapa) ~= "baseplate"
        and (not Mapas[Config.Atual] or SoMapa(Mapas[Config.Atual]) == "baseplate") then
        -- macro sem mapa (ex.: importado no lobby): guarda o mapa em que foi usado
        Config.Mapas = Mapas
        Mapas[Config.Atual] = Mapa
        Salvar()
    end
end
-- Verifica se existe macro para executar
if #Lista == 0 then
    -- espera a partida acabar ou, no modo manual, um macro com ações ser escolhido
    local function Escolha()
        return tostring(Config.AutoDetectIniciar) .. tostring(Config.Atual) .. table.concat(Config.AutoDetectMacros, "|")
    end
    local Antes = Escolha()
    -- no Auto Detect, procura de novo se o mapa mudar (antes de carregar o jogo informa "Baseplate")
    while Ativa() and not Acabou() and Escolha() == Antes
        and (not Config.AutoDetectIniciar or MapaAtual() == Mapa)
        -- evento: o chão pode carregar depois, então continua testando
        and not (Config.AutoDetectIniciar and Evento(Mapa) and AcharPeloChao(Mapa))
        and (Config.AutoDetectIniciar or #CarregarMacro() == 0) do
        task.wait(2)
    end
    task.wait(1)

    continue
end

if Ativa() then
    VotarInicio()
end

-- sem tempo gravado: cada ação é feita assim que o jogo aceitar, na ordem
local Tiradas
Lista, Tiradas = SemVendasFalsas(Lista)
if Tiradas > 0 then Aviso(Tiradas .. " venda(s) falsa(s) foram ignoradas") end
AjustarSlots(Lista)
local Contagem = {}
for _, Passo in ipairs(Lista) do Contagem[Passo.A] = (Contagem[Passo.A] or 0) + 1 end
-- mostra o que o macro está conseguindo ler do jogo (ajuda a achar o erro)
local OkLer, Lidas = pcall(function() return Gameplay.GetLocalPlacedUnits() end)
local Leitura = "Mapa: " .. tostring(Resumo().Map) .. " | Dinheiro: " .. tostring(Dinheiro())
    .. " | Unidades: " .. (OkLer and tostring(#Lidas) or "erro")
    .. " | Envio: " .. (Blink and "OK" or "NÃO CARREGOU")
warn("[TowerMacro] " .. Leitura)
if not OkLer then warn("[TowerMacro] " .. tostring(Lidas)) end
if not Contagem.place then Aviso("Este macro não tem unidade para colocar: grave desde o começo da partida") end

local Pular = CriarFiltro(Aviso)
for Numero, Passo in ipairs(Lista) do
    if Pular(Passo) then continue end
    local Limite = os.clock() + 300
    local ProximoAviso = os.clock() + 3

    while Ativa() and not Acabou() do
        local Ok, Feito, Motivo = pcall(Executar, Passo)
        if Ok and Feito then
            -- MODO MANUAL: colocou unidade aqui, então este passa a ser o mapa do macro
            if not Aprendeu and not Config.AutoDetectIniciar and Passo.A == "place" and MapaValido(Mapa) then
                Aprendeu = true
                Config.Mapas = Config.Mapas or {}
                Config.Mapas[Config.Atual] = Mapa
                Salvar()
            end
            break
        end
        if os.clock() > ProximoAviso then
            ProximoAviso = os.clock() + 20
            local Texto = "Parado no passo " .. Numero .. " (" .. tostring(Passo.A) .. "): "
                .. tostring((not Ok and Feito) or Motivo or "o jogo recusou")
            warn("[TowerMacro] " .. Texto)
            Aviso(Texto)
        end

        local Esperar = Passo.A == "upgrade"
            and Perto(Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3]))

        if not Esperar and os.clock() > Limite then break end
        task.wait(1)
    end

    if not Ativa() or Acabou() then break end
                end
            -- espera a partida acabar antes de repetir o macro
            while Ativa() and not Acabou() do task.wait(0.2) end
        end -- while Ativa()
    end) -- task.spawn
end -- Tocar

---------------------------------------------------------------- compartilhar e importar

local Pedir = request or http_request or (syn and syn.request)
local LinkColado = ""

-- envia o macro pelo webhook: 1) o arquivo  2) o link fora do embed + o embed
local function EnviarMacro()
    if Config.URL == "" then return Aviso("Coloque a URL do webhook na aba Discord") end
    if not Pedir then return Aviso("Seu executor não consegue enviar ao Discord") end
    local Lista = CarregarMacro()
    if #Lista == 0 then return Aviso("Escolha um macro salvo") end

    local Nome = Config.Atual
    Lista[1].M = (Config.Mapas or {})[Nome] or Lista[1].M
    local ArquivoNome = (Nome:gsub("[^%w%-_]", "_")) .. ".json"
    -- separa a URL de parâmetros como ?thread_id=
    local Base, Extra = Config.URL:match("^([^?]*)%??(.*)$")
    Base = Base:gsub("/+$", "")
    local Destino = Base .. "?wait=true" .. (Extra ~= "" and ("&" .. Extra) or "")

    -- 1ª mensagem: o arquivo, para o Discord criar o link dele
    local Divisor = "----Macro" .. HttpService:GenerateGUID(false)
    local Corpo = "--" .. Divisor .. "\r\n"
        .. 'Content-Disposition: form-data; name="files[0]"; filename="' .. ArquivoNome .. '"\r\n'
        .. "Content-Type: application/json\r\n\r\n"
        .. HttpService:JSONEncode(Lista) .. "\r\n--" .. Divisor .. "--\r\n"

    local Ok, Link = pcall(function()
        local Res = Pedir({
            Url = Destino, Method = "POST",
            Headers = { ["Content-Type"] = "multipart/form-data; boundary=" .. Divisor },
            Body = Corpo
        })
        return HttpService:JSONDecode(Res.Body).attachments[1].url
    end)
    if not Ok then return Aviso("Falha ao enviar, confira o webhook") end
    if setclipboard then setclipboard(Link) end

    -- 2ª mensagem: link fora do embed e, dentro, o link copiável
    local OkEmbed, Res = pcall(Pedir, {
        Url = Destino, Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({
            content = Link,
            embeds = { {
                title = "Macro Uploader",
                description = "```\n" .. Link .. "\n```",
                fields = {
                    { name = "Total Steps", value = tostring(#Lista), inline = false },
                    { name = "Units", value = UnidadesDoMacro(Lista), inline = false }
                },
                color = AlterarAqui.CorEmbedMacro
            } }
        })
    })

    if OkEmbed and Res and Res.StatusCode and Res.StatusCode < 300 then
        Notificar("Enviado ao Discord")
    else
        Notificar("Enviado ao Discord")
    end
end

local function Importar()
    if LinkColado == "" then return Aviso("Cole o link primeiro") end
    local Ok, Lista = pcall(function() return HttpService:JSONDecode(game:HttpGet(LinkColado)) end)
    if not Ok or type(Lista) ~= "table" or not (Lista[1] and Lista[1].A and Lista[1].P) then
        return Aviso("Link inválido ou vencido")
    end
    -- confere todas as ações antes de salvar
    for _, Passo in ipairs(Lista) do
        local P = type(Passo) == "table" and Passo.P
        if not (P and type(Passo.A) == "string" and tonumber(P[1]) and tonumber(P[2]) and tonumber(P[3])) then
            return Aviso("Arquivo com ações incompletas: não foi importado")
        end
    end
    local Nome = LimparNome(NomeNovo)
    if Nome == "" then Nome = "Importado " .. (#Config.Macros + 1) end
    -- se o nome já tem ações gravadas, importa com outro nome
    if TemAcoes(Nome) then Nome = NomeLivre(Nome) end
    -- usa o mapa que veio no arquivo; sem ele, o mapa da partida atual
    Config.Mapas = Config.Mapas or {}
    Config.Mapas[Nome] = (type(Lista[1].M) == "string" and Lista[1].M) or (not (Lugar and NoLobby()) and MapaAtual()) or nil
    if SalvarMacro(Nome, Lista) then Notificar("Link importado") end
    -- limpa o campo, para o próximo "Criar macro" não importar de novo
    local Campo = Fluent.Options.Link
    if Campo then Campo:SetValue("") end
    LinkColado = ""
    if Config.Start and not Gravando then
        PararReproducao()
        task.defer(Tocar)
    end
end

---------------------------------------------------------------- interface da aba Macro

local Meus = TabMacro:AddSection("Meus macros")
local BotaoCriar

Meus:AddInput("Nome", {
    Title = "Nome do macro", Default = "", Placeholder = "Ex: Story fase 1",
    Callback = function(V)
        NomeNovo = V
        -- o botão mostra o nome que será criado
        local Nome = LimparNome(V)
        if BotaoCriar and BotaoCriar.SetTitle then
            BotaoCriar:SetTitle(Nome == "" and "Criar macro" or ("Criar: " .. Nome))
        end
    end
})

ListaMacros = Meus:AddDropdown("Macros", {
    Title = "Selecionar macro", Values = Config.Macros, Default = Config.Atual,
    Callback = function(V)
        if not V or V == Config.Atual then return end
        Config.Atual = V
        Salvar()
        if Config.Start and not Gravando then
            PararReproducao()
            task.defer(Tocar)
        end
    end
})

Meus:AddInput("Link", {
    Title = "Link do macro (opcional)",
    Default = "", Placeholder = "https://cdn.discordapp.com/...",
    Callback = function(V) LinkColado = V:match("https?://[^%s<>`\"]+") or V:match("^%s*(.-)%s*$") end
})

BotaoCriar = Meus:AddButton({
    Title = "Criar macro",
    Callback = function()
        if LinkColado ~= "" then return Importar() end -- com link, importa
        local Nome = LimparNome(NomeNovo)
        if Nome == "" then return Aviso("Digite um nome ou cole um link") end
        if table.find(Config.Macros, Nome) then
            ListaMacros:SetValue(Nome) -- já existe: só seleciona, sem apagar
            return Aviso(Nome .. " já existe e foi selecionado")
        end
        SalvarMacro(Nome, {})
    end
})

Meus:AddToggle("Gravar", {
    Title = "Gravar macro", Default = false,
    Callback = function(V)
        if V == Gravando then return end
        Gravando = V
        if V then
            PararReproducao() -- não grava e reproduz ao mesmo tempo
            -- usa o macro selecionado só se estiver vazio; nunca apaga ações salvas
            local Nome = Config.Atual
            if not (Nome and table.find(Config.Macros, Nome)) or TemAcoes(Nome) then
                Nome = LimparNome(NomeNovo)
                if Nome == "" then Nome = "Macro " .. (#Config.Macros + 1) end
                if TemAcoes(Nome) then Nome = NomeLivre(Nome) end
            end
            NomeGravacao = Nome
            Aviso("Gravando em: " .. Nome)
            return Gravar()
        end
        if Ligado() then task.defer(Tocar, true) end
        local Nome = NomeGravacao
        if #Passos == 0 then return Aviso("Nenhuma ação detectada") end
        local Total = { place = 0, upgrade = 0, sell = 0 }
        for _, Passo in ipairs(Passos) do Total[Passo.A] = (Total[Passo.A] or 0) + 1 end
        Aviso("Gravação: colocar " .. Total.place .. " | evoluir " .. Total.upgrade .. " | vender " .. Total.sell)
        if Total.place == 0 then Aviso("Nenhuma colocação foi detectada: grave de novo desde o começo") end
        Passos[1].M = MapaGravado
        if SalvarMacro(Nome, Passos) then Notificar("Macro gravado") end
        Config.Mapas = Config.Mapas or {}
        Config.Mapas[Nome] = MapaGravado
        Salvar()
    end
})

Opcao(Meus, "Start", "Ativar macro", function(V)
    if V then
        -- ligar o manual desliga o Auto Detect: só um dos dois por vez
        if Config.AutoDetectIniciar then
            Config.AutoDetectIniciar = false
            Salvar()
            local Iniciar = Fluent.Options.AutoDetectIniciar
            if Iniciar then Iniciar:SetValue(false) end
            PararReproducao()
        end
        if Gravando then
            return Aviso("O macro vai começar depois da gravação")
        end
        if not Tocando then
            task.defer(Tocar)
        end
    elseif not Config.AutoDetectIniciar then
        -- só interrompe a tarefa, sem chamar SetValue de novo
        PararReproducao()
    end
end)

Meus:AddButton({
    Title = "Enviar ao Discord", Description = "Coloque primeiro a sua webhook",
    Callback = EnviarMacro
})
local function ApagarMacro(Nome)
    local Posicao = table.find(Config.Macros, Nome)
    if not Posicao then return end
    local Tocava = Tocando
    PararReproducao()
    pcall(function() writefile(Arquivo(Nome) .. ".bak", readfile(Arquivo(Nome))) end)
    pcall(function() delfile(Arquivo(Nome)) end)

    table.remove(Config.Macros, Posicao)
    Config.Apagados[Nome] = true
    if Config.Mapas then Config.Mapas[Nome] = nil end
    Config.Atual = nil
    ListaMacros:SetValues(Config.Macros)
    ListaMacros:SetValue(nil)

    local Marcados = {}
    for _, Outro in ipairs(Config.AutoDetectMacros) do
        if Outro ~= Nome then Marcados[Outro] = true end
    end
    if ListaAutoDetect then
        ListaAutoDetect:SetValues(Config.Macros)
        ListaAutoDetect:SetValue(Marcados)
    end
    Salvar()
    if Tocava and Ligado() then task.defer(Tocar) end
    Aviso(Nome .. " foi apagado")
end

Meus:AddButton({
    Title = "Apagar macro selecionado",
    Callback = function()
        local Nome = Config.Atual
        if Gravando then return Aviso("Pare a gravação antes de apagar") end
        if not Nome or not table.find(Config.Macros, Nome) then return Aviso("Selecione um macro") end
        Window:Dialog({
            Title = "Apagar macro",
            Content = "Apagar \"" .. Nome .. "\"?",
            Buttons = {
                { Title = "Apagar", Callback = function() ApagarMacro(Nome) end },
                { Title = "Cancelar" },
            },
        })
    end
})

-- AUTO DETECT MAP
local Detectar = TabMacro:AddSection("Auto Detect Map") -- seção é criada na aba, não em outra seção

ListaAutoDetect = Detectar:AddDropdown("AutoDetectMacros", {
    Title = "Selecionar macros salvos",
    Values = Config.Macros,
    Default = Config.AutoDetectMacros,
    Multi = true,
    Save = false,
    MaxHeight = 180,

    Callback = function(Escolhidos)
        local Lista = {}

        for Nome, Marcado in pairs(Escolhidos or {}) do
            if type(Marcado) == "string" then
                table.insert(Lista, Marcado)
            elseif Marcado then
                table.insert(Lista, Nome)
            end
        end

        table.sort(Lista)
        Config.AutoDetectMacros = Lista
        Salvar()
    end
})

local ToggleDetectar

ToggleDetectar = Detectar:AddToggle("AutoDetectIniciar", {
    Title = "Iniciar",
    Default = Config.AutoDetectIniciar == true,
    Save = false,

    Callback = function(V)
        if not V and not Config.AutoDetectIniciar then return end

        if V and #Config.AutoDetectMacros == 0 then
            Aviso("Selecione pelo menos um macro na lista")
        end

        local Mudou = V ~= (Config.AutoDetectIniciar == true)
        Config.AutoDetectIniciar = V
        Salvar()
        if not Mudou then return end

        PararReproducao()
        if V then
            -- o "Ativar macro" fica desligado enquanto o Auto Detect está ligado
            Config.Start = false
            Salvar()
            local Ativar = Fluent.Options.Start
            if Ativar then Ativar:SetValue(false) end
            task.defer(Tocar)
            Aviso("Auto Detect Map iniciado")
        else
            if Config.Start then task.defer(Tocar) end
            Aviso("Auto Detect Map desativado")
        end
    end
})

-- autoload do macro: continua só se o jogador deixou ligado
task.defer(function()
    if not Fluent.Unloaded and Ligado() then Tocar() end
end)

---------------------------------------------------------------- colocar unidade

local Colocar = TabMacro:AddSection("Colocar unidades")

Config.Marcadas = Config.Marcadas or {} -- slots ligados, ex.: ["1"] = true
Config.Ordem = Config.Ordem or {}       -- slots que vão primeiro
Config.Onde = Config.Onde or "Perto de mim"
local Colocando, VezColocar = false, 0

local function UuidDoSlot(i)
    local Ok, Uuid = pcall(function() return UserSave.UnitPackage["U" .. i] end)
    return Ok and type(Uuid) == "string" and Uuid ~= "" and Uuid or nil
end

local function NomeDoSlot(i)
    local Ok, Nome = pcall(function()
        local Item = Owned.ById(UserSave.Owned, "Unit", UuidDoSlot(i))
        local Dados = UnitConfig and UnitConfig.Get(Item.Name)
        return tostring(Dados and Dados.DisplayName or Item.Name)
    end)
    return "Slot " .. i .. (Ok and " - " .. Nome or "")
end

local Rotulos, SlotDoRotulo = {}, {}
for i = 1, 6 do
    local Rotulo, Id = NomeDoSlot(i), tostring(i)
    Rotulos[i], SlotDoRotulo[Rotulo] = Rotulo, Id
    Colocar:AddToggle("Unidade" .. i, {
        Title = Rotulo, Default = Config.Marcadas[Id] == true,
        Callback = function(V)
            Config.Marcadas[Id] = V or nil
            Salvar()
        end
    })
end

-- cada escolha entra no fim da fila de prioridade
local ListaOrdem
ListaOrdem = Colocar:AddDropdown("Primeiro", {
    Title = "Colocar primeiro", Values = Rotulos,
    Callback = function(V)
        local Id = V and SlotDoRotulo[V]
        if not Id then return end
        if not table.find(Config.Ordem, Id) then table.insert(Config.Ordem, Id) end
        Salvar()
        local Nomes = {}
        for n, Slot in ipairs(Config.Ordem) do Nomes[n] = n .. "º " .. NomeDoSlot(tonumber(Slot)) end
        Aviso(table.concat(Nomes, ", "))
        task.defer(function() ListaOrdem:SetValue(nil) end)
    end
})
Colocar:AddButton({
    Title = "Limpar ordem",
    Callback = function()
        table.clear(Config.Ordem)
        Salvar()
        Aviso("Ordem limpa")
    end
})
Colocar:AddDropdown("OndeColocar", {
    Title = "Onde", Values = { "Perto de mim", "Começo do caminho" }, Default = Config.Onde,
    Callback = function(V) Config.Onde = V; Salvar() end
})

-- ponto de partida da procura
local function Centro()
    if Config.Onde == "Perto de mim" then
        local Char = Player.Character
        local Raiz = Char and Char:FindFirstChild("HumanoidRootPart")
        return Raiz and Raiz.Position
    end
    local Ok, Ponto = pcall(function()
        local Rota = GameObject.DataAtom().Path
        for Id = 0, 20 do
            if Caminho.hasRoute(Rota, Id) then return Caminho.getPositionAt(Rota, Id, 8, true) end
        end
    end)
    return Ok and Ponto or nil
end

-- pontos ao longo de todas as rotas, para não tentar colocar em cima delas
local DISTANCIA_DO_CAMINHO = 5 -- aumente se o jogo ainda recusar perto do caminho

local RotasSalvas, RotasEm = nil, 0

local function PontosDoCaminho()
    if RotasSalvas and os.clock() - RotasEm < 30 then return RotasSalvas end
    local Pontos = {}
    pcall(function()
        local Rota = GameObject.DataAtom().Path
        for Id = 0, 20 do
            if Caminho.hasRoute(Rota, Id) then
                for D = 0, 600, 3 do
                    local P = Caminho.getPositionAt(Rota, Id, D, true)
                    if P then table.insert(Pontos, P) end
                end
                task.wait() -- uma rota por quadro, para a tela não congelar
            end
        end
    end)
    if #Pontos > 0 then RotasSalvas, RotasEm = Pontos, os.clock() end
    return Pontos
end

local function NoCaminho(Pos, Pontos)
    for _, P in ipairs(Pontos) do
        local Dx, Dz = P.X - Pos.X, P.Z - Pos.Z
        if Dx * Dx + Dz * Dz < DISTANCIA_DO_CAMINHO ^ 2 then return true end
    end
    return false
end

-- coloca uma unidade; devolve false se o jogo não aceitar nenhum ponto
local function ColocarUnidade(Uuid, Ativa)
    local Meio = Centro()
    if not Meio then Aviso("Não achei esse local") return false end

    local Tentativas, Rotas = 0, PontosDoCaminho()
    for Raio = 4, 24, 4 do
        for Angulo = 0, 315, 45 do
            if not Ativa() then return false end
            local Rad = math.rad(Angulo)
            local Ponto = Meio + Vector3.new(math.cos(Rad) * Raio, 0, math.sin(Rad) * Raio)
            local Piso = Chao(Ponto)

            if Piso and not Perto(Piso.Position) and not NoCaminho(Piso.Position, Rotas) then
                Blink.Action.PlaceUnit.Fire({ uuid = Uuid, position = Piso.Position, rotation = 0 })
                task.wait(1)
                if Perto(Piso.Position) then return true end
                Tentativas += 1
                if Tentativas >= 8 then return false end
            end
        end
    end
    return false
end

-- primeiro os slots da ordem, depois os outros marcados
local function Fila()
    local Saida = {}
    for _, Id in ipairs(Config.Ordem) do
        if Config.Marcadas[Id] then table.insert(Saida, Id) end
    end
    for i = 1, 6 do
        local Id = tostring(i)
        if Config.Marcadas[Id] and not table.find(Saida, Id) then table.insert(Saida, Id) end
    end
    return Saida
end

local Avisados = {} -- cada aviso aparece uma vez por ativação
local function AvisarColocar(Texto)
    if not Avisados[Texto] then Avisados[Texto] = true Aviso(Texto) end
end

local function ColocarTodas(Ativa)
    local Lista = Fila()
    if #Lista == 0 then return AvisarColocar("Ligue pelo menos uma unidade") end

    for _, Id in ipairs(Lista) do
        local Uuid = UuidDoSlot(Id)
        if Uuid then
            -- espera entrar na partida e juntar o dinheiro
            while Ativa() and (NoLobbyDeVerdade() or Acabou() or not Paga(PrecoColocar(Uuid))) do task.wait(1) end
            if not Ativa() then return end
            if not ColocarUnidade(Uuid, Ativa) and Ativa() then
                AvisarColocar("Não consegui colocar " .. NomeDoSlot(tonumber(Id)))
            end
        end
    end
end

Colocar:AddToggle("ColocarAtivo", {
    Title = "Colocar unidades", Default = Config.ColocarAtivo == true,
    Callback = function(V)
        Config.ColocarAtivo = V
        Salvar()
        if V == Colocando then return end
        Colocando = V
        VezColocar += 1
        if not V then return end
        local Meu = VezColocar
        local function Ativa() return Colocando and Meu == VezColocar and not Fluent.Unloaded end

        table.clear(Avisados)
        task.spawn(function()
            -- repete até o toggle ser desligado
            while Ativa() do
                local Ok, Erro = pcall(ColocarTodas, Ativa)
                if not Ok then AvisarColocar("Erro ao colocar: " .. tostring(Erro)) end
                task.wait(2)
            end
        end)
    end
})

--==================================================================
-- 6. ABA DISCORD
--    Webhook e aviso do resultado da partida
--==================================================================

---------------------------------------------------------------- dados do jogador

local Foto = nil
local function FotoJogador()
    if not Foto then
        pcall(function()
            local D = HttpService:JSONDecode(game:HttpGet(
                "https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds="
                .. Player.UserId .. "&size=150x150&format=Png"))
            Foto = D.data[1].imageUrl
        end)
    end
    return Foto
end

local SaveAtoms = nil
local function NivelJogador()
    local Nivel
    local Ok = pcall(function()
        SaveAtoms = SaveAtoms or Modulo("Core", "State", "SaveAtoms")
        local Atom = SaveAtoms.Main and SaveAtoms.Main.Level
        if type(Atom) == "function" then Nivel = Atom() end
    end)
    if Ok and (type(Nivel) == "number" or type(Nivel) == "string") then
        return tostring(Nivel)
    end
    return "não encontrado"
end

local function Numeros()
    local Saida, Vistos = {}, {}
    local function Ler(Tabela, Caminho, Nivel)
        if Nivel > 5 or Vistos[Tabela] then return end
        Vistos[Tabela] = true
        for Chave, Valor in pairs(Tabela) do
            local Nome = Caminho == "" and tostring(Chave) or (Caminho .. "." .. tostring(Chave))
            if type(Valor) == "number" then
                Saida[Nome] = Valor
            elseif type(Valor) == "table" then
                Ler(Valor, Nome, Nivel + 1)
            end
        end
    end
    if type(UserSave) == "table" then pcall(Ler, UserSave, "", 1) end
    return Saida
end

---------------------------------------------------------------- recompensas

-- palavras do caminho que indicam quantidade, e não o nome do item
local Genericos = { amount = true, count = true, quantity = true, qty = true, value = true, owned = true, total = true }

-- tira só o nome do item de um caminho como "Data.Items.TraitReroll.Amount"
local function NomeDoItem(Caminho)
    local Partes = string.split(Caminho, ".")
    local i = #Partes
    while i > 1 and (Genericos[Partes[i]:lower()] or tonumber(Partes[i])) do i -= 1 end

    -- se o item for guardado por código, tenta achar o nome dentro dele
    local Obj = UserSave
    for j = 1, i do
        if type(Obj) ~= "table" then break end
        local Proximo = Obj[Partes[j]]
        if Proximo == nil then Proximo = Obj[tonumber(Partes[j])] end
        Obj = Proximo
    end
    if type(Obj) == "table" then
        for _, Campo in ipairs({ "DisplayName", "Name", "name", "ItemId", "Id", "id" }) do
            if type(Obj[Campo]) == "string" then return Obj[Campo] end
        end
    end
    return Partes[i]
end

local function Recompensas(Antes)
    local Ganhos, Totais = {}, {}
    for Caminho, Valor in pairs(Numeros()) do
        local Ganho = Valor - (Antes[Caminho] or 0)
        if Ganho > 0 then
            local Nome = NomeDoItem(Caminho)
            Ganhos[Nome] = (Ganhos[Nome] or 0) + Ganho
            Totais[Nome] = (Totais[Nome] or 0) + Valor
        end
    end
    local Itens = {}
    for Nome, Ganho in pairs(Ganhos) do
        table.insert(Itens, { Nome = Nome, Qtd = Ganho, Total = Totais[Nome] })
    end
    table.sort(Itens, function(A, B) return A.Nome < B.Nome end)
    return Itens
end

---------------------------------------------------------------- texto da mensagem

-- ícones de gema e ouro: pode trocar por emojis do seu servidor (<:nome:id>)
local EmojiGema, EmojiOuro = "💎", "🪙"
local InicioScript = os.clock()

local function Tempo(Seg)
    Seg = math.max(0, math.floor(tonumber(Seg) or 0))
    return string.format("%02d:%02d:%02d", Seg // 3600, Seg % 3600 // 60, Seg % 60)
end

local function Milhar(N)
    local T = tostring(math.floor(N)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (T:gsub("^,", ""))
end

-- procura o saldo no save pelo nome do campo
local function Saldo(...)
    local Todos = Numeros()
    for _, Procurado in ipairs({ ... }) do
        for Caminho, Valor in pairs(Todos) do
            local Partes = string.split(Caminho:lower(), ".")
            if Partes[#Partes] == Procurado then return Milhar(Valor) end
        end
    end
    return "não encontrado"
end

local function UnidadesEquipadas()
    local Linhas = {}
    for Slot = 1, 6 do
        pcall(function()
            local Uuid = UserSave.UnitPackage["U" .. Slot]
            if not Uuid or Uuid == "" then return end
            local Item = Owned.ById(UserSave.Owned, "Unit", Uuid)
            if not Item then return end
            local Dados = UnitConfig and UnitConfig.Get(Item.Name)
            table.insert(Linhas, tostring(Dados and Dados.DisplayName or Item.Name))
        end)
    end
    return #Linhas > 0 and table.concat(Linhas, "\n") or "não encontradas"
end

local function NomeDoJogo()
    local Ok, Info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
    end)
    return Ok and Info.Name or "Macro"
end

local function TextoPartida()
    return "**Player Infos**"
        .. "\n**User :** ||" .. Player.Name .. "||"
        .. "\n**Level :** " .. NivelJogador()
        .. "\n\n**Player Stats**"
        .. "\n" .. EmojiGema .. " " .. Saldo("gems", "gem", "diamonds")
        .. "\n" .. EmojiOuro .. " " .. Saldo("gold", "coins", "money")
        .. "\n\n**Player Units**\n" .. UnidadesEquipadas()
end

local function TextoMatch(R, Duracao, Resultado)
    return "Stage: " .. tostring(R.Map) .. " | " .. tostring(R.Mode)
        .. "\nDifficulty: " .. tostring(R.Difficulty)
        .. "\n" .. Tempo(Duracao) .. " - Wave " .. tostring(R.Wave) .. " / " .. tostring(R.MaxWave)
        .. " - " .. Resultado
        .. "\nTotal: " .. Tempo(Config.TempoTotal) .. " | " .. (Config.Runs or 0) .. " Runs"
end

local function RodapeAtual()
    return "Macro Slaman - (" .. Tempo(os.clock() - InicioScript) .. ")"
end

---------------------------------------------------------------- envio

local function Enviar(Titulo, Texto, Cor, Itens, Rodape, MatchTexto)
    if Config.URL == "" or not Pedir then return false end
    local Icone = FotoJogador()
    local Principal = {
        thumbnail = Icone and { url = Icone } or nil,
        title = Titulo,
        description = Texto,
        color = Cor,
        footer = Rodape and { text = Rodape } or nil,
        timestamp = DateTime.now():ToIsoDate(),
        fields = {}
    }

    -- Rewards aparece primeiro; Match Results fica logo abaixo
    local LinhasRewards = {}
    for _, Item in ipairs(Itens or {}) do
        local Linha = "+" .. tostring(Item.Qtd) .. " " .. tostring(Item.Nome)
        if Item.Total ~= nil then Linha ..= " | Total: " .. tostring(Item.Total) end
        table.insert(LinhasRewards, Linha)
    end

    if #LinhasRewards > 0 then
        table.insert(Principal.fields, {
            name = "Rewards",
            value = table.concat(LinhasRewards, "\n"):sub(1, 1024),
            inline = false
        })
    end

    if MatchTexto and MatchTexto ~= "" then
        table.insert(Principal.fields, {
            name = "Match Results",
            value = MatchTexto:sub(1, 1024),
            inline = false
        })
    end

    local Ok, Res = pcall(Pedir, {
        Url = Config.URL,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({ embeds = { Principal } })
    })
    return Ok and Res and Res.StatusCode and Res.StatusCode < 300
end

---------------------------------------------------------------- interface da aba Discord

local Discord = TabDiscord:AddSection("Webhook")
Discord:AddInput("URL", {
    Title = "URL do Webhook", Default = Config.URL, Finished = true,
    Placeholder = "https://discord.com/api/webhooks/...",
    Callback = function(V) Config.URL = V:match("^%s*(.-)%s*$"); Salvar() end
})
Opcao(Discord, "Avisar", "Ativar webhook")
Discord:AddButton({
    Title = "Testar Webhook",
    Callback = function()
        local Ok = Enviar(NomeDoJogo(), TextoPartida(), 0x3498DB, nil, RodapeAtual(), TextoMatch(Resumo(), 0, "TESTE"))
        if Ok then Notificar("Enviado ao Discord") end
    end
})

---------------------------------------------------------------- aviso no fim de cada partida

task.spawn(function()
    task.wait(3) -- deixa a Gui abrir antes de ler o save inteiro
    local Antes, Terminou = Numeros(), Acabou()
    local SemFim = 0
    while not Fluent.Unloaded do
        local Fim = Acabou()
        if Fim and not Terminou then
            local R = Resumo()
            local Duracao = 0
            pcall(function() Duracao = Gameplay.GetMatchClock() end)
            local E = Estado():lower()
            local Venceu = E == "victory" or (E ~= "defeat" and (tonumber(R.BaseHealth) or 0) > 0)
            Config.Runs = (Config.Runs or 0) + 1
            Config.TempoTotal = (Config.TempoTotal or 0) + (tonumber(Duracao) or 0)
            Salvar()
            if Config.Avisar and Config.URL ~= "" then
                -- envia assim que as recompensas param de mudar, sem esperar um tempo fixo
                local Ok, Erro = pcall(function()
                    local Itens, Anterior = {}, nil
                    local Limite = os.clock() + AlterarAqui.EsperaRecompensa
                    task.wait(1.5)
                    while true do
                        Itens = Recompensas(Antes)
                        local Partes = {}
                        for _, Item in ipairs(Itens) do
                            table.insert(Partes, Item.Nome .. "=" .. tostring(Item.Qtd))
                        end
                        local Atual = table.concat(Partes, ";")
                        if (#Itens > 0 and Atual == Anterior) or os.clock() >= Limite then break end
                        Anterior = Atual
                        task.wait(0.75)
                    end
                    Enviar(NomeDoJogo(), TextoPartida(),
                        Venceu and 0x00FF00 or 0xE74C3C, Itens, RodapeAtual(),
                        TextoMatch(R, Duracao, Venceu and "VICTORY" or "DEFEAT"))
                end)
                if not Ok then warn("[Macro] Webhook: " .. tostring(Erro)) end
            end
            WebhookFeito = true
            Terminou = true
        elseif Fim then
            SemFim = 0
        elseif Terminou then
            -- só libera outro aviso após 5 s seguidos fora do fim da partida
            SemFim += 1
            if SemFim >= 5 then
                Terminou, SemFim = false, 0
                Antes = Numeros()
            end
        end
        task.wait(1)
    end
end)

--==================================================================
-- 7. ABA CÓDIGOS
--    Resgatar todos os códigos
--==================================================================

do
-- usada só se o CodesConfig do jogo não carregar
local CodigosReserva = { "RELEASE", "EA", "XMAS", "NEWYEAR", "REROLL", "CAPSULE" }

-- lê a lista de códigos direto do jogo, para acompanhar as atualizações
local CodesConfig = Modulo("Features", "RedeemCode", "Shared", "CodesConfig")

local function ListarCodigos()
    local Lista, Total = {}, 0
    for _, Dados in ipairs(CodesConfig and CodesConfig.Codes or {}) do
        if type(Dados.code) == "string" then
            Total += 1
            -- pula os que a sua conta já resgatou
            local Ok, Usado = pcall(function()
                return UserSave.Codes.Redeemed[Dados.code:upper()] == true
            end)
            if not (Ok and Usado) then table.insert(Lista, Dados.code) end
        end
    end
    if Total == 0 then return CodigosReserva end
    return Lista
end

-- procura no BlinkClient um envio com "redeem" ou "code" no nome
local function AcharResgate()
    -- mesmo envio que a tela de códigos do jogo usa
    local Ok, Direto = pcall(function() return Blink.RedeemCode.Redeem.Fire end)
    if Ok and Direto then return Direto end
    for NomeGrupo, Grupo in pairs(Blink or {}) do
        if type(Grupo) == "table" then
            for Nome, Item in pairs(Grupo) do
                local Completo = (tostring(NomeGrupo) .. "." .. tostring(Nome)):lower()
                if type(Item) == "table" and (Completo:find("redeem") or Completo:find("code")) then
                    local Envio = Item.Invoke or Item.Fire
                    if Envio then return Envio end
                end
            end
        end
    end
end

local function Resgatar(Lista)
    local Envio = AcharResgate()
    if not Envio then
        return Aviso("Não achei o envio de códigos. Use a tela do jogo")
    end
    if #Lista == 0 then
        return Aviso("Você já resgatou todos os códigos")
    end
    Notificar("Usando todos os códigos disponíveis")
    task.spawn(function()
        for _, Codigo in ipairs(Lista) do
            local Ok = pcall(Envio, Codigo)
            Aviso(Codigo .. (Ok and ": enviado" or ": falhou"))
            task.wait(2)
        end
    end)
end

TabCodigos:AddButton({ Title = "Usar todos os códigos", Callback = function() Resgatar(ListarCodigos()) end })
end

--==================================================================
-- 8. ABA AJUSTES  (aparece dentro de Settings)
--    Diminuir gráficos e Auto Execute. O tema é escolhido na própria Gui.
--==================================================================

local Leve, Originais, Conexoes, VezGrafico = false, {}, {}, 0
local Lighting = game:GetService("Lighting")

local function Definir(Obj, Prop, Valor)
    local Ok, Atual = pcall(function() return Obj[Prop] end)
    if not Ok or Atual == Valor then return end
    Originais[Obj] = Originais[Obj] or {}
    if Originais[Obj][Prop] == nil then Originais[Obj][Prop] = Atual end
    pcall(function() Obj[Prop] = Valor end)
end

-- efeitos, sombras e nomes sobre a cabeça
local function Otimizar(Obj)
    if Obj:IsA("ParticleEmitter") or Obj:IsA("Trail") or Obj:IsA("Beam")
        or Obj:IsA("Fire") or Obj:IsA("Smoke") or Obj:IsA("Sparkles")
        or Obj:IsA("PostEffect") or Obj:IsA("BillboardGui") then
        Definir(Obj, "Enabled", false)
    elseif Obj:IsA("BasePart") then
        Definir(Obj, "CastShadow", false)
    elseif Obj:IsA("Humanoid") then
        Definir(Obj, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
    end
end

-- esconde as suas unidades colocadas (elas continuam no jogo)
local function EsconderUnidades()
    local Ok, Lista = pcall(function() return Gameplay.GetLocalPlacedUnits() end)
    if not Ok then return end
    for _, U in pairs(Lista) do
        if U.Model then
            for _, Parte in ipairs(U.Model:GetDescendants()) do
                if Parte:IsA("BasePart") or Parte:IsA("Decal") then
                    Definir(Parte, "LocalTransparencyModifier", 1)
                end
            end
        end
    end
end

local function GraficoLeve(Ligar)
    if Ligar == Leve then return end
    Leve = Ligar
    VezGrafico += 1
    local Meu = VezGrafico

    for _, Conexao in ipairs(Conexoes) do Conexao:Disconnect() end
    table.clear(Conexoes)

    if not Ligar then
        for Obj, Props in pairs(Originais) do
            for Prop, Valor in pairs(Props) do
                pcall(function() Obj[Prop] = Valor end)
            end
        end
        table.clear(Originais)
        return
    end

    Definir(Lighting, "GlobalShadows", false)
    table.insert(Conexoes, workspace.DescendantAdded:Connect(Otimizar))

    task.spawn(function()
        for _, Raiz in ipairs({ workspace, Lighting }) do
            for i, Obj in ipairs(Raiz:GetDescendants()) do
                if Meu ~= VezGrafico then return end
                Otimizar(Obj)
                if i % 200 == 0 then task.wait() end -- divide o trabalho
            end
        end
        while Leve and Meu == VezGrafico do
            EsconderUnidades()
            -- esquece objetos já destruídos, para não acumular memória
            for Obj in pairs(Originais) do
                if not Obj:IsDescendantOf(game) then Originais[Obj] = nil end
            end
            task.wait(2)
        end
    end)
end

local Ajustes = TabAjustes:AddSection("Desempenho")
Opcao(Ajustes, "Grafico", "Diminuir gráficos", GraficoLeve)
Opcao(Ajustes, "AutoExecute", "Auto Execute", function(V)
    if V and not ArmarAutoExecute() then
        Aviso("Seu executor não tem queue_on_teleport")
    end
end)

local Aparencia = TabAjustes:AddSection("Aparência")
local function UsarTema(Nome)
    if not table.find(Fluent.Themes, Nome) then return end
    Fluent:SetTheme(Nome)
    Config.Tema = Nome
    Salvar()
end
Aparencia:AddDropdown("Tema", {
    Title = "Tema", Values = Fluent.Themes, Default = Config.Tema or "Dark", Callback = UsarTema
})
if Config.Tema then UsarTema(Config.Tema) end

--==================================================================
-- 9. FINALIZAÇÃO
--==================================================================

-- fechar a interface também encerra a reprodução
pcall(function()
    Fluent:OnUnload(function() PararReproducao() end)
end)

Window:SelectTab(1)

end, function(E) return tostring(E) .. "\n" .. debug.traceback() end)

if not Montou then
    warn("[TowerMacro] " .. ErroMontagem)
    if setclipboard then pcall(setclipboard, ErroMontagem) end
end
