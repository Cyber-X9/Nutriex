pcall(function()
	local parent = (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
	local old = parent:FindFirstChild("NutriexUI")
	if old then old:Destroy() end
end)

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer and LocalPlayer:GetMouse()

local Theme = {
	Background = Color3.fromRGB(18, 19, 24),
	Surface = Color3.fromRGB(26, 28, 35),
	SurfaceHover = Color3.fromRGB(34, 37, 46),
	InputBg = Color3.fromRGB(15, 16, 20),
	Accent = Color3.fromRGB(117, 164, 206),
	AccentHover = Color3.fromRGB(142, 186, 224),
	AccentDim = Color3.fromRGB(58, 86, 112),
	Text = Color3.fromRGB(240, 243, 248),
	TextMuted = Color3.fromRGB(148, 156, 172),
	Stroke = Color3.fromRGB(255, 255, 255),
	StrokeAlpha = 0.9,
	Corner = UDim.new(0, 8),
	CornerSm = UDim.new(0, 5),
	Font = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

local function addCorner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or Theme.Corner
	c.Parent = inst
	return c
end

local function addStroke(inst, alpha, thickness, color)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Stroke
	s.Transparency = alpha or Theme.StrokeAlpha
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function addPadding(inst, l, r, t, b)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, l or 10)
	p.PaddingRight = UDim.new(0, r or 10)
	p.PaddingTop = UDim.new(0, t or 0)
	p.PaddingBottom = UDim.new(0, b or 0)
	p.Parent = inst
	return p
end

local function resolveParent()
	if type(gethui) == "function" then
		local ok, gui = pcall(gethui)
		if ok and typeof(gui) == "Instance" then return gui end
	end
	return CoreGui
end

local Library = {}

function Library:Window(title)
	local ui = Instance.new("ScreenGui")
	ui.Name = "NutriexUI"
	ui.Parent = resolveParent()
	ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ui.IgnoreGuiInset = true
	ui.ResetOnSpawn = false

	local Main = Instance.new("Frame")
	Main.Name = "Main"
	Main.Parent = ui
	Main.BackgroundColor3 = Theme.Background
	Main.BorderSizePixel = 0
	Main.Position = UDim2.new(0.5, -255, 0.5, -160)
	Main.Size = UDim2.fromOffset(510, 320)
	Main.Active = true
	addCorner(Main, Theme.Corner)
	addStroke(Main, 0.85, 1)

	-- Dragging da janela
	do
		local dragging, dragInput, dragStart, startPos
		Main.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = Main.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		Main.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if input == dragInput and dragging then
				local delta = input.Position - dragStart
				Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)
	end

	-- TopBar
	local Top = Instance.new("Frame")
	Top.Name = "Top"
	Top.Parent = Main
	Top.BackgroundColor3 = Theme.Surface
	Top.BorderSizePixel = 0
	Top.Size = UDim2.new(1, 0, 0, 38)
	addCorner(Top, Theme.Corner)

	local TopSquare = Instance.new("Frame")
	TopSquare.Parent = Top
	TopSquare.BackgroundColor3 = Theme.Surface
	TopSquare.BorderSizePixel = 0
	TopSquare.Position = UDim2.new(0, 0, 1, -8)
	TopSquare.Size = UDim2.new(1, 0, 0, 8)

	local Divider = Instance.new("Frame")
	Divider.Parent = Top
	Divider.BackgroundColor3 = Theme.Stroke
	Divider.BackgroundTransparency = 0.92
	Divider.BorderSizePixel = 0
	Divider.Position = UDim2.new(0, 0, 1, -1)
	Divider.Size = UDim2.new(1, 0, 0, 1)

	local Logo = Instance.new("ImageLabel")
	Logo.Parent = Top
	Logo.AnchorPoint = Vector2.new(0, 0.5)
	Logo.BackgroundTransparency = 1
	Logo.Position = UDim2.new(0, 10, 0.5, 0)
	Logo.Size = UDim2.fromOffset(20, 20)
	Logo.Image = "rbxassetid://7803241868"
	Logo.ImageColor3 = Theme.Accent

	local GameName = Instance.new("TextLabel")
	GameName.Parent = Top
	GameName.AnchorPoint = Vector2.new(0, 0.5)
	GameName.BackgroundTransparency = 1
	GameName.Position = UDim2.new(0, 38, 0.5, 0)
	GameName.Size = UDim2.new(1, -110, 1, 0)
	GameName.Font = Theme.FontBold
	GameName.Text = title or "Nutriex Hub"
	GameName.TextColor3 = Theme.Text
	GameName.TextSize = 14
	GameName.TextXAlignment = Enum.TextXAlignment.Left

	-- Ícone minimizado (mobile/desktop)
	local MinimizedIcon = Instance.new("ImageButton")
	MinimizedIcon.Name = "MinimizedIcon"
	MinimizedIcon.Parent = ui
	MinimizedIcon.AnchorPoint = Vector2.new(1, 1)
	MinimizedIcon.BackgroundColor3 = Theme.Surface
	MinimizedIcon.Position = UDim2.new(1, -20, 1, -20)
	MinimizedIcon.Size = UDim2.fromOffset(44, 44)
	MinimizedIcon.Visible = false
	MinimizedIcon.ZIndex = 10
	MinimizedIcon.Image = "rbxassetid://7803241868"
	MinimizedIcon.ImageColor3 = Theme.Accent
	addCorner(MinimizedIcon, Theme.Corner)
	addStroke(MinimizedIcon, 0.75, 1.2, Theme.Accent)

	do
		local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, false
		MinimizedIcon.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				moved = false
				dragStart = input.Position
				startPos = MinimizedIcon.Position
			end
		end)
		MinimizedIcon.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if input == dragInput and dragging then
				local delta = input.Position - dragStart
				if delta.Magnitude > 6 then moved = true end
				MinimizedIcon.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				if dragging and not moved then
					Main.Visible = true
					MinimizedIcon.Visible = false
				end
				dragging = false
			end
		end)
	end

	local Minimize = Instance.new("ImageButton")
	Minimize.Parent = Top
	Minimize.AnchorPoint = Vector2.new(1, 0.5)
	Minimize.BackgroundTransparency = 1
	Minimize.Position = UDim2.new(1, -38, 0.5, 0)
	Minimize.Size = UDim2.fromOffset(20, 20)
	Minimize.Image = "rbxassetid://7733771811"
	Minimize.ImageColor3 = Theme.TextMuted
	Minimize.MouseButton1Click:Connect(function()
		Main.Visible = false
		MinimizedIcon.Visible = true
	end)

	local Close = Instance.new("ImageButton")
	Close.Parent = Top
	Close.AnchorPoint = Vector2.new(1, 0.5)
	Close.BackgroundTransparency = 1
	Close.Position = UDim2.new(1, -12, 0.5, 0)
	Close.Size = UDim2.fromOffset(20, 20)
	Close.Image = "rbxassetid://7755372427"
	Close.ImageColor3 = Theme.TextMuted
	Close.MouseButton1Click:Connect(function()
		ui:Destroy()
	end)

	-- Sidebar de Tabs
	local Tabs = Instance.new("Frame")
	Tabs.Name = "Tabs"
	Tabs.Parent = Main
	Tabs.BackgroundColor3 = Theme.Surface
	Tabs.BorderSizePixel = 0
	Tabs.Position = UDim2.new(0, 0, 0, 38)
	Tabs.Size = UDim2.new(0, 146, 1, -38)
	addCorner(Tabs, Theme.Corner)

	local TabsContainer = Instance.new("ScrollingFrame")
	TabsContainer.Parent = Tabs
	TabsContainer.BackgroundTransparency = 1
	TabsContainer.BorderSizePixel = 0
	TabsContainer.Size = UDim2.new(1, 0, 1, 0)
	TabsContainer.ScrollBarThickness = 2
	TabsContainer.ScrollBarImageColor3 = Theme.Accent
	addPadding(TabsContainer, 8, 8, 8, 8)

	local TabsList = Instance.new("UIListLayout")
	TabsList.Parent = TabsContainer
	TabsList.SortOrder = Enum.SortOrder.LayoutOrder
	TabsList.Padding = UDim.new(0, 6)
	TabsList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		TabsContainer.CanvasSize = UDim2.fromOffset(0, TabsList.AbsoluteContentSize.Y + 16)
	end)

	-- Área de Páginas
	local Pages = Instance.new("Frame")
	Pages.Name = "Pages"
	Pages.Parent = Main
	Pages.BackgroundTransparency = 1
	Pages.Position = UDim2.new(0, 156, 0, 46)
	Pages.Size = UDim2.new(1, -164, 1, -54)

	-- Resize
	local Resize = Instance.new("ImageButton")
	Resize.Parent = Main
	Resize.AnchorPoint = Vector2.new(1, 1)
	Resize.BackgroundTransparency = 1
	Resize.Position = UDim2.new(1, -4, 1, -4)
	Resize.Size = UDim2.fromOffset(14, 14)
	Resize.ZIndex = 5
	Resize.Image = "rbxassetid://3926307971"
	Resize.ImageColor3 = Theme.AccentDim
	Resize.ImageRectOffset = Vector2.new(204, 364)
	Resize.ImageRectSize = Vector2.fromOffset(36, 36)

	do
		local resizing, resizeStart, startSize = false, nil, nil
		Resize.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				resizing = true
				resizeStart = input.Position
				startSize = Main.Size
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - resizeStart
				Main.Size = UDim2.fromOffset(math.max(440, startSize.X.Offset + delta.X), math.max(260, startSize.Y.Offset + delta.Y))
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				resizing = false
			end
		end)
	end

	local TabFunctions = {}
	local tabButtons = {}

	local function selectTab(button, page)
		for _, child in ipairs(Pages:GetChildren()) do
			if child:IsA("ScrollingFrame") then child.Visible = false end
		end
		page.Visible = true

		for _, entry in ipairs(tabButtons) do
			local active = (entry.button == button)
			TweenService:Create(entry.button, TweenInfo.new(0.18), {
				BackgroundColor3 = active and Theme.AccentDim or Theme.Surface,
				BackgroundTransparency = active and 0.25 or 1,
			}):Play()
			TweenService:Create(entry.label, TweenInfo.new(0.18), {
				TextColor3 = active and Theme.Text or Theme.TextMuted,
			}):Play()
			if entry.icon then
				TweenService:Create(entry.icon, TweenInfo.new(0.18), {
					ImageColor3 = active and Theme.Accent or Theme.TextMuted,
				}):Play()
			end
		end
	end

	function TabFunctions:Tab(tabInfo)
		local title, iconUrl = "Tab", nil
		if type(tabInfo) == "table" then
			title = tabInfo[1] or "Tab"
			iconUrl = tabInfo[2]
		else
			title = tostring(tabInfo or "Tab")
		end

		local TabButton = Instance.new("TextButton")
		TabButton.Parent = TabsContainer
		TabButton.BackgroundColor3 = Theme.Surface
		TabButton.BackgroundTransparency = 1
		TabButton.Size = UDim2.new(1, 0, 0, 34)
		TabButton.AutoButtonColor = false
		TabButton.Text = ""
		addCorner(TabButton, Theme.CornerSm)

		local iconObj = nil
		if iconUrl then
			iconObj = Instance.new("ImageLabel")
			iconObj.Parent = TabButton
			iconObj.AnchorPoint = Vector2.new(0, 0.5)
			iconObj.BackgroundTransparency = 1
			iconObj.Position = UDim2.new(0, 10, 0.5, 0)
			iconObj.Size = UDim2.fromOffset(16, 16)
			iconObj.Image = iconUrl
			iconObj.ImageColor3 = Theme.TextMuted
		end

		local TextLabel = Instance.new("TextLabel")
		TextLabel.Parent = TabButton
		TextLabel.BackgroundTransparency = 1
		TextLabel.Position = iconObj and UDim2.fromOffset(33, 0) or UDim2.fromOffset(12, 0)
		TextLabel.Size = iconObj and UDim2.new(1, -38, 1, 0) or UDim2.new(1, -20, 1, 0)
		TextLabel.Font = Theme.Font
		TextLabel.Text = title
		TextLabel.TextColor3 = Theme.TextMuted
		TextLabel.TextSize = 13
		TextLabel.TextXAlignment = Enum.TextXAlignment.Left
		TextLabel.TextTruncate = Enum.TextTruncate.AtEnd

		local Page = Instance.new("ScrollingFrame")
		Page.Parent = Pages
		Page.Visible = false
		Page.BackgroundTransparency = 1
		Page.BorderSizePixel = 0
		Page.Size = UDim2.new(1, 0, 1, 0)
		Page.ScrollBarThickness = 3
		Page.ScrollBarImageColor3 = Theme.Accent
		addPadding(Page, 2, 6, 2, 8)

		local PageList = Instance.new("UIListLayout")
		PageList.Parent = Page
		PageList.SortOrder = Enum.SortOrder.LayoutOrder
		PageList.Padding = UDim.new(0, 8)
		PageList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			Page.CanvasSize = UDim2.fromOffset(0, PageList.AbsoluteContentSize.Y + 14)
		end)

		table.insert(tabButtons, { button = TabButton, label = TextLabel, icon = iconObj })
		TabButton.MouseButton1Click:Connect(function()
			selectTab(TabButton, Page)
		end)

		if #tabButtons == 1 then
			selectTab(TabButton, Page)
		end

		local Elements = {}

		function Elements:Label(text)
			local Card = Instance.new("Frame")
			Card.Parent = Page
			Card.BackgroundColor3 = Theme.Surface
			Card.Size = UDim2.new(1, 0, 0, 34)
			addCorner(Card, Theme.CornerSm)
			addStroke(Card)

			local lbl = Instance.new("TextLabel")
			lbl.Parent = Card
			lbl.BackgroundTransparency = 1
			lbl.Size = UDim2.new(1, -24, 1, 0)
			lbl.Position = UDim2.fromOffset(12, 0)
			lbl.Font = Theme.Font
			lbl.Text = text or "Label"
			lbl.TextColor3 = Theme.TextMuted
			lbl.TextSize = 13
			lbl.TextXAlignment = Enum.TextXAlignment.Left
		end

		function Elements:Button(text, callback)
			local btn = Instance.new("TextButton")
			btn.Parent = Page
			btn.BackgroundColor3 = Theme.AccentDim
			btn.Size = UDim2.new(1, 0, 0, 36)
			btn.AutoButtonColor = false
			btn.Font = Theme.FontBold
			btn.Text = text or "Button"
			btn.TextColor3 = Theme.Text
			btn.TextSize = 13
			addCorner(btn, Theme.CornerSm)
			addStroke(btn, 0.78, 1, Theme.Accent)

			btn.MouseEnter:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Theme.Accent }):Play()
			end)
			btn.MouseLeave:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = Theme.AccentDim }):Play()
			end)
			btn.MouseButton1Click:Connect(function()
				if type(callback) == "function" then callback() end
			end)
		end

		function Elements:Toggle(text, default, callback)
			local state = not not default

			local row = Instance.new("TextButton")
			row.Parent = Page
			row.BackgroundColor3 = Theme.Surface
			row.Size = UDim2.new(1, 0, 0, 38)
			row.AutoButtonColor = false
			row.Text = ""
			addCorner(row, Theme.CornerSm)
			addStroke(row)

			local lbl = Instance.new("TextLabel")
			lbl.Parent = row
			lbl.BackgroundTransparency = 1
			lbl.Position = UDim2.fromOffset(12, 0)
			lbl.Size = UDim2.new(1, -70, 1, 0)
			lbl.Font = Theme.Font
			lbl.Text = text or "Toggle"
			lbl.TextColor3 = Theme.Text
			lbl.TextSize = 13
			lbl.TextXAlignment = Enum.TextXAlignment.Left

			local pill = Instance.new("Frame")
			pill.Parent = row
			pill.AnchorPoint = Vector2.new(1, 0.5)
			pill.Position = UDim2.new(1, -12, 0.5, 0)
			pill.Size = UDim2.fromOffset(38, 20)
			pill.BackgroundColor3 = state and Theme.Accent or Theme.InputBg
			addCorner(pill, UDim.new(1, 0))
			addStroke(pill, 0.75)

			local knob = Instance.new("Frame")
			knob.Parent = pill
			knob.AnchorPoint = Vector2.new(0, 0.5)
			knob.Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.fromOffset(2, 0)
			knob.Size = UDim2.fromOffset(16, 16)
			knob.BackgroundColor3 = Theme.Text
			addCorner(knob, UDim.new(1, 0))

			local function setState(v, fire)
				state = not not v
				TweenService:Create(pill, TweenInfo.new(0.15), { BackgroundColor3 = state and Theme.Accent or Theme.InputBg }):Play()
				TweenService:Create(knob, TweenInfo.new(0.15), {
					Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.fromOffset(2, 0),
				}):Play()
				if fire and type(callback) == "function" then callback(state) end
			end

			row.MouseButton1Click:Connect(function()
				setState(not state, true)
			end)
		end

		function Elements:Slider(text, min, max, default, callback)
			min = tonumber(min) or 0
			max = tonumber(max) or 100
			if max <= min then max = min + 1 end
			local current = math.clamp(tonumber(default) or min, min, max)

			local card = Instance.new("Frame")
			card.Parent = Page
			card.BackgroundColor3 = Theme.Surface
			card.Size = UDim2.new(1, 0, 0, 52)
			addCorner(card, Theme.CornerSm)
			addStroke(card)

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Parent = card
			titleLbl.BackgroundTransparency = 1
			titleLbl.Position = UDim2.fromOffset(12, 6)
			titleLbl.Size = UDim2.new(1, -80, 0, 20)
			titleLbl.Font = Theme.Font
			titleLbl.Text = text or "Slider"
			titleLbl.TextColor3 = Theme.Text
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left

			local valLbl = Instance.new("TextLabel")
			valLbl.Parent = card
			valLbl.AnchorPoint = Vector2.new(1, 0)
			valLbl.BackgroundTransparency = 1
			valLbl.Position = UDim2.new(1, -12, 0, 6)
			valLbl.Size = UDim2.fromOffset(60, 20)
			valLbl.Font = Theme.FontBold
			valLbl.Text = tostring(current)
			valLbl.TextColor3 = Theme.Accent
			valLbl.TextSize = 13
			valLbl.TextXAlignment = Enum.TextXAlignment.Right

			local track = Instance.new("TextButton")
			track.Parent = card
			track.AnchorPoint = Vector2.new(0.5, 1)
			track.Position = UDim2.new(0.5, 0, 1, -10)
			track.Size = UDim2.new(1, -24, 0, 8)
			track.BackgroundColor3 = Theme.InputBg
			track.AutoButtonColor = false
			track.Text = ""
			addCorner(track, UDim.new(1, 0))

			local fill = Instance.new("Frame")
			fill.Parent = track
			fill.Size = UDim2.fromScale((current - min) / (max - min), 1)
			fill.BackgroundColor3 = Theme.Accent
			addCorner(fill, UDim.new(1, 0))

			local dragging = false
			local function applyFromX(px)
				local ratio = math.clamp((px - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
				local val = math.floor(min + ratio * (max - min) + 0.5)
				current = val
				valLbl.Text = tostring(val)
				TweenService:Create(fill, TweenInfo.new(0.08), { Size = UDim2.fromScale((val - min) / (max - min), 1) }):Play()
				if type(callback) == "function" then callback(val) end
			end

			track.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					applyFromX(input.Position.X)
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					applyFromX(input.Position.X)
				end
			end)
		end

		function Elements:Keybind(text, defaultKey, callback)
			local key = defaultKey or Enum.KeyCode.RightShift
			local listening = false
			local listenConn

			local row = Instance.new("TextButton")
			row.Parent = Page
			row.BackgroundColor3 = Theme.Surface
			row.Size = UDim2.new(1, 0, 0, 38)
			row.AutoButtonColor = false
			row.Text = ""
			addCorner(row, Theme.CornerSm)
			addStroke(row)

			local lbl = Instance.new("TextLabel")
			lbl.Parent = row
			lbl.BackgroundTransparency = 1
			lbl.Position = UDim2.fromOffset(12, 0)
			lbl.Size = UDim2.new(1, -110, 1, 0)
			lbl.Font = Theme.Font
			lbl.Text = text or "Keybind"
			lbl.TextColor3 = Theme.Text
			lbl.TextSize = 13
			lbl.TextXAlignment = Enum.TextXAlignment.Left

			local badge = Instance.new("TextLabel")
			badge.Parent = row
			badge.AnchorPoint = Vector2.new(1, 0.5)
			badge.Position = UDim2.new(1, -10, 0.5, 0)
			badge.Size = UDim2.fromOffset(86, 24)
			badge.BackgroundColor3 = Theme.InputBg
			badge.Font = Theme.Font
			badge.Text = key.Name
			badge.TextColor3 = Theme.Accent
			badge.TextSize = 12
			addCorner(badge, Theme.CornerSm)
			addStroke(badge, 0.85)

			row.MouseButton1Click:Connect(function()
				if listening then return end
				listening = true
				badge.Text = "..."
				if listenConn then listenConn:Disconnect() end
				listenConn = UserInputService.InputBegan:Connect(function(input, gp)
					if gp then return end
					if input.UserInputType == Enum.UserInputType.Keyboard then
						key = input.KeyCode
						badge.Text = key.Name
						listening = false
						listenConn:Disconnect()
						listenConn = nil
					end
				end)
			end)

			UserInputService.InputBegan:Connect(function(input, gp)
				if not gp and not listening and input.KeyCode == key and type(callback) == "function" then
					callback(key)
				end
			end)
		end

		function Elements:InputBox(text, placeholder, callback)
			local card = Instance.new("Frame")
			card.Parent = Page
			card.BackgroundColor3 = Theme.Surface
			card.Size = UDim2.new(1, 0, 0, 56)
			addCorner(card, Theme.CornerSm)
			addStroke(card)

			local lbl = Instance.new("TextLabel")
			lbl.Parent = card
			lbl.BackgroundTransparency = 1
			lbl.Position = UDim2.fromOffset(12, 6)
			lbl.Size = UDim2.new(1, -24, 0, 18)
			lbl.Font = Theme.Font
			lbl.Text = text or "Input"
			lbl.TextColor3 = Theme.Text
			lbl.TextSize = 13
			lbl.TextXAlignment = Enum.TextXAlignment.Left

			local box = Instance.new("TextBox")
			box.Parent = card
			box.Position = UDim2.fromOffset(12, 26)
			box.Size = UDim2.new(1, -24, 0, 22)
			box.BackgroundColor3 = Theme.InputBg
			box.Font = Theme.Font
			box.PlaceholderText = placeholder or "Type here..."
			box.PlaceholderColor3 = Theme.TextMuted
			box.Text = ""
			box.TextColor3 = Theme.Text
			box.TextSize = 12
			box.ClearTextOnFocus = false
			addCorner(box, Theme.CornerSm)
			addPadding(box, 8, 8, 0, 0)

			box.FocusLost:Connect(function(enterPressed)
				if enterPressed and type(callback) == "function" then
					callback(box.Text)
				end
			end)
		end

		function Elements:Dropdown(text, options, callback, multiSelect)
			multiSelect = not not multiSelect
			options = options or {}

			local container = Instance.new("Frame")
			container.Parent = Page
			container.BackgroundTransparency = 1
			container.ClipsDescendants = true
			container.Size = UDim2.new(1, 0, 0, 38)

			local header = Instance.new("TextButton")
			header.Parent = container
			header.BackgroundColor3 = Theme.Surface
			header.Size = UDim2.new(1, 0, 0, 38)
			header.AutoButtonColor = false
			header.Text = ""
			addCorner(header, Theme.CornerSm)
			addStroke(header)

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Parent = header
			titleLbl.BackgroundTransparency = 1
			titleLbl.Position = UDim2.fromOffset(12, 0)
			titleLbl.Size = UDim2.new(1, -44, 1, 0)
			titleLbl.Font = Theme.Font
			titleLbl.Text = text or "Dropdown"
			titleLbl.TextColor3 = Theme.Text
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

			local arrow = Instance.new("ImageLabel")
			arrow.Parent = header
			arrow.AnchorPoint = Vector2.new(1, 0.5)
			arrow.BackgroundTransparency = 1
			arrow.Position = UDim2.new(1, -10, 0.5, 0)
			arrow.Size = UDim2.fromOffset(18, 18)
			arrow.Image = "rbxassetid://3926307971"
			arrow.ImageColor3 = Theme.Accent
			arrow.ImageRectOffset = Vector2.new(324, 524)
			arrow.ImageRectSize = Vector2.fromOffset(36, 36)

			local holder = Instance.new("Frame")
			holder.Parent = container
			holder.Position = UDim2.fromOffset(0, 44)
			holder.Size = UDim2.new(1, 0, 0, 0)
			holder.BackgroundColor3 = Theme.Surface
			addCorner(holder, Theme.CornerSm)
			addStroke(holder)
			addPadding(holder, 8, 8, 8, 8)

			local list = Instance.new("UIListLayout")
			list.Parent = holder
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Padding = UDim.new(0, 5)

			local open = false
			local selected = {}

			local function refreshTitle()
				if multiSelect then
					local items = {}
					for k in pairs(selected) do table.insert(items, k) end
					titleLbl.Text = (#items > 0) and (text .. ": " .. table.concat(items, ", ")) or text
				end
			end

			local function setOpen(v)
				open = v
				local targetH = open and (list.AbsoluteContentSize.Y + 16) or 0
				TweenService:Create(holder, TweenInfo.new(0.16), { Size = UDim2.new(1, 0, 0, targetH) }):Play()
				TweenService:Create(container, TweenInfo.new(0.16), { Size = UDim2.new(1, 0, 0, open and (44 + targetH) or 38) }):Play()
				TweenService:Create(arrow, TweenInfo.new(0.16), { Rotation = open and 180 or 0 }):Play()
			end

			local function rebuild(opts)
				for _, child in ipairs(holder:GetChildren()) do
					if child:IsA("TextButton") then child:Destroy() end
				end
				selected = {}
				titleLbl.Text = text

				for _, opt in ipairs(opts or {}) do
					local optBtn = Instance.new("TextButton")
					optBtn.Parent = holder
					optBtn.Size = UDim2.new(1, 0, 0, 30)
					optBtn.BackgroundColor3 = Theme.InputBg
					optBtn.AutoButtonColor = false
					optBtn.Font = Theme.Font
					optBtn.Text = tostring(opt)
					optBtn.TextColor3 = Theme.Text
					optBtn.TextSize = 12
					addCorner(optBtn, Theme.CornerSm)

					optBtn.MouseButton1Click:Connect(function()
						if multiSelect then
							selected[opt] = not selected[opt] or nil
							optBtn.BackgroundColor3 = selected[opt] and Theme.AccentDim or Theme.InputBg
							refreshTitle()
							local listOut = {}
							for k in pairs(selected) do table.insert(listOut, k) end
							if type(callback) == "function" then callback(listOut) end
						else
							titleLbl.Text = text .. ": " .. tostring(opt)
							setOpen(false)
							if type(callback) == "function" then callback(opt) end
						end
					end)
				end
			end

			rebuild(options)

			list:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
				if open then setOpen(true) end
			end)

			header.MouseButton1Click:Connect(function()
				setOpen(not open)
			end)

			return {
				Refresh = function(_, newOptions)
					rebuild(newOptions)
					setOpen(false)
				end,
			}
		end

		return Elements
	end

	return TabFunctions
end

return Library