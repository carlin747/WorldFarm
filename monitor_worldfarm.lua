-- MONITOR DO WORLDFARM (execute ANTES do seu script)

local Fluent = loadstring(game:HttpGet(
    "https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"
))()

local RS = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")

local Registros = {}
local Codigos = {} -- { Texto = código, Vezes = n, Hora = "..." }
local Pausado = false
local Mostrar = { SCRIPT = true, JOGO = true, JOGADOR = true, RECEBIDO = true, LOCAL = true, PROGRAMA = true }
local Mudou = false

---------------------------------------------------------------- conversão para código

local function Aspas(Str)
    return '"' .. string.gsub(Str, '[%c"\\]', function(C)
        return string.format("\\%03d", string.byte(C))
    end) .. '"'
end

local function Numero(N)
    if N ~= N then return "0/0" end
    if N == math.huge then return "math.huge" end
    if N == -math.huge then return "-math.huge" end
    return tostring(N)
end

local function Numeros(...)
    local Partes = {}
    for _, N in ipairs({ ... }) do
        table.insert(Partes, Numero(N))
    end
    return table.concat(Partes, ", ")
end

local function Caminho(Objeto)
    if Objeto == game then return "game" end
    if Objeto == workspace then return "workspace" end
    if Objeto == Players.LocalPlayer then
        return 'game:GetService("Players").LocalPlayer'
    end

    local Pai = Objeto.Parent

    if not Pai then
        return "nil --[[sem pai: " .. Objeto.ClassName .. "]]"
    end

    if Pai == game then
        local Ok, Servico = pcall(game.GetService, game, Objeto.ClassName)
        if Ok and Servico == Objeto then
            return "game:GetService(" .. Aspas(Objeto.ClassName) .. ")"
        end
    end

    return Caminho(Pai) .. ":WaitForChild(" .. Aspas(Objeto.Name) .. ")"
end

local function Codificar(Valor, Nivel, Vistos)
    local Tipo = typeof(Valor)

    if Tipo == "nil" or Tipo == "boolean" then
        return tostring(Valor)
    elseif Tipo == "number" then
        return Numero(Valor)
    elseif Tipo == "string" then
        return Aspas(Valor)
    elseif Tipo == "Instance" then
        return Caminho(Valor)
    elseif Tipo == "EnumItem" then
        return tostring(Valor)
    elseif Tipo == "Vector3" then
        return "Vector3.new(" .. Numeros(Valor.X, Valor.Y, Valor.Z) .. ")"
    elseif Tipo == "Vector2" then
        return "Vector2.new(" .. Numeros(Valor.X, Valor.Y) .. ")"
    elseif Tipo == "CFrame" then
        return "CFrame.new(" .. Numeros(Valor:GetComponents()) .. ")"
    elseif Tipo == "Color3" then
        return "Color3.new(" .. Numeros(Valor.R, Valor.G, Valor.B) .. ")"
    elseif Tipo == "UDim" then
        return "UDim.new(" .. Numeros(Valor.Scale, Valor.Offset) .. ")"
    elseif Tipo == "UDim2" then
        return "UDim2.new(" .. Numeros(Valor.X.Scale, Valor.X.Offset,
            Valor.Y.Scale, Valor.Y.Offset) .. ")"
    elseif Tipo == "BrickColor" then
        return "BrickColor.new(" .. Aspas(Valor.Name) .. ")"
    elseif Tipo == "buffer" then
        return "buffer.fromstring(" .. Aspas(buffer.tostring(Valor)) .. ")"
    elseif Tipo == "table" then
        if Vistos[Valor] then return "nil --[[tabela cíclica]]" end
        if Nivel >= 6 then return "nil --[[tabela muito funda]]" end

        Vistos[Valor] = true

        local Partes = {}
        local Tamanho = 0

        -- parte em lista: {a, b, c}
        while rawget(Valor, Tamanho + 1) ~= nil and Tamanho < 100 do
            Tamanho = Tamanho + 1
            table.insert(Partes, Codificar(rawget(Valor, Tamanho), Nivel + 1, Vistos))
        end

        -- demais chaves: {[chave] = valor}
        for Chave, V in next, Valor do
            local NaLista = type(Chave) == "number" and Chave % 1 == 0
                and Chave >= 1 and Chave <= Tamanho

            if not NaLista then
                if #Partes >= 100 then
                    table.insert(Partes, "--[[...cortado]]")
                    break
                end

                table.insert(Partes, "[" .. Codificar(Chave, Nivel + 1, Vistos)
                    .. "] = " .. Codificar(V, Nivel + 1, Vistos))
            end
        end

        Vistos[Valor] = nil

        return "{" .. table.concat(Partes, ", ") .. "}"
    end

    return "nil --[[" .. Tipo .. " não suportado]]"
end

local function GerarCodigo(Objeto, Metodo, Args)
    local Lista = {}

    for i = 1, Args.n do
        table.insert(Lista, Codificar(Args[i], 0, {}))
    end

    return Caminho(Objeto) .. ":" .. Metodo .. "(" .. table.concat(Lista, ", ") .. ")"
end

-- copia as tabelas na hora do envio, caso o script as altere depois
local function Clonar(Valor, Nivel, Copias)
    if type(Valor) ~= "table" or Nivel > 6 then return Valor end
    if Copias[Valor] then return Copias[Valor] end

    local Copia = {}
    Copias[Valor] = Copia

    for Chave, V in next, Valor do
        Copia[Chave] = Clonar(V, Nivel + 1, Copias)
    end

    return Copia
end

---------------------------------------------------------------- registro

local function Registrar(Linha)
    if Pausado then return end

    table.insert(Registros, os.date("%H:%M:%S") .. " " .. Linha)

    while #Registros > 100 do
        table.remove(Registros, 1)
    end

    Mudou = true
end

local Gravando = false
local Passos = {}
local UltimoPasso = 0

local function RegistrarCodigo(Codigo, De, Tipo)
    -- gravador: só envios ao servidor, com o intervalo real entre eles
    if Gravando and (Tipo == "SCRIPT" or Tipo == "JOGO") and #Passos < 100
        and (Codigo:find(":FireServer(", 1, true) or Codigo:find(":InvokeServer(", 1, true)) then
        local Agora = os.clock()
        table.insert(Passos, { Codigo = Codigo, Espera = math.max(0.3, Agora - UltimoPasso) })
        UltimoPasso = Agora
    end

    if Pausado or not Mostrar[Tipo] then return end

    local Ultimo = Codigos[#Codigos]

    if Ultimo and Ultimo.Texto == Codigo and Ultimo.Tipo == Tipo and Ultimo.De == De then
        Ultimo.Vezes = Ultimo.Vezes + 1
        Mudou = true
        return
    end

    table.insert(Codigos, { Texto = Codigo, De = De, Tipo = Tipo, Vezes = 1, Hora = os.date("%H:%M:%S") })

    while #Codigos > 150 do
        table.remove(Codigos, 1)
    end

    Registrar(Tipo .. " " .. Codigo:sub(1, 120) .. "\nde: " .. De:sub(1, 200))
end

---------------------------------------------------------------- interface

local Window = Fluent:CreateWindow({
    Title = "Monitor",
    SubTitle = "WorldFarm",
    TabWidth = 110,
    Size = UDim2.fromOffset(520, 380),
    Theme = "Dark"
})

local TabCodigo = Window:AddTab({ Title = "Código", Icon = "code" })
local Tab = Window:AddTab({ Title = "Log", Icon = "list" })

local function Copiar(Texto)
    if setclipboard then
        setclipboard(Texto)
    end
end

TabCodigo:AddButton({
    Title = "Copiar último código",
    Callback = function()
        local Ultimo = Codigos[#Codigos]
        if Ultimo then Copiar(Ultimo.Texto) end
    end
})

TabCodigo:AddButton({
    Title = "Copiar todos os códigos",
    Callback = function()
        local Linhas = {}

        for _, Item in ipairs(Codigos) do
            table.insert(Linhas, "-- " .. Item.Hora .. " (x" .. Item.Vezes .. ")\n" .. Item.Texto)
        end

        Copiar(table.concat(Linhas, "\n\n"))
    end
})

---------------------------------------------------------------- criador de programas

local TabCriar = Window:AddTab({ Title = "Criar", Icon = "hammer" })
local Voltas = 1

local Status = TabCriar:AddParagraph({
    Title = "Como usar",
    Content = "Ligue Gravar, faça a ação no jogo, desligue e crie o programa."
})

TabCriar:AddToggle("Gravar", {
    Title = "Gravar",
    Default = false,
    Callback = function(Value)
        if Value then
            table.clear(Passos)
            UltimoPasso = os.clock()
        end
        Gravando = Value
        Status:SetDesc(#Passos .. " envios gravados")
    end
})

TabCriar:AddInput("Voltas", {
    Title = "Quantas vezes repetir",
    Default = "1",
    Numeric = true,
    Callback = function(Value)
        Voltas = math.clamp(math.floor(tonumber(Value) or 1), 1, 1000)
    end
})

TabCriar:AddButton({
    Title = "Criar programa (copia e salva)",
    Callback = function()
        if #Passos == 0 then
            Status:SetDesc("Nada gravado ainda")
            return
        end

        local Linhas = { "for volta = 1, " .. Voltas .. " do" }

        for _, Passo in ipairs(Passos) do
            table.insert(Linhas, string.format("    task.wait(%.2f)", Passo.Espera))
            table.insert(Linhas, "    " .. Passo.Codigo)
        end

        table.insert(Linhas, "end")
        local Programa = table.concat(Linhas, "\n")

        if setclipboard then setclipboard(Programa) end
        if writefile then writefile("programa_criado.lua", Programa) end

        Status:SetDesc(#Passos .. " envios no programa")
    end
})

---------------------------------------------------------------- console

local UIS = game:GetService("UserInputService")
local Destino = gethui and gethui() or game:GetService("CoreGui")

local Antiga = Destino:FindFirstChild("ConsoleWorldFarm")
if Antiga then Antiga:Destroy() end

local function Criar(Classe, Props, Pai)
    local Obj = Instance.new(Classe)
    for Nome, Valor in pairs(Props) do Obj[Nome] = Valor end
    Obj.Parent = Pai
    return Obj
end

local function Arredondar(Obj)
    Criar("UICorner", { CornerRadius = UDim.new(0, 6) }, Obj)
end

local Gui = Criar("ScreenGui", { Name = "ConsoleWorldFarm", ResetOnSpawn = false, DisplayOrder = 999 }, Destino)

local Tela = workspace.CurrentCamera.ViewportSize
local Largura, Altura = math.min(560, Tela.X - 20), math.min(340, Tela.Y - 60)

local Janela = Criar("Frame", {
    Size = UDim2.fromOffset(Largura, Altura),
    Position = UDim2.fromOffset((Tela.X - Largura) / 2, 30),
    BackgroundColor3 = Color3.fromRGB(14, 16, 20),
    BorderSizePixel = 0, ClipsDescendants = true
}, Gui)
Arredondar(Janela)

local Barra = Criar("TextLabel", {
    Size = UDim2.new(1, 0, 0, 30), Active = true,
    BackgroundColor3 = Color3.fromRGB(28, 32, 40), BorderSizePixel = 0,
    Font = Enum.Font.Code, TextSize = 14, TextColor3 = Color3.fromRGB(220, 225, 235),
    TextXAlignment = Enum.TextXAlignment.Left, Text = "  > Console"
}, Janela)

local function Botao(Texto, X, Y, W, Pai)
    local B = Criar("TextButton", {
        Size = UDim2.fromOffset(W, 22), Position = UDim2.new(1, X, 0, Y),
        BackgroundColor3 = Color3.fromRGB(45, 51, 63), BorderSizePixel = 0,
        Font = Enum.Font.Code, TextSize = 13,
        TextColor3 = Color3.fromRGB(230, 232, 238), Text = Texto
    }, Pai)
    Arredondar(B)
    return B
end

local Fechar = Botao("X", -28, 4, 24, Barra)
local Minimizar = Botao("_", -56, 4, 24, Barra)

local Busca = Criar("TextBox", {
    Size = UDim2.new(1, -190, 0, 22), Position = UDim2.fromOffset(6, 36),
    BackgroundColor3 = Color3.fromRGB(28, 32, 40), BorderSizePixel = 0,
    Font = Enum.Font.Code, TextSize = 13, ClearTextOnFocus = false,
    TextColor3 = Color3.fromRGB(230, 232, 238), Text = "", PlaceholderText = "filtrar..."
}, Janela)
Arredondar(Busca)

local Pausa = Botao("Pausar", -178, 36, 70, Janela)
local Rolagem = Botao("Auto: on", -104, 36, 70, Janela)
local Apagar = Botao("CLS", -30, 36, 24, Janela)

local Lista = Criar("ScrollingFrame", {
    Size = UDim2.new(1, -12, 1, -70), Position = UDim2.fromOffset(6, 64),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
}, Janela)
Criar("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Lista)

-- cores do código
local function Escapar(T)
    return (T:gsub("[&<>\"']", {
        ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;"
    }))
end

local function Pintar(T, Cor)
    return '<font color="' .. Cor .. '">' .. Escapar(T) .. '</font>'
end

local function Colorir(Codigo)
    local Saida, i = {}, 1

    while i <= #Codigo do
        -- texto entre aspas (as aspas internas já vêm como \034)
        local Trecho = Codigo:match('^"[^"]*"', i)
        local Cor = "#9ECE6A"

        if not Trecho then
            Trecho = Codigo:match("^[%a_][%w_]*", i)
            if Trecho then
                local Depois = i + #Trecho
                if Trecho == "true" or Trecho == "false" or Trecho == "nil" then
                    Cor = "#BB9AF7"
                elseif Codigo:sub(Depois, Depois) == "(" then
                    Cor = "#7AA2F7" -- funções e métodos
                else
                    Cor = "#C0CAF5"
                end
            else
                Trecho = Codigo:match("^%d[%d%.eE]*", i)
                Cor = "#FF9E64"
                if not Trecho then
                    Trecho, Cor = Codigo:sub(i, i), "#89DDFF"
                end
            end
        end

        table.insert(Saida, Pintar(Trecho, Cor))
        i = i + #Trecho
    end

    return table.concat(Saida)
end

local Linhas = {} -- [item] = botão
local AutoRolar = true
local Ordem = 0

local function Desenhar()
    local Atuais = {}
    local Filtro = Busca.Text:lower()
    local Novo = false

    for _, Item in ipairs(Codigos) do
        Atuais[Item] = true
        local Linha = Linhas[Item]

        if not Linha then
            Ordem = Ordem + 1
            Novo = true

            Linha = Criar("TextButton", {
                Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = Color3.fromRGB(22, 25, 32), BorderSizePixel = 0,
                Font = Enum.Font.Code, TextSize = 13, RichText = true, TextWrapped = true,
                TextColor3 = Color3.fromRGB(192, 202, 245),
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = Ordem, AutoButtonColor = true
            }, Lista)
            Arredondar(Linha)
            Criar("UIPadding", {
                PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
                PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)
            }, Linha)

            Linha:SetAttribute("Numero", Ordem)
            Linha.Activated:Connect(function()
                Copiar(Item.Texto)
                Barra.Text = "  > Código #" .. Linha:GetAttribute("Numero") .. " copiado"
                task.delay(1.5, function() Barra.Text = "  > Console" end)
            end)
            Linhas[Item] = Linha
        end

        if Linha:GetAttribute("Vezes") ~= Item.Vezes then
            Linha:SetAttribute("Vezes", Item.Vezes)
            local Programa = Item.Tipo == "PROGRAMA"
            local Limite = Programa and 8000 or 1500
            local Texto = Item.Texto:sub(1, Limite)
            if #Item.Texto > Limite then
                Texto = Texto .. "\n... (toque para copiar o código inteiro)"
            end

            Linha.Text = Pintar("#" .. Linha:GetAttribute("Numero") .. "  " .. Item.Hora .. "  [" .. Item.Tipo .. "]", "#7DCFFF")
                .. (Item.Vezes > 1 and Pintar("  x" .. Item.Vezes, "#E0AF68") or "")
                .. "\n" .. Pintar("de: " .. Item.De:sub(1, 200), "#565F89")
                .. "\n" .. (Programa and Escapar(Texto) or Colorir(Texto))
        end

        Linha.Visible = Filtro == "" or (Item.Tipo .. " " .. Item.De .. " " .. Item.Texto):lower():find(Filtro, 1, true) ~= nil
    end

    for Item, Linha in pairs(Linhas) do
        if not Atuais[Item] then
            Linha:Destroy()
            Linhas[Item] = nil
        end
    end

    if Novo and AutoRolar then
        task.defer(function()
            Lista.CanvasPosition = Vector2.new(0, Lista.AbsoluteCanvasSize.Y)
        end)
    end
end

Busca:GetPropertyChangedSignal("Text"):Connect(Desenhar)

Pausa.Activated:Connect(function()
    Pausado = not Pausado
    Pausa.Text = Pausado and "Retomar" or "Pausar"
end)

Rolagem.Activated:Connect(function()
    AutoRolar = not AutoRolar
    Rolagem.Text = AutoRolar and "Auto: on" or "Auto: off"
end)

Apagar.Activated:Connect(function()
    table.clear(Codigos)
    Desenhar()
end)

Fechar.Activated:Connect(function() Gui.Enabled = false end)

local Minimizado = false
Minimizar.Activated:Connect(function()
    Minimizado = not Minimizado
    Janela.Size = UDim2.fromOffset(Largura, Minimizado and 30 or Altura)
end)

-- arrastar pela barra (mouse ou toque)
local Arrasto, Inicio, Origem

Barra.InputBegan:Connect(function(Input)
    if Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch then
        Arrasto, Inicio, Origem = Input, Input.Position, Janela.Position
    end
end)

local Mover = UIS.InputChanged:Connect(function(Input)
    if Arrasto and (Input == Arrasto or Input.UserInputType == Enum.UserInputType.MouseMovement) then
        local D = Input.Position - Inicio
        Janela.Position = UDim2.fromOffset(Origem.X.Offset + D.X, Origem.Y.Offset + D.Y)
    end
end)

local Soltar = UIS.InputEnded:Connect(function(Input)
    if Arrasto and Input.UserInputType == Arrasto.UserInputType then
        Arrasto = nil
    end
end)

TabCodigo:AddButton({
    Title = "Abrir / fechar console",
    Callback = function() Gui.Enabled = not Gui.Enabled end
})


Tab:AddToggle("Pausar", {
    Title = "Pausar",
    Default = false,
    Callback = function(Value) Pausado = Value end
})

for _, Tipo in ipairs({ "SCRIPT", "JOGO", "JOGADOR", "RECEBIDO", "LOCAL", "PROGRAMA" }) do
    Tab:AddToggle("Ver" .. Tipo, {
        Title = "Capturar " .. Tipo,
        Default = true,
        Callback = function(Value) Mostrar[Tipo] = Value end
    })
end

Tab:AddButton({
    Title = "Copiar log",
    Callback = function() Copiar(table.concat(Registros, "\n")) end
})

Tab:AddButton({
    Title = "Limpar",
    Callback = function()
        table.clear(Registros)
        table.clear(Codigos)
        Mudou = true
    end
})

local Painel = Tab:AddParagraph({ Title = "Últimos registros", Content = "Aguardando..." })

-- atualiza a tela no máximo 2 vezes por segundo
task.spawn(function()
    while not Fluent.Unloaded do
        if Mudou then
            Mudou = false

            Painel:SetDesc(table.concat(Registros, "\n\n", math.max(1, #Registros - 7)))

            Desenhar()
        end

        task.wait(0.5)
    end

    -- fechou o monitor: remove o console também
    Mover:Disconnect()
    Soltar:Disconnect()
    Gui:Destroy()
end)

---------------------------------------------------------------- explorar serviços e enviar ao Discord

do
    local Http = game:GetService("HttpService")
    local TabExp = Window:AddTab({ Title = "Explorar", Icon = "folder" })
    local Pedir = request or http_request or (syn and syn.request) -- guardado antes da captura

    local URL, Atual, Mapa, Filtro = "", nil, {}, ""
    local Servicos = { "ReplicatedStorage", "Workspace", "Players", "ReplicatedFirst",
        "StarterGui", "StarterPlayer", "Lighting", "SoundService", "Teams" }

    local Info = TabExp:AddParagraph({ Title = "Local atual", Content = "Escolha um serviço" })
    local Itens

    local function Atualizar()
        if not Atual then return end
        Mapa = {}
        local Rotulos, Contagem = {}, {}

        for _, Filho in ipairs(Atual:GetChildren()) do
            if #Rotulos >= 300 then break end
            if Filtro == "" or Filho.Name:lower():find(Filtro, 1, true) then
                local Base = Filho.Name .. " [" .. Filho.ClassName .. "]"
                Contagem[Base] = (Contagem[Base] or 0) + 1
                local Rotulo = Contagem[Base] > 1 and (Base .. " #" .. Contagem[Base]) or Base
                Mapa[Rotulo] = Filho
                table.insert(Rotulos, Rotulo)
            end
        end

        table.sort(Rotulos)
        Itens:SetValues(Rotulos)
        Itens:SetValue(nil)
        Info:SetDesc(Atual:GetFullName() .. "\n" .. #Rotulos .. " itens na lista")
    end

    local function Abrir(Objeto)
        Atual = Objeto
        Atualizar()
    end

    TabExp:AddDropdown("ExpServico", {
        Title = "Abrir serviço",
        Values = Servicos,
        AllowNull = true,
        Callback = function(Nome)
            if Nome and Itens then Abrir(game:GetService(Nome)) end
        end
    })

    TabExp:AddInput("ExpFiltro", {
        Title = "Procurar nome neste local",
        Default = "",
        Finished = true,
        Callback = function(Valor)
            Filtro = Valor:lower()
            if Itens then Atualizar() end
        end
    })

    Itens = TabExp:AddDropdown("ExpItens", {
        Title = "Itens (escolher abre o item)",
        Values = {},
        AllowNull = true,
        Callback = function(Rotulo)
            local Objeto = Rotulo and Mapa[Rotulo]
            if Objeto then task.defer(Abrir, Objeto) end
        end
    })

    TabExp:AddButton({
        Title = "Voltar",
        Callback = function()
            if Atual and Atual.Parent and Atual.Parent ~= game then Abrir(Atual.Parent) end
        end
    })

    -- caminho, lista do que tem dentro e, se for script, o código
    local function Relatorio()
        if not Atual then return nil end
        local Linhas = { "-- " .. Atual:GetFullName() .. " [" .. Atual.ClassName .. "]", Caminho(Atual), "" }

        for _, Filho in ipairs(Atual:GetChildren()) do
            table.insert(Linhas, "-- " .. Filho.Name .. " [" .. Filho.ClassName .. "]")
        end

        if Atual:IsA("LocalScript") or Atual:IsA("ModuleScript") then
            local Ok, Fonte = false, "seu executor não tem decompile"
            if decompile then Ok, Fonte = pcall(decompile, Atual) end
            table.insert(Linhas, "")
            table.insert(Linhas, Ok and tostring(Fonte) or ("-- sem código: " .. tostring(Fonte)))
        end

        return table.concat(Linhas, "\n")
    end

    -- envia como arquivo, para não cortar textos grandes
    local function Mandar(Nome, Texto)
        if not Texto or Texto == "" then return Info:SetDesc("Nada para enviar") end
        if URL == "" or not Pedir then return Info:SetDesc("Coloque a URL do webhook") end

        task.spawn(function()
            local Divisor = "----Monitor" .. Http:GenerateGUID(false)
            local Corpo = "--" .. Divisor .. "\r\n"
                .. 'Content-Disposition: form-data; name="files[0]"; filename="' .. Nome .. '.lua"\r\n'
                .. "Content-Type: text/plain\r\n\r\n"
                .. Texto .. "\r\n--" .. Divisor .. "--\r\n"

            local Ok, Res = pcall(Pedir, {
                Url = URL,
                Method = "POST",
                Headers = { ["Content-Type"] = "multipart/form-data; boundary=" .. Divisor },
                Body = Corpo
            })
            local Codigo = Ok and Res and Res.StatusCode
            Info:SetDesc(Codigo and Codigo >= 200 and Codigo < 300 and "Enviado ao Discord"
                or ("Falha no envio: " .. tostring(Codigo or Res)))
        end)
    end

    TabExp:AddInput("ExpWebhook", {
        Title = "URL do Webhook",
        Default = "",
        Placeholder = "https://discord.com/api/webhooks/...",
        Finished = true,
        Callback = function(Valor) URL = Valor:match("^%s*(.-)%s*$") end
    })

    TabExp:AddButton({
        Title = "Enviar item aberto ao Discord",
        Callback = function()
            local Nome = Atual and Atual.Name:gsub("[^%w_%-]", "_") or "item"
            Mandar(Nome, Relatorio())
        end
    })

    TabExp:AddButton({
        Title = "Copiar item aberto",
        Callback = function()
            local Texto = Relatorio()
            if Texto then Copiar(Texto) end
        end
    })

    TabExp:AddButton({
        Title = "Enviar códigos capturados ao Discord",
        Callback = function()
            local Linhas = {}
            for _, Item in ipairs(Codigos) do
                table.insert(Linhas, "-- " .. Item.Hora .. " [" .. Item.Tipo .. "] " .. Item.De
                    .. "\n" .. Item.Texto)
            end
            Mandar("codigos", table.concat(Linhas, "\n\n"))
        end
    })
end

---------------------------------------------------------------- captura

local Eu = Players.LocalPlayer
local Recentes = {}

-- segura repetições muito rápidas (menos de 0,3 s) do mesmo item
local function Liberado(Chave)
    local Agora = os.clock()
    if Recentes[Chave] and Agora - Recentes[Chave] < 0.3 then return false end
    Recentes[Chave] = Agora
    return true
end

-- mostra o código de um script do jogo (uma vez por script)
local ScriptsVistos = setmetatable({}, { __mode = "k" })

local function MostrarPrograma(Script)
    if ScriptsVistos[Script] or Pausado or not Mostrar.PROGRAMA then return end
    ScriptsVistos[Script] = true

    local Ok, Fonte = false, "-- seu executor não tem decompile"
    if decompile then
        Ok, Fonte = pcall(decompile, Script)
        if not Ok then
            Fonte = "-- não foi possível descompilar: " .. tostring(Fonte)
        end
    end

    RegistrarCodigo(tostring(Fonte), "script do jogo: " .. Script:GetFullName(), "PROGRAMA")
end

local function QuemChamou()
    local Script = getcallingscript and getcallingscript()
    if Script then
        -- chamada com ponto: ":" dentro do hook trocaria o método original
        task.defer(MostrarPrograma, Script)
        return game.GetFullName(Script)
    end
    return (debug.traceback("", 3):gsub("%s*\n%s*", " | "))
end

local function Enviar(Tipo, De, Gerar)
    task.defer(function()
        local Ok, Codigo = pcall(Gerar)
        if Ok then
            RegistrarCodigo(Codigo, De, Tipo)
        else
            Registrar("Falha ao gerar código: " .. tostring(Codigo))
        end
    end)
end

local function CopiarArgs(...)
    local Args, Copias = table.pack(...), {}
    for i = 1, Args.n do
        Args[i] = Clonar(Args[i], 0, Copias)
    end
    return Args
end

-- método -> classes aceitas (true = qualquer uma)
local Metodos = {
    FireServer = { RemoteEvent = true, UnreliableRemoteEvent = true },
    InvokeServer = { RemoteFunction = true },
    Fire = { BindableEvent = true },
    Invoke = { BindableFunction = true },
    MoveTo = { Humanoid = true, Model = true },
    PivotTo = true,
    Activate = { Tool = true },
    EquipTool = { Humanoid = true },
    UnequipTools = { Humanoid = true },
    ChangeState = { Humanoid = true },
    HttpGet = { DataModel = true },
    HttpPost = { DataModel = true }
}

local Propriedades = {
    CFrame = true, Position = true, WalkSpeed = true, JumpPower = true,
    JumpHeight = true, AssemblyLinearVelocity = true, Health = true
}

if hookmetamethod and getnamecallmethod and checkcaller then
    local Antigo
    Antigo = hookmetamethod(game, "__namecall", function(self, ...)
        local Metodo = getnamecallmethod()
        local Classes = Metodos[Metodo]

        if Classes and not Pausado and (Classes == true or Classes[self.ClassName]) then
            local Tipo = checkcaller() and "SCRIPT" or "JOGO"

            if Mostrar[Tipo] and (Tipo == "SCRIPT" or Liberado(Metodo .. tostring(self))) then
                local Args = CopiarArgs(...)
                local De = QuemChamou()
                Enviar(Tipo, De, function() return GerarCodigo(self, Metodo, Args) end)
            end
        end

        return Antigo(self, ...)
    end)

    -- ações locais: mudanças no seu personagem feitas por algum script
    local AntigoSet
    AntigoSet = hookmetamethod(game, "__newindex", function(self, Chave, Valor)
        if Propriedades[Chave] and Mostrar.LOCAL and not Pausado then
            local Boneco = Eu.Character

            if Boneco and self.Parent == Boneco and Liberado(Chave .. tostring(self)) then
                local De = (checkcaller() and "seu script: " or "jogo: ") .. QuemChamou()
                Enviar("LOCAL", De, function()
                    return Caminho(self) .. "." .. Chave .. " = " .. Codificar(Valor, 0, {})
                end)
            end
        end

        return AntigoSet(self, Chave, Valor)
    end)

    Registrar("Monitor de chamadas ativo")
else
    Registrar("Executor sem hookmetamethod: chamadas não aparecem")
end

-- FUNÇÕES DE EXECUTOR (e pedidos externos)
if getgenv then
    local Env = getgenv()
    Env.__MonitorOriginais = Env.__MonitorOriginais or {}

    local Nomes = { "firetouchinterest", "fireproximityprompt", "fireclickdetector",
        "firesignal", "request", "http_request" }

    for _, Nome in ipairs(Nomes) do
        local Original = Env.__MonitorOriginais[Nome] or Env[Nome]

        if type(Original) == "function" then
            Env.__MonitorOriginais[Nome] = Original

            Env[Nome] = function(...)
                local Args = CopiarArgs(...)

                -- em pedidos HTTP, guarda só método e endereço
                if (Nome == "request" or Nome == "http_request") and type(Args[1]) == "table" then
                    Args = table.pack({ Url = Args[1].Url, Method = Args[1].Method })
                end

                Enviar("SCRIPT", "executor: " .. Nome, function()
                    local Lista = {}
                    for i = 1, Args.n do
                        table.insert(Lista, Codificar(Args[i], 0, {}))
                    end
                    return Nome .. "(" .. table.concat(Lista, ", ") .. ")"
                end)

                return Original(...)
            end
        end
    end
end

-- PROGRAMAS executados com loadstring depois do monitor
if getgenv and loadstring then
    local Env = getgenv()
    Env.__MonitorLoadstring = Env.__MonitorLoadstring or loadstring
    local Original = Env.__MonitorLoadstring

    Env.loadstring = function(Fonte, ...)
        if type(Fonte) == "string" then
            task.defer(RegistrarCodigo, Fonte, "loadstring", "PROGRAMA")
        end
        return Original(Fonte, ...)
    end
end

-- AÇÕES DO JOGADOR
local UIJogo = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")

UIJogo.InputBegan:Connect(function(Input)
    if UIJogo:GetFocusedTextBox() then return end -- não registra o que é digitado

    if Input.UserInputType == Enum.UserInputType.Keyboard then
        RegistrarCodigo("-- tecla " .. tostring(Input.KeyCode), "teclado", "JOGADOR")
    elseif Input.UserInputType == Enum.UserInputType.MouseButton1
        or Input.UserInputType == Enum.UserInputType.Touch then
        local P = Input.Position
        RegistrarCodigo("-- clique/toque em " .. math.floor(P.X) .. ", " .. math.floor(P.Y),
            "tela", "JOGADOR")
    end
end)

Prompts.PromptTriggered:Connect(function(Prompt)
    Enviar("JOGADOR", "ProximityPrompt", function()
        return "fireproximityprompt(" .. Caminho(Prompt) .. ")"
    end)
end)

local Vigiados = setmetatable({}, { __mode = "k" })

local function Vigiar(Objeto)
    if Vigiados[Objeto] then return end

    if Objeto:IsA("RemoteEvent") or Objeto.ClassName == "UnreliableRemoteEvent" then
        Vigiados[Objeto] = true
        Objeto.OnClientEvent:Connect(function(...)
            if Mostrar.RECEBIDO and not Pausado then
                local Args = CopiarArgs(...)
                Enviar("RECEBIDO", "servidor via " .. Objeto:GetFullName(), function()
                    return GerarCodigo(Objeto, "OnClientEvent", Args)
                end)
            end
        end)
    elseif Objeto:IsA("GuiButton") then
        Vigiados[Objeto] = true
        Objeto.Activated:Connect(function()
            Enviar("JOGADOR", "botão da tela", function()
                return "firesignal(" .. Caminho(Objeto) .. ".Activated)"
            end)
        end)
    elseif Objeto:IsA("Tool") then
        Vigiados[Objeto] = true
        Objeto.Activated:Connect(function()
            Enviar("JOGADOR", "ferramenta usada", function()
                return Caminho(Objeto) .. ":Activate()"
            end)
        end)
    end
end

local function Observar(Raiz)
    for _, Objeto in ipairs(Raiz:GetDescendants()) do
        Vigiar(Objeto)
    end
    Raiz.DescendantAdded:Connect(Vigiar)
end

Observar(RS)
Observar(workspace)
Observar(Eu) -- mochila e botões do PlayerGui

-- ERROS E AVISOS
LogService.MessageOut:Connect(function(Mensagem, Tipo)
    if Tipo == Enum.MessageType.MessageError then
        Registrar("ERRO " .. string.sub(Mensagem, 1, 250))
    elseif Tipo == Enum.MessageType.MessageWarning then
        Registrar("AVISO " .. string.sub(Mensagem, 1, 250))
    end
end)

Window:SelectTab(1)
