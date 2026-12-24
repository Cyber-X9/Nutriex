local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}
local Library = ctx.Library or {}

local Create = Elements.Create
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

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

local function ensureHyperScale(inst, defaultScale)
	local scale = inst:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Scale = defaultScale or 1
		scale.Parent = inst
	end
	return scale
end

local DialogModule = {}

function DialogModule.Open(winState, windowRef, Configs)
	Configs = Configs or {}
	if not winState then return nil end

	local MainFrame = winState.MainFrame
	if not MainFrame or MainFrame:FindFirstChild("Dialog") then return nil end

	if windowRef and windowRef._State and windowRef._State.Minimized and type(windowRef.MinimizeBtn) == "function" then
		windowRef:MinimizeBtn()
	end

	local MainCorner = MainFrame:FindFirstChildOfClass("UICorner")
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

function DialogModule.Attach(targetWindow)
	if type(targetWindow) ~= "table" then return end
	local winState = targetWindow._State
	targetWindow.Dialog = function(_, Configs)
		return DialogModule.Open(winState, targetWindow, Configs)
	end
end

ctx.DialogModule = DialogModule
ctx.Dialog = DialogModule.Open

return DialogModule