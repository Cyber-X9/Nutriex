local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local UserInputService = Services.UserInputService or game:GetService("UserInputService")

local Library = ctx.Library or {}
ctx.Library = Library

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
	if val ~= nil then return val end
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

local DropdownComponent = {}

function DropdownComponent.AttachTab(Tab, Window)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	local winState = (type(Window) == "table" and Window._State) or {}
	local MainFrame = winState.MainFrame
	local ScreenGui = winState.ScreenGui
	local DropdownHolder = winState.DropdownHolder or ScreenGui
	local registerThemeRefresher = winState.RegisterThemeRefresher or function() end

	function Tab:AddDropdown(Configs)
		Configs = Configs or {}
		local DName = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Dropdown")
		local DDesc = hyperStr(Configs.Desc or Configs.Description or "")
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
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)),
			Thickness = 1,
			Transparency = 0.35,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		}), "Stroke")

		local ActiveLabel = InsertTheme(Create("TextLabel", SelectedFrame, {
			Size = UDim2.new(1, -24, 1, 0),
			Position = UDim2.new(0, 8, 0, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			Text = "..."
		}), "Text")

		local Arrow = InsertTheme(Create("ImageLabel", SelectedFrame, {
			Size = UDim2.new(0, 12, 0, 12),
			Position = UDim2.new(1, -7, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			Image = "rbxassetid://10709791523",
			ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			ImageTransparency = 0.35,
			BackgroundTransparency = 1
		}), "Text")

		local NoClickFrame = DropdownHolder and Create("Frame", DropdownHolder, {
			Name = "AntiClick",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Visible = false,
			Active = false,
			ZIndex = 60
		})

		local DropFrame = NoClickFrame and InsertTheme(Create("Frame", NoClickFrame, {
			Size = UDim2.new(0, DROP_WIDTH, 0, 0),
			BackgroundTransparency = 1,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(24, 24, 30)),
			AnchorPoint = Vector2.new(0, 1),
			Name = "DropdownFrame",
			ClipsDescendants = true,
			Active = true,
			ZIndex = 61
		}), "Frame")
		if DropFrame then
			Make("Corner", DropFrame, UDim.new(0, 9))
			InsertTheme(Create("UIGradient", DropFrame, {
				Color = getThemeSequence("Color Hub 1", Color3.fromRGB(18, 18, 18)),
				Rotation = 45
			}), "Gradient")
		end

		local DropStroke = DropFrame and InsertTheme(Create("UIStroke", DropFrame, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)),
			Thickness = 1,
			Transparency = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		}), "Stroke")
		local DropScale = DropFrame and ensureHyperScale(DropFrame, 0.92)

		local SearchHolder = DropFrame and InsertTheme(Create("Frame", DropFrame, {
			Name = "SearchHolder",
			Size = UDim2.new(1, -10, 0, 20),
			Position = UDim2.new(0, 5, 0, 5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 35)),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = 64
		}), "Frame")
		if SearchHolder then Make("Corner", SearchHolder, UDim.new(0, 6)) end

		local SearchStroke = SearchHolder and InsertTheme(Create("UIStroke", SearchHolder, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)),
			Thickness = 1,
			Transparency = 0.45
		}), "Stroke")
		local SearchIcon = SearchHolder and InsertTheme(Create("ImageLabel", SearchHolder, {
			Size = UDim2.new(0, 11, 0, 11),
			Position = UDim2.new(0, 6, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Image = "rbxassetid://10734943674",
			ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)),
			BackgroundTransparency = 1,
			ZIndex = 65
		}), "DarkText")
		local SearchBox = SearchHolder and InsertTheme(Create("TextBox", SearchHolder, {
			Name = "SearchBox",
			Size = UDim2.new(1, -22, 1, 0),
			Position = UDim2.new(0, 20, 0, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			PlaceholderText = "Search...",
			PlaceholderColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)),
			ClearTextOnFocus = false,
			Text = "",
			ZIndex = 65
		}), "Text")

		local ScrollFrame = DropFrame and InsertTheme(Create("ScrollingFrame", DropFrame, {
			ScrollBarImageColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			Size = UDim2.new(1, 0, 1, -SEARCH_BAR_HEIGHT - 4),
			Position = UDim2.new(0, 0, 0, SEARCH_BAR_HEIGHT + 4),
			ScrollBarThickness = 2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Active = true,
			ZIndex = 62
		}, {
			Create("UIPadding", {
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 5),
				PaddingTop = UDim.new(0, 2),
				PaddingBottom = UDim.new(0, 5)
			}),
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
			return pos.X >= absPos.X and pos.X <= (absPos.X + absSize.X)
				and pos.Y >= absPos.Y and pos.Y <= (absPos.Y + absSize.Y)
		end

		local function GetFrameSize() return UDim2.fromOffset(DROP_WIDTH, ScrollSize) end

		local function CalculatePos()
			if not DropFrame or not SelectedFrame.Parent or not ScreenGui then return end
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
			if not NoClickFrame or not NoClickFrame.Visible or WaitClick then return end
			WaitClick = true
			local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62))
			local activeText = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
			CreateTween({ SelectedStroke, "Color", activeStroke, 0.18 })
			CreateTween({ SelectedStroke, "Transparency", 0.35, 0.18 })
			CreateTween({ Arrow, "Rotation", 0, 0.2 })
			CreateTween({ Arrow, "ImageColor3", activeText, 0.18 })
			CreateTween({ Arrow, "ImageTransparency", 0.35, 0.18 })
			if DropScale then CreateTween({ DropScale, "Scale", 0.92, 0.18 }) end
			if DropFrame then
				CreateTween({ DropFrame, "BackgroundTransparency", 1, 0.18 })
				CreateTween({ DropFrame, "Size", UDim2.new(0, DROP_WIDTH, 0, 0), 0.22 })
			end
			if DropStroke then CreateTween({ DropStroke, "Transparency", 1, 0.18 }) end
			task.delay(0.23, function()
				if NoClickFrame and NoClickFrame.Parent then
					NoClickFrame.Visible = false
					if SearchBox then SearchBox.Text = "" end
					if FilterOptions then FilterOptions("") end
				end
				WaitClick = false
			end)
		end

		local function CalculateSize()
			if not ScrollFrame or not NoClickFrame then return end
			local Count = 0
			for _, Frame in ipairs(ScrollFrame:GetChildren()) do
				if Frame:IsA("GuiObject") and Frame.Name == "Option" and Frame.Visible then Count += 1 end
			end
			local visibleRows = math.clamp(Count, 0, MAX_VISIBLE_OPTIONS)
			local listHeight = visibleRows > 0 and (visibleRows * OPTION_HEIGHT) + ((visibleRows - 1) * OPTION_GAP) or 0
			ScrollSize = SEARCH_BAR_HEIGHT + listHeight + 13
			if NoClickFrame.Visible and DropFrame then
				CreateTween({ DropFrame, "Size", GetFrameSize(), 0.2 })
			end
		end

		local function Minimize()
			if not NoClickFrame or WaitClick then return end
			if NoClickFrame.Visible then
				Disable()
			else
				WaitClick = true
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				if SearchBox then SearchBox.Text = "" end
				if FilterOptions then FilterOptions("") end
				CalculatePos()
				CalculateSize()
				lastOpenTick = tick()
				NoClickFrame.Visible = true
				if DropFrame then DropFrame.BackgroundTransparency = 1 end
				if DropScale then DropScale.Scale = 0.9 end
				if DropStroke then DropStroke.Transparency = 1 end

				CreateTween({ SelectedStroke, "Color", activeTheme, 0.18 })
				CreateTween({ SelectedStroke, "Transparency", 0.1, 0.18 })
				Arrow.Image = "rbxassetid://10709790948"
				CreateTween({ Arrow, "Rotation", 180, 0.22 })
				CreateTween({ Arrow, "ImageColor3", activeTheme, 0.18 })
				CreateTween({ Arrow, "ImageTransparency", 0.05, 0.18 })
				if DropFrame then
					CreateTween({ DropFrame, "BackgroundTransparency", 0.06, 0.2 })
					CreateTween({ DropFrame, "Size", GetFrameSize(), 0.26 })
				end
				if DropStroke then CreateTween({ DropStroke, "Transparency", 0.3, 0.2 }) end
				if DropScale then CreateTween({ DropScale, "Scale", 1, 0.24 }) end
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
					if nodes then
						CreateTween({ nodes[1], "BackgroundColor3", isSel and activeTheme or activeSurface, 0.2 })
						CreateTween({ nodes[1], "BackgroundTransparency", isSel and 0.84 or 1, 0.2 })
						CreateTween({ nodes[2], "BackgroundColor3", activeTheme, 0.2 })
						CreateTween({ nodes[2], "BackgroundTransparency", isSel and 0 or 1, 0.22 })
						CreateTween({ nodes[2], "Size", isSel and UDim2.fromOffset(3, 13) or UDim2.fromOffset(3, 4), 0.24 })
						CreateTween({ nodes[3], "TextTransparency", isSel and 0 or 0.42, 0.22 })
					end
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
				if ScrollFrame then ScrollFrame.CanvasPosition = Vector2.zero end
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
				if not ScrollFrame then return end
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
					Name = "Option",
					Size = UDim2.new(1, 0, 0, OPTION_HEIGHT),
					BackgroundColor3 = activeSurface,
					BackgroundTransparency = 1,
					ZIndex = 63
				})
				Make("Corner", OptionButton, UDim.new(0, 6))

				local IsSelected = InsertTheme(Create("Frame", OptionButton, {
					Position = UDim2.new(0, 4, 0.5, 0),
					Size = UDim2.new(0, 3, 0, 4),
					BackgroundColor3 = activeTheme,
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0, 0.5),
					ZIndex = 64
				}), "Theme")
				Make("Corner", IsSelected, UDim.new(0, 2))

				local OptionName = InsertTheme(Create("TextLabel", OptionButton, {
					Size = UDim2.new(1, -17, 1, 0),
					Position = UDim2.new(0, 12, 0, 0),
					Text = Name,
					TextColor3 = activeText,
					Font = Enum.Font.Ubuntu,
					TextSize = 10,
					TextXAlignment = Enum.TextXAlignment.Left,
					BackgroundTransparency = 1,
					TextTransparency = 0.42,
					TextTruncate = Enum.TextTruncate.AtEnd,
					ZIndex = 64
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
				FilterOptions(SearchBox and SearchBox.Text or "")
			end

			for k, v in pairs(DOptions or {}) do AddOption(k, v) end
			CallbackSelected()
			UpdateSelected()
		end

		if SearchBox then
			SearchBox.Focused:Connect(function()
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				if SearchStroke then
					CreateTween({ SearchStroke, "Color", activeTheme, 0.15 })
					CreateTween({ SearchStroke, "Transparency", 0.2, 0.15 })
				end
				if SearchIcon then CreateTween({ SearchIcon, "ImageColor3", activeTheme, 0.15 }) end
			end)
			SearchBox.FocusLost:Connect(function()
				if SearchStroke then
					CreateTween({ SearchStroke, "Color", getThemeColor3("Color Stroke", Color3.fromRGB(45, 48, 62)), 0.15 })
					CreateTween({ SearchStroke, "Transparency", 0.45, 0.15 })
				end
				if SearchIcon then CreateTween({ SearchIcon, "ImageColor3", getThemeColor3("Color Dark Text", Color3.fromRGB(165, 165, 180)), 0.15 }) end
			end)
			SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
				if FilterOptions then FilterOptions(SearchBox.Text) end
			end)
		end

		Button.MouseEnter:Connect(function()
			if not (NoClickFrame and NoClickFrame.Visible) then CreateTween({ SelectedStroke, "Transparency", 0.15, 0.16 }) end
		end)
		Button.MouseLeave:Connect(function()
			if not (NoClickFrame and NoClickFrame.Visible) then CreateTween({ SelectedStroke, "Transparency", 0.35, 0.18 }) end
		end)

		Button.Activated:Connect(Minimize)

		local outsideInputConn = UserInputService.InputBegan:Connect(function(input)
			if not (NoClickFrame and NoClickFrame.Visible) or WaitClick then return end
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
			if NoClickFrame then NoClickFrame:Destroy() end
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
			FilterOptions(SearchBox and SearchBox.Text or "")
			UpdateSelected()
		end
		function Dropdown:Remove(Option)
			for index, Value in pairs(GetOptions()) do
				if (type(Option) == "number" and index == Option) or Value.Name == Option then
					RemoveOption(index, Value.Value)
				end
			end
			FilterOptions(SearchBox and SearchBox.Text or "")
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
end

DropdownComponent.Attach = DropdownComponent.AttachTab
return DropdownComponent