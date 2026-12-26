-- Components/Toggle.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildToggle(sectionApi, refs, toggleSettings, flag)
	local Services = ctx.Services or {}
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
	if not template or not sectionApi.Container then return nil end

	local opts = kwargify({
		Name = "Toggle",
		Description = nil,
		CurrentValue = false,
		Callback = function(_) end,
	}, toggleSettings)

	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local src = hasDesc and template:FindFirstChild("ToggleDesc") or template:FindFirstChild("Toggle")
	if not src then return nil end

	local toggle = src:Clone()
	toggle.Name = tostring(opts.Name) .. " - Toggle"
	toggle.Title.Text = tostring(opts.Name)
	toggle.Title.TextTransparency = 1
	toggle.BackgroundTransparency = 1
	toggle.UIStroke.Transparency = 1
	if hasDesc and toggle:FindFirstChild("Desc") then
		toggle.Desc.Text = opts.Description
		toggle.Desc.TextTransparency = 1
	end
	toggle.Visible = true
	toggle.Parent = sectionApi.Container

	TweenService:Create(toggle, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.5 }):Play()
	TweenService:Create(toggle.UIStroke, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { Transparency = 0.5 }):Play()
	TweenService:Create(toggle.Title, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	if hasDesc and toggle:FindFirstChild("Desc") then
		TweenService:Create(toggle.Desc, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	end

	local api = { IgnoreConfig = false, Class = "Toggle", CurrentValue = opts.CurrentValue }
	local conns = {}

	local function applyVisual(bool)
		local sw = toggle:FindFirstChild("toggle")
		if not sw then return end
		if bool then
			if sw:FindFirstChild("color") then sw.color.Enabled = true end
			tween(sw, { BackgroundTransparency = 0 })
			if sw:FindFirstChild("UIStroke") then
				if sw.UIStroke:FindFirstChild("color") then sw.UIStroke.color.Enabled = true end
				tween(sw.UIStroke, { Color = Color3.fromRGB(255, 255, 255) })
			end
			if sw:FindFirstChild("val") then
				tween(sw.val, {
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					Position = UDim2.new(1, -23, 0.5, 0),
					BackgroundTransparency = 0.45,
				})
			end
		else
			if sw:FindFirstChild("color") then sw.color.Enabled = false end
			if sw:FindFirstChild("UIStroke") then
				if sw.UIStroke:FindFirstChild("color") then sw.UIStroke.color.Enabled = false end
				sw.UIStroke.Color = Color3.fromRGB(97, 97, 97)
			end
			tween(sw, { BackgroundTransparency = 1 })
			if sw:FindFirstChild("val") then
				tween(sw.val, {
					BackgroundColor3 = Color3.fromRGB(97, 97, 97),
					Position = UDim2.new(0, 5, 0.5, 0),
					BackgroundTransparency = 0,
				})
			end
		end
	end

	local function fireCallback(val)
		local ok, err = pcall(opts.Callback, val)
		if not ok then
			local origBg = toggle.BackgroundColor3
			toggle.BackgroundColor3 = Color3.fromRGB(85, 0, 0)
			toggle.BackgroundTransparency = 0
			toggle.Title.Text = "Callback Error"
			warn("[Nutriex V3] " .. tostring(opts.Name) .. " toggle error: " .. tostring(err))
			task.delay(0.5, function()
				if not toggle.Parent then return end
				toggle.Title.Text = tostring(opts.Name)
				toggle.BackgroundColor3 = origBg
				TweenService:Create(toggle, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.5 }):Play()
			end)
		end
	end

	applyVisual(opts.CurrentValue)
	if opts.CurrentValue then
		fireCallback(opts.CurrentValue)
	end

	table.insert(conns, toggle.Interact.MouseButton1Click:Connect(function()
		opts.CurrentValue = not opts.CurrentValue
		api.CurrentValue = opts.CurrentValue
		applyVisual(opts.CurrentValue)
		fireCallback(opts.CurrentValue)
	end))

	table.insert(conns, toggle.MouseEnter:Connect(function()
		tween(toggle.UIStroke, { Color = Color3.fromRGB(87, 84, 104) })
	end))
	table.insert(conns, toggle.MouseLeave:Connect(function()
		tween(toggle.UIStroke, { Color = Color3.fromRGB(64, 61, 76) })
	end))

	function api:UpdateState(state)
		opts.CurrentValue = not not state
		api.CurrentValue = opts.CurrentValue
		applyVisual(opts.CurrentValue)
	end

	function api:Set(nextSettings)
		opts = kwargify({
			Name = opts.Name,
			Description = opts.Description,
			CurrentValue = opts.CurrentValue,
			Callback = opts.Callback,
		}, nextSettings)
		api.CurrentValue = opts.CurrentValue
		toggle.Name = tostring(opts.Name) .. " - Toggle"
		toggle.Title.Text = tostring(opts.Name)
		if toggle:FindFirstChild("Desc") and type(opts.Description) == "string" then
			toggle.Desc.Text = opts.Description
		end
		applyVisual(opts.CurrentValue)
		fireCallback(opts.CurrentValue)
	end

	function api:Destroy()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if toggle.Parent then toggle:Destroy() end
	end

	if flag then
		ctx.Options = ctx.Options or {}
		ctx.Options[flag] = api
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateToggle = buildToggle
return buildToggle
