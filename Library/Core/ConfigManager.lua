-- Core/ConfigManager.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local HttpService = (ctx.Services and ctx.Services.HttpService) or game:GetService("HttpService")
local TweenService = (ctx.Services and ctx.Services.TweenService) or game:GetService("TweenService")

local hasFs = type(writefile) == "function"
	and type(readfile) == "function"
	and type(isfile) == "function"
	and type(isfolder) == "function"
	and type(makefolder) == "function"
	and type(listfiles) == "function"

local function color3ToHex(color)
	return string.format(
		"#%02X%02X%02X",
		math.clamp(math.floor(color.R * 255 + 0.5), 0, 255),
		math.clamp(math.floor(color.G * 255 + 0.5), 0, 255),
		math.clamp(math.floor(color.B * 255 + 0.5), 0, 255)
	)
end

local function hexToColor3(hex)
	local clean = tostring(hex):gsub("^#", "")
	if #clean ~= 6 then return nil end
	local r = tonumber(clean:sub(1, 2), 16)
	local g = tonumber(clean:sub(3, 4), 16)
	local b = tonumber(clean:sub(5, 6), 16)
	if not (r and g and b) then return nil end
	return Color3.fromRGB(r, g, b)
end

local ClassParser = {
	Toggle = {
		Save = function(flag, opt)
			return { type = "Toggle", flag = flag, state = not not opt.CurrentValue }
		end,
		Load = function(flag, data, options)
			local opt = options[flag]
			if opt and opt.Set then
				opt:Set({ CurrentValue = not not data.state })
			end
		end,
	},
	Slider = {
		Save = function(flag, opt)
			return { type = "Slider", flag = flag, value = tonumber(opt.CurrentValue) or 0 }
		end,
		Load = function(flag, data, options)
			local opt = options[flag]
			if opt and data.value ~= nil and opt.Set then
				opt:Set({ CurrentValue = tonumber(data.value) })
			end
		end,
	},
	Input = {
		Save = function(flag, opt)
			return { type = "Input", flag = flag, text = tostring(opt.CurrentValue or "") }
		end,
		Load = function(flag, data, options)
			local opt = options[flag]
			if opt and type(data.text) == "string" and opt.Set then
				opt:Set({ CurrentValue = data.text })
			end
		end,
	},
	Dropdown = {
		Save = function(flag, opt)
			return { type = "Dropdown", flag = flag, value = opt.CurrentOption }
		end,
		Load = function(flag, data, options)
			local opt = options[flag]
			if opt and data.value ~= nil and opt.Set then
				opt:Set({ CurrentOption = data.value })
			end
		end,
	},
	Colorpicker = {
		Save = function(flag, opt)
			local col = typeof(opt.Color) == "Color3" and opt.Color or Color3.fromRGB(255, 255, 255)
			return { type = "Colorpicker", flag = flag, color = color3ToHex(col) }
		end,
		Load = function(flag, data, options)
			local opt = options[flag]
			local col = data.color and hexToColor3(data.color)
			if opt and col and opt.Set then
				opt:Set({ Color = col })
			end
		end,
	},
}

local function attachConfigManager(api, windowApi, refs)
	local cfgSettings = (windowApi.Settings and windowApi.Settings.ConfigSettings) or {}
	local folder = (cfgSettings.RootFolder and cfgSettings.RootFolder ~= "")
		and (cfgSettings.RootFolder .. "/" .. (cfgSettings.ConfigFolder or "Nutriex"))
		or (cfgSettings.ConfigFolder or "Nutriex")

	ctx.ConfigFolder = folder
	ctx.Options = ctx.Options or {}

	local function ensureFolders()
		if ctx.IsStudio or not hasFs then return false end
		for _, p in ipairs({ folder, folder .. "/settings" }) do
			if not isfolder(p) then
				pcall(makefolder, p)
			end
		end
		return true
	end

	ensureFolders()

	local function notify(title, content, icon)
		if ctx.Notifications and ctx.Notifications.Dispatch then
			ctx.Notifications.Dispatch(api, refs.HostGui, {
				Title = title,
				Content = content,
				Icon = icon,
				ImageSource = "Material",
			})
		end
	end

	function api:RefreshConfigList()
		if ctx.IsStudio or not hasFs then return {} end
		local dir = folder .. "/settings"
		if not isfolder(dir) then return {} end

		local ok, files = pcall(listfiles, dir)
		if not ok or type(files) ~= "table" then return {} end

		local out = {}
		for _, file in ipairs(files) do
			local name = tostring(file):match("[/\\]([^/\\]+)%.luna$")
			if name and name ~= "options" then
				table.insert(out, name)
			end
		end
		return out
	end

	function api:SaveConfig(configName)
		if ctx.IsStudio or not hasFs then
			return false, "Config system unavailable."
		end
		if type(configName) ~= "string" or configName:gsub("%s+", "") == "" then
			return false, "Please select a config file."
		end
		ensureFolders()

		local payload = { objects = {} }
		for flag, opt in pairs(ctx.Options) do
			local parser = opt and ClassParser[opt.Class]
			if parser and not opt.IgnoreConfig then
				table.insert(payload.objects, parser.Save(flag, opt))
			end
		end

		local okEnc, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
		if not okEnc then
			return false, "Unable to encode JSON data."
		end

		local okWrite, err = pcall(writefile, folder .. "/settings/" .. configName .. ".luna", encoded)
		if not okWrite then
			return false, tostring(err)
		end
		return true
	end

	function api:LoadConfig(configName)
		if ctx.IsStudio or not hasFs then
			return false, "Config system unavailable."
		end
		if type(configName) ~= "string" or configName == "" then
			return false, "Please select a config file."
		end

		local path = folder .. "/settings/" .. configName .. ".luna"
		if not isfile(path) then
			return false, "Invalid file."
		end

		local okDec, decoded = pcall(HttpService.JSONDecode, HttpService, readfile(path))
		if not okDec or type(decoded) ~= "table" or type(decoded.objects) ~= "table" then
			return false, "Unable to decode JSON data."
		end

		for _, entry in ipairs(decoded.objects) do
			local parser = ClassParser[entry.type]
			if parser then
				task.spawn(parser.Load, entry.flag, entry, ctx.Options)
			end
		end
		return true
	end

	function api:LoadAutoloadConfig()
		if ctx.IsStudio or not hasFs then return end
		local autoPath = folder .. "/settings/autoload.txt"
		if not isfile(autoPath) then return end

		local name = tostring(readfile(autoPath)):match("^%s*(.-)%s*$")
		if name == "" then return end

		local ok, err = api:LoadConfig(name)
		if not ok then
			notify("Interface", "Failed to load autoload config: " .. tostring(err), "error")
			return
		end
		notify("Interface", string.format("Auto loaded config %q", name), "sparkle")
	end

	function windowApi:AttachConfigSection(tabApi)
		if not tabApi or not tabApi.Page then return end
		if ctx.IsStudio or not hasFs then
			if tabApi.CreateSection then
				local sec = tabApi:CreateSection("Configurations")
				if sec and sec.CreateLabel then
					sec:CreateLabel({ Text = "Config system unavailable in this environment.", Style = 3 })
				end
			end
			return
		end

		local template = refs.Elements and refs.Elements:FindFirstChild("Template")
		local titleTpl = template and template:FindFirstChild("Title")
		if titleTpl then
			local title = titleTpl:Clone()
			title.Text = "Configurations"
			title.TextTransparency = 1
			title.Visible = true
			title.Parent = tabApi.Page
			TweenService:Create(title, TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
		end

		local inputPath = ""
		local selectedConfig = nil
		local configDropdown = nil

		local creator = tabApi:CreateSection("Config Creator")
		creator:CreateInput({
			Name = "Config Name",
			Description = "Insert a name for your config.",
			PlaceholderText = "Name",
			Callback = function(txt) inputPath = txt end,
		})
		creator:CreateButton({
			Name = "Create Config",
			Description = "Save current settings to a new config.",
			Callback = function()
				if inputPath:gsub("%s+", "") == "" then
					notify("Interface", "Config name cannot be empty.", "warning")
					return
				end
				local ok, err = api:SaveConfig(inputPath)
				if not ok then
					notify("Interface", "Unable to save config: " .. tostring(err), "error")
					return
				end
				notify("Interface", string.format("Created config %q", inputPath), "info")
				if configDropdown then
					configDropdown:Set({ Options = api:RefreshConfigList() })
				end
			end,
		})

		local loader = tabApi:CreateSection("Config Load/Settings")
		configDropdown = loader:CreateDropdown({
			Name = "Select Config",
			Description = "Select a saved config.",
			Options = api:RefreshConfigList(),
			CurrentOption = {},
			Callback = function(val) selectedConfig = val end,
		})

		loader:CreateButton({
			Name = "Load Config",
			Callback = function()
				local name = type(selectedConfig) == "table" and selectedConfig[1] or selectedConfig
				local ok, err = api:LoadConfig(name)
				if not ok then
					notify("Interface", "Unable to load config: " .. tostring(err), "error")
					return
				end
				notify("Interface", string.format("Loaded config %q", tostring(name)), "info")
			end,
		})

		loader:CreateButton({
			Name = "Overwrite Config",
			Callback = function()
				local name = type(selectedConfig) == "table" and selectedConfig[1] or selectedConfig
				local ok, err = api:SaveConfig(name)
				if not ok then
					notify("Interface", "Unable to overwrite config: " .. tostring(err), "error")
					return
				end
				notify("Interface", string.format("Overwrote config %q", tostring(name)), "info")
			end,
		})

		loader:CreateButton({
			Name = "Refresh Config List",
			Callback = function()
				configDropdown:Set({ Options = api:RefreshConfigList() })
			end,
		})

		local autoPath = folder .. "/settings/autoload.txt"
		local autoPara = loader:CreateParagraph({ Title = "Current Auto Load", Text = "None" })

		loader:CreateButton({
			Name = "Set as Autoload",
			Callback = function()
				local name = type(selectedConfig) == "table" and selectedConfig[1] or selectedConfig
				if not name or name == "" then return end
				writefile(autoPath, tostring(name))
				autoPara:Set({ Text = "Current autoload config: " .. tostring(name) })
				notify("Interface", string.format("Set %q to autoload", tostring(name)), "info")
			end,
		})

		loader:CreateButton({
			Name = "Delete Autoload",
			Callback = function()
				if type(delfile) == "function" and isfile(autoPath) then
					pcall(delfile, autoPath)
				end
				autoPara:Set({ Text = "None" })
				notify("Interface", "Deleted Autoload", "info")
			end,
		})

		if isfile(autoPath) then
			local saved = tostring(readfile(autoPath)):match("^%s*(.-)%s*$")
			if saved ~= "" then
				autoPara:Set({ Text = "Current autoload config: " .. saved })
			end
		end
	end
end

ctx.ConfigManager = attachConfigManager
return attachConfigManager
