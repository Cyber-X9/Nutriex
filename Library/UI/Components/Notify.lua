local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")
local Players = Services.Players or game:GetService("Players")

local Config = ctx.Config or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Create = Elements.Create
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local GetStr = Elements.GetStr
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

local function ensureScale(inst, defaultScale)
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
	local lib = ctx.Library
	return (lib and lib.Themes and lib.Themes.Darker) or {}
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

local function getThemeSequence(key, fallback)
	if type(Themes.GetThemeSequence) == "function" then
		return Themes.GetThemeSequence(key, fallback)
	end
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if typeof(val) == "ColorSequence" then return val end
	if typeof(val) == "Color3" then return ColorSequence.new(val) end
	return ColorSequence.new(fallback or Color3.fromRGB(20, 20, 20))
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
local boundRefreshers = {}

local TYPE_COLORS = {
	info = function() return getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242)) end,
	success = function() return Color3.fromRGB(52, 199, 118) end,
	warning = function() return Color3.fromRGB(245, 176, 48) end,
	error = function() return Color3.fromRGB(235, 78, 86) end
}

local TYPE_ICONS = {
	info = "rbxassetid://10723415903",
	success = "rbxassetid://10709790644",
	warning = "rbxassetid://10709752996",
	error = "rbxassetid://10747384394"
}

local function playTween(inst, props, time, style, dir)
	if not inst or not inst.Parent then return nil end
	if type(CreateTween) == "function" and not props.GroupTransparency then
		local ok, res = pcall(function()
			local t = time or 0.2
			local easing = style or Enum.EasingStyle.Quint
			local direction = dir or Enum.EasingDirection.Out
			for k, v in pairs(props) do
				CreateTween({ inst, k, v, t, false, easing, direction })
			end
		end)
		if ok then return res end
	end

	local info = TweenInfo.new(
		time or 0.2,
		style or Enum.EasingStyle.Quint,
		dir or Enum.EasingDirection.Out
	)
	local tw = TweenService:Create(inst, info, props)
	tw:Play()
	return tw
end

local function registerRefresher(fn)
	table.insert(boundRefreshers, fn)
	return fn
end

local function unregisterRefresher(fn)
	local idx = table.find(boundRefreshers, fn)
	if idx then
		table.remove(boundRefreshers, idx)
	end
end

local function runRefreshers()
	for i = #boundRefreshers, 1, -1 do
		local ok = pcall(boundRefreshers[i])
		if not ok then
			table.remove(boundRefreshers, i)
		end
	end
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
	return Create("ScreenGui", root, {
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
	holderFrame = Create("Frame", parentGui, {
		Name = "NutriexNotifyHolder",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -14),
		Size = UDim2.new(0, 282, 1, -28),
		BackgroundTransparency = 1,
		ZIndex = 95
	})

	Create("UIListLayout", holderFrame, {
		Padding = UDim.new(0, 8),
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	return holderFrame
end

local function dismissToast(toast)
	if not toast or toast.Closing then return end
	toast.Closing = true
	toast.Alive = false

	if toast.Refresher then
		unregisterRefresher(toast.Refresher)
		toast.Refresher = nil
	end

	local idx = table.find(activeToasts, toast)
	if idx then
		table.remove(activeToasts, idx)
	end

	if toast.BarTween then
		pcall(function() toast.BarTween:Cancel() end)
		toast.BarTween = nil
	end

	local slot = toast.Slot
	local inner = toast.Inner
	local scale = toast.Scale
	if slot and slot.Parent then
		if inner then
			playTween(inner, { Position = UDim2.fromOffset(320, 0) }, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
		if scale then
			playTween(scale, { Scale = 0.92 }, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
		if toast.Canvas then
			playTween(toast.Canvas, { GroupTransparency = 1 }, 0.18)
		end
		task.delay(0.22, function()
			if slot and slot.Parent then
				slot:Destroy()
			end
		end)
	end
end

local function trimQueue()
	while #activeToasts > MAX_VISIBLE do
		dismissToast(activeToasts[1])
	end
end

local function Notify(Configs, winState)
	if type(Configs) == "string" then
		Configs = { Content = Configs }
	end
	Configs = Configs or {}

	local holder = ensureHolder(winState)
	if not holder then return nil end

	local titleText = hyperStr(Configs[1] or Configs.Title or "Nutriex Hub")
	local bodyText = hyperStr(Configs[2] or Configs.Content or Configs.Text or Configs.Desc or "")
	local duration = tonumber(Configs.Duration or Configs.Time) or 3.5
	if duration < 0 then duration = 0 end

	local kind = string.lower(tostring(Configs.Type or Configs.Kind or "info"))
	local accentResolver = TYPE_COLORS[kind] or TYPE_COLORS.info
	local iconAsset = Configs.Icon or TYPE_ICONS[kind] or TYPE_ICONS.info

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

	local slot = Create("Frame", holder, {
		Name = "NotifySlot",
		LayoutOrder = toast.Order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 96
	})
	toast.Slot = slot

	local canUseCanvas = pcall(function() return Instance.new("CanvasGroup") end)
	local inner = Create(canUseCanvas and "CanvasGroup" or "Frame", slot, {
		Name = "NotifyInner",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(320, 0),
		BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(22, 24, 32)),
		BackgroundTransparency = canUseCanvas and 0 or 0.06,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 97
	})
	if canUseCanvas then
		inner.GroupTransparency = 1
		toast.Canvas = inner
	end
	toast.Inner = inner

	local innerScale = ensureScale(inner, 0.94)
	toast.Scale = innerScale

	Make("Corner", inner, UDim.new(0, 11))
	InsertTheme(Create("UIGradient", inner, {
		Color = getThemeSequence("Color Hub 1", Color3.fromRGB(16, 17, 24)),
		Rotation = 135
	}), "Gradient")

	local stroke = InsertTheme(Make("Stroke", inner, {
		Color = getThemeColor3("Color Stroke", Color3.fromRGB(54, 58, 76)),
		Transparency = 0.35,
		Thickness = 1.1
	}), "Stroke")

	local accentBar = Create("Frame", inner, {
		Size = UDim2.new(0, 4, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = accentResolver(),
		BorderSizePixel = 0,
		ZIndex = 98
	})

	local contentPad = Create("Frame", inner, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 98
	})
	Create("UIPadding", contentPad, {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 11)
	})

	local bodyStack = Create("Frame", contentPad, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 98
	})
	Create("UIListLayout", bodyStack, {
		Padding = UDim.new(0, 5),
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	local topRow = Create("Frame", bodyStack, {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 99
	})

	local iconBadge = Create("Frame", topRow, {
		Size = UDim2.fromOffset(18, 18),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = accentResolver(),
		BackgroundTransparency = 0.84,
		BorderSizePixel = 0,
		ZIndex = 99
	})
	Make("Corner", iconBadge, UDim.new(0, 6))

	local icon = Create("ImageLabel", iconBadge, {
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = iconAsset,
		ImageColor3 = accentResolver(),
		ZIndex = 100
	})

	local titleLabel = InsertTheme(Create("TextLabel", topRow, {
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.fromOffset(24, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
		Text = titleText,
		ZIndex = 99
	}), "Text")

	local closeBtn = InsertTheme(Create("ImageButton", topRow, {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Image = "rbxassetid://10747384394",
		ImageTransparency = 0.35,
		ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 170, 190)),
		ZIndex = 100
	}), "DarkText")

	closeBtn.MouseEnter:Connect(function()
		playTween(closeBtn, { ImageTransparency = 0, ImageColor3 = Color3.fromRGB(255, 92, 92) }, 0.12)
	end)
	closeBtn.MouseLeave:Connect(function()
		playTween(closeBtn, { ImageTransparency = 0.35, ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(165, 170, 190)) }, 0.12)
	end)

	local bodyLabel = nil
	if bodyText ~= "" then
		bodyLabel = InsertTheme(Create("TextLabel", bodyStack, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(185, 190, 208)),
			Text = bodyText,
			LayoutOrder = 2,
			ZIndex = 99
		}), "DarkText")
	end

	if actionText and type(actionCallback) == "function" then
		local actionBtn = InsertTheme(Create("TextButton", bodyStack, {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(32, 34, 44)),
			BackgroundTransparency = 0.18,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
			Text = hyperStr(actionText),
			LayoutOrder = 3,
			ZIndex = 99
		}), "Frame")
		Make("Corner", actionBtn, UDim.new(0, 7))
		local actionStroke = InsertTheme(Make("Stroke", actionBtn, {
			Color = accentResolver(),
			Transparency = 0.55,
			Thickness = 1
		}), "Stroke")

		actionBtn.MouseEnter:Connect(function()
			playTween(actionBtn, { BackgroundTransparency = 0.05 }, 0.12)
			playTween(actionStroke, { Transparency = 0.15 }, 0.12)
		end)
		actionBtn.MouseLeave:Connect(function()
			playTween(actionBtn, { BackgroundTransparency = 0.18 }, 0.12)
			playTween(actionStroke, { Transparency = 0.55 }, 0.12)
		end)
		actionBtn.Activated:Connect(function()
			task.spawn(actionCallback)
			dismissToast(toast)
		end)
	end

	local progressBg = Create("Frame", inner, {
		Size = UDim2.new(1, 0, 0, 2.5),
		Position = UDim2.new(0, 0, 1, -2.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 99
	})
	local progressFill = Create("Frame", progressBg, {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = accentResolver(),
		BorderSizePixel = 0,
		ZIndex = 100
	})

	local function applyAccent(newKind)
		if newKind then
			kind = string.lower(tostring(newKind))
			accentResolver = TYPE_COLORS[kind] or TYPE_COLORS.info
			iconAsset = TYPE_ICONS[kind] or TYPE_ICONS.info
		end
		local c = accentResolver()
		accentBar.BackgroundColor3 = c
		iconBadge.BackgroundColor3 = c
		icon.Image = iconAsset
		icon.ImageColor3 = c
		progressFill.BackgroundColor3 = c
		stroke.Color = getThemeColor3("Color Stroke", Color3.fromRGB(54, 58, 76))
	end

	toast.Refresher = registerRefresher(function()
		if not toast.Alive or not inner or not inner.Parent then return end
		applyAccent()
	end)

	local function startCountdown()
		if duration <= 0 or not toast.Alive then return end
		if toast.BarTween then
			pcall(function() toast.BarTween:Cancel() end)
		end
		toast.LastTick = os.clock()
		local ratio = math.clamp(toast.Remaining / duration, 0, 1)
		progressFill.Size = UDim2.new(ratio, 0, 1, 0)
		toast.BarTween = playTween(progressFill, { Size = UDim2.new(0, 0, 1, 0) }, toast.Remaining, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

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
		progressFill.Size = UDim2.new(ratio, 0, 1, 0)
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

	inner.MouseEnter:Connect(pauseCountdown)
	inner.MouseLeave:Connect(resumeCountdown)

	closeBtn.Activated:Connect(function()
		dismissToast(toast)
	end)

	table.insert(activeToasts, toast)
	trimQueue()

	playTween(inner, { Position = UDim2.fromOffset(0, 0) }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	playTween(innerScale, { Scale = 1 }, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if toast.Canvas then
		playTween(toast.Canvas, { GroupTransparency = 0 }, 0.22)
	end

	if duration > 0 then
		startCountdown()
	else
		progressBg.Visible = false
	end

	local api = {}
	function api:Close() dismissToast(toast) end
	function api:SetTitle(v) titleLabel.Text = hyperStr(v) end
	function api:SetContent(v)
		if bodyLabel then
			bodyLabel.Text = hyperStr(v)
		end
	end
	function api:SetType(v) applyAccent(v) end
	function api:Pause() pauseCountdown() end
	function api:Resume() resumeCountdown() end
	return api
end

local function attach(targetLibrary, targetWindow)
	local winState = (type(targetWindow) == "table" and targetWindow._State) or nil

	if winState and type(winState.RegisterThemeRefresher) == "function" then
		winState.RegisterThemeRefresher(runRefreshers)
	end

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
	RefreshTheme = runRefreshers
}

ctx.Notify = NotifyModule.Notify
ctx.NotifyModule = NotifyModule

return NotifyModule