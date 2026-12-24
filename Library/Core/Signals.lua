local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local HttpService = Services.HttpService or game:GetService("HttpService")

local Library = ctx.Library or {}
ctx.Library = Library
Library.Connection = Library.Connection or {}

local Funcs = {} do
	function Funcs:InsertCallback(tab, func)
		if type(func) == "function" then
			table.insert(tab, func)
		end
		return func
	end

	function Funcs:FireCallback(tab, ...)
		if type(tab) == "function" then
			task.spawn(tab, ...)
			return
		end
		if type(tab) ~= "table" then return end
		for _, v in ipairs(tab) do
			if type(v) == "function" then
				task.spawn(v, ...)
			end
		end
	end

	function Funcs:ToggleVisible(obj, bool)
		if not obj then return end
		obj.Visible = (bool == nil) and (not obj.Visible) or (bool == true)
	end

	function Funcs:ToggleParent(obj, bool, parent)
		if not obj then return end
		if bool ~= nil then
			obj.Parent = bool and parent or nil
		else
			obj.Parent = (not obj.Parent) and parent or nil
		end
	end

	function Funcs:GetConnectionFunctions(connectedFuncs, func)
		local connected = { Function = func, Connected = true }

		function connected:Disconnect()
			if self.Connected then
				local idx = table.find(connectedFuncs, self.Function)
				if idx then table.remove(connectedFuncs, idx) end
				self.Connected = false
			end
		end

		function connected:Fire(...)
			if self.Connected then
				task.spawn(self.Function, ...)
			end
		end

		return connected
	end

	function Funcs:GetCallback(configs, index)
		local func = configs[index] or configs.Callback or function() end
		if type(func) == "table" then
			return { function(value) func[1][func[2]] = value end }
		end
		return { func }
	end
end

local Connections, Connection = {}, Library.Connection

local function NewConnectionList(list)
	if type(list) ~= "table" then return end
	for _, coName in ipairs(list) do
		local connectedFuncs, connect = {}, {}
		Connection[coName] = connect
		Connections[coName] = connectedFuncs
		connect.Name = coName

		function connect:Connect(func)
			if type(func) == "function" then
				table.insert(connectedFuncs, func)
				return Funcs:GetConnectionFunctions(connectedFuncs, func)
			end
		end

		function connect:Once(func)
			if type(func) == "function" then
				local connected
				local function _nFunc(...)
					task.spawn(func, ...)
					if connected then connected:Disconnect() end
				end
				table.insert(connectedFuncs, _nFunc)
				connected = Funcs:GetConnectionFunctions(connectedFuncs, _nFunc)
				return connected
			end
		end
	end
end

function Connection:AddConnection(coName, func)
	local target = self[coName]
	return target and target:Connect(func)
end

function Connection:FireConnection(coName, ...)
	local key = type(coName) == "string" and coName or (coName and coName.Name)
	local list = key and Connections[key]
	if not list then return end
	for _, func in ipairs(list) do
		task.spawn(func, ...)
	end
end

NewConnectionList({ "FlagsChanged", "ThemeChanged", "FileSaved", "ThemeChanging", "OptionAdded" })

local db = false
Connection.FlagsChanged:Connect(function()
	local settings = (ctx.Config and ctx.Config.Settings) or Library.Settings or {}
	local flags = (ctx.Config and ctx.Config.Flags) or Library.Flags or {}
	local scriptFile = settings.ScriptFile
	if not db and scriptFile and type(writefile) == "function" then
		db = true
		task.wait(0.1)
		db = false

		local ok, encoded = pcall(function()
			return HttpService:JSONEncode(flags)
		end)
		if ok then
			local okSave = pcall(writefile, scriptFile, encoded)
			if okSave then
				Connection:FireConnection("FileSaved", "Script-Flags", scriptFile, encoded)
			end
		end
	end
end)

local Module = {
	Funcs = Funcs,
	Connection = Connection,
	AddConnection = function(_, name, fn) return Connection:AddConnection(name, fn) end,
	FireConnection = function(_, name, ...) return Connection:FireConnection(name, ...) end,
}

ctx.Signals = Module
return Module
