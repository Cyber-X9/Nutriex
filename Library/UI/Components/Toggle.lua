local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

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

local ToggleComponent = {}

function ToggleComponent.AttachTab(Tab, Window)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	local winState = (type(Window) == "table" and Window._State) or {}
	local registerThemeRefresher = winState.RegisterThemeRefresher or function() end

	function Tab:AddToggle(Configs)
		Configs = Configs or {}
		local TName = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Toggle")
		local TDesc = hyperStr(Configs.Desc or Configs.Description or "")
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
				LabelFunc:SetTitle(hyperStr(Val1)); LabelFunc:SetDesc(hyperStr(Val2))
			elseif type(Val1) == "string" then
				LabelFunc:SetTitle(hyperStr(Val1))
			elseif type(Val1) == "boolean" then
				SetToggle(Val1, Val2 == true)
			elseif type(Val1) == "function" then
				Callback = Val1
			end
		end
		return ToggleApi
	end
end

ToggleComponent.Attach = ToggleComponent.AttachTab
return ToggleComponent