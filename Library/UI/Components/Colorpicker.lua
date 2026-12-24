local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local UserInputService = Services.UserInputService or game:GetService("UserInputService")

local Library = ctx.Library or {}
ctx.Library = Library

local Config = ctx.Config or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Flags = Config.Flags or Library.Flags or {}

local Create = Elements.Create
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local GetStr = Elements.GetStr
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

local function getCurrentTheme()
	if type(Themes.GetCurrentTheme) == "function" then
		return Themes.GetCurrentTheme()
	end
	return (Library.Themes and Library.Themes.Darker) or {}
end

local function getThemeColor3(key, fallback)
	if type(Themes.GetThemeColor3) == "function" then
		return Themes.GetThemeColor3(key, fallback)
	end
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if typeof(val) == "Color3" then return val end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then return val.Keypoints[1].Value end
	return fallback
end

local ColorpickerComponent = {}

function ColorpickerComponent.AttachTab(Tab, _)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	function Tab:AddColorPicker(Configs)
		Configs = Configs or {}
		local TitleText = hyperStr(Configs[1] or Configs.Title or Configs.Name or "Color Picker")
		local DefaultColor = Configs.Default or Configs.Color or Configs[2] or Color3.fromRGB(88, 101, 242)
		if typeof(DefaultColor) ~= "Color3" then DefaultColor = Color3.fromRGB(88, 101, 242) end

		local Flag = Configs.Flag
		if Flag and type(Flags) == "table" then
			local f = Flags[Flag]
			if type(f) == "table" and f.R and f.G and f.B then
				DefaultColor = Color3.new(f.R, f.G, f.B)
			elseif typeof(f) == "Color3" then
				DefaultColor = f
			end
		end

		local Callback = Configs.Callback
			or (type(Configs[2]) == "function" and Configs[2])
			or (type(Configs[3]) == "function" and Configs[3])
			or function() end

		local h, s, v = Color3.toHSV(DefaultColor)
		local CurrentColor = DefaultColor
		local Expanded = false
		local ExpandToken = 0
		local LastFire = 0

		local Holder = InsertTheme(Create("Frame", Container, {
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 34)),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ClipsDescendants = true
		}), "Frame")
		Make("Corner", Holder, UDim.new(0, 8))
		local HolderStroke = InsertTheme(Make("Stroke", Holder, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(48, 52, 66)),
			Transparency = 0.65
		}), "Stroke")

		local HeaderBtn = Create("TextButton", Holder, {
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false
		})
		InsertTheme(Create("TextLabel", HeaderBtn, {
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.new(1, -76, 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu,
			Text = TitleText,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd
		}), "Text")

		local Preview = Create("Frame", HeaderBtn, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(42, 20),
			BackgroundColor3 = CurrentColor,
			BorderSizePixel = 0
		})
		Make("Corner", Preview, UDim.new(1, 0))
		InsertTheme(Make("Stroke", Preview, {
			Color = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			Transparency = 0.75
		}), "Text")

		local PickerPanel = Create("Frame", Holder, {
			Position = UDim2.fromOffset(10, 42),
			Size = UDim2.new(1, -20, 0, 118),
			BackgroundTransparency = 1,
			Visible = false
		})

		local SVBox = Create("ImageButton", PickerPanel, {
			Size = UDim2.new(1, -26, 0, 92),
			BackgroundColor3 = Color3.fromHSV(h, 1, 1),
			AutoButtonColor = false,
			BorderSizePixel = 0
		})
		Make("Corner", SVBox, UDim.new(0, 6))

		local SatOverlay = Create("Frame", SVBox, {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0
		})
		Make("Corner", SatOverlay, UDim.new(0, 6))
		Create("UIGradient", SatOverlay, {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1)
			})
		})

		local ValOverlay = Create("Frame", SVBox, {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0
		})
		Make("Corner", ValOverlay, UDim.new(0, 6))
		Create("UIGradient", ValOverlay, {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0)
			})
		})

		local SVCursor = Create("Frame", SVBox, {
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(s, 1 - v),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0
		})
		Make("Corner", SVCursor, UDim.new(1, 0))
		Make("Stroke", SVCursor, { Color = Color3.new(0, 0, 0), Thickness = 1.5 })

		local HueBar = Create("ImageButton", PickerPanel, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 0),
			Size = UDim2.fromOffset(16, 92),
			AutoButtonColor = false,
			BorderSizePixel = 0
		})
		Make("Corner", HueBar, UDim.new(0, 6))
		Create("UIGradient", HueBar, {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0, 1, 1)),
				ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
				ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
				ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.50, 1, 1)),
				ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
				ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
				ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1, 1, 1))
			})
		})

		local HueCursor = Create("Frame", HueBar, {
			Size = UDim2.new(1, 4, 0, 4),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, h, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0
		})
		Make("Corner", HueCursor, UDim.new(1, 0))
		Make("Stroke", HueCursor, { Color = Color3.new(0, 0, 0), Thickness = 1 })

		local HexBox = InsertTheme(Create("TextBox", PickerPanel, {
			Position = UDim2.fromOffset(0, 98),
			Size = UDim2.new(1, -66, 0, 20),
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(18, 18, 22)),
			Font = Enum.Font.Code,
			Text = "#" .. CurrentColor:ToHex():upper(),
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			TextSize = 11,
			ClearTextOnFocus = false
		}), "Frame")
		Make("Corner", HexBox, UDim.new(0, 5))

		local ResetBtn = InsertTheme(Create("TextButton", PickerPanel, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 98),
			Size = UDim2.fromOffset(60, 20),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(42, 44, 54)),
			Font = Enum.Font.Ubuntu,
			Text = "Reset",
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			TextSize = 11,
			AutoButtonColor = false
		}), "Stroke")
		Make("Corner", ResetBtn, UDim.new(0, 5))

		local function applyColor(newColor, fireCb)
			CurrentColor = newColor
			h, s, v = Color3.toHSV(newColor)
			Preview.BackgroundColor3 = newColor
			SVBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			SVCursor.Position = UDim2.fromScale(math.clamp(s, 0, 1), math.clamp(1 - v, 0, 1))
			HueCursor.Position = UDim2.new(0.5, 0, math.clamp(h, 0, 1), 0)
			HexBox.Text = "#" .. newColor:ToHex():upper()

			if Flag and type(Flags) == "table" then
				Flags[Flag] = { R = newColor.R, G = newColor.G, B = newColor.B }
			end
			if fireCb then
				local now = os.clock()
				if now - LastFire >= 0.03 then
					LastFire = now
					task.spawn(Callback, newColor)
				end
			end
		end

		local activeCleanups = {}
		local function bindDrag(box, onUpdate)
			local active = false
			local moveConn, endConn

			local function cleanup()
				active = false
				if moveConn then moveConn:Disconnect() moveConn = nil end
				if endConn then endConn:Disconnect() endConn = nil end
				if Container and Container.Parent then Container.ScrollingEnabled = true end
			end
			table.insert(activeCleanups, cleanup)

			local function updateFromInput(input)
				local absPos, absSize = box.AbsolutePosition, box.AbsoluteSize
				if absSize.X <= 0 or absSize.Y <= 0 then return end
				onUpdate(
					math.clamp((input.Position.X - absPos.X) / absSize.X, 0, 1),
					math.clamp((input.Position.Y - absPos.Y) / absSize.Y, 0, 1)
				)
			end

			box.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				cleanup()
				active = true
				if Container and Container.Parent then Container.ScrollingEnabled = false end
				updateFromInput(input)

				moveConn = UserInputService.InputChanged:Connect(function(moveInput)
					if active and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
						updateFromInput(moveInput)
					end
				end)
				endConn = UserInputService.InputEnded:Connect(function(endInput)
					if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
						cleanup()
						task.spawn(Callback, CurrentColor)
					end
				end)
			end)
		end

		bindDrag(SVBox, function(rx, ry) s = rx; v = 1 - ry; applyColor(Color3.fromHSV(h, s, v), true) end)
		bindDrag(HueBar, function(_, ry) h = ry; applyColor(Color3.fromHSV(h, s, v), true) end)

		HexBox.FocusLost:Connect(function()
			local clean = HexBox.Text:gsub("#", ""):gsub("%s+", "")
			if #clean == 6 then
				local ok, parsed = pcall(Color3.fromHex, clean)
				if ok and typeof(parsed) == "Color3" then
					applyColor(parsed, false)
					task.spawn(Callback, parsed)
					return
				end
			end
			HexBox.Text = "#" .. CurrentColor:ToHex():upper()
		end)

		ResetBtn.Activated:Connect(function()
			applyColor(DefaultColor, false)
			task.spawn(Callback, DefaultColor)
		end)

		HeaderBtn.Activated:Connect(function()
			Expanded = not Expanded
			ExpandToken += 1
			local token = ExpandToken
			if Expanded then
				PickerPanel.Visible = true
				CreateTween({ Holder, "Size", UDim2.new(1, 0, 0, 168), 0.2 })
				CreateTween({ HolderStroke, "Transparency", 0.25, 0.2 })
			else
				CreateTween({ Holder, "Size", UDim2.new(1, 0, 0, 38), 0.2 })
				CreateTween({ HolderStroke, "Transparency", 0.65, 0.2 })
				task.delay(0.21, function()
					if token == ExpandToken and not Expanded and PickerPanel and PickerPanel.Parent then
						PickerPanel.Visible = false
					end
				end)
			end
		end)

		applyColor(CurrentColor, false)

		local Picker = {}
		function Picker:Set(color) if typeof(color) == "Color3" then applyColor(color, true) end end
		function Picker:Get() return CurrentColor end
		function Picker:Destroy()
			ExpandToken += 1
			for _, fn in ipairs(activeCleanups) do fn() end
			Holder:Destroy()
		end
		return Picker
	end
end

ColorpickerComponent.Attach = ColorpickerComponent.AttachTab
return ColorpickerComponent