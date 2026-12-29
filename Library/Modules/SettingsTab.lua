local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local HttpService = Services.HttpService or game:GetService("HttpService")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local Players = Services.Players or game:GetService("Players")

local Library = ctx.Library or {}
ctx.Library = Library
Library.Info = Library.Info or { Version = "3.0.0" }

local DEFAULT_SAVE = {
	UISize = { 541, 260 },
	TabSize = 135,
	Theme = "Darker",
	TabStyle = "Dock Moblie",
	ScaleValue = 380,
	Opacity = 5,
	FloatingButton = true,
	Keybind = "RightControl",
	AutoSave = true,
}

local function cloneDefaults()
	return {
		UISize = { DEFAULT_SAVE.UISize[1], DEFAULT_SAVE.UISize[2] },
		TabSize = DEFAULT_SAVE.TabSize,
		Theme = DEFAULT_SAVE.Theme,
		TabStyle = DEFAULT_SAVE.TabStyle,
		ScaleValue = DEFAULT_SAVE.ScaleValue,
		Opacity = DEFAULT_SAVE.Opacity,
		FloatingButton = DEFAULT_SAVE.FloatingButton,
		Keybind = DEFAULT_SAVE.Keybind,
		AutoSave = DEFAULT_SAVE.AutoSave,
	}
end

Library.Save = Library.Save or cloneDefaults()
for k, v in pairs(DEFAULT_SAVE) do
	if Library.Save[k] == nil then
		Library.Save[k] = (type(v) == "table") and { v[1], v[2] } or v
	end
end

local Config = ctx.Config or {}
local Themes = ctx.Themes or {}
local SaveJson = Config.SaveJson

local function normalizeTabStyle(style)
	if style == "Sidebar Icon" or style == "Dock Moblie" then
		return "Sidebar Icon"
	end
	if style == "Sidebar Icon + Text" or style == "Dock PC + Text" then
		return "Sidebar Icon + Text"
	end
	return "Sidebar Icon"
end

local function attachSettingsApi(Window)
	if type(Window) ~= "table" then return end

	function Window:AddSettingsTab(opts)
		opts = opts or {}
		local selfWindow = self
		local SettingsTab = selfWindow:MakeTab({
			Title = opts.Title or "Settings",
			Icon = opts.Icon or "settings"
		})

		local function resolveUiRoot()
			if type(Config.resolveUiRoot) == "function" then
				local ok, root = pcall(Config.resolveUiRoot)
				if ok and root then return root end
			end
			if typeof(gethui) == "function" then
				local ok, hui = pcall(gethui)
				if ok and typeof(hui) == "Instance" then
					return hui
				end
			end
			if Services.CoreGui then
				return Services.CoreGui
			end
			local lp = Players.LocalPlayer
			return lp and lp:FindFirstChildOfClass("PlayerGui") or nil
		end

		local function getHubFrame()
			local root = resolveUiRoot()
			local hubFrame = root and root:FindFirstChild("Hub", true)
			return (hubFrame and hubFrame:IsA("GuiObject")) and hubFrame or nil
		end

		local function saveHubConfig()
			Library.Save = Library.Save or cloneDefaults()
			if type(Config.SaveConfig) == "function" then
				pcall(Config.SaveConfig, Library.Save)
			elseif type(SaveJson) == "function" then
				pcall(SaveJson, "Nutriex_Config.json", Library.Save)
			elseif type(writefile) == "function" then
				pcall(function()
					writefile("Nutriex_Config.json", HttpService:JSONEncode(Library.Save))
				end)
			end
		end

		local function loadHubConfigFromDisk()
			if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
			local okExists, exists = pcall(isfile, "Nutriex_Config.json")
			if not (okExists and exists) then return false end

			local okRead, content = pcall(readfile, "Nutriex_Config.json")
			if not (okRead and type(content) == "string") then return false end

			local okDecode, decoded = pcall(function()
				return HttpService:JSONDecode(content)
			end)
			if not (okDecode and type(decoded) == "table") then return false end

			Library.Save = Library.Save or cloneDefaults()
			for k, v in pairs(decoded) do
				if DEFAULT_SAVE[k] ~= nil then
					Library.Save[k] = v
				end
			end
			return true
		end

		local ThemeDictionary = (type(Themes.Themes) == "table" and Themes.Themes) or Library.Themes or {}
		local ThemeNames = {}
		for name in pairs(ThemeDictionary) do
			table.insert(ThemeNames, name)
		end
		table.sort(ThemeNames)

		local saved = Library.Save
		local ToggleKeybind = Enum.KeyCode.RightControl
		if type(saved.Keybind) == "string" then
			local ok, keyEnum = pcall(function() return Enum.KeyCode[saved.Keybind] end)
			if ok and keyEnum then
				ToggleKeybind = keyEnum
			end
		end

		local AutoSaveEnabled = (saved.AutoSave ~= false)
		local CurrentTabStyle = normalizeTabStyle(saved.TabStyle)
		local CurrentScale = math.clamp(tonumber(saved.ScaleValue) or DEFAULT_SAVE.ScaleValue, 350, 700)

		local function autoSaveIfEnabled()
			if AutoSaveEnabled then
				saveHubConfig()
			end
		end

		local keybindConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then return end
			if ToggleKeybind and ToggleKeybind ~= Enum.KeyCode.Unknown and input.KeyCode == ToggleKeybind then
				if type(selfWindow.Minimize) == "function" then
					pcall(function() selfWindow:Minimize() end)
				end
			end
		end)

		local function applyHubSizeFromSave(hubFrame)
			local uis = Library.Save.UISize
			local w = (type(uis) == "table" and tonumber(uis[1])) or DEFAULT_SAVE.UISize[1]
			local h = (type(uis) == "table" and tonumber(uis[2])) or DEFAULT_SAVE.UISize[2]
			hubFrame.Size = UDim2.fromOffset(w, h)
			hubFrame.Position = UDim2.new(0.5, -w / 2, 0.5, -h / 2)

			local ctrl = hubFrame:FindFirstChild("Control Hub Size")
			if ctrl and ctrl:IsA("GuiObject") then
				ctrl.Position = UDim2.fromOffset(w, h)
			end
		end

		local function applyCurrentSave()
			local s = Library.Save or cloneDefaults()
			AutoSaveEnabled = (s.AutoSave ~= false)

			if s.Theme and ThemeDictionary[s.Theme] and type(Library.SetTheme) == "function" then
				pcall(function() Library:SetTheme(s.Theme) end)
			end

			CurrentTabStyle = normalizeTabStyle(s.TabStyle)
			if type(selfWindow.SetTabStyle) == "function" then
				pcall(function() selfWindow:SetTabStyle(CurrentTabStyle) end)
			end

			CurrentScale = math.clamp(tonumber(s.ScaleValue) or DEFAULT_SAVE.ScaleValue, 350, 700)
			if type(selfWindow.SetScale) == "function" then
				pcall(function() selfWindow:SetScale(CurrentScale) end)
			elseif type(Library.SetScale) == "function" then
				pcall(function() Library:SetScale(CurrentScale) end)
			end

			local hubFrame = getHubFrame()
			if hubFrame then
				local op = math.clamp(tonumber(s.Opacity) or DEFAULT_SAVE.Opacity, 0, 100)
				hubFrame.BackgroundTransparency = op / 100
				applyHubSizeFromSave(hubFrame)
			end

			local root = resolveUiRoot()
			local floatBtn = root and root:FindFirstChild("FloatingMinimizeBtn", true)
			if floatBtn and floatBtn:IsA("GuiObject") then
				floatBtn.Visible = (s.FloatingButton ~= false)
			end

			if type(s.Keybind) == "string" then
				local ok, keyEnum = pcall(function() return Enum.KeyCode[s.Keybind] end)
				if ok and keyEnum then
					ToggleKeybind = keyEnum
				end
			end
		end

		SettingsTab:AddSection("Appearance & Theme")

		SettingsTab:AddDropdown({
			Name = "Hub Theme",
			Desc = "Changes the entire interface color palette in real time",
			Options = ThemeNames,
			Default = saved.Theme or DEFAULT_SAVE.Theme,
			Flag = "Settings_Theme",
			Callback = function(selectedTheme)
				if type(selectedTheme) == "string" and ThemeDictionary[selectedTheme] then
					Library.Save.Theme = selectedTheme
					if type(Library.SetTheme) == "function" then
						pcall(function() Library:SetTheme(selectedTheme) end)
					end
					autoSaveIfEnabled()
				end
			end
		})

		SettingsTab:AddDropdown({
			Name = "Tab Style",
			Desc = "Switch between Sidebar Icon (icons only) and Sidebar Icon + Text",
			Options = { "Sidebar Icon + Text", "Sidebar Icon" },
			Default = CurrentTabStyle,
			Flag = "Settings_TabStyle",
			Callback = function(selectedStyle)
				CurrentTabStyle = normalizeTabStyle(selectedStyle)
				Library.Save.TabStyle = CurrentTabStyle
				if type(selfWindow.SetTabStyle) == "function" then
					pcall(function() selfWindow:SetTabStyle(CurrentTabStyle) end)
				end
				autoSaveIfEnabled()
			end
		})

		SettingsTab:AddSlider({
			Name = "UI Scale Reference",
			Desc = "Lower value = larger UI, higher value = smaller UI",
			Min = 380,
			Max = 700,
			Increase = 10,
			Default = CurrentScale,
			Flag = "Settings_Scale",
			Callback = function(val)
				CurrentScale = math.clamp(tonumber(val) or DEFAULT_SAVE.ScaleValue, 350, 700)
				Library.Save.ScaleValue = CurrentScale
				if type(selfWindow.SetScale) == "function" then
					pcall(function() selfWindow:SetScale(CurrentScale) end)
				elseif type(Library.SetScale) == "function" then
					pcall(function() Library:SetScale(CurrentScale) end)
				end
				autoSaveIfEnabled()
			end
		})

		SettingsTab:AddSlider({
			Name = "Background Opacity",
			Desc = "Controls the main window transparency",
			Min = 0,
			Max = 50,
			Increase = 1,
			Default = tonumber(saved.Opacity) or DEFAULT_SAVE.Opacity,
			Flag = "Settings_Opacity",
			Callback = function(val)
				local num = math.clamp(tonumber(val) or DEFAULT_SAVE.Opacity, 0, 50)
				Library.Save.Opacity = num
				local hubFrame = getHubFrame()
				if hubFrame then
					hubFrame.BackgroundTransparency = num / 100
				end
				autoSaveIfEnabled()
			end
		})

		SettingsTab:AddSection("Window & Controls")

		SettingsTab:AddToggle({
			Name = "Floating Button (Mobile)",
			Desc = "Show or hide the floating minimize icon on screen",
			Default = (saved.FloatingButton ~= false),
			Flag = "Settings_FloatingBtn",
			Callback = function(state)
				local boolState = (state == true)
				Library.Save.FloatingButton = boolState
				local root = resolveUiRoot()
				local floatBtn = root and root:FindFirstChild("FloatingMinimizeBtn", true)
				if floatBtn and floatBtn:IsA("GuiObject") then
					floatBtn.Visible = boolState
				end
				autoSaveIfEnabled()
			end
		})

		local ToggleKeybindTab = SettingsTab:AddKeybind({
			Title = "Toggle Hub Keybind (PC)",
			Desc = "Press Esc or Backspace to clear",
			Default = ToggleKeybind,
			Flag = "Settings_Keybind",
			Callback = function(keyEnum)
				if typeof(keyEnum) == "EnumItem" then
					ToggleKeybind = keyEnum
					Library.Save.Keybind = keyEnum.Name
				else
					ToggleKeybind = Enum.KeyCode.Unknown
					Library.Save.Keybind = "Unknown"
				end
				autoSaveIfEnabled()
			end
		})

		SettingsTab:AddButton({
			Name = "Compact / Expand Window",
			Desc = "Collapses or expands the window to just the top bar",
			Callback = function()
				if type(selfWindow.MinimizeBtn) == "function" then
					pcall(function() selfWindow:MinimizeBtn() end)
				end
			end
		})

		SettingsTab:AddButton({
			Name = "Reset Window Position",
			Desc = "Re-centers Nutriex Hub on the screen",
			Callback = function()
				local hubFrame = getHubFrame()
				if hubFrame then
					local size = hubFrame.Size
					hubFrame.Position = UDim2.new(0.5, -size.X.Offset / 2, 0.5, -size.Y.Offset / 2)
				end
			end
		})

		SettingsTab:AddButton({
			Name = "Reset Window Size",
			Desc = "Restores the default size (541 x 260)",
			Callback = function()
				Library.Save.UISize = { DEFAULT_SAVE.UISize[1], DEFAULT_SAVE.UISize[2] }
				local hubFrame = getHubFrame()
				if hubFrame then
					applyHubSizeFromSave(hubFrame)
				end
				autoSaveIfEnabled()
			end
		})

		SettingsTab:AddSection("Configuration & Saving")

		SettingsTab:AddToggle({
			Name = "Auto-Save",
			Desc = "Automatically saves theme, scale, opacity, keybind, and tab style",
			Default = AutoSaveEnabled,
			Flag = "Settings_AutoSave",
			Callback = function(state)
				AutoSaveEnabled = (state == true)
				Library.Save.AutoSave = AutoSaveEnabled
				saveHubConfig()
			end
		})

		SettingsTab:AddButton({
			Name = "Save Config Now",
			Desc = "Writes current settings to Nutriex_Config.json",
			Callback = function()
				saveHubConfig()
				selfWindow:Dialog({
					Title = "Config Saved",
					Text = "All Nutriex Hub preferences have been saved successfully.",
					Options = { { "OK" } }
				})
			end
		})

		SettingsTab:AddButton({
			Name = "Reload Saved Config",
			Desc = "Loads Nutriex_Config.json and re-applies settings",
			Callback = function()
				if loadHubConfigFromDisk() then
					applyCurrentSave()
					selfWindow:Dialog({
						Title = "Config Reloaded",
						Text = "Saved settings were loaded from Nutriex_Config.json.",
						Options = { { "OK" } }
					})
				else
					selfWindow:Dialog({
						Title = "Reload Failed",
						Text = "No valid Nutriex_Config.json found to reload.",
						Options = { { "OK" } }
					})
				end
			end
		})

		SettingsTab:AddButton({
			Name = "Copy Config (JSON)",
			Desc = "Copies your current configuration to clipboard",
			Callback = function()
				if type(setclipboard) ~= "function" then
					selfWindow:Dialog({
						Title = "Unavailable",
						Text = "Clipboard API (setclipboard) is not supported in this executor.",
						Options = { { "OK" } }
					})
					return
				end
				local ok, encoded = pcall(function()
					return HttpService:JSONEncode(Library.Save or {})
				end)
				if ok and type(encoded) == "string" then
					pcall(setclipboard, encoded)
					selfWindow:Dialog({
						Title = "Copied",
						Text = "Configuration JSON copied to clipboard.",
						Options = { { "OK" } }
					})
				end
			end
		})

		SettingsTab:AddButton({
			Name = "Reset to Default",
			Desc = "Restores Darker theme, default scale, size, and sidebar layout",
			Callback = function()
				selfWindow:Dialog({
					Title = "Reset Settings",
					Text = "Do you want to restore default theme, scale, size, and tab style?",
					Options = {
						{
							"Confirm",
							function()
								Library.Save = cloneDefaults()
								applyCurrentSave()
								saveHubConfig()

								if ToggleKeybindTab and type(ToggleKeybindTab.Set) == "function" then
									pcall(function() ToggleKeybindTab:Set(Enum.KeyCode.RightControl, true) end)
								end
								ToggleKeybind = Enum.KeyCode.RightControl
							end
						},
						{ "Cancel" }
					}
				})
			end
		})

		SettingsTab:AddSection("About & Unload")

		SettingsTab:AddParagraph({
			Title = "Nutriex Hub • By CyberX",
			Text = "UI Library v" .. tostring(Library.Info.Version) .. " • Security v2.5"
		})

		SettingsTab:AddButton({
			Name = "Destroy Hub (Unload)",
			Desc = "Closes the interface and disconnects keybind listeners",
			Callback = function()
				selfWindow:Dialog({
					Title = "Close Nutriex Hub",
					Text = "Are you sure you want to close and remove the Hub from the screen?",
					Options = {
						{
							"Confirm",
							function()
								if keybindConn then
									keybindConn:Disconnect()
									keybindConn = nil
								end
								local hubFrame = getHubFrame()
								if hubFrame and hubFrame.Parent then
									hubFrame.Parent:Destroy()
								end
							end
						},
						{ "Cancel" }
					}
				})
			end
		})

		return SettingsTab
	end
end

local prevHook = ctx.OnWindowCreated
ctx.OnWindowCreated = function(Window, context)
	if type(prevHook) == "function" then
		prevHook(Window, context)
	end
	attachSettingsApi(Window)
end

ctx.SettingsTab = { Attach = attachSettingsApi }
return ctx.SettingsTab