local DEFAULT_REPO_BASE = "https://raw.githubusercontent.com/Cyber-X9/Nutriex/refs/heads/Main/Library"
local CACHE_KEY = "__NUTRIEX_LIBRARY_CACHE__"
local RAW_CACHE_KEY = "__NUTRIEX_RAW_CACHE__"
local FORCE_RELOAD_KEY = "__NUTRIEX_FORCE_RELOAD__"

local env = (typeof(getgenv) == "function" and getgenv()) or _G

local function trimPath(path)
	local s = tostring(path or "")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	s = s:gsub("\\", "/")
	s = s:gsub("/+", "/")
	s = s:gsub("^/", ""):gsub("/$", "")
	return s
end

local function trimBaseUrl(url)
	local s = tostring(url or DEFAULT_REPO_BASE)
	s = s:gsub("%s+$", ""):gsub("/+$", "")
	return s
end

local function resolveBaseUrl()
	if type(env.__NUTRIEX_REPO_BASE__) == "string" and #env.__NUTRIEX_REPO_BASE__ > 0 then
		return trimBaseUrl(env.__NUTRIEX_REPO_BASE__)
	end
	return trimBaseUrl(DEFAULT_REPO_BASE)
end

local forceReload = (env[FORCE_RELOAD_KEY] == true)
if forceReload then
	env[FORCE_RELOAD_KEY] = nil
	env[CACHE_KEY] = nil
end

if not forceReload and env[CACHE_KEY] and env[CACHE_KEY].Loaded and type(env[CACHE_KEY].Library) == "table" then
	return env[CACHE_KEY].Library
end

local REPO_BASE = resolveBaseUrl()

local ctx = {
	BaseUrl = REPO_BASE,
	Library = nil,
	Services = nil,
	Config = nil,
	Signals = nil,
	Themes = nil,
	Elements = nil,
	Components = nil,
	ComponentsInit = nil,
	Modules = {},
	Errors = {},
	Timings = {},
	RawCacheTtl = tonumber(env.__NUTRIEX_RAW_TTL__) or 120,
}

env[RAW_CACHE_KEY] = env[RAW_CACHE_KEY] or {}

local function spyError(stage, path, errMsg)
	local formatted = string.format(
		"[Nutriex Spy Error | %s | %s] %s",
		tostring(stage),
		tostring(path),
		tostring(errMsg)
	)
	table.insert(ctx.Errors, formatted)
	warn(formatted)
	return formatted
end

local function requestRaw(url)
	local headers = {
		["Cache-Control"] = "no-cache",
		["User-Agent"] = "Nutriex-SmartInit/1.0",
	}

	if type(game.HttpGet) == "function" then
		local ok, res = pcall(game.HttpGet, game, url)
		if ok and type(res) == "string" and #res > 0 then
			return res
		end
	end

	local reqFn = (type(syn) == "table" and syn.request)
		or (type(http) == "table" and http.request)
		or http_request
		or request

	if type(reqFn) == "function" then
		local ok, res = pcall(reqFn, {
			Url = url,
			Method = "GET",
			Headers = headers,
		})
		if ok and type(res) == "table" then
			local body = res.Body or res.body
			local status = res.StatusCode or res.Status or 200
			if type(body) == "string" and #body > 0 and (tonumber(status) or 200) < 400 then
				return body
			end
			error(string.format("HTTP %s on %s", tostring(status), url))
		end
	end

	error("No working HTTP fetcher available in this executor.")
end

local function httpFetchWithRetry(url, retries, baseDelay)
	retries = retries or 2
	baseDelay = baseDelay or 0.25
	local lastErr = nil

	for attempt = 0, retries do
		local ok, data = pcall(requestRaw, url)
		if ok and type(data) == "string" and #data > 0 then
			return data
		end
		lastErr = data
		if attempt < retries then
			task.wait(baseDelay * (attempt + 1))
		end
	end

	error(tostring(lastErr or "Empty response body."))
end

local function buildCandidateUrls(relativePath)
	local clean = trimPath(relativePath)
	local primary = string.format("%s/%s", REPO_BASE, clean)
	local urls = { primary }

	if primary:find("/refs/heads/", 1, true) then
		local alt = primary:gsub("/refs/heads/", "/", 1)
		table.insert(urls, alt)
	elseif primary:find("raw.githubusercontent.com/([^/]+/[^/]+)/main/", 1) then
		local alt = primary:gsub(
			"(raw.githubusercontent.com/[^/]+/[^/]+)/main/",
			"%1/refs/heads/main/",
			1
		)
		table.insert(urls, alt)
	end

	return urls
end

local function getCachedRaw(key)
	if forceReload then return nil end
	local entry = env[RAW_CACHE_KEY][key]
	if type(entry) ~= "table" then return nil end
	if (os.clock() - (entry.Time or 0)) > ctx.RawCacheTtl then
		env[RAW_CACHE_KEY][key] = nil
		return nil
	end
	return entry.Code
end

local function setCachedRaw(key, code)
	env[RAW_CACHE_KEY][key] = {
		Code = code,
		Time = os.clock(),
	}
end

local function normalizeModulePath(path)
	local clean = trimPath(path)
	if clean:sub(1, 8) == "Library/" then
		clean = clean:sub(9)
	end
	return clean
end

local function fetchModule(entry, skipRun)
	local relativePath = type(entry) == "table" and entry.path or entry
	local optional = type(entry) == "table" and entry.optional == true
	local cleanPath = normalizeModulePath(relativePath)
	local cacheKey = REPO_BASE .. "::" .. cleanPath

	local t0 = os.clock()
	local raw = getCachedRaw(cacheKey)

	if not raw then
		local urls = buildCandidateUrls(cleanPath)
		local fetchErr = nil

		for _, url in ipairs(urls) do
			local okFetch, res = pcall(httpFetchWithRetry, url, 2, 0.25)
			if okFetch and type(res) == "string" and #res > 0 then
				raw = res
				setCachedRaw(cacheKey, raw)
				break
			end
			fetchErr = res
		end

		if not raw then
			local msg = spyError("Fetch", cleanPath, fetchErr or "Empty response body.")
			if optional then
				ctx.Timings[cleanPath] = os.clock() - t0
				return nil
			end
			error(msg)
		end
	end

	local chunk, loadErr = loadstring(raw, "@Nutriex/" .. cleanPath)
	if type(chunk) ~= "function" then
		local msg = spyError("Syntax", cleanPath, "Syntax error: " .. tostring(loadErr))
		if optional then
			ctx.Timings[cleanPath] = os.clock() - t0
			return nil
		end
		error(msg)
	end

	if skipRun then
		ctx.Timings[cleanPath] = os.clock() - t0
		return chunk
	end

	local okRun, result = pcall(chunk, ctx)
	ctx.Timings[cleanPath] = os.clock() - t0

	if not okRun then
		local msg = spyError("Runtime", cleanPath, result)
		if optional then
			return nil
		end
		error(msg)
	end

	return result
end

ctx.LoadModule = function(path)
	return fetchModule({ path = path, optional = true }, false)
end

ctx.FetchComponent = function(name)
	local cleanName = tostring(name or ""):gsub("%.lua$", "")
	local path = "UI/Components/" .. cleanName .. ".lua"
	local mod = fetchModule({ path = path, optional = true }, false)
	if mod ~= nil then
		ctx.Modules[path] = mod
	end
	return mod
end

local LOAD_ORDER = {
	{ path = "Core/Services.lua", optional = false },
	{ path = "Core/Config.lua", optional = false },
	{ path = "Core/Signals.lua", optional = false },
	{ path = "Core/Themes.lua", optional = false },
	{ path = "UI/Elements.lua", optional = false },
	{ path = "UI/Tab.lua", optional = false },
 { path = "UI/Dialog.lua", optional =   false },
	{ path = "UI/Components/init.lua", optional = false },
	{ path = "UI/Window.lua", optional = false },
	{ path = "Modules/SettingsTab.lua", optional = true },
}

local function attachRemainingTabComponents(tab, window)
	local compInit = ctx.ComponentsInit
	if type(compInit) == "table" and type(compInit.AttachTab) == "function" then
		pcall(compInit.AttachTab, tab, window)
	end

	-- Fallback para elementos ainda não extraídos (ex.: Slider / TextBox se existirem em Basic.lua)
	local basicMod = ctx.Modules["UI/Components/Basic.lua"]
	if type(basicMod) == "table" and type(basicMod.Attach) == "function" then
		pcall(basicMod.Attach, tab, window)
	end
end

local function boot()
	ctx.Errors = {}
	ctx.Modules = {}
	ctx.Timings = {}
	local bootStart = os.clock()

	local okBoot, bootErr = pcall(function()
		for _, entry in ipairs(LOAD_ORDER) do
			local cleanPath = normalizeModulePath(type(entry) == "table" and entry.path or entry)
			local mod = fetchModule(entry)
			ctx.Modules[cleanPath] = mod

			if cleanPath == "UI/Components/init.lua" and type(mod) == "table" and type(mod.Load) == "function" then
				pcall(mod.Load, ctx.FetchComponent)
			end
		end

		if type(ctx.Library) ~= "table" then
			error(spyError("Init", "ctx.Library", "Library table was not initialized by modules."))
		end

		-- Garante que Tabs criadas após o boot recebam os componentes modulares
		local prevOnTab = ctx.OnTabCreated
		ctx.OnTabCreated = function(tab, window, context)
			attachRemainingTabComponents(tab, window)
			if type(prevOnTab) == "function" then
				prevOnTab(tab, window, context)
			end
		end

		local prevOnWin = ctx.OnWindowCreated
		ctx.OnWindowCreated = function(window, context)
			local compInit = ctx.ComponentsInit
			if type(compInit) == "table" and type(compInit.AttachWindow) == "function" then
				pcall(compInit.AttachWindow, window)
			end
			if type(prevOnWin) == "function" then
				prevOnWin(window, context)
			end
		end
	end)

	ctx.Timings._total = os.clock() - bootStart

	if not okBoot then
		warn("Nutriex Hub | Critical Error loading UI Library: " .. tostring(bootErr))
		return nil
	end

	ctx.Library._SmartInit = {
		Context = ctx,
		Reload = function(clearRaw)
			if clearRaw then
				env[RAW_CACHE_KEY] = {}
			end
			env[CACHE_KEY] = nil
			env[FORCE_RELOAD_KEY] = true
			return loadstring(httpFetchWithRetry(REPO_BASE .. "/init.lua", 2, 0.25), "@Nutriex/init.lua")()
		end,
		Report = function()
			return {
				BaseUrl = REPO_BASE,
				Errors = ctx.Errors,
				Timings = ctx.Timings,
			}
		end,
	}

	env[CACHE_KEY] = {
		Loaded = true,
		Library = ctx.Library,
		Context = ctx,
	}

	warn(string.format("Nutriex Hub | UI Library loaded in %.2fs.", ctx.Timings._total))
	return ctx.Library
end

return boot()
