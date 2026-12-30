if not game:IsLoaded() then game.Loaded:Wait() end

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()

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

---------------------------------------------------------------- salvamento automático

local ArquivoConfig = "tower_config.json"
local Config = { Macros = {}, Atual = nil, URL = "", Slot = "1",
    Start = false, Repetir = false, Votar = true, Avisar = false, Grafico = false }

pcall(function()
    for Chave, Valor in pairs(HttpService:JSONDecode(readfile(ArquivoConfig))) do Config[Chave] = Valor end
end)

local function Salvar()
    pcall(function() writefile(ArquivoConfig, HttpService:JSONEncode(Config)) end)
end

local Window = Fluent:CreateWindow({
    Title = "Tower Macro", SubTitle = "Slaman", TabWidth = 130,
    Size = UDim2.fromOffset(560, 440), Theme = "Amethyst"
})

local TabMacro = Window:AddTab({ Title = "Macro", Icon = "play" })
local TabDiscord = Window:AddTab({ Title = "Discord", Icon = "send" })
local TabCodigos = Window:AddTab({ Title = "Códigos", Icon = "gift" })
local TabAjustes = Window:AddTab({ Title = "Ajustes", Icon = "settings" })

local function Aviso(Texto)
    Fluent:Notify({ Title = "Tower Macro", Content = Texto, Duration = 4 })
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

local function Gravar()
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
                    for _ = Velha.Tier + 1, U.Tier do table.insert(Lista, { A = "upgrade", T = T, P = P }) end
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
        local Raio = workspace:Raycast(Pos + Vector3.new(0, 10, 0), Vector3.new(0, -400, 0),
            GameObject.Parameter.UnitPlacementParam)
        local Uuid = UserSave.UnitPackage["U" .. Passo.S]
        if not Raio or not Uuid or Uuid == "" then return false end
        Blink.Action.PlaceUnit.Fire({ uuid = Uuid, position = Raio.Position, rotation = 0 })
        task.wait(1)
        return Perto(Pos) ~= nil
    end

    local U = Perto(Pos)
    if not U then return false end

    if Passo.A == "upgrade" then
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

local function Tocar()
    local Lista = CarregarMacro()
    if #Lista == 0 then return Aviso("Escolha um macro salvo") end
    Tocando = true
    ToqueId += 1
    local Meu = ToqueId
    local function Ativa() return Tocando and Meu == ToqueId end

    task.spawn(function()
        repeat
            while Ativa() and Acabou() do task.wait(1) end
            -- o voto liga e desliga, então é enviado só uma vez por partida
            if Ativa() and Config.Votar then pcall(function() Gameplay.VoteStart() end) end
            local Inicio = os.clock()

            for _, Passo in ipairs(Lista) do
                while Ativa() and os.clock() - Inicio < Passo.T do task.wait(0.2) end
                local Limite = os.clock() + 90
                while Ativa() and not Acabou() do
                    local Ok, Feito = pcall(Executar, Passo)
                    if (Ok and Feito) or os.clock() > Limite then break end
                    task.wait(1)
                end
                if not Ativa() or Acabou() then break end
            end

            if Config.Repetir and Ativa() then
                while Ativa() and not Acabou() do task.wait(1) end
                task.wait(8)
                if Ativa() then pcall(function() Blink.GameResult.Replay.Fire() end) end
                task.wait(5)
            end
        until not (Config.Repetir and Ativa())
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

local function Enviar(Titulo, Texto, Cor)
    if Config.URL == "" or not Pedir then return false end
    local Icone = FotoJogador()
    local Ok, Res = pcall(Pedir, {
        Url = Config.URL,
        Method = "POST",
        Headers = { ["Content-Type"] = "application/json" },
        Body = HttpService:JSONEncode({
            embeds = { {
                author = { name = Player.DisplayName .. " (@" .. Player.Name .. ")", icon_url = Icone },
                thumbnail = Icone and { url = Icone } or nil,
                title = Titulo,
                description = Texto,
                color = Cor,
                timestamp = DateTime.now():ToIsoDate()
            } }
        })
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

local function Recompensas(Antes)
    local Linhas = {}
    for Nome, Valor in pairs(Numeros()) do
        local Ganho = Valor - (Antes[Nome] or 0)
        if Ganho > 0 and #Linhas < 20 then
            table.insert(Linhas, "+" .. Ganho .. " " .. Nome)
        end
    end
    table.sort(Linhas)
    return #Linhas > 0 and table.concat(Linhas, "\n") or "não identificadas"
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
    SalvarMacro(Nome, Lista)
end

---------------------------------------------------------------- interface

local Importacao = TabMacro:AddSection("Importar do Discord")
Importacao:AddInput("Link", {
    Title = "Link do macro", Default = "", Placeholder = "https://cdn.discordapp.com/...",
    Callback = function(V) LinkColado = V:match("^%s*(.-)%s*$") end
})
Importacao:AddButton({ Title = "Importar macro", Callback = Importar })

local Meus = TabMacro:AddSection("Meus macros")
Meus:AddInput("Nome", {
    Title = "Nome do macro", Default = "", Placeholder = "Ex: Story fase 1",
    Callback = function(V) NomeNovo = V end
})
ListaMacros = Meus:AddDropdown("Macros", {
    Title = "Selecionar macro", Values = Config.Macros, Default = Config.Atual,
    Callback = function(V)
        if V then Config.Atual = V; Salvar() end
    end
})
Meus:AddButton({ Title = "Enviar ao Discord e copiar link", Callback = EnviarMacro })

local Controle = TabMacro:AddSection("Controle")
Controle:AddToggle("Gravar", {
    Title = "Gravar", Default = false,
    Callback = function(V)
        if V == Gravando then return end
        Gravando = V
        if V then return Gravar() end
        local Nome = LimparNome(NomeNovo)
        if Nome == "" then Nome = "Macro " .. (#Config.Macros + 1) end
        if #Passos == 0 then return Aviso("Nenhuma ação detectada. Use o Diagnóstico em Ajustes") end
        SalvarMacro(Nome, Passos)
    end
})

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

Opcao(Controle, "Votar", "Votar para iniciar")
Opcao(Controle, "Repetir", "Repetir a partida")
Opcao(Controle, "Start", "Start", function(V)
    if V then
        if not Tocando then task.defer(Tocar) end
    else
        Tocando = false
    end
end)

local Discord = TabDiscord:AddSection("Webhook")
Discord:AddInput("URL", {
    Title = "URL do Webhook", Default = Config.URL, Finished = true,
    Placeholder = "https://discord.com/api/webhooks/...",
    Callback = function(V) Config.URL = V:match("^%s*(.-)%s*$"); Salvar() end
})
Opcao(Discord, "Avisar", "Avisar no fim da partida")
Discord:AddButton({
    Title = "Testar Webhook",
    Callback = function()
        Aviso(Enviar("Teste", "Webhook funcionando", 0x3498DB) and "Teste enviado" or "Falha no envio")
    end
})

---------------------------------------------------------------- códigos

local Codigos = { "RELEASE", "EA", "XMAS", "NEWYEAR", "REROLL", "CAPSULE" }
local Digitado = ""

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
TabCodigos:AddInput("Codigo", {
    Title = "Código novo",
    Default = "",
    Callback = function(V) Digitado = V:gsub("%s", ""):upper() end
})
TabCodigos:AddButton({
    Title = "Usar código digitado",
    Callback = function()
        if Digitado ~= "" then Resgatar({ Digitado }) end
    end
})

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

local Ajustes = TabAjustes:AddSection("Desempenho e ajuda")
Ajustes:AddDropdown("Slot", {
    Title = "Slot reserva", Values = { "1", "2", "3", "4", "5", "6" }, Default = Config.Slot,
    Callback = function(V) Config.Slot = V; Salvar() end
})
Opcao(Ajustes, "Grafico", "Diminuir gráficos", GraficoLeve)

-- copia o que o script consegue enxergar, para descobrir por que o macro falha
Ajustes:AddButton({
    Title = "Diagnóstico (copiar)",
    Callback = function()
        local R, Slots = Resumo(), {}
        for i = 1, 6 do
            local Ok, U = pcall(function() return UserSave.UnitPackage["U" .. i] end)
            Slots[i] = tostring(Ok and U ~= nil and U ~= "")
        end
        local Ok, Qtd = pcall(function()
            local N = 0
            for _ in pairs(Gameplay.GetLocalPlacedUnits()) do N += 1 end
            return N
        end)
        local Texto = table.concat({
            "Blink=" .. tostring(Blink ~= nil), "Gameplay=" .. tostring(Gameplay ~= nil),
            "UserSave=" .. tostring(UserSave ~= nil), "GameObject=" .. tostring(GameObject ~= nil),
            "Unidades=" .. tostring(Ok and Qtd or Qtd), "Estado=" .. Estado(),
            "Wave=" .. tostring(R.Wave), "Vida=" .. tostring(R.BaseHealth),
            "Slots=" .. table.concat(Slots, ",")
        }, "\n")
        if setclipboard then setclipboard(Texto) end
        Aviso("Diagnóstico copiado")
    end
})

task.spawn(function()
    local Antes, Terminou = Numeros(), Acabou()
    while not Fluent.Unloaded do
        local Fim = Acabou()
        if Fim and not Terminou then
            local R = Resumo()
            task.wait(5)
            if Config.Avisar then
                local Venceu = (tonumber(R.BaseHealth) or 0) > 0
                Enviar(Venceu and "✅ Partida concluída" or "❌ Partida perdida",
                    "**Mapa:** " .. tostring(R.Map) .. " (" .. tostring(R.Difficulty) .. ")"
                    .. "\n**Wave:** " .. tostring(R.Wave) .. "/" .. tostring(R.MaxWave)
                    .. "\n\n**Recompensas:**\n" .. Recompensas(Antes),
                    Venceu and 0x2ECC71 or 0xE74C3C)
            end
        elseif not Fim and Terminou then
            Antes = Numeros()
        end
        Terminou = Fim
        task.wait(1)
    end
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
