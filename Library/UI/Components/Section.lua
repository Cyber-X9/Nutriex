local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Library = ctx.Library or {}
ctx.Library = Library
Library.Options = Library.Options or {}

local Themes = ctx.Themes or {}
local Elements = ctx.Elements or {}

local Create = Elements.Create
local CreateTween = Elements.CreateTween
local GetStr = Elements.GetStr
local InsertTheme = Themes.InsertTheme or function(inst) return inst end

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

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

local SectionComponent = {}

function SectionComponent.AttachTab(Tab, _)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container then return end

	function Tab:AddSection(Configs)
		local rawName = type(Configs) == "string" and Configs
			or (type(Configs) == "table" and (Configs[1] or Configs.Name or Configs.Title or Configs.Section))
			or "Section"
		local SectionName = hyperStr(rawName)

		local SectionFrame = Create("Frame", Container, {
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			Name = "Option"
		})
		ensureHyperScale(SectionFrame, 1)

		local LeftLine = InsertTheme(Create("Frame", SectionFrame, {
			Size = UDim2.new(0.5, -64, 0, 1),
			Position = UDim2.new(0, 4, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(65, 68, 82)),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0
		}), "Stroke")

		local RightLine = InsertTheme(Create("Frame", SectionFrame, {
			Size = UDim2.new(0.5, -64, 0, 1),
			Position = UDim2.new(1, -4, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = getThemeColor3("Color Stroke", Color3.fromRGB(65, 68, 82)),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0
		}), "Stroke")

		local SectionLabel = InsertTheme(Create("TextLabel", SectionFrame, {
			Font = Enum.Font.Ubuntu,
			Text = SectionName,
			TextColor3 = getThemeColor3("Color Text", Color3.fromRGB(255, 255, 255)),
			Size = UDim2.new(0, 120, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextSize = 12,
			TextTransparency = 0.15,
			TextXAlignment = Enum.TextXAlignment.Center
		}), "Text")

		local function syncLines()
			if not SectionLabel.Parent then return end
			local textW = math.clamp(SectionLabel.AbsoluteSize.X, 40, 260)
			local halfGap = (textW * 0.5) + 12
			LeftLine.Size = UDim2.new(0.5, -halfGap, 0, 1)
			RightLine.Size = UDim2.new(0.5, -halfGap, 0, 1)
		end

		SectionLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncLines)
		task.defer(syncLines)

		local Section = {}
		table.insert(Library.Options, { type = "Section", Name = SectionName, func = Section })

		function Section:Visible(Bool)
			if Bool == nil then
				SectionFrame.Visible = not SectionFrame.Visible
				return SectionFrame.Visible
			end
			SectionFrame.Visible = Bool
		end
		function Section:Destroy() SectionFrame:Destroy() end
		function Section:Set(New)
			if New then
				local activeTheme = getThemeColor3("Color Theme", Color3.fromRGB(88, 101, 242))
				local activeStroke = getThemeColor3("Color Stroke", Color3.fromRGB(65, 68, 82))
				SectionName = hyperStr(New)
				SectionLabel.Text = SectionName
				task.defer(syncLines)
				CreateTween({ SectionLabel, "TextTransparency", 0, 0.12 })
				CreateTween({ LeftLine, "BackgroundColor3", activeTheme, 0.14 })
				CreateTween({ RightLine, "BackgroundColor3", activeTheme, 0.14 })
				task.delay(0.22, function()
					if SectionLabel and SectionLabel.Parent then
						CreateTween({ SectionLabel, "TextTransparency", 0.15, 0.18 })
						CreateTween({ LeftLine, "BackgroundColor3", activeStroke, 0.22 })
						CreateTween({ RightLine, "BackgroundColor3", activeStroke, 0.22 })
					end
				end)
			end
		end
		function Section:Get() return SectionName end
		return Section
	end
end

SectionComponent.Attach = SectionComponent.AttachTab
return SectionComponent