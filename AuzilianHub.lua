-- ============================================================
--  AUZILIAN UI LIBRARY v1.3
-- ============================================================
local Auzilian = (function()

local Auzilian = {Flags = {}, Version = "1.3"}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer

local Gui, NotifyHolder
local Connections, Updaters, ElemFrames = {}, {}, {}
local elemTransp = 0.15
local ConfigSettings = {Enabled = false, Folder = "Auzilian", File = "config"}
local loading, saveQueued, notifOrder = false, false, 0

local RGB = Color3.fromRGB
local Themes = {
    ["Escuro"]   = {Background=RGB(20,20,26), Topbar=RGB(28,28,36), Element=RGB(38,38,48), Accent=RGB(130,90,255), Text=RGB(240,240,245), SubText=RGB(150,150,165)},
    ["Claro"]    = {Background=RGB(232,232,240), Topbar=RGB(218,218,230), Element=RGB(248,248,252), Accent=RGB(90,80,230), Text=RGB(30,30,40), SubText=RGB(100,100,115)},
    ["Azul"]     = {Background=RGB(14,20,32), Topbar=RGB(20,30,48), Element=RGB(28,40,62), Accent=RGB(50,150,255), Text=RGB(235,242,255), SubText=RGB(140,160,190)},
    ["Verde"]    = {Background=RGB(14,24,20), Topbar=RGB(20,34,28), Element=RGB(28,46,38), Accent=RGB(50,205,120), Text=RGB(235,255,244), SubText=RGB(140,185,160)},
    ["Vermelho"] = {Background=RGB(26,16,18), Topbar=RGB(38,22,25), Element=RGB(50,30,34), Accent=RGB(235,65,75), Text=RGB(255,238,240), SubText=RGB(190,150,155)},
    ["Rosa"]     = {Background=RGB(28,16,26), Topbar=RGB(40,22,38), Element=RGB(54,30,50), Accent=RGB(255,100,180), Text=RGB(255,238,248), SubText=RGB(195,150,180)},
}
local ThemeNames = {"Escuro", "Claro", "Azul", "Verde", "Vermelho", "Rosa"}
local Theme = {}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r) return new("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
local function tween(o, props, t)
    TweenService:Create(o, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(Connections, c)
    return c
end
local function themed(o, prop, key)
    o[prop] = Theme[key]
    table.insert(Updaters, function() o[prop] = Theme[key] end)
    return o
end
local function applyTheme()
    for _, fn in ipairs(Updaters) do pcall(fn) end
end
local function fire(cb, ...)
    if type(cb) == "function" then
        task.spawn(function(...)
            local ok, e = pcall(cb, ...)
            if not ok then warn("[Auzilian] " .. tostring(e)) end
        end, ...)
    end
end
local function round(v, inc) return math.floor(v / inc + 0.5) * inc end
local function clean(v) return math.floor(v * 10000 + 0.5) / 10000 end
local function encode(v)
    if typeof(v) == "Color3" then return {__c = {v.R, v.G, v.B}} end
    return v
end
local function decode(v)
    if type(v) == "table" and v.__c then return Color3.new(v.__c[1], v.__c[2], v.__c[3]) end
    return v
end
local function txt(parent, text, props, key)
    local l = new("TextLabel", {
        BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0,
    }, nil)
    for k, v in pairs(props or {}) do l[k] = v end
    l.Parent = parent
    themed(l, "TextColor3", key or "Text")
    return l
end
local function safeParent(gui)
    local ok = pcall(function()
        if gethui then gui.Parent = gethui() else error("sem gethui") end
    end)
    if ok and gui.Parent then return end
    ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
    if not ok or not gui.Parent then gui.Parent = player:WaitForChild("PlayerGui") end
end
local function resolveIcon(icon)
    if not icon or icon == "" then return nil end
    if type(icon) == "number" then return "rbxassetid://" .. icon end
    if type(icon) == "string" then
        local tid = icon:match("^thumb:(%d+)$")
        if tid then return "rbxthumb://type=Asset&id=" .. tid .. "&w=420&h=420" end
        if icon:match("^https?://") then
            local ok, res = pcall(function()
                local data = game:HttpGet(icon)
                if makefolder and isfolder and not isfolder("Auzilian") then makefolder("Auzilian") end
                writefile("Auzilian/icon.png", data)
                return (getcustomasset or getsynasset)("Auzilian/icon.png")
            end)
            if ok then return res end
            return nil
        end
        if icon:match("^%d+$") then return "rbxassetid://" .. icon end
        return icon
    end
    return nil
end

local function setImage(obj, asset)
    if not asset then return end
    obj.Image = asset
    local id = tostring(asset):match("^rbxassetid://(%d+)$")
    if not id then return end
    task.spawn(function()
        local t = 0
        while t < 4 and obj.Parent and not obj.IsLoaded do
            task.wait(0.25)
            t += 0.25
        end
        if obj.Parent and not obj.IsLoaded then
            obj.Image = "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420"
        end
    end)
end

local function drag(handle, target, onTap)
    local dragging, moved, startInput, startPos = false, false, nil, nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startInput, startPos = input.Position, target.Position
            local c
            c = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    c:Disconnect()
                    if not moved and onTap then onTap() end
                end
            end)
        end
    end)
    connect(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - startInput
            if d.Magnitude > 6 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
end

local function sliderDrag(hit, bar, page, onRel)
    local dragging = false
    local function upd(x)
        onRel(math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1))
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            page.ScrollingEnabled = false
            upd(i.Position.X)
            local c
            c = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    page.ScrollingEnabled = true
                    c:Disconnect()
                end
            end)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            upd(i.Position.X)
        end
    end)
end

local function areaDrag(hit, page, onRel)
    local dragging = false
    local function upd(p)
        onRel(
            math.clamp((p.X - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1),
            math.clamp((p.Y - hit.AbsolutePosition.Y) / math.max(hit.AbsoluteSize.Y, 1), 0, 1)
        )
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            page.ScrollingEnabled = false
            upd(i.Position)
            local c
            c = i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    page.ScrollingEnabled = true
                    c:Disconnect()
                end
            end)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            upd(i.Position)
        end
    end)
end

local function configPath() return ConfigSettings.Folder .. "/" .. ConfigSettings.File .. ".json" end

function Auzilian:SaveConfig()
    if not writefile then return false end
    local data = {}
    for flag, el in pairs(self.Flags) do data[flag] = encode(el.CurrentValue) end
    return pcall(function()
        if makefolder and isfolder and not isfolder(ConfigSettings.Folder) then makefolder(ConfigSettings.Folder) end
        writefile(configPath(), HttpService:JSONEncode(data))
    end)
end

function Auzilian:LoadConfiguration(force)
    if not (ConfigSettings.Enabled or force) then return false end
    if not (readfile and isfile) then return false end
    local ok, data = pcall(function()
        if isfile(configPath()) then return HttpService:JSONDecode(readfile(configPath())) end
    end)
    if not ok or type(data) ~= "table" then return false end
    loading = true
    for flag, v in pairs(data) do
        local el = self.Flags[flag]
        if el then pcall(function() el:Set(decode(v)) end) end
    end
    loading = false
    return true
end

local function queueSave()
    if not ConfigSettings.Enabled or loading or saveQueued then return end
    saveQueued = true
    task.delay(1, function()
        saveQueued = false
        Auzilian:SaveConfig()
    end)
end

function Auzilian:Notify(o)
    if not NotifyHolder then return end
    o = o or {}
    notifOrder += 1
    local n = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = notifOrder,
    }, NotifyHolder)
    themed(n, "BackgroundColor3", "Element")
    corner(n, 10)
    local st = new("UIStroke", {Thickness = 1.2, Transparency = 1}, n)
    themed(st, "Color", "Accent")
    new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, n)
    new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, n)
    local t1 = txt(n, o.Title or "Auzilian", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Font = Enum.Font.GothamBold, TextWrapped = true, TextTransparency = 1, LayoutOrder = 1})
    local t2 = txt(n, o.Content or "", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextTransparency = 1, LayoutOrder = 2}, "SubText")
    tween(n, {BackgroundTransparency = 0}, 0.2)
    tween(st, {Transparency = 0.4}, 0.2)
    tween(t1, {TextTransparency = 0}, 0.2)
    tween(t2, {TextTransparency = 0}, 0.2)
    task.delay(o.Duration or 4, function()
        if not n.Parent then return end
        tween(n, {BackgroundTransparency = 1}, 0.25)
        tween(st, {Transparency = 1}, 0.25)
        tween(t1, {TextTransparency = 1}, 0.25)
        tween(t2, {TextTransparency = 1}, 0.25)
        task.wait(0.3)
        n:Destroy()
    end)
end

function Auzilian:Destroy()
    for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
    Connections, Updaters, ElemFrames = {}, {}, {}
    self.Flags = {}
    if Gui then pcall(function() Gui:Destroy() end) end
    Gui, NotifyHolder = nil, nil
end

function Auzilian:CreateWindow(opts)
    opts = opts or {}
    pcall(function()
        local g = getgenv()
        if g.__Auzilian and g.__Auzilian ~= Auzilian then g.__Auzilian:Destroy() end
        g.__Auzilian = Auzilian
    end)
    if Gui then Auzilian:Destroy() end
    Updaters, ElemFrames, elemTransp = {}, {}, 0.15

    for k, v in pairs(Themes["Escuro"]) do Theme[k] = v end
    if type(opts.Theme) == "string" and Themes[opts.Theme] then
        for k, v in pairs(Themes[opts.Theme]) do Theme[k] = v end
    elseif type(opts.Theme) == "table" then
        for k, v in pairs(opts.Theme) do Theme[k] = v end
    end

    local cs = opts.ConfigurationSaving
    if cs then
        ConfigSettings = {Enabled = cs.Enabled ~= false, Folder = cs.FolderName or "Auzilian", File = cs.FileName or "config"}
    else
        ConfigSettings.Enabled = false
    end

    local Name = opts.Name or "Auzilian"
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 400)
    local W = math.clamp(opts.Width or 520, 300, math.max(vp.X - 20, 300))
    local H = math.clamp(opts.Height or 320, 220, math.max(vp.Y - 20, 220))
    local SW = W < 420 and 100 or 125

    Gui = new("ScreenGui", {Name = "Auzilian", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        IgnoreGuiInset = true, DisplayOrder = 999})
    safeParent(Gui)

    NotifyHolder = new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
        Size = UDim2.new(0, 250, 1, -24), BackgroundTransparency = 1, ZIndex = 50}, Gui)
    new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Right}, NotifyHolder)

    local isOpen, baseScale = false, 1
    local setOpen

    local iconAsset = resolveIcon(opts.Icon)
    local ToggleBtn = new("ImageButton", {Name = "AuzilianToggle", Size = UDim2.fromOffset(56, 56),
        Position = UDim2.new(0, 16, 0.5, -28), AutoButtonColor = false, BorderSizePixel = 0,
        Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 10}, Gui)
    themed(ToggleBtn, "BackgroundColor3", "Element")
    local btnCorner = corner(ToggleBtn, 14)
    local btnStroke = new("UIStroke", {Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, ToggleBtn)
    themed(btnStroke, "Color", "Accent")
    if iconAsset then
        setImage(ToggleBtn, iconAsset)
    else
        txt(ToggleBtn, "A", {Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
            Font = Enum.Font.GothamBlack, TextSize = 26}, "Accent")
    end
    drag(ToggleBtn, ToggleBtn, function() setOpen(not isOpen) end)

    local Main = new("Frame", {Name = "Main", Size = UDim2.fromOffset(W, H), Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2),
        BorderSizePixel = 0, Visible = false}, Gui)
    themed(Main, "BackgroundColor3", "Background")
    local mainCorner = corner(Main, 12)
    local scale = new("UIScale", {Scale = 1}, Main)
    local mainStroke = new("UIStroke", {Thickness = 1.2, Transparency = 0.5}, Main)
    themed(mainStroke, "Color", "Accent")

    local bgAsset = opts.BackgroundImage and resolveIcon(opts.BackgroundImage) or iconAsset
    local bgImage = new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "",
        ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.75, ZIndex = 0, Visible = bgAsset ~= nil}, Main)
    local bgCorner = corner(bgImage, 12)
    if bgAsset then setImage(bgImage, bgAsset) end

    local Topbar = new("Frame", {Size = UDim2.new(1, 0, 0, 38), BorderSizePixel = 0}, Main)
    themed(Topbar, "BackgroundColor3", "Topbar")
    local topCorner = corner(Topbar, 12)
    local TopFill = new("Frame", {Position = UDim2.new(0, 0, 1, -18), Size = UDim2.new(1, 0, 0, 18), BorderSizePixel = 0}, Topbar)
    themed(TopFill, "BackgroundColor3", "Topbar")

    local logoOffset = 14
    if iconAsset then
        local logo = new("ImageLabel", {Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(26, 26),
            BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop}, Topbar)
        corner(logo, 7)
        setImage(logo, iconAsset)
        logoOffset = 42
    end
    txt(Topbar, Name, {Position = UDim2.fromOffset(logoOffset, 0), Size = UDim2.new(1, -(logoOffset + 46), 1, 0),
        Font = Enum.Font.GothamBold, TextSize = 15})
    local CloseBtn = new("TextButton", {Position = UDim2.new(1, -34, 0, 5), Size = UDim2.fromOffset(28, 28), Text = "X",
        Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = false, BorderSizePixel = 0}, Topbar)
    themed(CloseBtn, "BackgroundColor3", "Element")
    themed(CloseBtn, "TextColor3", "Accent")
    corner(CloseBtn, 8)
    CloseBtn.MouseButton1Click:Connect(function() setOpen(false) end)
    drag(Topbar, Main)

    local Body = new("Frame", {Position = UDim2.new(0, 0, 0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1}, Main)

    local SearchBox = new("TextBox", {Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(SW, 28),
        Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, BorderSizePixel = 0, Text = "",
        PlaceholderText = "Pesquisar aba...", TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd}, Body)
    themed(SearchBox, "BackgroundColor3", "Element")
    themed(SearchBox, "TextColor3", "Text")
    themed(SearchBox, "PlaceholderColor3", "SubText")
    corner(SearchBox, 8)
    new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, SearchBox)

    local Sidebar = new("ScrollingFrame", {Position = UDim2.fromOffset(6, 34), Size = UDim2.new(0, SW, 1, -40), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()}, Body)
    new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, Sidebar)
    local Pages = new("Frame", {Position = UDim2.fromOffset(SW + 12, 0), Size = UDim2.new(1, -(SW + 18), 1, -6), BackgroundTransparency = 1}, Body)

    local EmptyLabel = txt(Body, "Nenhuma aba", {Position = UDim2.fromOffset(6, 38), Size = UDim2.fromOffset(SW, 24),
        TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12, Visible = false}, "SubText")

    setOpen = function(v)
        isOpen = v
        if v then
            Main.Visible = true
            scale.Scale = baseScale * 0.85
            tween(scale, {Scale = baseScale}, 0.18)
        else
            tween(scale, {Scale = baseScale * 0.85}, 0.15)
            task.delay(0.16, function() if not isOpen then Main.Visible = false end end)
        end
    end

    local Tabs, Selected = {}, nil
    local function selectTab(t)
        Selected = t
        for _, x in ipairs(Tabs) do
            x.page.Visible = (x == t)
            x.render()
        end
    end

    local function applyFilter()
        local q = string.lower(SearchBox.Text or "")
        q = q:match("^%s*(.-)%s*$") or q
        local any = false
        for _, x in ipairs(Tabs) do
            local show = (q == "") or (string.find(string.lower(x.name), q, 1, true) ~= nil)
            x.btn.Visible = show
            if show then any = true end
        end
        EmptyLabel.Visible = (not any) and #Tabs > 0
    end
    SearchBox:GetPropertyChangedSignal("Text"):Connect(applyFilter)
    SearchBox.FocusLost:Connect(function(enterPressed)
        if not enterPressed then return end
        for _, x in ipairs(Tabs) do
            if x.btn.Visible then
                selectTab(x)
                break
            end
        end
    end)

    local function makeTab(name, tabOrder, isSettings)
        local btn = new("TextButton", {Size = UDim2.new(1, 0, 0, 32), Text = name, Font = Enum.Font.GothamMedium, TextSize = 13,
            AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = tabOrder, TextTruncate = Enum.TextTruncate.AtEnd}, Sidebar)
        corner(btn, 8)
        local page = new("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false}, Pages)
        themed(page, "ScrollBarImageColor3", "Accent")
        new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 6)}, page)

        local T = {page = page, btn = btn, isSettings = isSettings, name = tostring(name)}
        function T.render()
            if Selected == T then
                btn.BackgroundColor3, btn.TextColor3 = Theme.Accent, Color3.new(1, 1, 1)
            else
                btn.BackgroundColor3, btn.TextColor3 = Theme.Element, Theme.SubText
            end
        end
        table.insert(Updaters, T.render)
        table.insert(Tabs, T)
        btn.MouseButton1Click:Connect(function() selectTab(T) end)
        applyFilter()

        local order = 0
        local function nextOrder() order += 1; return order end
        local function elem(h)
            local f = new("Frame", {Size = UDim2.new(1, 0, 0, h), BorderSizePixel = 0, LayoutOrder = nextOrder(),
                BackgroundTransparency = elemTransp}, page)
            themed(f, "BackgroundColor3", "Element")
            corner(f, 8)
            table.insert(ElemFrames, f)
            return f
        end
        local function flag(o, obj) if o.Flag then Auzilian.Flags[o.Flag] = obj end end

        function T:CreateSection(sname)
            local l = new("TextLabel", {Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = sname,
                Font = Enum.Font.GothamBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder()}, page)
            new("UIPadding", {PaddingLeft = UDim.new(0, 4)}, l)
            themed(l, "TextColor3", "Accent")
            return l
        end

        function T:CreateLabel(text)
            local f = elem(32)
            local l = txt(f, text, {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0)}, "SubText")
            return {Set = function(_, t) l.Text = t end}
        end

        function T:CreateParagraph(o)
            local f = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
                LayoutOrder = nextOrder(), BackgroundTransparency = elemTransp}, page)
            themed(f, "BackgroundColor3", "Element")
            corner(f, 8)
            table.insert(ElemFrames, f)
            new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, f)
            new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, f)
            local t1 = txt(f, o.Title or "", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                Font = Enum.Font.GothamBold, TextWrapped = true, LayoutOrder = 1})
            local t2 = txt(f, o.Content or "", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
                Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, LayoutOrder = 2}, "SubText")
            return {Set = function(_, a)
                if a.Title then t1.Text = a.Title end
                if a.Content then t2.Text = a.Content end
            end}
        end

        function T:CreateButton(o)
            local f = elem(38)
            local l = txt(f, o.Name or "Botão", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -40, 1, 0)})
            txt(f, ">", {Position = UDim2.new(1, -26, 0, 0), Size = UDim2.fromOffset(16, 38), TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold}, "Accent")
            local b = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ""}, f)
            b.MouseButton1Click:Connect(function()
                tween(f, {BackgroundColor3 = Theme.Accent}, 0.08)
                task.delay(0.12, function() tween(f, {BackgroundColor3 = Theme.Element}, 0.2) end)
                fire(o.Callback)
            end)
            return {Set = function(_, t) l.Text = t end}
        end

        function T:CreateToggle(o)
            local f = elem(38)
            txt(f, o.Name or "Toggle", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0)})
            local sw = new("Frame", {Position = UDim2.new(1, -52, 0.5, -10), Size = UDim2.fromOffset(40, 20), BorderSizePixel = 0}, f)
            corner(sw, 10)
            local knob = new("Frame", {Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1)}, sw)
            corner(knob, 8)
            local b = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ""}, f)
            local obj = {Type = "Toggle", CurrentValue = o.CurrentValue == true}
            local function render(instant)
                local on = obj.CurrentValue
                local col = on and Theme.Accent or Theme.SubText
                local pos = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
                if instant then
                    sw.BackgroundColor3, knob.Position = col, pos
                else
                    tween(sw, {BackgroundColor3 = col}, 0.15)
                    tween(knob, {Position = pos}, 0.15)
                end
            end
            function obj:Set(v, silent)
                obj.CurrentValue = v and true or false
                render()
                if not silent then fire(o.Callback, obj.CurrentValue) end
                queueSave()
            end
            table.insert(Updaters, function() render(true) end)
            render(true)
            b.MouseButton1Click:Connect(function() obj:Set(not obj.CurrentValue) end)
            flag(o, obj)
            return obj
        end

        function T:CreateSlider(o)
            local min, max = o.Range[1], o.Range[2]
            local inc = o.Increment or 1
            local f = elem(52)
            txt(f, o.Name or "Slider", {Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -110, 0, 18)})
            local val = txt(f, "", {Position = UDim2.new(1, -98, 0, 6), Size = UDim2.fromOffset(86, 18), TextXAlignment = Enum.TextXAlignment.Right}, "SubText")
            local bar = new("Frame", {Position = UDim2.new(0, 12, 0, 34), Size = UDim2.new(1, -24, 0, 8), BorderSizePixel = 0}, f)
            themed(bar, "BackgroundColor3", "Background")
            corner(bar, 4)
            local fill = new("Frame", {Size = UDim2.fromScale(0, 1), BorderSizePixel = 0}, bar)
            themed(fill, "BackgroundColor3", "Accent")
            corner(fill, 4)
            local hit = new("TextButton", {Position = UDim2.new(0, 6, 0, 24), Size = UDim2.new(1, -12, 0, 26), BackgroundTransparency = 1, Text = ""}, f)
            local obj = {Type = "Slider", CurrentValue = min}
            function obj:Set(v, silent)
                v = clean(math.clamp(round(tonumber(v) or min, inc), min, max))
                obj.CurrentValue = v
                fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
                val.Text = tostring(v) .. (o.Suffix and (" " .. o.Suffix) or "")
                if not silent then fire(o.Callback, v) end
                queueSave()
            end
            sliderDrag(hit, bar, page, function(rel) obj:Set(min + rel * (max - min)) end)
            obj:Set(o.CurrentValue or min, true)
            flag(o, obj)
            return obj
        end

        function T:CreateInput(o)
            local f = elem(38)
            txt(f, o.Name or "Input", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -160, 1, 0)})
            local box = new("TextBox", {Position = UDim2.new(1, -144, 0.5, -13), Size = UDim2.fromOffset(132, 26), Font = Enum.Font.Gotham,
                TextSize = 13, ClearTextOnFocus = false, BorderSizePixel = 0, Text = o.CurrentValue or "",
                PlaceholderText = o.PlaceholderText or "", TextTruncate = Enum.TextTruncate.AtEnd}, f)
            themed(box, "BackgroundColor3", "Background")
            themed(box, "TextColor3", "Text")
            themed(box, "PlaceholderColor3", "SubText")
            corner(box, 6)
            local obj = {Type = "Input", CurrentValue = box.Text}
            function obj:Set(v, silent)
                obj.CurrentValue = tostring(v)
                box.Text = obj.CurrentValue
                if not silent then fire(o.Callback, obj.CurrentValue) end
                queueSave()
            end
            box.FocusLost:Connect(function()
                obj.CurrentValue = box.Text
                fire(o.Callback, box.Text)
                if o.RemoveTextAfterFocusLost then box.Text = "" end
                queueSave()
            end)
            flag(o, obj)
            return obj
        end

        function T:CreateKeybind(o)
            local f = elem(38)
            txt(f, o.Name or "Tecla", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -120, 1, 0)})
            local b = new("TextButton", {Position = UDim2.new(1, -102, 0.5, -13), Size = UDim2.fromOffset(90, 26),
                Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0}, f)
            themed(b, "BackgroundColor3", "Background")
            themed(b, "TextColor3", "Accent")
            corner(b, 6)
            local obj = {Type = "Keybind", CurrentValue = o.CurrentKeybind or "E"}
            local listening = false
            b.Text = obj.CurrentValue
            function obj:Set(v)
                obj.CurrentValue = tostring(v)
                b.Text = obj.CurrentValue
                queueSave()
            end
            b.MouseButton1Click:Connect(function() listening = true; b.Text = "..." end)
            connect(UIS.InputBegan, function(input, gp)
                if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                if listening then
                    listening = false
                    obj:Set(input.KeyCode.Name)
                elseif not gp and input.KeyCode.Name == obj.CurrentValue then
                    fire(o.Callback)
                end
            end)
            flag(o, obj)
            return obj
        end

        function T:CreateDropdown(o)
            local items = o.Options or {}
            local f = elem(38)
            f.ClipsDescendants = true
            local head = new("TextButton", {Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = ""}, f)
            txt(head, o.Name or "Lista", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -150, 1, 0)})
            local cur = txt(head, "", {Position = UDim2.new(1, -138, 0, 0), Size = UDim2.fromOffset(110, 38),
                TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd}, "Accent")
            txt(head, "v", {Position = UDim2.new(1, -24, 0, 0), Size = UDim2.fromOffset(16, 38), TextXAlignment = Enum.TextXAlignment.Center}, "SubText")
            local list = new("ScrollingFrame", {Position = UDim2.fromOffset(6, 42), Size = UDim2.new(1, -12, 0, 0), BackgroundTransparency = 1,
                BorderSizePixel = 0, ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()}, f)
            themed(list, "ScrollBarImageColor3", "Accent")
            new("UIListLayout", {Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, list)
            local obj = {Type = "Dropdown", CurrentValue = nil}
            local open, buttons, renderers = false, {}, {}
            local function listHeight()
                local n = math.min(#items, 5)
                return n > 0 and (n * 30 + (n - 1) * 3) or 0
            end
            local function setList(v)
                open = v
                list.Size = UDim2.new(1, -12, 0, listHeight())
                tween(f, {Size = UDim2.new(1, 0, 0, v and (38 + listHeight() + 10) or 38)}, 0.15)
            end
            local function build()
                for _, b in ipairs(buttons) do b:Destroy() end
                buttons, renderers = {}, {}
                for i, item in ipairs(items) do
                    local b = new("TextButton", {Size = UDim2.new(1, -6, 0, 30), Text = tostring(item), Font = Enum.Font.Gotham,
                        TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i}, list)
                    corner(b, 6)
                    table.insert(renderers, function()
                        if obj.CurrentValue == item then
                            b.BackgroundColor3, b.TextColor3 = Theme.Accent, Color3.new(1, 1, 1)
                        else
                            b.BackgroundColor3, b.TextColor3 = Theme.Background, Theme.Text
                        end
                    end)
                    b.MouseButton1Click:Connect(function() obj:Set(item); setList(false) end)
                    table.insert(buttons, b)
                end
                for _, r in ipairs(renderers) do r() end
            end
            table.insert(Updaters, function() for _, r in ipairs(renderers) do r() end end)
            function obj:Set(v, silent)
                obj.CurrentValue = v
                cur.Text = v ~= nil and tostring(v) or "Escolher"
                for _, r in ipairs(renderers) do r() end
                if v ~= nil and not silent then fire(o.Callback, v) end
                queueSave()
            end
            function obj:Refresh(newItems)
                items = newItems or {}
                build()
                if open then setList(true) end
            end
            head.MouseButton1Click:Connect(function() setList(not open) end)
            local initial = o.CurrentOption
            if type(initial) == "table" then initial = initial[1] end
            build()
            obj:Set(initial, true)
            flag(o, obj)
            return obj
        end

        function T:CreateColorPicker(o)
            local f = elem(38)
            f.ClipsDescendants = true
            local head = new("TextButton", {Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = ""}, f)
            txt(head, o.Name or "Cor", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0)})
            local prev = new("Frame", {Position = UDim2.new(1, -50, 0.5, -10), Size = UDim2.fromOffset(38, 20), BorderSizePixel = 0}, head)
            corner(prev, 6)
            local obj = {Type = "ColorPicker", CurrentValue = o.Color or Color3.new(1, 1, 1)}

            local pal = new("Frame", {Position = UDim2.fromOffset(12, 46), Size = UDim2.new(1, -24, 0, 110),
                BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, f)
            local kp = {}
            for i = 0, 6 do
                table.insert(kp, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 6) % 1, 1, 1)))
            end
            new("UIGradient", {Color = ColorSequence.new(kp)}, pal)
            local top = new("Frame", {Size = UDim2.new(1, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0}, pal)
            new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})}, top)
            local bot = new("Frame", {Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0.5, 0),
                BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0}, pal)
            new("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})}, bot)
            local marker = new("Frame", {Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3}, pal)
            corner(marker, 6)
            new("UIStroke", {Thickness = 1.5, Color = Color3.new(0, 0, 0)}, marker)
            local palHit = new("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 4}, pal)

            local swatches = new("Frame", {Position = UDim2.fromOffset(12, 164), Size = UDim2.new(1, -24, 0, 54), BackgroundTransparency = 1}, f)
            new("UIGridLayout", {CellSize = UDim2.fromOffset(24, 24), CellPadding = UDim2.fromOffset(6, 6),
                FillDirectionMaxCells = 5, SortOrder = Enum.SortOrder.LayoutOrder}, swatches)
            local presets = {RGB(235, 60, 60), RGB(255, 150, 40), RGB(250, 215, 50), RGB(60, 205, 100), RGB(50, 200, 220),
                RGB(60, 120, 255), RGB(150, 90, 255), RGB(255, 100, 180), Color3.new(1, 1, 1), Color3.new(0, 0, 0)}
            for i, c in ipairs(presets) do
                local b = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = c, BorderSizePixel = 0, LayoutOrder = i}, swatches)
                corner(b, 6)
                new("UIStroke", {Thickness = 1, Color = Color3.fromRGB(120, 120, 130), Transparency = 0.4}, b)
                b.MouseButton1Click:Connect(function() obj:Set(c) end)
            end

            local function fromXY(rx, ry)
                local h = math.clamp(rx, 0, 0.999)
                local s, v
                if ry < 0.5 then s, v = ry * 2, 1 else s, v = 1, (1 - ry) * 2 end
                return Color3.fromHSV(h, s, v)
            end
            function obj:Set(c, silent)
                obj.CurrentValue = c
                prev.BackgroundColor3 = c
                local h, s, v = c:ToHSV()
                local ry = (v >= 0.999) and (s * 0.5) or (1 - v * 0.5)
                marker.Position = UDim2.fromScale(h, ry)
                if not silent then fire(o.Callback, c) end
                queueSave()
            end
            areaDrag(palHit, page, function(rx, ry) obj:Set(fromXY(rx, ry)) end)

            local open = false
            head.MouseButton1Click:Connect(function()
                open = not open
                tween(f, {Size = UDim2.new(1, 0, 0, open and 226 or 38)}, 0.15)
            end)
            obj:Set(obj.CurrentValue, true)
            flag(o, obj)
            return obj
        end

        if not Selected or (Selected.isSettings and not isSettings) then selectTab(T) end
        return T
    end

    local Window = {}
    function Window:CreateTab(tabName) return makeTab(tabName, #Tabs, false) end
    function Window:Notify(o) Auzilian:Notify(o) end
    function Window:SetOpen(v) setOpen(v) end
    function Window:Toggle() setOpen(not isOpen) end
    function Window:Destroy() Auzilian:Destroy() end

    local pickers = {}
    function Window:SetTheme(t)
        if type(t) == "string" then t = Themes[t] end
        if type(t) ~= "table" then return end
        for k, v in pairs(t) do Theme[k] = v end
        for k, p in pairs(pickers) do p:Set(Theme[k], true) end
        applyTheme()
    end

    local S = makeTab("Configurações", 9999, true)
    S:CreateSection("Tema")
    S:CreateDropdown({Name = "Tema pronto", Options = ThemeNames, Callback = function(n) Window:SetTheme(n) end})
    local colorDefs = {
        {"Accent", "Cor de destaque", "_cor_destaque"},
        {"Background", "Cor de fundo", "_cor_fundo"},
        {"Element", "Cor dos elementos", "_cor_elementos"},
        {"Text", "Cor do texto", "_cor_texto"},
    }
    for _, d in ipairs(colorDefs) do
        local key = d[1]
        pickers[key] = S:CreateColorPicker({Name = d[2], Flag = d[3], Color = Theme[key], Callback = function(c)
            Theme[key] = c
            if key == "Background" then Theme.Topbar = c:Lerp(Color3.new(0, 0, 0), 0.12) end
            applyTheme()
        end})
    end

    S:CreateSection("Aparência")
    S:CreateSlider({Name = "Imagem de fundo (opacidade)", Range = {0, 100}, Increment = 1, Suffix = "%", CurrentValue = 25, Flag = "_img_fundo", Callback = function(v)
        bgImage.ImageTransparency = 1 - v / 100
    end})
    S:CreateSlider({Name = "Transparência dos elementos", Range = {0, 60}, Increment = 1, Suffix = "%", CurrentValue = 15, Flag = "_transp_elem", Callback = function(v)
        elemTransp = v / 100
        for _, fr in ipairs(ElemFrames) do
            if fr.Parent then fr.BackgroundTransparency = elemTransp end
        end
    end})
    S:CreateSlider({Name = "Transparência do menu", Range = {0, 70}, Increment = 1, Suffix = "%", CurrentValue = 0, Flag = "_transparencia", Callback = function(v)
        Main.BackgroundTransparency = v / 100
        Topbar.BackgroundTransparency = v / 100
        TopFill.BackgroundTransparency = v / 100
    end})
    S:CreateSlider({Name = "Arredondamento do menu", Range = {0, 18}, Increment = 1, CurrentValue = 12, Flag = "_arred_menu", Callback = function(v)
        mainCorner.CornerRadius = UDim.new(0, v)
        topCorner.CornerRadius = UDim.new(0, v)
        bgCorner.CornerRadius = UDim.new(0, v)
    end})
    S:CreateSlider({Name = "Tamanho do menu", Range = {60, 130}, Increment = 5, Suffix = "%", CurrentValue = 100, Flag = "_escala_menu", Callback = function(v)
        baseScale = v / 100
        if isOpen then scale.Scale = baseScale end
    end})
    S:CreateSlider({Name = "Tamanho do botão", Range = {40, 90}, Increment = 2, CurrentValue = 56, Flag = "_tam_botao", Callback = function(v)
        ToggleBtn.Size = UDim2.fromOffset(v, v)
    end})
    S:CreateSlider({Name = "Arredondamento do botão", Range = {0, 45}, Increment = 1, CurrentValue = 14, Flag = "_arred_botao", Callback = function(v)
        btnCorner.CornerRadius = UDim.new(0, v)
    end})

    S:CreateSection("Controles")
    S:CreateKeybind({Name = "Tecla abrir/fechar", CurrentKeybind = opts.ToggleKey or "RightShift", Flag = "_tecla", Callback = function()
        setOpen(not isOpen)
    end})

    S:CreateSection("Configuração")
    S:CreateButton({Name = "Salvar configurações", Callback = function()
        Auzilian:Notify({Title = "Auzilian", Content = Auzilian:SaveConfig() and "Configurações salvas!" or "Seu executor não permite salvar arquivos."})
    end})
    S:CreateButton({Name = "Carregar configurações", Callback = function()
        Auzilian:Notify({Title = "Auzilian", Content = Auzilian:LoadConfiguration(true) and "Configurações carregadas!" or "Nenhuma configuração salva."})
    end})
    S:CreateButton({Name = "Destruir interface", Callback = function() Auzilian:Destroy() end})

    if opts.StartOpen ~= false then setOpen(true) end
    Auzilian.Window = Window
    return Window
end

return Auzilian
end)()

return Auzilian
