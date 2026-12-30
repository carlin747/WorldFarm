if not game:IsLoaded() then game.Loaded:Wait() end

-- se a Gui já estiver aberta, mantém ela ativa e não cria outra
local Genv = (getgenv and getgenv()) or _G
if Genv.TowerMacro and not Genv.TowerMacro.Unloaded then return end

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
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
local Hotbar = Modulo("Features", "Hotbar", "Shared", "HotbarConfig")
local UserSave = Modulo("Features", "Save", "Client", "UserSave")
local Owned = Modulo("Features", "Save", "Shared", "Owned")
local UnitConfig = Modulo("Configs", "UnitConfig")

---------------------------------------------------------------- salvamento automático

local ArquivoConfig = "tower_config.json"
local Config = { Macros = {}, Atual = nil, URL = "", Slot = "1",
    Start = false, Repetir = false, Votar = true, Proximo = false, AutoUpgrade = false, Avisar = false, Grafico = false,
    Tema = "Amethyst" }

pcall(function()
    for Chave, Valor in pairs(HttpService:JSONDecode(readfile(ArquivoConfig))) do Config[Chave] = Valor end
end)

-- A reprodução é sempre uma sessão temporária: nunca restaurar ligada ao iniciar.
Config.Start = false

local function Salvar()
    pcall(function() writefile(ArquivoConfig, HttpService:JSONEncode(Config)) end)
end
Salvar()

local Window = Fluent:CreateWindow({
    Title = "TowerMacro", SubTitle = "Anime Guardians | Slaman", TabWidth = 145,
    Size = UDim2.fromOffset(640, 480), Theme = Config.Tema
})

local TabInicio = Window:AddTab({ Title = "Início", Icon = "home" })
local TabMacro = Window:AddTab({ Title = "Macro", Icon = "play" })
local TabDiscord = Window:AddTab({ Title = "Discord", Icon = "send" })
local TabCodigos = Window:AddTab({ Title = "Códigos", Icon = "gift" })
local TabAjustes = Window:AddTab({ Title = "Ajustes", Icon = "settings" })

local function Aviso(Texto)
    Fluent:Notify({ Title = "Macro", Content = Texto, Duration = 4 })
end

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
                Pos = U.Model:GetPivot().Position
            })
        end
    end
    return Saida
end

local function Perto(Pos)
    local Melhor, Menor = nil, 3
    for _, U in ipairs(Unidades()) do
        local D = (Vector3.new(U.Pos.X, 0, U.Pos.Z) - Vector3.new(Pos.X, 0, Pos.Z)).Magnitude
        if D < Menor then Melhor, Menor = U, D end
    end
    return Melhor
end

---------------------------------------------------------------- macro

local Passos, Gravando, Tocando = {}, false, false
local GravacaoId, ToqueId = 0, 0
local NomeNovo, ListaMacros = "", nil

local function Arquivo(Nome) return "tower_macro_" .. Nome .. ".json" end

local function LimparNome(Nome)
    return (Nome:gsub('[\\/:*?"<>|%c]', ""):match("^%s*(.-)%s*$"))
end

local function SalvarMacro(Nome, Lista)
    local Ok = pcall(function() writefile(Arquivo(Nome), HttpService:JSONEncode(Lista)) end)
    if not Ok then return Aviso("Seu executor não conseguiu salvar o arquivo") end
    if not table.find(Config.Macros, Nome) then table.insert(Config.Macros, Nome) end
    Config.Atual = Nome
    Salvar()
    ListaMacros:SetValues(Config.Macros)
    ListaMacros:SetValue(Nome)
    Aviso(Nome .. ": " .. #Lista .. " ações salvas")
end

local function CarregarMacro()
    local Ok, Lista = pcall(function() return HttpService:JSONDecode(readfile(Arquivo(Config.Atual))) end)
    return Ok and type(Lista) == "table" and Lista or {}
end

local function SlotSelecionado()
    local Ok, Sel = pcall(function() return GameState.SelectedHotbar() end)
    if not Ok or type(Sel) ~= "table" then return nil end
    for Chave, Valor in pairs(Sel) do
        local Nome = tostring(Chave):lower()
        if type(Valor) == "number" and (Nome:find("slot") or Nome:find("index")) then return Valor end
    end
end

local MapaGravado = nil
local function MapaAtual()
    local R = Resumo()
    if R.Map == nil then return nil end
    return tostring(R.Map) .. "|" .. tostring(R.Mode)
end

-- macros antigos guardaram só o nome do mapa: continuam valendo
local function MesmoMapa(Salvo, Atual)
    return Salvo == Atual or (Salvo ~= nil and Salvo == Atual:match("^(.-)|"))
end

local function Gravar()
    MapaGravado = MapaAtual()
    local Lista, Antes, Inicio, UltimoSlot = {}, {}, os.clock(), nil
    for _, U in ipairs(Unidades()) do Antes[U.Entity] = U end
    Passos = Lista
    GravacaoId += 1
    local Meu = GravacaoId

    task.spawn(function()
        while Gravando and Meu == GravacaoId do
            UltimoSlot = SlotSelecionado() or UltimoSlot
            local T, Vistos = os.clock() - Inicio, {}

            for _, U in ipairs(Unidades()) do
                Vistos[U.Entity] = true
                local Velha = Antes[U.Entity]
                local P = { U.Pos.X, U.Pos.Y, U.Pos.Z }
                if not Velha then
                    table.insert(Lista, { A = "place", T = T, P = P, S = UltimoSlot or tonumber(Config.Slot) })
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
            task.wait(0.2)
        end
    end)
end
local function Executar(Passo)
    local Pos = Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3])

    if Passo.A == "place" then
        -- não envia o pedido ao jogo enquanto os dados da unidade não existirem
        local OkDados, Uuid, Possui = pcall(function()
            local Pacote = UserSave and UserSave.UnitPackage
            local Id = type(Pacote) == "table" and Pacote["U" .. tostring(Passo.S)]
            if type(Id) ~= "string" or Id == "" then return nil, false end
            return Id, Owned and Owned.ById(UserSave.Owned, "Unit", Id) ~= nil
        end)
        if not OkDados or not Uuid or not Possui then return false end

        local Raio = workspace:Raycast(Pos + Vector3.new(0, 10, 0), Vector3.new(0, -400, 0),
            GameObject.Parameter.UnitPlacementParam)
        if not Raio then return false end
        Blink.Action.PlaceUnit.Fire({ uuid = Uuid, position = Raio.Position, rotation = 0 })
        task.wait(1)
        return Perto(Pos) ~= nil
    end

    local U = Perto(Pos)
    if not U then return false end

    if Passo.A == "upgrade" then
        -- já está no nível gravado (ex.: o Auto Upgrade subiu antes)
        if Passo.V and U.Tier >= Passo.V then return true end
        Gameplay.UnitClient.upgrade(U.Entity)
        task.wait(1)
        local Depois = Perto(Pos)
        return Depois ~= nil and Depois.Tier > U.Tier
    elseif Passo.A == "sell" then
        Gameplay.UnitClient.sell(U.Entity)
    elseif Passo.A == "priority" then
        Gameplay.UnitClient.setPriority(U.Entity, Passo.V)
    end
    return true
end

local function PararReproducao()
    -- Invalida qualquer tarefa de reprodução imediatamente.
    Tocando = false
    ToqueId += 1
    Config.Start = false
    Salvar()
end

local function DesligarMacro()
    PararReproducao()

    -- Atualiza o Toggle fora do callback para evitar chamada recursiva.
    task.defer(function()
        local Toggle = Fluent.Options.Start
        if Toggle and Toggle.Value then
            Toggle:SetValue(false)
        end
    end)
end

local Votado = false
-- o voto liga e desliga, então é enviado só uma vez por partida
local function VotarInicio()
    if Config.Votar and not Votado and not Acabou() then
        Votado = true
        pcall(function() Gameplay.VoteStart() end)
    end
end

local function Tocar()
    -- o Toggle pode ter sido desligado antes desta função rodar
    if not Config.Start or Tocando then return end
    if Gravando then
        DesligarMacro()
        return Aviso("Pare a gravação antes de ativar o macro")
    end
    local Lista = CarregarMacro()
    if #Lista == 0 then
        DesligarMacro()
        return Aviso("Escolha um macro que já tenha ações gravadas")
    end
    Tocando = true
    ToqueId += 1
    local Meu = ToqueId
    local function Ativa() return Tocando and Meu == ToqueId end

    task.spawn(function()
        -- aguarda o save do jogador antes de tentar reproduzir as unidades
        local LimiteDados = os.clock() + 60
        repeat
            local Pronto = pcall(function()
                return type(UserSave) == "table"
                    and type(UserSave.UnitPackage) == "table"
                    and type(UserSave.Owned) == "table"
            end)
            if Pronto and type(UserSave) == "table"
                and type(UserSave.UnitPackage) == "table"
                and type(UserSave.Owned) == "table" then
                break
            end
            task.wait(0.5)
        until not Ativa() or os.clock() >= LimiteDados

        if not Ativa() then return end
        if type(UserSave) ~= "table" or type(UserSave.UnitPackage) ~= "table"
            or type(UserSave.Owned) ~= "table" then
            Tocando = false
            DesligarMacro()
            Aviso("Dados do jogador não carregaram. O macro foi interrompido.")
            return
        end

        -- roda uma partida e desliga quando ela acabar
        do
            while Ativa() and Acabou() do task.wait(1) end
            -- escolhe o macro gravado no mapa em que o jogador está
            local Mapa, Mapas = MapaAtual(), Config.Mapas or {}
            if Mapa and not MesmoMapa(Mapas[Config.Atual], Mapa) then
                local Achou = nil
                for _, Nome in ipairs(Config.Macros) do
                    if MesmoMapa(Mapas[Nome], Mapa) then Achou = Nome break end
                end
                if Achou then
                    ListaMacros:SetValue(Achou)
                    Config.Atual = Achou
                    Salvar()
                    Lista = CarregarMacro()
                    Aviso("Macro do mapa " .. Mapa .. ": " .. Achou)
                elseif Mapas[Config.Atual] then
                    Tocando = false
                    DesligarMacro()
                    Aviso("Nenhum macro gravado no mapa " .. Mapa)
                end
            end
            if Ativa() then VotarInicio() end
            local Inicio = os.clock()

            for _, Passo in ipairs(Lista) do
                while Ativa() and not Acabou() and os.clock() - Inicio < Passo.T do task.wait(0.2) end
                local Limite = os.clock() + 90
                while Ativa() and not Acabou() do
                    local Ok, Feito = pcall(Executar, Passo)
                    if Ok and Feito then break end
                    -- upgrade espera o dinheiro; só desiste se a unidade não existir mais
                    local Esperar = Passo.A == "upgrade" and Perto(Vector3.new(Passo.P[1], Passo.P[2], Passo.P[3]))
                    if not Esperar and os.clock() > Limite then break end
                    task.wait(1)
                end
                if not Ativa() or Acabou() then break end
            end

            while Ativa() and not Acabou() do task.wait(1) end

            if Ativa() then
                DesligarMacro()
                Aviso("A partida acabou")
            end
        end
    end)
end

---------------------------------------------------------------- webhook e compartilhamento

local Pedir = request or http_request or (syn and syn.request)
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

-- fotos dos itens: procura nos módulos de dados do jogo
local Icones = nil
local function Chave(Nome) return (tostring(Nome):lower():gsub("[%s_%-]", "")) end

local function MontarIcones()
    Icones = {}
    local Vistos = {}
    local function Ler(Tabela, Nivel)
        if Nivel > 5 or Vistos[Tabela] then return end
        Vistos[Tabela] = true
        for K, V in pairs(Tabela) do
            if type(V) == "table" then
                local Img = rawget(V, "Icon") or rawget(V, "Image") or rawget(V, "IconId")
                    or rawget(V, "ImageId") or rawget(V, "Thumbnail")
                local Id = Img and tostring(Img):match("id=(%d+)") or Img and tostring(Img):match("(%d+)")
                if Id then
                    for _, N in pairs({ K, rawget(V, "Name"), rawget(V, "DisplayName"), rawget(V, "ItemId"), rawget(V, "Id") }) do
                        if type(N) == "string" then Icones[Chave(N)] = Id end
                    end
                end
                Ler(V, Nivel + 1)
            end
        end
    end
    for _, Obj in ipairs(RS:GetDescendants()) do
        if Obj:IsA("ModuleScript") then
            local N = Obj:GetFullName():lower()
            if N:find("item") or N:find("currenc") or N:find("material") or N:find("reward") then
                local Ok, Dados = pcall(require, Obj)
                if Ok and type(Dados) == "table" then pcall(Ler, Dados, 1) end
            end
        end
    end
end

local function FotoItem(Nome)
    if not Icones then MontarIcones() end
    local Id = Icones[Chave(Nome)]
    if not Id then
        warn("[Webhook] sem foto para o item: " .. tostring(Nome))
        return nil
    end
    local Url = nil
    pcall(function()
        local D = HttpService:JSONDecode(game:HttpGet(
            "https://thumbnails.roblox.com/v1/assets?assetIds=" .. Id .. "&size=150x150&format=Png"))
        Url = D.data[1].imageUrl
    end)
    return Url
end

local SaveAtoms = nil
pcall(function()
    SaveAtoms = require(RS:WaitForChild("Core"):WaitForChild("State"):WaitForChild("SaveAtoms"))
end)

local function NivelJogador()
    local Nivel
    local Ok = pcall(function()
        if not SaveAtoms then
            SaveAtoms = require(RS:WaitForChild("Core"):WaitForChild("State"):WaitForChild("SaveAtoms"))
        end
        local Atom = SaveAtoms.Main and SaveAtoms.Main.Level
        if type(Atom) == "function" then Nivel = Atom() end
    end)
    if Ok and (type(Nivel) == "number" or type(Nivel) == "string") then
        return tostring(Nivel)
    end
    return "não encontrado"
end

local function Enviar(Titulo, Texto, Cor, Itens, Rodape)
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

    local LinhasRewards = {}
    for _, Item in ipairs(Itens or {}) do
        local Linha = "+" .. tostring(Item.Qtd) .. " " .. tostring(Item.Nome)
        if Item.Total ~= nil then Linha ..= " | Total: " .. tostring(Item.Total) end
        local Foto = FotoItem(Item.Nome)
        if Foto then Linha = "[" .. Linha .. "](" .. Foto .. ")" end
        table.insert(LinhasRewards, Linha)
    end

    if #LinhasRewards > 0 then
        table.insert(Principal.fields, {
            name = "Rewards",
            value = table.concat(LinhasRewards, "\n"):sub(1, 1024),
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
    local Atual = Numeros()
    for Caminho, Valor in pairs(Atual) do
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

local function TextoPartida(R, Duracao, Resultado, Itens)
    local Texto = "**Player Infos**"
        .. "\n**User :** ||" .. Player.Name .. "||"
        .. "\n**Level :** " .. NivelJogador()
        .. "\n\n**Player Stats**"
        .. "\n" .. EmojiGema .. " " .. Saldo("gems", "gem", "diamonds")
        .. "\n" .. EmojiOuro .. " " .. Saldo("gold", "coins", "money")
        .. "\n\n**Player Units**\n" .. UnidadesEquipadas()

    Texto ..= "\n\n"

    Texto ..= "**Match Result**"
        .. "\nStage: " .. tostring(R.Map) .. " | " .. tostring(R.Mode)
        .. "\nDifficulty: " .. tostring(R.Difficulty)
        .. "\n" .. Tempo(Duracao) .. " - Wave " .. tostring(R.Wave) .. " / " .. tostring(R.MaxWave)
        .. " - " .. Resultado
        .. "\n[Total: " .. Tempo(Config.TempoTotal) .. " | " .. (Config.Runs or 0) .. " Runs]"
    return Texto
end

local function RodapeAtual()
    return "Macro Slaman - (" .. Tempo(os.clock() - InicioScript) .. ")"
end

-- envia o macro como arquivo e copia o link que o Discord devolve
local function EnviarMacro()
    if Config.URL == "" or not Pedir then return Aviso("Coloque a URL do webhook na aba Discord") end
    if #CarregarMacro() == 0 then return Aviso("Escolha um macro salvo") end

    local Divisor = "----Macro" .. HttpService:GenerateGUID(false)
    local Corpo = "--" .. Divisor .. "\r\n"
        .. 'Content-Disposition: form-data; name="files[0]"; filename="macro.json"\r\n'
        .. "Content-Type: application/json\r\n\r\n"
        .. readfile(Arquivo(Config.Atual)) .. "\r\n--" .. Divisor .. "--\r\n"

    local Ok, Link = pcall(function()
        local Res = Pedir({
            Url = Config.URL .. "?wait=true", Method = "POST",
            Headers = { ["Content-Type"] = "multipart/form-data; boundary=" .. Divisor },
            Body = Corpo
        })
        return HttpService:JSONDecode(Res.Body).attachments[1].url
    end)
    if not Ok then return Aviso("Falha ao enviar, confira o webhook") end
    if setclipboard then setclipboard(Link) end
    Aviso("Enviado. Link copiado")
end

local LinkColado = ""

local function Importar()
    if LinkColado == "" then return Aviso("Cole o link primeiro") end
    local Ok, Lista = pcall(function() return HttpService:JSONDecode(game:HttpGet(LinkColado)) end)
    if not Ok or type(Lista) ~= "table" or not (Lista[1] and Lista[1].A and Lista[1].P) then
        return Aviso("Link inválido ou vencido")
    end
    local Nome = LimparNome(NomeNovo)
    if Nome == "" then Nome = "Importado " .. (#Config.Macros + 1) end
    if Config.Mapas then Config.Mapas[Nome] = nil end
    SalvarMacro(Nome, Lista)
end

---------------------------------------------------------------- interface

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

Opcao(TabInicio, "Votar", "Auto Start")
Opcao(TabInicio, "Repetir", "Auto Replay")
Opcao(TabInicio, "Proximo", "Auto Next")
Opcao(TabInicio, "AutoUpgrade", "Auto Upgrade")

-- não fica salvo, para nunca vender tudo sozinho quando o script abrir
local VenderTudo = false
TabInicio:AddToggle("VenderTudo", {
    Title = "Vender tudo", Default = false,
    Callback = function(V) VenderTudo = V end
})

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
                    pcall(function() Gameplay.UpgradePlacedUnit(U.Entity) end)
                    task.wait(0.3)
                end
            end
        end
        task.wait(1)
    end
end)

local Meus = TabMacro:AddSection("Meus macros")
local BotaoCriar
Meus:AddInput("Nome", {
    Title = "Nome do macro", Default = "", Placeholder = "Ex: Story fase 1",
    Callback = function(V)
        NomeNovo = V
        -- o botão mostra o nome que será criado
        local Nome = LimparNome(V)
        if BotaoCriar then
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
        Gravando = V
        if V then
            DesligarMacro() -- não grava e reproduz ao mesmo tempo
            return Gravar()
        end
        local Nome = LimparNome(NomeNovo)
        if Nome == "" then Nome = "Macro " .. (#Config.Macros + 1) end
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
            DesligarMacro()
            return Aviso("Pare a gravação antes de ativar o macro")
        end
        if not Tocando then
            task.defer(Tocar)
        end
    else
        -- O callback do próprio Toggle apenas interrompe a tarefa;
        -- não chama SetValue(false) novamente de dentro do callback.
        PararReproducao()
    end
end)

-- Inicia automaticamente o macro selecionado quando o script termina de carregar.
-- O Toggle continua sendo o controle manual para interromper a reprodução.
task.defer(function()
    if Fluent.Unloaded then return end

    local Nome = Config.Atual
    if type(Nome) ~= "string" or Nome == "" then
        return Aviso("Selecione ou crie um macro antes de iniciar")
    end

    local Lista = CarregarMacro()
    if #Lista == 0 then
        return Aviso("O macro selecionado não tem ações gravadas")
    end

    local Toggle = Fluent.Options.Start
    if Toggle then
        Toggle:SetValue(true)
    end
end)

Meus:AddButton({
    Title = "Enviar ao Discord", Description = "Coloque primeiro a sua webhook",
    Callback = EnviarMacro
})

-- Ao sair da partida/servidor, desliga o estado visual e a tarefa atual.
pcall(function()
    Player.OnTeleport:Connect(function()
        DesligarMacro()
    end)
end)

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
        local Ok = Enviar(NomeDoJogo(), TextoPartida(Resumo(), 0, "TESTE"), 0x3498DB, nil, RodapeAtual())
        Aviso(Ok and "Teste enviado" or "Falha no envio")
    end
})

---------------------------------------------------------------- códigos

local Codigos = { "RELEASE", "EA", "XMAS", "NEWYEAR", "REROLL", "CAPSULE" }

-- procura no BlinkClient um envio com "redeem" ou "code" no nome
local function AcharResgate()
    for NomeGrupo, Grupo in pairs(Blink or {}) do
        if type(Grupo) == "table" then
            for Nome, Item in pairs(Grupo) do
                local Completo = (tostring(NomeGrupo) .. "." .. tostring(Nome)):lower()
                if type(Item) == "table" and (Completo:find("redeem") or Completo:find("code")) then
                    local Enviar = Item.Invoke or Item.Fire
                    if Enviar then return Enviar end
                end
            end
        end
    end
end

local function Resgatar(Lista)
    local Enviar = AcharResgate()
    if not Enviar then
        return Aviso("Não achei o envio de códigos. Use a tela do jogo")
    end
    task.spawn(function()
        for _, Codigo in ipairs(Lista) do
            local Ok = pcall(Enviar, Codigo)
            Aviso(Codigo .. (Ok and ": enviado" or ": falhou"))
            task.wait(2)
        end
    end)
end

TabCodigos:AddButton({ Title = "Usar todos os códigos", Callback = function() Resgatar(Codigos) end })
---------------------------------------------------------------- gráficos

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
Ajustes:AddDropdown("Tema", {
    Title = "Tema", Values = { "Dark", "Darker", "Light", "Aqua", "Amethyst", "Rose" }, Default = Config.Tema,
    Callback = function(V)
        Config.Tema = V
        Salvar()
        Fluent:SetTheme(V)
    end
})
Opcao(Ajustes, "Grafico", "Diminuir gráficos", GraficoLeve)

---------------------------------------------------------------- auto start, replay e next

local function AcharProximo()
    for Nome, Item in pairs(Blink and Blink.GameResult or {}) do
        if type(Item) == "table" and tostring(Nome):lower():find("next") then
            return Item.Fire or Item.Invoke
        end
    end
end

task.spawn(function()
    local Enviado = false
    task.wait(3) -- espera a partida carregar
    while not Fluent.Unloaded do
        if not Acabou() then
            Enviado = false
            VotarInicio()
        else
            Votado = false
            if not Enviado and (Config.Repetir or Config.Proximo) then
                task.wait(8) -- dá tempo de mandar o webhook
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
                end
            end
        end
        task.wait(1)
    end
end)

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
            task.wait(5)
            if Config.Avisar then
                local Itens = Recompensas(Antes)
                Enviar(NomeDoJogo(), TextoPartida(R, Duracao, Venceu and "VICTORY" or "DEFEAT", Itens),
                    Venceu and 0x00FF00 or 0xE74C3C, Itens, RodapeAtual())
            end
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

-- Fechar/descarregar a interface também encerra a reprodução.
pcall(function()
    Fluent:OnUnload(function()
        DesligarMacro()
    end)
end)

-- ícone flutuante (abre a janela quando minimizada)
do
    local UIS = game:GetService("UserInputService")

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

    local Arrasto, Inicio, Origem = nil, nil, nil

    Botao.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1
            or Input.UserInputType == Enum.UserInputType.Touch then
            Arrasto, Inicio, Origem = Input, Input.Position, Botao.Position
            Input.Changed:Connect(function()
                if Input.UserInputState == Enum.UserInputState.End then Arrasto = nil end
            end)
        end
    end)

    UIS.InputChanged:Connect(function(Input)
        if Arrasto and (Input == Arrasto or Input.UserInputType == Enum.UserInputType.MouseMovement) then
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
end

Window:SelectTab(1)
Genv.TowerMacro = Fluent

-- autoload: abre de novo sozinho quando o jogo troca de servidor
local Fila = queue_on_teleport or (syn and syn.queue_on_teleport)
if Fila and isfile and isfile("TowerMacro.lua") then
    Fila('loadstring(readfile("TowerMacro.lua"))()')
end
