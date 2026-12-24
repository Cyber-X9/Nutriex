local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")
local Players = Services.Players or game:GetService("Players")

local Config = ctx.Config or {}
local Elements = ctx.Elements or {}
local Library = ctx.Library or {}

local Create = Elements.Create
local CreateTween = Elements.CreateTween
local GetStr = Elements.GetStr

local NotificationModule = {
	Size = UDim2.new(0, 300, 1, -100 - 56),
	SizeLower = UDim2.new(0, 300, 1, -56),
	UICorner = 18,
	UIPadding = 14,
	Holder = nil,
	NotificationIndex = 0,
	Notifications = {},
}

local FIXED_COLORS = {
	Notification = Color3.fromRGB(22, 24, 32),
	Notification2 = Color3.fromRGB(28, 30, 40),
	Notification2Transparency = 0.85,
	NotificationDuration = Color3.fromRGB(255, 255, 255),
	NotificationDurationTransparency = 0.9,
	NotificationTitle = Color3.fromRGB(245, 245, 250),
	NotificationTitleTransparency = 0,
	NotificationContent = Color3.fromRGB(190, 196, 214),
	NotificationContentTransparency = 0,
	Text = Color3.fromRGB(245, 245, 250),
}

local DEFAULT_ICONS = {
	info = "rbxassetid://10723415903",
	success = "rbxassetid://10709790644",
	warning = "rbxassetid://10709752996",
	error = "rbxassetid://10747384394",
	x = "rbxassetid://10747384394",
}

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

local function newInst(className, props, children)
	if type(Create) == "function" then
		local ok, inst = pcall(Create, className, nil, props, children)
		if ok and typeof(inst) == "Instance" then
			return inst
		end
	end
	local inst = Instance.new(className)
	local parent = nil
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
			else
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

local function tweenInst(inst, duration, props, style, dir)
	local t = duration or 0.45
	local easing = style or Enum.EasingStyle.Quint
	local direction = dir or Enum.EasingDirection.Out

	if type(CreateTween) == "function" then
		local ok = pcall(function()
			for k, v in pairs(props) do
				CreateTween({ inst, k, v, t, false, easing, direction })
			end
		end)
		if ok then
			return { Play = function() end }
		end
	end

	local tw = TweenService:Create(inst, TweenInfo.new(t, easing, direction), props)
	tw:Play()
	return tw
end

local function resolveIcon(icon)
	if type(icon) ~= "string" or icon == "" then
		return nil
	end
	if type(Library.GetIcon) == "function" then
		local ok, resolved = pcall(function()
			return Library:GetIcon(icon)
		end)
		if ok and type(resolved) == "string" and resolved ~= "" then
			return resolved
		end
	end
	if icon:find("rbxassetid://") then
		return icon
	end
	return DEFAULT_ICONS[string.lower(icon)] or icon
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

local function ensureHolderGui(parent)
	if parent and (parent:IsA("ScreenGui") or parent:IsA("Frame")) then
		return parent
	end
	local root = parent or resolveUiRoot()
	if not root then return nil end
	local existing = root:FindFirstChild("NutriexNotifyGui")
	if existing and existing:IsA("ScreenGui") then
		return existing
	end
	return newInst("ScreenGui", {
		Name = "NutriexNotifyGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 99999,
		Parent = root,
	})
end

function NotificationModule.Init(Parent)
	local NotModule = {
		Lower = false,
	}

	function NotModule.SetLower(val)
		NotModule.Lower = val
		NotModule.Frame.Size = val and NotificationModule.SizeLower or NotificationModule.Size
	end

	local targetParent = ensureHolderGui(Parent)

	NotModule.Frame = newInst("Frame", {
		Position = UDim2.new(1, -116 / 4, 0, 56),
		AnchorPoint = Vector2.new(1, 0),
		Size = NotificationModule.Size,
		Parent = targetParent,
		BackgroundTransparency = 1,
	}, {
		newInst("UIListLayout", {
			HorizontalAlignment = "Center",
			SortOrder = "LayoutOrder",
			VerticalAlignment = "Bottom",
			Padding = UDim.new(0, 8),
		}),
		newInst("UIPadding", {
			PaddingBottom = UDim.new(0, 116 / 4),
		}),
	})

	NotificationModule.Holder = NotModule.Frame
	return NotModule
end

function NotificationModule.New(ConfigData)
	ConfigData = ConfigData or {}

	local holder = ConfigData.Holder or NotificationModule.Holder
	if not holder then
		local init = NotificationModule.Init(ConfigData.Parent)
		holder = init and init.Frame
	end

	local Notification = {
		Title = hyperStr(ConfigData.Title or "Notification"),
		Content = ConfigData.Content and hyperStr(ConfigData.Content) or nil,
		Icon = ConfigData.Icon or nil,
		Background = ConfigData.Background,
		BackgroundImageTransparency = ConfigData.BackgroundImageTransparency,
		Duration = ConfigData.Duration or 5,
		Buttons = ConfigData.Buttons or {},
		CanClose = ConfigData.CanClose ~= false,
		UIElements = {},
		Closed = false,
	}

	NotificationModule.NotificationIndex = NotificationModule.NotificationIndex + 1
	NotificationModule.Notifications[NotificationModule.NotificationIndex] = Notification

	local Icon
	if Notification.Icon then
		local iconImg = resolveIcon(Notification.Icon)
		if iconImg then
			Icon = newInst("ImageLabel", {
				Size = UDim2.new(0, 26, 0, 26),
				Position = UDim2.new(0, NotificationModule.UIPadding, 0, NotificationModule.UIPadding),
				BackgroundTransparency = 1,
				Image = iconImg,
				ImageColor3 = FIXED_COLORS.Text,
			})
		end
	end

	local CloseButton
	if Notification.CanClose then
		CloseButton = newInst("ImageButton", {
			Image = DEFAULT_ICONS.x,
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 16, 0, 16),
			Position = UDim2.new(1, -NotificationModule.UIPadding, 0, NotificationModule.UIPadding),
			AnchorPoint = Vector2.new(1, 0),
			ImageColor3 = FIXED_COLORS.Text,
			ImageTransparency = 0.4,
		}, {
			newInst("TextButton", {
				Size = UDim2.new(1, 8, 1, 8),
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Text = "",
			}),
		})
	end

	local Duration = newInst("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
		BackgroundTransparency = FIXED_COLORS.NotificationDurationTransparency,
		BackgroundColor3 = FIXED_COLORS.NotificationDuration,
	}, {
		newInst("UICorner", {
			CornerRadius = UDim.new(0, NotificationModule.UICorner),
		}),
	})

	local TextContainer = newInst("Frame", {
		Size = UDim2.new(1, Notification.Icon and -28 - NotificationModule.UIPadding or 0, 1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		AutomaticSize = "Y",
	}, {
		newInst("UIPadding", {
			PaddingTop = UDim.new(0, NotificationModule.UIPadding),
			PaddingLeft = UDim.new(0, NotificationModule.UIPadding),
			PaddingRight = UDim.new(0, NotificationModule.UIPadding),
			PaddingBottom = UDim.new(0, NotificationModule.UIPadding),
		}),
		newInst("TextLabel", {
			AutomaticSize = "Y",
			Size = UDim2.new(1, -30 - NotificationModule.UIPadding, 0, 0),
			TextWrapped = true,
			TextXAlignment = "Left",
			RichText = true,
			BackgroundTransparency = 1,
			TextSize = 18,
			TextColor3 = FIXED_COLORS.NotificationTitle,
			TextTransparency = FIXED_COLORS.NotificationTitleTransparency,
			Text = Notification.Title,
			Font = Enum.Font.GothamSemibold,
		}),
		newInst("UIListLayout", {
			Padding = UDim.new(0, NotificationModule.UIPadding / 3),
		}),
	})

	if Notification.Content then
		newInst("TextLabel", {
			AutomaticSize = "Y",
			Size = UDim2.new(1, 0, 0, 0),
			TextWrapped = true,
			TextXAlignment = "Left",
			RichText = true,
			BackgroundTransparency = 1,
			TextSize = 15,
			TextColor3 = FIXED_COLORS.NotificationContent,
			TextTransparency = FIXED_COLORS.NotificationContentTransparency,
			Text = Notification.Content,
			Font = Enum.Font.GothamMedium,
			Parent = TextContainer,
		})
	end

	local DurationClipFrame = newInst("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, {
		Duration,
	})

	local Main = newInst("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		Position = UDim2.new(2, 0, 1, 0),
		AnchorPoint = Vector2.new(0, 1),
		AutomaticSize = "Y",
		BorderSizePixel = 0,
		BackgroundTransparency = 0.05,
		BackgroundColor3 = FIXED_COLORS.Notification,
	}, {
		newInst("UICorner", {
			CornerRadius = UDim.new(0, NotificationModule.UICorner),
		}),
		newInst("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BorderSizePixel = 0,
			BackgroundColor3 = FIXED_COLORS.Notification2,
			BackgroundTransparency = FIXED_COLORS.Notification2Transparency,
		}, {
			newInst("UICorner", {
				CornerRadius = UDim.new(0, NotificationModule.UICorner),
			}),
		}),
		newInst("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Name = "DurationFrame",
		}, {
			DurationClipFrame,
		}),
		newInst("ImageLabel", {
			Name = "Background",
			Image = Notification.Background or "",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			ScaleType = "Crop",
			ImageTransparency = Notification.BackgroundImageTransparency or 1,
		}, {
			newInst("UICorner", {
				CornerRadius = UDim.new(0, NotificationModule.UICorner),
			}),
		}),
		TextContainer,
		Icon,
		CloseButton,
	})

	local MainContainer = newInst("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = holder,
	}, {
		Main,
	})

	function Notification:Close()
		if not Notification.Closed then
			Notification.Closed = true
			tweenInst(
				MainContainer,
				0.45,
				{ Size = UDim2.new(1, 0, 0, -8) },
				Enum.EasingStyle.Quint,
				Enum.EasingDirection.Out
			):Play()
			tweenInst(Main, 0.55, { Position = UDim2.new(2, 0, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out):Play()
			task.wait(0.45)
			MainContainer:Destroy()
		end
	end

	task.spawn(function()
		task.wait()
		if not MainContainer.Parent then return end
		tweenInst(
			MainContainer,
			0.45,
			{ Size = UDim2.new(1, 0, 0, Main.AbsoluteSize.Y) },
			Enum.EasingStyle.Quint,
			Enum.EasingDirection.Out
		):Play()
		tweenInst(Main, 0.45, { Position = UDim2.new(0, 0, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out):Play()
		if Notification.Duration then
			Duration.Size = UDim2.new(0, Main.DurationFrame.AbsoluteSize.X, 1, 0)
			tweenInst(
				DurationClipFrame,
				Notification.Duration,
				{ Size = UDim2.new(0, 0, 1, 0) },
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.InOut
			):Play()
			task.wait(Notification.Duration)
			Notification:Close()
		end
	end)

	if CloseButton then
		local hitBtn = CloseButton:FindFirstChildOfClass("TextButton")
		if hitBtn then
			hitBtn.MouseButton1Click:Connect(function()
				Notification:Close()
			end)
		end
	end

	return Notification
end

local function attach(targetLibrary, targetWindow)
	local winState = (type(targetWindow) == "table" and targetWindow._State) or nil
	local winGui = winState and winState.ScreenGui

	local function notifyWrapper(cfg)
		if type(cfg) == "string" then
			cfg = { Content = cfg }
		end
		cfg = cfg or {}
		local payload = table.clone(cfg)
		payload.Window = payload.Window or targetWindow
		payload.Parent = payload.Parent or winGui
		payload.Holder = payload.Holder or NotificationModule.Holder
		return NotificationModule.New(payload)
	end

	if type(targetLibrary) == "table" then
		targetLibrary.Notify = function(_, cfg)
			return notifyWrapper(cfg)
		end
		targetLibrary._NutriexNotifyAttached = true
	end

	if type(targetWindow) == "table" then
		targetWindow.Notify = function(_, cfg)
			return notifyWrapper(cfg)
		end
	end
end

local NotifyModule = {
	Notify = function(cfg)
		return NotificationModule.New(type(cfg) == "string" and { Content = cfg } or (cfg or {}))
	end,
	Init = NotificationModule.Init,
	New = NotificationModule.New,
	Attach = attach,
	Module = NotificationModule,
}

ctx.Notify = NotifyModule.Notify
ctx.NotifyModule = NotifyModule

return NotifyModule
