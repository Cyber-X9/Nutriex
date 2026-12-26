-- Components/Input.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildInput(sectionApi, refs, inputSettings, flag)
	local Services = ctx.Services or {}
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
		Name = "Dynamic Input",
		Description = nil,
		CurrentValue = "",
		PlaceholderText = "Input Placeholder",
		RemoveTextAfterFocusLost = false,
		Numeric = false,
		Enter = false,
		MaxCharacters = nil,
		Callback = function(_) end,
	}, inputSettings)

	local hasDesc = type(opts.Description) == "string" and opts.Description ~= ""
	local src = hasDesc and template:FindFirstChild("InputDesc") or template:FindFirstChild("Input")
	if not src then return nil end

	local inputObj = src:Clone()
	inputObj.Name = tostring(opts.Name)
	inputObj.Title.Text = tostring(opts.Name)
	if hasDesc and inputObj:FindFirstChild("Desc") then inputObj.Desc.Text = opts.Description end
	inputObj.InputFrame.InputBox.PlaceholderText = tostring(opts.PlaceholderText)
	inputObj.InputFrame.InputBox.Text = tostring(opts.CurrentValue)
	inputObj.Visible = true
	inputObj.Parent = sectionApi.Container

	local box = inputObj.InputFrame.InputBox
	local conns = {}
	local api = { IgnoreConfig = false, Class = "Input", Settings = opts, CurrentValue = opts.CurrentValue }

	table.insert(conns, box.FocusLost:Connect(function(enterPressed)
		if opts.Enter and enterPressed then
			api.CurrentValue = box.Text
			pcall(opts.Callback, box.Text)
		end
		if opts.RemoveTextAfterFocusLost then
			box.Text = ""
		end
	end))

	table.insert(conns, box:GetPropertyChangedSignal("Text"):Connect(function()
		local text = box.Text
		if opts.Numeric and text ~= "" and not tonumber(text) and text ~= "." then
			text = text:match("[0-9.]*") or ""
			box.Text = text
		end
		if tonumber(opts.MaxCharacters) and #text > tonumber(opts.MaxCharacters) then
			text = text:sub(1, tonumber(opts.MaxCharacters))
			box.Text = text
		end
		TweenService:Create(inputObj.InputFrame, TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, math.max(box.TextBounds.X + 52, 90), 0, 30),
		}):Play()
		if not opts.Enter then
			api.CurrentValue = text
			pcall(opts.Callback, text)
		end
	end))

	table.insert(conns, inputObj.MouseEnter:Connect(function()
		tween(inputObj.UIStroke, { Color = Color3.fromRGB(87, 84, 104) })
	end))
	table.insert(conns, inputObj.MouseLeave:Connect(function()
		tween(inputObj.UIStroke, { Color = Color3.fromRGB(64, 61, 76) })
	end))

	function api:Set(nextSettings)
		opts = kwargify(opts, nextSettings)
		api.Settings = opts
		api.CurrentValue = opts.CurrentValue
		inputObj.Name = tostring(opts.Name)
		inputObj.Title.Text = tostring(opts.Name)
		if inputObj:FindFirstChild("Desc") and type(opts.Description) == "string" then
			inputObj.Desc.Text = opts.Description
		end
		box.Text = tostring(opts.CurrentValue)
	end

	function api:Destroy()
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		if inputObj.Parent then inputObj:Destroy() end
	end

	if flag then
		ctx.Options = ctx.Options or {}
		ctx.Options[flag] = api
	end

	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateInput = buildInput
return buildInput
