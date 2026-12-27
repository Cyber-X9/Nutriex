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

local NORMAL_BOTTOM_PADDING = 20
local DENSE_BOTTOM_PADDING = 44
local DENSE_ELEMENT_THRESHOLD = 6
local EXTRA_MARGIN_LIMIT = 24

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

local function normalizeSidebarStyle(style)
	if style == "Sidebar Icon" or style == "Dock Moblie" then
		return "Sidebar Icon"
	end
	if style == "Sidebar Icon + Text" or style == "Dock PC + Text" then
		return "Sidebar Icon + Text"
	end
	return "Sidebar Icon + Text"
end

local function computeTabWidth(title, hasIcon)
	local textBounds = TextService:GetTextSize(tostring(title or "Tab!"), 10, Enum.Font.GothamMedium, Vector2.new(240, 28))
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

	function Window:MakeTab(paste, Configs)
		if type(paste) == "table" then
			Configs = paste
		end
		Configs = Configs or {}

		local rawStyle = (type(state.GetCurrentTabStyle) == "function" and state.GetCurrentTabStyle())
			or (Library.Save and Library.Save.TabStyle)
			or "Sidebar Icon + Text"
		local currentStyle = normalizeSidebarStyle(rawStyle)
		local withText = currentStyle == "Sidebar Icon + Text"

		local TName = Configs[1] or Configs.Title or Configs.Name or "Tab!"
		local TIcon = Configs[2] or Configs.Icon or ""

		if type(Library.GetIcon) == "function" then
			TIcon = Library:GetIcon(TIcon)
		elseif type(redzlib) == "table" and type(redzlib.GetIcon) == "function" then
			TIcon = redzlib:GetIcon(TIcon)
		end

		if type(TIcon) ~= "string" or not TIcon:find("rbxassetid://") or TIcon:gsub("rbxassetid://", ""):len() < 6 then
			TIcon = false
		end

		local hasIcon = TIcon and true or false
		local tabWidth = computeTabWidth(TName, hasIcon)
		local isFirst = not FirstTab

		local initTheme = getThemeColor3("Color Theme", Color3.fromRGB(28, 122, 198))
		local initText = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
		local initSurface = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 34))
		local activeFg = getContrastColor(initTheme, initText)

		local TabSelect = Make("Button", MainScroll, {
			Size = withText and UDim2.new(1, 0, 0, 30) or UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = initSurface,
			BackgroundTransparency = isFirst and 0.35 or 1,
			AutoButtonColor = false,
			ClipsDescendants = false,
			ZIndex = 12
		})
		Make("Corner", TabSelect, UDim.new(0, 8))

		local LabelTitle = InsertTheme(Create("TextLabel", TabSelect, {
			Size = UDim2.new(1, hasIcon and -34 or -22, 1, 0),
			Position = UDim2.fromOffset(hasIcon and 28 or 14, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			Text = TName,
			TextColor3 = initText,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTransparency = isFirst and 0 or 0.35,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Visible = withText,
			ZIndex = 14
		}), "Text")

		local LabelIcon = InsertTheme(Create("ImageLabel", TabSelect, {
			Position = withText and UDim2.new(0, 11, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0),
			Size = withText and UDim2.fromOffset(13, 13) or UDim2.fromOffset(17, 17),
			AnchorPoint = withText and Vector2.new(0, 0.5) or Vector2.new(0.5, 0.5),
			Image = TIcon or "",
			ImageColor3 = isFirst and initTheme or initText,
			BackgroundTransparency = 1,
			ImageTransparency = isFirst and 0 or 0.35,
			Visible = hasIcon,
			ZIndex = 14
		}), "Text")

		-- Indicador lateral clássico da v1 (barra ativa à esquerda)
		local Selected = InsertTheme(Create("Frame", TabSelect, {
			Size = isFirst and UDim2.new(0, 3, 0, 14) or UDim2.new(0, 3, 0, 4),
			Position = UDim2.new(0, 2, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = initTheme,
			BackgroundTransparency = isFirst and 0 or 1,
			ZIndex = 15
		}), "Theme")
		Make("Corner", Selected, UDim.new(0.5, 0))

		local TabPadding = Create("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, NORMAL_BOTTOM_PADDING)
		})

		local TabLayout = Create("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder
		})

		local Container = InsertTheme(Create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			Position = UDim2.new(0, 0, 1, 0),
			AnchorPoint = Vector2.new(0, 1),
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
			Name = ("Container %i [ %s ]"):format(#ContainerList + 1, TName)
		}, {
			TabPadding,
			TabLayout
		}), "ScrollBar")

		local refreshScheduled = false

		local function countDirectElements()
			local count = 0
			for _, child in ipairs(Container:GetChildren()) do
				if child:IsA("GuiObject") and child.Visible then
					count += 1
				end
			end
			return count
		end

		local function refreshCanvasSize()
			if not Container or not Container.Parent then return end

			local elementCount = countDirectElements()
			local targetPad = (elementCount >= DENSE_ELEMENT_THRESHOLD)
				and DENSE_BOTTOM_PADDING
				or NORMAL_BOTTOM_PADDING

			if TabPadding.PaddingBottom.Offset ~= targetPad then
				TabPadding.PaddingBottom = UDim.new(0, targetPad)
			end

			local contentY = TabLayout.AbsoluteContentSize.Y
			local padY = TabPadding.PaddingTop.Offset + targetPad
			local viewH = Container.AbsoluteSize.Y

			if viewH <= 0 or (contentY + padY) <= viewH then
				Container.CanvasSize = UDim2.new(0, 0, 0, 0)
				Container.CanvasPosition = Vector2.zero
			else
				Container.CanvasSize = UDim2.new(0, 0, 0, contentY + padY + EXTRA_MARGIN_LIMIT)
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
		local function bindChildSize(child)
			if child:IsA("GuiObject") and not childSizeConns[child] then
				childSizeConns[child] = child:GetPropertyChangedSignal("Size"):Connect(scheduleCanvasRefresh)
			end
		end

		for _, existing in ipairs(Container:GetChildren()) do
			bindChildSize(existing)
		end

		local layoutConn = TabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(scheduleCanvasRefresh)
		local absSizeConn = Container:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleCanvasRefresh)
		local addedConn = Container.ChildAdded:Connect(function(child)
			bindChildSize(child)
			scheduleCanvasRefresh()
		end)
		local removedConn = Container.ChildRemoved:Connect(function(child)
			if childSizeConns[child] then
				childSizeConns[child]:Disconnect()
				childSizeConns[child] = nil
			end
			scheduleCanvasRefresh()
		end)

		table.insert(ContainerList, Container)
		if isFirst then
			Container.Parent = Containers
			scheduleCanvasRefresh()
		end

		local Tab = {
			Enabled = isFirst,
			Name = TName,
			Cont = Container,
			RefreshCanvas = refreshCanvasSize,
			_State = {
				Container = Container,
				RefreshCanvas = refreshCanvasSize,
			}
		}

		local destroyed = false
		local isHovering = false

		local function applyTabVisual(active, hover)
			if destroyed or not TabSelect or not TabSelect.Parent then return end
			local rawNow = (type(state.GetCurrentTabStyle) == "function" and state.GetCurrentTabStyle()) or currentStyle
			local styleNow = normalizeSidebarStyle(rawNow)
			local showText = styleNow == "Sidebar Icon + Text"

			local themeNow = getThemeColor3("Color Theme", Color3.fromRGB(28, 122, 198))
			local textNow = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
			local surfaceNow = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 34))
			local fgNow = getContrastColor(themeNow, textNow)

			TabSelect.Size = showText and UDim2.new(1, 0, 0, 30) or UDim2.new(1, 0, 0, 36)
			Selected.BackgroundColor3 = themeNow

			if hasIcon then
				LabelIcon.Visible = true
				LabelIcon.AnchorPoint = showText and Vector2.new(0, 0.5) or Vector2.new(0.5, 0.5)
				LabelIcon.Position = showText and UDim2.new(0, 11, 0.5, 0) or UDim2.new(0.5, 0, 0.5, 0)
				LabelIcon.Size = showText and UDim2.fromOffset(13, 13) or UDim2.fromOffset(17, 17)
			end

			if showText then
				LabelTitle.Visible = true
				LabelTitle.Size = UDim2.new(1, hasIcon and -34 or -22, 1, 0)
				LabelTitle.Position = UDim2.fromOffset(hasIcon and 28 or 14, 0)
			else
				LabelTitle.Visible = false
			end

			if active then
				CreateTween({ TabSelect, "BackgroundColor3", surfaceNow, 0.18 })
				CreateTween({ TabSelect, "BackgroundTransparency", 0.25, 0.18 })
				CreateTween({ LabelTitle, "TextColor3", fgNow, 0.2 })
				CreateTween({ LabelTitle, "TextTransparency", 0, 0.2 })
				CreateTween({ LabelIcon, "ImageColor3", themeNow, 0.2 })
				CreateTween({ LabelIcon, "ImageTransparency", 0, 0.2 })
				CreateTween({ Selected, "Size", UDim2.new(0, 3, 0, showText and 14 or 16), 0.25 })
				CreateTween({ Selected, "BackgroundTransparency", 0, 0.25 })
			elseif hover then
				CreateTween({ TabSelect, "BackgroundColor3", surfaceNow, 0.15 })
				CreateTween({ TabSelect, "BackgroundTransparency", 0.55, 0.15 })
				CreateTween({ LabelTitle, "TextColor3", textNow, 0.15 })
				CreateTween({ LabelTitle, "TextTransparency", 0.15, 0.15 })
				CreateTween({ LabelIcon, "ImageColor3", textNow, 0.15 })
				CreateTween({ LabelIcon, "ImageTransparency", 0.15, 0.15 })
				CreateTween({ Selected, "Size", UDim2.new(0, 3, 0, 8), 0.15 })
				CreateTween({ Selected, "BackgroundTransparency", 0.65, 0.15 })
			else
				CreateTween({ TabSelect, "BackgroundTransparency", 1, 0.18 })
				CreateTween({ LabelTitle, "TextColor3", textNow, 0.2 })
				CreateTween({ LabelTitle, "TextTransparency", 0.35, 0.2 })
				CreateTween({ LabelIcon, "ImageColor3", textNow, 0.2 })
				CreateTween({ LabelIcon, "ImageTransparency", 0.35, 0.2 })
				CreateTween({ Selected, "Size", UDim2.new(0, 3, 0, 4), 0.25 })
				CreateTween({ Selected, "BackgroundTransparency", 1, 0.25 })
			end
		end

		local function enableTab()
			if destroyed then return end
			if Container.Parent == Containers and Tab.Enabled then return end

			for _, Frame in ipairs(ContainerList) do
				if Frame:IsA("ScrollingFrame") and Frame ~= Container then
					Frame.Parent = nil
				end
			end

			Container.Parent = Containers
			Container.Size = UDim2.new(1, 0, 1, 120)
			Container.CanvasPosition = Vector2.zero

			for _, tabData in pairs(Library.Tabs) do
				if tabData.Cont ~= Container and tabData.func and type(tabData.func.Disable) == "function" then
					tabData.func:Disable()
				end
			end

			Tab.Enabled = true
			CreateTween({ Container, "Size", UDim2.new(1, 0, 1, 0), 0.28 })
			applyTabVisual(true, false)
			scheduleCanvasRefresh()
			task.delay(0.3, refreshCanvasSize)
		end

		local activatedConn = TabSelect.Activated:Connect(enableTab)
		local enterConn = TabSelect.MouseEnter:Connect(function()
			isHovering = true
			if not Tab.Enabled then applyTabVisual(false, true) end
		end)
		local leaveConn = TabSelect.MouseLeave:Connect(function()
			isHovering = false
			if not Tab.Enabled then applyTabVisual(false, false) end
		end)

		registerThemeRefresher(function()
			applyTabVisual(Tab.Enabled, isHovering and not Tab.Enabled)
		end)

		registerStyleListener(function()
			applyTabVisual(Tab.Enabled, isHovering and not Tab.Enabled)
			if Tab.Enabled then
				scheduleCanvasRefresh()
			end
		end)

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
			Container.Parent = nil
			applyTabVisual(false, false)
		end

		function Tab:Enable()
			enableTab()
		end

		function Tab:Visible(Bool)
			if type(Funcs.ToggleVisible) == "function" then
				Funcs:ToggleVisible(TabSelect, Bool)
			else
				TabSelect.Visible = Bool
			end
			if type(Funcs.ToggleParent) == "function" then
				Funcs:ToggleParent(Container, Bool, Containers)
			else
				Container.Parent = Bool and Containers or nil
			end
			if Bool then
				scheduleCanvasRefresh()
			end
		end

		function Tab:Destroy()
			if destroyed then return end
			destroyed = true

			if layoutConn then layoutConn:Disconnect() end
			if absSizeConn then absSizeConn:Disconnect() end
			if addedConn then addedConn:Disconnect() end
			if removedConn then removedConn:Disconnect() end
			if activatedConn then activatedConn:Disconnect() end
			if enterConn then enterConn:Disconnect() end
			if leaveConn then leaveConn:Disconnect() end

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
			Container:Destroy()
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