local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Library = ctx.Library or {}
ctx.Library = Library

local COMPONENT_FILES = {
	"Notify",
    "input",
"Slider",
	"Section",
	"Paragraph",
	"Button",
	"Toggle",
	"Dropdown",
	"Colorpicker",
	"ProgressBar",
	"Keybind",
	"DiscordInvite",
}

local loadedModules = {}
local attachedTabs = setmetatable({}, { __mode = "k" })

local function resolveFetcher(overrideFetcher)
	if type(overrideFetcher) == "function" then
		return overrideFetcher
	end
	if type(ctx.FetchComponent) == "function" then
		return ctx.FetchComponent
	end
	if type(ctx.LoadModule) == "function" then
		return function(name)
			return ctx.LoadModule("Library/UI/Components/" .. name .. ".lua")
		end
	end
	if type(ctx.fetchModule) == "function" then
		return function(name)
			return ctx.fetchModule("UI/Components/" .. name .. ".lua")
		end
	end
	return nil
end

local function invokeModule(mod, ...)
	if type(mod) == "function" then
		return mod(ctx, ...)
	end
	if type(mod) == "table" then
		if type(mod.Init) == "function" then
			mod.Init(ctx, ...)
		end
		return mod
	end
	return nil
end

local function loadOne(name, fetcher)
	if loadedModules[name] ~= nil then
		return loadedModules[name]
	end

	if type(fetcher) ~= "function" then
		return nil
	end

	local okFetch, raw = pcall(fetcher, name)
	if not okFetch or raw == nil then
		warn("[Nutriex Components] Failed to fetch " .. tostring(name) .. ".lua: " .. tostring(raw))
		return nil
	end

	local mod = raw
	if type(raw) == "string" then
		local chunk = loadstring and loadstring(raw, "@Components/" .. name .. ".lua")
		if not chunk then
			warn("[Nutriex Components] Syntax error in " .. tostring(name) .. ".lua")
			return nil
		end
		local okRun, compiled = pcall(chunk)
		if not okRun then
			warn("[Nutriex Components] Compile error in " .. tostring(name) .. ".lua: " .. tostring(compiled))
			return nil
		end
		mod = compiled
	end

	local okInit, instance = pcall(invokeModule, mod)
	if not okInit then
		warn("[Nutriex Components] Init error in " .. tostring(name) .. ".lua: " .. tostring(instance))
		return nil
	end

	local entry = instance or mod
	loadedModules[name] = entry
	return entry
end

local ComponentsInit = {}

function ComponentsInit.Load(orderOrFetcher, maybeFetcher)
	local order = COMPONENT_FILES
	local fetcher = nil

	if type(orderOrFetcher) == "table" then
		order = orderOrFetcher
		fetcher = resolveFetcher(maybeFetcher)
	else
		fetcher = resolveFetcher(orderOrFetcher)
	end

	for _, name in ipairs(order) do
		loadOne(name, fetcher)
	end

	ctx.Components = loadedModules
	Library.Components = loadedModules
	return loadedModules
end

function ComponentsInit.AttachWindow(Window)
	if type(Window) ~= "table" then return end

	local notifyMod = loadedModules.Notify or ctx.NotifyModule
	if type(notifyMod) == "table" and type(notifyMod.Attach) == "function" then
		pcall(notifyMod.Attach, Library, Window)
	elseif type(notifyMod) == "function" then
		pcall(notifyMod, Library, Window)
	end

	if type(Library.Notify) ~= "function" and type(ctx.Notify) == "function" then
		Library.Notify = function(_, cfg) return ctx.Notify(cfg) end
	end
	if type(Window.Notify) ~= "function" and type(Library.Notify) == "function" then
		Window.Notify = function(_, cfg) return Library:Notify(cfg) end
	end
end

function ComponentsInit.AttachTab(Tab, Window)
	if type(Tab) ~= "table" or attachedTabs[Tab] then return end
	attachedTabs[Tab] = true

	ComponentsInit.AttachWindow(Window)

	for _, name in ipairs(COMPONENT_FILES) do
		if name ~= "Notify" then
			local mod = loadedModules[name]
			if type(mod) == "table" then
				if type(mod.AttachTab) == "function" then
					pcall(mod.AttachTab, Tab, Window, ctx)
				elseif type(mod.Attach) == "function" then
					pcall(mod.Attach, Tab, Window, ctx)
				end
			elseif type(mod) == "function" then
				pcall(mod, Tab, Window, ctx)
			end
		end
	end
end

function ComponentsInit.Attach(TabOrWindow, Window)
	if type(TabOrWindow) == "table" and (TabOrWindow._State and TabOrWindow._State.MainFrame) then
		ComponentsInit.AttachWindow(TabOrWindow)
	else
		ComponentsInit.AttachTab(TabOrWindow, Window)
	end
end

local prevTabHook = ctx.OnTabCreated
ctx.OnTabCreated = function(Tab, Window, context)
	ComponentsInit.AttachTab(Tab, Window)
	if type(prevTabHook) == "function" then
		prevTabHook(Tab, Window, context)
	end
end

local prevWinHook = ctx.OnWindowCreated
ctx.OnWindowCreated = function(Window, context)
	ComponentsInit.AttachWindow(Window)
	if type(prevWinHook) == "function" then
		prevWinHook(Window, context)
	end
end

ctx.ComponentsInit = ComponentsInit
ctx.Components = loadedModules
Library.ComponentsInit = ComponentsInit

return ComponentsInit