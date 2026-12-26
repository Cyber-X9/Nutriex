-- Components/Paragraph.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function buildParagraph(sectionApi, refs, paragraphSettings)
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
	local src = template and template:FindFirstChild("Paragraph")
	if not src or not sectionApi.Container then return nil end

	local opts = kwargify({
		Title = "Paragraph",
		Text = "",
	}, paragraphSettings)

	local para = src:Clone()
	para.Title.Text = tostring(opts.Title)
	para.Text.Text = tostring(opts.Text)
	para.BackgroundTransparency = 1
	para.UIStroke.Transparency = 1
	para.Title.TextTransparency = 1
	para.Text.TextTransparency = 1
	para.Visible = true
	para.Parent = sectionApi.Container

	TweenService:Create(para, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(para.UIStroke, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { Transparency = 0.5 }):Play()
	TweenService:Create(para.Title, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()
	TweenService:Create(para.Text, TweenInfo.new(0.7, Enum.EasingStyle.Exponential), { TextTransparency = 0 }):Play()

	local api = { Settings = opts }

	function api:Update()
		para.Text.Size = UDim2.new(para.Text.Size.X.Scale, para.Text.Size.X.Offset, 0, math.huge)
		local h = para.Text.TextBounds.Y
		para.Text.Size = UDim2.new(para.Text.Size.X.Scale, para.Text.Size.X.Offset, 0, h)
		tween(para, { Size = UDim2.new(para.Size.X.Scale, para.Size.X.Offset, 0, h + 40) })
	end

	function api:Set(nextSettings)
		opts = kwargify({ Title = opts.Title, Text = opts.Text }, nextSettings)
		api.Settings = opts
		para.Title.Text = tostring(opts.Title)
		para.Text.Text = tostring(opts.Text)
		api:Update()
	end

	function api:Destroy()
		if para.Parent then para:Destroy() end
	end

	api:Update()
	return api
end

ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateParagraph = buildParagraph
return buildParagraph
