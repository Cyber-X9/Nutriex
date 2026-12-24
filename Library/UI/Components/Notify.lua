local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")
local Players = Services.Players or game:GetService("Players")

local Config = ctx.Config or {}
local Elements = ctx.Elements or {}

local Create = Elements.Create
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local GetStr = Elements.GetStr

local FIXED_THEME = {
	Surface = Color3.fromRGB(20, 22, 30),
	SurfaceGradA = Color3.fromRGB(16, 18, 25),
	SurfaceGradB = Color3.fromRGB(28, 31, 43),
	SurfaceAlt = Color3.fromRGB(30, 33, 46),
	Stroke = Color3.fromRGB(56, 62, 86),
	Text = Color3.fromRGB(244, 246, 252),
	SubText = Color3.fromRGB(182, 189, 210),
	BackgroundTransparency = 0.06,
	StrokeTransparency = 0.35,
	CornerRadius = 16,
	Types = {
		info = Color3.fromRGB(130, 148, 255),
		success = Color3.fromRGB(82, 214, 142),
		warning = Color3.fromRGB(248, 190, 74),
		error = Color3.fromRGB(242, 98, 108),
	},
	Icons = {
		info = "rbxassetid://10723415903",
		success = "rbxassetid://10709790644",
		warning = "rbxassetid://10709752996",
		error = "rbxassetid://10747384394",
	}
}

local function fallbackCreate(className, parent, props, children)
	local inst = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				pcall(function() inst[k] = v end)
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			if typeof(child) == "Instance" then
				child.Parent = inst
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function newInst(className, parent, props, children)
	if type(Create) == "function" then
		local ok, inst = pcall(Create, className, parent, props, children)
		if ok and typeof(inst) == "Instance" then
			return inst
		end
	end
	return fallbackCreate(className, parent, props, children)
end

local function addCorner(inst, radius)
	if type(Make) == "function" then
		local ok, res = pcall(Make, "Corner", inst, UDim.new(0, radius))
		if ok and typeof(res) == "Instance" then
			return res
		end
	end
	return fallbackCreate("UICorner", inst, { CornerRadius = UDim.new(0, radius) })
end

local function addStroke(inst, props)
	if type(Make) == "function" then
		local ok, res = pcall(Make, "Stroke", inst, props)
		if ok and typeof(res) == "Instance" then
			return res
		end
	end
	return fallbackCreate("UIStroke", inst, props)
end

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

local function resolveUiRoot()
	if type(Config.resolveUiRoot) == "function" then
		local root = Config.resolveUiRoot()
		if root then return root end
	end
	if Services.CoreGui then
		return Services.CoreGui
	end
	local lp = Players.LocalPlayer
	return lp and lp:FindFirstChildOfClass("PlayerGui") or nil
end

local MAX_VISIBLE = 3
local activeToasts = {}
local holderFrame = nil
local boundGui = nil
local notifyOrder = 0

local function playTween(inst, props, time, style, dir)
	if not inst or not inst.Parent then return nil end
	local t = time or 0.25
	local easing = style or Enum.EasingStyle.Quint
	local direction = dir or Enum.EasingDirection.Out

	if type(CreateTween) == "function" then
		local ok = pcall(function()
			for k, v in pairs(props) do
				CreateTween({ inst, k, v, t, false, easing, direction })
			end
		end)
		if ok then return nil end
	end

	local tw = TweenService:Create(inst, TweenInfo.new(t, easing, direction), props)
	tw:Play()
	return tw
end

local function resolveNotifyParent(winState)
	local winGui = winState and winState.ScreenGui
	local root = resolveUiRoot()
	if not root then
		return (winGui and winGui.Parent and winGui) or ctx.ScreenGui
	end
	local existing = root:FindFirstChild("NutriexNotifyGui")
	if existing and existing:IsA("ScreenGui") then
		return existing
	end
	return newInst("ScreenGui", root, {
		Name = "NutriexNotifyGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 999
	})
end

local function ensureHolder(winState)
	local parentGui = resolveNotifyParent(winState)
	if not parentGui then return nil end

	if holderFrame and holderFrame.Parent and boundGui == parentGui then
		return holderFrame
	end

	boundGui = parentGui
	holderFrame = newInst("Frame", parentGui, {
		Name = "NutriexNotifyHolder",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -48),
		Size = UDim2.new(0, 300, 1, -100),
		BackgroundTransparency = 1,
		ZIndex = 95
	}, {
		newInst("UIListLayout", nil, {
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8)
		}),
		newInst("UIPadding", nil, {
			PaddingBottom = UDim.new(0, 16)
		})
	})

	return holderFrame
end

local function dismissToast(toast, instant)
	if not toast or toast.Closing then return end
	toast.Closing = true
	toast.Alive = false
	toast.TimerToken = (toast.TimerToken or 0) + 1

	local idx = table.find(activeToasts, toast)
	if idx then
		table.remove(activeToasts, idx)
	end

	if toast.BarTween then
		pcall(function() toast.BarTween:Cancel() end)
		toast.BarTween = nil
	end

	local container = toast.Container
	local main = toast.Main
	if container and container.Parent then
		if instant then
			container:Destroy()
			return
		end

		playTween(container, { Size = UDim2.new(1, 0, 0, -8) }, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		if main then
			playTween(main, { Position = UDim2.new(2, 0, 1, 0) }, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end
		if type(toast.FadeOut) == "function" then
			toast.FadeOut()
		end

		task.delay(0.38, function()
			if container and container.Parent then
				container:Destroy()
			end
		end)
	end
end

local function enforceMaxVisible(targetMax)
	local maxCount = targetMax or MAX_VISIBLE
	for i = #activeToasts, 1, -1 do
		local t = activeToasts[i]
		if not t or not t.Alive or t.Closing then
			table.remove(activeToasts, i)
		end
	end
	while #activeToasts > maxCount do
		local oldest = activeToasts[1]
		dismissToast(oldest, #activeToasts > (maxCount + 2))
	end
end

local function countAliveToasts()
	local n = 0
	for _, t in ipairs(activeToasts) do
		if t.Alive and not t.Closing then
			n += 1
		end
	end
	return n
end

local function Notify(Configs, winState)
	if type(Configs) == "string" then
		Configs = { Content = Configs }
	end
	Configs = Configs or {}

	local holder = ensureHolder(winState)
	if not holder then return nil end

	enforceMaxVisible(MAX_VISIBLE - 1)

	local titleText = hyperStr(Configs[1] or Configs.Title or "Nutriex Hub")
	local bodyText = hyperStr(Configs[2] or Configs.Content or Configs.Text or Configs.Desc or "")
	local duration = tonumber(Configs.Duration or Configs.Time) or 5
	if duration < 0 then duration = 0 end
	local canClose = Configs.CanClose ~= false

	local kind = string.lower(tostring(Configs.Type or Configs.Kind or "info"))
	local accentColor = FIXED_THEME.Types[kind] or FIXED_THEME.Types.info
	local iconAsset = Configs.Icon or FIXED_THEME.Icons[kind] or FIXED_THEME.Icons.info

	local actionText = Configs.ActionText or Configs.ButtonText
	local actionCallback = Configs.Callback or Configs.OnAction

	notifyOrder += 1
	local toast = {
		Closing = false,
		Alive = true,
		Order = notifyOrder,
		Remaining = duration,
		Paused = false
	}

	local container = newInst("Frame", holder, {
		Name = "NotifyContainer",
		LayoutOrder = toast.Order,
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, 0),
		ZIndex = 96
	})
	toast.Container = container

	local main = newInst("Frame", container, {
		Name = "NotifyMain",
		Size = UDim2.new(1, 0, 0, 0),
		Position = UDim2.new(2, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = FIXED_THEME.Surface,
		BackgroundTransparency = FIXED_THEME.BackgroundTransparency,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 97
	})
	toast.Main = main

	addCorner(main, FIXED_THEME.CornerRadius)
	newInst("UIGradient", main, {
		Color = ColorSequence.new(FIXED_THEME.SurfaceGradA, FIXED_THEME.SurfaceGradB),
		Rotation = 135
	})
	local stroke = addStroke(main, {
		Color = FIXED_THEME.Stroke,
		Transparency = FIXED_THEME.StrokeTransparency,
		Thickness = 1.15
	})

	-- Máscara de duração no estilo Wind (sem barra colorida lateral)
	local durationMask = newInst("Frame", main, {
		Name = "DurationMask",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 98
	})
	local durationFill = newInst("Frame", durationMask, {
		Name = "DurationFill",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = FIXED_THEME.SurfaceAlt,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 98
	})

	local padding = 14
	local contentFrame = newInst("Frame", main, {
		Name = "Content",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 100
	}, {
		newInst("UIPadding", nil, {
			PaddingTop = UDim.new(0, padding),
			PaddingBottom = UDim.new(0, padding),
			PaddingLeft = UDim.new(0, padding),
			PaddingRight = UDim.new(0, padding)
		}),
		newInst("UIListLayout", nil, {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder
		})
	})

	local iconBadge = newInst("Frame", contentFrame, {
		Name = "IconBadge",
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = FIXED_THEME.SurfaceAlt,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		ZIndex = 101
	})
	addCorner(iconBadge, 8)
	addStroke(iconBadge, {
		Color = FIXED_THEME.Stroke,
		Transparency = 0.55,
		Thickness = 1
	})

	local iconLabel = newInst("ImageLabel", iconBadge, {
		Name = "Icon",
		Size = UDim2.fromOffset(15, 15),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = iconAsset,
		ImageColor3 = accentColor,
		ZIndex = 102
	})

	local textStack = newInst("Frame", contentFrame, {
		Name = "TextStack",
		Size = UDim2.new(1, -(26 + 10 + (canClose and 26 or 0)), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		ZIndex = 101
	}, {
		newInst("UIListLayout", nil, {
			Padding = UDim.new(0, 4),
			SortOrder = Enum.SortOrder.LayoutOrder
		})
	})

	local titleLabel = newInst("TextLabel", textStack, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 14,
		Font = Enum.Font.GothamBold,
		TextColor3 = FIXED_THEME.Text,
		Text = titleText,
		LayoutOrder = 1,
		ZIndex = 102
	})

	local bodyLabel = nil
	if bodyText ~= "" then
		bodyLabel = newInst("TextLabel", textStack, {
			Name = "Body",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 12,
			Font = Enum.Font.Gotham,
			TextColor3 = FIXED_THEME.SubText,
			Text = bodyText,
			LayoutOrder = 2,
			ZIndex = 102
		})
	end

	local actionBtn, actionStroke = nil, nil
	if actionText and type(actionCallback) == "function" then
		actionBtn = newInst("TextButton", textStack, {
			Name = "Action",
			Size = UDim2.new(1, 0, 0, 26),
			BackgroundColor3 = FIXED_THEME.SurfaceAlt,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 11.5,
			TextColor3 = FIXED_THEME.Text,
			Text = hyperStr(actionText),
			LayoutOrder = 3,
			ZIndex = 102
		})
		addCorner(actionBtn, 8)
		actionStroke = addStroke(actionBtn, {
			Color = FIXED_THEME.Stroke,
			Transparency = 0.45,
			Thickness = 1
		})
		actionBtn.Activated:Connect(function()
			task.spawn(actionCallback)
			dismissToast(toast)
		end)
	end

	local closeBtn = nil
	if canClose then
		closeBtn = newInst("ImageButton", contentFrame, {
			Name = "Close",
			Size = UDim2.fromOffset(18, 18),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Image = "rbxassetid://10747384394",
			ImageTransparency = 0.35,
			ImageColor3 = FIXED_THEME.SubText,
			LayoutOrder = 3,
			ZIndex = 102
		})
		local hitPad = newInst("TextButton", closeBtn, {
			Size = UDim2.new(1, 8, 1, 8),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 103
		})
		hitPad.MouseEnter:Connect(function()
			playTween(closeBtn, { ImageTransparency = 0, ImageColor3 = FIXED_THEME.Text }, 0.12)
		end)
		hitPad.MouseLeave:Connect(function()
			playTween(closeBtn, { ImageTransparency = 0.35, ImageColor3 = FIXED_THEME.SubText }, 0.12)
		end)
		hitPad.Activated:Connect(function()
			dismissToast(toast)
		end)
	end

	toast.FadeOut = function()
		playTween(main, { BackgroundTransparency = 1 }, 0.22)
		playTween(stroke, { Transparency = 1 }, 0.18)
		playTween(durationFill, { BackgroundTransparency = 1 }, 0.18)
		playTween(iconBadge, { BackgroundTransparency = 1 }, 0.18)
		playTween(iconLabel, { ImageTransparency = 1 }, 0.18)
		playTween(titleLabel, { TextTransparency = 1 }, 0.18)
		if bodyLabel then playTween(bodyLabel, { TextTransparency = 1 }, 0.18) end
		if closeBtn then playTween(closeBtn, { ImageTransparency = 1 }, 0.18) end
		if actionBtn then
			playTween(actionBtn, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.18)
		end
		if actionStroke then playTween(actionStroke, { Transparency = 1 }, 0.18) end
	end

	local function applyType(newKind)
		if newKind then
			kind = string.lower(tostring(newKind))
			accentColor = FIXED_THEME.Types[kind] or FIXED_THEME.Types.info
			iconAsset = Configs.Icon or FIXED_THEME.Icons[kind] or FIXED_THEME.Icons.info
		end
		iconLabel.Image = iconAsset
		iconLabel.ImageColor3 = accentColor
	end

	local function startCountdown()
		if duration <= 0 or not toast.Alive then return end
		if toast.BarTween then
			pcall(function() toast.BarTween:Cancel() end)
		end
		toast.LastTick = os.clock()
		local ratio = math.clamp(toast.Remaining / duration, 0, 1)
		durationMask.Size = UDim2.fromScale(ratio, 1)
		toast.BarTween = playTween(durationMask, { Size = UDim2.fromScale(0, 1) }, toast.Remaining, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)

		local token = (toast.TimerToken or 0) + 1
		toast.TimerToken = token
		task.delay(toast.Remaining, function()
			if toast.Alive and not toast.Paused and toast.TimerToken == token then
				dismissToast(toast)
			end
		end)
	end

	local function pauseCountdown()
		if duration <= 0 or not toast.Alive or toast.Paused then return end
		toast.Paused = true
		toast.TimerToken = (toast.TimerToken or 0) + 1
		local elapsed = os.clock() - (toast.LastTick or os.clock())
		toast.Remaining = math.max(0, toast.Remaining - elapsed)
		if toast.BarTween then
			pcall(function() toast.BarTween:Cancel() end)
			toast.BarTween = nil
		end
		local ratio = math.clamp(toast.Remaining / duration, 0, 1)
		durationMask.Size = UDim2.fromScale(ratio, 1)
	end

	local function resumeCountdown()
		if duration <= 0 or not toast.Alive or not toast.Paused then return end
		toast.Paused = false
		if toast.Remaining <= 0 then
			dismissToast(toast)
		else
			startCountdown()
		end
	end

	main.MouseEnter:Connect(pauseCountdown)
	main.MouseLeave:Connect(resumeCountdown)

	table.insert(activeToasts, toast)
	enforceMaxVisible(MAX_VISIBLE)

	task.spawn(function()
		task.wait()
		if not toast.Alive or not container.Parent then return end
		local targetH = math.max(main.AbsoluteSize.Y, 54)
		playTween(container, { Size = UDim2.new(1, 0, 0, targetH) }, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		playTween(main, { Position = UDim2.new(0, 0, 1, 0) }, 0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

		if duration > 0 then
			startCountdown()
		else
			durationMask.Visible = false
		end
	end)

	local api = {}
	function api:Close() dismissToast(toast) end
	function api:SetTitle(v) titleLabel.Text = hyperStr(v) end
	function api:SetContent(v)
		if bodyLabel then bodyLabel.Text = hyperStr(v) end
	end
	function api:SetType(v) applyType(v) end
	function api:Pause() pauseCountdown() end
	function api:Resume() resumeCountdown() end
	return api
end

local function attach(targetLibrary, targetWindow)
	local winState = (type(targetWindow) == "table" and targetWindow._State) or nil

	if type(targetLibrary) == "table" then
		targetLibrary.Notify = function(_, cfg)
			return Notify(cfg, winState)
		end
		targetLibrary._NutriexNotifyAttached = true
	end

	if type(targetWindow) == "table" then
		targetWindow.Notify = function(_, cfg)
			return Notify(cfg, winState)
		end
	end
end

local NotifyModule = {
	Notify = function(cfg) return Notify(cfg, nil) end,
	Attach = attach,
	RefreshTheme = function() end,
	GetActiveCount = countAliveToasts
}

ctx.Notify = NotifyModule.Notify
ctx.NotifyModule = NotifyModule

return NotifyModule
