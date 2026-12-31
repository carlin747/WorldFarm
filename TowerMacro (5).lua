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
local Genv = (getgenv and getgenv()) or _G
if Genv.TowerMacro and not Genv.TowerMacro.Unloaded then return end

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/carlin747/TemasUI/main/Temas.lua"))()
local Fluent = Library.Fluent({
    Icon = 110130741609463,
    Home = false,
    Tabs = false
})
Genv.TowerMacro = Fluent -- marca já aqui, para não abrir duas cópias

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Player = Players.LocalPlayer

local function Modulo(...)
    local Obj = RS
    for _, Nome in ipairs({ ... }) do
        Obj = Obj and Obj:WaitForChild(Nome, 10)
    end
    local Ok, Resultado = pcall(require, Obj)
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
    Mapa = nil, Dificuldade = nil, AutoStartSala = false, Reconectar = false, AutoQuests = false, LobbyId = nil }

pcall(function()
    for Chave, Valor in pairs(HttpService:JSONDecode(readfile(ArquivoConfig))) do Config[Chave] = Valor end
end)

-- "Ativar macro" fica salvo: só o jogador desliga
Config.AutoDetectMacros = Config.AutoDetectMacros or {}

local function Salvar()
    pcall(function() writefile(ArquivoConfig, HttpService:JSONEncode(Config)) end)
end

pcall(function()
    for _, Caminho in ipairs(listfiles("")) do
        local Nome = tostring(Caminho):match("tower_macro_([^/\\]+)%.json$")
        if Nome and not table.find(Config.Macros, Nome) then table.insert(Config.Macros, Nome) end
    end
end)
Salvar()

--==================================================================
-- 2. JANELA E ABAS
--==================================================================

local Window = Fluent:CreateWindow({ Title = "TowerMacro", SubTitle = "Anime Guardians | Slaman" })

local TabInicio = Window:AddTab({ Title = "Início", Icon = "home" })
local TabMacro = Window:AddTab({ Title = "Macro", Icon = "play" })
local TabDiscord = Window:AddTab({ Title = "Discord", Icon = "send" })
local TabCodigos = Window:AddTab({ Title = "Códigos", Icon = "gift" })
local TabAjustes = Window:AddTab({ Title = "Ajustes", Icon = "settings" })

local function Aviso(Texto)
    Fluent:Notify({ Title = "Macro", Content = Texto, Duration = 4 })
end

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
        Votado = true
        pcall(function() Gameplay.VoteStart() end)
    end
end

--==================================================================
-- 4. ABA INÍCIO
--    Auto Start, Auto Replay, Auto Next, Auto Upgrade,
--    Vender tudo, Auto Reconnect, Mapa, Dificuldade e Start
--==================================================================

-- a ordem das seções na tela é a ordem em que são criadas
local SecMapa = TabInicio:AddSection("Mapa")

Parte("Mapa e Dificuldade", function()
if Sala and Catalogo and Lugar then
    -- save vazio: serve só para listar todos os mapas (os bloqueados o jogo recusa)
    local Vazio = { Stages = { Clears = {}, Stars = {}, Best = {}, Waves = {}, InfinityWaves = {}, WaveRewards = {} } }

    local Mapas, Dificuldades = {}, {}
    local Ok, Lista = pcall(Catalogo.List, Vazio)
    if Ok then
        for _, Fase in ipairs(Lista) do
            if not Fase.Hidden then
                table.insert(Mapas, Fase.Stage)
                Dificuldades[Fase.Stage] = Fase.Difficulties
            end
        end
    else
        Aviso("Não consegui listar os mapas")
        warn(Lista)
    end

    local ListaDificuldade
    SecMapa:AddDropdown("Mapa", {
        Title = "Mapa", Values = Mapas, Default = Config.Mapa,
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
            if Config.AutoStartSala and NoLobby() then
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
end

local WebhookFeito = false -- a aba Discord marca quando o aviso já saiu

task.spawn(function()
    local Enviado, EnviadoEm = false, 0
    task.wait(3) -- espera a partida carregar
    while not Fluent.Unloaded do
        if not Acabou() then
            Enviado = false
            WebhookFeito = false
            VotarInicio()
        else
            Votado = false
            if not Enviado and (Config.Repetir or Config.Proximo) then
                task.wait(AlterarAqui.EsperaReplay)
                -- com webhook ligado, espera o aviso com as recompensas sair
                local Limite = os.clock() + AlterarAqui.EsperaWebhook
                while Config.Avisar and Config.URL ~= "" and not WebhookFeito and os.clock() < Limite do
                    task.wait(0.2)
                end
                if Acabou() and not Fluent.Unloaded then
                    local Venceu = (tonumber(Resumo().BaseHealth) or 0) > 0
                    local Proximo = Config.Proximo and Venceu and AcharProximo()
                    if Proximo then
                        Enviado = pcall(Proximo)
                    elseif Config.Repetir then
                        Enviado = pcall(function() Blink.GameResult.Replay.Fire() end)
                    elseif Config.Proximo and Venceu then
                        Enviado = true
                        Aviso("Não achei o envio do Next neste jogo")
                    end
                    -- sem botão de Next, avisa uma vez só; nos outros casos pode tentar de novo
                    local SemNext = Config.Proximo and Venceu and not Proximo and not Config.Repetir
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
local NomeGravacao = nil
local ListaAutoDetect = nil

---------------------------------------------------------------- arquivos

local function Arquivo(Nome) return "tower_macro_" .. Nome .. ".json" end

local function LimparNome(Nome)
    return (Nome:gsub('[\\/:*?"<>|%c]', ""):match("^%s*(.-)%s*$"))
end

local function SalvarMacro(Nome, Lista)
    local Ok = pcall(function()
        writefile(Arquivo(Nome), HttpService:JSONEncode(Lista))
    end)

    if not Ok then
        return Aviso("Seu executor não conseguiu salvar o arquivo")
    end

    if not table.find(Config.Macros, Nome) then
        table.insert(Config.Macros, Nome)
    end

    Config.Atual = Nome
    Salvar()

    ListaMacros:SetValues(Config.Macros)
    ListaMacros:SetValue(Nome)

    if ListaAutoDetect then
        local Marcados = {}
        for _, N in ipairs(Config.AutoDetectMacros) do Marcados[N] = true end
        ListaAutoDetect:SetValues(Config.Macros)
        ListaAutoDetect:SetValue(Marcados)
    end

    Aviso(Nome .. ": " .. #Lista .. " ações salvas")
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
    if not Ok then return nil end
    local Direto = tonumber(Sel)
    if Direto and Direto >= 1 and Direto <= 6 then return Direto end
    if type(Sel) ~= "table" then return nil end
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

local function MapaAtual()
    local R = Resumo()
    if R.Map == nil then return nil end

    return table.concat({
        tostring(R.Map),
        tostring(R.Mode),
        tostring(R.Difficulty)
    }, "|")
end

-- macros antigos guardaram só o nome do mapa: continuam valendo
local function MesmoMapa(Salvo, Atual)
    return Salvo == Atual or (Salvo ~= nil and Salvo == Atual:match("^(.-)|"))
end

local function Gravar()
    MapaGravado = MapaAtual()
    local Lista, Antes, Inicio, UltimoSlot = {}, {}, os.clock(), nil
    local Saldo = Dinheiro()
    for _, U in ipairs(Unidades()) do Antes[U.Entity] = U end
    Passos = Lista
    GravacaoId += 1
    local Meu = GravacaoId

    -- nome escolhido no começo: o digitado ou o macro vazio selecionado
    local Nome = NomeGravacao
    local Salvos = 0
    if not Gameplay then Aviso("Erro: módulo do jogo não carregou, nada será gravado") end

    task.spawn(function()
        while Gravando and Meu == GravacaoId do
            UltimoSlot = SlotSelecionado() or UltimoSlot
            local T, Vistos = os.clock() - Inicio, {}
            local Agora = Dinheiro()
            local Gasto = Saldo and Agora and Saldo > Agora and Saldo - Agora or nil
            Saldo = Agora

            for _, U in ipairs(Unidades()) do
                Vistos[U.Entity] = true
                local Velha = Antes[U.Entity]
                local P = { U.Pos.X, U.Pos.Y, U.Pos.Z }
                if not Velha then
                    local Slot = UltimoSlot or tonumber(Config.Slot)
                    table.insert(Lista, { A = "place", T = T, P = P, S = Slot, C = Gasto, N = NomeDaUnidade(Slot) })
                elseif U.Tier and Velha.Tier and U.Tier > Velha.Tier then
                    for Nivel = Velha.Tier + 1, U.Tier do table.insert(Lista, { A = "upgrade", T = T, P = P, V = Nivel }) end
                elseif U.Priority ~= Velha.Priority then
                    table.insert(Lista, { A = "priority", T = T, P = P, V = U.Priority })
                end
                Antes[U.Entity] = U
            end

            if not Acabou() then
                for Entity, U in pairs(Antes) do
                    if not Vistos[Entity] then
                        table.insert(Lista, { A = "sell", T = T, P = { U.Pos.X, U.Pos.Y, U.Pos.Z } })
                        Antes[Entity] = nil
                    end
                end
            end
            -- salva a cada ação nova, para não perder se o jogo trocar de servidor
            if #Lista > Salvos then
                local Ok = pcall(function() writefile(Arquivo(Nome), HttpService:JSONEncode(Lista)) end)
                if Ok then
                    Salvos = #Lista
                    if not table.find(Config.Macros, Nome) then table.insert(Config.Macros, Nome) end
                    Config.Mapas = Config.Mapas or {}
                    Config.Mapas[Nome] = MapaGravado
                    Config.Atual = Nome
                    Salvar()
                end
            end

            -- fim da partida: encerra e salva sozinho
            if #Lista > 0 and Acabou() then
                Fluent.Options.Gravar:SetValue(false)
                break
            end
            task.wait(0.2)
        end
    end)
end

---------------------------------------------------------------- reprodução

local function Executar(Passo)
    local Pos = Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3])

    if Passo.A == "place" then
        -- já tem unidade nesse ponto (ex.: macro iniciado no meio da partida): passo feito
        if Perto(Pos) then return true end
        -- não envia o pedido ao jogo enquanto os dados da unidade não existirem
        local OkDados, Uuid, Possui = pcall(function()
            local Pacote = UserSave and UserSave.UnitPackage
            local Id = type(Pacote) == "table" and Pacote["U" .. tostring(Passo.S)]
            if type(Id) ~= "string" or Id == "" then return nil, false end
            return Id, Owned and Owned.ById(UserSave.Owned, "Unit", Id) ~= nil
        end)
        if not OkDados or not Uuid or not Possui then return false, "não achei a unidade do slot " .. tostring(Passo.S) end

        local Raio = workspace:Raycast(Pos + Vector3.new(0, 10, 0), Vector3.new(0, -400, 0),
            GameObject.Parameter.UnitPlacementParam)
        if not Raio then return false, "não achei chão na posição gravada" end

        -- não envia sem dinheiro, para o jogo não ficar avisando
        local Custo = PrecoColocar(Uuid) or Passo.C
        if not Paga(Custo) then return false, "esperando dinheiro" end
        local Tem = Dinheiro()
        if not Custo and Recusado[Passo] and Tem and Tem <= Recusado[Passo] then return false, "o jogo recusou, esperando mais dinheiro" end
        Recusado[Passo] = Tem
        Blink.Action.PlaceUnit.Fire({ uuid = Uuid, position = Raio.Position, rotation = 0 })
        task.wait(1)
        if Perto(Pos) then return true end
        return false, "o jogo não colocou a unidade do slot " .. tostring(Passo.S)
    end

    local U = Perto(Pos)
    if not U then return false, "não achei a unidade na posição gravada" end

    if Passo.A == "upgrade" then
        -- já está no nível gravado (ex.: o Auto Upgrade subiu antes)
        if Passo.V and U.Tier >= Passo.V then return true end
        if not Paga(U.Custo) then return false, "esperando dinheiro para melhorar" end
        -- false = o jogo recusou
        if Gameplay.UnitClient.upgrade(U.Entity) == false then return false, "o jogo recusou a melhoria" end
        task.wait(1)
        local Depois = Perto(Pos)
        if Depois and Depois.Tier > U.Tier then return true end
        return false, "a unidade não subiu de nível"
    elseif Passo.A == "sell" then
        Gameplay.UnitClient.sell(U.Entity)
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

-- conta as partidas: o Replay sai rápido e a reprodução podia não ver o fim
local Partida = 0
task.spawn(function()
    local Contado, UltimaWave = false, 0
    while not Fluent.Unloaded do
        local Fim = Acabou()
        local Wave = tonumber(Resumo().Wave) or 0
        -- fim da partida, ou a wave voltou ao começo (reinício)
        if not Contado and (Fim or (Wave < UltimaWave and Wave <= 1)) then
            Partida += 1
            Contado = true
        elseif Contado and not Fim and Wave >= 1 then
            Contado = false
        end
        UltimaWave = Wave
        task.wait(0.1)
    end
end)

local function Tocar(EsperarProxima)
    -- o Toggle pode ter sido desligado antes desta função rodar
    if not Config.Start or Tocando then return end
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
        if not DadosProntos() then Aviso("Macro ligado: esperando seus dados carregarem")
        elseif Lugar and NoLobby() then Aviso("Macro ligado: esperando entrar na partida") end
        while Ativa() and (not DadosProntos() or (Lugar and NoLobby())) do task.wait(1) end
        if not Ativa() then return end

        -- depois de gravar, só começa na próxima partida
        if EsperarProxima then
            Aviso("Macro começa na próxima partida")
            local Anterior = Partida
            while Ativa() and not Acabou() and Partida == Anterior do task.wait(0.2) end
        end

        -- repete a cada partida, até o toggle ser desligado
        while Ativa() do
            Lista = CarregarMacro()
            if Acabou() then Aviso("Macro esperando nova partida (estado: " .. Estado() .. ")") end
            while Ativa() and Acabou() do task.wait(0.2) end
            local Minha = Partida

            -- AUTO DETECT MAP
local LimiteMapa = os.clock() + 30
while Ativa() and not MapaAtual() and os.clock() < LimiteMapa do task.wait(0.5) end
if not Ativa() then return end
local Mapa, Mapas = MapaAtual(), Config.Mapas or {}

if Config.AutoDetectIniciar then
    local Achou = nil

    if Mapa then
        for _, Nome in ipairs(Config.AutoDetectMacros or {}) do
            if MesmoMapa(Mapas[Nome], Mapa) then
                Achou = Nome
                break
            end
        end
    end

    -- um único macro marcado e sem mapa salvo (ex.: importado no lobby): usa ele
    local Marcados = Config.AutoDetectMacros or {}
    if not Achou and #Marcados == 1 and not Mapas[Marcados[1]] then Achou = Marcados[1] end

    if Achou then
        Config.Atual = Achou
        ListaMacros:SetValue(Achou)
        Salvar()
        Lista = CarregarMacro()

        Aviso("Macro detectado: " .. Achou)
    else
        Lista = {}
        local Salvos = {}
        for _, Nome in ipairs(Marcados) do
            table.insert(Salvos, Nome .. " = " .. tostring(Mapas[Nome] or "sem mapa"))
        end
        Aviso("Mapa atual: " .. tostring(Mapa) .. " | Marcados: " .. table.concat(Salvos, ", "))
    end

else
    -- MODO MANUAL ORIGINAL
    if Mapa and not MesmoMapa(Mapas[Config.Atual], Mapa) then
        local Achou = nil

        for _, Nome in ipairs(Config.Macros) do
            if MesmoMapa(Mapas[Nome], Mapa) then
                Achou = Nome
                break
            end
        end

        if Achou then
            ListaMacros:SetValue(Achou)
            Config.Atual = Achou
            Salvar()
            Lista = CarregarMacro()
            Aviso("Macro do mapa " .. Mapa .. ": " .. Achou)

        elseif Mapas[Config.Atual] then
            Lista = {}
            Aviso("Nenhum macro gravado no mapa " .. Mapa)
        end
    end
 end
-- Verifica se existe macro para executar
if #Lista == 0 then
    -- espera a partida acabar ou, no modo manual, um macro com ações ser escolhido
    while Ativa() and not Acabou() and Partida == Minha and (Config.AutoDetectIniciar or #CarregarMacro() == 0) do
        task.wait(2)
    end
    task.wait(1)

    continue
end

if Ativa() then
    VotarInicio()
end

-- sem tempo gravado: cada ação é feita assim que o jogo aceitar, na ordem
Aviso("Executando " .. #Lista .. " ações")
local UltimoMotivo = nil
for Numero, Passo in ipairs(Lista) do
    local Limite = os.clock() + 300

    while Ativa() and not Acabou() and Partida == Minha do
        local Ok, Feito, Motivo = pcall(Executar, Passo)
        if Ok and Feito then break end
        -- mostra uma vez por que o passo não andou (com erro, Feito é a mensagem)
        local Texto = not Ok and tostring(Feito) or Motivo
        if Texto and Texto ~= UltimoMotivo then
            UltimoMotivo = Texto
            warn("[Macro] passo " .. Numero .. ": " .. Texto)
            Aviso("Passo " .. Numero .. " (" .. tostring(Passo.A) .. "): " .. Texto)
        end

        local Esperar = Passo.A == "upgrade"
            and Perto(Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3]))

        if not Esperar and os.clock() > Limite then break end
        task.wait(1)
    end

    if not Ativa() or Acabou() or Partida ~= Minha then break end
                end
            -- espera a partida acabar antes de repetir o macro
            while Ativa() and not Acabou() and Partida == Minha do task.wait(0.2) end
        end -- while Ativa()
    end) -- task.spawn
end -- Tocar

---------------------------------------------------------------- compartilhar e importar

local Pedir = request or http_request or (syn and syn.request)
local LinkColado = ""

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

-- envia o macro pelo webhook: 1) o arquivo  2) o link fora do embed + o embed
local function EnviarMacro()
    if Config.URL == "" then return Aviso("Coloque a URL do webhook na aba Discord") end
    if not Pedir then return Aviso("Seu executor não consegue enviar ao Discord") end
    local Lista = CarregarMacro()
    if #Lista == 0 then return Aviso("Escolha um macro salvo") end

    local Nome = Config.Atual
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
        .. readfile(Arquivo(Nome)) .. "\r\n--" .. Divisor .. "--\r\n"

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
        Aviso("Enviado. Link copiado")
    else
        Aviso("Arquivo enviado e link copiado, mas o embed falhou")
    end
end

local function Importar()
    if LinkColado == "" then return Aviso("Cole o link primeiro") end
    local Ok, Lista = pcall(function() return HttpService:JSONDecode(game:HttpGet(LinkColado)) end)
    if not Ok or type(Lista) ~= "table" or not (Lista[1] and Lista[1].A and Lista[1].P) then
        return Aviso("Link inválido ou vencido")
    end
    local Nome = LimparNome(NomeNovo)
    if Nome == "" then Nome = "Importado " .. (#Config.Macros + 1) end
    -- importado dentro da partida: o macro fica vinculado a este mapa
    Config.Mapas = Config.Mapas or {}
    Config.Mapas[Nome] = (not (Lugar and NoLobby())) and MapaAtual() or nil
    SalvarMacro(Nome, Lista)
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
        if V then Config.Atual = V; Salvar() end
    end
})

Meus:AddInput("Link", {
    Title = "Link do macro (opcional)",
    Default = "", Placeholder = "https://cdn.discordapp.com/...",
    Callback = function(V) LinkColado = V:match("^%s*(.-)%s*$") end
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
        if V then
            -- só grava com um nome do jogador: o digitado ou um macro vazio selecionado
            local Nome = LimparNome(NomeNovo)
            if Nome == "" and Config.Atual and #CarregarMacro() == 0 then Nome = Config.Atual end
            if Nome == "" then
                Aviso("Digite o nome do macro antes de gravar")
                task.defer(function() Fluent.Options.Gravar:SetValue(false) end)
                return
            end
            NomeGravacao = Nome
        end
        Gravando = V
        if V then
            PararReproducao() -- não grava e reproduz ao mesmo tempo
            return Gravar()
        end
        if Config.Start then task.defer(Tocar, true) end
        local Nome = NomeGravacao
        if #Passos == 0 then return Aviso("Nenhuma ação detectada") end
        SalvarMacro(Nome, Passos)
        Config.Mapas = Config.Mapas or {}
        Config.Mapas[Nome] = MapaGravado
        Salvar()
    end
})

Opcao(Meus, "Start", "Ativar macro", function(V)
    if V then
        if Gravando then
            return Aviso("O macro vai começar depois da gravação")
        end
        if not Tocando then
            task.defer(Tocar)
        end
    else
        -- só interrompe a tarefa, sem chamar SetValue de novo
        PararReproducao()
        -- desligar o macro também desliga o "Iniciar", para não ficar ligado à toa
        local Iniciar = Fluent.Options.AutoDetectIniciar
        if Iniciar and Config.AutoDetectIniciar then Iniciar:SetValue(false) end
    end
end)

Meus:AddButton({
    Title = "Excluir macro", Description = "Apaga o macro selecionado na lista",
    Callback = function()
        local Nome = Config.Atual
        if Gravando then return Aviso("Pare a gravação antes de excluir") end
        if not Nome or not table.find(Config.Macros, Nome) then
            return Aviso("Selecione um macro para excluir")
        end

        PararReproducao()
        pcall(function() delfile(Arquivo(Nome)) end)
        table.remove(Config.Macros, table.find(Config.Macros, Nome))
        if Config.Mapas then Config.Mapas[Nome] = nil end
        local Indice = table.find(Config.AutoDetectMacros, Nome)
        if Indice then table.remove(Config.AutoDetectMacros, Indice) end
        Config.Atual = nil
        Salvar()

        local Marcados = {}
        for _, N in ipairs(Config.AutoDetectMacros) do Marcados[N] = true end
        ListaMacros:SetValues(Config.Macros)
        ListaMacros:SetValue(nil)
        if ListaAutoDetect then
            ListaAutoDetect:SetValues(Config.Macros)
            ListaAutoDetect:SetValue(Marcados)
        end

        Aviso(Nome .. " foi excluído")
        if Config.Start then task.defer(Tocar) end
    end
})

Meus:AddButton({
    Title = "Enviar ao Discord", Description = "Coloque primeiro a sua webhook",
    Callback = EnviarMacro
})
-- AUTO DETECT MAP
local Detectar = TabMacro:AddSection("Auto Detect Map") -- seção é criada na aba, não em outra seção

-- guarda a seleção salva: a biblioteca pode zerá-la enquanto cria o seletor
local Guardados = {}
for _, Nome in ipairs(Config.AutoDetectMacros) do
    if table.find(Config.Macros, Nome) then table.insert(Guardados, Nome) end
end
local Restaurando = true

ListaAutoDetect = Detectar:AddDropdown("AutoDetectMacros", {
    Title = "Selecionar macros salvos",
    Values = Config.Macros,
    Default = Config.AutoDetectMacros,
    Multi = true,
    Save = false,
    MaxHeight = 180,

    Callback = function(Escolhidos)
        if Restaurando then return end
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

task.defer(function()
    local Marcados = {}
    for _, Nome in ipairs(Guardados) do Marcados[Nome] = true end
    local Ok, Erro = pcall(function()
        ListaAutoDetect:SetValues(Config.Macros)
        ListaAutoDetect:SetValue(Marcados)
    end)
    Config.AutoDetectMacros = Guardados
    Restaurando = false
    Salvar()
    if not Ok then Aviso("Erro no seletor: " .. tostring(Erro)) end
end)

local ToggleDetectar

ToggleDetectar = Detectar:AddToggle("AutoDetectIniciar", {
    Title = "Iniciar",
    Default = Config.AutoDetectIniciar == true,
    Save = false,

    Callback = function(V)
        if not V and not Config.AutoDetectIniciar then return end

        if V and Gravando then
            Aviso("Pare a gravação antes de iniciar")
            return
        end

        if V and #Config.AutoDetectMacros == 0 then
            Aviso("Selecione pelo menos um macro")
            return
        end

        local Mudou = V ~= (Config.AutoDetectIniciar == true) or (V and not Config.Start)
        Config.AutoDetectIniciar = V
        Salvar()
        if not Mudou then return end

        local ToggleMacro = Fluent.Options.Start

        if V then
            -- no lobby só fica salvo; o macro liga quando a partida abrir
            if ToggleMacro and not (Lugar and NoLobby()) then
                PararReproducao()
                ToggleMacro:SetValue(true)
                task.defer(Tocar)
            end
            Aviso("Auto Detect Map iniciado")
        else
            if ToggleMacro then
                ToggleMacro:SetValue(false)
            end
            Aviso("Auto Detect Map desativado")
        end
    end
})

-- autoload do macro: continua só se o jogador deixou ligado
task.defer(function()
    if not Fluent.Unloaded and Config.Start then Tocar() end
end)

---------------------------------------------------------------- colocar unidade

local Colocar = TabMacro:AddSection("Colocar unidades")

-- leva esta seção para a coluna da direita, embaixo do Auto Detect Map
pcall(function()
    local Paineis = {}
    for _, O in ipairs(Player.PlayerGui.TemasHub:GetDescendants()) do
        if O:IsA("TextLabel") and (O.Text == "Auto Detect Map" or O.Text == "Colocar unidades") then
            Paineis[O.Text] = O.Parent
        end
    end
    Paineis["Colocar unidades"].Parent = Paineis["Auto Detect Map"].Parent
end)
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

local function PontosDoCaminho()
    local Pontos = {}
    pcall(function()
        local Rota = GameObject.DataAtom().Path
        for Id = 0, 20 do
            if Caminho.hasRoute(Rota, Id) then
                for D = 0, 600, 3 do
                    local P = Caminho.getPositionAt(Rota, Id, D, true)
                    if P then table.insert(Pontos, P) end
                end
            end
        end
    end)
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
            local Chao = workspace:Raycast(Ponto + Vector3.new(0, 10, 0), Vector3.new(0, -400, 0),
                GameObject.Parameter.UnitPlacementParam)

            if Chao and not Perto(Chao.Position) and not NoCaminho(Chao.Position, Rotas) then
                Blink.Action.PlaceUnit.Fire({ uuid = Uuid, position = Chao.Position, rotation = 0 })
                task.wait(1)
                if Perto(Chao.Position) then return true end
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
            while Ativa() and (Acabou() or not Paga(PrecoColocar(Uuid))) do task.wait(1) end
            if not Ativa() then return end
            if not ColocarUnidade(Uuid, Ativa) and Ativa() then
                AvisarColocar("Não consegui colocar " .. NomeDoSlot(tonumber(Id)))
            end
        end
    end
end

Colocar:AddToggle("ColocarAtivo", {
    Title = "Colocar unidades", Default = false,
    Callback = function(V)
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
        Aviso(Ok and "Teste enviado" or "Falha no envio")
    end
})

---------------------------------------------------------------- aviso no fim de cada partida

task.spawn(function()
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

local Codigos = { "RELEASE", "EA", "XMAS", "NEWYEAR", "REROLL", "CAPSULE" }

-- procura no BlinkClient um envio com "redeem" ou "code" no nome
local function AcharResgate()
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
    task.spawn(function()
        for _, Codigo in ipairs(Lista) do
            local Ok = pcall(Envio, Codigo)
            Aviso(Codigo .. (Ok and ": enviado" or ": falhou"))
            task.wait(2)
        end
    end)
end

TabCodigos:AddButton({ Title = "Usar todos os códigos", Callback = function() Resgatar(Codigos) end })

--==================================================================
-- 8. ABA AJUSTES  (aparece dentro de Settings)
--    Diminuir gráficos. O tema é escolhido na própria Gui.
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

--==================================================================
-- 9. FINALIZAÇÃO
--==================================================================

-- fechar a interface também encerra a reprodução
pcall(function()
    Fluent:OnUnload(function() PararReproducao() end)
end)

Window:SelectTab(1)

-- autoload: abre de novo sozinho quando o jogo troca de servidor
local Fila = queue_on_teleport or (syn and syn.queue_on_teleport)
if Fila then
    -- usa o arquivo salvo no executor; se não existir, baixa do GitHub
    Fila([[
        if isfile and isfile("TowerMacro.lua") then
            loadstring(readfile("TowerMacro.lua"))()
        else
            loadstring(game:HttpGet("https://raw.githubusercontent.com/carlin747/WorldFarm/refs/heads/main/TowerMacro.lua"))()
        end
    ]])
end
