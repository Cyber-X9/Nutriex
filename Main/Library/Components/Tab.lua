-- Components/Tab.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function applyIcon(imageLabel, iconData)
	if not imageLabel or not iconData then
		return
	end
	if type(iconData) == "table" and iconData.id then
		imageLabel.Image = "rbxassetid://" .. tostring(iconData.id)
		if iconData.imageRectSize then
			imageLabel.ImageRectSize = iconData.imageRectSize
		end
		if iconData.imageRectOffset then
			imageLabel.ImageRectOffset = iconData.imageRectOffset
		end
	else
		imageLabel.ImageRectSize = Vector2.zero
		imageLabel.ImageRectOffset = Vector2.zero
		imageLabel.Image = tostring(iconData)
	end
end

local function attachTabBuilder(windowApi, refs)
	local Helpers = ctx.Helpers or {}
	local kwargify = Helpers.Kwargify or function(defaults, passed)
		passed = type(passed) == "table" and passed or {}
		for k, v in pairs(defaults) do
			if passed[k] == nil then
				passed[k] = v
			end
		end
		return passed
	end

	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = game:GetService("TweenService"):Create(obj, info or TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), goal)
		if cb then
			tw.Completed:Once(cb)
		end
		tw:Play()
		return tw
	end

	local Navigation = refs.Navigation
	local Elements = refs.Elements
	local tabsFolder = Navigation and Navigation:FindFirstChild("Tabs")
	local inactiveTemplate = tabsFolder and tabsFolder:FindFirstChild("InActive Template")
	local pageTemplate = Elements and Elements:FindFirstChild("Template")
	local pageLayout = Elements and Elements:FindFirstChildOfClass("UIPageLayout")

	local firstTab = true
	local activeToken = 0

	function windowApi:CreateTab(tabSettings)
		if not tabsFolder or not inactiveTemplate or not pageTemplate then
			return nil
		end

		local opts = kwargify({
			Name = "Tab",
			ShowTitle = true,
			Icon = "view_in_ar",
			ImageSource = "Material",
		}, tabSettings)

		local tabButton = inactiveTemplate:Clone()
		tabButton.Name = tostring(opts.Name)
		if tabButton:FindFirstChild("TextLabel") then
			tabButton.TextLabel.Text = tostring(opts.Name)
		end

		local resolvedIcon = Helpers.GetIcon
			and Helpers.GetIcon(opts.Icon, opts.ImageSource, ctx.IsStudio)
			or (ctx.Icons and ctx.Icons.Get and ctx.Icons.Get(opts.Icon))
		applyIcon(tabButton:FindFirstChild("ImageLabel"), resolvedIcon)

		tabButton.Visible = true
		tabButton.Parent = tabsFolder

		local tabPage = pageTemplate:Clone()
		tabPage.Name = tostring(opts.Name)
		if tabPage:FindFirstChild("Title") then
			tabPage.Title.Visible = opts.ShowTitle == true
			tabPage.Title.Text = tostring(opts.Name)
		end
		if opts.ShowTitle == false and tabPage:FindFirstChild("UIPadding") then
			tabPage.UIPadding.PaddingTop = UDim.new(0, 10)
		end

		tabPage.LayoutOrder = math.max(#Elements:GetChildren() - 3, 1)

		for _, child in ipairs(tabPage:GetChildren()) do
			if (child:IsA("Frame") or child:IsA("TextLabel")) and child.Name ~= "Title" then
				child:Destroy()
			end
		end
		tabPage.Visible = true
		tabPage.Parent = Elements

		local tabApi = {
			Name = tostring(opts.Name),
			Button = tabButton,
			Page = tabPage,
		}
    function tabApi:CreateDivider(height)
	      if ctx.CreateDivider then
		    return ctx.CreateDivider(tabPage, refs, height)
	          end
	      return nil
       end
		function tabApi:Activate()
			activeToken += 1
			local token = activeToken

			local img = tabButton:FindFirstChild("ImageLabel")
			if img then
				tween(img, { ImageColor3 = Color3.fromRGB(255, 255, 255) })
			end
			tween(tabButton, { BackgroundTransparency = 0 })
			if tabButton:FindFirstChild("UIStroke") then
				tween(tabButton.UIStroke, { Transparency = 0.41 })
			end

			if pageLayout then
				pageLayout:JumpTo(tabPage)
			end

			task.delay(0.05, function()
				if token ~= activeToken or not tabsFolder.Parent then
					return
				end
				for _, otherBtn in ipairs(tabsFolder:GetChildren()) do
					if otherBtn:IsA("Frame") and otherBtn.Name ~= "InActive Template" and otherBtn ~= tabButton then
						local otherImg = otherBtn:FindFirstChild("ImageLabel")
						if otherImg then
							tween(otherImg, { ImageColor3 = Color3.fromRGB(221, 221, 221) })
						end
						tween(otherBtn, { BackgroundTransparency = 1 })
						if otherBtn:FindFirstChild("UIStroke") then
							tween(otherBtn.UIStroke, { Transparency = 1 })
						end
					end
				end
			end)

			windowApi.CurrentTab = tabApi.Name
		end

		if refs.Connections and tabButton:FindFirstChild("Interact") then
			table.insert(refs.Connections, tabButton.Interact.MouseButton1Click:Connect(function()
				tabApi:Activate()
			end))
		end
 if ctx.SectionBuilder then
	    ctx.SectionBuilder(tabApi, refs)
	end
		if firstTab then
			firstTab = false
			tabApi:Activate()
		end

		return tabApi
	end
end

ctx.TabBuilder = attachTabBuilder
return attachTabBuilder
