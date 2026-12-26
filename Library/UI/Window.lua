-- Core/Window.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local TweenService = Services.TweenService or game:GetService("TweenService")
local HttpService = Services.HttpService or game:GetService("HttpService")
local Players = Services.Players or game:GetService("Players")
local Helpers = ctx.Helpers or {}

local function makeDraggable(bar, targetWindow, dragBar, dragCosmetic, enableTaptic, connections)
	if not bar or not targetWindow then return end

	local dragging = false
	local dragInput = nil
	local mouseStart = nil
	local winStart = nil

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
			local newPos = UDim2.new(winStart.X.Scale, winStart.X.Offset + delta.X, winStart.Y.Scale, winStart.Y.Offset + delta.Y)
			TweenService:Create(targetWindow, TweenInfo.new(0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { Position = newPos }):Play()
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
		mainSize = UDim2.fromOffset(vp.X - 100, vp.Y - 100)
		minSize = UDim2.fromOffset(vp.X - 275, 42)
	end

	local main = hostGui.SmartWindow
	local navigation = main.Navigation
	local elements = main.Elements.Interactions
	local loadingFrame = main.LoadingFrame
	local keySystem = main.KeySystem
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
	local windowApi = {
		Bind = Enum.KeyCode.K,
		CurrentTab = nil,
		State = true,
		Size = false,
		Settings = opts,
	}

	function windowApi:Hide(bind, notif)
		savedSize = main.Size
		if notif and ctx.Notifications then
			local keyName = tostring(bind):gsub("^Enum%.KeyCode%.", "")
			ctx.Notifications.Dispatch(api, hostGui, {
				Title = "Interface Hidden",
				Content = "Reopen using the UI bind in Settings (" .. keyName .. ").",
				Icon = "visibility_off",
			})
		end
		TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { BackgroundTransparency = 1 }):Play()
		task.delay(0.28, function()
			main.Size = UDim2.new()
			if main.Parent and main.Parent:FindFirstChild("ShadowHolder") then
				main.Parent.ShadowHolder.Visible = false
			end
			main.Visible = false
			windowApi.State = false
		end)
	end

	function windowApi:Unhide()
		main.Size = savedSize
		main.Visible = true
		if main.Parent and main.Parent:FindFirstChild("ShadowHolder") then
			main.Parent.ShadowHolder.Visible = true
		end
		TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.2 }):Play()
		windowApi.State = true
	end

	function windowApi:Maximize()
		main.Controls.ToggleSize.ImageLabel.Image = "rbxassetid://10137941941"
		main.Elements.Visible = true
		navigation.Visible = true
		TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { Size = mainSize }):Play()
	end

	function windowApi:Minimize()
		main.Controls.ToggleSize.ImageLabel.Image = "rbxassetid://11036884234"
		main.Elements.Visible = false
		navigation.Visible = false
		TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { Size = minSize }):Play()
	end

	function windowApi:Destroy()
		for _, fn in ipairs(refs.Cleanups) do
			pcall(fn)
		end
		for _, conn in ipairs(refs.Connections) do
			pcall(function() conn:Disconnect() end)
		end
		if ctx.Blur and ctx.Blur.ClearAll then
			pcall(ctx.Blur.ClearAll)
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

	if main.Parent and main.Parent:FindFirstChild("ShadowHolder") then
		main.Parent.ShadowHolder.Size = main.Size
		table.insert(refs.Connections, main:GetPropertyChangedSignal("Position"):Connect(function()
			main.Parent.ShadowHolder.Position = main.Position
		end))
		table.insert(refs.Connections, main:GetPropertyChangedSignal("Size"):Connect(function()
			main.Parent.ShadowHolder.Size = main.Size
		end))
	end

	local localPlayer = Players.LocalPlayer
	if localPlayer then
		pcall(function()
			navigation.Player.icon.ImageLabel.Image = Players:GetUserThumbnailAsync(
				localPlayer.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)
		navigation.Player.Namez.Text = localPlayer.DisplayName
		navigation.Player.TextLabel.Text = localPlayer.Name
	end

	for _, ctrl in ipairs(main.Controls:GetChildren()) do
		if ctrl:IsA("GuiObject") then ctrl.Visible = false end
	end

	hostGui.Enabled = true
	local blurHandle = ctx.Blur and ctx.Blur.Attach and ctx.Blur.Attach(main) or nil
	if blurHandle then
		table.insert(refs.Cleanups, blurHandle.Destroy)
	end

	-- KeySystem opcional (mantido simples e seguro, sem game:Shutdown)
	if opts.KeySystem then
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

		repeat task.wait(0.05) until unlocked or not hostGui.Parent
		if not hostGui.Parent then return windowApi end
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

	TweenService:Create(main, TweenInfo.new(0.45, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.2,
		Size = mainSize,
	}):Play()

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
