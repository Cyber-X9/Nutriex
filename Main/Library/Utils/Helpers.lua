-- Utils/Helpers.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")

local DefaultTweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
local RequestFn = (syn and syn.request)
	or (http and http.request)
	or http_request
	or (type(request) == "function" and request)
	or nil

local LucideCache = nil

local Module = {
	Request = RequestFn,
	DefaultTweenInfo = DefaultTweenInfo,
}

function Module.RemoveValue(tbl, value)
	if type(tbl) ~= "table" then
		return
	end
	for i = #tbl, 1, -1 do
		if tbl[i] == value or tostring(tbl[i]) == tostring(value) then
			table.remove(tbl, i)
		end
	end
end

function Module.Kwargify(defaults, passed)
	passed = type(passed) == "table" and passed or {}
	for k, v in pairs(defaults) do
		if passed[k] == nil then
			passed[k] = v
		end
	end
	return passed
end

function Module.Tween(object, goal, callback, info)
	local tween = TweenService:Create(object, info or DefaultTweenInfo, goal)
	if callback then
		tween.Completed:Once(callback)
	end
	tween:Play()
	return tween
end

function Module.UnpackText(array)
	if type(array) ~= "table" then
		return ""
	end
	local out = {}
	local count = 0
	for _, v in ipairs(array) do
		count += 1
		if count <= 3 then
			out[count] = tostring(v)
		else
			return "Various"
		end
	end
	return table.concat(out, ", ")
end

function Module.GetIcon(icon, source, isStudio)
	if icon == nil then
		return nil
	end
	source = source or "Material"

	if source == "Custom" then
		if type(icon) == "table" then
			return icon
		end
		return tostring(icon):find("^rbxassetid://") and tostring(icon) or ("rbxassetid://" .. tostring(icon))
	end

	if source == "Lucide" then
		if isStudio then
			return "rbxassetid://10723434557"
		end

		if not LucideCache then
			local ok, raw = pcall(function()
				return game:HttpGet("https://raw.githubusercontent.com/latte-soft/lucide-roblox/refs/heads/master/lib/Icons.luau")
			end)
			if not ok or type(raw) ~= "string" then
				return ctx.Icons and ctx.Icons.Get(icon)
			end
			local fn = loadstring(raw)
			local okLoad, data = pcall(fn)
			if okLoad and type(data) == "table" then
				LucideCache = data
			end
		end

		local key = tostring(icon):lower():match("^%s*(.-)%s*$")
		local sized = LucideCache and LucideCache["48px"]
		local entry = sized and sized[key]
		if type(entry) == "table" and type(entry[1]) == "number" then
			return {
				id = entry[1],
				imageRectSize = Vector2.new(entry[2][1], entry[2][2]),
				imageRectOffset = Vector2.new(entry[3][1], entry[3][2]),
			}
		end
		return ctx.Icons and ctx.Icons.Get(key)
	end

	if ctx.Icons and ctx.Icons.Get then
		return ctx.Icons.Get(icon)
	end

	local iconMod = ctx.IconModule
	return iconMod and iconMod[source] and iconMod[source][icon] or nil
end

ctx.Helpers = Module
return Module
