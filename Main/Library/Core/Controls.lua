-- Core/Controls.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function attachControls(api, windowApi, refs)
	local UserInputService = (ctx.Services and ctx.Services.UserInputService) or game:GetService("UserInputService")
	local Helpers = ctx.Helpers or {}
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = game:GetService("TweenService"):Create(
			obj,
			info or TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			goal
		)
		if cb then tw.Completed:Once(cb) end
		tw:Play()
		return tw
	end

	local hostGui = refs.HostGui
	local main = refs.Main
	local navigation = refs.Navigation
	local elementsParent = main:FindFirstChild("Elements")
	local controls = main:FindFirstChild("Controls")
	local dragBar = hostGui and hostGui:FindFirstChild("Drag")
	local mobileSupport = hostGui and hostGui:FindFirstChild("MobileSupport")
	local conns = refs.Connections or {}

	if controls then
		for _, btn in ipairs(controls:GetChildren()) do
			if btn:IsA("Frame") and btn.Name ~= "Theme" then
				btn.Visible = true
				tween(btn, { BackgroundTransparency = 0.25 })
				if btn:FindFirstChild("UIStroke") then tween(btn.UIStroke, { Transparency = 0.5 }) end
				if btn:FindFirstChild("ImageLabel") then tween(btn.ImageLabel, { ImageTransparency = 0.25 }) end
			end
		end

		local closeBtn = controls:FindFirstChild("Close")
		if closeBtn and closeBtn:FindFirstChild("ImageLabel") then
			table.insert(conns, closeBtn.ImageLabel.MouseButton1Click:Connect(function()
				windowApi:Hide(windowApi.Bind, true)
				if dragBar then dragBar.Visible = false end
				if mobileSupport and not UserInputService.KeyboardEnabled then
					mobileSupport.Visible = true
				end
			end))
			table.insert(conns, closeBtn.MouseEnter:Connect(function()
				tween(closeBtn.ImageLabel, { ImageColor3 = Color3.new(1, 1, 1) })
			end))
			table.insert(conns, closeBtn.MouseLeave:Connect(function()
				tween(closeBtn.ImageLabel, { ImageColor3 = Color3.fromRGB(195, 195, 195) })
			end))
		end

		local toggleSize = controls:FindFirstChild("ToggleSize")
		if toggleSize and toggleSize:FindFirstChild("ImageLabel") then
			table.insert(conns, toggleSize.ImageLabel.MouseButton1Click:Connect(function()
				windowApi.Size = not windowApi.Size
				if windowApi.Size then
					windowApi:Minimize()
					if dragBar then dragBar.Visible = false end
				else
					windowApi:Maximize()
					if dragBar then dragBar.Visible = true end
				end
			end))
		end

		local themeBtn = controls:FindFirstChild("Theme")
		if themeBtn and themeBtn:FindFirstChild("ImageLabel") then
			table.insert(conns, themeBtn.ImageLabel.MouseButton1Click:Connect(function()
				if windowApi.SettingsTab and windowApi.SettingsTab.Activate then
					windowApi.SettingsTab:Activate()
				end
			end))
		end
	end

	local logo = main:FindFirstChild("Logo")
	if logo and elementsParent and navigation then
		table.insert(conns, logo.MouseButton1Click:Connect(function()
			local collapsed = navigation.Size.X.Offset <= 60
			local targetW = collapsed and 205 or 55
			tween(elementsParent, { Size = UDim2.new(1, -targetW, elementsParent.Size.Y.Scale, elementsParent.Size.Y.Offset) })
			tween(navigation, { Size = UDim2.new(navigation.Size.X.Scale, targetW, navigation.Size.Y.Scale, navigation.Size.Y.Offset) })
		end))
	end

	table.insert(conns, UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe or windowApi.State then return end
		if input.KeyCode == windowApi.Bind then
			windowApi:Unhide()
			if mobileSupport then mobileSupport.Visible = false end
			if dragBar then dragBar.Visible = true end
		end
	end))

	if mobileSupport and mobileSupport:FindFirstChild("Interact") then
		table.insert(conns, mobileSupport.Interact.MouseButton1Click:Connect(function()
			windowApi:Unhide()
			if dragBar then dragBar.Visible = true end
			mobileSupport.Visible = false
		end))
	end

	api.Destroy = function()
		windowApi:Destroy()
	end
end

ctx.ControlsBuilder = attachControls
return attachControls
