local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Library = ctx.Library or {}
ctx.Library = Library

local Signals = ctx.Signals or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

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

local function getThemeColor3(key, fallback)
	if type(Themes.GetThemeColor3) == "function" then
		return Themes.GetThemeColor3(key, fallback)
	end
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if typeof(val) == "Color3" then return val end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then return val.Keypoints[1].Value end
	return fallback
end

local function getThemeSequence(key, fallback)
	if type(Themes.GetThemeSequence) == "function" then
		return Themes.GetThemeSequence(key, fallback)
	end
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if typeof(val) == "ColorSequence" then return val end
	if typeof(val) == "Color3" then return ColorSequence.new(val) end
	return ColorSequence.new(fallback or Color3.fromRGB(20, 20, 20))
end

local ProgressBarComponent = {}

function ProgressBarComponent.AttachTab(Tab, Window)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	local winState = (type(Window) == "table" and Window._State) or {}
	local registerThemeRefresher = winState.RegisterThemeRefresher or function() end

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
end

ProgressBarComponent.Attach = ProgressBarComponent.AttachTab
return ProgressBarComponent