-- Components/Dropdown.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildDropdown(sectionApi, refs, dropdownSettings, flag)
	local Services = ctx.Services or {}
	local Players = Services.Players or game:GetService("Players")
	local TweenService = Services.TweenService or game:GetService("TweenService")
	local Helpers = ctx.Helpers or {}
	local kwargify = Helpers.Kwargify or function(d, p) return p or d end
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = TweenService:Create(obj, info or TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), goal)
		if cb then tw.Completed:Once(cb) end
		tw:Play()
		return tw
	end

	local template = refs.Elements and refs.Elements:FindFirstChild("Template")
	if not template or not sectionApi.Container then return nil end

	local opts = kwargify({
		Name = "Dropdown",
		Description = nil,
		Options = { "Option 1", "Option 2" },
		CurrentOption = { "Option 1" },
		MultipleOptions = false,
		SpecialType = nil,
		Callback = function(_) end,
	}, dropdownSettings)

	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local src = hasDesc and template:FindFirstChild("DropdownDesc") or template:FindFirstChild("Dropdown")
	if not src then return nil end

	local closedH = hasDesc and 48 or 38
	local openedH = hasDesc and 170 or 160
	local opened = false

	local dd = src:Clone()
	dd.Name = tostring(opts.Name)
	dd.Title.Text = tostring(opts.Name)
	if hasDesc and dd:FindFirstChild("Desc") then dd.Desc.Text = opts.Description end
	dd.Visible = true
	dd.Parent = sectionApi.Container

	local conns = {}
	local optionConns = {}
	local api = { IgnoreConfig = false, Class = "Dropdown", Settings = opts, CurrentOption = opts.CurrentOption }

	local function disconnectOptions()
		for _, c in ipairs(optionConns) do pcall(function() c:Disconnect() end) end
		table.clear(optionConns)
	end

	local function toggleOpen()
		opened = not opened
		if dd:FindFirstChild("icon") then
			tween(dd.icon, { Rotation = opened and 180 or 0 })
		end
		tween(dd, { Size = UDim2.new(1, -25, 0, opened and openedH or closedH) })
	end

	local function syncPlaceholder()
		if opts.MultipleOptions then
			local list = type(opts.CurrentOption) == "table" and opts.CurrentOption or {}
			if #list == 0 then
				dd.Selected.PlaceholderText = "None"
			elseif #list == 1 then
				dd.Selected.PlaceholderText = tostring(list[1])
			else
				dd.Selected.PlaceholderText = Helpers.UnpackText and Helpers.UnpackText(list) or table.concat(list, ", ")
			end
		else
			local first = type(opts.CurrentOption) == "table" and opts.CurrentOption[1] or opts.CurrentOption
			dd.Selected.PlaceholderText = tostring(first or "None")
		end
		dd.Selected.Text = ""
	end

	local function refreshOptions()
		disconnectOptions()
		for _, child in ipairs(dd.List:GetChildren()) do
			if child:IsA("TextLabel") and child.Name ~= "Template" then
				child:Destroy()
			end
		end

		if opts.SpecialType == "Player" then
			local names = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				table.insert(names, plr.Name)
			end
			opts.Options = names
		end

		local selectedSet = {}
		if type(opts.CurrentOption) == "table" then
			for _, v in ipairs(opts.CurrentOption) do selectedSet[tostring(v)] = true end
		elseif opts.CurrentOption ~= nil then
			selectedSet[tostring(opts.CurrentOption)] = true
		end

		for _, rawOpt in ipairs(opts.Options or {}) do
			local labelText = tostring(rawOpt)
			local item = dd.List.Template:Clone()
			item.Name = labelText
			item.Text = labelText
			item.Visible = true
			item.Parent = dd.List

			local isSelected = selectedSet[labelText] == true
			item.BackgroundTransparency = isSelected and 0.95 or 0.98
			item.TextColor3 = isSelected and Color3.fromRGB(240, 240, 240) or Color3.fromRGB(200, 200, 200)

			table.insert(optionConns, item.Interact.MouseButton1Click:Connect(function()
				if opts.MultipleOptions then
					local list = type(opts.CurrentOption) == "table" and opts.CurrentOption or {}
					local idx = table.find(list, labelText)
					if idx then
						table.remove(list, idx)
						item.BackgroundTransparency = 0.98
						item.TextColor3 = Color3.fromRGB(200, 200, 200)
					else
						table.insert(list, labelText)
						item.BackgroundTransparency = 0.95
						item.TextColor3 = Color3.fromRGB(240, 240, 240)
					end
					opts.CurrentOption = list
					api.CurrentOption = list
					syncPlaceholder()
					pcall(opts.Callback, list)
				else
					opts.CurrentOption = { labelText }
					api.CurrentOption = labelText
					syncPlaceholder()
					toggleOpen()
					pcall(opts.Callback, labelText)
				end
			end))
		end
	end

	table.insert(conns, dd.Interact.MouseButton1Click:Connect(toggleOpen))
	table.insert(conns, dd.Selected:GetPropertyChangedSignal("Text"):Connect(function()
		local q = dd.Selected.Text:lower()
		for _, item in ipairs(dd.List:GetChildren()) do
			if item:IsA("TextLabel") and item.Name ~= "Template" then
				item.Visible = q == "" or string.find(item.Name:lower(), q, 1, true) ~= nil
			end
		end
	end))

	if opts.SpecialType == "Player" then
		table.insert(conns, Players.PlayerAdded:Connect(refreshOptions))
		table.insert(conns, Players.PlayerRemoving:Connect(refreshOptions))
	end

	refreshOptions()
	syncPlaceholder()

	function api:Set(nextSettings)
		opts = kwargify(opts, nextSettings)
		api.Settings = opts
		api.CurrentOption = opts.CurrentOption
		dd.Name = tostring(opts.Name)
		dd.Title.Text = tostring(opts.Name)
		refreshOptions()
		syncPlaceholder()
	end

	function api:Destroy()
		disconnectOptions()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if dd.Parent then dd:Destroy() end
	end

	if flag then
		ctx.Options = ctx.Options or {}
		ctx.Options[flag] = api
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateDropdown = buildDropdown
return buildDropdown
