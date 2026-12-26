-- Components/Slider.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildSlider(sectionApi, refs, sliderSettings, flag)
	local Services = ctx.Services or {}
	local TweenService = Services.TweenService or game:GetService("TweenService")
	local RunService = Services.RunService or game:GetService("RunService")
	local UserInputService = Services.UserInputService or game:GetService("UserInputService")
	local Helpers = ctx.Helpers or {}
	local kwargify = Helpers.Kwargify or function(d, p) return p or d end
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = TweenService:Create(obj, info or TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), goal)
		if cb then tw.Completed:Once(cb) end
		tw:Play()
		return tw
	end

	local template = refs.Elements and refs.Elements:FindFirstChild("Template")
	local src = template and template:FindFirstChild("Slider")
	if not src or not sectionApi.Container then return nil end

	local opts = kwargify({
		Name = "Slider",
		Range = { 0, 200 },
		Increment = 1,
		CurrentValue = 100,
		Callback = function(_) end,
	}, sliderSettings)

	local slider = src:Clone()
	slider.Name = tostring(opts.Name) .. " - Slider"
	slider.Title.Text = tostring(opts.Name)
	slider.BackgroundTransparency = 1
	slider.UIStroke.Transparency = 1
	slider.Title.TextTransparency = 1
	slider.Visible = true
	slider.Parent = sectionApi.Container

	TweenService:Create(slider, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.5 }):Play()
	TweenService:Create(slider.UIStroke, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { Transparency = 0.5 }):Play()
	TweenService:Create(slider.Title, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()

	local minV, maxV = opts.Range[1], opts.Range[2]
	local span = math.max(maxV - minV, 1e-6)

	local api = {
		IgnoreConfig = false,
		Class = "Slider",
		Settings = opts,
		CurrentValue = opts.CurrentValue,
	}

	local conns = {}
	local dragging = false
	local stepConn = nil
	local syncLock = false

		local function applyVisual(val, updateText)
		local num = tonumber(val)
		if num == nil then
			num = tonumber(api.CurrentValue) or tonumber(opts.CurrentValue) or minV
		end

		num = math.clamp(num, minV, maxV)
		local ratio = (num - minV) / span
		local barWidth = math.max(slider.Main.AbsoluteSize.X, 1)
		local widthPx = math.clamp(barWidth * ratio, 5, barWidth)

		TweenService:Create(
			slider.Main.Progress,
			TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ Size = UDim2.new(0, widthPx, 1, 0) }
		):Play()

		if updateText then
			syncLock = true
			slider.Value.Text = tostring(num)
			syncLock = false
		end
	end

	local function setValue(newVal, updateText)
		local raw = (newVal ~= nil) and newVal or opts.CurrentValue
		local num = tonumber(raw)
		if num == nil then
			return
		end

		local inc = math.max(tonumber(opts.Increment) or 1, 1e-6)
		local snapped = math.clamp(math.floor((num / inc) + 0.5) * inc, minV, maxV)
		opts.CurrentValue = snapped
		api.CurrentValue = snapped

		applyVisual(snapped, updateText)

		local ok, err = pcall(opts.Callback, snapped)
		if not ok then
			warn("[Nutriex V3] " .. tostring(opts.Name) .. " slider error: " .. tostring(err))
		end
	end


	applyVisual(opts.CurrentValue, true)
	pcall(opts.Callback, opts.CurrentValue)

	table.insert(conns, slider.MouseEnter:Connect(function()
		tween(slider.UIStroke, { Color = Color3.fromRGB(87, 84, 104) })
	end))
	table.insert(conns, slider.MouseLeave:Connect(function()
		tween(slider.UIStroke, { Color = Color3.fromRGB(64, 61, 76) })
	end))

	local function stopDrag()
		dragging = false
		if stepConn then
			stepConn:Disconnect()
			stepConn = nil
		end
	end

	table.insert(conns, slider.Interact.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			if stepConn then stepConn:Disconnect() end
			stepConn = RunService.Stepped:Connect(function()
				if not dragging or not slider.Parent then
					stopDrag()
					return
				end
				local mouseX = UserInputService:GetMouseLocation().X
				local barX = slider.Main.AbsolutePosition.X
				local barW = math.max(slider.Main.AbsoluteSize.X, 1)
				local ratio = math.clamp((mouseX - barX) / barW, 0, 1)
				setValue(minV + ratio * span, true)
			end)
		end
	end))

	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			stopDrag()
		end
	end))

	table.insert(conns, slider.Value:GetPropertyChangedSignal("Text"):Connect(function()
		if syncLock then return end
		local parsed = tonumber(slider.Value.Text)
		if parsed then
			setValue(parsed, false)
		end
	end))

	function api:UpdateValue(v)
		local n = tonumber(v)
		if n then setValue(n, true) end
	end

	function api:Set(nextSettings)
		opts = kwargify({
			Name = opts.Name,
			Range = opts.Range,
			Increment = opts.Increment,
			CurrentValue = opts.CurrentValue,
			Callback = opts.Callback,
		}, nextSettings)
		minV, maxV = opts.Range[1], opts.Range[2]
		span = math.max(maxV - minV, 1e-6)
		api.Settings = opts
		slider.Name = tostring(opts.Name) .. " - Slider"
		slider.Title.Text = tostring(opts.Name)
		setValue(opts.CurrentValue, true)
	end

	function api:Destroy()
		stopDrag()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if slider.Parent then slider:Destroy() end
	end

	if flag then
		ctx.Options = ctx.Options or {}
		ctx.Options[flag] = api
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateSlider = buildSlider
return buildSlider
