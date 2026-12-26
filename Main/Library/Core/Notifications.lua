-- Core/Notifications.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function notify(self, hostGui, data)
	local Services = ctx.Services or {}
	local TweenService = Services.TweenService or game:GetService("TweenService")
	local Helpers = ctx.Helpers or {}
	local Blur = ctx.Blur

	local Notifications = hostGui and hostGui:FindFirstChild("Notifications")
	local Template = Notifications and Notifications:FindFirstChild("Template")
	if not Notifications or not Template then
		return
	end

	local kwargify = Helpers.Kwargify or function(defaults, passed)
		passed = type(passed) == "table" and passed or {}
		for k, v in pairs(defaults) do
			if passed[k] == nil then
				passed[k] = v
			end
		end
		return passed
	end

	local opts = kwargify({
		Title = "Missing Title",
		Content = "Missing or Unknown Content",
		Icon = "view_in_ar",
		ImageSource = "Material",
		Duration = nil,
	}, data)

	task.spawn(function()
		local item = Template:Clone()
		item.Name = tostring(opts.Title)
		item.Visible = false
		item.LayoutOrder = #Notifications:GetChildren() + 1

		local blurHandle = Blur and Blur.Attach and Blur.Attach(item) or nil

		local iconAsset = Helpers.GetIcon and Helpers.GetIcon(opts.Icon, opts.ImageSource, ctx.IsStudio) or nil
		if item:FindFirstChild("Title") then
			item.Title.Text = tostring(opts.Title)
			item.Title.TextTransparency = 1
		end
		if item:FindFirstChild("Description") then
			item.Description.Text = tostring(opts.Content)
			item.Description.TextTransparency = 1
		end
		if item:FindFirstChild("Icon") and iconAsset then
			if type(iconAsset) == "table" then
				item.Icon.Image = "rbxassetid://" .. tostring(iconAsset.id)
				item.Icon.ImageRectSize = iconAsset.imageRectSize
				item.Icon.ImageRectOffset = iconAsset.imageRectOffset
			else
				item.Icon.Image = iconAsset
			end
			item.Icon.ImageTransparency = 1
			item.Icon.BackgroundTransparency = 1
			item.Icon.Size = UDim2.fromOffset(28, 28)
			item.Icon.Position = UDim2.new(0, 16, 0.5, -1)
		end

		item.BackgroundTransparency = 1
		if item:FindFirstChild("UIStroke") then item.UIStroke.Transparency = 1 end
		if item:FindFirstChild("Shadow") then item.Shadow.ImageTransparency = 1 end
		item.Parent = Notifications

		task.wait()
		local layout = Notifications:FindFirstChildOfClass("UIListLayout")
		local pad = layout and layout.Padding.Offset or 0

		local boundsY = 55
		if item:FindFirstChild("Description") then
			item.Description.Size = UDim2.new(1, -65, 0, math.huge)
			boundsY = item.Description.TextBounds.Y + 55
			item.Description.Size = UDim2.new(1, -65, 0, math.max(boundsY - 35, 16))
		end

		item.Size = UDim2.new(1, 0, 0, -pad)
		item.Visible = true

		TweenService:Create(item, TweenInfo.new(0.6, Enum.EasingStyle.Exponential), {
			Size = UDim2.new(1, 0, 0, boundsY),
		}):Play()

		task.wait(0.15)
		TweenService:Create(item, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { BackgroundTransparency = 0.45 }):Play()
		if item:FindFirstChild("Title") then
			TweenService:Create(item.Title, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
		end
		task.wait(0.05)
		if item:FindFirstChild("Icon") then
			TweenService:Create(item.Icon, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { ImageTransparency = 0 }):Play()
		end
		task.wait(0.05)
		if item:FindFirstChild("Description") then
			TweenService:Create(item.Description, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 0.35 }):Play()
		end
		if item:FindFirstChild("UIStroke") then
			TweenService:Create(item.UIStroke, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { Transparency = 0.95 }):Play()
		end
		if item:FindFirstChild("Shadow") then
			TweenService:Create(item.Shadow, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { ImageTransparency = 0.82 }):Play()
		end

		local textLen = item:FindFirstChild("Description") and #item.Description.Text or 20
		local waitDuration = opts.Duration or math.clamp((textLen * 0.1) + 2.5, 3, 10)
		task.wait(waitDuration)

		if item:FindFirstChild("Icon") then item.Icon.Visible = false end
		TweenService:Create(item, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { BackgroundTransparency = 1 }):Play()
		if item:FindFirstChild("UIStroke") then
			TweenService:Create(item.UIStroke, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { Transparency = 1 }):Play()
		end
		if item:FindFirstChild("Shadow") then
			TweenService:Create(item.Shadow, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { ImageTransparency = 1 }):Play()
		end
		if item:FindFirstChild("Title") then
			TweenService:Create(item.Title, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 1 }):Play()
		end
		if item:FindFirstChild("Description") then
			TweenService:Create(item.Description, TweenInfo.new(0.3, Enum.EasingStyle.Exponential), { TextTransparency = 1 }):Play()
		end
		TweenService:Create(item, TweenInfo.new(1, Enum.EasingStyle.Exponential), { Size = UDim2.new(1, -90, 0, 0) }):Play()

		task.wait(1)
		if blurHandle and blurHandle.Destroy then
			blurHandle.Destroy()
		end
		if item.Parent then
			item:Destroy()
		end
	end)
end

ctx.Notifications = { Dispatch = notify }
return ctx.Notifications
