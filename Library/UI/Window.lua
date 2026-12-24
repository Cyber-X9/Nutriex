local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local HttpService = Services.HttpService or game:GetService("HttpService")
local Players = Services.Players or game:GetService("Players")
local TweenService = Services.TweenService or game:GetService("TweenService")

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

function Library:MakeWindow(Configs)
	Configs = Configs or {}
	local WTitle = Configs[1] or Configs.Name or Configs.Title or "Nutriex Hub"
	local WMiniText = Configs[2] or Configs.SubTitle or ""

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
	local UISizeX = math.clamp((SaveData.UISize and SaveData.UISize[1]) or 441, 430, 1000)
	local UISizeY = math.clamp((SaveData.UISize and SaveData.UISize[2]) or 275, 200, 500)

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
		return (style == "Dock PC + Text") and 46 or 44
	end

	local function getContrastColor(themeColor, fallbackText)
		if typeof(themeColor) ~= "Color3" then
			return fallbackText
		end
		local lum = (themeColor.R * 0.299) + (themeColor.G * 0.587) + (themeColor.B * 0.114)
		return (lum > 0.65) and Color3.fromRGB(20, 22, 28) or Color3.new(1, 1, 1)
	end

	local hub1 = getThemeValue("Color Hub 1", Color3.fromRGB(15, 15, 15))
	local MainBgColor = typeof(hub1) == "Color3" and hub1 or Color3.fromRGB(255, 255, 255)

	local MainFrame = InsertTheme(Create("ImageButton", ScreenGui, {
		Size = UDim2.fromOffset(UISizeX, UISizeY),
		Position = UDim2.new(0.5, -UISizeX / 2, 0.5, -UISizeY / 2),
		BackgroundTransparency = (SaveData.Opacity or 5) / 100,
		BackgroundColor3 = MainBgColor,
		ClipsDescendants = true,
		Name = "Hub",
		AutoButtonColor = false
	}), "Main")

	InsertTheme(Create("UIGradient", MainFrame, {
		Color = getThemeSequence("Color Hub 1", Color3.fromRGB(15, 15, 15)),
		Rotation = 45
	}), "Gradient")

	local MainCorner = Make("Corner", MainFrame)
	if MainCorner and MainCorner:IsA("UICorner") then
		MainCorner.CornerRadius = UDim.new(0, 10)
	end

	InsertTheme(Make("Stroke", MainFrame, {
		Color = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35)),
		Transparency = 0.4
	}), "Stroke")

	MakeDrag(MainFrame)

	local Components = Create("Folder", MainFrame, { Name = "Components" })
	local DropdownHolder = Create("Folder", ScreenGui, { Name = "Dropdown" })

	local TopBar = Create("Frame", Components, {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundTransparency = 1,
		Name = "Top Bar"
	})

	local Title = InsertTheme(Create("TextLabel", TopBar, {
		Position = UDim2.new(0, 15, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.XY,
		Text = WTitle,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 13,
		TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
		BackgroundTransparency = 1,
		Font = Enum.Font.Ubuntu,
		Name = "Title"
	}), "Text")

	local SubTitle = InsertTheme(Create("TextLabel", Title, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(1, 6, 0.85, 0),
		Text = WMiniText,
		TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(130, 130, 130)),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		TextSize = 9,
		Font = Enum.Font.Ubuntu,
		Name = "SubTitle"
	}), "DarkText")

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
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	local dockHeight = getDockHeight(CurrentTabStyle)

	local MainScroll = InsertTheme(Create("ScrollingFrame", Components, {
		Size = UDim2.new(1, -16, 0, dockHeight - 8),
		Position = UDim2.new(0.5, 0, 1, -4),
		AnchorPoint = Vector2.new(0.5, 1),
		ScrollBarThickness = 0,
		BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(20, 20, 26)),
		BackgroundTransparency = 0.25,
		ScrollBarImageTransparency = 0.3,
		ScrollBarImageColor3 = getThemeColor3("Color Theme", Color3.fromRGB(255, 255, 255)),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ClipsDescendants = true,
		BorderSizePixel = 0,
		ZIndex = 10,
		Name = "Tab Scroll"
	}, {
		TabScrollPadding,
		TabScrollLayout
	}), "ScrollBar")
	Make("Corner", MainScroll, UDim.new(0, 14))
	InsertTheme(Make("Stroke", MainScroll, {
		Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)),
		Transparency = 0.55,
		Thickness = 1
	}), "Stroke")

	local Containers = Create("Frame", Components, {
		Size = UDim2.new(1, 0, 1, -(TopBar.Size.Y.Offset + dockHeight + 6)),
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 0, 0, TopBar.Size.Y.Offset),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Name = "Containers"
	})

	local ControlSize1 = MakeDrag(Create("ImageButton", MainFrame, {
		Size = UDim2.new(0, 35, 0, 35),
		Position = UDim2.fromOffset(UISizeX, UISizeY),
		Active = true,
		AnchorPoint = Vector2.new(0.8, 0.8),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Name = "Control Hub Size"
	}))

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
		local bottomPad = barH + 14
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

		local topH = TopBar.Size.Y.Offset
		local barH = getDockHeight(CurrentTabStyle)

		MainScroll.Size = UDim2.new(1, -16, 0, barH - 8)
		MainScroll.Position = UDim2.new(0.5, 0, 1, -4)
		MainScroll.AnchorPoint = Vector2.new(0.5, 1)
		MainScroll.ScrollingDirection = Enum.ScrollingDirection.X
		MainScroll.AutomaticCanvasSize = Enum.AutomaticSize.X

		Containers.Position = UDim2.new(0, 0, 0, topH)
		Containers.Size = UDim2.new(1, 0, 1, -(topH + barH + 6))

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

	local ButtonsFolder = Create("Folder", TopBar, { Name = "Buttons" })

	local CloseButton = InsertTheme(Create("ImageButton", {
		Size = UDim2.new(0, 15, 0, 15),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://10747384394",
		ImageTransparency = 0.3,
		ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
		AutoButtonColor = false,
		Name = "Close"
	}), "Text")

	local MinimizeButton = InsertTheme(Create("ImageButton", {
		Size = UDim2.new(0, 15, 0, 15),
		Position = UDim2.new(1, -34, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://10734896206",
		ImageTransparency = 0.3,
		ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
		AutoButtonColor = false,
		Name = "Minimize"
	}), "Text")

	CloseButton.Parent = ButtonsFolder
	MinimizeButton.Parent = ButtonsFolder

	CloseButton.MouseEnter:Connect(function()
		CreateTween({ CloseButton, "ImageTransparency", 0, 0.15 })
		CreateTween({ CloseButton, "ImageColor3", Color3.fromRGB(255, 75, 75), 0.15 })
	end)
	CloseButton.MouseLeave:Connect(function()
		CreateTween({ CloseButton, "ImageTransparency", 0.3, 0.15 })
		CreateTween({ CloseButton, "ImageColor3", getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), 0.15 })
	end)

	MinimizeButton.MouseEnter:Connect(function()
		CreateTween({ MinimizeButton, "ImageTransparency", 0, 0.15 })
	end)
	MinimizeButton.MouseLeave:Connect(function()
		CreateTween({ MinimizeButton, "ImageTransparency", 0.3, 0.15 })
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
				Title = "Close",
				Text = "You Want Close Nutriex Hub?",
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
			MainScroll.Visible = true
			Containers.Visible = true
			setContainersScroll(true)
			Minimized = false
		else
			MinimizeButton.Image = "rbxassetid://10734924532"
			SaveSize = MainFrame.Size
			ControlSize1.Visible = false
			MainScroll.Visible = false
			Containers.Visible = false
			setContainersScroll(false)
			CreateTween({ MainFrame, "Size", UDim2.fromOffset(MainFrame.Size.X.Offset, TopBar.Size.Y.Offset), 0.22, true })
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
			Size = UDim2.fromOffset(35, 35),
			Position = UDim2.fromScale(0.08, 0.22),
			BackgroundTransparency = 0.2,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(20, 20, 20)),
			ImageColor3 = Color3.new(1, 1, 1),
			ImageTransparency = 0,
			AutoButtonColor = false,
			Name = "FloatingMinimizeBtn"
		}), "Frame"))

		Button:SetAttribute("KeepImageColor", true)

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
		if type(Val1) == "string" then Title.Text = Val1 end
		if type(Val2) == "string" then SubTitle.Text = Val2 end
	end

	function Window:Dialog(Configs)
		if MainFrame:FindFirstChild("Dialog") then return end
		if Minimized then Window:MinimizeBtn() end

		local DTitle = Configs[1] or Configs.Title or "Dialog"
		local DText = Configs[2] or Configs.Text or "This is a Dialog"
		local DOptions = Configs[3] or Configs.Options or {}

		local Screen = InsertTheme(Create("Frame", MainFrame, {
			BackgroundTransparency = 1,
			Active = true,
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(0, 0, 0)),
			Size = UDim2.new(1, 0, 1, 0),
			Name = "Dialog",
			ZIndex = 50
		}), "Stroke")
		if MainCorner then MainCorner:Clone().Parent = Screen end

		local Frame = InsertTheme(Create("Frame", Screen, {
			Active = true,
			Size = UDim2.fromOffset(270, 165),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(20, 20, 20)),
			BorderSizePixel = 0,
			ZIndex = 51
		}), "Frame")
		Make("Gradient", Frame, { Rotation = 270 })
		Make("Corner", Frame, UDim.new(0, 10))
		InsertTheme(Make("Stroke", Frame), "Stroke")

		local DialogScale = ensureHyperScale(Frame, 0.85)

		InsertTheme(Create("TextLabel", Frame, {
			Font = Enum.Font.Ubuntu,
			Size = UDim2.new(1, -30, 0, 22),
			Text = DTitle,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
			TextSize = 15,
			Position = UDim2.fromOffset(15, 12),
			BackgroundTransparency = 1,
			ZIndex = 52
		}), "Text")

		InsertTheme(Create("TextLabel", Frame, {
			Font = Enum.Font.Ubuntu,
			Size = UDim2.new(1, -30, 0, 55),
			Text = DText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(180, 180, 180)),
			TextSize = 12,
			Position = UDim2.fromOffset(15, 38),
			BackgroundTransparency = 1,
			TextWrapped = true,
			ZIndex = 52
		}), "DarkText")

		local ButtonsHolder = Create("Frame", Frame, {
			Size = UDim2.new(1, -24, 0, 34),
			Position = UDim2.new(0, 12, 1, -12),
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

		CreateTween({ Screen, "BackgroundTransparency", 0.4, 0.15 })
		CreateTween({ DialogScale, "Scale", 1, 0.15 })

		local ButtonsList, Dialog = {}, {}

		function Dialog:Button(BtnConfigs)
			local Name = BtnConfigs[1] or BtnConfigs.Name or BtnConfigs.Title or "Confirm"
			local Callback = BtnConfigs[2] or BtnConfigs.Callback or function() end

			local Button = InsertTheme(Create("TextButton", ButtonsHolder, {
				Text = Name,
				Font = Enum.Font.Ubuntu,
				TextSize = 12,
				TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
				BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(15, 15, 15)),
				AutoButtonColor = true,
				BorderSizePixel = 0,
				ZIndex = 53
			}), "Frame")
			Make("Corner", Button, UDim.new(0, 6))
			InsertTheme(Make("Stroke", Button), "Stroke")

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
			CreateTween({ DialogScale, "Scale", 0.85, 0.12, true })
			if Screen and Screen.Parent then Screen:Destroy() end
		end

		for _, btnData in ipairs(DOptions) do
			Dialog:Button(btnData)
		end

		return Dialog
	end

		local function attachNotifyApi(targetLibrary, targetWindow)
		if type(targetLibrary) ~= "table" then return end
		if targetLibrary._NutriexNotifyAttached and not targetWindow then
			return
		end

		local winState = (type(targetWindow) == "table" and targetWindow._State) or {}
		local winGui = winState.ScreenGui
		local winRefresher = winState.RegisterThemeRefresher or registerThemeRefresher

		local function resolveNotifyParent()
			local root = resolveScreenGuiRoot()
			if not root then
				return (winGui and winGui.Parent and winGui) or ctx.ScreenGui
			end
			local existing = root:FindFirstChild("NutriexNotifyGui")
			if existing and existing:IsA("ScreenGui") then
				return existing
			end
			return Create("ScreenGui", root, {
				Name = "NutriexNotifyGui",
				ResetOnSpawn = false,
				IgnoreGuiInset = true,
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				DisplayOrder = 999
			})
		end

		local MAX_VISIBLE = 3
		local activeToasts = {}
		local holderFrame = nil
		local boundGui = nil
		local notifyOrder = 0

		local function ensureHolder()
			local parentGui = resolveNotifyParent()
			if not parentGui then return nil end

			if holderFrame and holderFrame.Parent and boundGui == parentGui then
				return holderFrame
			end

			boundGui = parentGui
			holderFrame = Create("Frame", parentGui, {
				Name = "NutriexNotifyHolder",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -12, 1, -12),
				Size = UDim2.new(0, 268, 1, -24),
				BackgroundTransparency = 1,
				ZIndex = 95
			})

			Create("UIListLayout", holderFrame, {
				Padding = UDim.new(0, 7),
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Bottom,
				SortOrder = Enum.SortOrder.LayoutOrder
			})

			return holderFrame
		end

		local TYPE_COLORS = {
			info = function() return getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)) end,
			success = function() return Color3.fromRGB(52, 199, 118) end,
			warning = function() return Color3.fromRGB(245, 176, 48) end,
			error = function() return Color3.fromRGB(235, 78, 86) end
		}

		local TYPE_ICONS = {
			info = "rbxassetid://10723415903",
			success = "rbxassetid://10709790644",
			warning = "rbxassetid://10709752996",
			error = "rbxassetid://10747384394"
		}

		local function playTween(inst, props, time, style, dir)
			if not inst or not inst.Parent then return nil end
			local info = TweenInfo.new(
				time or 0.2,
				style or Enum.EasingStyle.Quint,
				dir or Enum.EasingDirection.Out
			)
			local tw = TweenService:Create(inst, info, props)
			tw:Play()
			return tw
		end

		local function dismissToast(toast)
			if not toast or toast.Closing then return end
			toast.Closing = true
			toast.Alive = false

			local idx = table.find(activeToasts, toast)
			if idx then
				table.remove(activeToasts, idx)
			end

			if toast.BarTween then
				pcall(function() toast.BarTween:Cancel() end)
			end

			local slot = toast.Slot
			local inner = toast.Inner
			local scale = toast.Scale
			if slot and slot.Parent then
				if inner then
					playTween(inner, { Position = UDim2.fromOffset(300, 0) }, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				end
				if scale then
					playTween(scale, { Scale = 0.92 }, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				end
				if toast.Canvas then
					playTween(toast.Canvas, { GroupTransparency = 1 }, 0.18)
				end
				task.delay(0.22, function()
					if slot and slot.Parent then
						slot:Destroy()
					end
				end)
			end
		end

		local function trimQueue()
			while #activeToasts > MAX_VISIBLE do
				dismissToast(activeToasts[1])
			end
		end

		local function Notify(Configs)
			if type(Configs) == "string" then
				Configs = { Content = Configs }
			end
			Configs = Configs or {}

			local holder = ensureHolder()
			if not holder then return nil end

			local titleText = hyperStr(Configs[1] or Configs.Title or "Nutriex Hub")
			local bodyText = hyperStr(Configs[2] or Configs.Content or Configs.Text or Configs.Desc or "")
			local duration = tonumber(Configs.Duration or Configs.Time) or 3.5
			if duration < 0 then duration = 0 end

			local kind = string.lower(tostring(Configs.Type or Configs.Kind or "info"))
			local accentResolver = TYPE_COLORS[kind] or TYPE_COLORS.info
			local iconAsset = Configs.Icon or TYPE_ICONS[kind] or TYPE_ICONS.info

			local actionText = Configs.ActionText or Configs.ButtonText
			local actionCallback = Configs.Callback or Configs.OnAction

			notifyOrder += 1
			local toast = {
				Closing = false,
				Alive = true,
				Order = notifyOrder
			}

			local slot = Create("Frame", holder, {
				Name = "NotifySlot",
				LayoutOrder = toast.Order,
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 96
			})
			toast.Slot = slot

			local canUseCanvas = pcall(function() return Instance.new("CanvasGroup") end)
			local inner = Create(canUseCanvas and "CanvasGroup" or "Frame", slot, {
				Name = "NotifyInner",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(300, 0),
				BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(22, 22, 28)),
				BackgroundTransparency = canUseCanvas and 0 or 0.08,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				ZIndex = 97
			})
			if canUseCanvas then
				inner.GroupTransparency = 1
				toast.Canvas = inner
			end
			toast.Inner = inner

			local innerScale = ensureHyperScale(inner, 0.94)
			toast.Scale = innerScale

			Make("Corner", inner, UDim.new(0, 9))
			InsertTheme(Create("UIGradient", inner, {
				Color = getThemeSequence("Color Hub 1", Color3.fromRGB(18, 18, 22)),
				Rotation = 45
			}), "Gradient")

			local stroke = InsertTheme(Make("Stroke", inner, {
				Color = getThemeColor3("Color Stroke", Color3.fromRGB(48, 52, 68)),
				Transparency = 0.35,
				Thickness = 1
			}), "Stroke")

			local accentBar = Create("Frame", inner, {
				Size = UDim2.new(0, 3, 1, 0),
				Position = UDim2.new(0, 0, 0, 0),
				BackgroundColor3 = accentResolver(),
				BorderSizePixel = 0,
				ZIndex = 98
			})

			local contentPad = Create("Frame", inner, {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 98
			})
			Create("UIPadding", contentPad, {
				PaddingTop = UDim.new(0, 9),
				PaddingBottom = UDim.new(0, 11),
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 10)
			})

			local bodyStack = Create("Frame", contentPad, {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				ZIndex = 98
			})
			Create("UIListLayout", bodyStack, {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder
			})

			local topRow = Create("Frame", bodyStack, {
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				ZIndex = 99
			})

			local icon = Create("ImageLabel", topRow, {
				Size = UDim2.fromOffset(13, 13),
				Position = UDim2.new(0, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1,
				Image = iconAsset,
				ImageColor3 = accentResolver(),
				ZIndex = 99
			})

			local titleLabel = InsertTheme(Create("TextLabel", topRow, {
				Size = UDim2.new(1, -34, 1, 0),
				Position = UDim2.fromOffset(19, 0),
				BackgroundTransparency = 1,
				Font = Enum.Font.Ubuntu,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
				Text = titleText,
				ZIndex = 99
			}), "Text")

			local closeBtn = InsertTheme(Create("ImageButton", topRow, {
				Size = UDim2.fromOffset(14, 14),
				Position = UDim2.new(1, 0, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundTransparency = 1,
				AutoButtonColor = false,
				Image = "rbxassetid://10747384394",
				ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)),
				ZIndex = 100
			}), "DarkText")

			if bodyText ~= "" then
				InsertTheme(Create("TextLabel", bodyStack, {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Font = Enum.Font.Ubuntu,
					TextSize = 11,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(185, 185, 198)),
					Text = bodyText,
					LayoutOrder = 2,
					ZIndex = 99
				}), "DarkText")
			end

			if actionText and type(actionCallback) == "function" then
				local actionBtn = InsertTheme(Create("TextButton", bodyStack, {
					Size = UDim2.new(1, 0, 0, 22),
					BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(32, 32, 40)),
					BackgroundTransparency = 0.2,
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Font = Enum.Font.Ubuntu,
					TextSize = 11,
					TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
					Text = hyperStr(actionText),
					LayoutOrder = 3,
					ZIndex = 99
				}), "Frame")
				Make("Corner", actionBtn, UDim.new(0, 6))
				actionBtn.Activated:Connect(function()
					task.spawn(actionCallback)
					dismissToast(toast)
				end)
			end

			local progressBg = Create("Frame", inner, {
				Size = UDim2.new(1, 0, 0, 2),
				Position = UDim2.new(0, 0, 1, -2),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.88,
				BorderSizePixel = 0,
				ZIndex = 99
			})
			local progressFill = Create("Frame", progressBg, {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundColor3 = accentResolver(),
				BorderSizePixel = 0,
				ZIndex = 100
			})

			winRefresher(function()
				if not toast.Alive or not inner or not inner.Parent then return end
				local c = accentResolver()
				accentBar.BackgroundColor3 = c
				icon.ImageColor3 = c
				progressFill.BackgroundColor3 = c
				stroke.Color = getThemeColor3("Color Stroke", Color3.fromRGB(48, 52, 68))
			end)

			closeBtn.Activated:Connect(function()
				dismissToast(toast)
			end)

			table.insert(activeToasts, toast)
			trimQueue()

			playTween(inner, { Position = UDim2.fromOffset(0, 0) }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			playTween(innerScale, { Scale = 1 }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			if toast.Canvas then
				playTween(toast.Canvas, { GroupTransparency = 0 }, 0.22)
			end

			if duration > 0 then
				toast.BarTween = playTween(progressFill, { Size = UDim2.new(0, 0, 1, 0) }, duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
				task.delay(duration, function()
					if toast.Alive then
						dismissToast(toast)
					end
				end)
			else
				progressBg.Visible = false
			end

			local api = {}
			function api:Close() dismissToast(toast) end
			function api:SetTitle(v) titleLabel.Text = hyperStr(v) end
			return api
		end

		targetLibrary.Notify = Notify
		ctx.Notify = Notify
		targetLibrary._NutriexNotifyAttached = true

		if type(targetWindow) == "table" then
			targetWindow.Notify = function(_, cfg)
				return Notify(cfg)
			end
		end
	end

	if type(ctx.OnWindowCreated) == "function" then
		pcall(ctx.OnWindowCreated, Window, ctx)
	end

	return Window
end

ctx.Window = Library.MakeWindow
return Library.MakeWindow