local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TextService = Services.TextService or game:GetService("TextService")

local Library = ctx.Library or {}
ctx.Library = Library
Library.Tabs = Library.Tabs or {}

local Config = ctx.Config or {}
local Signals = ctx.Signals or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Funcs = Signals.Funcs or {}
local Create = Elements.Create
local Make = Elements.Make
local CreateTween = Elements.CreateTween
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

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
	if typeof(val) == "Color3" then
		return val
	end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then
		return val.Keypoints[1].Value
	end
	return fallback
end

local function computeTabWidth(title, hasIcon)
	local textBounds = TextService:GetTextSize(tostring(title or "Tab!"), 10, Enum.Font.Ubuntu, Vector2.new(240, 28))
	return math.clamp((hasIcon and 38 or 24) + textBounds.X + 16, 76, 152)
end

local function attachTabApi(Window)
	if type(Window) ~= "table" then return end

	local state = Window._State or {}
	local MainScroll = state.MainScroll
	local Containers = state.Containers
	local ContainerList = state.ContainerList or {}
	local TabEntries = state.TabEntries or {}
	local registerThemeRefresher = state.RegisterThemeRefresher or function() end
	local registerStyleListener = state.RegisterStyleListener or function() end
	local getContrastColor = state.GetContrastColor or function(_, fallback) return fallback end

	local FirstTab = false

	function Window:SelectTab(tabSelect)
		if type(tabSelect) == "number" and Library.Tabs[tabSelect] then
			local entry = Library.Tabs[tabSelect]
			if entry.func and type(entry.func.Enable) == "function" then
				entry.func:Enable()
			end
			return
		end
		for _, tabData in pairs(Library.Tabs) do
			if tabSelect and tabData.Cont == tabSelect.Cont and tabData.func and type(tabData.func.Enable) == "function" then
				tabData.func:Enable()
				return
			end
		end
	end

	function Window:MakeTab(paste, configs)
		if type(paste) == "table" then
			configs = paste
		end
		configs = configs or {}

		local currentStyle = (type(state.GetCurrentTabStyle) == "function" and state.GetCurrentTabStyle())
			or (Library.Save and Library.Save.TabStyle)
			or "Dock Moblie"

		local TName = configs[1] or configs.Title or configs.Name or "Tab!"
		local TIcon = configs[2] or configs.Icon or ""

		if type(Library.GetIcon) == "function" then
			TIcon = Library:GetIcon(TIcon)
		end

		if type(TIcon) ~= "string" or not TIcon:find("rbxassetid://") or TIcon:gsub("rbxassetid://", ""):len() < 6 then
			TIcon = false
		end

		local hasIcon = TIcon and true or false
		local tabWidth = computeTabWidth(TName, hasIcon)

		local isFirst = not FirstTab
		local withText = currentStyle == "Dock PC + Text"
		local initTheme = getThemeColor3("Color Theme", Color3.fromRGB(28, 122, 198))
		local initText = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
		local activeFg = getContrastColor(initTheme, initText)

		local TabSelect = Make("Button", MainScroll, {
			Size = withText and UDim2.new(0, tabWidth, 0, 30) or UDim2.new(0, 44, 0, 28),
			BackgroundColor3 = initTheme,
			BackgroundTransparency = isFirst and 0.06 or 1,
			ClipsDescendants = false,
			AutoButtonColor = false,
			ZIndex = 12
		})
		Make("Corner", TabSelect, UDim.new(0, 11))

		local TabStroke = InsertTheme(Create("UIStroke", TabSelect, {
			Color = initTheme,
			Thickness = 1,
			Transparency = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		}), "Theme")

		local LabelIcon = InsertTheme(Create("ImageLabel", TabSelect, {
			Position = withText and UDim2.new(0, 9, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0),
			Size = withText and UDim2.fromOffset(14, 14) or UDim2.fromOffset(16, 16),
			AnchorPoint = withText and Vector2.new(0, 0.5) or Vector2.new(0.5, 0.5),
			Image = TIcon or "",
			BackgroundTransparency = 1,
			ImageTransparency = isFirst and 0 or 0.35,
			ImageColor3 = isFirst and activeFg or initText,
			Visible = hasIcon,
			ZIndex = 14
		}), "Text")

		local LabelTitle = InsertTheme(Create("TextLabel", TabSelect, {
			Size = hasIcon and UDim2.new(1, -34, 1, 0) or UDim2.new(1, -20, 1, 0),
			Position = UDim2.fromOffset(hasIcon and 27 or 10, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Ubuntu,
			Text = TName,
			TextColor3 = isFirst and activeFg or initText,
			TextSize = 10,
			TextXAlignment = hasIcon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,
			TextTransparency = isFirst and 0 or 0.45,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Visible = withText,
			ZIndex = 14
		}), "Text")

		local Selected = Create("Frame", TabSelect, {
			Visible = false,
			Size = UDim2.new(0, 0, 0, 0)
		})

		local TabPadding = Create("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 8),
			PaddingBottom = UDim.new(0, 20)
		})

		local TabLayout = Create("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder
		})

		local safeName = TName:gsub("[%s%W]+", "_")

		local FadeHolder = Create("CanvasGroup", {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			GroupTransparency = isFirst and 0 or 1,
			Name = ("TabFade_%s"):format(safeName)
		})

		local Container = InsertTheme(Create("ScrollingFrame", FadeHolder, {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromOffset(0, 0),
			ScrollBarThickness = 2,
			ScrollingEnabled = true,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			BackgroundTransparency = 1,
			ScrollBarImageTransparency = 0.25,
			ScrollBarImageColor3 = initTheme,
			AutomaticCanvasSize = Enum.AutomaticSize.None,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ClipsDescendants = true,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			Name = ("Container_%s"):format(safeName)
		}, {
			TabPadding,
			TabLayout
		}), "ScrollBar")

		local refreshScheduled = false
		local function refreshCanvasSize()
			if not Container or not Container.Parent then return end

			local layoutY = TabLayout.AbsoluteContentSize.Y
			local maxBottomY = layoutY

			for _, desc in ipairs(Container:GetDescendants()) do
				if desc:IsA("GuiObject") and desc.Visible then
					local relTop = desc.AbsolutePosition.Y - Container.AbsolutePosition.Y + Container.CanvasPosition.Y
					local bottom = relTop + desc.AbsoluteSize.Y
					if bottom > maxBottomY then
						maxBottomY = bottom
					end
				end
			end

			local contentY = math.max(layoutY, maxBottomY)
			local padY = TabPadding.PaddingTop.Offset + TabPadding.PaddingBottom.Offset
			local viewH = Container.AbsoluteSize.Y

			-- Só ativa scroll quando há overflow real, evitando barra grande em abas curtas.
			if viewH <= 0 or (contentY + TabPadding.PaddingTop.Offset + 4) <= viewH then
				Container.CanvasSize = UDim2.new(0, 0, 0, 0)
				Container.CanvasPosition = Vector2.zero
			else
				Container.CanvasSize = UDim2.new(0, 0, 0, contentY + padY + 14)
			end
		end

		local function scheduleCanvasRefresh()
			if refreshScheduled then return end
			refreshScheduled = true
			task.defer(function()
				refreshScheduled = false
				refreshCanvasSize()
			end)
		end

		local childSizeConns = {}
		local function bindDescendantSize(inst)
			if inst:IsA("GuiObject") and not childSizeConns[inst] then
				childSizeConns[inst] = inst:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleCanvasRefresh)
			elseif inst:IsA("UIListLayout") and not childSizeConns[inst] then
				childSizeConns[inst] = inst:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(scheduleCanvasRefresh)
			end
		end

		for _, existing in ipairs(Container:GetDescendants()) do
			bindDescendantSize(existing)
		end

		local layoutConn = TabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(scheduleCanvasRefresh)
		local absSizeConn = Container:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleCanvasRefresh)
		local addedConn = Container.DescendantAdded:Connect(function(desc)
			bindDescendantSize(desc)
			scheduleCanvasRefresh()
		end)
		local removedConn = Container.DescendantRemoving:Connect(function(desc)
			if childSizeConns[desc] then
				childSizeConns[desc]:Disconnect()
				childSizeConns[desc] = nil
			end
			scheduleCanvasRefresh()
		end)

		table.insert(ContainerList, Container)
		if isFirst then
			FadeHolder.Parent = Containers
			scheduleCanvasRefresh()
		end

		local Tab = {
			Enabled = isFirst,
			Name = TName,
			Cont = Container,
			Holder = FadeHolder,
			RefreshCanvas = refreshCanvasSize,
			_State = {
				Container = Container,
				FadeHolder = FadeHolder,
				RefreshCanvas = refreshCanvasSize,
			}
		}

		local SwitchToken = 0
		local LastSwitch = 0
		local isHovering = false
		local destroyed = false

		local function applyTabVisual(active, hover)
			if destroyed or not TabSelect or not TabSelect.Parent then return end
			local styleNow = (type(state.GetCurrentTabStyle) == "function" and state.GetCurrentTabStyle()) or currentStyle
			local showText = styleNow == "Dock PC + Text"
			local currentTheme = getThemeColor3("Color Theme", Color3.fromRGB(28, 122, 198))
			local currentText = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
			local currentSurface = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 34))
			local activeFgColor = getContrastColor(currentTheme, currentText)

			Selected.Visible = false
			CreateTween({ TabStroke, "Transparency", 1, 0.14 })

			if active then
				CreateTween({ TabSelect, "BackgroundColor3", currentTheme, 0.16 })
				CreateTween({ TabSelect, "BackgroundTransparency", 0.06, 0.16 })
				if hasIcon then
					LabelIcon.Visible = true
					CreateTween({ LabelIcon, "ImageColor3", activeFgColor, 0.14 })
					CreateTween({ LabelIcon, "ImageTransparency", 0, 0.14 })
				end
				if showText then
					LabelTitle.Visible = true
					CreateTween({ LabelTitle, "TextColor3", activeFgColor, 0.14 })
					CreateTween({ LabelTitle, "TextTransparency", 0, 0.14 })
				else
					LabelTitle.Visible = false
				end
			elseif hover then
				CreateTween({ TabSelect, "BackgroundColor3", currentSurface, 0.14 })
				CreateTween({ TabSelect, "BackgroundTransparency", 0.45, 0.14 })
				if hasIcon then
					LabelIcon.Visible = true
					CreateTween({ LabelIcon, "ImageColor3", currentText, 0.14 })
					CreateTween({ LabelIcon, "ImageTransparency", 0.15, 0.14 })
				end
				if showText then
					LabelTitle.Visible = true
					CreateTween({ LabelTitle, "TextColor3", currentText, 0.14 })
					CreateTween({ LabelTitle, "TextTransparency", 0.18, 0.14 })
				else
					LabelTitle.Visible = false
				end
			else
				CreateTween({ TabSelect, "BackgroundTransparency", 1, 0.14 })
				if hasIcon then
					LabelIcon.Visible = true
					CreateTween({ LabelIcon, "ImageColor3", currentText, 0.14 })
					CreateTween({ LabelIcon, "ImageTransparency", 0.35, 0.14 })
				end
				if showText then
					LabelTitle.Visible = true
					CreateTween({ LabelTitle, "TextColor3", currentText, 0.14 })
					CreateTween({ LabelTitle, "TextTransparency", 0.45, 0.14 })
				else
					LabelTitle.Visible = false
				end
			end
		end

		registerThemeRefresher(function()
			if destroyed or not TabSelect or not TabSelect.Parent then return end
			applyTabVisual(Tab.Enabled, isHovering and not Tab.Enabled)
		end)

		registerStyleListener(function()
			if destroyed or not TabSelect or not TabSelect.Parent then return end
			applyTabVisual(Tab.Enabled, isHovering and not Tab.Enabled)
			if Tab.Enabled then
				scheduleCanvasRefresh()
			end
		end)

		local enterConn = TabSelect.MouseEnter:Connect(function()
			isHovering = true
			if not Tab.Enabled then applyTabVisual(false, true) end
		end)
		local leaveConn = TabSelect.MouseLeave:Connect(function()
			isHovering = false
			if not Tab.Enabled then applyTabVisual(false, false) end
		end)

		local function pulseCanvasRefresh(token)
			for i = 1, 4 do
				task.delay(i * 0.06, function()
					if not destroyed and token == SwitchToken and Tab.Enabled then
						refreshCanvasSize()
					end
				end)
			end
		end

		local function enableTab()
			if destroyed then return end
			local now = os.clock()
			if now - LastSwitch < 0.08 then return end
			if FadeHolder.Parent == Containers and Tab.Enabled and FadeHolder.GroupTransparency <= 0.05 then return end
			LastSwitch = now

			SwitchToken += 1
			local currentToken = SwitchToken

			for _, tabData in ipairs(Library.Tabs) do
				if tabData.Cont ~= Container and tabData.func and type(tabData.func.Disable) == "function" then
					tabData.func:Disable()
				end
			end

			Tab.Enabled = true
			FadeHolder.Parent = Containers
			Container.CanvasPosition = Vector2.new(0, 0)
			FadeHolder.GroupTransparency = 1
			FadeHolder.Position = UDim2.fromOffset(0, 0)

			applyTabVisual(true, false)
			CreateTween({ FadeHolder, "GroupTransparency", 0, 0.20 })

			scheduleCanvasRefresh()
			pulseCanvasRefresh(currentToken)
		end

		local activatedConn = TabSelect.Activated:Connect(enableTab)
		FirstTab = true

		local registryEntry = {
			TabInfo = { Name = TName, Icon = TIcon },
			func = Tab,
			Cont = Container
		}
		table.insert(Library.Tabs, registryEntry)

		local tabEntry = {
			Tab = Tab,
			TabSelect = TabSelect,
			LabelIcon = LabelIcon,
			LabelTitle = LabelTitle,
			Selected = Selected,
			HasIcon = hasIcon,
			DefaultWidth = tabWidth
		}
		table.insert(TabEntries, tabEntry)

		applyTabVisual(Tab.Enabled, false)
		scheduleCanvasRefresh()

		function Tab:Disable()
			self.Enabled = false
			SwitchToken += 1
			local currentToken = SwitchToken
			applyTabVisual(false, false)

			if FadeHolder.Parent == Containers then
				CreateTween({ FadeHolder, "GroupTransparency", 1, 0.14 })
			end

			task.delay(0.16, function()
				if not destroyed and currentToken == SwitchToken and not self.Enabled and FadeHolder.Parent == Containers then
					FadeHolder.Parent = nil
					FadeHolder.Position = UDim2.fromOffset(0, 0)
				end
			end)
		end

		function Tab:Enable()
			enableTab()
		end

		function Tab:SetTitle(newTitle)
			if type(newTitle) == "string" then
				TName = newTitle
				Tab.Name = TName
				registryEntry.TabInfo.Name = TName
				LabelTitle.Text = TName
				tabEntry.DefaultWidth = computeTabWidth(TName, hasIcon)
				local updatedName = TName:gsub("[%s%W]+", "_")
				Container.Name = ("Container_%s"):format(updatedName)
				FadeHolder.Name = ("TabFade_%s"):format(updatedName)
				if type(state.UpdateLayout) == "function" then
					task.defer(state.UpdateLayout)
				end
			end
		end

		function Tab:Visible(bool)
			if type(Funcs.ToggleVisible) == "function" then
				Funcs:ToggleVisible(TabSelect, bool)
			else
				TabSelect.Visible = bool
			end
			if type(Funcs.ToggleParent) == "function" then
				Funcs:ToggleParent(FadeHolder, bool, Containers)
			elseif not bool then
				FadeHolder.Parent = nil
			else
				FadeHolder.Parent = Containers
				FadeHolder.GroupTransparency = 0
			end
			if bool then
				scheduleCanvasRefresh()
			end
		end

		function Tab:Destroy()
			if destroyed then return end
			destroyed = true
			SwitchToken += 1

			if layoutConn then layoutConn:Disconnect() end
			if absSizeConn then absSizeConn:Disconnect() end
			if addedConn then addedConn:Disconnect() end
			if removedConn then removedConn:Disconnect() end
			if enterConn then enterConn:Disconnect() end
			if leaveConn then leaveConn:Disconnect() end
			if activatedConn then activatedConn:Disconnect() end

			for child, conn in pairs(childSizeConns) do
				conn:Disconnect()
				childSizeConns[child] = nil
			end
			for i, c in ipairs(ContainerList) do
				if c == Container then table.remove(ContainerList, i) break end
			end
			for i, entry in ipairs(TabEntries) do
				if entry == tabEntry then table.remove(TabEntries, i) break end
			end
			for i = #Library.Tabs, 1, -1 do
				if Library.Tabs[i] == registryEntry then
					table.remove(Library.Tabs, i)
					break
				end
			end

			TabSelect:Destroy()
			FadeHolder:Destroy()
		end

		if type(ctx.OnTabCreated) == "function" then
			pcall(ctx.OnTabCreated, Tab, Window, ctx)
		end

		return Tab
	end
end

local prevHook = ctx.OnWindowCreated
ctx.OnWindowCreated = function(Window, context)
	attachTabApi(Window)
	if type(prevHook) == "function" then
		prevHook(Window, context)
	end
end

ctx.Tab = { Attach = attachTabApi }
return ctx.Tab