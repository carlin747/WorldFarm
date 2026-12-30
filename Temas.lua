-- Temas.lua | Demonstracao independente
-- Execute para abrir a demonstracao. Nao depende do Fluent.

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
if old then old:Destroy() end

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

local gui = Instance.new("ScreenGui")
gui.Name = "TemasDemo"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function corner(parent, radius)
    create("UICorner", {CornerRadius=UDim.new(0,radius or 9)}, parent)
end
local function stroke(parent, color, transparency)
    create("UIStroke", {Color=color, Transparency=transparency or 0.5, Thickness=1}, parent)
end

local themeName = "Dark"
local C = Themes[themeName]
local main = create("Frame", {Name="Main", Size=UDim2.fromOffset(620,410), Position=UDim2.new(0.5,-310,0.5,-205), BackgroundColor3=C.BG, BorderSizePixel=0}, gui)
corner(main,13); stroke(main,C.Accent,0.55)

local top = create("Frame", {Size=UDim2.new(1,0,0,58), BackgroundColor3=C.Panel, BorderSizePixel=0}, main)
corner(top,13)
local topCover = create("Frame", {Position=UDim2.new(0,0,1,-13), Size=UDim2.new(1,0,0,13), BackgroundColor3=C.Panel, BorderSizePixel=0}, top)
local gameIcon = create("ImageLabel", {Size=UDim2.fromOffset(34,34), Position=UDim2.new(0.5,-17,0,7), BackgroundColor3=C.Item, BorderSizePixel=0, Image="", ScaleType=Enum.ScaleType.Crop}, top)
corner(gameIcon,9)
local gameTitle = create("TextLabel", {Size=UDim2.new(0,220,0,20), Position=UDim2.new(0.5,-110,0,40), BackgroundTransparency=1, Text="TEMAS UI DEMO", TextColor3=C.Text, Font=Enum.Font.GothamBold, TextSize=11}, top)
local close = create("TextButton", {Size=UDim2.fromOffset(30,30), Position=UDim2.new(1,-40,0,14), BackgroundColor3=C.Item, Text="×", TextColor3=C.Text, Font=Enum.Font.GothamBold, TextSize=20, AutoButtonColor=false}, top)
corner(close,8)
local minimize = create("TextButton", {Size=UDim2.fromOffset(30,30), Position=UDim2.new(1,-78,0,14), BackgroundColor3=C.Item, Text="−", TextColor3=C.Text, Font=Enum.Font.GothamBold, TextSize=20, AutoButtonColor=false}, top)
corner(minimize,8)

local sidebar = create("Frame", {Position=UDim2.fromOffset(12,70), Size=UDim2.fromOffset(150,326), BackgroundColor3=C.Panel, BorderSizePixel=0}, main)
corner(sidebar,10)
local sideTitle = create("TextLabel", {Position=UDim2.fromOffset(14,12), Size=UDim2.new(1,-28,0,20), BackgroundTransparency=1, Text="MENU PRINCIPAL", TextXAlignment=Enum.TextXAlignment.Left, TextColor3=C.Muted, Font=Enum.Font.GothamBold, TextSize=10}, sidebar)
local tabButtons = {}
local pages = {}
local currentTab
local content = create("Frame", {Position=UDim2.fromOffset(174,70), Size=UDim2.new(1,-186,1,-82), BackgroundColor3=C.Panel, BorderSizePixel=0}, main)
corner(content,10)

local function notify(message)
    local toast = create("TextLabel", {AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-14,1,-14), Size=UDim2.fromOffset(235,38), BackgroundColor3=C.Item, Text=message, TextColor3=C.Text, Font=Enum.Font.GothamMedium, TextSize=12, ZIndex=20}, main)
    corner(toast,8); stroke(toast,C.Accent,0.35)
    task.delay(2.2,function() if toast.Parent then toast:Destroy() end end)
end

local function applyTheme(name)
    if not Themes[name] then return end
    themeName=name; C=Themes[name]
    main.BackgroundColor3=C.BG
    top.BackgroundColor3=C.Panel; topCover.BackgroundColor3=C.Panel
    sidebar.BackgroundColor3=C.Panel; content.BackgroundColor3=C.Panel
    gameIcon.BackgroundColor3=C.Item; close.BackgroundColor3=C.Item; minimize.BackgroundColor3=C.Item
    gameTitle.TextColor3=C.Text; sideTitle.TextColor3=C.Muted
    for _,b in pairs(tabButtons) do
        b.BackgroundColor3 = b:GetAttribute("Selected") and C.Accent or C.Item
        b.TextColor3=C.Text
    end
    for _,page in pairs(pages) do
        for _,obj in ipairs(page:GetDescendants()) do
            if obj:GetAttribute("ThemeText") then obj.TextColor3=C.Text end
            if obj:GetAttribute("ThemeMuted") then obj.TextColor3=C.Muted end
            if obj:GetAttribute("ThemeItem") then obj.BackgroundColor3=C.Item end
            if obj:GetAttribute("ThemeAccent") then obj.BackgroundColor3=C.Accent end
        end
    end
    if themeButton and themeButton.Parent then themeButton.Text="Tema atual: "..name.."  ▾" end
end

local function selectTab(name)
    currentTab=name
    for tab,b in pairs(tabButtons) do
        local selected=tab==name
        b:SetAttribute("Selected",selected)
        b.BackgroundColor3=selected and C.Accent or C.Item
    end
    for tab,page in pairs(pages) do page.Visible=tab==name end
end

local function addTab(name,icon,y)
    local b=create("TextButton",{Position=UDim2.fromOffset(9,y),Size=UDim2.new(1,-18,0,38),BackgroundColor3=C.Item,Text="  "..icon.."   "..name,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=C.Text,Font=Enum.Font.GothamMedium,TextSize=12,AutoButtonColor=false},sidebar)
    corner(b,8); tabButtons[name]=b
    local page=create("ScrollingFrame",{Size=UDim2.new(1,-20,1,-20),Position=UDim2.fromOffset(10,10),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=C.Accent,CanvasSize=UDim2.new()},content)
    local layout=create("UIListLayout",{Padding=UDim.new(0,9),SortOrder=Enum.SortOrder.LayoutOrder},page)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() page.CanvasSize=UDim2.fromOffset(0,layout.AbsoluteContentSize.Y+8) end)
    pages[name]=page
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    return page
end

local function section(page,text)
    local label=create("TextLabel",{Size=UDim2.new(1,-4,0,25),BackgroundTransparency=1,Text=text,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=C.Muted,Font=Enum.Font.GothamBold,TextSize=11},page)
    label:SetAttribute("ThemeMuted",true)
end
local function row(page,title,desc)
    local box=create("Frame",{Size=UDim2.new(1,-4,0,desc and 58 or 46),BackgroundColor3=C.Item,BorderSizePixel=0},page)
    corner(box,8); box:SetAttribute("ThemeItem",true)
    local label=create("TextLabel",{Position=UDim2.fromOffset(12,desc and 8 or 0),Size=UDim2.new(1,-24,0,desc and 20 or 46),BackgroundTransparency=1,Text=title,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=desc and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,TextColor3=C.Text,Font=Enum.Font.GothamMedium,TextSize=12},box)
    label:SetAttribute("ThemeText",true)
    if desc then local sub=create("TextLabel",{Position=UDim2.fromOffset(12,29),Size=UDim2.new(1,-24,0,18),BackgroundTransparency=1,Text=desc,TextXAlignment=Enum.TextXAlignment.Left,TextColor3=C.Muted,Font=Enum.Font.Gotham,TextSize=10},box); sub:SetAttribute("ThemeMuted",true) end
    return box
end

local home=addTab("Início","⌂",42)
section(home,"BEM-VINDO")
row(home,"Temas UI","Demonstração independente da biblioteca")
row(home,"Interface responsiva","Janela arrastável com navegação por abas")
local demoButton=row(home,"Botão de demonstração","Clique para testar uma notificação")
local action=create("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(88,28),BackgroundColor3=C.Accent,Text="Testar",TextColor3=C.Text,Font=Enum.Font.GothamBold,TextSize=11,AutoButtonColor=false},demoButton); corner(action,7); action:SetAttribute("ThemeAccent",true)
action.MouseButton1Click:Connect(function() notify("Tudo funcionando na demonstração!") end)

local settings=addTab("Temas","◈",86)
section(settings,"APARÊNCIA")
local themeNames={"Dark","AMOLED","Crimson","Cyberpunk","Dracula","Emerald","Gold","Ocean","Sunset","Snow","Amethyst","Orange","Amber Glow","Rainbow","Galaxy","Aurora","Rose Gold","Sapphire","Neon","Blood"}
local themeIndex=1
local themeRow=row(settings,"Tema atual: Dark","Toque no botão para alternar entre 20 paletas")
themeButton=create("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(125,29),BackgroundColor3=C.Accent,Text="Tema atual: Dark  ▾",TextColor3=C.Text,Font=Enum.Font.GothamBold,TextSize=10,AutoButtonColor=false},themeRow); corner(themeButton,7); themeButton:SetAttribute("ThemeAccent",true)
themeButton.MouseButton1Click:Connect(function()
    themeIndex=themeIndex%#themeNames+1
    applyTheme(themeNames[themeIndex])
    notify("Tema aplicado: "..themeNames[themeIndex])
end)
local toggleRow=row(settings,"Efeito visual","Exemplo de toggle interativo")
local enabled=false
local toggle=create("TextButton",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(48,25),BackgroundColor3=C.Item,Text="OFF",TextColor3=C.Text,Font=Enum.Font.GothamBold,TextSize=10,AutoButtonColor=false},toggleRow); corner(toggle,12); toggle:SetAttribute("ThemeItem",true)
toggle.MouseButton1Click:Connect(function() enabled=not enabled; toggle.Text=enabled and "ON" or "OFF"; toggle.BackgroundColor3=enabled and C.Accent or C.Item end)

local components=addTab("Componentes","▦",130)
section(components,"ELEMENTOS DA INTERFACE")
row(components,"Botões","Ações com retorno visual")
row(components,"Toggle","Alternância ligada/desligada")
row(components,"Seletor de temas","20 paletas de cores de demonstração")
row(components,"Notificações","Avisos temporários no canto da janela")

selectTab("Início")

-- Ícone do jogo no cabeçalho, quando a API retornar o asset.
task.spawn(function()
    local ok,info=pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
    if ok and info and tonumber(info.IconImageAssetId) and info.IconImageAssetId>0 then
        gameIcon.Image="rbxassetid://"..tostring(info.IconImageAssetId)
    end
end)

-- Arrastar janela pelo cabeçalho.
local dragging,dragStart,startPos=false,nil,nil
top.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        dragging=true; dragStart=input.Position; startPos=main.Position
        input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging=false end end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
        local delta=input.Position-dragStart
        main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
    end
end)

local minimized=false
minimize.MouseButton1Click:Connect(function()
    minimized=not minimized
    sidebar.Visible=not minimized; content.Visible=not minimized
    main:TweenSize(minimized and UDim2.fromOffset(620,58) or UDim2.fromOffset(620,410),Enum.EasingDirection.Out,Enum.EasingStyle.Quad,0.18,true)
end)
close.MouseButton1Click:Connect(function() gui:Destroy() end)

print("Temas.lua: demonstracao aberta com sucesso.")
