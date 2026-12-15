--[[
    Skill-creator-lua - Plantilla "Hub con interfaz" para Delta (movil y PC)

    Un solo archivo, sin dependencias externas.
    COMO USARLA
      1) Cambia CONFIG (nombre, letra del cuadrado, tema).
      2) Escribe tu logica en la seccion 4 (FUNCIONES).
      3) Crea tus pestanas y controles en la seccion 5 (PESTANAS).
      4) Pega todo en Delta y ejecuta.

    CONTROLES DISPONIBLES (seccion 5)
      addTab(nombre)                         -> pestana en la barra lateral
      addSection(tab, "TITULO")              -> encabezado de grupo
      addLabel(tab, "texto")                 -> texto; devuelve objeto con :SetText(t)
      addToggle(tab, {Text, Default, Key, Callback})
      addSlider(tab, {Text, Min, Max, Default, Step, Key, Callback})
      addButton(tab, {Text, Callback})
      addSelector(tab, {Text, Options, Default, Key, Callback})
      notify("mensaje", segundos)

    Fuentes consultadas al crear la plantilla: documentacion de Roblox (Luau, UI, TweenService).
]]

-- ==================== 0. ANTI DOBLE EJECUCION ====================
local function getEnv()
    local ok, env = pcall(function()
        return getgenv()
    end)
    if ok and type(env) == "table" then
        return env
    end
    return _G
end

local ENV = getEnv()
if type(ENV.SCL_HUB) == "table" and type(ENV.SCL_HUB.Destroy) == "function" then
    pcall(ENV.SCL_HUB.Destroy)
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

-- ==================== 1. CONFIGURACION (edita aqui) ====================
local CONFIG = {
    Name = "Mi Hub",                       -- titulo de la ventana
    Icon = "M",                            -- letra del cuadrado cuando esta minimizado
    Theme = "Medianoche",                  -- Medianoche | Aurora | Atardecer | Mono
    ToggleKey = Enum.KeyCode.RightShift,   -- abrir/cerrar en PC
    Notifications = true,
}

-- ==================== 2. SERVICIOS Y UTILIDADES ====================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

-- Maid: guarda conexiones y objetos para limpiarlos todos al cerrar el hub
local Maid = { _items = {} }

function Maid:Give(item)
    table.insert(self._items, item)
    return item
end

function Maid:Clean()
    for _, item in ipairs(self._items) do
        local kind = typeof(item)
        if kind == "RBXScriptConnection" then
            pcall(function()
                item:Disconnect()
            end)
        elseif kind == "Instance" then
            pcall(function()
                item:Destroy()
            end)
        elseif kind == "function" then
            pcall(item)
        end
    end
    self._items = {}
end

-- Compat: nunca asumas que una funcion del ejecutor existe; se detecta una sola vez aqui
local function attempt(fn)
    local ok, value = pcall(fn)
    if ok then
        return value
    end
    return nil
end

local Compat = {
    gethui = attempt(function() return gethui end),
    writefile = attempt(function() return writefile end),
    readfile = attempt(function() return readfile end),
    isfile = attempt(function() return isfile end),
    setclipboard = attempt(function() return setclipboard end),
    identify = attempt(function() return identifyexecutor end),
}

function Compat.executorName()
    if type(Compat.identify) ~= "function" then
        return "desconocido"
    end
    local ok, name, version = pcall(Compat.identify)
    if ok and name then
        return tostring(name) .. (version and (" " .. tostring(version)) or "")
    end
    return "desconocido"
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then
        return
    end
    local ok, err = pcall(fn, ...)
    if not ok then
        warn("[" .. CONFIG.Name .. "] Error: " .. tostring(err))
    end
end

-- Ajustes guardados (solo si el ejecutor tiene writefile/readfile)
local SAVE_FILE = "SCL_" .. (CONFIG.Name:gsub("[^%w_]", "")) .. ".json"
local Settings = {}

local function saveSettings()
    if type(Compat.writefile) ~= "function" then
        return
    end
    pcall(function()
        Compat.writefile(SAVE_FILE, HttpService:JSONEncode(Settings))
    end)
end

local function loadSettings()
    if type(Compat.readfile) ~= "function" or type(Compat.isfile) ~= "function" then
        return
    end
    local ok, data = pcall(function()
        if Compat.isfile(SAVE_FILE) then
            return HttpService:JSONDecode(Compat.readfile(SAVE_FILE))
        end
        return nil
    end)
    if ok and type(data) == "table" then
        Settings = data
    end
end

local saveQueued = false
local function scheduleSave()
    if saveQueued then
        return
    end
    saveQueued = true
    task.delay(1, function()
        saveQueued = false
        saveSettings()
    end)
end

local function setting(key, default)
    if Settings[key] == nil then
        return default
    end
    return Settings[key]
end

loadSettings()

-- Temas: para crear uno nuevo copia una entrada y cambia los colores
local THEMES = {
    Medianoche = {
        Window = Color3.fromRGB(15, 17, 26), Panel = Color3.fromRGB(22, 25, 38), Item = Color3.fromRGB(31, 35, 53),
        Accent = Color3.fromRGB(99, 102, 241), OnAccent = Color3.fromRGB(255, 255, 255),
        Text = Color3.fromRGB(236, 239, 250), SubText = Color3.fromRGB(148, 156, 184),
    },
    Aurora = {
        Window = Color3.fromRGB(10, 24, 26), Panel = Color3.fromRGB(14, 34, 37), Item = Color3.fromRGB(20, 48, 52),
        Accent = Color3.fromRGB(45, 212, 191), OnAccent = Color3.fromRGB(10, 24, 26),
        Text = Color3.fromRGB(230, 252, 248), SubText = Color3.fromRGB(130, 180, 175),
    },
    Atardecer = {
        Window = Color3.fromRGB(28, 16, 24), Panel = Color3.fromRGB(40, 22, 34), Item = Color3.fromRGB(56, 30, 46),
        Accent = Color3.fromRGB(251, 113, 133), OnAccent = Color3.fromRGB(28, 16, 24),
        Text = Color3.fromRGB(255, 238, 242), SubText = Color3.fromRGB(200, 150, 165),
    },
    Mono = {
        Window = Color3.fromRGB(18, 18, 18), Panel = Color3.fromRGB(26, 26, 26), Item = Color3.fromRGB(38, 38, 38),
        Accent = Color3.fromRGB(235, 235, 235), OnAccent = Color3.fromRGB(20, 20, 20),
        Text = Color3.fromRGB(245, 245, 245), SubText = Color3.fromRGB(150, 150, 150),
    },
}
local THEME_ORDER = { "Medianoche", "Aurora", "Atardecer", "Mono" }

local Theme = THEMES[setting("Theme", CONFIG.Theme)] or THEMES.Medianoche
local themedFns = {}

-- bind: ejecuta fn ahora y cada vez que cambie el tema
local function bind(fn)
    fn()
    table.insert(themedFns, fn)
end

local function setTheme(name)
    if not THEMES[name] then
        return
    end
    Theme = THEMES[name]
    Settings.Theme = name
    for _, fn in ipairs(themedFns) do
        pcall(fn)
    end
    scheduleSave()
end

-- new: crea una instancia con propiedades; Parent se asigna al final
local function new(class, props)
    local inst = Instance.new(class)
    local parent = nil
    for key, value in pairs(props or {}) do
        if key == "Parent" then
            parent = value
        else
            inst[key] = value
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function tween(obj, seconds, props, style)
    local ok, tw = pcall(function()
        local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local created = TweenService:Create(obj, info, props)
        created:Play()
        return created
    end)
    if ok then
        return tw
    end
    return nil
end

local function getGuiParent()
    if type(Compat.gethui) == "function" then
        local ok, ui = pcall(Compat.gethui)
        if ok and typeof(ui) == "Instance" then
            return ui
        end
    end
    local okCore, core = pcall(function()
        return game:GetService("CoreGui")
    end)
    if okCore and core then
        local probe = Instance.new("ScreenGui")
        local canParent = pcall(function()
            probe.Parent = core
        end)
        probe:Destroy()
        if canParent then
            return core
        end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

-- ==================== 3. INTERFAZ ====================
local Hub = {}
local isOpen = false

-- Registro TEMPRANO: si algo falla mas abajo, una re-ejecucion aun puede limpiar lo ya creado.
-- Hub.Destroy se redefine completo en la seccion 4.
function Hub.Destroy()
    Maid:Clean()
end
ENV.SCL_HUB = Hub

local function computeBaseScale()
    local camera = workspace.CurrentCamera
    local size = camera and camera.ViewportSize or Vector2.new(1280, 720)
    return math.clamp(math.min(size.X / 640, size.Y / 380), 0.55, 1.15)
end
local baseScale = computeBaseScale()

local Gui = new("ScreenGui", {
    Name = "SCL_Hub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
})
Gui.Parent = getGuiParent()
Maid:Give(Gui)

-- Ventana (CanvasGroup permite desvanecer todo el contenido a la vez)
local Window = new("CanvasGroup", {
    Name = "Window",
    Parent = Gui,
    Active = true,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(520, 300),
    BorderSizePixel = 0,
    GroupTransparency = 1,
    Visible = false,
})
local WinScale = new("UIScale", { Parent = Window, Scale = baseScale * 0.85 })
new("UICorner", { Parent = Window, CornerRadius = UDim.new(0, 14) })
-- El trazo va dentro de un Frame hijo: un UIStroke colgado DIRECTAMENTE de un CanvasGroup
-- no se desvanece con GroupTransparency (DevForum: "GroupTransparency does not affect UIStrokes
-- that are parented to it"). Con el Frame intermedio si se desvanece junto con la ventana.
local WinBorder = new("Frame", {
    Name = "Border",
    Parent = Window,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Size = UDim2.fromScale(1, 1),
    ZIndex = 20,
})
new("UICorner", { Parent = WinBorder, CornerRadius = UDim.new(0, 14) })
local WinStroke = new("UIStroke", { Parent = WinBorder, Thickness = 2, Transparency = 0.35 })
-- Inner: el trazo queda dentro del borde (si fuera centrado, el CanvasGroup recortaria la mitad).
-- Va en pcall por si alguna version del cliente no tuviera la propiedad.
pcall(function()
    WinStroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
end)
bind(function()
    Window.BackgroundColor3 = Theme.Window
    WinStroke.Color = Theme.Accent
end)

local function newLabel(parent, text, extra)
    local props = {
        Parent = parent,
        BackgroundTransparency = 1,
        Text = text,
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
    }
    local colorKey = "Text"
    for key, value in pairs(extra or {}) do
        if key == "ColorKey" then
            colorKey = value
        else
            props[key] = value
        end
    end
    local label = new("TextLabel", props)
    bind(function()
        label.TextColor3 = Theme[colorKey]
    end)
    return label
end

-- Barra superior
local TopBar = new("Frame", {
    Parent = Window,
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, 42),
})
bind(function()
    TopBar.BackgroundColor3 = Theme.Panel
end)
newLabel(TopBar, CONFIG.Name, {
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    Position = UDim2.fromOffset(16, 0),
    Size = UDim2.new(1, -110, 1, 0),
})

local function headerButton(text, xOffset)
    local button = new("TextButton", {
        Parent = TopBar,
        Text = text,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, xOffset, 0.5, 0),
        Size = UDim2.fromOffset(34, 30),
        Font = Enum.Font.GothamBold,
        TextSize = 18,
    })
    new("UICorner", { Parent = button, CornerRadius = UDim.new(0, 8) })
    bind(function()
        button.BackgroundColor3 = Theme.Item
        button.TextColor3 = Theme.Text
    end)
    return button
end
local MinBtn = headerButton("-", -52)
local CloseBtn = headerButton("x", -10)

-- Cuerpo: barra lateral + paginas
local Body = new("Frame", {
    Parent = Window,
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(0, 42),
    Size = UDim2.new(1, 0, 1, -42),
})
local Sidebar = new("ScrollingFrame", {
    Parent = Body,
    BorderSizePixel = 0,
    Size = UDim2.new(0, 132, 1, 0),
    ScrollBarThickness = 0,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
})
new("UIListLayout", { Parent = Sidebar, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
new("UIPadding", {
    Parent = Sidebar,
    PaddingTop = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 10),
    PaddingRight = UDim.new(0, 10),
})
bind(function()
    Sidebar.BackgroundColor3 = Theme.Panel
end)

local Pages = new("Frame", {
    Parent = Body,
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(132, 0),
    Size = UDim2.new(1, -132, 1, 0),
})

-- Pestanas
local Tabs = {}
local ActiveTab = nil

local function selectTab(tab)
    if ActiveTab == tab then
        return
    end
    ActiveTab = tab
    for _, other in ipairs(Tabs) do
        other.Page.Visible = (other == tab)
        other.refresh()
    end
end

local function addTab(name)
    local tab = { order = 0 }
    local button = new("TextButton", {
        Parent = Sidebar,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 38),
        Text = name,
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        LayoutOrder = #Tabs + 1,
    })
    new("UICorner", { Parent = button, CornerRadius = UDim.new(0, 8) })

    local page = new("ScrollingFrame", {
        Parent = Pages,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        Size = UDim2.fromScale(1, 1),
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    })
    new("UIListLayout", { Parent = page, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
    new("UIPadding", {
        Parent = page,
        PaddingTop = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 14),
    })

    tab.Page = page
    tab.refresh = function()
        local active = (ActiveTab == tab)
        button.BackgroundColor3 = active and Theme.Accent or Theme.Item
        button.TextColor3 = active and Theme.OnAccent or Theme.SubText
        page.ScrollBarImageColor3 = Theme.Accent
    end
    bind(tab.refresh)
    Maid:Give(button.Activated:Connect(function()
        selectTab(tab)
    end))

    table.insert(Tabs, tab)
    if not ActiveTab then
        selectTab(tab)
    end
    return tab
end

-- Componentes
local function nextOrder(tab)
    tab.order = tab.order + 1
    return tab.order
end

local function makeCard(tab, height)
    local card = new("Frame", {
        Parent = tab.Page,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height),
        LayoutOrder = nextOrder(tab),
    })
    new("UICorner", { Parent = card, CornerRadius = UDim.new(0, 10) })
    bind(function()
        card.BackgroundColor3 = Theme.Item
    end)
    return card
end

local function addSection(tab, text)
    return newLabel(tab.Page, string.upper(text), {
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        ColorKey = "Accent",
        Size = UDim2.new(1, 0, 0, 20),
        LayoutOrder = nextOrder(tab),
    })
end

local function addLabel(tab, text)
    local label = newLabel(tab.Page, text, {
        ColorKey = "SubText",
        TextWrapped = true,
        Size = UDim2.new(1, 0, 0, 22),
        LayoutOrder = nextOrder(tab),
    })
    local api = {}
    function api:SetText(newText)
        label.Text = newText
    end
    return api
end

local function addToggle(tab, opts)
    local state = opts.Default and true or false
    if opts.Key then
        state = setting(opts.Key, state) and true or false
    end

    local card = makeCard(tab, 44)
    newLabel(card, opts.Text, {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -80, 1, 0),
    })
    local track = new("Frame", {
        Parent = card,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -14, 0.5, 0),
        Size = UDim2.fromOffset(46, 24),
    })
    new("UICorner", { Parent = track, CornerRadius = UDim.new(1, 0) })
    local knob = new("Frame", {
        Parent = track,
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.new(1, 1, 1),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.fromOffset(18, 18),
    })
    new("UICorner", { Parent = knob, CornerRadius = UDim.new(1, 0) })
    local hit = new("TextButton", {
        Parent = card,
        BackgroundTransparency = 1,
        Text = "",
        Size = UDim2.fromScale(1, 1),
    })

    local function render(animated)
        local pos = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        local color = state and Theme.Accent or Theme.Panel
        if animated then
            tween(knob, 0.15, { Position = pos })
            tween(track, 0.15, { BackgroundColor3 = color })
        else
            knob.Position = pos
            track.BackgroundColor3 = color
        end
    end
    bind(function()
        render(false)
    end)

    local api = {}
    function api:Set(value)
        state = value and true or false
        render(true)
        if opts.Key then
            Settings[opts.Key] = state
            scheduleSave()
        end
        safeCall(opts.Callback, state)
    end
    function api:Get()
        return state
    end
    Maid:Give(hit.Activated:Connect(function()
        api:Set(not state)
    end))

    -- Siempre se llama al Callback (tambien con false): asi un valor guardado como "apagado"
    -- (ej. Notificaciones) se aplica al volver a ejecutar el script.
    safeCall(opts.Callback, state)
    return api
end

local function addSlider(tab, opts)
    local step = opts.Step or 1
    local value = opts.Default
    if opts.Key then
        value = setting(opts.Key, value)
    end
    -- Si el archivo de ajustes trae un tipo incorrecto (ej. true en vez de un numero), usa el valor por defecto
    value = math.clamp(tonumber(value) or opts.Default, opts.Min, opts.Max)

    local card = makeCard(tab, 60)
    newLabel(card, opts.Text, {
        Position = UDim2.fromOffset(14, 6),
        Size = UDim2.new(1, -100, 0, 22),
    })
    local valueLabel = newLabel(card, tostring(value), {
        Font = Enum.Font.GothamBold,
        ColorKey = "Accent",
        TextXAlignment = Enum.TextXAlignment.Right,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -14, 0, 6),
        Size = UDim2.fromOffset(80, 22),
    })
    local bar = new("Frame", {
        Parent = card,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 14, 0, 40),
        Size = UDim2.new(1, -28, 0, 8),
    })
    new("UICorner", { Parent = bar, CornerRadius = UDim.new(1, 0) })
    local fill = new("Frame", { Parent = bar, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1) })
    new("UICorner", { Parent = fill, CornerRadius = UDim.new(1, 0) })
    local knob = new("Frame", {
        Parent = bar,
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.new(1, 1, 1),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(16, 16),
    })
    new("UICorner", { Parent = knob, CornerRadius = UDim.new(1, 0) })
    bind(function()
        bar.BackgroundColor3 = Theme.Panel
        fill.BackgroundColor3 = Theme.Accent
    end)

    local function render()
        local alpha = (value - opts.Min) / (opts.Max - opts.Min)
        fill.Size = UDim2.fromScale(alpha, 1)
        knob.Position = UDim2.fromScale(alpha, 0.5)
        valueLabel.Text = tostring(value)
    end
    render()

    local function setFromX(x)
        local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local raw = opts.Min + (opts.Max - opts.Min) * alpha
        value = math.clamp(math.floor(raw / step + 0.5) * step, opts.Min, opts.Max)
        render()
        if opts.Key then
            Settings[opts.Key] = value
            scheduleSave()
        end
        safeCall(opts.Callback, value)
    end

    local hit = new("TextButton", {
        Parent = card,
        BackgroundTransparency = 1,
        Text = "",
        Position = UDim2.fromOffset(0, 26),
        Size = UDim2.new(1, 0, 1, -26),
    })
    -- Se sigue SOLO el dedo que empezo el arrastre (si no, mover el joystick con la otra mano
    -- moveria el deslizador).
    local dragging = false
    local dragInput = nil      -- objeto de entrada de InputBegan
    local changedInput = nil   -- objeto de entrada visto en hit.InputChanged (patron habitual del DevForum)
    Maid:Give(hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragInput = input
            changedInput = nil
            -- Evita que la pagina haga scroll mientras se arrastra el deslizador (en movil puede
            -- no bastar: hay un bug reportado de ScrollingEnabled en tactil; por confirmar en dispositivo).
            tab.Page.ScrollingEnabled = false
            setFromX(input.Position.X)
        end
    end))
    Maid:Give(hit.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.Touch then
            changedInput = input
        end
    end))
    Maid:Give(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == dragInput or input == changedInput) then
            setFromX(input.Position.X)
        end
    end))
    Maid:Give(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input == dragInput or input == changedInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
            dragInput = nil
            changedInput = nil
            tab.Page.ScrollingEnabled = true
        end
    end))

    safeCall(opts.Callback, value)
    local api = {}
    function api:Get()
        return value
    end
    return api
end

local function addButton(tab, opts)
    local card = makeCard(tab, 44)
    local button = new("TextButton", {
        Parent = card,
        BackgroundTransparency = 1,
        Text = opts.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        Size = UDim2.fromScale(1, 1),
    })
    bind(function()
        button.TextColor3 = Theme.Text
    end)
    Maid:Give(button.Activated:Connect(function()
        tween(card, 0.08, { BackgroundColor3 = Theme.Accent })
        task.delay(0.14, function()
            tween(card, 0.2, { BackgroundColor3 = Theme.Item })
        end)
        safeCall(opts.Callback)
    end))
end

local function addSelector(tab, opts)
    local options = opts.Options
    local initial = opts.Default
    if opts.Key then
        initial = setting(opts.Key, initial)
    end
    local index = 1
    for i, option in ipairs(options) do
        if option == initial then
            index = i
        end
    end

    local card = makeCard(tab, 44)
    newLabel(card, opts.Text, {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -170, 1, 0),
    })
    local valueButton = new("TextButton", {
        Parent = card,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(140, 30),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Text = tostring(options[index]),
    })
    new("UICorner", { Parent = valueButton, CornerRadius = UDim.new(0, 8) })
    bind(function()
        valueButton.BackgroundColor3 = Theme.Panel
        valueButton.TextColor3 = Theme.Accent
    end)
    Maid:Give(valueButton.Activated:Connect(function()
        index = index % #options + 1
        valueButton.Text = tostring(options[index])
        if opts.Key then
            Settings[opts.Key] = options[index]
            scheduleSave()
        end
        safeCall(opts.Callback, options[index])
    end))

    -- Igual que toggle y slider: sincroniza la logica con el valor guardado al crearse
    safeCall(opts.Callback, options[index])
end

-- Notificaciones (arriba al centro, lejos de los controles tactiles de Roblox)
local ToastHolder = new("Frame", {
    Parent = Gui,
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 14),
    Size = UDim2.fromOffset(300, 200),
    ZIndex = 10,
})
new("UIListLayout", {
    Parent = ToastHolder,
    Padding = UDim.new(0, 6),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
})

local function notify(text, seconds)
    if not CONFIG.Notifications then
        return
    end
    local toast = new("CanvasGroup", {
        Parent = ToastHolder,
        BorderSizePixel = 0,
        BackgroundColor3 = Theme.Panel,
        Size = UDim2.fromOffset(280, 40),
        GroupTransparency = 1,
    })
    new("UICorner", { Parent = toast, CornerRadius = UDim.new(0, 10) })
    local toastBorder = new("Frame", {
        Parent = toast,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 5,
    })
    new("UICorner", { Parent = toastBorder, CornerRadius = UDim.new(0, 10) })
    local toastStroke = new("UIStroke", { Parent = toastBorder, Color = Theme.Accent, Thickness = 2 })
    pcall(function()
        toastStroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
    end)
    new("TextLabel", {
        Parent = toast,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = Theme.Text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = text,
    })
    tween(toast, 0.2, { GroupTransparency = 0 })
    task.delay(seconds or 2.5, function()
        tween(toast, 0.25, { GroupTransparency = 1 })
        task.wait(0.3)
        pcall(function()
            toast:Destroy()
        end)
    end)
end

-- Arrastre: sirve para raton y tactil. Si el movimiento es menor a 6 px cuenta como toque (onClick)
local function makeDraggable(handle, target, onClick)
    local dragging = false
    local startInput = nil
    local changedInput = nil   -- objeto de entrada visto en handle.InputChanged (respaldo tactil)
    local startPointer = Vector3.new()
    local startPos = target.Position
    local moved = 0

    Maid:Give(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = 0
            startInput = input
            changedInput = nil
            startPointer = input.Position
            startPos = target.Position
        end
    end))
    Maid:Give(handle.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.Touch then
            changedInput = input
        end
    end))
    Maid:Give(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == startInput or input == changedInput) then
            local delta = input.Position - startPointer
            moved = math.max(moved, delta.Magnitude)
            if moved > 6 then
                local area = target.Parent.AbsoluteSize
                local x = math.clamp(startPos.X.Scale + delta.X / area.X, 0.02, 0.98)
                local y = math.clamp(startPos.Y.Scale + delta.Y / area.Y, 0.04, 0.96)
                target.Position = UDim2.fromScale(x, y)
            end
        end
    end))
    Maid:Give(UserInputService.InputEnded:Connect(function(input)
        if dragging and (input == startInput or input == changedInput or input.UserInputType == Enum.UserInputType.MouseButton1) then
            dragging = false
            if moved <= 6 and onClick then
                safeCall(onClick)
            end
        end
    end))
end

-- Cuadrado minimizado (44x44, con borde arcoiris giratorio)
local Square = new("TextButton", {
    Name = "Square",
    Parent = Gui,
    AutoButtonColor = false,
    BorderSizePixel = 0,
    Text = CONFIG.Icon,
    Font = Enum.Font.GothamBold,
    TextSize = 20,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.04, 0.4),
    Size = UDim2.fromOffset(44, 44),
    Visible = false,
    ZIndex = 5,
})
new("UICorner", { Parent = Square, CornerRadius = UDim.new(0, 10) })
local SquareStroke = new("UIStroke", {
    Parent = Square,
    Thickness = 3,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
})
local Rainbow = new("UIGradient", {
    Parent = SquareStroke,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(0.34, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(0.84, Color3.fromRGB(255, 0, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
    }),
})
bind(function()
    Square.BackgroundColor3 = Theme.Window
    Square.TextColor3 = Theme.Text
end)
Maid:Give(RunService.Heartbeat:Connect(function(dt)
    if Square.Visible then
        Rainbow.Rotation = (Rainbow.Rotation + dt * 140) % 360
    end
end))

-- Abrir / minimizar con animacion corta
local function openWindow()
    if isOpen then
        return
    end
    isOpen = true
    Square.Visible = false
    Window.Visible = true
    Window.GroupTransparency = 1
    WinScale.Scale = baseScale * 0.85
    tween(Window, 0.28, { GroupTransparency = 0 })
    tween(WinScale, 0.28, { Scale = baseScale }, Enum.EasingStyle.Back)
end

local function closeToSquare()
    if not isOpen then
        return
    end
    isOpen = false
    tween(Window, 0.2, { GroupTransparency = 1 })
    tween(WinScale, 0.2, { Scale = baseScale * 0.85 })
    task.delay(0.2, function()
        if not isOpen then
            Window.Visible = false
            Square.Size = UDim2.fromOffset(0, 0)
            Square.Visible = true
            tween(Square, 0.25, { Size = UDim2.fromOffset(44, 44) }, Enum.EasingStyle.Back)
        end
    end)
end

makeDraggable(TopBar, Window)
makeDraggable(Square, Square, openWindow)
Maid:Give(MinBtn.Activated:Connect(closeToSquare))
Maid:Give(CloseBtn.Activated:Connect(function()
    Hub.Destroy()
end))
Maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then
        return
    end
    if input.KeyCode == CONFIG.ToggleKey then
        if isOpen then
            closeToSquare()
        else
            openWindow()
        end
    end
end))

local camera = workspace.CurrentCamera
if camera then
    Maid:Give(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        baseScale = computeBaseScale()
        if isOpen then
            WinScale.Scale = baseScale
        end
    end))
end

-- ==================== 4. FUNCIONES (tu logica) ====================
local State = { Running = true }
local Features = {
    SpeedOn = false, Speed = 32,
    JumpOn = false, Jump = 80,
    InfJump = false,
    AntiAFK = false,
}
local original = {}

local function getHumanoid()
    local character = LocalPlayer.Character
    if not character then
        return nil
    end
    return character:FindFirstChildOfClass("Humanoid")
end

-- Aplica (y revierte) los cambios al personaje. Se llama en bucle porque el personaje renace.
local function applyFeatures()
    local hum = getHumanoid()
    if not hum then
        return
    end

    if Features.SpeedOn then
        if original.WalkSpeed == nil then
            original.WalkSpeed = hum.WalkSpeed
        end
        hum.WalkSpeed = Features.Speed
    elseif original.WalkSpeed ~= nil then
        hum.WalkSpeed = original.WalkSpeed
        original.WalkSpeed = nil
    end

    if Features.JumpOn then
        if original.JumpPower == nil then
            original.JumpPower = hum.JumpPower
            original.UseJumpPower = hum.UseJumpPower
        end
        hum.UseJumpPower = true
        hum.JumpPower = Features.Jump
    elseif original.JumpPower ~= nil then
        hum.JumpPower = original.JumpPower
        hum.UseJumpPower = original.UseJumpPower
        original.JumpPower = nil
        original.UseJumpPower = nil
    end
end

task.spawn(function()
    while State.Running do
        applyFeatures()
        task.wait(0.25)
    end
end)

Maid:Give(UserInputService.JumpRequest:Connect(function()
    if Features.InfJump then
        local hum = getHumanoid()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end))

-- Nota: la documentacion de Roblox dice que VirtualUser lleva anos sin mantenerse y "ya no funciona
-- muy bien". Por eso el interruptor se llama "experimental": puede no evitar el kick por inactividad.
Maid:Give(LocalPlayer.Idled:Connect(function()
    if Features.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new(0, 0))
        end)
    end
end))

local fps = 60
Maid:Give(RunService.RenderStepped:Connect(function(dt)
    fps = fps + (1 / math.max(dt, 0.001) - fps) * 0.1
end))

function Hub.Destroy()
    saveSettings() -- vuelca ajustes pendientes para que una re-ejecucion inmediata lea valores actuales
    State.Running = false
    Features.SpeedOn = false
    Features.JumpOn = false
    pcall(applyFeatures)
    Maid:Clean()
    if ENV.SCL_HUB == Hub then
        ENV.SCL_HUB = nil
    end
end
ENV.SCL_HUB = Hub

-- ==================== 5. PESTANAS (tu contenido) ====================
local tabMain = addTab("Principal")
addSection(tabMain, "Personaje")
addToggle(tabMain, {
    Text = "Velocidad personalizada", Default = false, Key = "SpeedOn",
    Callback = function(on) Features.SpeedOn = on end,
})
addSlider(tabMain, {
    Text = "Velocidad", Min = 16, Max = 120, Default = 32, Step = 1, Key = "Speed",
    Callback = function(v) Features.Speed = v end,
})
addToggle(tabMain, {
    Text = "Salto personalizado", Default = false, Key = "JumpOn",
    Callback = function(on) Features.JumpOn = on end,
})
addSlider(tabMain, {
    Text = "Fuerza de salto", Min = 50, Max = 200, Default = 80, Step = 5, Key = "Jump",
    Callback = function(v) Features.Jump = v end,
})

local tabUtil = addTab("Utilidades")
addSection(tabUtil, "Comodidad")
addToggle(tabUtil, {
    Text = "Salto infinito", Default = false, Key = "InfJump",
    Callback = function(on) Features.InfJump = on end,
})
addToggle(tabUtil, {
    Text = "Anti-AFK (experimental)", Default = false, Key = "AntiAFK",
    Callback = function(on) Features.AntiAFK = on end,
})
addSection(tabUtil, "Servidor")
addButton(tabUtil, {
    Text = "Reconectar al mismo juego",
    Callback = function()
        notify("Reconectando...", 2)
        -- Teleport figura como "Deprecated" en la documentacion pero sigue funcionando; si fallara,
        -- se prueba TeleportAsync (que la documentacion no confirma para uso en cliente).
        local ok = pcall(function()
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
        if not ok then
            ok = pcall(function()
                TeleportService:TeleportAsync(game.PlaceId, { LocalPlayer })
            end)
        end
        if not ok then
            notify("No se pudo reconectar", 3)
        end
    end,
})
addButton(tabUtil, {
    Text = "Copiar PlaceId",
    Callback = function()
        if type(Compat.setclipboard) == "function" then
            Compat.setclipboard(tostring(game.PlaceId))
            notify("PlaceId copiado", 2)
        else
            notify("Tu ejecutor no tiene setclipboard", 3)
        end
    end,
})

local tabSettings = addTab("Ajustes")
addSection(tabSettings, "Apariencia")
addSelector(tabSettings, {
    Text = "Tema", Options = THEME_ORDER, Default = CONFIG.Theme, Key = "Theme",
    Callback = function(name) setTheme(name) end,
})
addToggle(tabSettings, {
    Text = "Notificaciones", Default = CONFIG.Notifications, Key = "Notifications",
    Callback = function(on) CONFIG.Notifications = on end,
})
addSection(tabSettings, "Hub")
addButton(tabSettings, {
    Text = "Cerrar y descargar el hub",
    Callback = function() Hub.Destroy() end,
})

local tabInfo = addTab("Info")
addSection(tabInfo, "Sesion")
addLabel(tabInfo, "Ejecutor: " .. Compat.executorName())
addLabel(tabInfo, "PlaceId: " .. tostring(game.PlaceId))
local infoPlayers = addLabel(tabInfo, "Jugadores: ...")
local infoFps = addLabel(tabInfo, "FPS: ...")

task.spawn(function()
    while State.Running do
        infoPlayers:SetText("Jugadores: " .. #Players:GetPlayers())
        infoFps:SetText("FPS: " .. math.floor(fps + 0.5))
        task.wait(1)
    end
end)

-- ==================== 6. ARRANQUE ====================
openWindow()
notify(CONFIG.Name .. " cargado - " .. Compat.executorName(), 3)
