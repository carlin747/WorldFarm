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

local Window = Fluent:CreateWindow({
    Title = "Tower Macro",
    SubTitle = "Slaman",
    TabWidth = 120,
    Size = UDim2.fromOffset(540, 420),
    Theme = "Dark"
})

local TabMacro = Window:AddTab({ Title = "Macro", Icon = "repeat" })
local TabCodigos = Window:AddTab({ Title = "Códigos", Icon = "gift" })
local TabWeb = Window:AddTab({ Title = "Webhook", Icon = "send" })

local Status = TabMacro:AddParagraph({ Title = "Situação", Content = "Pronto" })

---------------------------------------------------------------- partida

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
    for _, Palavra in ipairs({ "end", "result", "over", "finish", "victory", "defeat", "complete", "won", "lost" }) do
        if E:find(Palavra, 1, true) then return true end
    end
    local Vida = Resumo().BaseHealth
    return type(Vida) == "number" and Vida <= 0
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

local Passos, Gravando, Tocando, Repetir = {}, false, false, false
local Slot = 1
local GravacaoId, ToqueId = 0, 0
local ArquivoMacro = "tower_macro.json"

-- tenta ler o slot da hotbar selecionada; se não achar, usa o do seletor
local function SlotSelecionado()
    local Ok, Sel = pcall(function() return GameState.SelectedHotbar() end)
    if not Ok or type(Sel) ~= "table" then return nil end
    for Chave, Valor in pairs(Sel) do
        local Nome = tostring(Chave):lower()
        if type(Valor) == "number" and (Nome:find("slot") or Nome:find("index")) then
            return Valor
        end
    end
end

local function Gravar()
    table.clear(Passos)
    local Inicio = os.clock()
    local Antes = {}
    for _, U in ipairs(Unidades()) do Antes[U.Entity] = U end
    local UltimoSlot = nil
    GravacaoId += 1
    local Meu = GravacaoId

    task.spawn(function()
        while Gravando and Meu == GravacaoId do
            UltimoSlot = SlotSelecionado() or UltimoSlot
            local Agora, Vistos = os.clock() - Inicio, {}

            for _, U in ipairs(Unidades()) do
                Vistos[U.Entity] = true
                local Velha = Antes[U.Entity]
                local Pos = { U.Pos.X, U.Pos.Y, U.Pos.Z }

                if not Velha then
                    table.insert(Passos, { A = "place", T = Agora, P = Pos, S = UltimoSlot or Slot })
                elseif U.Tier and Velha.Tier and U.Tier > Velha.Tier then
                    for _ = Velha.Tier + 1, U.Tier do
                        table.insert(Passos, { A = "upgrade", T = Agora, P = Pos })
                    end
                elseif U.Priority ~= Velha.Priority then
                    table.insert(Passos, { A = "priority", T = Agora, P = Pos, V = U.Priority })
                end
                Antes[U.Entity] = U
            end

            -- no fim da partida as unidades somem: isso não é venda
            if not Acabou() then
                for Entity, U in pairs(Antes) do
                    if not Vistos[Entity] then
                        table.insert(Passos, { A = "sell", T = Agora, P = { U.Pos.X, U.Pos.Y, U.Pos.Z } })
                        Antes[Entity] = nil
                    end
                end
            end

            Status:SetDesc("Gravando: " .. #Passos .. " ações")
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
    if Tocando then return end
    Tocando = true
    ToqueId += 1
    local Meu = ToqueId
    local function Ativa() return Tocando and Meu == ToqueId end

    task.spawn(function()
        repeat
            pcall(function() Gameplay.VoteStart() end)
            local Inicio = os.clock()

            for i, Passo in ipairs(Passos) do
                while Ativa() and os.clock() - Inicio < Passo.T do task.wait(0.2) end
                -- insiste enquanto falta dinheiro
                local Limite = os.clock() + 90
                while Ativa() and not Acabou() do
                    local Ok, Feito = pcall(Executar, Passo)
                    if (Ok and Feito) or os.clock() > Limite then break end
                    task.wait(1)
                end
                if not Ativa() or Acabou() then break end
                Status:SetDesc("Tocando: " .. i .. "/" .. #Passos)
            end

            if Repetir and Ativa() then
                Status:SetDesc("Esperando o fim da partida")
                while Ativa() and not Acabou() do task.wait(1) end
                task.wait(8)
                if Ativa() then pcall(function() Blink.GameResult.Replay.Fire() end) end
                while Ativa() and Acabou() do task.wait(1) end
                task.wait(5)
            end
        until not (Repetir and Ativa())

        if Meu == ToqueId then
            Tocando = false
            Status:SetDesc("Macro parado")
        end
    end)
end

TabMacro:AddDropdown("Slot", {
    Title = "Slot da unidade (reserva)",
    Description = "Usado se o script não detectar a hotbar",
    Values = { "1", "2", "3", "4", "5", "6" },
    Default = "1",
    Callback = function(V) Slot = tonumber(V) or 1 end
})

TabMacro:AddToggle("Gravar", {
    Title = "Gravar",
    Default = false,
    Callback = function(V)
        if V == Gravando then return end
        Gravando = V
        if V then
            Gravar()
        else
            pcall(writefile, ArquivoMacro, HttpService:JSONEncode(Passos))
            Status:SetDesc("Salvo: " .. #Passos .. " ações")
        end
    end
})

TabMacro:AddToggle("Repetir", {
    Title = "Repetir a partida",
    Default = false,
    Callback = function(V) Repetir = V end
})

TabMacro:AddToggle("Tocar", {
    Title = "Tocar macro",
    Default = false,
    Callback = function(V)
        if not V then
            Tocando = false
            return
        end
        if #Passos == 0 then
            pcall(function() Passos = HttpService:JSONDecode(readfile(ArquivoMacro)) end)
        end
        if #Passos == 0 then return Status:SetDesc("Nenhum macro gravado") end
        Tocar()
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

TabMacro:AddToggle("GraficoLeve", {
    Title = "Diminuir gráficos",
    Description = "Tira efeitos, sombras, nomes e esconde suas unidades",
    Default = false,
    Callback = GraficoLeve
})

---------------------------------------------------------------- códigos

local Codigos = { "RELEASE", "EA", "XMAS", "NEWYEAR", "REROLL", "CAPSULE" }
local StatusCodigo = TabCodigos:AddParagraph({ Title = "Situação", Content = "Pronto" })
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
        return StatusCodigo:SetDesc("Não achei o envio de códigos. Use a tela do jogo.")
    end
    task.spawn(function()
        for _, Codigo in ipairs(Lista) do
            local Ok = pcall(Enviar, Codigo)
            StatusCodigo:SetDesc(Codigo .. (Ok and ": enviado" or ": falhou"))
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

---------------------------------------------------------------- webhook

local URL, Ativo = "", false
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
    if URL == "" or not Pedir then return false end
    local Icone = FotoJogador()
    local Ok, Res = pcall(Pedir, {
        Url = URL,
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

-- guarda todos os números do save, para comparar antes e depois da partida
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

TabWeb:AddInput("URL", {
    Title = "URL do Webhook",
    Default = "",
    Placeholder = "https://discord.com/api/webhooks/...",
    Finished = true,
    Callback = function(V) URL = V:match("^%s*(.-)%s*$") end
})
TabWeb:AddToggle("Ativo", {
    Title = "Avisar no fim da partida",
    Default = false,
    Callback = function(V) Ativo = V end
})
local StatusWeb = TabWeb:AddParagraph({ Title = "Partida", Content = "..." })
TabWeb:AddButton({
    Title = "Testar Webhook",
    Callback = function()
        StatusWeb:SetDesc(Enviar("Teste", "Webhook funcionando", 0x3498DB) and "Teste enviado" or "Falha no envio")
    end
})

task.spawn(function()
    local Antes, Terminou = Numeros(), Acabou()
    while not Fluent.Unloaded do
        local R, Fim = Resumo(), Acabou()
        StatusWeb:SetDesc("Estado: " .. Estado() .. " | Wave: " .. tostring(R.Wave or "?"))

        if Fim and not Terminou then
            local Wave, Max, Mapa, Dif, Vida = R.Wave, R.MaxWave, R.Map, R.Difficulty, R.BaseHealth
            task.wait(5) -- tempo para as recompensas chegarem
            if Ativo then
                local Venceu = type(Vida) == "number" and Vida > 0
                Enviar(Venceu and "✅ Partida concluída" or "❌ Partida perdida",
                    "**Mapa:** " .. tostring(Mapa) .. " (" .. tostring(Dif) .. ")"
                    .. "\n**Wave:** " .. tostring(Wave) .. "/" .. tostring(Max)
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
