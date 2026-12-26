-- Core/ThemeSection.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function attachThemeSection(windowApi, refs)
	local TweenService = (ctx.Services and ctx.Services.TweenService) or game:GetService("TweenService")
	local presets = (ctx.ThemePresets and ctx.ThemePresets.Presets) or {}

	local themeEvent = Instance.new("BindableEvent")
	ctx.ThemeChanged = themeEvent.Event

	local function fireTheme(c1, c2, c3)
		ctx.ThemeGradient = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, c1),
			ColorSequenceKeypoint.new(0.50, c2),
			ColorSequenceKeypoint.new(1.00, c3),
		})
		themeEvent:Fire(ctx.ThemeGradient)
	end

	function windowApi:AttachThemeSection(tabApi)
		if not tabApi or not tabApi.Page then return end

		local template = refs.Elements and refs.Elements:FindFirstChild("Template")
		local titleTpl = template and template:FindFirstChild("Title")
		if titleTpl then
			local title = titleTpl:Clone()
			title.Text = "Theming"
			title.TextTransparency = 1
			title.Visible = true
			title.Parent = tabApi.Page
			TweenService:Create(title, TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end

		local secCustom = tabApi:CreateSection("Custom Editor")
		local c1, c2, c3

		local function onColorChange()
			if c1 and c2 and c3 then
				fireTheme(c1.Color, c2.Color, c3.Color)
			end
		end

		c1 = secCustom:CreateColorPicker({ Name = "Color 1", Color = Color3.fromRGB(117, 164, 206), Callback = onColorChange }, "NutriexCPC1")
		c2 = secCustom:CreateColorPicker({ Name = "Color 2", Color = Color3.fromRGB(123, 201, 201), Callback = onColorChange }, "NutriexCPC2")
		c3 = secCustom:CreateColorPicker({ Name = "Color 3", Color = Color3.fromRGB(224, 138, 184), Callback = onColorChange }, "NutriexCPC3")

		local secPresets = tabApi:CreateSection("Preset Gradients")
		for name, colors in pairs(presets) do
			secPresets:CreateButton({
				Name = tostring(name),
				Callback = function()
					if c1 then c1:Set({ Color = colors[1] }) end
					if c2 then c2:Set({ Color = colors[2] }) end
					if c3 then c3:Set({ Color = colors[3] }) end
					fireTheme(colors[1], colors[2], colors[3])
				end,
			})
		end
	end
end

ctx.ThemeSectionBuilder = attachThemeSection
return attachThemeSection
