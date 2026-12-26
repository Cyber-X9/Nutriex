-- init.lua
-- Nutriex Library V3 — Modular Entrypoint

local Services = {
	Players = game:GetService("Players"),
	TweenService = game:GetService("TweenService"),
	UserInputService = game:GetService("UserInputService"),
	RunService = game:GetService("RunService"),
	HttpService = game:GetService("HttpService"),
	Lighting = game:GetService("Lighting"),
	Localization = game:GetService("LocalizationService"),
	CoreGui = game:GetService("CoreGui"),
}

local RunService = Services.RunService
local CoreGui = Services.CoreGui
local IsStudio = RunService:IsStudio()

local RepoBase = "https://raw.githubusercontent.com/Cyber-X9/Nutriex/refs/heads/main/Main/Library/"
local UIAssetId = 86467455075715

local ctx = {
	IsStudio = IsStudio,
	Services = Services,
	Options = {},
	ComponentBuilders = {},
	Config = {
		Release = "Nutriex V3",
		ThemeGradient = nil,
	},
}

local function resolveGuiParent()
	if type(gethui) == "function" then
		local ok, gui = pcall(gethui)
		if ok and typeof(gui) == "Instance" then
			return gui
		end
	end
	if syn and type(syn.protect_gui) == "function" then
		return CoreGui
	end
	if not IsStudio then
		local robloxGui = CoreGui:FindFirstChild("RobloxGui")
		if robloxGui then
			return robloxGui
		end
	end
	return CoreGui
end

local function loadModule(relativePath)
	if IsStudio and script and script:FindFirstChild("Modules") then
		local parts = string.split(relativePath:gsub("%.lua$", ""), "/")
		local current = script.Modules
		for _, part in ipairs(parts) do
			current = current and current:FindFirstChild(part)
		end
		if current and current:IsA("ModuleScript") then
			local ok, mod = pcall(require, current)
			if ok and type(mod) == "function" then
				return mod(ctx)
			end
			if ok then
				return mod
			end
		end
	end

	local url = RepoBase .. relativePath
	local okFetch, source = pcall(function()
		return game:HttpGet(url)
	end)
	if not okFetch or type(source) ~= "string" then
		warn("[Nutriex V3] Failed to fetch module: " .. relativePath)
		return nil
	end

	local fn, compileErr = loadstring(source, "@" .. relativePath)
	if not fn then
		warn("[Nutriex V3] Failed to compile " .. relativePath .. ": " .. tostring(compileErr))
		return nil
	end

	local okExec, result = pcall(fn, ctx)
	if not okExec then
		warn("[Nutriex V3] Failed to execute " .. relativePath .. ": " .. tostring(result))
		return nil
	end

	return result
end

-- Ordered module bootstrap
local LoadOrder = {
	"Core/ThemePresets.lua",
	"Utils/Helpers.lua",
	"Effects/Blur.lua",
	"Core/Notifications.lua",
	"Components/HomeTab.lua",
	"Components/Tab.lua",
	"Components/Section.lua",
	"Components/Divider.lua",
	"Components/Button.lua",
	"Components/Label.lua",
	"Components/Paragraph.lua",
	"Components/Slider.lua",
	"Components/Toggle.lua",
	"Components/Bind.lua",
	"Components/Input.lua",
	"Components/Dropdown.lua",
	"Components/ColorPicker.lua",
	"Core/Window.lua",
	"Core/ConfigManager.lua",
	"Core/ThemeSection.lua",
	"Core/Controls.lua",
}

for _, path in ipairs(LoadOrder) do
	loadModule(path)
end

-- Optional Nutriex Pro extension (safe no-op if absent)
pcall(function()
	loadModule("Extensions/AudioPlayer.lua")
end)

local function acquireHostGui()
	local gui
	if IsStudio and script and script:FindFirstChild("Luna UI") then
		gui = script["Luna UI"]:Clone()
	else
		local ok, objects = pcall(function()
			return game:GetObjects("rbxassetid://" .. tostring(UIAssetId))
		end)
		gui = (ok and type(objects) == "table") and objects[1] or nil
	end

	if not gui then
		error("[Nutriex V3] Unable to load UI asset " .. tostring(UIAssetId))
	end

	local parent = resolveGuiParent()
	if syn and type(syn.protect_gui) == "function" and parent == CoreGui then
		pcall(syn.protect_gui, gui)
	end

	-- Deduplicate existing instances
	for _, existing in ipairs(parent:GetChildren()) do
		if existing.Name == gui.Name and existing ~= gui then
			existing.Name = "Nutriex-Old"
			if existing:IsA("ScreenGui") then
				existing.Enabled = false
			end
			pcall(function()
				existing:Destroy()
			end)
		end
	end

	gui.Enabled = false
	gui.DisplayOrder = 1000000000
	if gui:FindFirstChild("SmartWindow") then
		gui.SmartWindow.Visible = false
	end
	if gui:FindFirstChild("Notifications") and gui.Notifications:FindFirstChild("Template") then
		gui.Notifications.Template.Visible = false
	end

	gui.Parent = parent
	return gui
end

local Library = {
	Context = ctx,
	Options = ctx.Options,
}

function Library:Notification(data)
	local hostGui = ctx.ActiveGui
	if hostGui and ctx.Notifications and ctx.Notifications.Dispatch then
		ctx.Notifications.Dispatch(Library, hostGui, data)
	end
end

function Library:CreateWindow(windowSettings)
	if type(ctx.WindowBuilder) ~= "function" then
		error("[Nutriex V3] WindowBuilder was not loaded.")
	end

	local hostGui = acquireHostGui()
	ctx.ActiveGui = hostGui

	local windowApi = ctx.WindowBuilder(Library, hostGui, windowSettings)

	local refs = {
		HostGui = hostGui,
		Main = hostGui:FindFirstChild("SmartWindow"),
		Navigation = hostGui:FindFirstChild("SmartWindow") and hostGui.SmartWindow:FindFirstChild("Navigation"),
		Elements = hostGui:FindFirstChild("SmartWindow")
			and hostGui.SmartWindow:FindFirstChild("Elements")
			and hostGui.SmartWindow.Elements:FindFirstChild("Interactions"),
		Connections = {},
		Cleanups = {},
	}

	if ctx.TabBuilder then
		ctx.TabBuilder(windowApi, refs)
	end
	if ctx.SectionBuilder then
		-- Applied automatically inside TabBuilder for each created tab
	end
	if ctx.ConfigManager then
		ctx.ConfigManager(Library, windowApi, refs)
	end
	if ctx.ThemeSectionBuilder then
		ctx.ThemeSectionBuilder(windowApi, refs)
	end
	if ctx.ControlsBuilder then
		ctx.ControlsBuilder(Library, windowApi, refs)
	end

	if ctx.AudioPlayer and ctx.AudioPlayer.Attach then
		windowApi.AudioPlayer = ctx.AudioPlayer.Attach(windowApi, refs)
	end

	ctx.ActiveWindow = windowApi
	return windowApi
end

function Library:Destroy()
	if ctx.ActiveWindow and ctx.ActiveWindow.Destroy then
		pcall(function()
			ctx.ActiveWindow:Destroy()
		end)
		ctx.ActiveWindow = nil
	end
	if ctx.Blur and ctx.Blur.ClearAll then
		pcall(ctx.Blur.ClearAll)
	end
	if ctx.ActiveGui and ctx.ActiveGui.Parent then
		pcall(function()
			ctx.ActiveGui:Destroy()
		end)
		ctx.ActiveGui = nil
	end
end

return Library
