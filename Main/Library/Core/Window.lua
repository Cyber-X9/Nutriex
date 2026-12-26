-- Core/Window.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local TweenService = Services.TweenService or game:GetService("TweenService")
local Players = Services.Players or game:GetService("Players")
local Helpers = ctx.Helpers or {}

local function isValidSize(sz)
	return typeof(sz) == "UDim2" and sz.X.Offset > 120 and sz.Y.Offset > 30
end

local function makeDraggable(bar, targetWindow, dragBar, dragCosmetic, enableTaptic, connections)
	if not bar or not targetWindow then return end

	local dragging = false
	local dragInput = nil
	local mouseStart = nil
	local winStart = nil
	local activeTween = nil

	local function setBarState(sizeX, alpha)
		if dragCosmetic and enableTaptic then
			TweenService:Create(dragCosmetic, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(sizeX, 4),
				BackgroundTransparency = alpha,
			}):Play()
		end
	end

	if dragBar and enableTaptic then
		table.insert(connections, dragBar.MouseEnter:Connect(function()
			if not dragging then setBarState(120, 0.5) end
		end))
		table.insert(connections, dragBar.MouseLeave:Connect(function()
			if not dragging then setBarState(100, 0.7) end
		end))
	end

	table.insert(connections, bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragInput = input
			mouseStart = input.Position
			winStart = targetWindow.Position
			setBarState(110, 0)
		end
	end))

	table.insert(connections, bar.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and input == dragInput then
			local delta = input.Position - mouseStart
			local newPos = UDim2.new(
				winStart.X.Scale,
				winStart.X.Offset + delta.X,
				winStart.Y.Scale,
				winStart.Y.Offset + delta.Y
			)
			if activeTween then
				activeTween:Cancel()
			end
			activeTween = TweenService:Create(
				targetWindow,
				TweenInfo.new(0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
				{ Position = newPos }
			)
			activeTween:Play()

			if dragBar then
				dragBar.Position = UDim2.new(newPos.X.Scale, newPos.X.Offset, newPos.Y.Scale, newPos.Y.Offset + 240)
			end
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input == dragInput then
			dragging = false
			dragInput = nil
			setBarState(100, 0.7)
		end
	end))
end

local function createWindow(api, hostGui, windowSettings)
	local kwargify = Helpers.Kwargify or function(d, p) return p or d end
	local opts = kwargify({
		Name = "Nutriex UI Window",
		Subtitle = "",
		LogoID = "6031097225",
		LoadingEnabled = true,
		LoadingTitle = "Nutriex Interface Suite",
		LoadingSubtitle = "Nutriex Studio",
		ConfigSettings = {},
		KeySystem = false,
		KeySettings = {},
	}, windowSettings)

	local camera = workspace.CurrentCamera
	local mainSize, minSize
	if camera and camera.ViewportSize.X > 774 and camera.ViewportSize.Y > 503 then
		mainSize = UDim2.fromOffset(675, 424)
		minSize = UDim2.fromOffset(500, 42)
	else
		local vp = camera and camera.ViewportSize or Vector2.new(800, 600)
		mainSize = UDim2.fromOffset(math.max(vp.X - 100, 320), math.max(vp.Y - 100, 240))
		minSize = UDim2.fromOffset(math.max(vp.X - 275, 220), 42)
	end

	local main = hostGui.SmartWindow
	local navigation = main.Navigation
	local elementsParent = main:FindFirstChild("Elements")
	local elements = elementsParent and elementsParent:FindFirstChild("Interactions") or main.Elements.Interactions
	local loadingFrame = main:FindFirstChild("LoadingFrame")
	local keySystem = main:FindFirstChild("KeySystem")
	local shadowHolder = main.Parent and main.Parent:FindFirstChild("ShadowHolder") or nil
	local dragBar = hostGui:FindFirstChild("Drag")
	local dragInteract = dragBar and dragBar:FindFirstChild("Interact") or nil
	local dragCosmetic = dragBar and dragBar:FindFirstChild("Drag") or nil

	local refs = {
		HostGui = hostGui,
		Main = main,
		Navigation = navigation,
		Elements = elements,
		WindowName = opts.Name,
		Connections = {},
		Cleanups = {},
	}

	local savedSize = mainSize
	local stateToken = 0
	local destroyed = false

	local windowApi = {
		Bind = Enum.KeyCode.K,
		CurrentTab = nil,
		State = true,
		Size = false,
		Settings = opts,
	}

	local function syncShadow()
		if shadowHolder then
			shadowHolder.Position = main.Position
			shadowHolder.Size = main.Size
		end
	end

	local function restoreChromeTransparency()
		if main:FindFirstChild("Line") then
			TweenService:Create(main.Line, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0 }):Play()
		end
		if main:FindFirstChild("Logo") then
			TweenService:Create(main.Logo, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { ImageTransparency = 0 }):Play()
		end
		if main:FindFirstChild("Title") then
			local t = main.Title:FindFirstChild("Title")
			local s = main.Title:FindFirstChild("subtitle")
			if t then TweenService:Create(t, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play() end
			if s then TweenService:Create(s, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play() end
		end
		if navigation and navigation:FindFirstChild("Line") then
			TweenService:Create(navigation.Line, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0 }):Play()
		end
		if elementsParent then
			elementsParent.Visible = true
			TweenService:Create(elementsParent, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.08 }):Play()
		end
		if main:FindFirstChild("Controls") then
			for _, ctrl in ipairs(main.Controls:GetChildren()) do
				if ctrl:IsA("Frame") and ctrl.Name ~= "Theme" then
					ctrl.Visible = true
					TweenService:Create(ctrl, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.25 }):Play()
					if ctrl:FindFirstChild("UIStroke") then
						TweenService:Create(ctrl.UIStroke, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { Transparency = 0.5 }):Play()
					end
					if ctrl:FindFirstChild("ImageLabel") then
						TweenService:Create(ctrl.ImageLabel, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { ImageTransparency = 0.25 }):Play()
					end
				end
			end
		end
	end

	function windowApi:Hide(bind, notif)
		if destroyed then return end
		stateToken += 1
		local token = stateToken

		if isValidSize(main.Size) then
			savedSize = main.Size
		end
		windowApi.State = false

		if notif and ctx.Notifications then
			local keyName = tostring(bind):gsub("^Enum%.KeyCode%.", "")
			ctx.Notifications.Dispatch(api, hostGui, {
				Title = "Interface Hidden",
				Content = "Reopen using the UI bind in Settings (" .. keyName .. ").",
				Icon = "visibility_off",
			})
		end

		TweenService:Create(main, TweenInfo.new(0.25, Enum.EasingStyle.Exponential), { BackgroundTransparency = 1 }):Play()

		task.delay(0.26, function()
			if destroyed or token ~= stateToken then return end
			main.Visible = false
			main.Size = UDim2.new()
			if elementsParent then
				elementsParent.Visible = false
			end
			if shadowHolder then
				shadowHolder.Visible = false
			end
			syncShadow()
		end)
	end

	function windowApi:Unhide()
		if destroyed then return end
		stateToken += 1
		windowApi.State = true

		local targetSize = isValidSize(savedSize) and savedSize or mainSize
		main.Visible = true
		main.Size = targetSize

		if navigation then
			navigation.Visible = true
			if navigation.Size.X.Offset <= 60 then
				navigation.Size = UDim2.new(navigation.Size.X.Scale, 205, navigation.Size.Y.Scale, navigation.Size.Y.Offset)
			end
		end

		if elementsParent then
			elementsParent.Visible = true
			if navigation and navigation.Size.X.Offset > 60 then
				elementsParent.Size = UDim2.new(1, -205, elementsParent.Size.Y.Scale, elementsParent.Size.Y.Offset)
			end
		end

		if shadowHolder then
			shadowHolder.Visible = true
		end
		syncShadow()

		if dragBar then
			dragBar.Visible = not windowApi.Size
			dragBar.Position = UDim2.new(main.Position.X.Scale, main.Position.X.Offset, main.Position.Y.Scale, main.Position.Y.Offset + 240)
		end

		restoreChromeTransparency()
		TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			BackgroundTransparency = 0.2,
			Size = targetSize,
		}):Play()
	end

	function windowApi:Maximize()
		if destroyed then return end
		windowApi.Size = false
		savedSize = mainSize

		if main:FindFirstChild("Controls") and main.Controls:FindFirstChild("ToggleSize") then
			main.Controls.ToggleSize.ImageLabel.Image = "rbxassetid://10137941941"
		end
		if elementsParent then
			elementsParent.Visible = true
			elementsParent.Size = UDim2.new(1, -205, 1, elementsParent.Size.Y.Offset)
		end
		if navigation then
			navigation.Visible = true
			navigation.Size = UDim2.new(navigation.Size.X.Scale, 205, navigation.Size.Y.Scale, navigation.Size.Y.Offset)
		end
		if shadowHolder then
			shadowHolder.Visible = true
		end

		local tw = TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Exponential), { Size = mainSize })
		tw.Completed:Once(syncShadow)
		tw:Play()
	end

	function windowApi:Minimize()
		if destroyed then return end
		windowApi.Size = true
		if isValidSize(main.Size) then
			savedSize = main.Size
		end

		if main:FindFirstChild("Controls") and main.Controls:FindFirstChild("ToggleSize") then
			main.Controls.ToggleSize.ImageLabel.Image = "rbxassetid://11036884234"
		end
		if elementsParent then
			elementsParent.Visible = false
		end
		if navigation then
			navigation.Visible = false
		end

		local tw = TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Exponential), { Size = minSize })
		tw.Completed:Once(syncShadow)
		tw:Play()
	end

	function windowApi:Destroy()
		if destroyed then return end
		destroyed = true
		stateToken += 1

		for _, fn in ipairs(refs.Cleanups) do
			pcall(fn)
		end
		for _, conn in ipairs(refs.Connections) do
			pcall(function() conn:Disconnect() end)
		end
		if hostGui and hostGui.Parent then
			hostGui:Destroy()
		end
	end

	-- Configura cabeçalho e estado inicial
	main.Title.Title.Text = opts.Name
	main.Title.subtitle.Text = opts.Subtitle
	main.Logo.Image = "rbxassetid://" .. tostring(opts.LogoID)
	main.Visible = true
	main.BackgroundTransparency = 1
	main.Size = UDim2.fromOffset(mainSize.X.Offset - 70, mainSize.Y.Offset - 55)
	syncShadow()

	table.insert(refs.Connections, main:GetPropertyChangedSignal("Position"):Connect(syncShadow))
	table.insert(refs.Connections, main:GetPropertyChangedSignal("Size"):Connect(syncShadow))

local localPlayer = Players.LocalPlayer
  if localPlayer and navigation and navigation:FindFirstChild("Player") then
	local playerFrame = navigation.Player
	local nameLabel = playerFrame:FindFirstChild("Namez") or playerFrame:FindFirstChild("DisplayName")
	local userLabel = playerFrame:FindFirstChild("TextLabel") or playerFrame:FindFirstChild("Username")

	if nameLabel and nameLabel:IsA("TextLabel") then
		nameLabel.Text = localPlayer.DisplayName
	end
	if userLabel and userLabel:IsA("TextLabel") then
		userLabel.Text = localPlayer.Name
	end

	local iconHolder = playerFrame:FindFirstChild("icon") or playerFrame:FindFirstChild("Icon")
	local avatarImg = (iconHolder and (iconHolder:FindFirstChildWhichIsA("ImageLabel", true) or (iconHolder:IsA("ImageLabel") and iconHolder)))
		or playerFrame:FindFirstChildWhichIsA("ImageLabel", true)

	if avatarImg then
		avatarImg.Visible = true
		avatarImg.ImageTransparency = 0
		avatarImg.Image = string.format(
			"rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150",
			localPlayer.UserId
		)

		task.spawn(function()
			local ok, content = pcall(function()
				return Players:GetUserThumbnailAsync(
					localPlayer.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size150x150
				)
			end)
			if ok and type(content) == "string" and content ~= "" and avatarImg.Parent then
				avatarImg.Image = content
			end
		end)
	end
end

	if main:FindFirstChild("Controls") then
		for _, ctrl in ipairs(main.Controls:GetChildren()) do
			if ctrl:IsA("GuiObject") then ctrl.Visible = false end
		end
	end

	hostGui.Enabled = true

	-- KeySystem opcional
	if opts.KeySystem and keySystem then
		local ks = kwargify({
			Title = opts.Name,
			Subtitle = "Key System",
			Note = "No Instructions",
			SaveKey = true,
			Key = {},
		}, opts.KeySettings)
		if type(ks.Key) == "string" then ks.Key = { ks.Key } end

		local unlocked = false
		keySystem.Visible = true
		keySystem.Title.Text = ks.Title
		keySystem.Subtitle.Text = ks.Subtitle
		keySystem.textshit.Text = ks.Note

		table.insert(refs.Connections, keySystem.Action.Submit.Interact.MouseButton1Click:Connect(function()
			local typed = keySystem.Input.InputBox.Text
			if #typed == 0 then return end
			for _, valid in ipairs(ks.Key) do
				if typed == valid then
					unlocked = true
					keySystem.Visible = false
					break
				end
			end
			if not unlocked then
				keySystem.Input.InputBox.Text = "Incorrect Key"
				task.delay(0.5, function()
					if keySystem.Parent then keySystem.Input.InputBox.Text = "" end
				end)
			end
		end))

		table.insert(refs.Connections, keySystem.Close.MouseButton1Click:Connect(function()
			windowApi:Destroy()
		end))

		repeat task.wait(0.05) until unlocked or not hostGui.Parent or destroyed
		if not hostGui.Parent or destroyed then return windowApi end
	end

	if opts.LoadingEnabled and loadingFrame then
		loadingFrame.Visible = true
		loadingFrame.Frame.Frame.Title.Text = opts.LoadingTitle
		loadingFrame.Frame.Frame.Subtitle.Text = opts.LoadingSubtitle
		loadingFrame.Version.Text = (ctx.Config and ctx.Config.Release) or "Nutriex V3"
		task.wait(1.2)
		TweenService:Create(loadingFrame, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { BackgroundTransparency = 1 }):Play()
		task.wait(0.4)
		loadingFrame.Visible = false
	end

	restoreChromeTransparency()
	local openTween = TweenService:Create(main, TweenInfo.new(0.45, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.2,
		Size = mainSize,
	})
	openTween.Completed:Once(syncShadow)
	openTween:Play()

	makeDraggable(main:FindFirstChild("Drag"), main, dragBar, dragCosmetic, false, refs.Connections)
	if hostGui:FindFirstChild("MobileSupport") then
		makeDraggable(hostGui.MobileSupport, hostGui.MobileSupport, nil, nil, false, refs.Connections)
	end
	if dragInteract then
		makeDraggable(dragInteract, main, dragBar, dragCosmetic, true, refs.Connections)
	end

	if ctx.HomeTabBuilder then
		ctx.HomeTabBuilder(windowApi, refs)
	end

	return windowApi
end

ctx.WindowBuilder = createWindow
return createWindow