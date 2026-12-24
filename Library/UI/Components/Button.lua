local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Library = ctx.Library or {}
ctx.Library = Library

local Signals = ctx.Signals or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Funcs = Signals.Funcs or {}

local Create = Elements.Create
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

local ButtonComponent = {}

function ButtonComponent.AttachTab(Tab, _)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	function Tab:AddButton(Configs)
		Configs = Configs or {}
		local BName = hyperStr(Configs[1] or Configs.Name or Configs.Title or "Button!")
		local BDescription = hyperStr(Configs.Desc or Configs.Description or "")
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
				LabelFunc:SetTitle(hyperStr(Val1))
				LabelFunc:SetDesc(hyperStr(Val2))
			elseif type(Val1) == "string" then
				LabelFunc:SetTitle(hyperStr(Val1))
			elseif type(Val1) == "function" then
				Callback = Val1
			end
		end
		return Button
	end
end

ButtonComponent.Attach = ButtonComponent.AttachTab
return ButtonComponent