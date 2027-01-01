local DEFAULT_REPO_BASE = "https://raw.githubusercontent.com/Cyber-X9/Nutriex/refs/heads/Interface/Library"
local CACHE_KEY = "__NUTRIEX_LIBRARY_CACHE__"
local RAW_CACHE_KEY = "__NUTRIEX_RAW_CACHE__"
local CHUNK_CACHE_KEY = "__NUTRIEX_CHUNK_CACHE__"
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
	env[CHUNK_CACHE_KEY] = nil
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
	MaxConcurrentFetches = tonumber(env.__NUTRIEX_MAX_FETCH__) or 6,
}

env[RAW_CACHE_KEY] = env[RAW_CACHE_KEY] or {}
env[CHUNK_CACHE_KEY] = env[CHUNK_CACHE_KEY] or {}

local COMPONENT_NAMES = {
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
		["User-Agent"] = "Nutriex-SmartInit/1.1",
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
	retries = retries or 1
	baseDelay = baseDelay or 0.15
	local lastErr = nil

	for attempt = 0, retries do
		local ok, data = pcall(requestRaw, url)
		if ok and type(data) == "string" and #data > 0 then
			return data
		end
		lastErr = data
		if tostring(lastErr):find("404", 1, true) then
			break
		end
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

local inflightFetches = {}

local function fetchRawModule(cleanPath, optional)
	local cacheKey = REPO_BASE .. "::" .. cleanPath
	local cached = getCachedRaw(cacheKey)
	if cached then
		return cached, 0
	end

	if inflightFetches[cacheKey] then
		local waiter = inflightFetches[cacheKey]
		while waiter.done == false do
			task.wait()
		end
		return waiter.raw, waiter.elapsed
	end

	local state = { done = false, raw = nil, err = nil, elapsed = 0 }
	inflightFetches[cacheKey] = state

	local t0 = os.clock()
	local urls = buildCandidateUrls(cleanPath)
	local fetchErr = nil
	local raw = nil

	for _, url in ipairs(urls) do
		local okFetch, res = pcall(httpFetchWithRetry, url, 1, 0.15)
		if okFetch and type(res) == "string" and #res > 0 then
			raw = res
			setCachedRaw(cacheKey, raw)
			break
		end
		fetchErr = res
	end

	state.elapsed = os.clock() - t0
	state.raw = raw
	state.err = fetchErr
	state.done = true
	inflightFetches[cacheKey] = nil

	if not raw then
		local msg = spyError("Fetch", cleanPath, fetchErr or "Empty response body.")
		if optional then
			return nil, state.elapsed
		end
		error(msg)
	end

	return raw, state.elapsed
end

local function prefetchPaths(entries)
	local maxWorkers = math.max(1, ctx.MaxConcurrentFetches)
	local index = 0
	local total = #entries
	local remaining = total
	local doneEvent = Instance.new("BindableEvent")

	local function worker()
		while true do
			index += 1
			local i = index
			if i > total then
				break
			end
			local entry = entries[i]
			local cleanPath = normalizeModulePath(type(entry) == "table" and entry.path or entry)
			local optional = type(entry) == "table" and entry.optional == true
			pcall(fetchRawModule, cleanPath, optional)
		end

		remaining -= 1
		if remaining <= 0 then
			doneEvent:Fire()
		end
	end

	local workers = math.min(maxWorkers, total)
	if workers <= 0 then
		return
	end

	remaining = workers
	for _ = 1, workers do
		task.spawn(worker)
	end

	doneEvent.Event:Wait()
	doneEvent:Destroy()
end

local function compileChunk(cleanPath, raw)
	local cacheKey = REPO_BASE .. "::" .. cleanPath
	local cached = env[CHUNK_CACHE_KEY][cacheKey]
	if type(cached) == "table" and cached.Code == raw and type(cached.Chunk) == "function" then
		return cached.Chunk
	end

	local chunk, loadErr = loadstring(raw, "@Nutriex/" .. cleanPath)
	if type(chunk) ~= "function" then
		return nil, loadErr
	end

	env[CHUNK_CACHE_KEY][cacheKey] = {
		Code = raw,
		Chunk = chunk,
	}
	return chunk
end

local function fetchModule(entry, skipRun)
	local relativePath = type(entry) == "table" and entry.path or entry
	local optional = type(entry) == "table" and entry.optional == true
	local cleanPath = normalizeModulePath(relativePath)

	local t0 = os.clock()
	local raw, fetchElapsed = fetchRawModule(cleanPath, optional)
	if not raw then
		ctx.Timings[cleanPath] = fetchElapsed
		return nil
	end

	local chunk, loadErr = compileChunk(cleanPath, raw)
	if type(chunk) ~= "function" then
		local msg = spyError("Syntax", cleanPath, "Syntax error: " .. tostring(loadErr))
		ctx.Timings[cleanPath] = os.clock() - t0
		if optional then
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
	{ path = "UI/Dialog.lua", optional = false },
	{ path = "UI/Components/init.lua", optional = false },
	{ path = "UI/Window.lua", optional = false },
	{ path = "Modules/SettingsTab.lua", optional = true },
}

local function buildPrefetchList()
	local list = {}
	for _, entry in ipairs(LOAD_ORDER) do
		table.insert(list, entry)
	end
	for _, name in ipairs(COMPONENT_NAMES) do
		table.insert(list, { path = "UI/Components/" .. name .. ".lua", optional = true })
	end
	return list
end

local function attachRemainingTabComponents(tab, window)
	local compInit = ctx.ComponentsInit
	if type(compInit) == "table" and type(compInit.AttachTab) == "function" then
		pcall(compInit.AttachTab, tab, window)
	end

	local basicMod = ctx.Modules["UI/Components/Basic.lua"]
	if type(basicMod) == "table" and type(basicMod.Attach) == "function" then
		pcall(basicMod.Attach, tab, window)
	end
end

local function logTopTimings(limit)
	local rows = {}
	for k, v in pairs(ctx.Timings) do
		if k ~= "_total" and k ~= "_prefetch" then
			table.insert(rows, { k = k, t = v })
		end
	end
	table.sort(rows, function(a, b) return a.t > b.t end)
	for i = 1, math.min(limit or 5, #rows) do
		warn(string.format("[Nutriex Timing] %s: %.2fs", rows[i].k, rows[i].t))
	end
end

local function boot()
	ctx.Errors = {}
	ctx.Modules = {}
	ctx.Timings = {}
	local bootStart = os.clock()

	local okBoot, bootErr = pcall(function()
		local pfStart = os.clock()
		prefetchPaths(buildPrefetchList())
		ctx.Timings._prefetch = os.clock() - pfStart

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

		if not ctx._hooksInstalled then
			ctx._hooksInstalled = true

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
				env[CHUNK_CACHE_KEY] = {}
			end
			env[CACHE_KEY] = nil
			env[FORCE_RELOAD_KEY] = true
			ctx.Errors = {}
			ctx.Modules = {}
			ctx.Timings = {}
			ctx._hooksInstalled = nil
			local raw = httpFetchWithRetry(REPO_BASE .. "/init.lua", 1, 0.15)
			return loadstring(raw, "@Nutriex/init.lua")()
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

	warn(string.format(
		"Nutriex Hub | UI Library loaded in %.2fs (prefetch: %.2fs).",
		ctx.Timings._total,
		ctx.Timings._prefetch or 0
	))
	logTopTimings(5)
	return ctx.Library
end

return boot()
