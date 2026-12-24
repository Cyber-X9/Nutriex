local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local HttpService = Services.HttpService or game:GetService("HttpService")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local Players = Services.Players or game:GetService("Players")

local Library = ctx.Library or {}
ctx.Library = Library

Library.Save = Library.Save or {
	UISize = { 441, 275 },
	TabSize = 135,
	Theme = "Darker",
	TabStyle = "Dock Moblie",
	ScaleValue = 450,
	Opacity = 5,
	FloatingButton = true,
	Keybind = "RightControl",
	AutoSave = true,
}
Library.Settings = Library.Settings or {}
Library.Flags = Library.Flags or {}

local function genId(len)
	len = len or 12
	local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	local out = table.create(len)
	for i = 1, len do
		local idx = math.random(1, #chars)
		out[i] = string.sub(chars, idx, idx)
	end
	return table.concat(out)
end

local function resolveUiRoot()
	local okGethui, hui = pcall(function()
		return (typeof(gethui) == "function" and gethui()) or nil
	end)
	if okGethui and typeof(hui) == "Instance" then
		return hui
	end

	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and typeof(core) == "Instance" then
		local testOk = pcall(function()
			local f = Instance.new("Folder")
			f.Parent = core
			f:Destroy()
		end)
		if testOk then
			return core
		end
	end

	local lp = Players.LocalPlayer
	return lp and lp:FindFirstChildOfClass("PlayerGui") or nil
end

local function SaveJson(fileName, saveTable)
	if type(writefile) == "function" then
		pcall(function()
			writefile(fileName, HttpService:JSONEncode(saveTable))
		end)
	end
end

local function LoadConfig(file)
	if type(readfile) == "function" and type(isfile) == "function" and isfile(file) then
		local ok, decode = pcall(function()
			return HttpService:JSONDecode(readfile(file))
		end)
		if ok and type(decode) == "table" then
			local themes = (ctx.Themes and ctx.Themes.Themes) or Library.Themes
			for k, v in pairs(decode) do
				if k == "Theme" then
					if type(v) == "string" and themes and themes[v] ~= nil then
						Library.Save.Theme = v
					end
				else
					Library.Save[k] = v
				end
			end
		end
	end
end

pcall(LoadConfig, "Nutriex_Config.json")

local function ConnectSave(inst, func)
	local activeInput
	inst.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeInput = input
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if activeInput and input == activeInput then
			activeInput = nil
			func()
		end
	end)
end

local Flags = Library.Flags
local Settings = Library.Settings

local function CheckFlag(name)
	return type(name) == "string" and Flags[name] ~= nil
end

local function GetFlag(name)
	return type(name) == "string" and Flags[name]
end

local function SetFlag(flag, value)
	if flag and (value ~= Flags[flag] or type(value) == "table") then
		Flags[flag] = value
		if ctx.Signals and type(ctx.Signals.FireConnection) == "function" then
			ctx.Signals:FireConnection("FlagsChanged", flag, value)
		end
	end
end

local Module = {
	genId = genId,
	resolveUiRoot = resolveUiRoot,
	SaveJson = SaveJson,
	LoadConfig = LoadConfig,
	SaveConfig = function(saveTable)
		SaveJson("Nutriex_Config.json", saveTable or Library.Save)
	end,
	ConnectSave = ConnectSave,
	CheckFlag = CheckFlag,
	GetFlag = GetFlag,
	SetFlag = SetFlag,
	Settings = Settings,
	Flags = Flags,
}

ctx.Config = Module
return Module
