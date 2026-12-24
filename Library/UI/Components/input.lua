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

local InputComponent = {}

function InputComponent.AttachTab(Tab, _)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	function Tab:AddTextBox(Configs)
		Configs = Configs or {}
		local TName = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Text Box")
		local TDesc = hyperStr(Configs.Desc or Configs.Description or "")
		local TDefault = Configs[2] or Configs.Default or ""
		local TPlaceholderText = hyperStr(Configs[5] or Configs.PlaceholderText or "Input...")
		local TClearText = Configs[3] or Configs.ClearText or false
		local Callback = Funcs:GetCallback(Configs, 4)

		if type(TDefault) ~= "string" then TDefault = tostring(TDefault) end
		if TDefault:gsub(" ", ""):len() < 1 then TDefault = "" end

		local Button, LabelFunc = ButtonFrame(Container, TName, TDesc, UDim2.new(1, -184))

		local SelectedFrame = InsertTheme(Create("Frame", Button, {
			Size = UDim2.new(0, 156, 0, 24),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(26, 26, 32)),
			BackgroundTransparency = 0.14,
			BorderSizePixel = 0
		}), "Frame")
		Make("Corner", SelectedFrame, UDim.new(1, 0))

		local FocusGlow = InsertTheme(Create("Frame", SelectedFrame, {
			Name = "FocusGlow",
			Size = UDim2.new(1, 6, 1, 6),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)),
			BackgroundTransparency = 1,
			ZIndex = 0
		}), "Theme")
		Make("Corner", FocusGlow, UDim.new(1, 0))

		local BoxStroke = InsertTheme(Create("UIStroke", SelectedFrame, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(55, 55, 65)),
			Thickness = 1.1,
			Transparency = 0.35
		}), "Stroke")

		local Pencil = InsertTheme(Create("ImageLabel", SelectedFrame, {
			Size = UDim2.new(0, 12, 0, 12),
			Position = UDim2.new(0, 9, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Image = "rbxassetid://15637081879",
			BackgroundTransparency = 1,
			ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			ImageTransparency = 0.45,
			ZIndex = 2
		}), "Text")

		local TextBoxInput = InsertTheme(Create("TextBox", SelectedFrame, {
			Size = UDim2.new(1, -44, 1, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 26, 0.5, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu,
			TextSize = 11.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			PlaceholderColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(135, 135, 150)),
			ClearTextOnFocus = TClearText,
			PlaceholderText = TPlaceholderText,
			Text = TDefault,
			ClipsDescendants = true,
			ZIndex = 2
		}), "Text")

		local ClearBtn = InsertTheme(Create("ImageButton", SelectedFrame, {
			Size = UDim2.new(0, 13, 0, 13),
			Position = UDim2.new(1, -8, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 1,
			Image = "rbxassetid://10747384394",
			ImageColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			ImageTransparency = 0.55,
			Visible = TDefault ~= "",
			AutoButtonColor = false,
			ZIndex = 3
		}), "Text")

		local TextBox = { OnChanging = false }
		local isFocused = false

		local function SyncClearVisibility()
			ClearBtn.Visible = TextBoxInput.Text ~= ""
		end

		local function FireInput()
			local Text = TextBoxInput.Text
			if TextBox.OnChanging then
				Text = TextBox.OnChanging(Text) or Text
				if TextBoxInput.Text ~= Text then TextBoxInput.Text = Text end
			end
			SyncClearVisibility()
			Funcs:FireCallback(Callback, Text)
		end

		Button.MouseEnter:Connect(function()
			if not isFocused then CreateTween({ BoxStroke, "Transparency", 0.12, 0.16 }) end
		end)
		Button.MouseLeave:Connect(function()
			if not isFocused then CreateTween({ BoxStroke, "Transparency", 0.35, 0.18 }) end
		end)
		ClearBtn.Activated:Connect(function()
			TextBoxInput.Text = ""
			SyncClearVisibility()
			FireInput()
		end)
		TextBoxInput:GetPropertyChangedSignal("Text"):Connect(function()
			SyncClearVisibility()
			if TextBox.OnChanging then
				local updated = TextBox.OnChanging(TextBoxInput.Text)
				if type(updated) == "string" and updated ~= TextBoxInput.Text then
					TextBoxInput.Text = updated
				end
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
			if type(Val1) == "string" and type(Val2) == "string" then
				LabelFunc:SetTitle(hyperStr(Val1))
				LabelFunc:SetDesc(hyperStr(Val2))
			elseif type(Val1) == "string" then
				TextBoxInput.Text = Val1
				SyncClearVisibility()
				FireInput()
			elseif type(Val1) == "function" then
				Callback = Val1
			end
		end
		return TextBox
	end

	-- Alias opcional caso uses Tab:AddInput(...)
	Tab.AddInput = Tab.AddTextBox
end

InputComponent.Attach = InputComponent.AttachTab
return InputComponent