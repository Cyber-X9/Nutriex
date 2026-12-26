-- Components/Section.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local function attachSectionBuilder(tabApi, refs)
	local Helpers = ctx.Helpers or {}
	local tween = Helpers.Tween or function(obj, goal, cb, info)
		local tw = game:GetService("TweenService"):Create(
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

	local Elements = refs.Elements
	local template = Elements and Elements:FindFirstChild("Template")
	local sectionTemplate = template and template:FindFirstChild("Section")
	local dividerTemplate = template and template:FindFirstChild("Divider")

	function tabApi:CreateSection(name)
		local sectionName = (type(name) == "string" and name ~= "") and name or "Section"
		if not sectionTemplate or not tabApi.Page then
			return nil
		end

		local sectionLabel = sectionTemplate:Clone()
		sectionLabel.Name = sectionName
		sectionLabel.Text = sectionName
		sectionLabel.TextTransparency = 1
		sectionLabel.Visible = true
		sectionLabel.Parent = tabApi.Page

		local container = sectionLabel:FindFirstChild("Frame") or sectionLabel
		tween(sectionLabel, { TextTransparency = 0 })

		local sectionApi = {
			Name = sectionName,
			Instance = sectionLabel,
			Container = container,
		}

		function sectionApi:Set(newTitle)
			sectionName = tostring(newTitle or "Section")
			sectionLabel.Text = sectionName
			sectionApi.Name = sectionName
		end

		function sectionApi:Destroy()
			if sectionLabel and sectionLabel.Parent then
				sectionLabel:Destroy()
			end
		end

		function sectionApi:CreateDivider()
			if not dividerTemplate then
				return nil
			end

			local divider = dividerTemplate:Clone()
			divider.Size = UDim2.new(1, 0, 0, 18)
			divider.Parent = container

			local line = divider:FindFirstChild("Line")
			if line then
				line.BackgroundTransparency = 1
				tween(line, { BackgroundTransparency = 0 })
			end

			return divider
		end

		-- Gancho opcional para futuros builders de componentes (Button, Toggle, AudioPlayer, etc.)
		if ctx.ComponentBuilders then
			for methodName, builderFn in pairs(ctx.ComponentBuilders) do
				if type(builderFn) == "function" then
					sectionApi[methodName] = function(...)
						return builderFn(sectionApi, refs, ...)
					end
				end
			end
		end

		return sectionApi
	end
end

ctx.SectionBuilder = attachSectionBuilder
return attachSectionBuilder
