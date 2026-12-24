local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local GuiService = Services.GuiService or game:GetService("GuiService")

local Library = ctx.Library or {}
ctx.Library = Library
Library.Options = Library.Options or {}

local Config = ctx.Config or {}
local Signals = ctx.Signals or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Flags = Config.Flags or Library.Flags or {}
local Funcs = Signals.Funcs or {}

local Create = Elements.Create
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local ButtonFrame = Elements.ButtonFrame
local GetStr = Elements.GetStr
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
	if type(Themes.GetThemeColor3) == "function" then
		return Themes.GetThemeColor3(key, fallback)
	end
	local val = getThemeValue(key, fallback)
	if typeof(val) == "Color3" then return val end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then return val.Keypoints[1].Value end
	return fallback
end

local function getThemeSequence(key, fallback)
	if type(Themes.GetThemeSequence) == "function" then
		return Themes.GetThemeSequence(key, fallback)
	end
	local val = getThemeValue(key, fallback)
	if typeof(val) == "ColorSequence" then return val end
	if typeof(val) == "Color3" then return ColorSequence.new(val) end
	return ColorSequence.new(fallback or Color3.fromRGB(20, 20, 20))
end

local function CheckFlag(name)
	if type(Config.CheckFlag) == "function" then
		return Config.CheckFlag(name)
	end
	return type(name) == "string" and Flags[name] ~= nil
end

local function GetFlag(name)
	if type(Config.GetFlag) == "function" then
		return Config.GetFlag(name)
	end
	return type(name) == "string" and Flags[name]
end

local function SetFlag(flag, value)
	if type(Config.SetFlag) == "function" then
		Config.SetFlag(flag, value)
	elseif flag then
		Flags[flag] = value
	end
end

local function attachTabComponents(Tab, Window)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	local winState = (type(Window) == "table" and Window._State) or {}
	local MainFrame = winState.MainFrame
	local ScreenGui = winState.ScreenGui
	local DropdownHolder = winState.DropdownHolder or ScreenGui
	local registerThemeRefresher = winState.RegisterThemeRefresher or function() end

	function Tab:AddSection(Configs)
		local rawName = type(Configs) == "string" and Configs
			or (type(Configs) == "table" and (Configs[1] or Configs.Name or Configs.Title or Configs.Section))
			or "Section"
		local SectionName = hyperStr(rawName)

		local SectionFrame = Create("Frame", Container, {
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			Name = "Option"
		})
		ensureHyperScale(SectionFrame, 1)

		local LeftLine = InsertTheme(Create("Frame", SectionFrame, {
			Size = UDim2.new(0.5, -64, 0, 1),
			Position = UDim2.new(0, 4, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(65, 68, 82)),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0
		}), "Stroke")

		local RightLine = InsertTheme(Create("Frame", SectionFrame, {
			Size = UDim2.new(0.5, -64, 0, 1),
			Position = UDim2.new(1, -4, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(65, 68, 82)),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0
		}), "Stroke")

		local SectionLabel = InsertTheme(Create("TextLabel", SectionFrame, {
			Font = Enum.Font.Ubuntu,
			Text = SectionName,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
			Size = UDim2.new(0, 120, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextSize = 12,
			TextTransparency = 0.15,
			TextXAlignment = Enum.TextXAlignment.Center
		}), "Text")

		local function syncLines()
			if not SectionLabel.Parent then return end
			local textW = math.clamp(SectionLabel.AbsoluteSize.X, 40, 260)
			local halfGap = (textW * 0.5) + 12
			LeftLine.Size = UDim2.new(0.5, -halfGap, 0, 1)
			RightLine.Size = UDim2.new(0.5, -halfGap, 0, 1)
		end

		SectionLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncLines)
		task.defer(syncLines)

		local Section = {}
		table.insert(Library.Options, { type = "Section", Name = SectionName, func = Section })

		function Section:Visible(Bool)
			if Bool == nil then
				SectionFrame.Visible = not SectionFrame.Visible
				return SectionFrame.Visible
			end
			SectionFrame.Visible = Bool
		end
		function Section:Destroy() SectionFrame:Destroy() end
		function Section:Set(New)
			if New then
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(65, 68, 82))
				SectionName = hyperStr(New)
				SectionLabel.Text = SectionName
				task.defer(syncLines)
				CreateTween({ SectionLabel, "TextTransparency", 0, 0.12 })
				CreateTween({ LeftLine, "BackgroundColor3", activeTheme, 0.14 })
				CreateTween({ RightLine, "BackgroundColor3", activeTheme, 0.14 })
				task.delay(0.22, function()
					if SectionLabel and SectionLabel.Parent then
						CreateTween({ SectionLabel, "TextTransparency", 0.15, 0.18 })
						CreateTween({ LeftLine, "BackgroundColor3", activeStroke, 0.22 })
						CreateTween({ RightLine, "BackgroundColor3", activeStroke, 0.22 })
					end
				end)
			end
		end
		function Section:Get() return SectionName end
		return Section
	end

	function Tab:AddParagraph(Configs)
		Configs = Configs or {}
		local PName = Configs[1] or Configs.Title or "Paragraph"
		local PDesc = Configs[2] or Configs.Text or ""
		local Frame, LabelFunc = ButtonFrame(Container, PName, PDesc, UDim2.new(1, -16))

		local Paragraph = {}
		function Paragraph:Visible(...) Funcs:ToggleVisible(Frame, ...) end
		function Paragraph:Destroy() Frame:Destroy() end
		function Paragraph:SetTitle(Val) LabelFunc:SetTitle(hyperStr(Val)) end
		function Paragraph:SetDesc(Val) LabelFunc:SetDesc(hyperStr(Val)) end
		function Paragraph:Set(Val1, Val2)
			if Val1 and Val2 then
				LabelFunc:SetTitle(hyperStr(Val1))
				LabelFunc:SetDesc(hyperStr(Val2))
			elseif Val1 then
				LabelFunc:SetDesc(hyperStr(Val1))
			end
		end
		return Paragraph
	end

	function Tab:AddButton(Configs)
		Configs = Configs or {}
		local BName = Configs[1] or Configs.Name or Configs.Title or "Button!"
		local BDescription = Configs.Desc or Configs.Description or ""
		local Callback = Funcs:GetCallback(Configs, 2)

		local FButton, LabelFunc = ButtonFrame(Container, BName, BDescription, UDim2.new(1, -16))
		local FScale = ensureHyperScale(FButton, 1)

		local ButtonIcon = InsertTheme(Create("ImageLabel", FButton, {
			Size = UDim2.new(0, 15, 0, 15),
			Position = UDim2.new(1, -12, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 1,
			Image = "rbxassetid://10709791437",
			ImageTransparency = 0.25,
			ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
		}), "Text")

		FButton.MouseEnter:Connect(function()
			CreateTween({ ButtonIcon, "ImageTransparency", 0, 0.15 })
			CreateTween({ ButtonIcon, "Position", UDim2.new(1, -9, 0.5, 0), 0.16, false, Enum.EasingStyle.Quint, Enum.EasingDirection.Out })
		end)
		FButton.MouseLeave:Connect(function()
			CreateTween({ FScale, "Scale", 1, 0.14 })
			CreateTween({ ButtonIcon, "ImageTransparency", 0.25, 0.15 })
			CreateTween({ ButtonIcon, "Position", UDim2.new(1, -12, 0.5, 0), 0.18, false, Enum.EasingStyle.Quint, Enum.EasingDirection.Out })
		end)
		FButton.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				CreateTween({ FScale, "Scale", 0.985, 0.1 })
			end
		end)
		FButton.Activated:Connect(function()
			CreateTween({ FScale, "Scale", 1, 0.16 })
			Funcs:FireCallback(Callback)
		end)

		local Button = {}
		function Button:Visible(...) Funcs:ToggleVisible(FButton, ...) end
		function Button:Destroy() FButton:Destroy() end
		function Button:Callback(...) Funcs:InsertCallback(Callback, ...) end
		function Button:Set(Val1, Val2)
			if type(Val1) == "string" and type(Val2) == "string" then
				LabelFunc:SetTitle(Val1)
				LabelFunc:SetDesc(Val2)
			elseif type(Val1) == "string" then
				LabelFunc:SetTitle(Val1)
			elseif type(Val1) == "function" then
				Callback = Val1
			end
		end
		return Button
	end

	function Tab:AddToggle(Configs)
		Configs = Configs or {}
		local TName = Configs[1] or Configs.Name or Configs.Title or "Toggle"
		local TDesc = Configs.Desc or Configs.Description or ""
		local Callback = Funcs:GetCallback(Configs, 3)
		local Flag = Configs[4] or Configs.Flag or false
		local Default = Configs[2] or Configs.Default or false
		if CheckFlag(Flag) then Default = GetFlag(Flag) end

		local Button, LabelFunc = ButtonFrame(Container, TName, TDesc, UDim2.new(1, -56))

		local ToggleHolder = InsertTheme(Create("Frame", Button, {
			Size = UDim2.new(0, 40, 0, 20),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35)),
			BackgroundTransparency = 0.15
		}), "Stroke")
		Make("Corner", ToggleHolder, UDim.new(1, 0))

		local Slider = Create("Frame", ToggleHolder, {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5)
		})

		local ToggleKnob = InsertTheme(Create("Frame", Slider, {
			Size = UDim2.new(0, 14, 0, 14),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
		}), "Theme")
		Make("Corner", ToggleKnob, UDim.new(1, 0))

		local ToggleToken = 0
		local function SetToggle(Val, silent)
			ToggleToken += 1
			local token = ToggleToken
			Default = Val == true
			SetFlag(Flag, Default)
			if not silent then
				Funcs:FireCallback(Callback, Default)
			end

			local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
			local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35))
			local activeText = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255))

			if Default then
				CreateTween({ ToggleHolder, "BackgroundColor3", activeTheme, 0.2 })
				CreateTween({ ToggleHolder, "BackgroundTransparency", 0.72, 0.2 })
				CreateTween({ ToggleKnob, "BackgroundColor3", activeText, 0.18 })
				CreateTween({ ToggleKnob, "BackgroundTransparency", 0, 0.18 })
				CreateTween({ ToggleKnob, "Size", UDim2.new(0, 18, 0, 14), 0.12 })
				CreateTween({ ToggleKnob, "Position", UDim2.new(1, 0, 0.5, 0), 0.22 })
				CreateTween({ ToggleKnob, "AnchorPoint", Vector2.new(1, 0.5), 0.2 })
			else
				CreateTween({ ToggleHolder, "BackgroundColor3", activeStroke, 0.2 })
				CreateTween({ ToggleHolder, "BackgroundTransparency", 0.15, 0.2 })
				CreateTween({ ToggleKnob, "BackgroundColor3", activeTheme, 0.18 })
				CreateTween({ ToggleKnob, "BackgroundTransparency", 0.55, 0.18 })
				CreateTween({ ToggleKnob, "Size", UDim2.new(0, 18, 0, 14), 0.12 })
				CreateTween({ ToggleKnob, "Position", UDim2.new(0, 0, 0.5, 0), 0.22 })
				CreateTween({ ToggleKnob, "AnchorPoint", Vector2.new(0, 0.5), 0.2 })
			end

			task.delay(0.14, function()
				if token == ToggleToken and ToggleKnob and ToggleKnob.Parent then
					CreateTween({ ToggleKnob, "Size", UDim2.new(0, 14, 0, 14), 0.16 })
				end
			end)
		end

		registerThemeRefresher(function()
			if ToggleHolder and ToggleHolder.Parent then
				SetToggle(Default, true)
			end
		end)

		task.defer(SetToggle, Default, false)
		Button.Activated:Connect(function() SetToggle(not Default, false) end)

		local ToggleApi = {}
		function ToggleApi:Visible(...) Funcs:ToggleVisible(Button, ...) end
		function ToggleApi:Destroy() ToggleToken += 1; Button:Destroy() end
		function ToggleApi:Callback(...)
			local extra = { ... }
			if #extra > 0 then Funcs:InsertCallback(Callback, table.unpack(extra)) end
		end
		function ToggleApi:Set(Val1, Val2)
			if type(Val1) == "string" and type(Val2) == "string" then
				LabelFunc:SetTitle(Val1); LabelFunc:SetDesc(Val2)
			elseif type(Val1) == "string" then
				LabelFunc:SetTitle(Val1)
			elseif type(Val1) == "boolean" then
				SetToggle(Val1, Val2 == true)
			elseif type(Val1) == "function" then
				Callback = Val1
			end
		end
		return ToggleApi
	end

	function Tab:AddDropdown(Configs)
		Configs = Configs or {}
		local DName = Configs[1] or Configs.Name or Configs.Title or "Dropdown"
		local DDesc = Configs.Desc or Configs.Description or ""
		local DOptions = Configs[2] or Configs.Options or {}
		local OpDefault = Configs[3] or Configs.Default or {}
		local Flag = Configs[5] or Configs.Flag or false
		local DMultiSelect = Configs.MultiSelect or false
		local Callback = Funcs:GetCallback(Configs, 4)

		local DROP_WIDTH = 116
		local MAX_VISIBLE_OPTIONS = 6
		local OPTION_HEIGHT = 22
		local OPTION_GAP = 3
		local SEARCH_BAR_HEIGHT = 24

		local Button, _ = ButtonFrame(Container, DName, DDesc, UDim2.new(1, -142))

		local SelectedFrame = InsertTheme(Create("Frame", Button, {
			Size = UDim2.new(0, 108, 0, 22),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 35)),
			BackgroundTransparency = 0.14,
			BorderSizePixel = 0
		}), "Frame")
		Make("Corner", SelectedFrame, UDim.new(0, 7))

		local SelectedStroke = InsertTheme(Create("UIStroke", SelectedFrame, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)), Thickness = 1, Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		}), "Stroke")

		local ActiveLabel = InsertTheme(Create("TextLabel", SelectedFrame, {
			Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 8, 0, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Ubuntu, TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), Text = "..."
		}), "Text")

		local Arrow = InsertTheme(Create("ImageLabel", SelectedFrame, {
			Size = UDim2.new(0, 12, 0, 12), Position = UDim2.new(1, -7, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
			Image = "rbxassetid://10709791523", ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), ImageTransparency = 0.35, BackgroundTransparency = 1
		}), "Text")

		local NoClickFrame = Create("Frame", DropdownHolder, {
			Name = "AntiClick", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Visible = false, Active = false, ZIndex = 60
		})

		local DropFrame = InsertTheme(Create("Frame", NoClickFrame, {
			Size = UDim2.new(0, DROP_WIDTH, 0, 0), BackgroundTransparency = 1, BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(24, 24, 30)),
			AnchorPoint = Vector2.new(0, 1), Name = "DropdownFrame", ClipsDescendants = true, Active = true, ZIndex = 61
		}), "Frame")
		Make("Corner", DropFrame, UDim.new(0, 9))
		InsertTheme(Create("UIGradient", DropFrame, {
			Color = getThemeSequence("Color Hub 1", Color3.fromRGB(18, 18, 18)),
			Rotation = 45
		}), "Gradient")

		local DropStroke = InsertTheme(Create("UIStroke", DropFrame, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)), Thickness = 1, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		}), "Stroke")
		local DropScale = ensureHyperScale(DropFrame, 0.92)

		local SearchHolder = InsertTheme(Create("Frame", DropFrame, {
			Name = "SearchHolder", Size = UDim2.new(1, -10, 0, 20), Position = UDim2.new(0, 5, 0, 5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 35)),
			BackgroundTransparency = 0.2, BorderSizePixel = 0, Active = true, ZIndex = 64
		}), "Frame")
		Make("Corner", SearchHolder, UDim.new(0, 6))
		local SearchStroke = InsertTheme(Create("UIStroke", SearchHolder, { Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)), Thickness = 1, Transparency = 0.45 }), "Stroke")
		local SearchIcon = InsertTheme(Create("ImageLabel", SearchHolder, {
			Size = UDim2.new(0, 11, 0, 11), Position = UDim2.new(0, 6, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			Image = "rbxassetid://10734943674", ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)), BackgroundTransparency = 1, ZIndex = 65
		}), "DarkText")
		local SearchBox = InsertTheme(Create("TextBox", SearchHolder, {
			Name = "SearchBox", Size = UDim2.new(1, -22, 1, 0), Position = UDim2.new(0, 20, 0, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Ubuntu, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), PlaceholderText = "Search...", PlaceholderColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)),
			ClearTextOnFocus = false, Text = "", ZIndex = 65
		}), "Text")

		local ScrollFrame = InsertTheme(Create("ScrollingFrame", DropFrame, {
			ScrollBarImageColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)), Size = UDim2.new(1, 0, 1, -SEARCH_BAR_HEIGHT - 4),
			Position = UDim2.new(0, 0, 0, SEARCH_BAR_HEIGHT + 4), ScrollBarThickness = 2,
			BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
			ScrollingDirection = Enum.ScrollingDirection.Y, AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Active = true, ZIndex = 62
		}, {
			Create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 5) }),
			Create("UIListLayout", { Padding = UDim.new(0, OPTION_GAP) })
		}), "ScrollBar")

		local ScrollSize, WaitClick = SEARCH_BAR_HEIGHT + 12, false
		local lastOpenTick = 0
		local FilterOptions

		local function getScaleFactor()
			local s = ctx.UIScaleValue
			return (type(s) == "number" and s > 0) and s or 1
		end

		local function isPointInsideGui(gui, pos)
			if not gui or not gui.Visible then return false end
			local absPos, absSize = gui.AbsolutePosition, gui.AbsoluteSize
			return pos.X >= absPos.X and pos.X <= (absPos.X + absSize.X) and pos.Y >= absPos.Y and pos.Y <= (absPos.Y + absSize.Y)
		end

		local function GetFrameSize() return UDim2.fromOffset(DROP_WIDTH, ScrollSize) end

		local function CalculatePos()
			if not SelectedFrame.Parent or not ScreenGui then return end
			local uiScaleFactor = getScaleFactor()
			local FramePos = SelectedFrame.AbsolutePosition
			local ScreenSize = ScreenGui.AbsoluteSize
			local ClampX = math.clamp((FramePos.X / uiScaleFactor), 0, math.max(0, (ScreenSize.X / uiScaleFactor) - DropFrame.Size.X.Offset))
			local ClampY = math.clamp((FramePos.Y / uiScaleFactor), 0, ScreenSize.Y / uiScaleFactor)
			local AnchorPoint = FramePos.Y > ScreenSize.Y / 1.4 and 1 or ScrollSize > 110 and 0.5 or 0
			DropFrame.AnchorPoint = Vector2.new(0, AnchorPoint)
			CreateTween({ DropFrame, "Position", UDim2.fromOffset(ClampX, ClampY), 0.14 })
		end

		local function Disable()
			if not NoClickFrame.Visible or WaitClick then return end
			WaitClick = true
			local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62))
			local activeText = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
			CreateTween({ SelectedStroke, "Color", activeStroke, 0.18 })
			CreateTween({ SelectedStroke, "Transparency", 0.35, 0.18 })
			CreateTween({ Arrow, "Rotation", 0, 0.2 })
			CreateTween({ Arrow, "ImageColor3", activeText, 0.18 })
			CreateTween({ Arrow, "ImageTransparency", 0.35, 0.18 })
			CreateTween({ DropScale, "Scale", 0.92, 0.18 })
			CreateTween({ DropFrame, "BackgroundTransparency", 1, 0.18 })
			if DropStroke then CreateTween({ DropStroke, "Transparency", 1, 0.18 }) end
			CreateTween({ DropFrame, "Size", UDim2.new(0, DROP_WIDTH, 0, 0), 0.22 })
			task.delay(0.23, function()
				if NoClickFrame and NoClickFrame.Parent then
					NoClickFrame.Visible = false
					SearchBox.Text = ""
					if FilterOptions then FilterOptions("") end
				end
				WaitClick = false
			end)
		end

		local function CalculateSize()
			local Count = 0
			for _, Frame in ipairs(ScrollFrame:GetChildren()) do
				if Frame:IsA("GuiObject") and Frame.Name == "Option" and Frame.Visible then Count += 1 end
			end
			local visibleRows = math.clamp(Count, 0, MAX_VISIBLE_OPTIONS)
			local listHeight = visibleRows > 0 and (visibleRows * OPTION_HEIGHT) + ((visibleRows - 1) * OPTION_GAP) or 0
			ScrollSize = SEARCH_BAR_HEIGHT + listHeight + 13
			if NoClickFrame.Visible then
				CreateTween({ DropFrame, "Size", GetFrameSize(), 0.2 })
			end
		end

		local function Minimize()
			if WaitClick then return end
			if NoClickFrame.Visible then
				Disable()
			else
				WaitClick = true
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				SearchBox.Text = ""
				if FilterOptions then FilterOptions("") end
				CalculatePos()
				CalculateSize()
				lastOpenTick = tick()
				NoClickFrame.Visible = true
				DropFrame.BackgroundTransparency = 1
				DropScale.Scale = 0.9
				if DropStroke then DropStroke.Transparency = 1 end

				CreateTween({ SelectedStroke, "Color", activeTheme, 0.18 })
				CreateTween({ SelectedStroke, "Transparency", 0.1, 0.18 })
				Arrow.Image = "rbxassetid://10709790948"
				CreateTween({ Arrow, "Rotation", 180, 0.22 })
				CreateTween({ Arrow, "ImageColor3", activeTheme, 0.18 })
				CreateTween({ Arrow, "ImageTransparency", 0.05, 0.18 })
				CreateTween({ DropFrame, "BackgroundTransparency", 0.06, 0.2 })
				if DropStroke then CreateTween({ DropStroke, "Transparency", 0.3, 0.2 }) end
				CreateTween({ DropScale, "Scale", 1, 0.24 })
				CreateTween({ DropFrame, "Size", GetFrameSize(), 0.26 })
				task.delay(0.27, function() WaitClick = false end)
			end
		end

		local AddNewOptions, GetOptions, AddOption, RemoveOption, Select, Selected, Options do
			local Default = type(OpDefault) ~= "table" and { OpDefault } or OpDefault
			Options = {}
			Selected = DMultiSelect and {} or (CheckFlag(Flag) and GetFlag(Flag) or Default[1])

			if DMultiSelect then
				for index, Value in pairs(CheckFlag(Flag) and GetFlag(Flag) or Default) do
					if type(index) == "string" and (DOptions[index] or table.find(DOptions, index)) then
						Selected[index] = Value
					elseif DOptions[Value] then
						Selected[Value] = true
					end
				end
			end

			local function CallbackSelected()
				SetFlag(Flag, DMultiSelect and Selected or tostring(Selected or "..."))
				Funcs:FireCallback(Callback, Selected)
			end

			local function UpdateLabel()
				if DMultiSelect then
					local list = {}
					for index, Value in pairs(Selected) do
						if Value then table.insert(list, index) end
					end
					ActiveLabel.Text = #list > 0 and table.concat(list, ", ") or "..."
				else
					ActiveLabel.Text = tostring(Selected or "...")
				end
			end

			local function UpdateSelected()
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				local activeSurface = getThemeColor3("Color Hub 2", Color3.fromRGB(24, 24, 30))
				for _, v in pairs(Options) do
					local isSel = DMultiSelect and v.Stats or (v.Value == Selected)
					local nodes = v.nodes
					CreateTween({ nodes[1], "BackgroundColor3", isSel and activeTheme or activeSurface, 0.2 })
					CreateTween({ nodes[1], "BackgroundTransparency", isSel and 0.84 or 1, 0.2 })
					CreateTween({ nodes[2], "BackgroundColor3", activeTheme, 0.2 })
					CreateTween({ nodes[2], "BackgroundTransparency", isSel and 0 or 1, 0.22 })
					CreateTween({ nodes[2], "Size", isSel and UDim2.fromOffset(3, 13) or UDim2.fromOffset(3, 4), 0.24 })
					CreateTween({ nodes[3], "TextTransparency", isSel and 0 or 0.42, 0.22 })
				end
				UpdateLabel()
			end

			registerThemeRefresher(function()
				if SelectedFrame and SelectedFrame.Parent then
					UpdateSelected()
				end
			end)

			FilterOptions = function(query)
				local needle = string.lower(tostring(query or "")):gsub("^%s+", ""):gsub("%s+$", "")
				for _, entry in pairs(Options) do
					local btn = entry.nodes and entry.nodes[1]
					if btn then
						btn.Visible = (needle == "") or (string.find(string.lower(entry.Name), needle, 1, true) ~= nil)
					end
				end
				ScrollFrame.CanvasPosition = Vector2.zero
				CalculateSize()
			end

			Select = function(Option)
				if not Option then return end
				if DMultiSelect then
					Option.Stats = not Option.Stats
					Selected[Option.Name] = Option.Stats
					CallbackSelected()
				else
					Selected = Option.Value
					CallbackSelected()
					Disable()
				end
				UpdateSelected()
			end

			AddOption = function(index, Value)
				local actualValue = Value ~= nil and Value or index
				local Name = tostring(type(index) == "string" and index or actualValue)
				if Options[Name] then return end

				Options[Name] = { index = index, Value = actualValue, Name = Name, Stats = false }
				if DMultiSelect then
					local Stats = Selected[Name]
					Selected[Name] = Stats or false
					Options[Name].Stats = Stats
				end

				local activeSurface = getThemeColor3("Color Hub 2", Color3.fromRGB(24, 24, 30))
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				local activeText = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))

				local OptionButton = Make("Button", ScrollFrame, {
					Name = "Option", Size = UDim2.new(1, 0, 0, OPTION_HEIGHT),
					BackgroundColor3 = activeSurface, BackgroundTransparency = 1, ZIndex = 63
				})
				Make("Corner", OptionButton, UDim.new(0, 6))

				local IsSelected = InsertTheme(Create("Frame", OptionButton, {
					Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(0, 3, 0, 4),
					BackgroundColor3 = activeTheme, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), ZIndex = 64
				}), "Theme")
				Make("Corner", IsSelected, UDim.new(0, 2))

				local OptionName = InsertTheme(Create("TextLabel", OptionButton, {
					Size = UDim2.new(1, -17, 1, 0), Position = UDim2.new(0, 12, 0, 0),
					Text = Name, TextColor3 = activeText, Font = Enum.Font.Ubuntu, TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1,
					TextTransparency = 0.42, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 64
				}), "Text")

				OptionButton.MouseEnter:Connect(function()
					local isCurrent = DMultiSelect and Options[Name].Stats or (Options[Name].Value == Selected)
					if not isCurrent then
						CreateTween({ OptionButton, "BackgroundColor3", getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), 0.14 })
						CreateTween({ OptionButton, "BackgroundTransparency", 0.93, 0.14 })
					end
				end)
				OptionButton.MouseLeave:Connect(UpdateSelected)
				OptionButton.Activated:Connect(function() Select(Options[Name]) end)

				Options[Name].nodes = { OptionButton, IsSelected, OptionName }
			end

			RemoveOption = function(index, Value)
				local Name = tostring(type(index) == "string" and index or Value)
				local entry = Options[Name]
				if entry then
					if DMultiSelect then Selected[Name] = nil elseif Selected == entry.Value then Selected = nil end
					if entry.nodes and entry.nodes[1] then entry.nodes[1]:Destroy() end
					table.clear(entry)
					Options[Name] = nil
				end
			end

			GetOptions = function() return Options end

			AddNewOptions = function(List, Clear)
				if Clear then
					for k, v in pairs(Options) do RemoveOption(k, v.Value) end
				end
				for k, v in pairs(List or {}) do AddOption(k, v) end
				CallbackSelected()
				UpdateSelected()
				FilterOptions(SearchBox.Text)
			end

			for k, v in pairs(DOptions or {}) do AddOption(k, v) end
			CallbackSelected()
			UpdateSelected()
		end

		SearchBox.Focused:Connect(function()
			local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
			CreateTween({ SearchStroke, "Color", activeTheme, 0.15 })
			CreateTween({ SearchStroke, "Transparency", 0.2, 0.15 })
			CreateTween({ SearchIcon, "ImageColor3", activeTheme, 0.15 })
		end)
		SearchBox.FocusLost:Connect(function()
			CreateTween({ SearchStroke, "Color", getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)), 0.15 })
			CreateTween({ SearchStroke, "Transparency", 0.45, 0.15 })
			CreateTween({ SearchIcon, "ImageColor3", getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)), 0.15 })
		end)
		SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
			if FilterOptions then FilterOptions(SearchBox.Text) end
		end)

		Button.MouseEnter:Connect(function()
			if not NoClickFrame.Visible then CreateTween({ SelectedStroke, "Transparency", 0.15, 0.16 }) end
		end)
		Button.MouseLeave:Connect(function()
			if not NoClickFrame.Visible then CreateTween({ SelectedStroke, "Transparency", 0.35, 0.18 }) end
		end)

		Button.Activated:Connect(Minimize)

		local outsideInputConn = UserInputService.InputBegan:Connect(function(input)
			if not NoClickFrame.Visible or WaitClick then return end
			if tick() - lastOpenTick < 0.08 then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				local pos = input.Position
				if not isPointInsideGui(DropFrame, pos) and not isPointInsideGui(SelectedFrame, pos) then
					Disable()
				end
			end
		end)
		local visConn = MainFrame and MainFrame:GetPropertyChangedSignal("Visible"):Connect(Disable)
		local posConn = SelectedFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(CalculatePos)

		CalculatePos()
		CalculateSize()

		local Dropdown = {}
		function Dropdown:Visible(...) Funcs:ToggleVisible(Button, ...) end
		function Dropdown:Destroy()
			if outsideInputConn then outsideInputConn:Disconnect() outsideInputConn = nil end
			if visConn then visConn:Disconnect() visConn = nil end
			if posConn then posConn:Disconnect() posConn = nil end
			NoClickFrame:Destroy()
			Button:Destroy()
		end
		function Dropdown:Callback(...)
			local extra = { ... }
			if #extra > 0 then Funcs:InsertCallback(Callback, table.unpack(extra)) end
			Funcs:FireCallback(Callback, Selected)
		end
		function Dropdown:Add(...)
			local NewOptions = { ... }
			if type(NewOptions[1]) == "table" then
				for k, v in pairs(NewOptions[1]) do AddOption(k, v) end
			else
				for _, Name in ipairs(NewOptions) do AddOption(Name) end
			end
			FilterOptions(SearchBox.Text)
			UpdateSelected()
		end
		function Dropdown:Remove(Option)
			for index, Value in pairs(GetOptions()) do
				if (type(Option) == "number" and index == Option) or Value.Name == Option then
					RemoveOption(index, Value.Value)
				end
			end
			FilterOptions(SearchBox.Text)
			UpdateSelected()
		end
		function Dropdown:Select(Option)
			if type(Option) == "string" then
				for _, Val in pairs(Options) do if Val.Name == Option then Select(Val) end end
			elseif type(Option) == "number" then
				local i = 0
				for _, Val in pairs(Options) do i += 1; if i == Option then Select(Val) end end
			end
		end
		function Dropdown:Set(Val1, Clear)
			if type(Val1) == "table" then AddNewOptions(Val1, not Clear)
			elseif type(Val1) == "function" then Callback = Val1 end
		end
		return Dropdown
	end

	function Tab:AddSlider(Configs)
		Configs = Configs or {}
		local SName = Configs[1] or Configs.Name or Configs.Title or "Slider!"
		local SDesc = Configs.Desc or Configs.Description or ""
		local RawMin = Configs[2] or Configs.MinValue or Configs.Min or 10
		local RawMax = Configs[3] or Configs.MaxValue or Configs.Max or 100
		local Increase = Configs[4] or Configs.Increase or 1
		if type(Increase) ~= "number" or Increase <= 0 then Increase = 1 end

		local Callback = Funcs:GetCallback(Configs, 6)
		local Flag = Configs[7] or Configs.Flag or false
		local Default = Configs[5] or Configs.Default or RawMin
		if CheckFlag(Flag) and type(GetFlag(Flag)) == "number" then Default = GetFlag(Flag) end

		local MinVal, MaxVal = RawMin, RawMax
		local Button, LabelFunc = ButtonFrame(Container, SName, SDesc, UDim2.new(1, -180))

		local SliderHolder = Create("TextButton", Button, {
			Size = UDim2.new(0.45, 0, 1, 0), Position = UDim2.new(1, -10, 0, 0),
			AnchorPoint = Vector2.new(1, 0), AutoButtonColor = false, Text = "", BackgroundTransparency = 1
		})

		local SliderBar = InsertTheme(Create("Frame", SliderHolder, {
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35)),
			Size = UDim2.new(1, -45, 0, 6), Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5), BorderSizePixel = 0
		}), "Stroke")
		Make("Corner", SliderBar, UDim.new(1, 0))

		local Indicator = InsertTheme(Create("Frame", SliderBar, {
			BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			Size = UDim2.fromScale(0.3, 1), BorderSizePixel = 0
		}), "Theme")
		Make("Corner", Indicator, UDim.new(1, 0))

		InsertTheme(Create("UIGradient", Indicator, {
			Name = "SliderGlow",
			Color = getThemeSequence("Color Theme", Color3.fromRGB(88, 101, 242)),
			Rotation = 0
		}), "Gradient")

		local SliderIcon = InsertTheme(Create("Frame", SliderBar, {
			Size = UDim2.new(0, 14, 0, 14), BackgroundColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
			Position = UDim2.fromScale(0.3, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 2
		}), "Text")
		Make("Corner", SliderIcon, UDim.new(1, 0))

		local KnobStroke = InsertTheme(Create("UIStroke", SliderIcon, {
			Color = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)), Transparency = 0.72, Thickness = 2
		}), "Theme")

		local LabelVal = InsertTheme(Create("TextLabel", SliderHolder, {
			Size = UDim2.new(0, 38, 0, 20), AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0), BackgroundTransparency = 1,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			Font = Enum.Font.FredokaOne, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right
		}), "Text")

		local CurrentValue = Default
		local isDragging = false
		local activeInput = nil

		local function roundStep(val)
			local stepped = math.floor((val / Increase) + 0.5) * Increase
			stepped = math.clamp(stepped, MinVal, MaxVal)
			return math.floor(stepped * 100 + 0.5) / 100
		end

		local function UpdateLabel(NewValue)
			local Number = roundStep(NewValue)
			CurrentValue = Number
			LabelVal.Text = tostring(Number)
			Funcs:FireCallback(Callback, CurrentValue)
		end

		local function ControlPos(inputPos)
			local inset = GuiService:GetGuiInset()
			local rawX = (inputPos and inputPos.X) or (UserInputService:GetMouseLocation().X - inset.X)
			local barLeft = SliderBar.AbsolutePosition.X
			local barWidth = math.max(SliderBar.AbsoluteSize.X, 1)
			local ScaledPos = math.clamp((rawX - barLeft) / barWidth, 0, 1)
			SliderIcon.Position = UDim2.new(ScaledPos, 0, 0.5, 0)
		end

		local function UpdateValues()
			local SliderPos = math.clamp(SliderIcon.Position.X.Scale, 0, 1)
			Indicator.Size = UDim2.new(SliderPos, 0, 1, 0)
			UpdateLabel(MinVal + (SliderPos * (MaxVal - MinVal)))
		end

		SliderHolder.MouseEnter:Connect(function()
			if not isDragging then
				CreateTween({ SliderIcon, "Size", UDim2.new(0, 16, 0, 16), 0.16 })
				CreateTween({ KnobStroke, "Transparency", 0.35, 0.16 })
			end
		end)
		SliderHolder.MouseLeave:Connect(function()
			if not isDragging then
				CreateTween({ SliderIcon, "Size", UDim2.new(0, 14, 0, 14), 0.16 })
				CreateTween({ KnobStroke, "Transparency", 0.72, 0.16 })
			end
		end)

		SliderHolder.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				isDragging = true
				activeInput = input
				CreateTween({ SliderBar, "Size", UDim2.new(1, -45, 0, 8), 0.14 })
				CreateTween({ SliderIcon, "Size", UDim2.new(0, 18, 0, 18), 0.14 })
				CreateTween({ KnobStroke, "Transparency", 0.15, 0.14 })
				Container.ScrollingEnabled = false
				ControlPos(input.Position)
			end
		end)

		local moveConn = UserInputService.InputChanged:Connect(function(input)
			if isDragging and input == activeInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				ControlPos(input.Position)
			end
		end)

		local endConn = UserInputService.InputEnded:Connect(function(input)
			if isDragging and input == activeInput then
				isDragging = false
				activeInput = nil
				CreateTween({ SliderBar, "Size", UDim2.new(1, -45, 0, 6), 0.18 })
				CreateTween({ SliderIcon, "Size", UDim2.new(0, 14, 0, 14), 0.18 })
				CreateTween({ KnobStroke, "Transparency", 0.72, 0.18 })
				if Container and Container.Parent then Container.ScrollingEnabled = true end
				SetFlag(Flag, CurrentValue)
			end
		end)

		local function SetSlider(NewValue)
			if type(NewValue) ~= "number" or isDragging then return end
			local clamped = roundStep(NewValue)
			local span = math.max(MaxVal - MinVal, 1e-6)
			local SliderPos = math.clamp((clamped - MinVal) / span, 0, 1)
			SetFlag(Flag, clamped)
			CreateTween({ SliderIcon, "Position", UDim2.fromScale(SliderPos, 0.5), 0.24 })
		end

		SliderIcon:GetPropertyChangedSignal("Position"):Connect(UpdateValues)
		task.defer(function() SetSlider(Default); UpdateValues() end)

		local Slider = {}
		function Slider:Set(NewVal1, NewVal2)
			if NewVal1 and NewVal2 then LabelFunc:SetTitle(NewVal1); LabelFunc:SetDesc(NewVal2)
			elseif type(NewVal1) == "string" then LabelFunc:SetTitle(NewVal1)
			elseif type(NewVal1) == "function" then Callback = NewVal1
			elseif type(NewVal1) == "number" then SetSlider(NewVal1) end
		end
		function Slider:Callback(...)
			local extra = { ... }
			if #extra > 0 then Funcs:InsertCallback(Callback, table.unpack(extra)) end
			Funcs:FireCallback(Callback, tonumber(CurrentValue))
		end
		function Slider:Visible(...) Funcs:ToggleVisible(Button, ...) end
		function Slider:Destroy()
			if moveConn then moveConn:Disconnect() moveConn = nil end
			if endConn then endConn:Disconnect() endConn = nil end
			if Container and Container.Parent then Container.ScrollingEnabled = true end
			Button:Destroy()
		end
		return Slider
	end

	function Tab:AddTextBox(Configs)
		Configs = Configs or {}
		local TName = Configs[1] or Configs.Name or Configs.Title or "Text Box"
		local TDesc = Configs.Desc or Configs.Description or ""
		local TDefault = Configs[2] or Configs.Default or ""
		local TPlaceholderText = Configs[5] or Configs.PlaceholderText or "Input..."
		local TClearText = Configs[3] or Configs.ClearText or false
		local Callback = Funcs:GetCallback(Configs, 4)

		if type(TDefault) ~= "string" then TDefault = tostring(TDefault) end
		if TDefault:gsub(" ", ""):len() < 1 then TDefault = "" end

		local Button, LabelFunc = ButtonFrame(Container, TName, TDesc, UDim2.new(1, -184))

		local SelectedFrame = InsertTheme(Create("Frame", Button, {
			Size = UDim2.new(0, 156, 0, 24), Position = UDim2.new(1, -10, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(26, 26, 32)), BackgroundTransparency = 0.14, BorderSizePixel = 0
		}), "Frame")
		Make("Corner", SelectedFrame, UDim.new(1, 0))

		local FocusGlow = InsertTheme(Create("Frame", SelectedFrame, {
			Name = "FocusGlow", Size = UDim2.new(1, 6, 1, 6), Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)), BackgroundTransparency = 1, ZIndex = 0
		}), "Theme")
		Make("Corner", FocusGlow, UDim.new(1, 0))

		local BoxStroke = InsertTheme(Create("UIStroke", SelectedFrame, { Color = getThemeColor3("Color Stroke", Color3.fromRGB(55, 55, 65)), Thickness = 1.1, Transparency = 0.35 }), "Stroke")

		local Pencil = InsertTheme(Create("ImageLabel", SelectedFrame, {
			Size = UDim2.new(0, 12, 0, 12), Position = UDim2.new(0, 9, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
			Image = "rbxassetid://15637081879", BackgroundTransparency = 1, ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), ImageTransparency = 0.45, ZIndex = 2
		}), "Text")

		local TextBoxInput = InsertTheme(Create("TextBox", SelectedFrame, {
			Size = UDim2.new(1, -44, 1, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 26, 0.5, 0),
			BackgroundTransparency = 1, Font = Enum.Font.Ubuntu, TextSize = 11.5, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), PlaceholderColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(135, 135, 150)),
			ClearTextOnFocus = TClearText, PlaceholderText = TPlaceholderText, Text = TDefault, ClipsDescendants = true, ZIndex = 2
		}), "Text")

		local ClearBtn = InsertTheme(Create("ImageButton", SelectedFrame, {
			Size = UDim2.new(0, 13, 0, 13), Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 1, Image = "rbxassetid://10747384394", ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			ImageTransparency = 0.55, Visible = TDefault ~= "", AutoButtonColor = false, ZIndex = 3
		}), "Text")

		local TextBox = { OnChanging = false }
		local isFocused = false

		local function SyncClearVisibility() ClearBtn.Visible = TextBoxInput.Text ~= "" end
		local function FireInput()
			local Text = TextBoxInput.Text
			if TextBox.OnChanging then
				Text = TextBox.OnChanging(Text) or Text
				if TextBoxInput.Text ~= Text then TextBoxInput.Text = Text end
			end
			SyncClearVisibility()
			Funcs:FireCallback(Callback, Text)
		end

		Button.MouseEnter:Connect(function() if not isFocused then CreateTween({ BoxStroke, "Transparency", 0.12, 0.16 }) end end)
		Button.MouseLeave:Connect(function() if not isFocused then CreateTween({ BoxStroke, "Transparency", 0.35, 0.18 }) end end)
		ClearBtn.Activated:Connect(function() TextBoxInput.Text = ""; SyncClearVisibility(); FireInput() end)
		TextBoxInput:GetPropertyChangedSignal("Text"):Connect(function()
			SyncClearVisibility()
			if TextBox.OnChanging then
				local updated = TextBox.OnChanging(TextBoxInput.Text)
				if type(updated) == "string" and updated ~= TextBoxInput.Text then TextBoxInput.Text = updated end
			end
		end)

		TextBoxInput.Focused:Connect(function()
			isFocused = true
			local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
			CreateTween({ SelectedFrame, "BackgroundTransparency", 0.04, 0.2 })
			CreateTween({ FocusGlow, "BackgroundTransparency", 0.88, 0.22 })
			CreateTween({ Pencil, "ImageTransparency", 0, 0.18 })
			CreateTween({ Pencil, "ImageColor3", activeTheme, 0.18 })
			CreateTween({ BoxStroke, "Color", activeTheme, 0.2 })
			CreateTween({ BoxStroke, "Thickness", 1.4, 0.2 })
			CreateTween({ BoxStroke, "Transparency", 0.05, 0.2 })
		end)
		TextBoxInput.FocusLost:Connect(function()
			isFocused = false
			CreateTween({ SelectedFrame, "BackgroundTransparency", 0.14, 0.22 })
			CreateTween({ FocusGlow, "BackgroundTransparency", 1, 0.22 })
			CreateTween({ Pencil, "ImageTransparency", 0.45, 0.2 })
			CreateTween({ Pencil, "ImageColor3", getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), 0.2 })
			CreateTween({ BoxStroke, "Color", getThemeColor3("Color Stroke", Color3.fromRGB(55, 55, 65)), 0.2 })
			CreateTween({ BoxStroke, "Thickness", 1.1, 0.2 })
			CreateTween({ BoxStroke, "Transparency", 0.35, 0.2 })
			FireInput()
		end)

		if TDefault ~= "" then task.defer(FireInput) end

		function TextBox:Visible(...) Funcs:ToggleVisible(Button, ...) end
		function TextBox:Destroy() Button:Destroy() end
		function TextBox:Callback(...) Funcs:InsertCallback(Callback, ...) end
		function TextBox:Set(Val1, Val2)
			if type(Val1) == "string" and type(Val2) == "string" then LabelFunc:SetTitle(Val1); LabelFunc:SetDesc(Val2)
			elseif type(Val1) == "string" then TextBoxInput.Text = Val1; SyncClearVisibility(); FireInput()
			elseif type(Val1) == "function" then Callback = Val1 end
		end
		return TextBox
	end

	function Tab:AddColorPicker(Configs)
		Configs = Configs or {}
		local TitleText = Configs[1] or Configs.Title or Configs.Name or "Color Picker"
		local DefaultColor = Configs.Default or Configs.Color or Configs[2] or Color3.fromRGB(88, 101, 242)
		if typeof(DefaultColor) ~= "Color3" then DefaultColor = Color3.fromRGB(88, 101, 242) end

		local Flag = Configs.Flag
		if Flag and type(Flags) == "table" then
			local f = Flags[Flag]
			if type(f) == "table" and f.R and f.G and f.B then DefaultColor = Color3.new(f.R, f.G, f.B)
			elseif typeof(f) == "Color3" then DefaultColor = f end
		end

		local Callback = Configs.Callback or (type(Configs[2]) == "function" and Configs[2]) or (type(Configs[3]) == "function" and Configs[3]) or function() end

		local h, s, v = Color3.toHSV(DefaultColor)
		local CurrentColor = DefaultColor
		local Expanded = false
		local ExpandToken = 0
		local LastFire = 0

		local Holder = InsertTheme(Create("Frame", Container, {
			Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 34)),
			BackgroundTransparency = 0.25, BorderSizePixel = 0, ClipsDescendants = true
		}), "Frame")
		Make("Corner", Holder, UDim.new(0, 8))
		local HolderStroke = InsertTheme(Make("Stroke", Holder, { Color = getThemeColor3("Color Stroke", Color3.fromRGB(48, 52, 66)), Transparency = 0.65 }), "Stroke")

		local HeaderBtn = Create("TextButton", Holder, { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = "", AutoButtonColor = false })
		InsertTheme(Create("TextLabel", HeaderBtn, {
			Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -76, 1, 0), BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu, Text = TitleText, TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd
		}), "Text")

		local Preview = Create("Frame", HeaderBtn, {
			AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(42, 20), BackgroundColor3 = CurrentColor, BorderSizePixel = 0
		})
		Make("Corner", Preview, UDim.new(1, 0))
		InsertTheme(Make("Stroke", Preview, { Color = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), Transparency = 0.75 }), "Text")

		local PickerPanel = Create("Frame", Holder, {
			Position = UDim2.fromOffset(10, 42), Size = UDim2.new(1, -20, 0, 118), BackgroundTransparency = 1, Visible = false
		})

		local SVBox = Create("ImageButton", PickerPanel, {
			Size = UDim2.new(1, -26, 0, 92), BackgroundColor3 = Color3.fromHSV(h, 1, 1), AutoButtonColor = false, BorderSizePixel = 0
		})
		Make("Corner", SVBox, UDim.new(0, 6))

		local SatOverlay = Create("Frame", SVBox, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 })
		Make("Corner", SatOverlay, UDim.new(0, 6))
		Create("UIGradient", SatOverlay, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) })

		local ValOverlay = Create("Frame", SVBox, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 })
		Make("Corner", ValOverlay, UDim.new(0, 6))
		Create("UIGradient", ValOverlay, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) })

		local SVCursor = Create("Frame", SVBox, {
			Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(s, 1 - v), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0
		})
		Make("Corner", SVCursor, UDim.new(1, 0))
		Make("Stroke", SVCursor, { Color = Color3.new(0, 0, 0), Thickness = 1.5 })

		local HueBar = Create("ImageButton", PickerPanel, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(16, 92), AutoButtonColor = false, BorderSizePixel = 0
		})
		Make("Corner", HueBar, UDim.new(0, 6))
		Create("UIGradient", HueBar, {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0, 1, 1)),
				ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
				ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
				ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.50, 1, 1)),
				ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
				ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
				ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1, 1, 1))
			})
		})

		local HueCursor = Create("Frame", HueBar, {
			Size = UDim2.new(1, 4, 0, 4), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, h, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0
		})
		Make("Corner", HueCursor, UDim.new(1, 0))
		Make("Stroke", HueCursor, { Color = Color3.new(0, 0, 0), Thickness = 1 })

		local HexBox = InsertTheme(Create("TextBox", PickerPanel, {
			Position = UDim2.fromOffset(0, 98), Size = UDim2.new(1, -66, 0, 20),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(18, 18, 22)), Font = Enum.Font.Code,
			Text = "#" .. CurrentColor:ToHex():upper(), TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), TextSize = 11, ClearTextOnFocus = false
		}), "Frame")
		Make("Corner", HexBox, UDim.new(0, 5))

		local ResetBtn = InsertTheme(Create("TextButton", PickerPanel, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 98), Size = UDim2.fromOffset(60, 20),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(42, 44, 54)), Font = Enum.Font.Ubuntu, Text = "Reset", TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), TextSize = 11, AutoButtonColor = false
		}), "Stroke")
		Make("Corner", ResetBtn, UDim.new(0, 5))

		local function applyColor(newColor, fireCb)
			CurrentColor = newColor
			h, s, v = Color3.toHSV(newColor)
			Preview.BackgroundColor3 = newColor
			SVBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			SVCursor.Position = UDim2.fromScale(math.clamp(s, 0, 1), math.clamp(1 - v, 0, 1))
			HueCursor.Position = UDim2.new(0.5, 0, math.clamp(h, 0, 1), 0)
			HexBox.Text = "#" .. newColor:ToHex():upper()

			if Flag and type(Flags) == "table" then
				Flags[Flag] = { R = newColor.R, G = newColor.G, B = newColor.B }
			end
			if fireCb then
				local now = os.clock()
				if now - LastFire >= 0.03 then
					LastFire = now
					task.spawn(Callback, newColor)
				end
			end
		end

		local activeCleanups = {}
		local function bindDrag(box, onUpdate)
			local active = false
			local moveConn, endConn

			local function cleanup()
				active = false
				if moveConn then moveConn:Disconnect() moveConn = nil end
				if endConn then endConn:Disconnect() endConn = nil end
				if Container and Container.Parent then Container.ScrollingEnabled = true end
			end
			table.insert(activeCleanups, cleanup)

			local function updateFromInput(input)
				local absPos, absSize = box.AbsolutePosition, box.AbsoluteSize
				if absSize.X <= 0 or absSize.Y <= 0 then return end
				onUpdate(math.clamp((input.Position.X - absPos.X) / absSize.X, 0, 1), math.clamp((input.Position.Y - absPos.Y) / absSize.Y, 0, 1))
			end

			box.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				cleanup()
				active = true
				if Container and Container.Parent then Container.ScrollingEnabled = false end
				updateFromInput(input)

				moveConn = UserInputService.InputChanged:Connect(function(moveInput)
					if active and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
						updateFromInput(moveInput)
					end
				end)
				endConn = UserInputService.InputEnded:Connect(function(endInput)
					if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
						cleanup()
						task.spawn(Callback, CurrentColor)
					end
				end)
			end)
		end

		bindDrag(SVBox, function(rx, ry) s = rx; v = 1 - ry; applyColor(Color3.fromHSV(h, s, v), true) end)
		bindDrag(HueBar, function(_, ry) h = ry; applyColor(Color3.fromHSV(h, s, v), true) end)

		HexBox.FocusLost:Connect(function()
			local clean = HexBox.Text:gsub("#", ""):gsub("%s+", "")
			if #clean == 6 then
				local ok, parsed = pcall(Color3.fromHex, clean)
				if ok and typeof(parsed) == "Color3" then
					applyColor(parsed, false)
					task.spawn(Callback, parsed)
					return
				end
			end
			HexBox.Text = "#" .. CurrentColor:ToHex():upper()
		end)

		ResetBtn.Activated:Connect(function()
			applyColor(DefaultColor, false)
			task.spawn(Callback, DefaultColor)
		end)

		HeaderBtn.Activated:Connect(function()
			Expanded = not Expanded
			ExpandToken += 1
			local token = ExpandToken
			if Expanded then
				PickerPanel.Visible = true
				CreateTween({ Holder, "Size", UDim2.new(1, 0, 0, 168), 0.2 })
				CreateTween({ HolderStroke, "Transparency", 0.25, 0.2 })
			else
				CreateTween({ Holder, "Size", UDim2.new(1, 0, 0, 38), 0.2 })
				CreateTween({ HolderStroke, "Transparency", 0.65, 0.2 })
				task.delay(0.21, function()
					if token == ExpandToken and not Expanded and PickerPanel and PickerPanel.Parent then
						PickerPanel.Visible = false
					end
				end)
			end
		end)

		applyColor(CurrentColor, false)

		local Picker = {}
		function Picker:Set(color) if typeof(color) == "Color3" then applyColor(color, true) end end
		function Picker:Get() return CurrentColor end
		function Picker:Destroy()
			ExpandToken += 1
			for _, fn in ipairs(activeCleanups) do fn() end
			Holder:Destroy()
		end
		return Picker
	end

	function Tab:AddProgressBar(Configs)
		Configs = Configs or {}
		local PName = Configs[1] or Configs.Name or Configs.Title or "Progress"
		local PDesc = Configs.Desc or Configs.Description or ""
		local MinVal = tonumber(Configs.Min) or 0
		local MaxVal = tonumber(Configs.Max) or 100
		if MaxVal <= MinVal then MaxVal = MinVal + 100 end

		local DefaultVal = tonumber(Configs[2] or Configs.Default or Configs.Value) or MinVal
		local ShowPercent = Configs.ShowPercent ~= false
		local Suffix = Configs.Suffix or (ShowPercent and "%" or "")

		local Button, LabelFunc = ButtonFrame(Container, PName, PDesc, UDim2.new(1, -180))

		local Holder = Create("Frame", Button, {
			Size = UDim2.new(0.45, 0, 1, 0),
			Position = UDim2.new(1, -10, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1
		})

		local Track = InsertTheme(Create("Frame", Holder, {
			Size = UDim2.new(1, -48, 0, 8),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35)),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ClipsDescendants = true
		}), "Stroke")
		Make("Corner", Track, UDim.new(1, 0))

		local Fill = InsertTheme(Create("Frame", Track, {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			BorderSizePixel = 0
		}), "Theme")
		Make("Corner", Fill, UDim.new(1, 0))

		local FillGlow = InsertTheme(Create("UIGradient", Fill, {
			Name = "ProgressGlow",
			Color = getThemeSequence("Color Theme", Color3.fromRGB(88, 101, 242)),
			Rotation = 0
		}), "Gradient")

		local ValueLabel = InsertTheme(Create("TextLabel", Holder, {
			Size = UDim2.new(0, 42, 0, 20),
			Position = UDim2.new(1, 0, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			Text = "0%"
		}), "Text")

		local CurrentValue = math.clamp(DefaultVal, MinVal, MaxVal)

		local function applyVisual(instant)
			if not Track or not Track.Parent then return end
			local span = math.max(MaxVal - MinVal, 1e-6)
			local ratio = math.clamp((CurrentValue - MinVal) / span, 0, 1)

			if ShowPercent then
				local pct = math.floor((ratio * 100) + 0.5)
				ValueLabel.Text = tostring(pct) .. Suffix
			else
				local rounded = math.floor(CurrentValue * 100 + 0.5) / 100
				ValueLabel.Text = tostring(rounded) .. Suffix
			end

			if instant then
				Fill.Size = UDim2.fromScale(ratio, 1)
			else
				CreateTween({ Fill, "Size", UDim2.fromScale(ratio, 1), 0.22 })
			end

			Fill.BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
			FillGlow.Color = getThemeSequence("Color Theme", Color3.fromRGB(88, 101, 242))
			Track.BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35))
			ValueLabel.TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
		end

		registerThemeRefresher(function()
			applyVisual(true)
		end)

		task.defer(function()
			applyVisual(true)
		end)

		local ProgressBar = {}
		function ProgressBar:Set(val, instant)
			if type(val) == "number" then
				CurrentValue = math.clamp(val, MinVal, MaxVal)
				applyVisual(instant == true)
			end
		end
		function ProgressBar:SetRange(newMin, newMax)
			if type(newMin) == "number" and type(newMax) == "number" and newMax > newMin then
				MinVal, MaxVal = newMin, newMax
				CurrentValue = math.clamp(CurrentValue, MinVal, MaxVal)
				applyVisual(false)
			end
		end
		function ProgressBar:SetLabel(title, desc)
			if title then LabelFunc:SetTitle(hyperStr(title)) end
			if desc then LabelFunc:SetDesc(hyperStr(desc)) end
		end
		function ProgressBar:Get() return CurrentValue end
		function ProgressBar:Visible(...) Funcs:ToggleVisible(Button, ...) end
		function ProgressBar:Destroy() Button:Destroy() end
		return ProgressBar
	end

	function Tab:AddKeybind(Configs)
		Configs = Configs or {}
		local KName = Configs[1] or Configs.Name or Configs.Title or "Keybind"
		local KDesc = Configs.Desc or Configs.Description or ""
		local DefaultKey = Configs[2] or Configs.Default or Enum.KeyCode.Unknown
		local Flag = Configs[4] or Configs.Flag or false
		local Callback = Funcs:GetCallback(Configs, 3)

		if type(DefaultKey) == "string" then
			DefaultKey = Enum.KeyCode[DefaultKey] or Enum.KeyCode.Unknown
		end
		if CheckFlag(Flag) then
			local saved = GetFlag(Flag)
			if type(saved) == "string" and Enum.KeyCode[saved] then
				DefaultKey = Enum.KeyCode[saved]
			elseif typeof(saved) == "EnumItem" then
				DefaultKey = saved
			end
		end

		local Button, _ = ButtonFrame(Container, KName, KDesc, UDim2.new(1, -110))

		local KeyBtn = InsertTheme(Create("TextButton", Button, {
			Size = UDim2.new(0, 76, 0, 22),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 35)),
			BackgroundTransparency = 0.14,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.Ubuntu,
			TextSize = 10.5,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			Text = DefaultKey == Enum.KeyCode.Unknown and "None" or DefaultKey.Name
		}), "Frame")
		Make("Corner", KeyBtn, UDim.new(0, 7))

		local KeyStroke = InsertTheme(Create("UIStroke", KeyBtn, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)),
			Thickness = 1,
			Transparency = 0.35,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		}), "Stroke")

		local CurrentKey = DefaultKey
		local Listening = false

		local function refreshKeyVisual()
			if not KeyBtn or not KeyBtn.Parent then return end
			if Listening then
				KeyBtn.Text = "..."
				CreateTween({ KeyStroke, "Color", getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)), 0.14 })
				CreateTween({ KeyStroke, "Transparency", 0.1, 0.14 })
			else
				KeyBtn.Text = (CurrentKey == Enum.KeyCode.Unknown) and "None" or CurrentKey.Name
				CreateTween({ KeyStroke, "Color", getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)), 0.16 })
				CreateTween({ KeyStroke, "Transparency", 0.35, 0.16 })
			end
		end

		local function setKey(newKey, silent)
			if type(newKey) == "string" then
				newKey = Enum.KeyCode[newKey] or Enum.KeyCode.Unknown
			end
			if typeof(newKey) ~= "EnumItem" or newKey.EnumType ~= Enum.KeyCode then
				return
			end
			CurrentKey = newKey
			SetFlag(Flag, CurrentKey.Name)
			refreshKeyVisual()
			if not silent then
				Funcs:FireCallback(Callback, CurrentKey)
			end
		end

		registerThemeRefresher(refreshKeyVisual)

		KeyBtn.MouseEnter:Connect(function()
			if not Listening then CreateTween({ KeyStroke, "Transparency", 0.15, 0.14 }) end
		end)
		KeyBtn.MouseLeave:Connect(function()
			if not Listening then CreateTween({ KeyStroke, "Transparency", 0.35, 0.16 }) end
		end)

		KeyBtn.Activated:Connect(function()
			Listening = true
			refreshKeyVisual()
		end)

		local inputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if Listening then
				if input.UserInputType == Enum.UserInputType.Keyboard then
					Listening = false
					if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
						setKey(Enum.KeyCode.Unknown, true)
					else
						setKey(input.KeyCode, false)
					end
				end
				return
			end

			if gameProcessed then return end
			if CurrentKey ~= Enum.KeyCode.Unknown and input.KeyCode == CurrentKey then
				Funcs:FireCallback(Callback, CurrentKey)
			end
		end)

		local Keybind = {}
		function Keybind:Set(val, silent)
			if type(val) == "function" then Callback = val
			else setKey(val, silent == true) end
		end
		function Keybind:Get() return CurrentKey end
		function Keybind:Callback(...)
			local extra = { ... }
			if #extra > 0 then Funcs:InsertCallback(Callback, table.unpack(extra)) end
		end
		function Keybind:Visible(...) Funcs:ToggleVisible(Button, ...) end
		function Keybind:Destroy()
			Listening = false
			if inputConn then inputConn:Disconnect() inputConn = nil end
			Button:Destroy()
		end
		return Keybind
	end

	function Tab:AddDiscordInvite(Configs)
		Configs = Configs or {}
		local TitleText = Configs[1] or Configs.Name or Configs.Title or "CyberX"
		local Greeting = Configs.Greeting or Configs.Subtitle or "Welcome"
		local Desc = Configs.Desc or Configs.Description or ""
		local Logo = Configs[2] or Configs.Logo or "rbxassetid://10723041280"
		local Invite = Configs[3] or Configs.Invite or "https://discord.gg/"
		local ShowButton = Configs.ShowButton ~= false

		local TweenFast = TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local TweenSpring = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

		local InviteHolder = Create("Frame", Container, {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			Name = "DiscordInviteOption", BackgroundTransparency = 1
		})

		local OuterFrame = InsertTheme(Create("Frame", InviteHolder, {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(10, 10, 10)), BackgroundTransparency = 0.04, BorderSizePixel = 0
		}), "Frame")
		Make("Corner", OuterFrame, UDim.new(0, 16))
		local OuterStroke = InsertTheme(Create("UIStroke", OuterFrame, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = getThemeColor3("Color Stroke", Color3.fromRGB(32, 32, 32)), Transparency = 0.25, Thickness = 1.2 }), "Stroke")
		Create("UIPadding", OuterFrame, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) })

		local FrameHolder = InsertTheme(Create("Frame", OuterFrame, {
			Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(18, 18, 18)), BackgroundTransparency = 0.05, ClipsDescendants = false
		}), "Frame")
		Make("Corner", FrameHolder, UDim.new(0, 13))

		InsertTheme(Create("UIGradient", FrameHolder, {
			Color = getThemeSequence("Color Hub 1", Color3.fromRGB(255, 255, 255)),
			Rotation = 18
		}), "Gradient")

		local Stroke = InsertTheme(Create("UIStroke", FrameHolder, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)), Transparency = 0.3, Thickness = 1 }), "Stroke")

		Create("ImageLabel", FrameHolder, {
			Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.new(1, 14, 1, 14),
			BackgroundTransparency = 1, Image = "rbxassetid://6015897843", ImageColor3 = Color3.fromRGB(0, 0, 0), ImageTransparency = 0.55,
			ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(49, 49, 499, 499), ZIndex = 0
		})
		Create("UIPadding", FrameHolder, { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })

		local ContentStack = Create("Frame", FrameHolder, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 2 })
		Create("UIListLayout", ContentStack, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })

		local HeaderFrame = Create("Frame", ContentStack, { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 2 })
		local ImageLabel = InsertTheme(Create("ImageLabel", HeaderFrame, {
			Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(0, 0),
			Image = Logo ~= "" and Logo or "rbxassetid://10723041280",
			ImageColor3 = Color3.new(1, 1, 1),
			ImageTransparency = 0,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(24, 24, 24)),
			BackgroundTransparency = 0.1, ZIndex = 2
		}), "Frame")
		ImageLabel:SetAttribute("KeepImageColor", true)

		Make("Corner", ImageLabel, UDim.new(0, 12))
		local LogoStroke = InsertTheme(Create("UIStroke", ImageLabel, { Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)), Transparency = 0.35, Thickness = 1 }), "Stroke")

		local TextColumn = Create("Frame", HeaderFrame, { Size = UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(70, 0), BackgroundTransparency = 1, ZIndex = 2 })
		InsertTheme(Create("TextLabel", TextColumn, {
			Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 2), Font = Enum.Font.Gotham, TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(140, 140, 140)),
			TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Text = Greeting, ZIndex = 2
		}), "DarkText")
		InsertTheme(Create("TextLabel", TextColumn, {
			Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 23), Font = Enum.Font.GothamMedium, TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, TextSize = 24, TextTruncate = Enum.TextTruncate.AtEnd, Text = TitleText, ZIndex = 2
		}), "Text")

		if Desc ~= "" then
			InsertTheme(Create("TextLabel", ContentStack, {
				Size = UDim2.new(1, 0, 0, 16), Font = Enum.Font.Gotham, TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(140, 140, 140)),
				TextXAlignment = Enum.TextXAlignment.Left, BackgroundTransparency = 1, TextSize = 11,
				TextTruncate = Enum.TextTruncate.AtEnd, Text = Desc, LayoutOrder = 2, ZIndex = 2
			}), "DarkText")
		end

		if ShowButton then
			local JoinButton = InsertTheme(Create("TextButton", ContentStack, {
				Size = UDim2.new(1, 0, 0, 32), Text = "Join Discord Server", Font = Enum.Font.GothamMedium,
				TextSize = 12, TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)), BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 28)), AutoButtonColor = false, LayoutOrder = 3, ZIndex = 2
			}), "Frame")
			Make("Corner", JoinButton, UDim.new(0, 9))
			local JoinScale = ensureHyperScale(JoinButton, 1)
			local ButtonStroke = InsertTheme(Create("UIStroke", JoinButton, { Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)), Transparency = 0.25, Thickness = 1 }), "Stroke")

			JoinButton.MouseEnter:Connect(function()
				if not JoinButton:GetAttribute("Copied") then TweenService:Create(JoinButton, TweenFast, { BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(42, 42, 42)) }):Play() end
				TweenService:Create(ButtonStroke, TweenFast, { Transparency = 0.05, Color = getThemeColor3("Color Theme", Color3.fromRGB(110, 110, 110)) }):Play()
			end)
			JoinButton.MouseLeave:Connect(function()
				TweenService:Create(JoinScale, TweenFast, { Scale = 1 }):Play()
				TweenService:Create(ButtonStroke, TweenFast, { Transparency = 0.25, Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)) }):Play()
				if not JoinButton:GetAttribute("Copied") then TweenService:Create(JoinButton, TweenFast, { BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 28)) }):Play() end
			end)
			JoinButton.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					TweenService:Create(JoinScale, TweenFast, { Scale = 0.975 }):Play()
				end
			end)

			local ClickDelay = false
			JoinButton.Activated:Connect(function()
				if setclipboard then pcall(setclipboard, Invite) end
				TweenService:Create(JoinScale, TweenSpring, { Scale = 1.02 }):Play()
				task.delay(0.14, function()
					if JoinScale and JoinScale.Parent then TweenService:Create(JoinScale, TweenFast, { Scale = 1 }):Play() end
				end)
				if ClickDelay then return end
				ClickDelay = true
				JoinButton:SetAttribute("Copied", true)
				TweenService:Create(JoinButton, TweenFast, { BackgroundColor3 = Color3.fromRGB(34, 92, 58) }):Play()
				JoinButton.Text = "Link Copied to Clipboard!"
				task.wait(2.5)
				if JoinButton and JoinButton.Parent then
					JoinButton:SetAttribute("Copied", false)
					TweenService:Create(JoinButton, TweenFast, { BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 28)) }):Play()
					JoinButton.Text = "Join Discord Server"
				end
				ClickDelay = false
			end)
		end

		FrameHolder.MouseEnter:Connect(function()
			local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(120, 120, 120))
			TweenService:Create(Stroke, TweenFast, { Transparency = 0.05, Color = activeTheme }):Play()
			TweenService:Create(OuterStroke, TweenFast, { Transparency = 0.05 }):Play()
			TweenService:Create(LogoStroke, TweenFast, { Transparency = 0.1 }):Play()
		end)
		FrameHolder.MouseLeave:Connect(function()
			local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45))
			TweenService:Create(Stroke, TweenFast, { Transparency = 0.3, Color = activeStroke }):Play()
			TweenService:Create(OuterStroke, TweenFast, { Transparency = 0.25 }):Play()
			TweenService:Create(LogoStroke, TweenFast, { Transparency = 0.35 }):Play()
		end)

		local DiscordInvite = {}
		function DiscordInvite:Destroy() InviteHolder:Destroy() end
		function DiscordInvite:Visible(...) Funcs:ToggleVisible(InviteHolder, ...) end
		return DiscordInvite
	end
end

local prevTabHook = ctx.OnTabCreated
ctx.OnTabCreated = function(Tab, Window, context)
	attachTabComponents(Tab, Window)
	if type(prevTabHook) == "function" then
		prevTabHook(Tab, Window, context)
	end
end

ctx.Components = { Attach = attachTabComponents }
return ctx.Components
