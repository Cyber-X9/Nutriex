-- Core/ThemePresets.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Presets = {
	["Nightlight (Classic)"] = {
		Color3.fromRGB(147, 255, 239),
		Color3.fromRGB(201, 211, 233),
		Color3.fromRGB(255, 167, 227),
	},
	["Nightlight (Neo)"] = {
		Color3.fromRGB(117, 164, 206),
		Color3.fromRGB(123, 201, 201),
		Color3.fromRGB(224, 138, 175),
	},
	Starlight = {
		Color3.fromRGB(147, 255, 239),
		Color3.fromRGB(181, 206, 241),
		Color3.fromRGB(214, 158, 243),
	},
	Solar = {
		Color3.fromRGB(242, 157, 76),
		Color3.fromRGB(240, 179, 81),
		Color3.fromRGB(238, 201, 86),
	},
	Sparkle = {
		Color3.fromRGB(199, 130, 242),
		Color3.fromRGB(221, 130, 238),
		Color3.fromRGB(243, 129, 233),
	},
	Lime = {
		Color3.fromRGB(170, 255, 127),
		Color3.fromRGB(163, 220, 138),
		Color3.fromRGB(155, 185, 149),
	},
	Vine = {
		Color3.fromRGB(0, 191, 143),
		Color3.fromRGB(0, 126, 94),
		Color3.fromRGB(0, 61, 46),
	},
	Cherry = {
		Color3.fromRGB(148, 54, 54),
		Color3.fromRGB(168, 67, 70),
		Color3.fromRGB(188, 80, 86),
	},
	Daylight = {
		Color3.fromRGB(51, 156, 255),
		Color3.fromRGB(89, 171, 237),
		Color3.fromRGB(127, 186, 218),
	},
	Blossom = {
		Color3.fromRGB(255, 165, 243),
		Color3.fromRGB(213, 129, 231),
		Color3.fromRGB(170, 92, 218),
	},
}

local Module = {
	Presets = Presets,
}

function Module.PackColor(color: Color3)
	return { R = color.R * 255, G = color.G * 255, B = color.B * 255 }
end

function Module.UnpackColor(data)
	if typeof(data) == "Color3" then
		return data
	end
	return Color3.fromRGB(data.R or 0, data.G or 0, data.B or 0)
end

function Module.ToSequence(nameOrColors)
	local colors = type(nameOrColors) == "string" and Presets[nameOrColors] or nameOrColors
	if type(colors) ~= "table" or #colors == 0 then
		return ctx.Config and ctx.Config.ThemeGradient
	end

	local keypoints = table.create(#colors)
	local denom = math.max(#colors - 1, 1)
	for i, c in ipairs(colors) do
		keypoints[i] = ColorSequenceKeypoint.new((i - 1) / denom, Module.UnpackColor(c))
	end
	return ColorSequence.new(keypoints)
end

ctx.ThemePresets = Module
return Module
