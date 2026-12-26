-- Core/Config.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Config = {
	Release = "Nutriex Library V3",
	Folder = "Nutriex",
	Options = {},
	Pro = {
		AudioPlayer = false,
		AudioVolume = 0.5,
		AudioLoop = false,
	},
	ThemeGradient = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, Color3.fromRGB(117, 164, 206)),
		ColorSequenceKeypoint.new(0.50, Color3.fromRGB(123, 201, 201)),
		ColorSequenceKeypoint.new(1.00, Color3.fromRGB(224, 138, 175)),
	}),
}

ctx.Config = Config
ctx.State = Config
return Config
