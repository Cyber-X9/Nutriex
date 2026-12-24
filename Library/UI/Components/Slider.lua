local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local GuiService = Services.GuiService or game:GetService("GuiService")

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

local SliderComponent = {}

function SliderComponent.AttachTab(Tab, Window)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container or type(ButtonFrame) ~= "function" then return end

	local winState = (type(Window) == "table" and Window._State) or {}
	local registerThemeRefresher = winState.RegisterThemeRefresher or function() end

	function Tab:AddSlider(Configs)
		Configs = Configs or {}
		local SName = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Slider!")
		local SDesc = hyperStr(Configs.Desc or Configs.Description or "")
		local RawMin = tonumber(Configs[2] or Configs.MinValue or Configs.Min) or 10
		local RawMax = tonumber(Configs[3] or Configs.MaxValue or Configs.Max) or 100
		local Increase = tonumber(Configs[4] or Configs.Increase) or 1
		if Increase <= 0 then Increase = 1 end

		local Callback = Funcs:GetCallback(Configs, 6)
		local Flag = Configs[7] or Configs.Flag or false
		local Default = tonumber(Configs[5] or Configs.Default) or RawMin
		if CheckFlag(Flag) and type(GetFlag(Flag)) == "number" then
			Default = GetFlag(Flag)
		end

		local MinVal, MaxVal = RawMin, RawMax
		local Button, LabelFunc = ButtonFrame(Container, SName, SDesc, UDim2.new(1, -180))

		local SliderHolder = Create("TextButton", Button, {
			Size = UDim2.new(0.45, 0, 1, 0),
			Position = UDim2.new(1, -10, 0, 0),
			AnchorPoint = Vector2.new(1, 0),
			AutoButtonColor = false,
			Text = "",
			BackgroundTransparency = 1
		})

		local SliderBar = InsertTheme(Create("Frame", SliderHolder, {
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35)),
			Size = UDim2.new(1, -45, 0, 6),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BorderSizePixel = 0
		}), "Stroke")
		Make("Corner", SliderBar, UDim.new(1, 0))

		local Indicator = InsertTheme(Create("Frame", SliderBar, {
			BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			Size = UDim2.fromScale(0.3, 1),
			BorderSizePixel = 0
		}), "Theme")
		Make("Corner", Indicator, UDim.new(1, 0))

		local SliderGlow = InsertTheme(Create("UIGradient", Indicator, {
			Name = "SliderGlow",
			Color = getThemeSequence("Color Theme", Color3.fromRGB(88, 101, 242)),
			Rotation = 0
		}), "Gradient")

		local SliderIcon = InsertTheme(Create("Frame", SliderBar, {
			Size = UDim2.new(0, 14, 0, 14),
			BackgroundColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
			Position = UDim2.fromScale(0.3, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BorderSizePixel = 0,
			ZIndex = 2
		}), "Text")
		Make("Corner", SliderIcon, UDim.new(1, 0))

		local KnobStroke = InsertTheme(Create("UIStroke", SliderIcon, {
			Color = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			Transparency = 0.72,
			Thickness = 2
		}), "Theme")

		local LabelVal = InsertTheme(Create("TextLabel", SliderHolder, {
			Size = UDim2.new(0, 38, 0, 20),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			BackgroundTransparency = 1,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			Font = Enum.Font.FredokaOne,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Right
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

		local function refreshThemeColors()
			if not SliderBar or not SliderBar.Parent then return end
			SliderBar.BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(35, 35, 35))
			Indicator.BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
			SliderGlow.Color = getThemeSequence("Color Theme", Color3.fromRGB(88, 101, 242))
			SliderIcon.BackgroundColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255))
			KnobStroke.Color = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
			LabelVal.TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
		end

		registerThemeRefresher(refreshThemeColors)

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
		task.defer(function()
			SetSlider(Default)
			UpdateValues()
		end)

		local Slider = {}
		function Slider:Set(NewVal1, NewVal2)
			if NewVal1 and NewVal2 then
				LabelFunc:SetTitle(hyperStr(NewVal1))
				LabelFunc:SetDesc(hyperStr(NewVal2))
			elseif type(NewVal1) == "string" then
				LabelFunc:SetTitle(hyperStr(NewVal1))
			elseif type(NewVal1) == "function" then
				Callback = NewVal1
			elseif type(NewVal1) == "number" then
				SetSlider(NewVal1)
			end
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
			if Button and Button.Parent then Button:Destroy() end
		end
		return Slider
	end
end

SliderComponent.Attach = SliderComponent.AttachTab
return SliderComponent