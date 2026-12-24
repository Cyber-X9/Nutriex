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
	Surface = Color3.fromRGB(22, 24, 34),
	SurfaceAlt = Color3.fromRGB(32, 36, 50),
	Stroke = Color3.fromRGB(64, 70, 96),
	Text = Color3.fromRGB(245, 247, 252),
	SubText = Color3.fromRGB(182, 190, 212),
	BackgroundTransparency = 0.08,
	StrokeTransparency = 0.35,
	CornerRadius = 14,
	Types = {
		info = Color3.fromRGB(122, 145, 255),
		success = Color3.fromRGB(72, 212, 138),
		warning = Color3.fromRGB(248, 190, 74),
		error = Color3.fromRGB(242, 92, 104),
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
	local t = time or 0.24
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
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 68),
		Size = UDim2.new(0, 310, 1, -84),
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		ZIndex = 95
	}, {
		newInst("UIListLayout", nil, {
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8)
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

	local main = toast.Main
	if main and main.Parent then
		if instant then
			main:Destroy()
			return
		end

		playTween(main, {
			Position = UDim2.new(1.25, 0, 0, 0),
			BackgroundTransparency = 1
		}, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

		if type(toast.FadeOut) == "function" then
			toast.FadeOut()
		end

		task.delay(0.26, function()
			if main and main.Parent then
				main:Destroy()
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
	local duration = tonumber(Configs.Duration or Configs.Time) or 4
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

	local main = newInst("Frame", holder, {
		Name = "NotifyMain",
		LayoutOrder = toast.Order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Position = UDim2.new(1.25, 0, 0, 0),
		BackgroundColor3 = FIXED_THEME.Surface,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 97
	})
	toast.Main = main

	addCorner(main, FIXED_THEME.CornerRadius)
	local stroke = addStroke(main, {
		Color = FIXED_THEME.Stroke,
		Transparency = 1,
		Thickness = 1.1
	})

	local iconBadge = newInst("Frame", main, {
		Name = "IconBadge",
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.fromOffset(12, 12),
		BackgroundColor3 = FIXED_THEME.SurfaceAlt,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 99
	})
	addCorner(iconBadge, 8)

	local iconLabel = newInst("ImageLabel", iconBadge, {
		Name = "Icon",
		Size = UDim2.fromOffset(15, 15),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = iconAsset,
		ImageColor3 = accentColor,
		ImageTransparency = 1,
		ZIndex = 100
	})

	local closeBtn = nil
	if canClose then
		closeBtn = newInst("ImageButton", main, {
			Name = "Close",
			Size = UDim2.fromOffset(18, 18),
			Position = UDim2.new(1, -12, 0, 12),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Image = "rbxassetid://10747384394",
			ImageTransparency = 1,
			ImageColor3 = FIXED_THEME.SubText,
			ZIndex = 101
		})
		closeBtn.MouseEnter:Connect(function()
			playTween(closeBtn, { ImageTransparency = 0, ImageColor3 = Color3.fromRGB(255, 92, 92) }, 0.12)
		end)
		closeBtn.MouseLeave:Connect(function()
			playTween(closeBtn, { ImageTransparency = 0.35, ImageColor3 = FIXED_THEME.SubText }, 0.12)
		end)
		closeBtn.Activated:Connect(function()
			dismissToast(toast)
		end)
	end

	local rightPad = canClose and 86 or 60
	local textStack = newInst("Frame", main, {
		Name = "TextStack",
		Position = UDim2.fromOffset(48, 12),
		Size = UDim2.new(1, -rightPad, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 99
	}, {
		newInst("UIListLayout", nil, {
			Padding = UDim.new(0, 3),
			SortOrder = Enum.SortOrder.LayoutOrder
		}),
		newInst("UIPadding", nil, {
			PaddingBottom = UDim.new(0, actionText and 14 or 16)
		})
	})

	local titleLabel = newInst("TextLabel", textStack, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 13.5,
		Font = Enum.Font.GothamBold,
		TextColor3 = FIXED_THEME.Text,
		TextTransparency = 1,
		Text = titleText,
		LayoutOrder = 1,
		ZIndex = 100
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
			TextTransparency = 1,
			Text = bodyText,
			LayoutOrder = 2,
			ZIndex = 100
		})
	end

	local actionBtn = nil
	if actionText and type(actionCallback) == "function" then
		actionBtn = newInst("TextButton", textStack, {
			Name = "Action",
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = FIXED_THEME.SurfaceAlt,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Font = Enum.Font.GothamMedium,
			TextSize = 11.5,
			TextColor3 = FIXED_THEME.Text,
			TextTransparency = 1,
			Text = hyperStr(actionText),
			LayoutOrder = 3,
			ZIndex = 100
		})
		addCorner(actionBtn, 7)
		actionBtn.Activated:Connect(function()
			task.spawn(actionCallback)
			dismissToast(toast)
		end)
	end

	local barTrack = newInst("Frame", main, {
		Name = "ProgressTrack",
		Size = UDim2.new(1, 0, 0, 2.5),
		Position = UDim2.new(0, 0, 1, -2.5),
		BackgroundColor3 = FIXED_THEME.SurfaceAlt,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 102
	})
	local barFill = newInst("Frame", barTrack, {
		Name = "ProgressFill",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = accentColor,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 103
	})

	toast.FadeOut = function()
		playTween(stroke, { Transparency = 1 }, 0.16)
		playTween(iconBadge, { BackgroundTransparency = 1 }, 0.16)
		playTween(iconLabel, { ImageTransparency = 1 }, 0.16)
		playTween(titleLabel, { TextTransparency = 1 }, 0.16)
		if bodyLabel then playTween(bodyLabel, { TextTransparency = 1 }, 0.16) end
		if closeBtn then playTween(closeBtn, { ImageTransparency = 1 }, 0.16) end
		if actionBtn then playTween(actionBtn, { BackgroundTransparency = 1, TextTransparency = 1 }, 0.16) end
		playTween(barTrack, { BackgroundTransparency = 1 }, 0.16)
		playTween(barFill, { BackgroundTransparency = 1 }, 0.16)
	end

	local function applyType(newKind)
		if newKind then
			kind = string.lower(tostring(newKind))
			accentColor = FIXED_THEME.Types[kind] or FIXED_THEME.Types.info
			iconAsset = Configs.Icon or FIXED_THEME.Icons[kind] or FIXED_THEME.Icons.info
		end
		iconLabel.Image = iconAsset
		iconLabel.ImageColor3 = accentColor
		barFill.BackgroundColor3 = accentColor
	end

	local function startCountdown()
		if duration <= 0 or not toast.Alive then return end
		if toast.BarTween then
			pcall(function() toast.BarTween:Cancel() end)
		end
		toast.LastTick = os.clock()
		local ratio = math.clamp(toast.Remaining / duration, 0, 1)
		barFill.Size = UDim2.fromScale(ratio, 1)
		toast.BarTween = playTween(barFill, { Size = UDim2.fromScale(0, 1) }, toast.Remaining, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)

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
		barFill.Size = UDim2.fromScale(ratio, 1)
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

	playTween(main, {
		Position = UDim2.fromScale(0, 0),
		BackgroundTransparency = FIXED_THEME.BackgroundTransparency
	}, 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	playTween(stroke, { Transparency = FIXED_THEME.StrokeTransparency }, 0.2)
	playTween(iconBadge, { BackgroundTransparency = 0.25 }, 0.2)
	playTween(iconLabel, { ImageTransparency = 0 }, 0.2)
	playTween(titleLabel, { TextTransparency = 0 }, 0.2)
	if bodyLabel then playTween(bodyLabel, { TextTransparency = 0 }, 0.2) end
	if closeBtn then playTween(closeBtn, { ImageTransparency = 0.35 }, 0.2) end
	if actionBtn then playTween(actionBtn, { BackgroundTransparency = 0.12, TextTransparency = 0 }, 0.2) end

	if duration > 0 then
		playTween(barTrack, { BackgroundTransparency = 0.65 }, 0.2)
		playTween(barFill, { BackgroundTransparency = 0 }, 0.2)
		startCountdown()
	else
		barTrack.Visible = false
	end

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