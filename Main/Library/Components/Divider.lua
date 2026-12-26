-- Components/Divider.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function createDivider(parentContainer, refs, height)
	local Services = ctx.Services or {}
	local TweenService = Services.TweenService or game:GetService("TweenService")
	local Helpers = ctx.Helpers or {}
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = TweenService:Create(
			obj,
			info or TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			goal
		)
		if cb then
			tw.Completed:Once(cb)
		end
		tw:Play()
		return tw
	end

	local template = refs.Elements and refs.Elements:FindFirstChild("Template")
	local dividerTemplate = template and template:FindFirstChild("Divider")
	if not dividerTemplate or not parentContainer then
		return nil
	end

	local divider = dividerTemplate:Clone()
	divider.Size = UDim2.new(1, 0, 0, height or 18)
	divider.Visible = true
	divider.Parent = parentContainer

	local line = divider:FindFirstChild("Line")
	if line then
		line.BackgroundTransparency = 1
		tween(line, { BackgroundTransparency = 0 })
	end

	local api = {
		Instance = divider,
	}

	function api:Destroy()
		if divider and divider.Parent then
			divider:Destroy()
		end
	end

	return api
end


ctx.ComponentBuilders = ctx.ComponentBuilders or {}
ctx.ComponentBuilders.CreateDivider = function(sectionApi, refs, height)
	return createDivider(sectionApi.Container, refs, height)
end


ctx.CreateDivider = createDivider
return createDivider
