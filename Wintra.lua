local Modules = {}

do
    Modules.LightModule = (function()
        return {
            Desktop = Color3.fromRGB(165, 196, 218),
            Taskbar = Color3.fromRGB(238, 243, 250),
            Hover = Color3.fromRGB(255, 255, 255),
            Line = Color3.fromRGB(255, 255, 255),
            Text = Color3.fromRGB(28, 30, 34),
            Accent = Color3.fromRGB(0, 120, 212),
            Purple = Color3.fromRGB(98, 100, 167),
            Folder = Color3.fromRGB(232, 170, 40),
        }
    end)()
end

do
    Modules.ThemeModule = (function()
        local Theme = {
            Palette = Modules.LightModule,
        }

        function Theme.Bind(object, tags)
            for property, key in tags do
                object[property] = Theme.Palette[key]
            end
        end

        return Theme
    end)()
end

do
    Modules.CreatorModule = (function()
        local Theme = Modules.ThemeModule

        local Creator = {
            Signals = {},
            Defaults = {
                ScreenGui = { ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
                Frame = { BorderSizePixel = 0 },
                VideoFrame = { BorderSizePixel = 0 },
                ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
                TextLabel = { BorderSizePixel = 0, BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11 },
                TextButton = { BorderSizePixel = 0, AutoButtonColor = false, Text = "" },
                UIListLayout = {
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                },
            },
        }

        function Creator.New(class, props, children)
            local object = Instance.new(class)

            for key, value in Creator.Defaults[class] or {} do
                object[key] = value
            end
            for key, value in props or {} do
                if key == "ThemeTag" then
                    Theme.Bind(object, value)
                else
                    object[key] = value
                end
            end
            for _, child in children or {} do
                child.Parent = object
            end

            return object
        end

        function Creator.Connect(signal, callback)
            table.insert(Creator.Signals, signal:Connect(callback))
        end

        function Creator.Destroy()
            for _, connection in Creator.Signals do
                connection:Disconnect()
            end
            table.clear(Creator.Signals)
        end

        return Creator
    end)()
end

do
    Modules.MotionModule = (function()
        local TweenService = game:GetService("TweenService")

        return function(object, goal, duration)
            TweenService:Create(object, TweenInfo.new(duration or 0.12, Enum.EasingStyle.Quad), goal):Play()
        end
    end)()
end

do
    Modules.ButtonModule = (function()
        local Creator = Modules.CreatorModule
        local Motion = Modules.MotionModule

        return function(width, order, children, callback)
            local button = Creator.New("TextButton", {
                Size = UDim2.fromOffset(width, 28),
                LayoutOrder = order,
                BackgroundTransparency = 1,
                ThemeTag = { BackgroundColor3 = "Hover" },
            }, children)

            Creator.New("UICorner", { CornerRadius = UDim.new(0, 4), Parent = button })

            for signal, transparency in { MouseEnter = 0.35, MouseLeave = 1 } do
                Creator.Connect(button[signal], function()
                    Motion(button, { BackgroundTransparency = transparency })
                end)
            end
            if callback then
                Creator.Connect(button.Activated, callback)
            end

            return button
        end
    end)()
end

do
    Modules.IconModule = (function()
        local Creator = Modules.CreatorModule

        local Icons = {
            start = 10723424838,
            search = 10734943674,
            taskview = 10723424505,
            widgets = 10709811261,
            chat = 10734888228,
            explorer = 10723387563,
            browser = 10723404337,
            store = 10734952273,
            chevron = 10709791523,
            wifi = 10747382504,
            volume = 10747375679,
            battery = 10709774206,
        }

        return function(name, size, color, order)
            return Creator.New("ImageLabel", {
                Image = "rbxassetid://" .. Icons[name],
                Size = UDim2.fromOffset(size, size),
                AnchorPoint = Vector2.one / 2,
                Position = UDim2.fromScale(0.5, 0.5),
                LayoutOrder = order or 0,
                ThemeTag = { ImageColor3 = color or "Text" },
            })
        end
    end)()
end

do
    Modules.TrayModule = (function()
        local Creator = Modules.CreatorModule
        local Button = Modules.ButtonModule
        local Icon = Modules.IconModule

        return function(open)
            local clock = Creator.New("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                TextXAlignment = Enum.TextXAlignment.Right,
                ThemeTag = { TextColor3 = "Text" },
            })

            local status = { Creator.New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 3) }) }
            for order, name in { "wifi", "volume", "battery" } do
                table.insert(status, Icon(name, 13, "Text", order))
            end

            task.spawn(function()
                repeat
                    clock.Text = os.date("%m/%d/%y\n%I:%M %p")
                    task.wait(1)
                until not clock.Parent
            end)

            return Creator.New("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                Position = UDim2.new(1, -12, 0.5, 0),
                Size = UDim2.fromOffset(160, 28),
                BackgroundTransparency = 1,
            }, {
                Creator.New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 4) }),
                Button(22, 1, { Icon("chevron", 13) }, open("hidden")),
                Button(56, 2, status, open("status")),
                Button(62, 3, { clock }, open("calendar")),
            })
        end
    end)()
end

do
    Modules.TaskbarModule = (function()
        local Creator = Modules.CreatorModule
        local Button = Modules.ButtonModule
        local Icon = Modules.IconModule
        local Tray = Modules.TrayModule

        local Apps = {
            { "start", "Accent" },
            { "search", "Text" },
            { "taskview", "Text" },
            { "widgets", "Accent" },
            { "chat", "Purple" },
            { "explorer", "Folder" },
            { "browser", "Accent" },
            { "store", "Accent" },
        }

        return function(onOpen)
            local function open(name)
                return function()
                    if onOpen then
                        onOpen(name)
                    end
                end
            end

            local row = { Creator.New("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2) }) }
            for order, app in Apps do
                local name, color = table.unpack(app)
                table.insert(row, Button(28, order, { Icon(name, 19, color) }, open(name)))
            end

            return Creator.New("Frame", {
                AnchorPoint = Vector2.yAxis,
                Position = UDim2.fromScale(0, 1),
                Size = UDim2.new(1, 0, 0, 32),
                BackgroundTransparency = 0.12,
                ThemeTag = { BackgroundColor3 = "Taskbar" },
            }, {
                Creator.New("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundTransparency = 0.4,
                    ThemeTag = { BackgroundColor3 = "Line" },
                }),
                Creator.New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, row),
                Tray(open),
            })
        end
    end)()
end

do
    Modules.WallpaperModule = (function()
        local Creator = Modules.CreatorModule

        local Default = "rbxassetid://98295913357002"
        local Videos = { webm = true, mp4 = true }

        local function download(url, extension)
            local hash = 0
            for index = 1, #url do
                hash = (hash * 31 + url:byte(index)) % 0x100000000
            end

            local path = `Wintra/{hash}.{extension}`
            if not isfile(path) then
                if not isfolder("Wintra") then
                    makefolder("Wintra")
                end
                writefile(path, game:HttpGet(url))
            end

            return getcustomasset(path)
        end

        local function animate(sheet)
            local label = Creator.New("ImageLabel", {
                Image = sheet.Image,
                ImageRectSize = sheet.FrameSize,
                ScaleType = Enum.ScaleType.Crop,
            })

            task.spawn(function()
                local frame = 0
                repeat
                    label.ImageRectOffset = sheet.FrameSize * Vector2.new(frame % sheet.Columns, frame // sheet.Columns)
                    frame = (frame + 1) % sheet.Frames
                    task.wait(1 / (sheet.Fps or 12))
                until not label.Parent
            end)

            return label
        end

        local function render(source)
            if typeof(source) == "Color3" then
                source = ColorSequence.new(source)
            end
            if typeof(source) == "ColorSequence" then
                return Creator.New("Frame", { BackgroundColor3 = Color3.new(1, 1, 1) }, {
                    Creator.New("UIGradient", { Color = source, Rotation = 90 }),
                })
            end
            if type(source) == "table" then
                return animate(source)
            end

            local asset = if type(source) == "number" then `rbxassetid://{source}` else source
            local video = asset:match("^video:(.+)")
            asset = video or asset

            if asset:find("^https?://") then
                local extension = (asset:match("^[^?#]+"):match("%.(%w+)$") or "png"):lower()
                assert(extension ~= "gif", "Roblox không phát được GIF, hãy đổi sang .webm hoặc sprite sheet")
                video = video or Videos[extension]
                asset = download(asset, if video and not Videos[extension] then "webm" else extension)
            end

            if video then
                return Creator.New("VideoFrame", {
                    Video = asset,
                    Looped = true,
                    Volume = 0,
                    Playing = true,
                    BackgroundTransparency = 1,
                })
            end

            return Creator.New("ImageLabel", { Image = asset, ScaleType = Enum.ScaleType.Crop })
        end

        return function(custom)
            local holder = Creator.New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 })
            local version = 0

            local function set(source)
                version += 1
                local current = version

                task.spawn(function()
                    local ok, layer = pcall(render, source or Default)
                    if not ok then
                        warn("[Wintra] " .. layer)
                    elseif current ~= version then
                        layer:Destroy()
                    else
                        holder:ClearAllChildren()
                        layer.Size = UDim2.fromScale(1, 1)
                        layer.Parent = holder
                    end
                end)
            end

            set()
            if custom then
                set(custom)
            end

            return holder, set
        end
    end)()
end

do
    Modules.WindowModule = (function()
        local Players = game:GetService("Players")

        local Creator = Modules.CreatorModule
        local Taskbar = Modules.TaskbarModule
        local Wallpaper = Modules.WallpaperModule

        return function(options)
            options = options or {}

            local Window = { Size = Vector2.new(1280, 720), Zoom = options.Scale or 0.9 }
            local scale = Creator.New("UIScale")
            local wallpaper, setWallpaper = Wallpaper(options.Wallpaper)
            Window.SetWallpaper = setWallpaper

            Window.Gui = Creator.New("ScreenGui", { Name = "Wintra" }, {
                Creator.New("Frame", {
                    AnchorPoint = Vector2.one / 2,
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(Window.Size.X, Window.Size.Y),
                    ClipsDescendants = true,
                    ThemeTag = { BackgroundColor3 = "Desktop" },
                }, {
                    scale,
                    wallpaper,
                    Taskbar(options.OnOpen),
                }),
            })

            function Window.Fit()
                local ratio = Window.Gui.AbsoluteSize / Window.Size
                scale.Scale = math.min(ratio.X, ratio.Y) * Window.Zoom
            end

            function Window.SetScale(zoom)
                Window.Zoom = math.clamp(zoom, 0.3, 1)
                Window.Fit()
            end

            function Window.Destroy()
                Creator.Destroy()
                Window.Gui:Destroy()
            end

            Creator.Connect(Window.Gui:GetPropertyChangedSignal("AbsoluteSize"), Window.Fit)
            Window.Gui.Parent = if gethui then gethui() else Players.LocalPlayer.PlayerGui
            Window.Fit()

            return Window
        end
    end)()
end

do
    Modules.InitModule = (function()
        return {
            Window = Modules.WindowModule,
        }
    end)()
end

return Modules.InitModule
