-- Components/ColorPicker.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildColorPicker(sectionApi, refs, cpSettings, flag)
	local Services = ctx.Services or {}
	local Players = Services.Players or game:GetService("Players")
	local RunService = Services.RunService or game:GetService("RunService")
	local UserInputService = Services.UserInputService or game:GetService("UserInputService")
	local TweenService = Services.TweenService or game:GetService("TweenService")
	local Helpers = ctx.Helpers or {}
	local kwargify = Helpers.Kwargify or function(d, p) return p or d end
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = TweenService:Create(obj, info or TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), goal)
		if cb then tw.Completed:Once(cb) end
		tw:Play()
		return tw
	end

	local template = refs.Elements and refs.Elements:FindFirstChild("Template")
	local src = template and template:FindFirstChild("ColorPicker")
	if not src or not sectionApi.Container then return nil end

	local opts = kwargify({
		Name = "Color Picker",
		Color = Color3.fromRGB(255, 255, 255),
		Callback = function(_) end,
	}, cpSettings)

	local cp = src:Clone()
	local bg = cp.CPBackground
	local display = bg.Display
	local main = bg.MainCP
	local slider = cp.ColorSlider

	cp.Name = tostring(opts.Name)
	cp.Title.Text = tostring(opts.Name)
	cp.Size = UDim2.new(1.042, -25, 0, 38)
	bg.Size = UDim2.fromOffset(75, 22)
	display.BackgroundTransparency = 0
	main.Image = "rbxassetid://11415645739"
	cp.Visible = true
	cp.Parent = sectionApi.Container

	local h, s, v = opts.Color:ToHSV()
	local opened = false
	local mainDragging = false
	local sliderDragging = false
	local conns = {}
	local api = { IgnoreClass = false, Class = "Colorpicker", Settings = opts, Color = opts.Color }

	local function applyColor(nh, ns, nv, fire)
		h, s, v = math.clamp(nh, 0, 1), math.clamp(ns, 0, 1), math.clamp(nv, 0, 1)
		local col = Color3.fromHSV(h, s, v)
		opts.Color = col
		api.Color = col

		main.MainPoint.Position = UDim2.new(s, -main.MainPoint.AbsoluteSize.X / 2, 1 - v, -main.MainPoint.AbsoluteSize.Y / 2)
		main.MainPoint.ImageColor3 = col
		bg.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		display.BackgroundColor3 = col

		local x = h * slider.AbsoluteSize.X
		slider.SliderPoint.Position = UDim2.new(0, x - slider.SliderPoint.AbsoluteSize.X / 2, 0.5, 0)
		slider.SliderPoint.ImageColor3 = Color3.fromHSV(h, 1, 1)

		local r, g, b = math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5)
		cp.RInput.InputBox.Text = tostring(r)
		cp.GInput.InputBox.Text = tostring(g)
		cp.BInput.InputBox.Text = tostring(b)
		cp.HexInput.InputBox.Text = string.format("#%02X%02X%02X", r, g, b)

		if fire then
			pcall(opts.Callback, col)
		end
	end

	applyColor(h, s, v, true)

	table.insert(conns, cp.Interact.MouseButton1Down:Connect(function()
		opened = not opened
		tween(cp, { Size = UDim2.new(1.042, -25, 0, opened and 165 or 38) }, nil, TweenInfo.new(0.6, Enum.EasingStyle.Exponential))
		tween(bg, { Size = opened and UDim2.fromOffset(219, 129) or UDim2.fromOffset(75, 22) })
		tween(display, { BackgroundTransparency = opened and 1 or 0 })
	end))

	table.insert(conns, main.MouseButton1Down:Connect(function() if opened then mainDragging = true end end))
	table.insert(conns, slider.MouseButton1Down:Connect(function() sliderDragging = true end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			mainDragging = false
			sliderDragging = false
		end
	end))

	table.insert(conns, cp.HexInput.InputBox.FocusLost:Connect(function()
		local hex = cp.HexInput.InputBox.Text
		local hr, hg, hb = hex:match("^#?(%x%x)(%x%x)(%x%x)$")
		if hr then
			local col = Color3.fromRGB(tonumber(hr, 16), tonumber(hg, 16), tonumber(hb, 16))
			local nh, ns, nv = col:ToHSV()
			applyColor(nh, ns, nv, true)
		else
			applyColor(h, s, v, false)
		end
	end))

	local function onRgbLost()
		local r = tonumber(cp.RInput.InputBox.Text) or math.floor(opts.Color.R * 255 + 0.5)
		local g = tonumber(cp.GInput.InputBox.Text) or math.floor(opts.Color.G * 255 + 0.5)
		local b = tonumber(cp.BInput.InputBox.Text) or math.floor(opts.Color.B * 255 + 0.5)
		local col = Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255))
		local nh, ns, nv = col:ToHSV()
		applyColor(nh, ns, nv, true)
	end
	table.insert(conns, cp.RInput.InputBox.FocusLost:Connect(onRgbLost))
	table.insert(conns, cp.GInput.InputBox.FocusLost:Connect(onRgbLost))
	table.insert(conns, cp.BInput.InputBox.FocusLost:Connect(onRgbLost))

	local mouse = Players.LocalPlayer and Players.LocalPlayer:GetMouse()
	table.insert(conns, RunService.RenderStepped:Connect(function()
		if not mouse or not cp.Parent then return end
		if mainDragging then
			local lx = math.clamp(mouse.X - main.AbsolutePosition.X, 0, math.max(main.AbsoluteSize.X, 1))
			local ly = math.clamp(mouse.Y - main.AbsolutePosition.Y, 0, math.max(main.AbsoluteSize.Y, 1))
			applyColor(h, lx / math.max(main.AbsoluteSize.X, 1), 1 - (ly / math.max(main.AbsoluteSize.Y, 1)), true)
		elseif sliderDragging then
			local lx = math.clamp(mouse.X - slider.AbsolutePosition.X, 0, math.max(slider.AbsoluteSize.X, 1))
			applyColor(lx / math.max(slider.AbsoluteSize.X, 1), s, v, true)
		end
	end))

	function api:Set(nextSettings)
		opts = kwargify(opts, nextSettings)
		api.Settings = opts
		cp.Name = tostring(opts.Name)
		cp.Title.Text = tostring(opts.Name)
		local nh, ns, nv = opts.Color:ToHSV()
		applyColor(nh, ns, nv, true)
	end

	function api:Destroy()
		mainDragging = false
		sliderDragging = false
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if cp.Parent then cp:Destroy() end
	end

	if flag then
		ctx.Options = ctx.Options or {}
		ctx.Options[flag] = api
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateColorPicker = buildColorPicker
return buildColorPicker
