-- FRUTY HUB v2 | COMPACT UI + ESP PAGE + PLAYER PAGE + SERVER ONLINE + ANTI FLING
-- LocalScript for Roblox. Player "Select" teleports to a player for 1 second and back.
if getgenv().FrutyHub_Authorized ~= string.char(70,82,85,84,89,95,55,55,55) then
    return
end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Orange = Color3.fromRGB(255, 140, 0)

local function New(class, parent, props)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function Corner(obj, radius)
    New("UICorner", obj, {CornerRadius = UDim.new(0, radius)})
end

local function Tween(obj, time, props, style, direction)
    local t = TweenService:Create(obj, TweenInfo.new(
        time, style or Enum.EasingStyle.Quart, direction or Enum.EasingDirection.Out
    ), props)
    t:Play()
    return t
end

-- Иконки рисуются из рамок на сетке 24x24, поэтому не зависят от шрифта
local function Icon(parent, size, position, color, thickness)
    local box = New("Frame", parent, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = position,
        Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1
    })
    local k = size / 24
    local function Path(points, closed)
        local count = closed and #points or #points - 1
        for i = 1, count do
            local a, b = points[i], points[i % #points + 1]
            local dx, dy = b[1] - a[1], b[2] - a[2]
            local length = math.sqrt(dx * dx + dy * dy) * k + thickness * 0.6
            New("Frame", box, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale((a[1] + b[1]) / 48, (a[2] + b[2]) / 48),
                Size = UDim2.fromScale(length / size, thickness / size),
                Rotation = math.deg(math.atan2(dy, dx)),
                BackgroundColor3 = color, BorderSizePixel = 0
            })
        end
    end
    local function Circle(x, y, r)
        local c = New("Frame", box, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x / 24, y / 24),
            Size = UDim2.fromScale(r / 12, r / 12), BackgroundTransparency = 1
        })
        New("UICorner", c, {CornerRadius = UDim.new(1, 0)})
        New("UIStroke", c, {Color = color, Thickness = thickness}):SetAttribute("Icon", true)
    end
    return box, Path, Circle
end

local Gui = New("ScreenGui", PlayerGui, {
    Name = "FrutyHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 2147483647
})

-- Шрифт Inter на всех надписях хаба
local INTER = "rbxassetid://12187365364"
local buttonsLocked = false
local buttonTextSize = 14
local uiLang = "en" -- язык интерфейса (уведомления настраиваются отдельно)
Gui.DescendantAdded:Connect(function(obj)
    if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
        local weight = obj.Font == Enum.Font.GothamBold
            and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium
        obj.FontFace = Font.new(INTER, weight)
    end
end)

-- Уведомления как на айфоне: сама кнопка открытия расширяется и показывает текст
local Open -- создаётся ниже
local notice, noticeId = nil, 0
local noticeText, noticeClosing = nil, false
local noticeTitle, noticeLabel, noticeIcon
local NormalSize = UDim2.fromOffset(180, 44)

local function ResetNotify()
    noticeId += 1
    if notice then notice:Destroy() notice = nil end
    noticeText, noticeClosing = nil, false
    if Open then Open.Size = NormalSize end
end

local function NoticeMessage(parent, message, y)
    return New("TextLabel", parent, {
        Position = UDim2.fromOffset(50, y), Size = UDim2.new(1, -62, 0, 17),
        BackgroundTransparency = 1, Text = message, TextColor3 = Color3.new(1, 1, 1),
        TextSize = 11, Font = Enum.Font.GothamMedium,
        TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left
    })
end

local function NoticeStar(parent, color)
    local box, Path = Icon(parent, 22, UDim2.new(0, 28, 0.5, 0), color, 1.6)
    Path({{12, 2}, {14.5, 9.5}, {22, 12}, {14.5, 14.5}, {12, 22}, {9.5, 14.5}, {2, 12}, {9.5, 9.5}}, true)
    return box
end

local function IslandNotify(message, isError)
    if not Open then return end
    -- такое же уведомление уже на экране: не повторяем
    if notice and not noticeClosing and noticeText == message then return end

    noticeId += 1
    local id = noticeId
    local color = isError and Color3.fromRGB(255, 80, 70) or Orange

    if notice then
        -- кнопка уже раскрыта: старый текст уезжает вверх, новый выезжает снизу
        local old = noticeLabel
        Tween(old, 0.18, {Position = UDim2.fromOffset(50, 17), TextTransparency = 1})
        task.delay(0.2, function() old:Destroy() end)

        noticeLabel = NoticeMessage(notice, message, 43)
        noticeLabel.TextTransparency = 1
        Tween(noticeLabel, 0.3, {Position = UDim2.fromOffset(50, 29), TextTransparency = 0})

        Tween(noticeTitle, 0.2, {TextColor3 = color})
        noticeIcon:Destroy()
        noticeIcon = NoticeStar(notice, color)
    else
        local content = New("CanvasGroup", Open, {
            Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 14, 14),
            BorderSizePixel = 0, GroupTransparency = 1, ZIndex = 10
        })
        notice = content
        Corner(content, 30)
        noticeIcon = NoticeStar(content, color)
        noticeTitle = New("TextLabel", content, {
            Position = UDim2.fromOffset(50, 10), Size = UDim2.new(1, -62, 0, 17),
            BackgroundTransparency = 1, Text = "FrutyHub", TextColor3 = color,
            TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left
        })
        noticeLabel = NoticeMessage(content, message, 29)
    end
    noticeText, noticeClosing = message, false

    Open.Visible = true -- если меню открыто, кнопка появится на время уведомления
    Tween(Open, 0.4, {Size = UDim2.fromOffset(264, 56)}, Enum.EasingStyle.Back)
    Tween(notice, 0.25, {GroupTransparency = 0})
    task.delay(2.5, function()
        if id ~= noticeId then return end
        noticeClosing = true
        Tween(notice, 0.2, {GroupTransparency = 1})
        Tween(Open, 0.3, {Size = NormalSize})
        task.wait(0.3)
        if id ~= noticeId then return end
        notice:Destroy()
        notice, noticeText, noticeClosing = nil, nil, false
        local menu = Gui:FindFirstChild("MainMenu")
        Open.Visible = not (menu and menu.Visible)
    end)
end

-- обычное сообщение справа, над кнопкой прыжка
local NotifyArea = New("Frame", Gui, {
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -110),
    Size = UDim2.fromOffset(220, 170), BackgroundTransparency = 1, ZIndex = 60
})
New("UIListLayout", NotifyArea, {
    Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
    VerticalAlignment = Enum.VerticalAlignment.Bottom
})
local notifyOrder = 0
local function SideNotify(message, isError)
    local shown = {}
    for _, child in ipairs(NotifyArea:GetChildren()) do
        if child:IsA("Frame") then
            if child:GetAttribute("Message") == message then return end
            table.insert(shown, child)
        end
    end
    if #shown >= 3 then
        table.sort(shown, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
        shown[1]:Destroy()
    end

    notifyOrder += 1
    local holder = New("Frame", NotifyArea, {
        Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, LayoutOrder = notifyOrder
    })
    holder:SetAttribute("Message", message)
    local card = New("Frame", holder, {
        Position = UDim2.fromOffset(250, 0), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(20, 14, 14), BorderSizePixel = 0
    })
    Corner(card, 16)
    local color = isError and Color3.fromRGB(255, 80, 70) or Orange
    New("UIStroke", card, {Color = color, Thickness = 1.5})
    New("TextLabel", card, {
        Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 16),
        BackgroundTransparency = 1, Text = "FrutyHub", TextColor3 = color,
        TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left
    })
    New("TextLabel", card, {
        Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -28, 0, 16),
        BackgroundTransparency = 1, Text = message, TextColor3 = Color3.new(1, 1, 1),
        TextSize = 11, Font = Enum.Font.GothamMedium,
        TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left
    })
    Tween(card, 0.35, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Back)
    task.delay(3, function()
        if not card.Parent then return end
        holder:SetAttribute("Message", nil)
        Tween(card, 0.25, {Position = UDim2.fromOffset(250, 0)},
            Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        task.wait(0.25)
        holder:Destroy()
    end)
end

local notifyStyle = "island"
local language = "en"
local function T(ru, en) return language == "ru" and ru or en end
local notifyEnabled = true
local function Notify(message, isError)
    if not notifyEnabled then return end
    if notifyStyle == "island" then
        IslandNotify(message, isError)
    else
        SideNotify(message, isError)
    end
end

local resizing = false
local resizeDots = {}
local function Drag(obj, handle, lockable)
    local active, start, origin, lastInput
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            if lockable and buttonsLocked then return end
            active, start, origin = true, input.Position, obj.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then active = false end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then
            lastInput = input
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if active and input == lastInput and not (lockable and resizing) then
            local d = input.Position - start
            obj.Position = UDim2.new(
                origin.X.Scale, origin.X.Offset + d.X,
                origin.Y.Scale, origin.Y.Offset + d.Y
            )
        end
    end)
end

-- оранжевый кружок снизу справа: тянешь и меняешь размер кнопки
local function MakeResizable(button)
    local scale = New("UIScale", button, {Scale = 1})
    local dot = New("TextButton", button, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -7, 1, -5),
        Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Orange,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 30
    })
    Corner(dot, 9)
    New("UIStroke", dot, {Color = Color3.new(1, 1, 1), Thickness = 1})
    table.insert(resizeDots, dot)

    local active, start, startScale
    dot.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
        active, resizing = input, true
        start, startScale = input.Position, scale.Scale
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                active, resizing = nil, false
            end
        end)
    end)
    UIS.InputChanged:Connect(function(input)
        if not active then return end
        local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if input ~= active and not mouse then return end
        local d = input.Position - start
        scale.Scale = math.clamp(startScale + (d.X + d.Y) / 160, 0.6, 1.7)
    end)
    return scale
end

-- Floating open button
Open = New("TextButton", Gui, {
    Name = "OpenButton", ZIndex = 50, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(180, 44),
    Position = UDim2.new(0.5, 0, 0, 8),
    BackgroundColor3 = Color3.fromRGB(20, 14, 14), BackgroundTransparency = 0.1,
    BorderSizePixel = 0, Text = "", AutoButtonColor = false
})
Corner(Open, 30)
New("UIStroke", Open, {
    Color = Orange, Thickness = 2.35,
    ApplyStrokeMode = Enum.ApplyStrokeMode.Border
})

do -- содержимое кнопки открытия
    -- кнопка перемещения (слева)
    local MoveHandle = New("TextButton", Open, {
        Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false
    })

    local _, Path = Icon(MoveHandle, 17, UDim2.fromScale(0.5, 0.5), Orange, 1.3)
    Path({{12, 2}, {12, 22}})
    Path({{2, 12}, {22, 12}})
    Path({{9, 5}, {12, 2}, {15, 5}})
    Path({{9, 19}, {12, 22}, {15, 19}})
    Path({{5, 9}, {2, 12}, {5, 15}})
    Path({{19, 9}, {22, 12}, {19, 15}})

    -- разделитель
    New("Frame", Open, {
        Position = UDim2.fromOffset(45, 0), Size = UDim2.new(0, 1, 1, 0),
        BackgroundColor3 = Color3.fromRGB(80, 65, 60), BorderSizePixel = 0
    })

    -- звезда, такая же как в меню
    local _, StarPath, StarCircle = Icon(Open, 20, UDim2.fromOffset(66, 22), Orange, 1.6)
    StarPath({{11, 3}, {13.5, 10.5}, {20, 13}, {13.5, 15.5}, {11, 22}, {8.5, 15.5}, {2, 13}, {8.5, 10.5}}, true)
    StarPath({{20, 1}, {20, 7}})
    StarPath({{17, 4}, {23, 4}})
    StarCircle(4, 21, 1.8)

    -- название без обводки
    New("TextLabel", Open, {
        Position = UDim2.fromOffset(79, 0), Size = UDim2.new(1, -87, 1, 0),
        BackgroundTransparency = 1, Text = "FrutyHub",
        TextColor3 = Color3.new(1, 1, 1), TextSize = 17,
        Font = Enum.Font.GothamMedium
    })

    Drag(Open, MoveHandle)
end

-- Main window
local Menu = New("Frame", Gui, {
    Name = "MainMenu", AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(598, 470),
    BackgroundColor3 = Color3.fromRGB(10, 4, 4), BackgroundTransparency = 0.03,
    BorderSizePixel = 0, Visible = false, ClipsDescendants = true
})
Corner(Menu, 18)
New("UIStroke", Menu, {Color = Orange, Thickness = 2})
local Scale = New("UIScale", Menu, {Scale = 1})
local function FitScale()
    local view = workspace.CurrentCamera.ViewportSize
    return math.min(view.X * 0.8 / 598, view.Y * 0.86 / 470)
end

local Header = New("Frame", Menu, {Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1})
do
    local _, Path, Circle = Icon(Header, 20, UDim2.fromOffset(24, 22), Orange, 1.6)
    Path({{11, 3}, {13.5, 10.5}, {20, 13}, {13.5, 15.5}, {11, 22}, {8.5, 15.5}, {2, 13}, {8.5, 10.5}}, true)
    Path({{20, 1}, {20, 7}})
    Path({{17, 4}, {23, 4}})
    Circle(4, 21, 1.8)
end
New("TextLabel", Header, {
    Position = UDim2.fromOffset(50, 9), Size = UDim2.fromOffset(200, 16),
    BackgroundTransparency = 1, Text = "FrutyHub", TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left
})
local ServerOnline = New("TextLabel", Header, {
    Position = UDim2.fromOffset(50, 25), Size = UDim2.fromOffset(200, 12),
    BackgroundTransparency = 1, Text = "Online: ...",
    TextColor3 = Color3.fromRGB(125, 110, 110), TextSize = 9,
    Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
})
local function UpdateServerOnline()
    ServerOnline.Text = (uiLang == "ru" and "Онлайн: " or "Online: ") .. #Players:GetPlayers() .. "/" .. Players.MaxPlayers
end
UpdateServerOnline()
Players.PlayerAdded:Connect(UpdateServerOnline)
Players.PlayerRemoving:Connect(UpdateServerOnline)
Drag(Menu, Header)

local Stats = game:GetService("Stats")
local PerfLabel = New("TextLabel", Header, {
    Position = UDim2.fromOffset(200, 0), Size = UDim2.new(0, 220, 1, 0),
    BackgroundTransparency = 1, Text = "FPS: ...   Ping: ...",
    TextColor3 = Color3.fromRGB(170, 155, 155), TextSize = 11,
    Font = Enum.Font.GothamMedium
})
local frames, elapsed = 0, 0
local perfConnection
perfConnection = RunService.RenderStepped:Connect(function(dt)
    if not PerfLabel.Parent then perfConnection:Disconnect() return end
    frames += 1
    elapsed += dt
    if elapsed < 0.5 then return end
    local ok, ping = pcall(function()
        return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    PerfLabel.Text = "FPS: " .. math.floor(frames / elapsed + 0.5)
        .. "   Ping: " .. (ok and math.floor(ping + 0.5) .. " ms" or "?")
    frames, elapsed = 0, 0
end)

local function HeaderButton(x)
    local button = New("TextButton", Header, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, x, 0, 22),
        Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1,
        Text = "", AutoButtonColor = false
    })
    local _, Path = Icon(button, 16, UDim2.fromScale(0.5, 0.5), Orange, 1.4)
    return button, Path
end
local Minimize, MinimizePath = HeaderButton(-99)
MinimizePath({{4, 12}, {20, 12}})
local Fullscreen, FullPath = HeaderButton(-60)
FullPath({{3, 8}, {3, 3}, {8, 3}})
FullPath({{16, 3}, {21, 3}, {21, 8}})
FullPath({{21, 16}, {21, 21}, {16, 21}})
FullPath({{8, 21}, {3, 21}, {3, 16}})
local Close, ClosePath = HeaderButton(-22)
ClosePath({{5, 5}, {19, 19}})
ClosePath({{19, 5}, {5, 19}})

-- Sidebar
local Gray = Color3.fromRGB(150, 140, 140)
local Sidebar = New("Frame", Menu, {
    Position = UDim2.fromOffset(6, 45), Size = UDim2.new(0, 165, 1, -51),
    BackgroundTransparency = 1, BorderSizePixel = 0
})
local SearchFrame = New("Frame", Sidebar, {
    Size = UDim2.new(1, 0, 0, 33), BackgroundColor3 = Color3.fromRGB(37, 32, 33),
    BorderSizePixel = 0
})
Corner(SearchFrame, 17)
do
    local _, Path, Circle = Icon(SearchFrame, 17, UDim2.fromOffset(19, 16), Orange, 1.4)
    Circle(11, 11, 7.5)
    Path({{16.5, 16.5}, {21, 21}})
end
local SearchInput = New("TextBox", SearchFrame, {
    Position = UDim2.fromOffset(35, 0), Size = UDim2.new(1, -40, 1, 0),
    BackgroundTransparency = 1, PlaceholderText = "Search",
    PlaceholderColor3 = Color3.fromRGB(115, 108, 110), Text = "",
    TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamMedium,
    ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left
})
New("TextLabel", Sidebar, {
    Position = UDim2.fromOffset(10, 48), Size = UDim2.fromOffset(110, 16),
    BackgroundTransparency = 1, Text = "FrutyHub",
    TextColor3 = Color3.fromRGB(90, 80, 82), TextSize = 11,
    Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left
})
local Arrow = New("TextButton", Sidebar, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(153, 56),
    Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, Text = ""
})
local ArrowIcon, ArrowPath = Icon(Arrow, 14, UDim2.fromScale(0.5, 0.5), Orange, 1.4)
ArrowPath({{5, 15}, {12, 8}, {19, 15}})

-- CanvasGroup обрезает и плавно растворяет вкладки вместе с иконками
local TabHolder = New("CanvasGroup", Sidebar, {
    Position = UDim2.fromOffset(0, 73), Size = UDim2.new(1, 0, 0, 210),
    BackgroundTransparency = 1, BorderSizePixel = 0
})
local function MakeNavButton(text, y)
    local b = New("TextButton", TabHolder, {
        Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = Color3.fromRGB(30, 20, 18), BackgroundTransparency = 1,
        BorderSizePixel = 0, Text = "", AutoButtonColor = false
    })
    Corner(b, 15)
    local label = New("TextLabel", b, {
        Position = UDim2.fromOffset(31, 0), Size = UDim2.new(1, -36, 1, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = Gray,
        TextSize = 11, Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    local _, Path, Circle = Icon(b, 14, UDim2.fromOffset(16, 15), Orange, 1.3)
    return b, label, Path, Circle
end
local NotifyTab, NotifyText, BellPath = MakeNavButton("Notify", 108)
BellPath({{4, 17}, {6, 14}, {6, 9}, {8, 5}, {12, 3}, {16, 5}, {18, 9}, {18, 14}, {20, 17}}, true)
BellPath({{10, 21}, {14, 21}})
local ButtonsTab, ButtonsText, TapPath, TapCircle = MakeNavButton("Buttons", 144)
TapPath({{3, 6}, {6, 3}, {18, 3}, {21, 6}, {21, 18}, {18, 21}, {6, 21}, {3, 18}}, true)
TapCircle(12, 12, 4)
local SettingsTab, SettingsText, GearPath, GearCircle = MakeNavButton("Settings", 180)
GearCircle(12, 12, 3.5)
GearPath({{10, 2}, {14, 2}, {15, 5}, {17, 6}, {20, 5}, {22, 9}, {20, 11}, {20, 13}, {22, 15}, {20, 19}, {17, 18}, {15, 19}, {14, 22}, {10, 22}, {9, 19}, {7, 18}, {4, 19}, {2, 15}, {4, 13}, {4, 11}, {2, 9}, {4, 5}, {7, 6}, {9, 5}}, true)
local Main, MainText, MainPath = MakeNavButton("Main", 0)
MainPath({{13, 2}, {4, 14}, {12, 14}, {11, 22}, {20, 10}, {12, 10}}, true)
local ESPButton, ESPText, EyePath, EyeCircle = MakeNavButton("Visuals", 36)
EyePath({{2, 12}, {5, 7.5}, {9, 5.5}, {15, 5.5}, {19, 7.5}, {22, 12}, {19, 16.5}, {15, 18.5}, {9, 18.5}, {5, 16.5}}, true)
EyeCircle(12, 12, 3)
local PlayerButton, PlayerText, UserPath, UserCircle = MakeNavButton("Player", 72)
UserPath({{4, 21}, {5, 17}, {8, 15}, {16, 15}, {19, 17}, {20, 21}})
UserCircle(12, 7, 4)

-- Content pages
local Content = New("Frame", Menu, {
    Name = "MainContent", Position = UDim2.fromOffset(177, 45),
    Size = UDim2.new(1, -183, 1, -51),
    BackgroundColor3 = Color3.fromRGB(22, 16, 16), BorderSizePixel = 0
})
Corner(Content, 9)
local function MakePage(name, visible)
    return New("Frame", Content, {
        Name = name, Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Visible = visible
    })
end
local MainPage = New("ScrollingFrame", Content, {
    Name = "MainPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Orange,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
})
local PlayerPage = MakePage("PlayerPage", false)
local NotifyPage = MakePage("NotifyPage", false)
local ButtonsPage = MakePage("ButtonsPage", false)
local SettingsPage = MakePage("SettingsPage", false)
local CustomPage = New("ScrollingFrame", Content, {
    Name = "CustomPage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    Visible = false, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Orange,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
})

local function PageTitle(parent, text)
    New("TextLabel", parent, {
        Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 25),
        BackgroundTransparency = 1, Text = text, TextColor3 = Orange,
        TextSize = 15, Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left
    })
end
PageTitle(MainPage, "Main")
PageTitle(PlayerPage, "Player List")
PageTitle(NotifyPage, "Notifications")
PageTitle(ButtonsPage, "Buttons")
PageTitle(SettingsPage, "Settings")

local function SelectPage(page)
    MainPage.Visible = page == "Main"
    PlayerPage.Visible = page == "Player"
    NotifyPage.Visible = page == "Notify"
    ButtonsPage.Visible = page == "Buttons"
    CustomPage.Visible = page == "ESP"
    SettingsPage.Visible = page == "Settings"
    for name, item in pairs({Main = {Main, MainText}, ESP = {ESPButton, ESPText}, Player = {PlayerButton, PlayerText}, Notify = {NotifyTab, NotifyText}, Buttons = {ButtonsTab, ButtonsText}, Settings = {SettingsTab, SettingsText}}) do
        item[1].BackgroundTransparency = page == name and 0 or 1
        item[2].TextColor3 = page == name and Color3.new(1, 1, 1) or Gray
    end
end
Main.Activated:Connect(function() SelectPage("Main") end)
PlayerButton.Activated:Connect(function() SelectPage("Player") end)
NotifyTab.Activated:Connect(function() SelectPage("Notify") end)
SelectPage("Main")

-- iOS-style toggle helper
local function CreateIPhoneToggle(parent, text, y, callback, default)
    local Row = New("Frame", parent, {
        Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, 42),
        BackgroundColor3 = Color3.fromRGB(38, 29, 29),
        BackgroundTransparency = 0.1, BorderSizePixel = 0
    })
    Corner(Row, 21)
    New("TextLabel", Row, {
        Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -81, 1, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = Color3.fromRGB(240, 235, 235),
        TextSize = 12, Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    local Switch = New("TextButton", Row, {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(45, 25), BackgroundColor3 = Color3.fromRGB(75, 75, 80),
        BorderSizePixel = 0, Text = "", AutoButtonColor = false
    })
    Corner(Switch, 20)
    local Knob = New("Frame", Switch, {
        Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(19, 19),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0
    })
    Corner(Knob, 20)
    local enabled = default == true
    if enabled then
        Switch.BackgroundColor3 = Color3.fromRGB(0, 122, 255)
        Knob.Position = UDim2.new(1, -22, 0, 3)
    end
    Switch.Activated:Connect(function()
        enabled = not enabled
        Tween(Switch, 0.2, {BackgroundColor3 = enabled and Color3.fromRGB(0, 122, 255) or Color3.fromRGB(75, 75, 80)})
        Tween(Knob, 0.2, {Position = enabled and UDim2.new(1, -22, 0, 3) or UDim2.fromOffset(3, 3)})
        callback(enabled)
    end)
    return Row
end

ButtonsTab.Activated:Connect(function() SelectPage("Buttons") end)
ESPButton.Activated:Connect(function() SelectPage("ESP") end)
SettingsTab.Activated:Connect(function() SelectPage("Settings") end)
CreateIPhoneToggle(ButtonsPage, "Lock Buttons", 48, function(value)
    buttonsLocked = value
    for _, dot in ipairs(resizeDots) do dot.Visible = not value end
    Notify(value and T("Кнопки зафиксированы", "Buttons locked")
        or T("Кнопки разблокированы", "Buttons unlocked"))
end)

do -- настройки уведомлений
    CreateIPhoneToggle(NotifyPage, "Notifications", 48, function(value)
        notifyEnabled = value
        if value then
            ResetNotify()
            Open.Visible = false
            Notify(T("Уведомления включены", "Notifications enabled"))
        else
            ResetNotify()
            Open.Visible = false
            for _, child in ipairs(NotifyArea:GetChildren()) do
                if child:IsA("Frame") then child:Destroy() end
            end
        end
    end, true)

    CreateIPhoneToggle(NotifyPage, "Side Notifications", 96, function(value)
        ResetNotify()
        Open.Visible = false -- мы в меню, кнопка должна быть скрыта
        notifyStyle = value and "side" or "island"
        Notify(value and T("Сообщения справа включены", "Side notifications enabled")
            or T("Dynamic Island включён", "Dynamic Island enabled"))
    end)

    local row = New("Frame", NotifyPage, {
        Position = UDim2.fromOffset(12, 144), Size = UDim2.new(1, -24, 0, 42),
        BackgroundColor3 = Color3.fromRGB(38, 29, 29),
        BackgroundTransparency = 0.1, BorderSizePixel = 0
    })
    Corner(row, 21)
    New("TextLabel", row, {
        Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -190, 1, 0),
        BackgroundTransparency = 1, Text = "Language",
        TextColor3 = Color3.fromRGB(240, 235, 235), TextSize = 12,
        Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
    })
    local buttons = {}
    local function Paint()
        for code, button in pairs(buttons) do
            Tween(button, 0.2, {BackgroundColor3 = code == language
                and Orange or Color3.fromRGB(75, 75, 80)})
        end
    end
    local function LanguageButton(code, text, x)
        local button = New("TextButton", row, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0),
            Size = UDim2.fromOffset(74, 27), BorderSizePixel = 0, Text = text,
            BackgroundColor3 = Color3.fromRGB(75, 75, 80),
            TextColor3 = Color3.new(1, 1, 1), TextSize = 11,
            Font = Enum.Font.GothamBold, AutoButtonColor = false
        })
        Corner(button, 14)
        buttons[code] = button
        button.Activated:Connect(function()
            language = code
            Paint()
            Notify(T("Язык уведомлений: русский", "Notification language: English"))
        end)
    end
    LanguageButton("en", "English", -88)
    LanguageButton("ru", "Русский", -8)
    Paint()
end

-- Anti Fling card (local collision-property protection)
local AntiFlingEnabled = false
local OriginalCollision = {}
local AntiFlingCard = New("Frame", MainPage, {
    Position = UDim2.fromOffset(12, 42), Size = UDim2.new(1, -24, 0, 46),
    BackgroundColor3 = Color3.fromRGB(38, 29, 29),
    BackgroundTransparency = 0.1, BorderSizePixel = 0
})
Corner(AntiFlingCard, 23)
New("TextLabel", AntiFlingCard, {
    Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -81, 1, 0),
    BackgroundTransparency = 1, Text = "Anti Fling", TextColor3 = Orange,
    TextSize = 14, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left
})
local AntiSwitch = New("TextButton", AntiFlingCard, {
    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
    Size = UDim2.fromOffset(45, 25), BackgroundColor3 = Color3.fromRGB(75, 75, 80),
    BorderSizePixel = 0, Text = "", AutoButtonColor = false
})
Corner(AntiSwitch, 20)
local AntiKnob = New("Frame", AntiSwitch, {
    Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(19, 19),
    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0
})
Corner(AntiKnob, 20)

local function RestoreCollision()
    for part, oldCollision in pairs(OriginalCollision) do
        if part and part.Parent then part.CanCollide = oldCollision end
    end
    table.clear(OriginalCollision)
end
local function SetAntiFling(value)
    AntiFlingEnabled = value
    Tween(AntiSwitch, 0.2, {BackgroundColor3 = value and Color3.fromRGB(0, 122, 255) or Color3.fromRGB(75, 75, 80)})
    Tween(AntiKnob, 0.2, {Position = value and UDim2.new(1, -22, 0, 3) or UDim2.fromOffset(3, 3)})
    if not value then RestoreCollision() end
    Notify(value and T("Anti Fling включён", "Anti Fling enabled")
        or T("Anti Fling выключен", "Anti Fling disabled"))
end
AntiSwitch.Activated:Connect(function() SetAntiFling(not AntiFlingEnabled) end)

RunService.Stepped:Connect(function()
    if not AntiFlingEnabled then return end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            for _, part in ipairs(player.Character:GetDescendants()) do
                if part:IsA("BasePart")
                and not part:FindFirstAncestorOfClass("Accessory")
                and not part:FindFirstAncestorOfClass("Tool") then
                    if OriginalCollision[part] == nil then OriginalCollision[part] = part.CanCollide end
                    part.CanCollide = false
                end
            end
        end
    end
end)
Players.PlayerRemoving:Connect(function(player)
    if player.Character then
        for part, oldCollision in pairs(OriginalCollision) do
            if part:IsDescendantOf(player.Character) then
                if part.Parent then part.CanCollide = oldCollision end
                OriginalCollision[part] = nil
            end
        end
    end
end)

-- PLAYER PAGE: live list
local PlayerList = New("ScrollingFrame", PlayerPage, {
    Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 1, -48),
    BackgroundColor3 = Color3.fromRGB(25, 19, 19), BorderSizePixel = 0,
    ScrollBarThickness = 3, ScrollBarImageColor3 = Orange,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y
})
Corner(PlayerList, 20)
New("UIPadding", PlayerList, {
    PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7),
    PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7)
})
New("UIListLayout", PlayerList, {
    Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.Name
})

local teleporting = false
local function VisitPlayer(player)
    if teleporting or player == LocalPlayer then return end
    local character = LocalPlayer.Character
    local targetRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not character or not character:FindFirstChild("HumanoidRootPart") or not targetRoot then return end

    teleporting = true
    Notify(T("Телепорт к ", "Teleporting to ") .. player.Name)
    local origin = character:GetPivot()
    character:PivotTo(targetRoot.CFrame * CFrame.new(0, 0, 3)) -- чуть позади игрока
    task.wait(1)
    local root = character:FindFirstChild("HumanoidRootPart")
    if character.Parent and root then
        character:PivotTo(origin)
        root.AssemblyLinearVelocity = Vector3.zero
    end
    teleporting = false
end

local function RefreshPlayerList()
    for _, child in ipairs(PlayerList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    local currentPlayers = Players:GetPlayers()
    table.sort(currentPlayers, function(a, b) return string.lower(a.Name) < string.lower(b.Name) end)
    for _, player in ipairs(currentPlayers) do
        local Row = New("Frame", PlayerList, {
            Name = "Player_" .. player.UserId,
            Size = UDim2.new(1, -4, 0, 38),
            BackgroundColor3 = Color3.fromRGB(42, 31, 31), BorderSizePixel = 0
        })
        Corner(Row, 19)
        New("TextLabel", Row, {
            Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -92, 1, 0),
            BackgroundTransparency = 1, Text = player.Name,
            TextColor3 = Color3.new(1, 1, 1), TextSize = 11,
            Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
        })
        local SelectButton = New("TextButton", Row, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -5, 0.5, 0),
            Size = UDim2.fromOffset(65, 27), BackgroundColor3 = Orange,
            BorderSizePixel = 0, Text = "Select", TextColor3 = Color3.new(1, 1, 1),
            TextSize = 10, Font = Enum.Font.GothamBold, AutoButtonColor = false
        })
        Corner(SelectButton, 14)
        SelectButton.Activated:Connect(function() VisitPlayer(player) end)
    end
end
RefreshPlayerList()
Players.PlayerAdded:Connect(RefreshPlayerList)
Players.PlayerRemoving:Connect(RefreshPlayerList)

-- Sidebar collapse + search
local collapsed = false
local function UpdateTabs()
    local query = string.lower(SearchInput.Text)
    local y = 0
    for _, item in ipairs({{Main, "main"}, {ESPButton, "visuals"}, {PlayerButton, "player"}, {NotifyTab, "notify"}, {ButtonsTab, "buttons"}, {SettingsTab, "settings"}}) do
        local show = string.find(item[2], query, 1, true) ~= nil
            or string.find(item[1]:FindFirstChildOfClass("TextLabel").Text, SearchInput.Text, 1, true) ~= nil
        item[1].Visible = show
        if show then
            item[1].Position = UDim2.fromOffset(0, y)
            y += 36
        end
    end
    Tween(TabHolder, 0.3, {
        Size = UDim2.new(1, 0, 0, collapsed and 0 or math.max(y - 6, 0)),
        GroupTransparency = collapsed and 1 or 0
    })
end
Arrow.Activated:Connect(function()
    collapsed = not collapsed
    Tween(ArrowIcon, 0.3, {Rotation = collapsed and 180 or 0})
    UpdateTabs()
end)
SearchInput:GetPropertyChangedSignal("Text"):Connect(UpdateTabs)

-- Open/close menu
local menuOpen, animating = false, false
-- меню вылетает из кнопки открытия и убирается обратно в неё
local function ButtonCenter()
    local p = Open.Position
    return UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + 22)
end
local function ShowMenu()
    if animating then return end
    animating, menuOpen = true, true
    ResetNotify()
    Open.Visible = false
    Menu.Position = ButtonCenter()
    Scale.Scale = 0.05
    Menu.Visible = true
    Tween(Menu, 0.4, {Position = UDim2.fromScale(0.5, 0.5)})
    Tween(Scale, 0.4, {Scale = FitScale()}, Enum.EasingStyle.Back).Completed:Wait()
    animating = false
end
local function HideMenu()
    if animating or not menuOpen then return end
    animating, menuOpen = true, false
    SearchInput:ReleaseFocus()
    Tween(Menu, 0.3, {Position = ButtonCenter()}, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
    Tween(Scale, 0.3, {Scale = 0.05}, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
    Menu.Visible = false
    Open.Visible = true
    animating = false
end
Open.Activated:Connect(function()
    if menuOpen then HideMenu() else ShowMenu() end
end)
Minimize.Activated:Connect(HideMenu)

-- Fullscreen
local fullscreen = false
Fullscreen.Activated:Connect(function()
    fullscreen = not fullscreen
    local view, k = workspace.CurrentCamera.ViewportSize, FitScale()
    Menu.Position = UDim2.fromScale(0.5, 0.5)
    Tween(Menu, 0.2, {Size = fullscreen
        and UDim2.fromOffset(view.X * 0.97 / k, view.Y * 0.94 / k)
        or UDim2.fromOffset(598, 470)})
end)

-- Close confirmation (затемняет только само меню)
local Dim = New("TextButton", Menu, {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", Visible = false,
    AutoButtonColor = false, ZIndex = 19
})
Corner(Dim, 18)
-- TextButton, чтобы нажатие по самому окну не попадало на затемнение
local Confirm = New("TextButton", Menu, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(272, 128), BackgroundColor3 = Color3.fromRGB(62, 32, 10),
    BorderSizePixel = 0, Text = "", Visible = false,
    AutoButtonColor = false, ZIndex = 20
})
Corner(Confirm, 26)
local ConfirmScale = New("UIScale", Confirm, {Scale = 1})
New("TextLabel", Confirm, {
    Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 20),
    BackgroundTransparency = 1, Text = "Close Window",
    TextColor3 = Color3.new(1, 1, 1), TextSize = 15,
    Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left
})
New("TextLabel", Confirm, {
    Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 0, 34),
    BackgroundTransparency = 1,
    Text = "Do you want to close this window? You will not be able to open it again.",
    TextColor3 = Color3.fromRGB(190, 165, 145), TextSize = 12, TextWrapped = true,
    Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top
})
local function ConfirmButton(text, x, color)
    local b = New("TextButton", Confirm, {
        Position = UDim2.fromOffset(x, 88), Size = UDim2.fromOffset(123, 30),
        BackgroundColor3 = color, BorderSizePixel = 0, Text = text,
        TextColor3 = Color3.new(1, 1, 1), TextSize = 12,
        Font = Enum.Font.GothamBold, AutoButtonColor = false
    })
    Corner(b, 15)
    return b
end
local No = ConfirmButton("Cancel", 10, Color3.fromRGB(82, 48, 24))
local Yes = ConfirmButton("Close Window", 139, Color3.fromRGB(176, 90, 18))
local warningBusy = false
local function ShowWarning()
    if warningBusy then return end
    warningBusy = true
    SearchInput:ReleaseFocus()
    Dim.Visible, Confirm.Visible = true, true
    ConfirmScale.Scale = 0.85
    Tween(Dim, 0.2, {BackgroundTransparency = 0.4})
    Tween(ConfirmScale, 0.2, {Scale = 1}).Completed:Wait()
    warningBusy = false
end
local function HideWarning()
    if warningBusy then return end
    warningBusy = true
    Tween(Dim, 0.15, {BackgroundTransparency = 1})
    Tween(ConfirmScale, 0.15, {Scale = 0.85}).Completed:Wait()
    Confirm.Visible, Dim.Visible = false, false
    warningBusy = false
end
Close.Activated:Connect(ShowWarning)
No.Activated:Connect(HideWarning)
Dim.Activated:Connect(HideWarning)
Yes.Activated:Connect(function()
    RestoreCollision()
    Gui:Destroy()
end)

-- BOMB LOADER
do
    local Debris = game:GetService("Debris")
    local Config = {Loaded = false, Cooldown = 3, Amount = 1, JumpPower = 65}
    local TOOL_PREFIX = "FuseBomb_"
    local MESH_ID = "rbxassetid://104516854"
    local TEXTURE_ID = "rbxassetid://111999858263148"
    local ICON_ID = "http://www.roblox.com/Thumbs/Asset.ashx?format=png&width=250&height=250&assetId=70754337097792"
    local BOMB_SCALE = 1.5
    local GOLD_GRIP = CFrame.new(-0.60, 0.05, -0.46) * CFrame.Angles(0.5, math.rad(200), 0)

    local function BuildGoldBomb()
        local part = New("Part", nil, {
            Name = "Handle", Size = Vector3.new(1.6, 0.7, 1.3) * BOMB_SCALE,
            Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic,
            CanCollide = true, Anchored = false
        })
        New("SpecialMesh", part, {
            MeshType = Enum.MeshType.FileMesh, MeshId = MESH_ID, TextureId = TEXTURE_ID,
            Scale = Vector3.new(BOMB_SCALE, BOMB_SCALE, BOMB_SCALE)
        })
        return part
    end

    local function AddWarningImage(bomb)
        local billboard = New("BillboardGui", bomb, {
            Name = "BombWarning", Adornee = bomb, Size = UDim2.fromOffset(55, 55),
            StudsOffset = Vector3.new(0, 0.25, 0), LightInfluence = 0, MaxDistance = math.huge
        })
        New("ImageLabel", billboard, {
            BackgroundTransparency = 1, Size = UDim2.fromOffset(55, 55),
            Image = "rbxassetid://104564194", ScaleType = Enum.ScaleType.Fit
        })
        task.spawn(function()
            local started = os.clock()
            while bomb.Parent do
                billboard.Enabled = not billboard.Enabled
                task.wait(os.clock() - started >= 1.5 and 0.1 or 0.3)
            end
        end)
    end

    local function MakeConfetti(position)
        local part = New("Part", workspace, {
            Name = "ConfettiBurst", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1,
            Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false,
            Position = position
        })
        local colors = {
            Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 220, 60), Color3.fromRGB(80, 255, 120),
            Color3.fromRGB(80, 180, 255), Color3.fromRGB(220, 80, 255), Color3.new(1, 1, 1)
        }
        local points = {}
        for i, color in ipairs(colors) do
            points[i] = ColorSequenceKeypoint.new((i - 1) / 5, color)
        end
        local emitter = New("ParticleEmitter", part, {
            Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = 0,
            Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(16, 28), Drag = 1,
            Acceleration = Vector3.new(0, -10, 0), SpreadAngle = Vector2.new(180, 180),
            Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-500, 500),
            Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.26), NumberSequenceKeypoint.new(0.35, 0.22),
                NumberSequenceKeypoint.new(0.75, 0.14), NumberSequenceKeypoint.new(1, 0.02)
            }),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0),
                NumberSequenceKeypoint.new(1, 1)
            }),
            Color = ColorSequence.new(points)
        })
        emitter:Emit(350)
        Debris:AddItem(part, 5)
    end

    local function FindBombs()
        local found = {}
        for _, container in ipairs({LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character}) do
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and item.Name:match("^" .. TOOL_PREFIX) then
                    table.insert(found, item)
                end
            end
        end
        return found
    end

    local function ClearBombs()
        for _, tool in ipairs(FindBombs()) do tool:Destroy() end
    end

    -- у инструмента нет Activated, поэтому нажатия по экрану ничего не делают
    local function GiveBombs()
        ClearBombs()
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        if not backpack then return end
        for i = 1, Config.Amount do
            local tool = New("Tool", nil, {
                Name = TOOL_PREFIX .. i, RequiresHandle = true, CanBeDropped = false,
                TextureId = ICON_ID, Grip = GOLD_GRIP
            })
            BuildGoldBomb().Parent = tool
            tool:SetAttribute("Ready", true)
            tool.Parent = backpack
        end
    end

    -- твоя настоящая Fake Bomb из игры, если она уже есть в инвентаре
    local function FindOwnBomb()
        for _, container in ipairs({LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass("Backpack")}) do
            for _, item in ipairs(container:GetChildren()) do
                local name = string.lower(item.Name):gsub("[%s_]", "")
                if item:IsA("Tool") and (name == "fakebomb" or name == "goldbomb") then
                    return item
                end
            end
        end
    end

    -- кнопка на экране
    local Button = New("TextButton", Gui, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -195, 1, -65),
        Size = UDim2.fromOffset(70, 70), BackgroundColor3 = Color3.fromRGB(20, 14, 14),
        BackgroundTransparency = 0.15, BorderSizePixel = 0, Text = "BOMB\nJUMP",
        TextColor3 = Color3.new(1, 1, 1), TextSize = 14, Font = Enum.Font.GothamBold,
        AutoButtonColor = false, Visible = false, ZIndex = 0
    })
    Corner(Button, 18)
    New("UIStroke", Button, {Color = Orange, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})

    local pressedAt = Button.Position
    Button.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            pressedAt = Button.Position
        end
    end)
    Drag(Button, Button, true)
    MakeResizable(Button)

    local jumping = false
    Button.Activated:Connect(function()
        -- если кнопку перетаскивали, прыжок не нужен
        if math.abs(Button.Position.X.Offset - pressedAt.X.Offset) > 8
        or math.abs(Button.Position.Y.Offset - pressedAt.Y.Offset) > 8 then return end
        if jumping or not Config.Loaded then return end

        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not root or humanoid.Health <= 0 then return end

        local own = FindOwnBomb()
        if own then -- перезарядку и эффект делает сама игра
            jumping = true
            humanoid:EquipTool(own)
            task.wait(0.1)
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            task.wait(0.1)
            if own.Parent == character then own:Activate() end
            jumping = false
            return
        end

        local tool
        for _, item in ipairs(FindBombs()) do
            if item:GetAttribute("Ready") then tool = item break end
        end
        if not tool then
            Notify(T("Бомба перезаряжается", "Bomb is reloading"), true)
            return
        end

        jumping = true
        tool:SetAttribute("Ready", false)
        humanoid:EquipTool(tool)
        task.wait(0.1)

        humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        RunService.Heartbeat:Wait() -- иначе обычный прыжок перебивает высоту 65
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, Config.JumpPower, v.Z)

        local bomb = BuildGoldBomb()
        bomb.Name = "DroppedFuseBomb"
        bomb.CFrame = root.CFrame * CFrame.new(0, -2.5, -1)
        bomb.Parent = workspace
        AddWarningImage(bomb)
        local push = New("BodyVelocity", bomb, {
            MaxForce = Vector3.new(1e5, 1e5, 1e5),
            Velocity = root.CFrame.LookVector * 25 + Vector3.new(0, 10, 0)
        })
        Debris:AddItem(push, 0.1)

        local handle = tool:FindFirstChild("Handle")
        if handle then handle.Transparency = 1 end

        local fuse = Config.Cooldown
        tool:SetAttribute("Fuse", fuse)
        tool:SetAttribute("ReadyAt", os.clock() + fuse)
        task.delay(fuse, function()
            if bomb.Parent then
                local position = bomb.Position
                bomb:Destroy()
                MakeConfetti(position)
            end
            if handle then handle.Transparency = 0 end
            tool:SetAttribute("Ready", true)
        end)

        jumping = false -- бомба остаётся в руке, паузу задаёт только перезарядка
    end)

    -- таймер на кнопке, пока не готова ни одна бомба
    local timerConnection
    timerConnection = RunService.Heartbeat:Connect(function()
        if not Button.Parent then timerConnection:Disconnect() return end
        if not Config.Loaded then return end
        local nearest, fuse
        for _, tool in ipairs(FindBombs()) do
            if tool:GetAttribute("Ready") then nearest = nil break end
            local left = (tool:GetAttribute("ReadyAt") or 0) - os.clock()
            if not nearest or left < nearest then
                nearest, fuse = left, tool:GetAttribute("Fuse") or 0
            end
        end
        if not nearest or nearest <= 0 then
            Button.Text, Button.TextSize = uiLang == "ru" and "БОМБ\nДЖАМП" or "BOMB\nJUMP", buttonTextSize
        else
            -- целая перезарядка: 3, 2, 1; дробная (например 2.5): с десятичными
            Button.Text = (uiLang == "ru" and "ОТКАТ\n" or "RELOAD\n") .. (fuse % 1 == 0 and tostring(math.ceil(nearest))
                or string.format((fuse * 10) % 1 == 0 and "%.1f" or "%.2f", nearest))
            Button.TextSize = buttonTextSize
        end
    end)

    -- два овала с настройками под Bomb Loader
    local Holder = New("CanvasGroup", MainPage, {
        Position = UDim2.fromOffset(12, 144), Size = UDim2.new(1, -24, 0, 90),
        BackgroundTransparency = 1, BorderSizePixel = 0
    })
    local function InputRow(y, text, key, minimum, maximum, onChange)
        local oval = New("Frame", Holder, {
            Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 42),
            BackgroundColor3 = Color3.fromRGB(38, 29, 29),
            BackgroundTransparency = 0.1, BorderSizePixel = 0
        })
        Corner(oval, 21)
        New("TextLabel", oval, {
            Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -110, 1, 0),
            BackgroundTransparency = 1, Text = text,
            TextColor3 = Color3.fromRGB(240, 235, 235), TextSize = 12,
            Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
        })
        local box = New("TextBox", oval, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(72, 28), BackgroundColor3 = Color3.fromRGB(55, 42, 40),
            BorderSizePixel = 0, Text = tostring(Config[key]), TextColor3 = Color3.new(1, 1, 1),
            TextSize = 12, Font = Enum.Font.GothamBold, ClearTextOnFocus = false
        })
        Corner(box, 14)
        New("UIStroke", box, {Color = Orange, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
        box.FocusLost:Connect(function()
            local value = tonumber((box.Text:gsub(",", "."))) -- принимаем и 0.25, и 0,25
            if value and value == value then -- отсекаем не числа
                if key == "Amount" then value = math.floor(value) end -- бомбы только целые
                local new = math.clamp(value, minimum, maximum)
                if new ~= Config[key] then
                    Config[key] = new
                    if onChange then onChange() end
                end
            end
            box.Text = tostring(Config[key])
        end)
        return oval
    end
    local CooldownOval = InputRow(0, "Cooldown (sec)", "Cooldown", 0, 60)
    local AmountOval = InputRow(48, "Bomb amount (1-10)", "Amount", 1, 10, function()
        if Config.Loaded then GiveBombs() end
    end)

    local row = CreateIPhoneToggle(MainPage, "Bomb Loader", 98, function(value)
        Config.Loaded = value
        Button.Visible = value
        if value then GiveBombs() else ClearBombs() end
        Notify(value and T("Bomb Loader включён", "Bomb Loader enabled")
            or T("Bomb Loader выключен", "Bomb Loader disabled"))
    end)
    row.ZIndex = 2
    local title = row:FindFirstChildOfClass("TextLabel")
    title.TextColor3, title.TextSize = Orange, 14

    local ArrowButton = New("TextButton", row, {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -76, 0.5, 0),
        Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Text = ""
    })
    local Chevron, ChevronPath = Icon(ArrowButton, 14, UDim2.fromScale(0.5, 0.5), Orange, 1.4)
    ChevronPath({{5, 15}, {12, 8}, {19, 15}})

    local hidden = false
    ArrowButton.Activated:Connect(function()
        hidden = not hidden
        Holder.Interactable = not hidden
        Tween(Chevron, 0.3, {Rotation = hidden and 180 or 0})
        -- овалы уезжают вверх, в Bomb Loader, и так же выезжают обратно
        Tween(CooldownOval, 0.3, {Position = UDim2.fromOffset(0, hidden and -48 or 0)})
        Tween(AmountOval, 0.3, {Position = UDim2.fromOffset(0, hidden and -48 or 48)})
        Tween(Holder, 0.3, {GroupTransparency = hidden and 1 or 0})
        MainPage:SetAttribute("BombHidden", hidden)
    end)

    LocalPlayer.CharacterAdded:Connect(function()
        task.wait(1)
        jumping = false
        if Config.Loaded and Gui.Parent then GiveBombs() end
    end)
    Gui.Destroying:Connect(function()
        Config.Loaded = false
        ClearBombs()
    end)
end

-- FLICK + WALL HOP
do
    local busy = false
    local turnCamera = false -- true при шифт-локе или виде от первого лица

    local function CameraLocked(humanoid)
        local camera = workspace.CurrentCamera
        local firstPerson = (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1
        local settings = UserSettings():GetService("UserGameSettings")
        return firstPerson
            or settings.RotationType == Enum.RotationType.CameraRelative
            or UIS.MouseBehavior == Enum.MouseBehavior.LockCenter
            or not humanoid.AutoRotate
    end

    -- плавный поворот персонажа, не моментальный
    local function Turn(root, degrees, duration, onStep)
        local elapsed, done = 0, 0
        while done < 1 and root.Parent do
            elapsed += RunService.Heartbeat:Wait()
            local alpha = math.min(elapsed / duration, 1)
            local rotation = CFrame.Angles(0, math.rad(degrees) * (alpha - done), 0)
            root.CFrame = root.CFrame * rotation
            if turnCamera then -- камера крутится вместе с персонажем
                local camera = workspace.CurrentCamera
                local focus = camera.Focus.Position
                camera.CFrame = CFrame.new(focus) * rotation * CFrame.new(-focus) * camera.CFrame
            end
            done = alpha
            if onStep then onStep(alpha) end
        end
    end

    local function Run(move, speed)
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if busy or not humanoid or not root or humanoid.Health <= 0 then return end
        busy = true
        turnCamera = CameraLocked(humanoid)
        local autoRotate = humanoid.AutoRotate
        humanoid.AutoRotate = false
        local ok, err = pcall(move, humanoid, root, speed)
        humanoid.AutoRotate = autoRotate
        busy = false
        if not ok then warn(err) end
    end

    local function Flick(_, root, speed)
        Turn(root, -180, 0.1 / speed) -- вправо
        task.wait(0.03 / speed)
        Turn(root, 180, 0.1 / speed) -- обратно
    end

    local function WallHop(humanoid, root, speed)
        local jumped = false
        Turn(root, -90, 0.1 / speed, function(alpha)
            -- прыжок в самом начале, примерно на 10 градусах из 90
            if not jumped and alpha >= 10 / 90 then
                jumped = true
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end
        end)
        Turn(root, 90, 0.1 / speed)
    end

    local loaders = {}
    local function Relayout()
        local y = MainPage:GetAttribute("BombHidden") and 146 or 242
        for _, item in ipairs(loaders) do
            Tween(item.row, 0.3, {Position = UDim2.fromOffset(12, y)})
            Tween(item.holder, 0.3, {
                Position = UDim2.fromOffset(12, item.hidden and y or y + 46),
                Size = UDim2.new(1, -24, 0, item.hidden and 0 or 42),
                GroupTransparency = item.hidden and 1 or 0
            })
            y += item.hidden and 48 or 94
        end
    end
    MainPage:GetAttributeChangedSignal("BombHidden"):Connect(Relayout)

    local function Loader(name, label, x, rowY, move)
        local speed = 1
        local button = New("TextButton", Gui, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, x, 1, -65),
            Size = UDim2.fromOffset(70, 70), BackgroundColor3 = Color3.fromRGB(20, 14, 14),
            BackgroundTransparency = 0.15, BorderSizePixel = 0, Text = label,
            TextColor3 = Color3.new(1, 1, 1), TextSize = 14, Font = Enum.Font.GothamBold,
            AutoButtonColor = false, Visible = false, ZIndex = 0
        })
        Corner(button, 18)
        New("UIStroke", button, {Color = Orange, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})

        local pressedAt = button.Position
        button.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
                pressedAt = button.Position
            end
        end)
        Drag(button, button, true)
        MakeResizable(button)
        button.Activated:Connect(function()
            if math.abs(button.Position.X.Offset - pressedAt.X.Offset) > 8
            or math.abs(button.Position.Y.Offset - pressedAt.Y.Offset) > 8 then return end
            Run(move, speed)
        end)

        local row = CreateIPhoneToggle(MainPage, name, rowY, function(value)
            button.Visible = value
            Notify(name .. (value and T(" включён", " enabled") or T(" выключен", " disabled")))
        end)
        row.Name, row.ZIndex = name, 2
        local title = row:FindFirstChildOfClass("TextLabel")
        title.TextColor3, title.TextSize = Orange, 14

        -- овал со скоростью: 1 обычная, 2 вдвое быстрее
        local holder = New("CanvasGroup", MainPage, {
            Position = UDim2.fromOffset(12, rowY + 46), Size = UDim2.new(1, -24, 0, 42),
            BackgroundTransparency = 1, BorderSizePixel = 0
        })
        local oval = New("Frame", holder, {
            Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Color3.fromRGB(38, 29, 29),
            BackgroundTransparency = 0.1, BorderSizePixel = 0
        })
        Corner(oval, 21)
        New("TextLabel", oval, {
            Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -110, 1, 0),
            BackgroundTransparency = 1, Text = "Speed",
            TextColor3 = Color3.fromRGB(240, 235, 235), TextSize = 12,
            Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
        })
        local box = New("TextBox", oval, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(72, 28), BackgroundColor3 = Color3.fromRGB(55, 42, 40),
            BorderSizePixel = 0, Text = "1", TextColor3 = Color3.new(1, 1, 1),
            TextSize = 12, Font = Enum.Font.GothamBold, ClearTextOnFocus = false
        })
        Corner(box, 14)
        New("UIStroke", box, {Color = Orange, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
        box.FocusLost:Connect(function()
            local value = tonumber((box.Text:gsub(",", ".")))
            if value and value == value then speed = math.clamp(value, 0.1, 10) end
            box.Text = tostring(speed)
        end)

        local item = {row = row, holder = holder, hidden = false}
        table.insert(loaders, item)

        local arrow = New("TextButton", row, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -76, 0.5, 0),
            Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Text = ""
        })
        local chevron, chevronPath = Icon(arrow, 14, UDim2.fromScale(0.5, 0.5), Orange, 1.4)
        chevronPath({{5, 15}, {12, 8}, {19, 15}})
        arrow.Activated:Connect(function()
            item.hidden = not item.hidden
            holder.Interactable = not item.hidden
            Tween(chevron, 0.3, {Rotation = item.hidden and 180 or 0})
            Relayout()
        end)
    end

    Loader("Flick", "FLICK", -275, 242, Flick)
    Loader("Wall Hop", "WALL\nHOP", -355, 336, WallHop)
end

-- ползунок: палец можно вести по всей полоске
local function Slider(page, parent, y, text, minimum, maximum, value, onChange)
    local row = New("Frame", parent, {
        Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, 42),
        BackgroundColor3 = Color3.fromRGB(38, 29, 29), BorderSizePixel = 0
    })
    Corner(row, 21)
    New("TextLabel", row, {
        Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(100, 42),
        BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(240, 235, 235),
        TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
    })
    local number = New("TextLabel", row, {
        Position = UDim2.new(1, -50, 0, 0), Size = UDim2.fromOffset(38, 42),
        BackgroundTransparency = 1, Text = tostring(value), TextColor3 = Color3.new(1, 1, 1),
        TextSize = 12, Font = Enum.Font.GothamBold
    })
    local hit = New("TextButton", row, {
        Position = UDim2.fromOffset(128, 6), Size = UDim2.new(1, -190, 0, 30),
        BackgroundTransparency = 1, Text = ""
    })
    local bar = New("Frame", hit, {
        Position = UDim2.new(0, 0, 0.5, -3), Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = Color3.fromRGB(75, 75, 80), BorderSizePixel = 0
    })
    Corner(bar, 3)
    local fill = New("Frame", bar, {BackgroundColor3 = Orange, BorderSizePixel = 0})
    Corner(fill, 3)
    local knob = New("Frame", bar, {
        AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(18, 18),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0
    })
    Corner(knob, 9)

    local function Set(new)
        value = math.clamp(math.floor(new + 0.5), minimum, maximum)
        local ratio = (value - minimum) / (maximum - minimum)
        fill.Size = UDim2.fromScale(ratio, 1)
        knob.Position = UDim2.fromScale(ratio, 0.5)
        number.Text = tostring(value)
        onChange(value)
    end
    Set(value)

    local active
    local function Follow(input)
        Set(minimum + (maximum - minimum) * (input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X)
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
        and input.UserInputType ~= Enum.UserInputType.Touch then return end
        active = input
        if page then page.ScrollingEnabled = false end -- чтобы страница не ехала вместе с пальцем
        Follow(input)
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                active = nil
                if page then page.ScrollingEnabled = true end
            end
        end)
    end)
    UIS.InputChanged:Connect(function(input)
        if not active then return end
        local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if input == active or mouse then Follow(input) end
    end)
    return Set
end

-- CUSTOM: свой прицел шифт-лока и его вращение
do
    local DEFAULT_IMAGES = {
        "rbxasset://textures/MouseLockedCursor.png",
        "rbxasset://textures/MouseLockedCursor@2x.png"
    }
    local PRESETS = {
        "83443180873532", "136704057390118", "95925534261852", "70415918669014",
        "136291017758662", "110970856284154", "125299717043343", "106771633237515",
        "92171097812480", "80365933712283", "123066282804999", "130820173728340",
        "86867462006638", "92104309771570", "93839976680281", "132782590439670",
        "94422136876896", "124324922920553", "120839586609926", "105737560480211",
        "139233692290840", "82795152915228", "131282318808514", "85589621698616",
        "106530090546723", "100039962813284", "139226612742365",
        "114149417173252", "6157762618", "87642604695954", "11767037107",
        "86835630127919", "82113401829625", "110312595891409"
    }
    -- новые ID грузим как миниатюры: так показываются и Image, и Decal
    local THUMBS = {}
    for i = #PRESETS - 6, #PRESETS do THUMBS[PRESETS[i]] = true end
    local function ImageUrl(id)
        return THUMBS[id] and ("rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420")
            or ("rbxassetid://" .. id)
    end

    local enabled, spinning = false, false
    local cursorId, cursorSize, spinSpeed = "rbxassetid://" .. PRESETS[1], 32, 1
    local objects = {} -- объект шифт-лока -> его исходный вид

    local function IsShiftObject(v)
        if not (v:IsA("ImageLabel") or v:IsA("ImageButton")) or v:IsDescendantOf(Gui) then
            return false
        end
        local name = string.lower(v.Name)
        return table.find(DEFAULT_IMAGES, v.Image) ~= nil
            or name:find("shift") ~= nil or name:find("lock") ~= nil
    end

    local function Apply(v)
        local original = objects[v]
        if enabled then
            v.Image = cursorId
            v.Size = UDim2.fromOffset(cursorSize, cursorSize)
            v.ImageTransparency = cursorSize == 0 and 1 or 0
            v.BackgroundTransparency = 1
            v.ScaleType = Enum.ScaleType.Fit
        else
            for property, value in pairs(original) do v[property] = value end
        end
    end

    local function Track(v)
        if objects[v] or not IsShiftObject(v) then return end
        objects[v] = {
            Image = v.Image, Size = v.Size, ImageTransparency = v.ImageTransparency,
            BackgroundTransparency = v.BackgroundTransparency, ScaleType = v.ScaleType
        }
        if enabled then Apply(v) end
    end

    local function Scan()
        for v in pairs(objects) do
            if not v.Parent then objects[v] = nil end
        end
        for _, v in ipairs(game:GetDescendants()) do pcall(Track, v) end
    end

    local function ApplyAll()
        for v in pairs(objects) do
            if v.Parent then Apply(v) end
        end
    end

    local addedConnection = game.DescendantAdded:Connect(function(v)
        task.delay(1, function()
            if (enabled or spinning) and v.Parent then pcall(Track, v) end
        end)
    end)
    local spinConnection = RunService.RenderStepped:Connect(function(dt)
        if not spinning then return end
        for v in pairs(objects) do
            v.Rotation = (v.Rotation + spinSpeed * 180 * dt) % 360
        end
    end)
    Gui.Destroying:Connect(function()
        addedConnection:Disconnect()
        spinConnection:Disconnect()
        enabled, spinning = false, false
        ApplyAll()
        for v in pairs(objects) do v.Rotation = 0 end
    end)

    -- интерфейс: список сам подтягивается, когда настройки скрываются
    New("UIListLayout", CustomPage, {
        Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
        HorizontalAlignment = Enum.HorizontalAlignment.Center
    })
    New("TextLabel", CustomPage, {
        Size = UDim2.new(1, -24, 0, 34), BackgroundTransparency = 1, Text = "Visuals",
        TextColor3 = Orange, TextSize = 15, Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1
    })

    local function Section(name, order, height, callback)
        local row = CreateIPhoneToggle(CustomPage, name, 0, callback)
        row.LayoutOrder = order
        local title = row:FindFirstChildOfClass("TextLabel")
        title.TextColor3, title.TextSize = Orange, 14

        local group = New("CanvasGroup", CustomPage, {
            Size = UDim2.new(1, -24, 0, height), BackgroundTransparency = 1,
            BorderSizePixel = 0, LayoutOrder = order + 1
        })
        local panel = New("Frame", group, {
            Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Color3.fromRGB(32, 24, 24),
            BorderSizePixel = 0
        })
        Corner(panel, 21)

        local arrow = New("TextButton", row, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -76, 0.5, 0),
            Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Text = ""
        })
        local chevron, path = Icon(arrow, 14, UDim2.fromScale(0.5, 0.5), Orange, 1.4)
        path({{5, 15}, {12, 8}, {19, 15}})
        local hidden = false
        arrow.Activated:Connect(function()
            hidden = not hidden
            group.Interactable = not hidden
            Tween(chevron, 0.3, {Rotation = hidden and 180 or 0})
            Tween(group, 0.3, {
                Size = UDim2.new(1, -24, 0, hidden and 0 or height),
                GroupTransparency = hidden and 1 or 0
            })
        end)
        return panel
    end

    local function Box(parent, position, size, text)
        local box = New("TextBox", parent, {
            Position = position, Size = size, BackgroundColor3 = Color3.fromRGB(55, 42, 40),
            BorderSizePixel = 0, Text = text, TextColor3 = Color3.new(1, 1, 1),
            TextSize = 11, Font = Enum.Font.GothamMedium, ClearTextOnFocus = false,
            TextTruncate = Enum.TextTruncate.AtEnd
        })
        Corner(box, 15)
        New("UIStroke", box, {Color = Orange, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
        return box
    end

    local function Button(parent, position, size, text)
        local button = New("TextButton", parent, {
            Position = position, Size = size, BackgroundColor3 = Orange, BorderSizePixel = 0,
            Text = text, TextColor3 = Color3.new(1, 1, 1), TextSize = 12,
            Font = Enum.Font.GothamBold, AutoButtonColor = false
        })
        Corner(button, 15)
        return button
    end

    local function Label(parent, y, text)
        New("TextLabel", parent, {
            Position = UDim2.fromOffset(18, y), Size = UDim2.new(1, -120, 0, 30),
            BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(240, 235, 235),
            TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
        })
    end

    local function Changed()
        if enabled then
            Scan()
            ApplyAll()
        else
            Notify(T("Включи Custom Shift", "Turn on Custom Shift"), true)
        end
    end

    local shift = Section("Custom Shift", 14, 464, function(value)
        enabled = value
        Scan()
        ApplyAll()
        Notify(value and T("Custom Shift включён", "Custom Shift enabled")
            or T("Custom Shift выключен", "Custom Shift disabled"))
    end)

    local idBox = Box(shift, UDim2.fromOffset(12, 10), UDim2.new(1, -108, 0, 32), cursorId)
    idBox.PlaceholderText = "Image ID"
    local applyButton = Button(shift, UDim2.new(1, -88, 0, 10), UDim2.fromOffset(76, 32), "Apply")

    local grid = New("Frame", shift, {
        Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 232),
        BackgroundTransparency = 1
    })
    New("UIGridLayout", grid, {
        CellSize = UDim2.fromOffset(40, 40), CellPadding = UDim2.fromOffset(8, 8),
        SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center
    })
    local selection = New("UIStroke", nil, {Color = Orange, Thickness = 2.5})
    local function Select(id, item)
        cursorId = ImageUrl(id)
        idBox.Text = "rbxassetid://" .. id
        selection.Parent = item
        Changed()
    end
    for index, id in ipairs(PRESETS) do
        local item = New("ImageButton", grid, {
            BackgroundColor3 = Color3.fromRGB(55, 42, 40), BorderSizePixel = 0,
            Image = ImageUrl(id), ScaleType = Enum.ScaleType.Fit, LayoutOrder = index
        })
        Corner(item, 12)
        if index == 1 then selection.Parent = item end
        item.Activated:Connect(function() Select(id, item) end)
    end
    applyButton.Activated:Connect(function()
        local text = idBox.Text:gsub("%s+", "")
        local id = text:match("^rbxassetid://(%d+)$") or text:match("^(%d+)$")
        if id then
            Select(id, nil)
        else
            Notify(T("Неверный ID картинки", "Invalid image ID"), true)
        end
    end)

    Label(shift, 290, "Size (0-100)")
    local sizeBox = Box(shift, UDim2.new(1, -88, 0, 291), UDim2.fromOffset(76, 28), "32")
    sizeBox.FocusLost:Connect(function()
        local value = tonumber(sizeBox.Text)
        if value and value == value then
            cursorSize = math.clamp(math.floor(value), 0, 100)
            Changed()
        end
        sizeBox.Text = tostring(cursorSize)
    end)

    Button(shift, UDim2.fromOffset(12, 332), UDim2.new(1, -24, 0, 36), "Reset Shift").Activated:Connect(function()
        cursorSize = 32
        sizeBox.Text = "32"
        cursorId = "rbxassetid://" .. PRESETS[1]
        idBox.Text = cursorId
        selection.Parent = nil
        Scan()
        ApplyAll()
    end)

    CreateIPhoneToggle(shift, "Spin", 376, function(value)
        spinning = value
        if value then
            Scan()
        else
            for v in pairs(objects) do v.Rotation = 0 end
        end
        Notify(value and T("Spin включён", "Spin enabled") or T("Spin выключен", "Spin disabled"))
    end)
    Label(shift, 424, "Spin speed")
    local speedBox = Box(shift, UDim2.new(1, -88, 0, 425), UDim2.fromOffset(76, 28), "1")
    speedBox.FocusLost:Connect(function()
        local value = tonumber((speedBox.Text:gsub(",", ".")))
        if value and value == value then spinSpeed = math.clamp(value, 0.1, 10) end
        speedBox.Text = tostring(spinSpeed)
    end)

    -- растяг экрана и FOV
    local fovOn, fovValue, stretchOn, stretchValue = false, 90, false, 30
    local savedFov
    RunService:BindToRenderStep("FrutyCamera", Enum.RenderPriority.Camera.Value + 1, function()
        local camera = workspace.CurrentCamera
        if fovOn then camera.FieldOfView = fovValue end
        if stretchOn then
            camera.CFrame = camera.CFrame
                * CFrame.new(0, 0, 0, 1, 0, 0, 0, 1 - stretchValue / 100, 0, 0, 0, 1)
        end
    end)
    Gui.Destroying:Connect(function()
        RunService:UnbindFromRenderStep("FrutyCamera")
        if fovOn and savedFov then workspace.CurrentCamera.FieldOfView = savedFov end
    end)

    local stretchPanel = Section("Stretch", 10, 54, function(value)
        stretchOn = value
        Notify(value and T("Растяг включён", "Stretch enabled") or T("Растяг выключен", "Stretch disabled"))
    end)
    Slider(CustomPage, stretchPanel, 6, "Strength", 0, 50, stretchValue, function(v) stretchValue = v end)

    local fovPanel = Section("FOV", 12, 54, function(value)
        fovOn = value
        if value then
            savedFov = workspace.CurrentCamera.FieldOfView
        elseif savedFov then
            workspace.CurrentCamera.FieldOfView = savedFov
        end
        Notify(value and T("FOV включён", "FOV enabled") or T("FOV выключен", "FOV disabled"))
    end)
    Slider(CustomPage, fovPanel, 6, "FOV", 40, 120, fovValue, function(v) fovValue = v end)
end


-- BUTTONS: шрифт, размер текста и прозрачность кнопок Bomb Loader / Flick / Wall Hop
do
    local function Each(action)
        for _, dot in ipairs(resizeDots) do action(dot.Parent) end
    end

    local row = New("Frame", ButtonsPage, {
        Position = UDim2.fromOffset(12, 96), Size = UDim2.new(1, -24, 0, 42),
        BackgroundColor3 = Color3.fromRGB(38, 29, 29), BorderSizePixel = 0
    })
    Corner(row, 21)
    New("TextLabel", row, {
        Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(70, 42),
        BackgroundTransparency = 1, Text = "Font", TextColor3 = Color3.fromRGB(240, 235, 235),
        TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
    })
    local fonts = {
        {"Inter", Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold)},
        {"Gotham", Font.fromEnum(Enum.Font.GothamBlack)},
        {"Arcade", Font.fromEnum(Enum.Font.Arcade)},
        {"Comic", Font.fromEnum(Enum.Font.Cartoon)}
    }
    local choices = {}
    for i, info in ipairs(fonts) do
        local choice = New("TextButton", row, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8 - (#fonts - i) * 70, 0.5, 0),
            Size = UDim2.fromOffset(65, 27), BorderSizePixel = 0, Text = info[1],
            BackgroundColor3 = i == 1 and Orange or Color3.fromRGB(75, 75, 80),
            TextColor3 = Color3.new(1, 1, 1), TextSize = 11, Font = Enum.Font.GothamBold,
            AutoButtonColor = false
        })
        Corner(choice, 14)
        choices[i] = choice
        choice.Activated:Connect(function()
            for n, other in ipairs(choices) do
                Tween(other, 0.2, {BackgroundColor3 = n == i and Orange or Color3.fromRGB(75, 75, 80)})
            end
            Each(function(button) button.FontFace = info[2] end)
        end)
    end

    Slider(nil, ButtonsPage, 144, "Text size", 8, 22, buttonTextSize, function(value)
        buttonTextSize = value
        Each(function(button) button.TextSize = value end)
    end)
    Slider(nil, ButtonsPage, 192, "Transparency", 0, 100, 15, function(value)
        local amount = value / 100
        Each(function(button)
            button.BackgroundTransparency = amount
            local stroke = button:FindFirstChildOfClass("UIStroke")
            if stroke then stroke.Transparency = math.max(0, (amount - 0.15) / 0.85) end
        end)
    end)
end

-- VISUALS: туман и время суток (видно только тебе)
;(function()
    local Lighting = game:GetService("Lighting")
    local originals = {} -- объект -> {свойство = как было}
    local noFog, clock = false, nil
    local fogOn, fogValue, colorIndex = false, 30, 1
    local fogColors = {
        {"Pink", Color3.fromRGB(255, 105, 180)}, {"Red", Color3.fromRGB(255, 0, 0)},
        {"Blue", Color3.fromRGB(0, 191, 255)}, {"Purple", Color3.fromRGB(148, 0, 211)},
        {"Green", Color3.fromRGB(50, 205, 50)}, {"White", Color3.fromRGB(255, 255, 255)},
        {"Black", Color3.fromRGB(0, 0, 0)}
    }

    local function Set(group, object, property, value)
        originals[group] = originals[group] or {}
        local saved = originals[group]
        saved[object] = saved[object] or {}
        if saved[object][property] == nil then saved[object][property] = object[property] end
        object[property] = value
    end

    local function Restore(group)
        for object, properties in pairs(originals[group] or {}) do
            for property, value in pairs(properties) do
                pcall(function() object[property] = value end)
            end
        end
        originals[group] = nil
    end

    local function Apply()
        if fogOn or noFog then -- свой туман важнее, чем No Fog
            if fogOn then
                Set("fog", Lighting, "FogStart", 0)
                Set("fog", Lighting, "FogEnd", fogValue)
                Set("fog", Lighting, "FogColor", fogColors[colorIndex][2])
            else
                Set("fog", Lighting, "FogEnd", 100000)
            end
            for _, child in ipairs(Lighting:GetChildren()) do
                if child:IsA("Atmosphere") then -- Atmosphere перекрывает обычный туман
                    Set("fog", child, "Density", 0)
                    Set("fog", child, "Haze", 0)
                end
            end
        end
        if clock then Set("time", Lighting, "ClockTime", clock) end
    end

    local function RefreshFog()
        Restore("fog")
        Apply()
    end

    -- игра меняет свет при смене карты, поэтому подправляем его постоянно
    local connection = RunService.Heartbeat:Connect(Apply)
    Gui.Destroying:Connect(function()
        connection:Disconnect()
        noFog, clock, fogOn = false, nil, false
        Restore("fog")
        Restore("time")
    end)

    local noFogRow = CreateIPhoneToggle(CustomPage, "No Fog", 0, function(value)
        noFog = value
        RefreshFog()
        Notify(value and T("Туман убран", "Fog removed") or T("Туман возвращён", "Fog restored"))
    end)
    local fogRow = CreateIPhoneToggle(CustomPage, "Fog", 0, function(value)
        fogOn = value
        RefreshFog()
        Notify(value and T("Свой туман включён", "Custom fog enabled")
            or T("Свой туман выключен", "Custom fog disabled"))
    end)
    noFogRow.LayoutOrder, fogRow.LayoutOrder = 2, 3
    for _, item in ipairs({noFogRow, fogRow}) do
        local title = item:FindFirstChildOfClass("TextLabel")
        title.TextColor3, title.TextSize = Orange, 14
    end

    local function FogRow(order, text)
        local frame = New("Frame", CustomPage, {
            LayoutOrder = order, Size = UDim2.new(1, -24, 0, 42),
            BackgroundColor3 = Color3.fromRGB(38, 29, 29),
            BackgroundTransparency = 0.1, BorderSizePixel = 0
        })
        Corner(frame, 21)
        New("TextLabel", frame, {
            Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(150, 42),
            BackgroundTransparency = 1, Text = text, TextColor3 = Color3.fromRGB(240, 235, 235),
            TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
        })
        return frame
    end

    local colorButton = New("TextButton", FogRow(4, "Fog color"), {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(90, 28), BackgroundColor3 = Color3.fromRGB(55, 42, 40),
        BorderSizePixel = 0, Text = fogColors[1][1], TextColor3 = fogColors[1][2],
        TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = false
    })
    Corner(colorButton, 14)
    New("UIStroke", colorButton, {Color = Orange, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})
    colorButton.Activated:Connect(function()
        colorIndex = colorIndex % #fogColors + 1
        local name, color = fogColors[colorIndex][1], fogColors[colorIndex][2]
        colorButton.Text = name
        -- чёрный текст на тёмной кнопке не видно
        colorButton.TextColor3 = name == "Black" and Color3.fromRGB(150, 150, 150) or color
        Apply()
    end)

    local input = New("TextBox", FogRow(6, "Fog distance (0-1000)"), {
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
        Size = UDim2.fromOffset(72, 28), BackgroundColor3 = Color3.fromRGB(55, 42, 40),
        BorderSizePixel = 0, Text = tostring(fogValue), TextColor3 = Color3.new(1, 1, 1),
        TextSize = 12, Font = Enum.Font.GothamBold, ClearTextOnFocus = false
    })
    Corner(input, 14)
    New("UIStroke", input, {Color = Orange, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border})

    local holder = New("Frame", CustomPage, {
        LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1
    })
    local setFog = Slider(CustomPage, holder, 0, "Distance", 0, 1000, fogValue, function(value)
        fogValue = value
        input.Text = tostring(value)
        Apply()
    end)
    input.FocusLost:Connect(function()
        local number = tonumber(input.Text)
        if number and number == number then setFog(number) else input.Text = tostring(fogValue) end
    end)

    local row = New("Frame", CustomPage, {
        LayoutOrder = 7, Size = UDim2.new(1, -24, 0, 42),
        BackgroundColor3 = Color3.fromRGB(38, 29, 29),
        BackgroundTransparency = 0.1, BorderSizePixel = 0
    })
    Corner(row, 21)
    New("TextLabel", row, {
        Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(60, 42),
        BackgroundTransparency = 1, Text = "Time", TextColor3 = Color3.fromRGB(240, 235, 235),
        TextSize = 12, Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
    })
    local times = {{"Default"}, {"Day", 14}, {"Sunset", 17.8}, {"Night", 0}}
    local buttons = {}
    for i, option in ipairs(times) do
        local button = New("TextButton", row, {
            AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8 - (#times - i) * 75, 0.5, 0),
            Size = UDim2.fromOffset(70, 27), BorderSizePixel = 0, Text = option[1],
            BackgroundColor3 = i == 1 and Orange or Color3.fromRGB(75, 75, 80),
            TextColor3 = Color3.new(1, 1, 1), TextSize = 11, Font = Enum.Font.GothamBold,
            AutoButtonColor = false
        })
        Corner(button, 14)
        buttons[i] = button
        button.Activated:Connect(function()
            clock = option[2]
            if clock then Apply() else Restore("time") end
            for n, other in ipairs(buttons) do
                Tween(other, 0.2, {BackgroundColor3 = n == i and Orange or Color3.fromRGB(75, 75, 80)})
            end
        end)
    end
end)()

-- REJOIN и смена сервера
;(function()
    local Teleport = game:GetService("TeleportService")
    local Http = game:GetService("HttpService")
    local busy = false

    local function Go(message, action)
        if busy then return end
        busy = true
        Notify(message)
        task.spawn(function()
            local ok, err = pcall(action)
            if not ok then
                warn("FrutyHub teleport: " .. tostring(err))
                Notify(T("Не удалось перейти", "Teleport failed"), true)
            end
            task.wait(5) -- чтобы не нажимали много раз подряд
            busy = false
        end)
    end

    local function Rejoin()
        if #Players:GetPlayers() <= 1 then -- свой пустой сервер закроется, берём любой
            Teleport:Teleport(game.PlaceId, LocalPlayer)
        else
            Teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
        end
    end

    local function Hop()
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
            .. "/servers/Public?sortOrder=Desc&excludeFullGames=true&limit=100"
        local data = Http:JSONDecode(game:HttpGet(url))
        local servers = {}
        for _, server in ipairs(data.data) do
            if server.id ~= game.JobId and server.playing and server.playing < server.maxPlayers then
                table.insert(servers, server.id)
            end
        end
        if #servers == 0 then error("нет свободных серверов", 0) end
        Teleport:TeleportToPlaceInstance(game.PlaceId, servers[math.random(#servers)], LocalPlayer)
    end

    local function ServerButton(text, position, onClick)
        local button = New("TextButton", SettingsPage, {
            Position = position, Size = UDim2.new(0.5, -15, 0, 42),
            BackgroundColor3 = Color3.fromRGB(38, 29, 29), BackgroundTransparency = 0.1,
            BorderSizePixel = 0, Text = text, TextColor3 = Orange, TextSize = 13,
            Font = Enum.Font.GothamBold, AutoButtonColor = false
        })
        Corner(button, 21)
        button.Activated:Connect(onClick)
    end
    ServerButton("Rejoin", UDim2.fromOffset(12, 192), function()
        Go(T("Перезаходим...", "Rejoining..."), Rejoin)
    end)
    ServerButton("Server Hop", UDim2.new(0.5, 3, 0, 192), function()
        Go(T("Ищем другой сервер...", "Finding a server..."), Hop)
    end)
end)()

-- SETTINGS: язык интерфейса и темы (всегда последняя вкладка)
do
    local RU = {
        ["Main"] = "Главная", ["Player"] = "Игроки", ["Notify"] = "Уведом.", ["Buttons"] = "Кнопки",
        ["Custom"] = "Кастом", ["Settings"] = "Настройки", ["Search"] = "Поиск",
        ["Visuals"] = "Визуал", ["No Fog"] = "Без тумана", ["Fog"] = "Туман",
        ["Fog color"] = "Цвет тумана", ["Distance"] = "Дальность", ["Fog distance (0-1000)"] = "Дальность (0-1000)",
        ["Time"] = "Время", ["Day"] = "День", ["Sunset"] = "Закат", ["Night"] = "Ночь",
        ["Rejoin"] = "Перезайти", ["Server Hop"] = "Другой сервер", ["Player List"] = "Список игроков",
        ["Notifications"] = "Уведомления", ["Side Notifications"] = "Сообщения справа",
        ["Language"] = "Язык", ["Theme"] = "Тема", ["Graphics"] = "Графика", ["Low"] = "Низкая", ["High"] = "Красивая",
        ["Stretch"] = "Растяг", ["Strength"] = "Сила", ["Font"] = "Шрифт",
        ["Text size"] = "Размер текста", ["Transparency"] = "Прозрачность", ["Default"] = "Базовая",
        ["Halloween"] = "Хэллоуин", ["New Year"] = "Новый год",
        ["Select"] = "Выбрать", ["Lock Buttons"] = "Закрепить кнопки",
        ["Cooldown (sec)"] = "Перезарядка (сек)", ["Bomb amount (1-10)"] = "Бомб (1-10)",
        ["Speed"] = "Скорость", ["Spin speed"] = "Скорость вращения", ["Spin"] = "Вращение",
        ["Size (0-100)"] = "Размер (0-100)", ["Apply"] = "Готово", ["Reset Shift"] = "Сбросить шифт",
        ["Image ID"] = "ID картинки", ["Cancel"] = "Отмена", ["Close Window"] = "Закрыть",
        ["Do you want to close this window? You will not be able to open it again."] =
            "Закрыть окно? Открыть его снова уже не получится.",
        ["BOMB\nJUMP"] = "БОМБ\nДЖАМП"
    }

    local function Translate(obj)
        if obj:IsA("TextBox") then
            local key = obj:GetAttribute("En") or (RU[obj.PlaceholderText] and obj.PlaceholderText)
            if key then
                obj:SetAttribute("En", key)
                obj.PlaceholderText = uiLang == "ru" and RU[key] or key
            end
        elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local key = obj:GetAttribute("En") or (RU[obj.Text] and obj.Text)
            if key then
                obj:SetAttribute("En", key)
                obj.Text = uiLang == "ru" and RU[key] or key
            end
        end
    end

    local theme = "default"
    local WHITE = Color3.new(1, 1, 1)
    local BASE_ACCENT = Orange
    local SNOW_ACCENT = Color3.fromRGB(254, 254, 255) -- отличается от обычного белого
    local DARK = Color3.fromRGB(30, 30, 34)
    -- коричнево-оранжевые цвета окна закрытия в новогодней теме становятся светло-серыми
    local WINTER = {
        {Color3.fromRGB(62, 32, 10), Color3.fromRGB(38, 40, 48)},
        {Color3.fromRGB(82, 48, 24), Color3.fromRGB(68, 70, 80)},
        {Color3.fromRGB(176, 90, 18), Color3.fromRGB(125, 130, 145)}
    }

    local function Recolor(obj, property)
        local color = obj[property]
        if color == BASE_ACCENT or color == SNOW_ACCENT then
            obj[property] = Orange
            return
        end
        for _, pair in ipairs(WINTER) do
            if color == pair[1] or color == pair[2] then
                obj[property] = theme == "newyear" and pair[2] or pair[1]
            end
        end
    end

    local function Paint(obj)
        if obj:IsA("UIStroke") then
            Recolor(obj, "Color")
        elseif obj:IsA("GuiObject") then
            Recolor(obj, "BackgroundColor3")
            if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
                Recolor(obj, "TextColor3")
            end
            if obj:IsA("ScrollingFrame") then Recolor(obj, "ScrollBarImageColor3") end
        end
    end

    -- на белых кнопках текст делаем тёмным, иначе его не видно
    local function Contrast(button)
        if button.BackgroundColor3 == SNOW_ACCENT and button.BackgroundTransparency < 1 then
            button:SetAttribute("Darkened", true)
            button.TextColor3 = DARK
        elseif button:GetAttribute("Darkened") then
            button:SetAttribute("Darkened", nil)
            button.TextColor3 = WHITE
        end
    end

    local function Watch(obj)
        if not obj:IsA("TextButton") then return end
        obj:GetPropertyChangedSignal("BackgroundColor3"):Connect(function() Contrast(obj) end)
        Contrast(obj)
    end

    Gui.DescendantAdded:Connect(function(obj)
        Paint(obj)
        Watch(obj)
        task.defer(Translate, obj)
    end)

    -- украшения Хэллоуина
    local decorations = {}
    local function Decor(parent, symbol, position, size, rotation)
        table.insert(decorations, New("TextLabel", parent, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = position,
            Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Text = symbol,
            TextSize = size - 4, Rotation = rotation or 0, Visible = false, ZIndex = 15
        }))
    end

    -- настоящая паутина в углу: лучи из угла и провисающие нити между ними
    local function Web(position, size, flipX, flipY)
        local box, Path = Icon(Menu, size, position, Color3.fromRGB(215, 215, 225), 1)
        local function Point(angle, radius)
            local x = math.cos(math.rad(angle)) * radius
            local y = math.sin(math.rad(angle)) * radius
            return {flipX and 24 - x or x, flipY and 24 - y or y}
        end
        local angles = {0, 22, 45, 68, 90}
        for _, angle in ipairs(angles) do
            Path({Point(angle, 0), Point(angle, (angle == 0 or angle == 90) and 24 or 26)})
        end
        for _, radius in ipairs({6, 11, 16.5, 22}) do
            for i = 1, #angles - 1 do
                local middle = (angles[i] + angles[i + 1]) / 2
                Path({Point(angles[i], radius), Point(middle, radius * 0.86), Point(angles[i + 1], radius)})
            end
        end
        for _, line in ipairs(box:GetChildren()) do line.BackgroundTransparency = 0.5 end
        box.ZIndex, box.Visible = 15, false
        table.insert(decorations, box)
    end

    Web(UDim2.fromOffset(42, 42), 84, false, false)
    Web(UDim2.new(1, -48, 1, -48), 96, true, true)
    Decor(Menu, "🎃", UDim2.new(0, 28, 1, -26), 42, -10)
    Decor(Menu, "💀", UDim2.new(0, 74, 1, -22), 32, 8)
    Decor(Menu, "🎃", UDim2.new(0, 140, 1, -24), 34, 12)
    Decor(Menu, "💀", UDim2.new(0, 16, 1, -75), 26, -12)
    Decor(Open, "🎃", UDim2.new(1, -8, 0, 4), 22, 15)

    -- снег только внутри меню, нажатиям не мешает
    local Snow = New("Frame", Menu, {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 16
    })
    local flakes = {}

    local function Dot(parent, size, transparency)
        local dot = New("Frame", parent, {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(size, size), BackgroundColor3 = WHITE,
            BackgroundTransparency = transparency, BorderSizePixel = 0
        })
        New("UICorner", dot, {CornerRadius = UDim.new(1, 0)})
        return dot
    end

    for i = 1, 48 do
        local frame, size
        if i <= 10 then -- снежинки с лучами
            size = math.random(10, 18)
            local box, Path = Icon(Snow, size, UDim2.fromScale(0, 0), WHITE, 1)
            for _, angle in ipairs({0, 60, 120}) do
                local x, y = math.cos(math.rad(angle)) * 11, math.sin(math.rad(angle)) * 11
                Path({{12 - x, 12 - y}, {12 + x, 12 + y}})
            end
            local transparency = math.random(35, 65) / 100
            for _, line in ipairs(box:GetChildren()) do line.BackgroundTransparency = transparency end
            frame = box
        else -- мягкие полупрозрачные комочки разного размера
            size = math.random(3, 11)
            frame = Dot(Snow, size, math.random(45, 75) / 100)
            if size >= 7 then Dot(frame, math.floor(size / 2), 0.35) end
        end
        flakes[i] = {
            frame = frame, x = math.random(3, 97) / 100, y = math.random(),
            speed = 0.03 + size * 0.006, sway = math.random(8, 25) / 1000,
            phase = math.random() * 6, spin = i <= 10 and math.random(-40, 40) or 0
        }
    end

    local snowConnection
    snowConnection = RunService.Heartbeat:Connect(function(dt)
        if not Snow.Parent then snowConnection:Disconnect() return end
        if not (Snow.Visible and Menu.Visible) then return end
        for _, flake in ipairs(flakes) do
            flake.y += flake.speed * dt
            if flake.y > 0.97 then flake.y, flake.x = 0.02, math.random(3, 97) / 100 end
            flake.frame.Position = UDim2.fromScale(
                flake.x + math.sin(os.clock() + flake.phase) * flake.sway, flake.y)
            flake.frame.Rotation += flake.spin * dt
        end
    end)

    local function ApplyTheme(value)
        theme = value
        -- меняем сам акцентный цвет, поэтому новые элементы тоже получают его
        Orange = value == "newyear" and SNOW_ACCENT or BASE_ACCENT
        for _, obj in ipairs(Gui:GetDescendants()) do Paint(obj) end
        for _, item in ipairs(decorations) do item.Visible = value == "halloween" end
        Snow.Visible = value == "newyear"
    end

    local function ApplyLanguage(value)
        uiLang = value
        for _, obj in ipairs(Gui:GetDescendants()) do Translate(obj) end
        UpdateServerOnline()
    end

    local function ChoiceRow(y, text, options, current, onPick)
        local row = New("Frame", SettingsPage, {
            Position = UDim2.fromOffset(12, y), Size = UDim2.new(1, -24, 0, 42),
            BackgroundColor3 = Color3.fromRGB(38, 29, 29),
            BackgroundTransparency = 0.1, BorderSizePixel = 0
        })
        Corner(row, 21)
        New("TextLabel", row, {
            Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(80, 42),
            BackgroundTransparency = 1, Text = text,
            TextColor3 = Color3.fromRGB(240, 235, 235), TextSize = 12,
            Font = Enum.Font.GothamMedium, TextXAlignment = Enum.TextXAlignment.Left
        })
        local buttons = {}
        local function Highlight(selected)
            for code, button in pairs(buttons) do
                Tween(button, 0.2, {BackgroundColor3 = code == selected
                    and Orange or Color3.fromRGB(75, 75, 80)})
            end
        end
        for i, option in ipairs(options) do
            local code = option[1]
            local button = New("TextButton", row, {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -8 - (#options - i) * 90, 0.5, 0),
                Size = UDim2.fromOffset(84, 27), BorderSizePixel = 0, Text = option[2],
                BackgroundColor3 = Color3.fromRGB(75, 75, 80), TextColor3 = WHITE,
                TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false
            })
            Corner(button, 14)
            buttons[code] = button
            button.Activated:Connect(function()
                onPick(code) -- сначала тема, потом подсветка новым цветом
                Highlight(code)
            end)
        end
        Highlight(current)
    end

    -- графика: базовая / низкая (больше FPS) / красивая
    local Lighting = game:GetService("Lighting")
    local saved, added, watcher = {}, {}, nil

    local function Change(object, property, value)
        saved[object] = saved[object] or {}
        if saved[object][property] == nil then saved[object][property] = object[property] end
        object[property] = value
    end

    local function Simplify(object)
        if object:IsA("BasePart") then
            Change(object, "Material", Enum.Material.SmoothPlastic)
            Change(object, "CastShadow", false)
            Change(object, "Reflectance", 0)
        elseif object:IsA("ParticleEmitter") or object:IsA("Trail")
            or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles")
            or object:IsA("PostEffect") then
            Change(object, "Enabled", false)
        end
    end

    local function RestoreGraphics()
        if watcher then watcher:Disconnect() watcher = nil end
        for object, properties in pairs(saved) do
            for property, value in pairs(properties) do
                pcall(function() object[property] = value end)
            end
        end
        table.clear(saved)
        for _, effect in ipairs(added) do effect:Destroy() end
        table.clear(added)
    end

    local function ApplyGraphics(mode)
        RestoreGraphics()
        if mode == "low" then
            Change(Lighting, "GlobalShadows", false)
            for _, object in ipairs(Lighting:GetChildren()) do pcall(Simplify, object) end
            for _, object in ipairs(workspace:GetDescendants()) do pcall(Simplify, object) end
            watcher = workspace.DescendantAdded:Connect(function(object) pcall(Simplify, object) end)
        elseif mode == "high" then
            Change(Lighting, "GlobalShadows", true)
            table.insert(added, New("BloomEffect", Lighting, {Intensity = 0.45, Size = 24, Threshold = 1.1}))
            table.insert(added, New("ColorCorrectionEffect", Lighting, {
                Saturation = 0.18, Contrast = 0.1, Brightness = 0.01
            }))
            table.insert(added, New("SunRaysEffect", Lighting, {Intensity = 0.08, Spread = 0.8}))
        end
    end
    Gui.Destroying:Connect(RestoreGraphics)

    ChoiceRow(48, "Language", {{"en", "English"}, {"ru", "Русский"}}, "en", ApplyLanguage)
    ChoiceRow(96, "Theme",
        {{"default", "Default"}, {"halloween", "Halloween"}, {"newyear", "New Year"}},
        "default", ApplyTheme)
    ChoiceRow(144, "Graphics",
        {{"default", "Default"}, {"low", "Low"}, {"high", "High"}},
        "default", ApplyGraphics)

    -- запоминаем английские тексты и обводки у всего, что уже создано
    for _, obj in ipairs(Gui:GetDescendants()) do
        Watch(obj)
        Translate(obj)
    end
end

Notify(T("Скрипт запущен", "Script loaded"))
