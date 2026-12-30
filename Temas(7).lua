-- Temas.lua
-- Camada reutilizavel de configuracao para projetos que usam Fluent.
-- O projeto principal fornece a instancia Fluent ja carregada.

local Temas = {}
Temas.__index = Temas

local DEFAULTS = {
    Name = "Meu Projeto",
    Subtitle = "Interface",
    AutoGameIcon = true,
    Theme = "Dark",
    Acrylic = false,
    MinimizeKey = Enum.KeyCode.LeftControl,
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
}

local EXTRA_THEMES = {
    -- Temas personalizados
    "Gold — Dourado",
    "Yellow — Amarelo",
    "Orange — Laranja",
    "Amber Glow — Âmbar brilhante",
    "Blue — Azul",
    "Cyan — Ciano",
    "Purple — Roxo",
    "Pink — Rosa",
    "Green — Verde",
    "Emerald — Esmeralda",
    "White — Branco",
    "Silver — Prata",
    "Black — Preto",
    "AMOLED — Preto profundo",
    "Rainbow — Arco-íris",
    "Sunset — Pôr do sol",
    "Galaxy — Galáxia",
    "Aurora — Aurora",
    "Rose Gold — Ouro rosé",
    "Amethyst — Ametista",
    "Sapphire — Safira",
    "Neon — Neon",
    "Blood — Vermelho escuro",

    -- Temas nativos conhecidos do Fluent
    "Dark",
    "Darker",
    "Light",
    "Aqua",
    "Amethyst",
    "Rose",
}

local function copyConfig(source)
    local result = {}
    for key, value in pairs(DEFAULTS) do
        result[key] = value
    end
    if type(source) == "table" then
        for key, value in pairs(source) do
            result[key] = value
        end
    end
    return result
end

local function getGameIcon()
    local MarketplaceService = game:GetService("MarketplaceService")

    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId)
    end)

    if ok and type(info) == "table" then
        local imageId = info.IconImageAssetId
        if imageId and tonumber(imageId) and tonumber(imageId) > 0 then
            return "rbxassetid://" .. tostring(imageId)
        end
    end

    return nil
end

function Temas.new(Fluent, config)
    assert(type(Fluent) == "table", "Temas: informe a biblioteca Fluent carregada.")

    local self = setmetatable({}, Temas)
    self.Fluent = Fluent
    self.Config = copyConfig(config)
    self.Window = nil
    self.Tabs = {}

    return self
end

function Temas:CreateWindow()
    assert(not self.Window, "Temas: a janela ja foi criada.")

    local cfg = self.Config
    local windowConfig = {
        Title = cfg.Name,
        SubTitle = cfg.Subtitle,
        TabWidth = cfg.TabWidth,
        Size = cfg.Size,
        Acrylic = cfg.Acrylic,
        Theme = cfg.Theme,
        MinimizeKey = cfg.MinimizeKey,
    }

    -- Algumas versoes/variantes do Fluent aceitam Icon no cabecalho.
    -- A imagem e aplicada somente quando a API disponibiliza o asset do jogo.
    if cfg.AutoGameIcon then
        local icon = getGameIcon()
        if icon then
            windowConfig.Icon = icon
        end
    elseif cfg.Icon then
        windowConfig.Icon = cfg.Icon
    end

    self.Window = self.Fluent:CreateWindow(windowConfig)
    return self.Window
end

function Temas:AddTab(name, icon)
    assert(self.Window, "Temas: chame CreateWindow() antes de AddTab().")
    assert(type(name) == "string" and name ~= "", "Temas: nome da aba invalido.")

    local tabConfig = { Title = name }
    if icon and icon ~= "" then
        tabConfig.Icon = icon
    end

    local tab = self.Window:AddTab(tabConfig)
    self.Tabs[name] = tab
    return tab
end

function Temas:SetTheme(name)
    assert(type(name) == "string", "Temas: nome do tema invalido.")

    local available = self.Fluent.Themes
    if type(available) ~= "table" or not table.find(available, name) then
        return false, "Tema nao registrado na biblioteca Fluent: " .. name
    end

    self.Fluent:SetTheme(name)
    self.Config.Theme = name
    return true
end

function Temas:GetAvailableThemes()
    local result = {}
    local available = self.Fluent.Themes

    if type(available) == "table" then
        for _, name in ipairs(available) do
            if type(name) == "string" then
                table.insert(result, name)
            end
        end
    end

    return result, EXTRA_THEMES
end

function Temas:GetWindow()
    return self.Window
end

function Temas:GetConfig()
    return self.Config
end

return Temas
