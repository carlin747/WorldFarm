-- Temas.lua | biblioteca de interface
local Library = {}

function Library.CreateWindow(options)
options = options or {}

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
if not player then
    warn("Temas: jogador local nao encontrado.")
    return
end

local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("TemasDemo")
if old then old:Destroy(); task.wait() end -- espera o menu antigo se limpar

local Themes = {
    ["Dark"] = {BG=Color3.fromRGB(18,18,22),Panel=Color3.fromRGB(26,26,32),Item=Color3.fromRGB(34,34,42),Accent=Color3.fromRGB(150,150,160),Text=Color3.fromRGB(245,245,248),Muted=Color3.fromRGB(155,155,165)},
    ["AMOLED"] = {BG=Color3.fromRGB(0,0,0),Panel=Color3.fromRGB(8,8,8),Item=Color3.fromRGB(18,18,18),Accent=Color3.fromRGB(220,220,220),Text=Color3.fromRGB(255,255,255),Muted=Color3.fromRGB(145,145,145)},
    ["Crimson"] = {BG=Color3.fromRGB(22,10,13),Panel=Color3.fromRGB(35,15,19),Item=Color3.fromRGB(52,22,28),Accent=Color3.fromRGB(220,55,75),Text=Color3.fromRGB(255,240,242),Muted=Color3.fromRGB(180,135,142)},
    ["Cyberpunk"] = {BG=Color3.fromRGB(13,12,28),Panel=Color3.fromRGB(23,19,43),Item=Color3.fromRGB(36,27,58),Accent=Color3.fromRGB(255,65,190),Text=Color3.fromRGB(245,240,255),Muted=Color3.fromRGB(165,145,190)},
    ["Dracula"] = {BG=Color3.fromRGB(24,22,32),Panel=Color3.fromRGB(36,33,48),Item=Color3.fromRGB(49,44,64),Accent=Color3.fromRGB(189,147,249),Text=Color3.fromRGB(248,248,242),Muted=Color3.fromRGB(170,165,185)},
    ["Emerald"] = {BG=Color3.fromRGB(9,22,18),Panel=Color3.fromRGB(17,36,29),Item=Color3.fromRGB(25,51,40),Accent=Color3.fromRGB(45,205,130),Text=Color3.fromRGB(235,250,242),Muted=Color3.fromRGB(140,180,158)},
    ["Gold"] = {BG=Color3.fromRGB(25,21,12),Panel=Color3.fromRGB(41,34,18),Item=Color3.fromRGB(58,47,25),Accent=Color3.fromRGB(230,180,65),Text=Color3.fromRGB(255,248,225),Muted=Color3.fromRGB(185,165,120)},
    ["Ocean"] = {BG=Color3.fromRGB(10,19,29),Panel=Color3.fromRGB(17,32,47),Item=Color3.fromRGB(25,47,65),Accent=Color3.fromRGB(45,175,220),Text=Color3.fromRGB(235,249,255),Muted=Color3.fromRGB(140,175,195)},
    ["Sunset"] = {BG=Color3.fromRGB(30,16,22),Panel=Color3.fromRGB(48,24,30),Item=Color3.fromRGB(65,32,39),Accent=Color3.fromRGB(255,125,90),Text=Color3.fromRGB(255,242,235),Muted=Color3.fromRGB(195,150,140)},
    ["Snow"] = {BG=Color3.fromRGB(225,229,236),Panel=Color3.fromRGB(245,247,250),Item=Color3.fromRGB(232,236,243),Accent=Color3.fromRGB(85,115,155),Text=Color3.fromRGB(28,34,45),Muted=Color3.fromRGB(100,110,125)},
    ["Amethyst"] = {BG=Color3.fromRGB(22,15,34),Panel=Color3.fromRGB(36,25,53),Item=Color3.fromRGB(51,35,72),Accent=Color3.fromRGB(165,105,230),Text=Color3.fromRGB(248,240,255),Muted=Color3.fromRGB(175,150,195)},
    ["Orange"] = {BG=Color3.fromRGB(29,18,10),Panel=Color3.fromRGB(46,28,15),Item=Color3.fromRGB(62,39,20),Accent=Color3.fromRGB(245,135,45),Text=Color3.fromRGB(255,246,232),Muted=Color3.fromRGB(190,155,120)},
    ["Amber Glow"] = {BG=Color3.fromRGB(30,23,9),Panel=Color3.fromRGB(48,37,13),Item=Color3.fromRGB(66,50,17),Accent=Color3.fromRGB(255,190,55),Text=Color3.fromRGB(255,249,225),Muted=Color3.fromRGB(195,170,115)},
    ["Rainbow"] = {BG=Color3.fromRGB(20,18,29),Panel=Color3.fromRGB(32,28,43),Item=Color3.fromRGB(45,39,58),Accent=Color3.fromRGB(190,105,235),Text=Color3.fromRGB(250,245,255),Muted=Color3.fromRGB(175,160,195)},
    ["Galaxy"] = {BG=Color3.fromRGB(13,12,29),Panel=Color3.fromRGB(25,22,49),Item=Color3.fromRGB(38,32,68),Accent=Color3.fromRGB(110,105,235),Text=Color3.fromRGB(242,240,255),Muted=Color3.fromRGB(155,150,195)},
    ["Aurora"] = {BG=Color3.fromRGB(10,24,25),Panel=Color3.fromRGB(17,39,39),Item=Color3.fromRGB(26,55,53),Accent=Color3.fromRGB(65,210,175),Text=Color3.fromRGB(235,255,249),Muted=Color3.fromRGB(140,190,180)},
    ["Rose Gold"] = {BG=Color3.fromRGB(29,19,22),Panel=Color3.fromRGB(47,30,34),Item=Color3.fromRGB(65,41,45),Accent=Color3.fromRGB(220,155,145),Text=Color3.fromRGB(255,245,242),Muted=Color3.fromRGB(190,155,150)},
    ["Sapphire"] = {BG=Color3.fromRGB(10,17,31),Panel=Color3.fromRGB(17,28,49),Item=Color3.fromRGB(25,41,68),Accent=Color3.fromRGB(65,125,235),Text=Color3.fromRGB(238,245,255),Muted=Color3.fromRGB(145,170,205)},
    ["Neon"] = {BG=Color3.fromRGB(12,18,20),Panel=Color3.fromRGB(20,30,32),Item=Color3.fromRGB(29,43,45),Accent=Color3.fromRGB(70,255,165),Text=Color3.fromRGB(240,255,248),Muted=Color3.fromRGB(145,185,170)},
    ["Blood"] = {BG=Color3.fromRGB(24,8,11),Panel=Color3.fromRGB(39,12,17),Item=Color3.fromRGB(55,17,23),Accent=Color3.fromRGB(165,25,45),Text=Color3.fromRGB(255,238,240),Muted=Color3.fromRGB(175,125,132)},
}

-- Personalize aqui
local TITULO, SUBTITULO = options.Title or "Temas UI", options.SubTitle or ""
local LOGO = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=150&h=150" -- icone do jogo

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "TemasDemo", false, true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local C = Themes.Dark

-- Salvamento automatico
local HttpService = game:GetService("HttpService")
local FILE = "TemasUI_config.json"
local config = {toggles = {}, theme = "Dark"}
pcall(function()
    local raw
    if readfile then
        local ok, data = pcall(readfile, FILE) -- nao depende de isfile
        if ok and type(data) == "string" and data ~= "" then raw = data end
    end
    raw = raw or player:GetAttribute("TemasConfig")
    if raw then
        local data = HttpService:JSONDecode(raw)
        config.toggles = data.toggles or {}
        if Themes[data.theme] then config.theme = data.theme end
    end
end)
local function save()
    local ok, err = pcall(function()
        local raw = HttpService:JSONEncode(config)
        player:SetAttribute("TemasConfig", raw)
        if writefile then writefile(FILE, raw) end
    end)
    if not ok then warn("Temas: nao foi possivel salvar:", err) end
end
local transparent = false
local perf, animated = false, false

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function corner(p, r) create("UICorner", {CornerRadius = UDim.new(0, r or 8)}, p) end
local function paint(o)
    local bg, fg = o:GetAttribute("Bg"), o:GetAttribute("Fg")
    if bg then
        if o:IsA("UIStroke") then o.Color = C[bg] else o.BackgroundColor3 = C[bg] end
    end
    if fg then o.TextColor3 = C[fg] end
end
local function box(parent, x, y, w, h, bg, r)
    local f = create("Frame", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0}, parent)
    f:SetAttribute("Bg", bg); paint(f); corner(f, r)
    return f
end
local function text(parent, str, x, y, w, h, size, fg, class)
    local t = create(class or "TextLabel", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = str, TextSize = size, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true}, parent)
    t:SetAttribute("Fg", fg or "Text"); paint(t)
    return t
end
local function button(parent, str, x, y, w, h, size)
    local b = text(parent, str, x, y, w, h, size, "Text", "TextButton")
    b.TextXAlignment = Enum.TextXAlignment.Center
    return b
end
local function outline(parent, key)
    local s = create("UIStroke", {Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, parent)
    s:SetAttribute("Bg", key or "Item"); paint(s)
end

-- Janela
local main = box(gui, 0, 0, 620, 420, "BG", 12)
main.AnchorPoint = Vector2.new(0.5, 0)
local scale = create("UIScale", {}, main)
local view = workspace.CurrentCamera.ViewportSize
scale.Scale = math.min(1, (view.X - 10) / 1010, (view.Y - 16) / 420)
main.Position = UDim2.new(0.5, 0, 0.5, -210 * scale.Scale)

local top = box(main, 0, 0, 620, 40, "BG", 12)
local function logo(parent, x, y, s)
    local i = create("ImageLabel", {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, Image = LOGO}, parent)
    corner(i, 8)
    return i
end
local smallLogo = logo(top, 14, 10, 20)
text(top, TITULO, 40, 0, 80, 40, 13)
text(top, SUBTITULO, 110, 0, 120, 40, 13, "Muted")
local mobile = button(top, "Mobile", 420, 6, 60, 28, 11)
local minimize = button(top, "−", 490, 6, 36, 28, 20)
local maximize = button(top, "□", 532, 6, 36, 28, 20)
local close = button(top, "×", 576, 6, 36, 28, 22)

-- Barra lateral
local side = box(main, 10, 46, 160, 364, "BG")
local card = box(side, 0, 0, 160, 92, "Panel", 10)
local bigLogo = logo(card, 45, 11, 70)

local user = box(side, 0, 98, 160, 50, "Panel")
local avatar = create("ImageLabel", {Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(36, 36), BorderSizePixel = 0}, user)
avatar:SetAttribute("Bg", "Item"); paint(avatar); corner(avatar, 18)
local nameLabel = text(user, "Anonymous", 50, 8, 82, 17, 11)
local tagLabel = text(user, "@•••••••", 50, 26, 100, 15, 10, "Muted")
local eye = button(user, "○", 136, 4, 20, 20, 14)
local shown = false
eye.MouseButton1Click:Connect(function()
    shown = not shown
    nameLabel.Text = shown and player.DisplayName or "Anonymous"
    tagLabel.Text = shown and ("@" .. player.Name) or "@•••••••"
    eye.Text = shown and "●" or "○"
end)

local search = create("TextBox", {Position = UDim2.fromOffset(0, 154), Size = UDim2.fromOffset(160, 30), Text = "", PlaceholderText = "Search...", TextSize = 11, Font = Enum.Font.Gotham, ClearTextOnFocus = false, BorderSizePixel = 0}, side)
search:SetAttribute("Bg", "Panel"); search:SetAttribute("Fg", "Text"); paint(search); corner(search)

-- Icones desenhados (nao dependem de fonte)
local function icon(parent, kind)
    local h = create("Frame", {Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1}, parent)
    if kind == "layers" then
        for i = 0, 2 do box(h, 1, 1 + i * 5, 14, 3, "Text", 2) end
    elseif kind == "gear" then
        for i = 0, 3 do box(h, 8, 8, 4, 17, "Text", 1).Rotation = i * 45 end
        for _, f in ipairs(h:GetChildren()) do f.AnchorPoint = Vector2.new(0.5, 0.5) end
        box(h, 2, 2, 12, 12, "Text", 6); box(h, 5, 5, 6, 6, "BG", 3)
    elseif kind == "spin" then
        for i = 0, 7 do
            local a = i * math.pi / 4
            box(h, 7 + math.cos(a) * 6, 7 + math.sin(a) * 6, 3, 3, "Text", 2)
        end
    else
        for i = 0, 3 do
            box(h, (i % 2) * 9, math.floor(i / 2) * 9, 7, 7, "Text", (kind == "float" and i == 1) and 4 or 2)
        end
    end
end

-- Abas
local content = box(main, 178, 46, 432, 364, "BG")
local tabs, pages, marks = {}, {}, {}
local function selectTab(name)
    for n, b in pairs(tabs) do
        b.BackgroundTransparency = n == name and 0 or 1
        marks[n].Visible = n == name
        pages[n].Visible = n == name
    end
end
local tabList = create("ScrollingFrame", {Position = UDim2.fromOffset(0, 190), Size = UDim2.fromOffset(160, 174), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, side)
create("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, tabList)
local function addTab(name, kind, order)
    local b = create("TextButton", {LayoutOrder = order, Size = UDim2.fromOffset(160, 32), Text = "", AutoButtonColor = false, BorderSizePixel = 0}, tabList)
    b:SetAttribute("Bg", "Item"); paint(b); corner(b, 6)
    marks[name] = box(b, 0, 8, 3, 16, "Accent", 2)
    icon(b, kind)
    text(b, name, 33, 0, 95, 32, 12)
    local page = create("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, content)
    create("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    tabs[name], pages[name] = b, page
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    text(page, name, 0, 0, 400, 32, 24)
    return page
end
search:GetPropertyChangedSignal("Text"):Connect(function()
    local q = string.lower(search.Text)
    for n, b in pairs(tabs) do
        b.Visible = string.find(string.lower(n), q, 1, true) ~= nil
    end
end)

local function row(page, title, desc)
    local f = box(page, 0, 0, 422, 54, "Panel")
    outline(f)
    text(f, title, 12, 8, 250, 18, 12)
    text(f, desc, 12, 27, 260, 24, 10, "Muted")
    return f
end
local function toggle(page, title, desc, initial, callback, key)
    key = key or title
    local f = row(page, title, desc)
    local b = button(f, "", 366, 16, 44, 22, 1)
    b.BackgroundTransparency = 0; corner(b, 11)
    local knob = box(b, 3, 3, 16, 16, "Text", 8)
    local on = initial
    if config.toggles[key] ~= nil then on = config.toggles[key] == true end
    local function draw()
        b:SetAttribute("Bg", on and "Accent" or "Item"); paint(b)
        knob.Position = UDim2.fromOffset(on and 25 or 3, 3)
    end
    draw()
    b.MouseButton1Click:Connect(function()
        on = not on; draw()
        config.toggles[key] = on; save()
        if callback then callback(on) end
    end)
    if on and callback then callback(true) end
end
local function notify(msg)
    local t = button(main, msg, 370, 372, 240, 36, 11)
    t.BackgroundTransparency, t.ZIndex = 0, 20
    t:SetAttribute("Bg", "Item"); paint(t); corner(t)
    task.delay(2, function() t:Destroy() end)
end

local settings = addTab("Settings", "gear", 999)
text(settings, "Interface", 0, 0, 400, 24, 15)

local shine = create("UIStroke", {Thickness = 2, Color = Color3.new(1, 1, 1)}, main)
local gradient = create("UIGradient", {}, shine)
local spin = TweenService:Create(gradient, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360})

-- Lista lateral de temas
local panel = box(main, 628, 0, 180, 420, "Panel", 10)
outline(panel); panel.Visible = false
local find = search:Clone()
find.Position, find.Size, find.PlaceholderText, find.Text = UDim2.fromOffset(8, 8), UDim2.fromOffset(164, 30), "Search options...", ""
find.Parent = panel
local list = create("ScrollingFrame", {Position = UDim2.fromOffset(8, 44), Size = UDim2.fromOffset(164, 368), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, panel)
create("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, list)

local themeButton = button(row(settings, "Theme", "Changes the interface theme."), "Dark  ▼", 260, 12, 150, 30, 11)
outline(themeButton)
themeButton.MouseButton1Click:Connect(function() panel.Visible = not panel.Visible end)

local names = {"Dark", "AMOLED", "Crimson", "Cyberpunk", "Dracula", "Emerald", "Gold", "Ocean", "Sunset", "Snow", "Amethyst", "Orange", "Amber Glow", "Rainbow", "Galaxy", "Aurora", "Rose Gold", "Sapphire", "Neon", "Blood"}
local rgb = Color3.fromRGB
-- cores da borda dos temas com mais de uma cor
local borders = {
    Cyberpunk = {rgb(0, 200, 255), rgb(255, 65, 190)},
    Ocean = {rgb(30, 100, 220), rgb(0, 230, 230)},
    Sunset = {rgb(255, 140, 50), rgb(255, 80, 160)},
    ["Amber Glow"] = {rgb(255, 170, 0), rgb(255, 215, 90)},
    Rainbow = {rgb(255, 60, 60), rgb(255, 160, 40), rgb(255, 230, 60), rgb(60, 220, 100), rgb(50, 140, 255), rgb(180, 80, 255)},
    Galaxy = {rgb(140, 70, 220), rgb(50, 110, 255), rgb(5, 5, 15)},
    Aurora = {rgb(60, 230, 140), rgb(50, 150, 255), rgb(170, 90, 240)},
    ["Rose Gold"] = {rgb(245, 140, 170), rgb(235, 190, 100)},
    Sapphire = {rgb(30, 80, 220), rgb(60, 220, 255)},
    Neon = {rgb(60, 255, 130), rgb(255, 60, 200), rgb(40, 180, 255)},
}
local function setBorder(name)
    local colors = borders[name] or {Themes[name].Accent, Themes[name].Accent}
    local keys = {}
    for i, color in ipairs(colors) do
        keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color)
    end
    gradient.Color = ColorSequence.new(keys)
end
setBorder("Dark")
local options = {}
for i, name in ipairs(names) do
    local o = button(list, name, 0, 0, 158, 32, 11)
    o.LayoutOrder = i
    options[o] = name
    o.MouseButton1Click:Connect(function()
        config.theme = name; save()
        C = Themes[name]
        setBorder(name)
        for _, d in ipairs(main:GetDescendants()) do paint(d) end
        paint(main)
        themeButton.Text = name .. "  ▼"
        panel.Visible = false
    end)
end
C = Themes[config.theme]
setBorder(config.theme)
themeButton.Text = config.theme .. "  ▼"
for _, d in ipairs(main:GetDescendants()) do paint(d) end
paint(main)
find:GetPropertyChangedSignal("Text"):Connect(function()
    for o, n in pairs(options) do
        o.Visible = string.find(string.lower(n), string.lower(find.Text), 1, true) ~= nil
    end
end)

local function setTransparency()
    local v = (transparent and not perf) and 0.25 or 0
    main.BackgroundTransparency = v
    top.BackgroundTransparency, side.BackgroundTransparency, content.BackgroundTransparency = 1, 1, 1
end


local background = create("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.85, ScaleType = Enum.ScaleType.Crop, ZIndex = 0}, main)
corner(background, 12)

local blur
toggle(settings, "Animated Window", "Enables shine/stroke animation on theme.", false, function(on)
    animated = on
    if on and not perf then spin:Play() else spin:Pause() end
end)
toggle(settings, "Transparency", "Makes the interface transparent.", false, function(on) transparent = on; setTransparency() end)
toggle(settings, "Disable Background Images", "Hides theme background images.", false, function(on) background.Visible = not on end)
toggle(settings, "Acrylic", "Desfoca o jogo (gráficos 8+).", false, function(on)
    if on then
        blur = create("BlurEffect", {Size = 14, Enabled = not perf}, game:GetService("Lighting"))
    elseif blur then
        blur:Destroy(); blur = nil
    end
end)

-- Modo Desempenho: so afeta o seu aparelho e e reversivel
local Lighting = game:GetService("Lighting")
local saved, watchers = {}, {}
local function reduce(obj)
    if saved[obj] then return end
    local prop, value
    if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") or obj:IsA("PostEffect") then
        prop, value = "Enabled", false
    elseif obj:IsA("BasePart") then
        prop, value = "CastShadow", false
    end
    if prop then
        saved[obj] = {prop, obj[prop]}
        obj[prop] = value
    end
end
local function setPerformance(on)
    perf = on
    shine.Enabled = not on
    background.ImageTransparency = on and 1 or 0.85
    setTransparency()
    if on then
        spin:Pause()
        saved[Lighting] = {"GlobalShadows", Lighting.GlobalShadows}
        Lighting.GlobalShadows = false
        for _, root in ipairs({workspace, Lighting, workspace.CurrentCamera}) do
            table.insert(watchers, root.DescendantAdded:Connect(reduce))
            for _, obj in ipairs(root:GetDescendants()) do reduce(obj) end
        end
    else
        for _, c in ipairs(watchers) do c:Disconnect() end
        for obj, data in pairs(saved) do obj[data[1]] = data[2] end
        saved, watchers = {}, {}
        if animated then spin:Play() end
    end
end
toggle(settings, "Modo Desempenho", "Reduz sombras, partículas e efeitos.", false, setPerformance)
gui.Destroying:Connect(function() if perf then setPerformance(false) end end)

local floatButton = create("ImageButton", {Position = UDim2.fromOffset(20, 80), Size = UDim2.fromOffset(52, 52), Image = LOGO, Visible = false, BorderSizePixel = 0}, gui)
floatButton:SetAttribute("Bg", "Panel"); paint(floatButton); corner(floatButton, 12)
local keepFloat = false
toggle(settings, "Floating Button", "Mostra um botão que abre e fecha a janela.", false, function(on)
    keepFloat = on; floatButton.Visible = on
end)
local floatInput, floatStart, floatPos
local floatMoved = false
floatButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        floatInput, floatStart, floatPos, floatMoved = input, input.Position, floatButton.Position, false
    end
end)
local floatMove = UserInputService.InputChanged:Connect(function(input)
    if not floatInput then return end
    local mouse = floatInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
    if mouse or input == floatInput then
        local d = input.Position - floatStart
        if d.Magnitude > 8 then floatMoved = true end
        if floatMoved then
            local screen = gui.AbsoluteSize
            floatButton.Position = UDim2.fromOffset(
                math.clamp(floatPos.X.Offset + d.X, 0, screen.X - 52),
                math.clamp(floatPos.Y.Offset + d.Y, 0, screen.Y - 52))
        end
    end
end)
local floatEnd = UserInputService.InputEnded:Connect(function(input)
    if floatInput and input.UserInputType == floatInput.UserInputType then floatInput = nil end
end)
gui.Destroying:Connect(function() floatMove:Disconnect(); floatEnd:Disconnect() end)
floatButton.Activated:Connect(function()
    if floatMoved then floatMoved = false; return end
    main.Visible = not main.Visible
    floatButton.Visible = keepFloat or not main.Visible
end)

setTransparency()
selectTab("Settings")

-- Testa se da para gravar e ler um arquivo
local canSave = pcall(function()
    writefile("TemasUI_teste.txt", "ok")
    assert(readfile("TemasUI_teste.txt") == "ok")
end)
notify(canSave and "Salvamento em arquivo: OK" or "Este executor não salva arquivos")

task.spawn(function()
    local ok, img = pcall(function()
        return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
    if ok then avatar.Image = img end
    background.Image = LOGO
end)

-- Arrastar
local dragging, dragStart, startPos
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPos = true, input.Position, main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
local moveConnection = UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local d = input.Position - dragStart
        main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)

minimize.MouseButton1Click:Connect(function()
    panel.Visible = false
    main.Visible = false
    floatButton.Visible = true
end)
local base = scale.Scale
local big = false
maximize.MouseButton1Click:Connect(function()
    big = not big
    scale.Scale = big and math.min(view.X / 820, view.Y / 430) or base
end)
local small = false
mobile.MouseButton1Click:Connect(function()
    small = not small
    scale.Scale = small and base * 0.8 or base
end)
close.MouseButton1Click:Connect(function() gui:Destroy() end)
gui.Destroying:Connect(function()
    moveConnection:Disconnect()
    if blur then blur:Destroy() end
end)

-- API da biblioteca
local Window = {}
local count = 0
function Window:AddTab(name, kind)
    assert(not tabs[name], "Temas: ja existe uma aba chamada " .. name)
    count = count + 1
    local page = addTab(name, kind or "grid", count)
    if count == 1 then selectTab(name) end
    local Tab = {}
    function Tab:AddToggle(info)
        toggle(page, info.Title, info.Description or "", info.Default or false, info.Callback, name .. "/" .. info.Title)
    end
    function Tab:AddButton(info)
        local b = button(row(page, info.Title, info.Description or ""), info.Text or "OK", 326, 13, 84, 28, 11)
        b.BackgroundTransparency = 0
        b:SetAttribute("Bg", "Item"); paint(b); corner(b)
        b.MouseButton1Click:Connect(function()
            if info.Callback then info.Callback() end
        end)
    end
    function Tab:AddLabel(title, description)
        row(page, title, description or "")
    end
    return Tab
end
function Window:Notify(message) notify(message) end
function Window:Destroy() gui:Destroy() end
return Window
end

return Library
