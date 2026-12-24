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

local KeybindComponent = {}

function KeybindComponent.AttachTab(Tab, Window)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container or type(ButtonFrame) ~= "function" then return end

	local winState = (type(Window) == "table" and Window._State) or {}
	local registerThemeRefresher = winState.RegisterThemeRefresher or function() end

	function Tab:AddKeybind(Configs)
		Configs = Configs or {}
		local KName = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Keybind")
		local KDesc = hyperStr(Configs.Desc or Configs.Description or "")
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
			elseif typeof(saved) == "EnumItem" and saved.EnumType == Enum.KeyCode then
				DefaultKey = saved
			end
		end

		local Button, LabelFunc = ButtonFrame(Container, KName, KDesc, UDim2.new(1, -110))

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
			if type(val) == "function" then
				Callback = val
			elseif type(val) == "string" and type(silent) == "string" and LabelFunc then
				LabelFunc:SetTitle(hyperStr(val))
				LabelFunc:SetDesc(hyperStr(silent))
			else
				setKey(val, silent == true)
			end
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
			if Button and Button.Parent then Button:Destroy() end
		end
		return Keybind
	end
end

KeybindComponent.Attach = KeybindComponent.AttachTab
return KeybindComponent