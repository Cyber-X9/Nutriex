local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")

local Library = ctx.Library or {}
ctx.Library = Library

local Signals = ctx.Signals or {}
local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Funcs = Signals.Funcs or {}

local Create = Elements.Create
local Make = Elements.Make
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

local function ensureHyperScale(inst, defaultScale)
	local scale = inst:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Scale = defaultScale or 1
		scale.Parent = inst
	end
	return scale
end

local function getCurrentTheme()
	if type(Themes.GetCurrentTheme) == "function" then
		return Themes.GetCurrentTheme()
	end
	return (Library.Themes and Library.Themes.Darker) or {}
end

local function getThemeValue(key, fallback)
	local theme = getCurrentTheme()
	local val = theme and theme[key]
	if val ~= nil then return val end
	return fallback
end

local function getThemeColor3(key, fallback)
	if type(Themes.GetThemeColor3) == "function" then
		return Themes.GetThemeColor3(key, fallback)
	end
	local val = getThemeValue(key, fallback)
	if typeof(val) == "Color3" then return val end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then return val.Keypoints[1].Value end
	return fallback
end

local function getThemeSequence(key, fallback)
	if type(Themes.GetThemeSequence) == "function" then
		return Themes.GetThemeSequence(key, fallback)
	end
	local val = getThemeValue(key, fallback)
	if typeof(val) == "ColorSequence" then return val end
	if typeof(val) == "Color3" then return ColorSequence.new(val) end
	return ColorSequence.new(fallback or Color3.fromRGB(20, 20, 20))
end

local DiscordInviteComponent = {}

function DiscordInviteComponent.AttachTab(Tab, _)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	function Tab:AddDiscordInvite(Configs)
		Configs = Configs or {}
		local TitleText = Configs[1] or Configs.Name or Configs.Title or "CyberX"
		local Greeting = Configs.Greeting or Configs.Subtitle or "Welcome"
		local Desc = Configs.Desc or Configs.Description or ""
		local Logo = Configs[2] or Configs.Logo or "rbxassetid://10723041280"
		local Invite = Configs[3] or Configs.Invite or "https://discord.gg/"
		local ShowButton = Configs.ShowButton ~= false

		local TweenFast = TweenInfo.new(0.20, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		local TweenSpring = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

		local InviteHolder = Create("Frame", Container, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Name = "DiscordInviteOption",
			BackgroundTransparency = 1
		})

		local OuterFrame = InsertTheme(Create("Frame", InviteHolder, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(10, 10, 10)),
			BackgroundTransparency = 0.04,
			BorderSizePixel = 0
		}), "Frame")
		Make("Corner", OuterFrame, UDim.new(0, 16))
		local OuterStroke = InsertTheme(Create("UIStroke", OuterFrame, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(32, 32, 32)),
			Transparency = 0.25,
			Thickness = 1.2
		}), "Stroke")
		Create("UIPadding", OuterFrame, {
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 4)
		})

		local FrameHolder = InsertTheme(Create("Frame", OuterFrame, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(18, 18, 18)),
			BackgroundTransparency = 0.05,
			ClipsDescendants = false
		}), "Frame")
		Make("Corner", FrameHolder, UDim.new(0, 13))

		InsertTheme(Create("UIGradient", FrameHolder, {
			Color = getThemeSequence("Color Hub 1", Color3.fromRGB(255, 255, 255)),
			Rotation = 18
		}), "Gradient")

		local Stroke = InsertTheme(Create("UIStroke", FrameHolder, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)),
			Transparency = 0.3,
			Thickness = 1
		}), "Stroke")

		Create("ImageLabel", FrameHolder, {
			Name = "Shadow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.55),
			Size = UDim2.new(1, 14, 1, 14),
			BackgroundTransparency = 1,
			Image = "rbxassetid://6015897843",
			ImageColor3 = Color3.fromRGB(0, 0, 0),
			ImageTransparency = 0.55,
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(49, 49, 499, 499),
			ZIndex = 0
		})
		Create("UIPadding", FrameHolder, {
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14)
		})

		local ContentStack = Create("Frame", FrameHolder, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			ZIndex = 2
		})
		Create("UIListLayout", ContentStack, {
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder
		})

		local HeaderFrame = Create("Frame", ContentStack, {
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			ZIndex = 2
		})
		local ImageLabel = InsertTheme(Create("ImageLabel", HeaderFrame, {
			Size = UDim2.fromOffset(56, 56),
			Position = UDim2.fromOffset(0, 0),
			Image = Logo ~= "" and Logo or "rbxassetid://10723041280",
			ImageColor3 = Color3.new(1, 1, 1),
			ImageTransparency = 0,
			BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(24, 24, 24)),
			BackgroundTransparency = 0.1,
			ZIndex = 2
		}), "Frame")
		ImageLabel:SetAttribute("KeepImageColor", true)

		Make("Corner", ImageLabel, UDim.new(0, 12))
		local LogoStroke = InsertTheme(Create("UIStroke", ImageLabel, {
			Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)),
			Transparency = 0.35,
			Thickness = 1
		}), "Stroke")

		local TextColumn = Create("Frame", HeaderFrame, {
			Size = UDim2.new(1, -70, 1, 0),
			Position = UDim2.fromOffset(70, 0),
			BackgroundTransparency = 1,
			ZIndex = 2
		})
		InsertTheme(Create("TextLabel", TextColumn, {
			Size = UDim2.new(1, 0, 0, 20),
			Position = UDim2.fromOffset(0, 2),
			Font = Enum.Font.Gotham,
			TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(140, 140, 140)),
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			TextSize = 15,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = Greeting,
			ZIndex = 2
		}), "DarkText")
		InsertTheme(Create("TextLabel", TextColumn, {
			Size = UDim2.new(1, 0, 0, 28),
			Position = UDim2.fromOffset(0, 23),
			Font = Enum.Font.GothamMedium,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			TextSize = 24,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = TitleText,
			ZIndex = 2
		}), "Text")

		if Desc ~= "" then
			InsertTheme(Create("TextLabel", ContentStack, {
				Size = UDim2.new(1, 0, 0, 16),
				Font = Enum.Font.Gotham,
				TextColor3 = getThemeColor3("Color Dark Text", Color3.fromRGB(140, 140, 140)),
				TextXAlignment = Enum.TextXAlignment.Left,
				BackgroundTransparency = 1,
				TextSize = 11,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Text = Desc,
				LayoutOrder = 2,
				ZIndex = 2
			}), "DarkText")
		end

		if ShowButton then
			local JoinButton = InsertTheme(Create("TextButton", ContentStack, {
				Size = UDim2.new(1, 0, 0, 32),
				Text = "Join Discord Server",
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
				TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(245, 245, 245)),
				BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 28)),
				AutoButtonColor = false,
				LayoutOrder = 3,
				ZIndex = 2
			}), "Frame")
			Make("Corner", JoinButton, UDim.new(0, 9))
			local JoinScale = ensureHyperScale(JoinButton, 1)
			local ButtonStroke = InsertTheme(Create("UIStroke", JoinButton, {
				Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45)),
				Transparency = 0.25,
				Thickness = 1
			}), "Stroke")

			JoinButton.MouseEnter:Connect(function()
				if not JoinButton:GetAttribute("Copied") then
					TweenService:Create(JoinButton, TweenFast, {
						BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(42, 42, 42))
					}):Play()
				end
				TweenService:Create(ButtonStroke, TweenFast, {
					Transparency = 0.05,
					Color = getThemeColor3("Color Theme", Color3.fromRGB(110, 110, 110))
				}):Play()
			end)
			JoinButton.MouseLeave:Connect(function()
				TweenService:Create(JoinScale, TweenFast, { Scale = 1 }):Play()
				TweenService:Create(ButtonStroke, TweenFast, {
					Transparency = 0.25,
					Color = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45))
				}):Play()
				if not JoinButton:GetAttribute("Copied") then
					TweenService:Create(JoinButton, TweenFast, {
						BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 28))
					}):Play()
				end
			end)
			JoinButton.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					TweenService:Create(JoinScale, TweenFast, { Scale = 0.975 }):Play()
				end
			end)

			local ClickDelay = false
			JoinButton.Activated:Connect(function()
				if setclipboard then pcall(setclipboard, Invite) end
				TweenService:Create(JoinScale, TweenSpring, { Scale = 1.02 }):Play()
				task.delay(0.14, function()
					if JoinScale and JoinScale.Parent then
						TweenService:Create(JoinScale, TweenFast, { Scale = 1 }):Play()
					end
				end)
				if ClickDelay then return end
				ClickDelay = true
				JoinButton:SetAttribute("Copied", true)
				TweenService:Create(JoinButton, TweenFast, { BackgroundColor3 = Color3.fromRGB(34, 92, 58) }):Play()
				JoinButton.Text = "Link Copied to Clipboard!"
				task.wait(2.5)
				if JoinButton and JoinButton.Parent then
					JoinButton:SetAttribute("Copied", false)
					TweenService:Create(JoinButton, TweenFast, {
						BackgroundColor3 = getThemeColor3("Color Hub 2", Color3.fromRGB(28, 28, 28))
					}):Play()
					JoinButton.Text = "Join Discord Server"
				end
				ClickDelay = false
			end)
		end

		FrameHolder.MouseEnter:Connect(function()
			local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(120, 120, 120))
			TweenService:Create(Stroke, TweenFast, { Transparency = 0.05, Color = activeTheme }):Play()
			TweenService:Create(OuterStroke, TweenFast, { Transparency = 0.05 }):Play()
			TweenService:Create(LogoStroke, TweenFast, { Transparency = 0.1 }):Play()
		end)
		FrameHolder.MouseLeave:Connect(function()
			local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45))
			TweenService:Create(Stroke, TweenFast, { Transparency = 0.3, Color = activeStroke }):Play()
			TweenService:Create(OuterStroke, TweenFast, { Transparency = 0.25 }):Play()
			TweenService:Create(LogoStroke, TweenFast, { Transparency = 0.35 }):Play()
		end)

		local DiscordInvite = {}
		function DiscordInvite:Destroy() InviteHolder:Destroy() end
		function DiscordInvite:Visible(...) Funcs:ToggleVisible(InviteHolder, ...) end
		return DiscordInvite
	end
end

DiscordInviteComponent.Attach = DiscordInviteComponent.AttachTab
return DiscordInviteComponent