-- Components/Label.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildLabel(sectionApi, refs, labelSettings)
	local Services = ctx.Services or {}
	local TweenService = Services.TweenService or game:GetService("TweenService")
	local Helpers = ctx.Helpers or {}
	local kwargify = Helpers.Kwargify or function(d, p) return p or d end

	local template = refs.Elements and refs.Elements:FindFirstChild("Template")
	if not template or not sectionApi.Container then return nil end

	local opts = kwargify({ Text = "Label", Style = 1 }, labelSettings)
	local srcName = (opts.Style == 2 and "Info") or (opts.Style == 3 and "Warn") or "Label"
	local src = template:FindFirstChild(srcName)
	if not src then return nil end

	local label = src:Clone()
	label.BackgroundTransparency = 1
	if label:FindFirstChild("UIStroke") then label.UIStroke.Transparency = 1 end
	if label:FindFirstChild("Text") then
		label.Text.Text = tostring(opts.Text)
		label.Text.TextTransparency = 1
	end
	label.Visible = true
	label.Parent = sectionApi.Container

	TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), {
		BackgroundTransparency = (opts.Style ~= 1) and 0.8 or 1,
	}):Play()
	if label:FindFirstChild("UIStroke") then
		TweenService:Create(label.UIStroke, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { Transparency = 0.5 }):Play()
	end
	if label:FindFirstChild("Text") then
		TweenService:Create(label.Text, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	end

	local api = { Settings = opts }
	function api:Set(newText)
		opts.Text = tostring(newText)
		api.Settings = opts
		if label:FindFirstChild("Text") then label.Text.Text = opts.Text end
	end
	function api:Destroy()
		if label.Parent then label:Destroy() end
	end
	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateLabel = buildLabel
return buildLabel
