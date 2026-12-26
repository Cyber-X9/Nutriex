-- Components/Button.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildButton(sectionApi, refs, buttonSettings)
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
		Name = "Button",
		Description = nil,
		Callback = function() end,
	}, buttonSettings)

	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local src = hasDesc and template:FindFirstChild("ButtonDesc") or template:FindFirstChild("Button")
	if not src then return nil end

	local button = src:Clone()
	button.Name = tostring(opts.Name)
	if button:FindFirstChild("Title") then
		button.Title.Text = tostring(opts.Name)
		button.Title.TextTransparency = 1
	end
	if hasDesc and button:FindFirstChild("Desc") then
		button.Desc.Text = opts.Description
		button.Desc.TextTransparency = 1
	end
	if button:FindFirstChild("UIStroke") then
		button.UIStroke.Transparency = 1
	end

	button.BackgroundTransparency = 1
	button.Visible = true
	button.Parent = sectionApi.Container

	TweenService:Create(button, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.5 }):Play()
	if button:FindFirstChild("UIStroke") then
		TweenService:Create(button.UIStroke, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { Transparency = 0.5 }):Play()
	end
	if button:FindFirstChild("Title") then
		TweenService:Create(button.Title, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	end
	if hasDesc and button:FindFirstChild("Desc") then
		TweenService:Create(button.Desc, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	end

	local hover = false
	local conns = {}
	local api = { Hover = false, Settings = opts }

	local interact = button:FindFirstChild("Interact")
	if interact then
		table.insert(conns, interact.MouseButton1Click:Connect(function()
			local ok, err = pcall(opts.Callback)
			if not ok then
				local origColor = button.BackgroundColor3
				button.BackgroundColor3 = Color3.fromRGB(85, 0, 0)
				button.BackgroundTransparency = 0
				if button:FindFirstChild("Title") then button.Title.Text = "Callback Error" end
				warn("[Nutriex V3] " .. tostring(opts.Name) .. " callback error: " .. tostring(err))
				task.delay(0.5, function()
					if not button.Parent then return end
					if button:FindFirstChild("Title") then button.Title.Text = tostring(opts.Name) end
					button.BackgroundColor3 = origColor
					TweenService:Create(button, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.5 }):Play()
				end)
			elseif button:FindFirstChild("UIStroke") then
				tween(button.UIStroke, { Color = Color3.fromRGB(136, 131, 163) })
				task.delay(0.2, function()
					if not button.Parent or not button:FindFirstChild("UIStroke") then return end
					tween(button.UIStroke, {
						Color = hover and Color3.fromRGB(87, 84, 104) or Color3.fromRGB(64, 61, 76),
					})
				end)
			end
		end))
	end

	table.insert(conns, button.MouseEnter:Connect(function()
		hover = true
		api.Hover = true
		if button:FindFirstChild("UIStroke") then
			tween(button.UIStroke, { Color = Color3.fromRGB(87, 84, 104) })
		end
	end))

	table.insert(conns, button.MouseLeave:Connect(function()
		hover = false
		api.Hover = false
		if button:FindFirstChild("UIStroke") then
			tween(button.UIStroke, { Color = Color3.fromRGB(64, 61, 76) })
		end
	end))

	function api:Set(nextSettings)
		opts = kwargify({
			Name = opts.Name,
			Description = opts.Description,
			Callback = opts.Callback,
		}, nextSettings)
		api.Settings = opts
		button.Name = tostring(opts.Name)
		if button:FindFirstChild("Title") then button.Title.Text = tostring(opts.Name) end
		if button:FindFirstChild("Desc") and type(opts.Description) == "string" then
			button.Desc.Text = opts.Description
		end
	end

	function api:Destroy()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if button.Parent then button:Destroy() end
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateButton = buildButton
return buildButton
