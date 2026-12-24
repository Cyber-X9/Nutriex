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

local function getThemeValue(key, fallback)
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if val ~= nil then return val end
	return fallback
end

local function getThemeColor3(key, fallback)
	if type(Themes.GetThemeColor3) == "function" then
		return Themes.GetThemeColor3(key, fallback)
	end
	local val = getThemeValue(key, fallback)
	if typeof(val) == "Color3" then return val end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then return val.Keypoints[1].Value end
	return fallback
end

local function getThemeSequence(key, fallback)
	if type(Themes.GetThemeSequence) == "function" then
		return Themes.GetThemeSequence(key, fallback)
	end
	local val = getThemeValue(key, fallback)
	if typeof(val) == "ColorSequence" then return val end
	if typeof(val) == "Color3" then return ColorSequence.new(val) end
	return ColorSequence.new(fallback or Color3.fromRGB(28, 30, 40))
end

local function resolveSurfaceColor()
	local hub2 = getThemeColor3("Color Hub 2", nil)
	if typeof(hub2) == "Color3" then
		local lum = (hub2.R * 0.299) + (hub2.G * 0.587) + (hub2.B * 0.114)
		if lum < 0.03 then
			return Color3.fromRGB(24, 26, 36)
		end
		return hub2
	end
	return Color3.fromRGB(24, 26, 36)
end

local function resolveGradientSequence()
	local base = resolveSurfaceColor()
	local seq = getThemeSequence("Color Hub 1", base)
	local kps = seq.Keypoints
	if #kps >= 2 then
		local lum0 = (kps[1].Value.R * 0.299) + (kps[1].Value.G * 0.587) + (kps[1].Value.B * 0.114)
		local lum1 = (kps[#kps].Value.R * 0.299) + (kps[#kps].Value.G * 0.587) + (kps[#kps].Value.B * 0.114)
		if lum0 < 0.03 and lum1 < 0.03 then
			local lighter = base:Lerp(Color3.new(1, 1, 1), 0.12)
			return ColorSequence.new(base, lighter)
		end
	end
	return seq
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
	if type(CreateTween) == "function" then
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
		Position = UDim2.new(1, -16, 1, -56),
		Size = UDim2.new(0, 286, 1, -72),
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

local function countAliveToasts()
	local n = 0
	for _, t in ipairs(activeToasts) do
		if t.Alive and not t.Closing then
			n += 1
		end
	end
	return n
end

local function dismissToast(toast, instant)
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
		if instant then
			slot:Destroy()
			return
		end
		if inner then
			playTween(inner, {
				Position = UDim2.fromOffset(320, 0),
				BackgroundTransparency = 1
			}, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
		if toast.Stroke then
			playTween(toast.Stroke, { Transparency = 1 }, 0.16)
		end
		if scale then
			playTween(scale, { Scale = 0.92 }, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		end
		if type(toast.FadeOut) == "function" then
			toast.FadeOut()
		end
		task.delay(0.22, function()
			if slot and slot.Parent then
				slot:Destroy()
			end
		end)
	end
end

local function enforceMaxVisible(targetMax)
	local maxCount = targetMax or MAX_VISIBLE
	-- Remove primeiro os que já estão fechando da lista viva
	for i = #activeToasts, 1, -1 do
		local t = activeToasts[i]
		if not t or not t.Alive or t.Closing then
			table.remove(activeToasts, i)
		end
	end
	-- Dispensa os mais antigos até sobrar no máximo (targetMax)
	while #activeToasts > maxCount do
		local oldest = activeToasts[1]
		dismissToast(oldest, #activeToasts > (maxCount + 2))
	end
end

local function Notify(Configs, winState)
	if type(Configs) == "string" then
		Configs = { Content = Configs }
	end
	Configs = Configs or {}

	local holder = ensureHolder(winState)
	if not holder then return nil end

	-- Garante espaço para a nova notificação mantendo no máximo MAX_VISIBLE na tela
	enforceMaxVisible(MAX_VISIBLE - 1)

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
		ClipsDescendants = true,
		ZIndex = 96
	})
	toast.Slot = slot

	local surfaceColor = resolveSurfaceColor()

	local inner = Create("Frame", slot, {
		Name = "NotifyInner",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(320, 0),
		BackgroundColor3 = surfaceColor,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = false,
		ZIndex = 97
	})
	toast.Inner = inner

	local innerScale = ensureScale(inner, 1)
	toast.Scale = innerScale

	Make("Corner", inner, UDim.new(0, 11))

	local gradient = Create("UIGradient", inner, {
		Color = resolveGradientSequence(),
		Rotation = 135
	})

	local stroke = Make("Stroke", inner, {
		Color = getThemeColor3("Color Stroke", Color3.fromRGB(62, 68, 92)),
		Transparency = 1,
		Thickness = 1.15
	})
	toast.Stroke = stroke

	local accentBar = Create("Frame", inner, {
		Size = UDim2.new(0, 4, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = accentResolver(),
		BackgroundTransparency = 1,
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
		BackgroundTransparency = 1,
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
		ImageTransparency = 1,
		ZIndex = 100
	})

	local titleLabel = Create("TextLabel", topRow, {
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.fromOffset(24, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
		TextTransparency = 1,
		Text = titleText,
		ZIndex = 99
	})

	local closeBtn = Create("ImageButton", topRow, {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Image = "rbxassetid://10747384394",
		ImageTransparency = 1,
		ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(180, 186, 206)),
		ZIndex = 100
	})

	closeBtn.MouseEnter:Connect(function()
		playTween(closeBtn, { ImageTransparency = 0, ImageColor3 = Color3.fromRGB(255, 92, 92) }, 0.12)
	end)
	closeBtn.MouseLeave:Connect(function()
		playTween(closeBtn, { ImageTransparency = 0.35, ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(180, 186, 206)) }, 0.12)
	end)

	local bodyLabel = nil
	if bodyText ~= "" then
		bodyLabel = Create("TextLabel", bodyStack, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(190, 196, 214)),
			TextTransparency = 1,
			Text = bodyText,
			LayoutOrder = 2,
			ZIndex = 99
		})
	end

	local actionBtn, actionStroke = nil, nil
	if actionText and type(actionCallback) == "function" then
		actionBtn = Create("TextButton", bodyStack, {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = resolveSurfaceColor():Lerp(Color3.new(1, 1, 1), 0.08),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 11,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250)),
			TextTransparency = 1,
			Text = hyperStr(actionText),
			LayoutOrder = 3,
			ZIndex = 99
		})
		Make("Corner", actionBtn, UDim.new(0, 7))
		actionStroke = Make("Stroke", actionBtn, {
			Color = accentResolver(),
			Transparency = 1,
			Thickness = 1
		})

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
		Size = UDim2.new(1, 0, 0, 2),
		Position = UDim2.new(0, 0, 1, -2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 99
	})
	local progressFill = Create("Frame", progressBg, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = accentResolver(),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 100
	})

	toast.FadeOut = function()
		playTween(accentBar, { BackgroundTransparency = 1 }, 0.16)
		playTween(iconBadge, { BackgroundTransparency = 1 }, 0.16)
		playTween(icon, { ImageTransparency = 1 }, 0.16)
		playTween(titleLabel, { TextTransparency = 1 }, 0.16)
		playTween(closeBtn, { ImageTransparency = 1 }, 0.16)
		if bodyLabel then playTween(bodyLabel, { TextTransparency = 1 }, 0.16) end
		if actionBtn then
			playTween(actionBtn, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.16)
		end
		if actionStroke then playTween(actionStroke, { Transparency = 1 }, 0.16) end
		playTween(progressBg, { BackgroundTransparency = 1 }, 0.16)
		playTween(progressFill, { BackgroundTransparency = 1 }, 0.16)
	end

	local function applyAccent(newKind)
		if newKind then
			kind = string.lower(tostring(newKind))
			accentResolver = TYPE_COLORS[kind] or TYPE_COLORS.info
			iconAsset = TYPE_ICONS[kind] or TYPE_ICONS.info
		end
		local c = accentResolver()
		local surf = resolveSurfaceColor()
		inner.BackgroundColor3 = surf
		gradient.Color = resolveGradientSequence()
		accentBar.BackgroundColor3 = c
		iconBadge.BackgroundColor3 = c
		icon.Image = iconAsset
		icon.ImageColor3 = c
		titleLabel.TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250))
		closeBtn.ImageColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(180, 186, 206))
		if bodyLabel then
			bodyLabel.TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(190, 196, 214))
		end
		if actionBtn then
			actionBtn.BackgroundColor3 = surf:Lerp(Color3.new(1, 1, 1), 0.08)
			actionBtn.TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 250))
		end
		if actionStroke then
			actionStroke.Color = c
		end
		progressFill.BackgroundColor3 = c
		stroke.Color = getThemeColor3("Color Stroke", Color3.fromRGB(62, 68, 92))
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
		progressFill.Size = UDim2.fromScale(ratio, 1)
		toast.BarTween = playTween(progressFill, { Size = UDim2.fromScale(0, 1) }, toast.Remaining, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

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
		progressFill.Size = UDim2.fromScale(ratio, 1)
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
	enforceMaxVisible(MAX_VISIBLE)

	playTween(inner, {
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 0.08
	}, 0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	playTween(stroke, { Transparency = 0.35 }, 0.22)
	playTween(accentBar, { BackgroundTransparency = 0 }, 0.22)
	playTween(iconBadge, { BackgroundTransparency = 0.84 }, 0.22)
	playTween(icon, { ImageTransparency = 0 }, 0.22)
	playTween(titleLabel, { TextTransparency = 0 }, 0.22)
	playTween(closeBtn, { ImageTransparency = 0.35 }, 0.22)
	if bodyLabel then playTween(bodyLabel, { TextTransparency = 0 }, 0.22) end
	if actionBtn then
		playTween(actionBtn, { BackgroundTransparency = 0.18, TextTransparency = 0 }, 0.22)
	end
	if actionStroke then playTween(actionStroke, { Transparency = 0.55 }, 0.22) end
	if duration > 0 then
		playTween(progressBg, { BackgroundTransparency = 0.9 }, 0.22)
		playTween(progressFill, { BackgroundTransparency = 0 }, 0.22)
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
	RefreshTheme = runRefreshers,
	GetActiveCount = countAliveToasts
}

ctx.Notify = NotifyModule.Notify
ctx.NotifyModule = NotifyModule

return NotifyModule