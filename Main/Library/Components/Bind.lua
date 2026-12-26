-- Components/Bind.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildBind(sectionApi, refs, bindSettings, flag)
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
	if not template or not sectionApi.Container then return nil end

	local opts = kwargify({
		Name = "Bind",
		Description = nil,
		CurrentBind = "Q",
		HoldToInteract = false,
		Callback = function(_) end,
		OnChangedCallback = function(_) end,
	}, bindSettings)

	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local src = hasDesc and template:FindFirstChild("BindDesc") or template:FindFirstChild("Bind")
	if not src then return nil end

	local bind = src:Clone()
	bind.Name = tostring(opts.Name)
	bind.Title.Text = tostring(opts.Name)
	bind.Title.TextTransparency = 1
	if hasDesc and bind:FindFirstChild("Desc") then
		bind.Desc.Text = opts.Description
		bind.Desc.TextTransparency = 1
	end
	bind.BindFrame.BackgroundTransparency = 1
	bind.BindFrame.UIStroke.Transparency = 1
	bind.BindFrame.BindBox.TextTransparency = 1
	bind.Visible = true
	bind.Parent = sectionApi.Container

	TweenService:Create(bind, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.5 }):Play()
	TweenService:Create(bind.Title, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	if hasDesc and bind:FindFirstChild("Desc") then
		TweenService:Create(bind.Desc, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	end
	TweenService:Create(bind.BindFrame, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.9 }):Play()
	TweenService:Create(bind.BindFrame.UIStroke, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { Transparency = 0.3 }):Play()
	TweenService:Create(bind.BindFrame.BindBox, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()

	bind.BindFrame.BindBox.Text = tostring(opts.CurrentBind)
	bind.BindFrame.BindBox.Size = UDim2.new(0, bind.BindFrame.BindBox.TextBounds.X + 20, 0, 42)

	local checking = false
	local holdConn = nil
	local conns = {}

	local api = {
		Class = "Keybind",
		IgnoreConfig = false,
		Settings = opts,
		Active = false,
		CurrentBind = opts.CurrentBind,
	}

	local function resolveKeyCode(val)
		if typeof(val) == "EnumItem" then return val end
		if type(val) == "string" then return Enum.KeyCode[val] end
		return nil
	end

	table.insert(conns, bind.BindFrame.BindBox.Focused:Connect(function()
		checking = true
		bind.BindFrame.BindBox.Text = ""
	end))

	table.insert(conns, bind.BindFrame.BindBox.FocusLost:Connect(function()
		checking = false
		if bind.BindFrame.BindBox.Text == "" then
			bind.BindFrame.BindBox.Text = tostring(opts.CurrentBind)
		end
	end))

	table.insert(conns, bind.MouseEnter:Connect(function()
		tween(bind.UIStroke, { Color = Color3.fromRGB(87, 84, 104) })
	end))
	table.insert(conns, bind.MouseLeave:Connect(function()
		tween(bind.UIStroke, { Color = Color3.fromRGB(64, 61, 76) })
	end))

	table.insert(conns, bind.BindFrame.BindBox:GetPropertyChangedSignal("Text"):Connect(function()
		TweenService:Create(bind.BindFrame, TweenInfo.new(0.55, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, bind.BindFrame.BindBox.TextBounds.X + 20, 0, 30),
		}):Play()
	end))

	table.insert(conns, UserInputService.InputBegan:Connect(function(input, processed)
		if checking then
			if input.KeyCode ~= Enum.KeyCode.Unknown then
				local keyName = input.KeyCode.Name
				opts.CurrentBind = keyName
				api.CurrentBind = keyName
				bind.BindFrame.BindBox.Text = keyName
				pcall(opts.OnChangedCallback, keyName)
				bind.BindFrame.BindBox:ReleaseFocus()
			end
			return
		end

		local targetKey = resolveKeyCode(opts.CurrentBind)
		if not processed and targetKey and input.KeyCode == targetKey then
			if not opts.HoldToInteract then
				api.Active = not api.Active
				pcall(opts.Callback, api.Active)
			else
				api.Active = true
				pcall(opts.Callback, true)
				if holdConn then holdConn:Disconnect() end
				holdConn = UserInputService.InputEnded:Connect(function(ended)
					if ended.KeyCode == targetKey then
						api.Active = false
						if holdConn then holdConn:Disconnect(); holdConn = nil end
						pcall(opts.Callback, false)
					end
				end)
			end
		end
	end))

	function api:Set(nextSettings)
		opts = kwargify({
			Name = opts.Name,
			Description = opts.Description,
			CurrentBind = opts.CurrentBind,
			HoldToInteract = opts.HoldToInteract,
			Callback = opts.Callback,
			OnChangedCallback = opts.OnChangedCallback,
		}, nextSettings)
		api.Settings = opts
		api.CurrentBind = opts.CurrentBind
		bind.Name = tostring(opts.Name)
		bind.Title.Text = tostring(opts.Name)
		if bind:FindFirstChild("Desc") and type(opts.Description) == "string" then
			bind.Desc.Text = opts.Description
		end
		bind.BindFrame.BindBox.Text = tostring(opts.CurrentBind)
	end

	function api:Destroy()
		if holdConn then holdConn:Disconnect(); holdConn = nil end
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if bind.Parent then bind:Destroy() end
	end

	if flag then
		ctx.Options = ctx.Options or {}
		ctx.Options[flag] = api
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateBind = buildBind
return buildBind
