local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local HttpService = Services.HttpService or game:GetService("HttpService")
local Players = Services.Players or game:GetService("Players")

local Library = ctx.Library or {}
ctx.Library = Library

local Config = ctx.Config or {}
local Signals = ctx.Signals or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Settings = Config.Settings or Library.Settings or {}
local Flags = Config.Flags or Library.Flags or {}
local Connection = Signals.Connection or Library.Connection or {}

local Create = Elements.Create
local SetProps = Elements.SetProps
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local MakeDrag = Elements.MakeDrag
local GetStr = Elements.GetStr
local ConnectSave = Config.ConnectSave
local SaveJson = Config.SaveJson
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

local function ensureHyperScale(inst, defaultScale)
	local scale = inst:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Scale = defaultScale or 1
		scale.Parent = inst
	end
	return scale
end

local function getCurrentTheme()
	if type(Themes.GetCurrentTheme) == "function" then
		return Themes.GetCurrentTheme()
	end
	return (Library.Themes and Library.Themes.Darker) or {}
end

local function getThemeValue(key, fallback)
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if val ~= nil then
		return val
	end
	return fallback
end

local function getThemeColor3(key, fallback)
	local val = getThemeValue(key, fallback)
	if typeof(val) == "Color3" then
		return val
	end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then
		return val.Keypoints[1].Value
	end
	return fallback
end

local function getThemeSequence(key, fallback)
	local val = getThemeValue(key, fallback)
	if typeof(val) == "ColorSequence" then
		return val
	end
	if typeof(val) == "Color3" then
		return ColorSequence.new(val)
	end
	return ColorSequence.new(fallback or Color3.fromRGB(20, 20, 20))
end

local function resolveScreenGuiRoot()
	if type(Config.resolveUiRoot) == "function" then
		local root = Config.resolveUiRoot()
		if root then return root end
	end
	if Services.CoreGui then
		return Services.CoreGui
	end
	local lp = Players.LocalPlayer
	return lp and lp:FindFirstChildOfClass("PlayerGui") or nil
end

local function genUiId(len)
	if type(Config.genId) == "function" then
		return Config.genId(len)
	end
	return "NutriexUI_" .. tostring(math.random(100000, 999999))
end

local function addSoftShadow(parent, transparency, spread)
	return Create("ImageLabel", parent, {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.new(1, spread or 24, 1, spread or 24),
		BackgroundTransparency = 1,
		Image = "rbxassetid://6015897843",
		ImageColor3 = Color3.fromRGB(0, 0, 0),
		ImageTransparency = transparency or 0.52,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 499, 499),
		ZIndex = 0
	})
end

function Library:MakeWindow(Configs)
	Configs = Configs or {}
	local WTitle = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Nutriex Hub")
	local WMiniText = hyperStr(Configs[2] or Configs.SubTitle or "")

	Settings.ScriptFile = Configs[3] or Configs.SaveFolder or false

	local function LoadFile()
		local File = Settings.ScriptFile
		if type(File) ~= "string" or not readfile or not isfile then return end

		local success, exists = pcall(isfile, File)
		if success and exists then
			local readSuccess, content = pcall(readfile, File)
			if readSuccess and type(content) == "string" then
				local jsonSuccess, decoded = pcall(function() return HttpService:JSONDecode(content) end)
				if jsonSuccess and type(decoded) == "table" then
					for k, v in pairs(decoded) do
						Flags[k] = v
					end
				end
			end
		end
	end
	LoadFile()

	local SaveData = Library.Save or {}
	local UISizeX = math.clamp((SaveData.UISize and SaveData.UISize[1]) or 452, 430, 1000)
	local UISizeY = math.clamp((SaveData.UISize and SaveData.UISize[2]) or 286, 200, 500)

	local camera = workspace.CurrentCamera
	local viewportSize = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
	local savedScaleRef = SaveData.ScaleValue or 450
	local initialScale = viewportSize.Y / math.clamp(savedScaleRef, 300, 2000)

	local MainUIScale = ctx.MainUIScale
	if not (MainUIScale and MainUIScale.Parent) then
		MainUIScale = Create("UIScale", {
			Scale = initialScale,
			Name = genUiId(8)
		})
		ctx.MainUIScale = MainUIScale
	else
		MainUIScale.Scale = initialScale
	end
	ctx.UIScaleValue = initialScale

	local ScreenGui = ctx.ScreenGui
	if not (ScreenGui and ScreenGui.Parent) then
		ScreenGui = Create("ScreenGui", resolveScreenGuiRoot(), {
			Name = genUiId(14),
			ResetOnSpawn = false,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		}, {
			MainUIScale
		})
		ctx.ScreenGui = ScreenGui
	elseif MainUIScale.Parent ~= ScreenGui then
		MainUIScale.Parent = ScreenGui
	end

	local ValidTabStyles = {
		["Dock Moblie"] = true,
		["Dock PC + Text"] = true
	}
	local CurrentTabStyle = ValidTabStyles[SaveData.TabStyle] and SaveData.TabStyle or "Dock Moblie"

	local function getDockHeight(style)
		return (style == "Dock PC + Text") and 48 or 44
	end

	local function getContrastColor(themeColor, fallbackText)
		if typeof(themeColor) ~= "Color3" then
			return fallbackText
		end
		local lum = (themeColor.R * 0.299) + (themeColor.G * 0.587) + (themeColor.B * 0.114)
		return (lum > 0.65) and Color3.fromRGB(20, 22, 28) or Color3.new(1, 1, 1)
	end

	local hub1 = getThemeValue("Color Hub 1", Color3.fromRGB(15, 15, 18))
	local MainBgColor = typeof(hub1) == "Color3" and hub1 or Color3.fromRGB(255, 255, 255)

	local MainFrame = InsertTheme(Create("ImageButton", ScreenGui, {
		Size = UDim2.fromOffset(UISizeX, UISizeY),
		Position = UDim2.new(0.5, -UISizeX / 2, 0.5, -UISizeY / 2),
		BackgroundTransparency = math.clamp((SaveData.Opacity or 6) / 100, 0, 0.35),
		BackgroundColor3 = MainBgColor,
		ClipsDescendants = false,
		Name = "Hub",
		AutoButtonColor = false
	}), "Main")

	addSoftShadow(MainFrame, 0.48, 26)

	local SurfaceClip = Create("Frame", MainFrame, {
		Name = "SurfaceClip",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 1
	})

	InsertTheme(Create("UIGradient", SurfaceClip, {
		Color = getThemeSequence("Color Hub 1", Color3.fromRGB(16, 16, 22)),
		Rotation = 135
	}), "Gradient")

	local MainCorner = Make("Corner", MainFrame)
	if MainCorner and MainCorner:IsA("UICorner") then
		MainCorner.CornerRadius = UDim.new(0, 14)
	end
	local SurfaceCorner = MainCorner and MainCorner:Clone()
	if SurfaceCorner then SurfaceCorner.Parent = SurfaceClip end

	local MainStroke = InsertTheme(Make("Stroke", MainFrame, {
		Color = getThemeColor3("Color Stroke", Color3.fromRGB(52, 56, 74)),
		Transparency = 0.35,
		Thickness = 1.15
	}), "Stroke")

	MakeDrag(MainFrame)

	local Components = Create("Folder", SurfaceClip, { Name = "Components" })
	local DropdownHolder = Create("Folder", ScreenGui, { Name = "Dropdown" })

	local TOP_BAR_HEIGHT = 36

	local TopBar = Create("Frame", Components, {
		Size = UDim2.new(1, 0, 0, TOP_BAR_HEIGHT),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Name = "Top Bar"
	})

	local AccentDot = InsertTheme(Create("Frame", TopBar, {
		Size = UDim2.fromOffset(7, 7),
		Position = UDim2.new(0, 14, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
		BorderSizePixel = 0,
		ZIndex = 13
	}), "Theme")
	Make("Corner", AccentDot, UDim.new(1, 0))

	local Title = InsertTheme(Create("TextLabel", TopBar, {
		Position = UDim2.new(0, 27, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
		Text = WTitle,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 13.5,
		TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		ZIndex = 13,
		Name = "Title"
	}), "Text")

	local SubBadge = InsertTheme(Create("Frame", TopBar, {
		Visible = WMiniText ~= "",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 18),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(32, 34, 44)),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 13,
		Name = "SubBadge"
	}), "Frame")
	Make("Corner", SubBadge, UDim.new(1, 0))
	Create("UIPadding", SubBadge, {
		PaddingLeft = UDim.new(0, 7),
		PaddingRight = UDim.new(0, 7)
	})

	local SubTitle = InsertTheme(Create("TextLabel", SubBadge, {
		AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Text = WMiniText,
		TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 170, 190)),
		BackgroundTransparency = 1,
		TextSize = 9.5,
		Font = Enum.Font.GothamMedium,
		ZIndex = 14,
		Name = "SubTitle"
	}), "DarkText")

	local function syncTitleBadge()
		if not SubBadge.Visible then return end
		SubBadge.Position = UDim2.new(0, Title.Position.X.Offset + Title.AbsoluteSize.X + 8, 0.5, 0)
	end
	Title:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncTitleBadge)
	task.defer(syncTitleBadge)

	local TopDivider = InsertTheme(Create("Frame", TopBar, {
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.new(0.5, 0, 1, -1),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(52, 56, 74)),
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
		ZIndex = 12,
		Name = "Divider"
	}), "Stroke")

	local TabScrollPadding = Create("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4)
	})

	local TabScrollLayout = Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	local dockHeight = getDockHeight(CurrentTabStyle)

	local MainScroll = InsertTheme(Create("ScrollingFrame", Components, {
		Size = UDim2.new(1, -20, 0, dockHeight - 8),
		Position = UDim2.new(0.5, 0, 1, -8),
		AnchorPoint = Vector2.new(0.5, 1),
		ScrollBarThickness = 0,
		BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(22, 24, 32)),
		BackgroundTransparency = 0.22,
		ScrollBarImageTransparency = 0.3,
		ScrollBarImageColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ClipsDescendants = true,
		BorderSizePixel = 0,
		ZIndex = 14,
		Name = "Tab Scroll"
	}, {
		TabScrollPadding,
		TabScrollLayout
	}), "ScrollBar")
	Make("Corner", MainScroll, UDim.new(0, 14))
	InsertTheme(Make("Stroke", MainScroll, {
		Color = getThemeColor3("Color Stroke", Color3.fromRGB(55, 60, 78)),
		Transparency = 0.45,
		Thickness = 1
	}), "Stroke")

	local Containers = Create("Frame", Components, {
		Size = UDim2.new(1, -12, 1, -(TOP_BAR_HEIGHT + dockHeight + 14)),
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, TOP_BAR_HEIGHT + 4),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 4,
		Name = "Containers"
	})

	local ControlSize1 = MakeDrag(Create("ImageButton", MainFrame, {
		Size = UDim2.new(0, 28, 0, 28),
		Position = UDim2.fromOffset(UISizeX, UISizeY),
		Active = true,
		AnchorPoint = Vector2.new(0.85, 0.85),
		BackgroundTransparency = 1,
		ZIndex = 30,
		Name = "Control Hub Size"
	}))

	local ResizeGrip = InsertTheme(Create("ImageLabel", ControlSize1, {
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://10734935692",
		ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 170, 190)),
		ImageTransparency = 0.55,
		ZIndex = 31
	}), "DarkText")

	ControlSize1.MouseEnter:Connect(function()
		CreateTween({ ResizeGrip, "ImageTransparency", 0.1, 0.14 })
	end)
	ControlSize1.MouseLeave:Connect(function()
		CreateTween({ ResizeGrip, "ImageTransparency", 0.55, 0.14 })
	end)

	local Minimized = false
	local SaveSize = MainFrame.Size
	local ContainerList = {}
	local TabEntries = {}
	local ThemeRefreshers = {}
	local StyleListeners = {}

	local function registerThemeRefresher(fn)
		table.insert(ThemeRefreshers, fn)
	end

	local function registerStyleListener(fn)
		table.insert(StyleListeners, fn)
	end

	local function setContainersScroll(enabled)
		for _, Frame in ipairs(ContainerList) do
			if Frame and Frame.Parent and Frame:IsA("ScrollingFrame") then
				Frame.ScrollingEnabled = enabled
				Frame.ScrollBarImageTransparency = enabled and 0.25 or 1
			end
		end
	end

	local function syncDockAlignment()
		local availW = math.max(1, MainScroll.AbsoluteSize.X - 20)
		local contentW = TabScrollLayout.AbsoluteContentSize.X
		TabScrollLayout.HorizontalAlignment = (contentW > availW)
			and Enum.HorizontalAlignment.Left
			or Enum.HorizontalAlignment.Center
	end

	local function syncContainersPadding(barH)
		local bottomPad = barH + 16
		for _, Frame in ipairs(ContainerList) do
			if Frame and Frame.Parent and Frame:IsA("ScrollingFrame") then
				local pad = Frame:FindFirstChildOfClass("UIPadding")
				if pad then
					pad.PaddingBottom = UDim.new(0, bottomPad)
				end
			end
		end
	end

	local function UpdateLayout()
		if Minimized then return end

		local Pos1 = ControlSize1.Position
		local NewWidth = math.clamp(Pos1.X.Offset, 430, 1000)
		local NewHeight = math.clamp(Pos1.Y.Offset, 200, 500)

		if ControlSize1.Position.X.Offset ~= NewWidth or ControlSize1.Position.Y.Offset ~= NewHeight then
			ControlSize1.Position = UDim2.fromOffset(NewWidth, NewHeight)
		end
		MainFrame.Size = UDim2.fromOffset(NewWidth, NewHeight)

		local barH = getDockHeight(CurrentTabStyle)

		MainScroll.Size = UDim2.new(1, -20, 0, barH - 8)
		MainScroll.Position = UDim2.new(0.5, 0, 1, -8)
		MainScroll.AnchorPoint = Vector2.new(0.5, 1)
		MainScroll.ScrollingDirection = Enum.ScrollingDirection.X
		MainScroll.AutomaticCanvasSize = Enum.AutomaticSize.X

		Containers.Position = UDim2.new(0.5, 0, 0, TOP_BAR_HEIGHT + 4)
		Containers.Size = UDim2.new(1, -12, 1, -(TOP_BAR_HEIGHT + barH + 14))

		syncContainersPadding(barH)
		task.defer(syncDockAlignment)
	end

	TabScrollLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(syncDockAlignment)
	ControlSize1:GetPropertyChangedSignal("Position"):Connect(UpdateLayout)

	if type(ConnectSave) == "function" then
		ConnectSave(ControlSize1, function()
			if not Minimized and type(SaveJson) == "function" then
				Library.Save.UISize = { MainFrame.Size.X.Offset, MainFrame.Size.Y.Offset }
				SaveJson("Nutriex_Config.json", Library.Save)
			end
		end)
	end

	local ButtonsFolder = Create("Frame", TopBar, {
		Size = UDim2.fromOffset(62, 24),
		Position = UDim2.new(1, -10, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 14,
		Name = "Buttons"
	})

	local function makeTopBtn(name, iconId, xOffset)
		local holder = InsertTheme(Create("Frame", ButtonsFolder, {
			Size = UDim2.fromOffset(24, 24),
			Position = UDim2.new(1, xOffset, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(32, 34, 44)),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			ZIndex = 14,
			Name = name .. "Holder"
		}), "Frame")
		Make("Corner", holder, UDim.new(0, 7))

		local btn = InsertTheme(Create("ImageButton", holder, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = iconId,
			ImageTransparency = 0.25,
			ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
			AutoButtonColor = false,
			ZIndex = 15,
			Name = name
		}), "Text")

		Create("UIPadding", btn, {
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
			PaddingLeft = UDim.new(0, 5),
			PaddingRight = UDim.new(0, 5)
		})

		return holder, btn
	end

	local CloseHolder, CloseButton = makeTopBtn("Close", "rbxassetid://10747384394", 0)
	local MinimizeHolder, MinimizeButton = makeTopBtn("Minimize", "rbxassetid://10734896206", -30)

	CloseButton.MouseEnter:Connect(function()
		CreateTween({ CloseHolder, "BackgroundTransparency", 0.15, 0.14 })
		CreateTween({ CloseButton, "ImageTransparency", 0, 0.14 })
		CreateTween({ CloseButton, "ImageColor3", Color3.fromRGB(255, 92, 92), 0.14 })
	end)
	CloseButton.MouseLeave:Connect(function()
		CreateTween({ CloseHolder, "BackgroundTransparency", 0.55, 0.14 })
		CreateTween({ CloseButton, "ImageTransparency", 0.25, 0.14 })
		CreateTween({ CloseButton, "ImageColor3", getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)), 0.14 })
	end)

	MinimizeButton.MouseEnter:Connect(function()
		CreateTween({ MinimizeHolder, "BackgroundTransparency", 0.2, 0.14 })
		CreateTween({ MinimizeButton, "ImageTransparency", 0, 0.14 })
	end)
	MinimizeButton.MouseLeave:Connect(function()
		CreateTween({ MinimizeHolder, "BackgroundTransparency", 0.55, 0.14 })
		CreateTween({ MinimizeButton, "ImageTransparency", 0.25, 0.14 })
	end)

	local Window = {}
	local WaitClick = false

	Window._State = {
		ScreenGui = ScreenGui,
		MainFrame = MainFrame,
		MainScroll = MainScroll,
		Containers = Containers,
		DropdownHolder = DropdownHolder,
		ContainerList = ContainerList,
		TabEntries = TabEntries,
		ThemeRefreshers = ThemeRefreshers,
		RegisterThemeRefresher = registerThemeRefresher,
		RegisterStyleListener = registerStyleListener,
		GetCurrentTabStyle = function() return CurrentTabStyle end,
		GetContrastColor = getContrastColor,
		UpdateLayout = UpdateLayout,
		HyperStr = hyperStr,
	}

	function Window:GetTabStyle()
		return CurrentTabStyle
	end

	function Window:SetTabStyle(style)
		if not ValidTabStyles[style] then
			style = "Dock Moblie"
		end
		CurrentTabStyle = style
		Library.Save = Library.Save or {}
		Library.Save.TabStyle = style
		if type(SaveJson) == "function" then
			pcall(SaveJson, "Nutriex_Config.json", Library.Save)
		end

		local withText = style == "Dock PC + Text"

		TabScrollLayout.FillDirection = Enum.FillDirection.Horizontal
		TabScrollLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		TabScrollLayout.Padding = UDim.new(0, withText and 6 or 8)
		TabScrollPadding.PaddingLeft = UDim.new(0, 10)
		TabScrollPadding.PaddingRight = UDim.new(0, 10)
		TabScrollPadding.PaddingTop = UDim.new(0, 4)
		TabScrollPadding.PaddingBottom = UDim.new(0, 4)

		for _, entry in ipairs(TabEntries) do
			if entry.TabSelect and entry.TabSelect.Parent then
				entry.Selected.Visible = false

				if withText then
					local pillW = math.clamp((entry.DefaultWidth or 88) + 12, 76, 152)
					entry.TabSelect.Size = UDim2.new(0, pillW, 0, 30)
					if entry.HasIcon then
						entry.LabelIcon.Visible = true
						entry.LabelIcon.AnchorPoint = Vector2.new(0, 0.5)
						entry.LabelIcon.Position = UDim2.new(0, 9, 0.5, 0)
						entry.LabelIcon.Size = UDim2.fromOffset(14, 14)
						entry.LabelTitle.Position = UDim2.fromOffset(27, 0)
						entry.LabelTitle.Size = UDim2.new(1, -34, 1, 0)
					else
						entry.LabelTitle.Position = UDim2.fromOffset(10, 0)
						entry.LabelTitle.Size = UDim2.new(1, -20, 1, 0)
					end
					entry.LabelTitle.Visible = true
					entry.LabelTitle.TextTruncate = Enum.TextTruncate.AtEnd
				else
					entry.TabSelect.Size = UDim2.new(0, 44, 0, 28)
					entry.LabelTitle.Visible = false
					if entry.HasIcon then
						entry.LabelIcon.Visible = true
						entry.LabelIcon.AnchorPoint = Vector2.new(0.5, 0.5)
						entry.LabelIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
						entry.LabelIcon.Size = UDim2.fromOffset(16, 16)
					end
				end
			end
		end

		UpdateLayout()

		task.defer(function()
			for i = #StyleListeners, 1, -1 do
				local fn = StyleListeners[i]
				local ok = pcall(fn, style)
				if not ok then
					table.remove(StyleListeners, i)
				end
			end
		end)
	end

	registerThemeRefresher(function()
		if AccentDot and AccentDot.Parent then
			AccentDot.BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
		end
		if TopDivider and TopDivider.Parent then
			TopDivider.BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(52, 56, 74))
		end
		if MainStroke and MainStroke.Parent then
			MainStroke.Color = getThemeColor3("Color Stroke", Color3.fromRGB(52, 56, 74))
		end
	end)

	if Connection and type(Connection.AddConnection) == "function" then
		Connection:AddConnection("ThemeChanged", function()
			for i = #ThemeRefreshers, 1, -1 do
				local fn = ThemeRefreshers[i]
				local ok = pcall(fn)
				if not ok then
					table.remove(ThemeRefreshers, i)
				end
			end
		end)
	end

	function Window:CloseBtn()
		if typeof(Window.Dialog) == "function" then
			Window:Dialog({
				Title = "Close Nutriex Hub",
				Text = "Do you want to close the interface?",
				Options = {
					{ "Confirm", function() ScreenGui:Destroy() end },
					{ "Cancel" }
				}
			})
		else
			ScreenGui:Destroy()
		end
	end

	function Window:MinimizeBtn()
		if WaitClick then return end
		WaitClick = true

		if Minimized then
			MinimizeButton.Image = "rbxassetid://10734896206"
			CreateTween({ MainFrame, "Size", SaveSize, 0.22, true })
			ControlSize1.Visible = true
			TopDivider.Visible = true
			MainScroll.Visible = true
			Containers.Visible = true
			setContainersScroll(true)
			Minimized = false
		else
			MinimizeButton.Image = "rbxassetid://10734924532"
			SaveSize = MainFrame.Size
			ControlSize1.Visible = false
			TopDivider.Visible = false
			MainScroll.Visible = false
			Containers.Visible = false
			setContainersScroll(false)
			CreateTween({ MainFrame, "Size", UDim2.fromOffset(MainFrame.Size.X.Offset, TOP_BAR_HEIGHT), 0.22, true })
			Minimized = true
		end

		WaitClick = false
	end

	function Window:Minimize()
		MainFrame.Visible = not MainFrame.Visible
	end

	CloseButton.Activated:Connect(function() Window:CloseBtn() end)
	MinimizeButton.Activated:Connect(function() Window:MinimizeBtn() end)

	function Window:AddMinimizeButton(MinConfigs)
		MinConfigs = MinConfigs or {}
		local Button = MakeDrag(InsertTheme(Create("ImageButton", ScreenGui, {
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.fromScale(0.08, 0.22),
			BackgroundTransparency = 0.14,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(22, 24, 32)),
			ImageColor3 = Color3.new(1, 1, 1),
			ImageTransparency = 0,
			AutoButtonColor = false,
			Name = "FloatingMinimizeBtn"
		}), "Frame"))

		Button:SetAttribute("KeepImageColor", true)
		Make("Corner", Button, UDim.new(0, 12))
		InsertTheme(Make("Stroke", Button, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(58, 62, 82)),
			Transparency = 0.35
		}), "Stroke")

		local Stroke, Corner
		if MinConfigs.Corner then
			Corner = Make("Corner", Button)
			SetProps(Corner, MinConfigs.Corner)
		end
		if MinConfigs.Stroke then
			Stroke = InsertTheme(Make("Stroke", Button), "Stroke")
			SetProps(Stroke, MinConfigs.Stroke)
		end
		if MinConfigs.Button then
			SetProps(Button, MinConfigs.Button)
			if MinConfigs.Button.ImageColor3 == nil then
				Button.ImageColor3 = Color3.new(1, 1, 1)
			end
			if MinConfigs.Button.ImageTransparency == nil then
				Button.ImageTransparency = 0
			end
		end

		Button.Activated:Connect(function() Window:Minimize() end)
		return { Stroke = Stroke, Corner = Corner, Button = Button }
	end

	function Window:Set(Val1, Val2)
		if type(Val1) == "string" then
			Title.Text = hyperStr(Val1)
			task.defer(syncTitleBadge)
		end
		if type(Val2) == "string" then
			local txt = hyperStr(Val2)
			SubTitle.Text = txt
			SubBadge.Visible = txt ~= ""
			task.defer(syncTitleBadge)
		end
	end

	function Window:Dialog(Configs)
		if MainFrame:FindFirstChild("Dialog") then return end
		if Minimized then Window:MinimizeBtn() end

		local DTitle = hyperStr(Configs[1] or Configs.Title or "Dialog")
		local DText = hyperStr(Configs[2] or Configs.Text or "This is a Dialog")
		local DOptions = Configs[3] or Configs.Options or {}

		local Screen = Create("Frame", MainFrame, {
			BackgroundTransparency = 1,
			Active = true,
			BackgroundColor3 = Color3.fromRGB(4, 6, 10),
			Size = UDim2.fromScale(1, 1),
			Name = "Dialog",
			ZIndex = 50
		})
		if MainCorner then MainCorner:Clone().Parent = Screen end

		local Frame = InsertTheme(Create("Frame", Screen, {
			Active = true,
			Size = UDim2.fromOffset(286, 172),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(22, 24, 32)),
			BorderSizePixel = 0,
			ZIndex = 51
		}), "Frame")
		Make("Gradient", Frame, { Rotation = 270 })
		Make("Corner", Frame, UDim.new(0, 12))
		InsertTheme(Make("Stroke", Frame, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(60, 65, 86)),
			Transparency = 0.3
		}), "Stroke")

		local DialogScale = ensureHyperScale(Frame, 0.88)

		local AccentStrip = InsertTheme(Create("Frame", Frame, {
			Size = UDim2.new(1, -30, 0, 2),
			Position = UDim2.fromOffset(15, 38),
			BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 52
		}), "Theme")

		InsertTheme(Create("TextLabel", Frame, {
			Font = Enum.Font.GothamBold,
			Size = UDim2.new(1, -30, 0, 22),
			Text = DTitle,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
			TextSize = 14.5,
			Position = UDim2.fromOffset(15, 12),
			BackgroundTransparency = 1,
			ZIndex = 52
		}), "Text")

		InsertTheme(Create("TextLabel", Frame, {
			Font = Enum.Font.Gotham,
			Size = UDim2.new(1, -30, 0, 62),
			Text = DText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(185, 190, 208)),
			TextSize = 12,
			Position = UDim2.fromOffset(15, 48),
			BackgroundTransparency = 1,
			TextWrapped = true,
			ZIndex = 52
		}), "DarkText")

		local ButtonsHolder = Create("Frame", Frame, {
			Size = UDim2.new(1, -26, 0, 34),
			Position = UDim2.new(0, 13, 1, -13),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundTransparency = 1,
			ZIndex = 52
		})

		Create("UIListLayout", ButtonsHolder, {
			Padding = UDim.new(0, 8),
			VerticalAlignment = Enum.VerticalAlignment.Center,
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center
		})

		CreateTween({ Screen, "BackgroundTransparency", 0.45, 0.16 })
		CreateTween({ DialogScale, "Scale", 1, 0.18 })

		local ButtonsList, Dialog = {}, {}

		function Dialog:Button(BtnConfigs)
			local Name = hyperStr(BtnConfigs[1] or BtnConfigs.Name or BtnConfigs.Title or "Confirm")
			local Callback = BtnConfigs[2] or BtnConfigs.Callback or function() end
			local isPrimary = (#ButtonsList == 0)

			local Button = InsertTheme(Create("TextButton", ButtonsHolder, {
				Text = Name,
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
				TextColor3 = isPrimary
					and getContrastColor(getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)), Color3.new(1, 1, 1))
					or getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
				BackgroundColor3 = isPrimary
					and getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
					or getThemeColor3("Color Hub 2", Color3.fromRGB(28, 30, 40)),
				AutoButtonColor = true,
				BorderSizePixel = 0,
				ZIndex = 53
			}), isPrimary and "Theme" or "Frame")
			Make("Corner", Button, UDim.new(0, 8))
			if not isPrimary then
				InsertTheme(Make("Stroke", Button, {
					Color = getThemeColor3("Color Stroke", Color3.fromRGB(60, 65, 86)),
					Transparency = 0.45
				}), "Stroke")
			end

			table.insert(ButtonsList, Button)
			local TotalButtons = #ButtonsList
			for _, btn in ipairs(ButtonsList) do
				btn.Size = UDim2.new(1 / TotalButtons, -(((TotalButtons - 1) * 8) / TotalButtons), 1, 0)
			end

			Button.Activated:Connect(function()
				Dialog:Close()
				task.spawn(Callback)
			end)
		end

		function Dialog:Close()
			CreateTween({ Screen, "BackgroundTransparency", 1, 0.12 })
			CreateTween({ DialogScale, "Scale", 0.88, 0.12, true })
			if Screen and Screen.Parent then Screen:Destroy() end
		end

		for _, btnData in ipairs(DOptions) do
			Dialog:Button(btnData)
		end

		return Dialog
	end

	if type(ctx.OnWindowCreated) == "function" then
		pcall(ctx.OnWindowCreated, Window, ctx)
	end

	return Window
end

ctx.Window = Library.MakeWindow
return Library.MakeWindow