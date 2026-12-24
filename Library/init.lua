local REPO_BASE = "https://raw.githubusercontent.com/Cyber-X9/Nutriex/main/Library"
local CACHE_KEY = "__NUTRIEX_LIBRARY_CACHE__"
local env = (typeof(getgenv) == "function" and getgenv()) or _G

if env[CACHE_KEY] and env[CACHE_KEY].Loaded then
	return env[CACHE_KEY].Library
end

local ctx = {
	BaseUrl = REPO_BASE,
	Library = nil,
	Services = nil,
	Config = nil,
	Signals = nil,
	Themes = nil,
	Elements = nil,
	Components = nil,
	Modules = {},
	Errors = {},
}

local function spyError(stage, path, errMsg)
	local formatted = string.format("[Nutriex Spy Error | %s | %s] %s", tostring(stage), tostring(path), tostring(errMsg))
	table.insert(ctx.Errors, formatted)
	warn(formatted)
	return formatted
end

local function httpFetch(url)
	if type(game.HttpGet) == "function" then
		return game:HttpGet(url)
	end

	if type(syn) == "table" and type(syn.request) == "function" then
		local res = syn.request({ Url = url, Method = "GET" })
		if type(res) == "table" and type(res.Body) == "string" then
			return res.Body
		end
		error("syn.request returned an invalid response body.")
	end

	error("HttpGet is unavailable in this executor.")
end

local function fetchModule(relativePath)
	local url = string.format("%s/%s", REPO_BASE, relativePath)

	local okFetch, raw = pcall(httpFetch, url)
	if not okFetch or type(raw) ~= "string" or #raw == 0 then
		error(spyError("Fetch", relativePath, raw or "Empty response body."))
	end

	local chunk, loadErr = loadstring(raw, "@Nutriex/" .. relativePath)
	if type(chunk) ~= "function" then
		error(spyError("Syntax", relativePath, "Syntax error: " .. tostring(loadErr)))
	end

	local okRun, result = pcall(chunk, ctx)
	if not okRun then
		error(spyError("Runtime", relativePath, result))
	end

	return result
end

local LOAD_ORDER = {
	"Core/Services.lua",
	"Core/Config.lua",
	"Core/Signals.lua",
	"Core/Themes.lua",
	"UI/Elements.lua",
	"UI/Tab.lua",
	"UI/Components/Basic.lua",
	"UI/Window.lua",
	"Modules/SettingsTab.lua",
}

local okBoot, bootErr = pcall(function()
	for _, path in ipairs(LOAD_ORDER) do
		local mod = fetchModule(path)
		ctx.Modules[path] = mod
	end

	if type(ctx.Library) ~= "table" then
		error(spyError("Init", "ctx.Library", "Library table was not initialized by modules."))
	end
end)

if not okBoot then
	warn("Nutriex Hub | Critical Error loading UI Library: " .. tostring(bootErr))
	return nil
end

env[CACHE_KEY] = {
	Loaded = true,
	Library = ctx.Library,
	Context = ctx,
}

warn("Nutriex Hub | UI Library loaded successfully.")
return ctx.Library
