-- Core/Services.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = setmetatable({}, {
	__index = function(self, serviceName)
		local ok, service = pcall(game.GetService, game, serviceName)
		if ok and service then
			rawset(self, serviceName, service)
			return service
		end
		return nil
	end
})

local Players = Services.Players
local LocalPlayer = Players and Players.LocalPlayer or nil

local Mouse = nil
if LocalPlayer then
	pcall(function()
		Mouse = LocalPlayer:GetMouse()
	end)
end

local CoreGui = Services.CoreGui
if typeof(gethui) == "function" then
	local ok, hui = pcall(gethui)
	if ok and typeof(hui) == "Instance" then
		CoreGui = hui
	end
end

local Module = {
	Services = Services,
	MarketplaceService = Services.MarketplaceService,
	UserInputService = Services.UserInputService,
	GuiService = Services.GuiService,
	TextService = Services.TextService,
	TweenService = Services.TweenService,
	HttpService = Services.HttpService,
	RunService = Services.RunService,
	Localization = Services.LocalizationService,
	Players = Players,
	LocalPlayer = LocalPlayer,
	Mouse = Mouse,
	CoreGui = CoreGui,
}

ctx.Services = Module
return Module
