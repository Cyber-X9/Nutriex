local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local HttpService = Services.HttpService or game:GetService("HttpService")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")
local Players = Services.Players or game:GetService("Players")

local Library = ctx.Library or {}
ctx.Library = Library
Library.Info = Library.Info or { Version = "1.0.0" }

local Config = ctx.Config or {}
local Themes = ctx.Themes or {}
local SaveJson = Config.SaveJson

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
				local root = Config.resolveUiRoot()
				if root then return root end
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

		local function saveHubConfig()
			Library.Save = Library.Save or {}
			if type(Config.SaveConfig) == "function" then
				Config.SaveConfig(Library.Save)
			elseif type(SaveJson) == "function" then
				SaveJson("Nutriex_Config.json", Library.Save)
			elseif type(writefile) == "function" then
				pcall(function()
					writefile("Nutriex_Config.json", HttpService:JSONEncode(Library.Save))
				end)
			end
		end

		local ThemeDictionary = (type(Themes.Themes) == "table" and Themes.Themes) or Library.Themes or {}
		local ThemeNames = {}
		for name in pairs(ThemeDictionary) do
			table.insert(ThemeNames, name)
		end
		table.sort(ThemeNames)

		local saved = Library.Save or {}
		local ToggleKeybind = Enum.KeyCode.RightControl
		if type(saved.Keybind) == "string" then
			local ok, keyEnum = pcall(function() return Enum.KeyCode[saved.Keybind] end)
			if ok and keyEnum then
				ToggleKeybind = keyEnum
			end
		end

		local AutoSaveEnabled = (saved.AutoSave ~= false)
		local CurrentTabStyle = (saved.TabStyle == "Dock PC + Text") and "Dock PC + Text" or "Dock Moblie"

		local keybindConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
			if gameProcessed then return end
			if ToggleKeybind ~= Enum.KeyCode.Unknown and input.KeyCode == ToggleKeybind then
				if type(selfWindow.Minimize) == "function" then
					selfWindow:Minimize()
				end
			end
		end)

		SettingsTab:AddSection("Appearance & Theme")

		SettingsTab:AddDropdown({
			Name = "Hub Theme",
			Desc = "Changes the entire interface color palette in real time",
			Options = ThemeNames,
			Default = saved.Theme or "Darker",
			Flag = "Settings_Theme",
			Callback = function(selectedTheme)
				if type(selectedTheme) == "string" and ThemeDictionary[selectedTheme] then
					Library.Save.Theme = selectedTheme
					if type(Library.SetTheme) == "function" then
						Library:SetTheme(selectedTheme)
					end
					if AutoSaveEnabled then
						saveHubConfig()
					end
				end
			end
		})

		SettingsTab:AddDropdown({
			Name = "Tab Style",
			Desc = "Switch between Dock Moblie (Mobile) and Dock PC + Text (PC)",
			Options = { "Dock Moblie", "Dock PC + Text" },
			Default = CurrentTabStyle,
			Flag = "Settings_TabStyle",
			Callback = function(selectedStyle)
				CurrentTabStyle = selectedStyle
				Library.Save.TabStyle = selectedStyle
				if type(selfWindow.SetTabStyle) == "function" then
					selfWindow:SetTabStyle(selectedStyle)
				end
				if AutoSaveEnabled then
					saveHubConfig()
				end
			end
		})

		SettingsTab:AddSlider({
			Name = "Background Opacity",
			Desc = "Controls the main window transparency",
			Min = 0,
			Max = 50,
			Increase = 1,
			Default = saved.Opacity or 5,
			Flag = "Settings_Opacity",
			Callback = function(val)
				Library.Save.Opacity = val
				local root = resolveUiRoot()
				local hubFrame = root and root:FindFirstChild("Hub", true)
				if hubFrame and hubFrame:IsA("GuiObject") then
					hubFrame.BackgroundTransparency = val / 100
				end
				if AutoSaveEnabled then
					saveHubConfig()
				end
			end
		})

		SettingsTab:AddSection("Window & Controls")

		SettingsTab:AddToggle({
			Name = "Floating Button (Mobile)",
			Desc = "Show or hide the floating minimize icon on screen",
			Default = (saved.FloatingButton ~= false),
			Flag = "Settings_FloatingBtn",
			Callback = function(state)
				Library.Save.FloatingButton = state
				local root = resolveUiRoot()
				local floatBtn = root and root:FindFirstChild("FloatingMinimizeBtn", true)
				if floatBtn and floatBtn:IsA("GuiObject") then
					floatBtn.Visible = state
				end
				if AutoSaveEnabled then
					saveHubConfig()
				end
			end
		})

		local ToggleKeybindTab = SettingsTab:AddKeybind({
			Title = "Toggle Hub Keybind (PC)",
			Desc = "Press Esc or Backspace to clear",
			Default = ToggleKeybind,
			Flag = "Settings_Keybind",
			Callback = function(keyEnum)
				ToggleKeybind = keyEnum
				Library.Save.Keybind = keyEnum.Name
				if AutoSaveEnabled then
					saveHubConfig()
				end
			end
		})

		SettingsTab:AddButton({
			Name = "Reset Window Position",
			Desc = "Re-centers Nutriex Hub on the screen",
			Callback = function()
				local root = resolveUiRoot()
				local hubFrame = root and root:FindFirstChild("Hub", true)
				if hubFrame and hubFrame:IsA("GuiObject") then
					local size = hubFrame.Size
					hubFrame.Position = UDim2.new(0.5, -size.X.Offset / 2, 0.5, -size.Y.Offset / 2)
				end
			end
		})

		SettingsTab:AddSection("Configuration & Saving")

		SettingsTab:AddToggle({
			Name = "Auto-Save",
			Desc = "Automatically saves theme, scale, opacity, keybind, and tab style",
			Default = AutoSaveEnabled,
			Flag = "Settings_AutoSave",
			Callback = function(state)
				AutoSaveEnabled = state
				Library.Save.AutoSave = state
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
					Options = {
						{ "OK" }
					}
				})
			end
		})

		SettingsTab:AddButton({
			Name = "Reset to Default",
			Desc = "Restores Darker theme, default scale, and tab layout",
			Callback = function()
				selfWindow:Dialog({
					Title = "Reset Settings",
					Text = "Do you want to restore default theme, scale, and tab style?",
					Options = {
						{
							"Confirm",
							function()
								Library.Save = {
									UISize = { 441, 275 },
									TabSize = 135,
									Theme = "Darker",
									TabStyle = "Dock Moblie",
									ScaleValue = 450,
									Opacity = 5,
									FloatingButton = true,
									Keybind = "RightControl",
									AutoSave = true
								}
								if type(Library.SetTheme) == "function" then
									Library:SetTheme("Darker")
								end
								if type(Library.SetScale) == "function" then
									Library:SetScale(450)
								end
								if type(selfWindow.SetTabStyle) == "function" then
									selfWindow:SetTabStyle("Dock Moblie")
								end
								saveHubConfig()

								local root = resolveUiRoot()
								local hubFrame = root and root:FindFirstChild("Hub", true)
								if hubFrame and hubFrame:IsA("GuiObject") then
									hubFrame.BackgroundTransparency = (Library.Save.Opacity or 5) / 100
								end
								local floatBtn = root and root:FindFirstChild("FloatingMinimizeBtn", true)
								if floatBtn and floatBtn:IsA("GuiObject") then
									floatBtn.Visible = (Library.Save.FloatingButton ~= false)
								end

								if ToggleKeybindTab and type(ToggleKeybindTab.Set) == "function" then
									ToggleKeybindTab:Set(Enum.KeyCode.RightControl, true)
								end
								ToggleKeybind = Enum.KeyCode.RightControl
								Library.Save.Keybind = "RightControl"

								AutoSaveEnabled = true
								CurrentTabStyle = "Dock Moblie"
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
								local root = resolveUiRoot()
								local hubFrame = root and root:FindFirstChild("Hub", true)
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
