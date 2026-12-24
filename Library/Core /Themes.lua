local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")

local Themes = {
	-- 0. Darker
	Darker = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(15, 15, 15)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 0, 0)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(15, 15, 15))
		}),
		["Color Hub 2"] = Color3.fromRGB(18, 18, 18),
		["Color Stroke"] = Color3.fromRGB(45, 45, 45),
		["Color Theme"] = Color3.fromRGB(255, 255, 255),
		["Color Text"] = Color3.fromRGB(245, 245, 245),
		["Color Dark Text"] = Color3.fromRGB(120, 120, 120)
	},
	-- 1. Crimson Blood
	CrimsonBlood = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(26, 8, 11)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(10, 3, 5)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(26, 8, 11))
		}),
		["Color Hub 2"] = Color3.fromRGB(22, 10, 13),
		["Color Stroke"] = Color3.fromRGB(75, 22, 30),
		["Color Theme"] = Color3.fromRGB(255, 55, 80),
		["Color Text"] = Color3.fromRGB(250, 238, 240),
		["Color Dark Text"] = Color3.fromRGB(145, 95, 105)
	},
	-- 2. Cyber Neon
	CyberNeon = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(16, 12, 32)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(7, 6, 16)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(16, 12, 32))
		}),
		["Color Hub 2"] = Color3.fromRGB(18, 15, 34),
		["Color Stroke"] = Color3.fromRGB(68, 45, 115),
		["Color Theme"] = Color3.fromRGB(0, 235, 255),
		["Color Text"] = Color3.fromRGB(240, 248, 255),
		["Color Dark Text"] = Color3.fromRGB(125, 120, 165)
	},
	-- 3. Emerald Matrix
	EmeraldMatrix = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(8, 22, 14)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(3, 10, 6)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(8, 22, 14))
		}),
		["Color Hub 2"] = Color3.fromRGB(11, 24, 17),
		["Color Stroke"] = Color3.fromRGB(28, 72, 46),
		["Color Theme"] = Color3.fromRGB(45, 255, 125),
		["Color Text"] = Color3.fromRGB(235, 255, 242),
		["Color Dark Text"] = Color3.fromRGB(105, 150, 122)
	},
	-- 4. Midnight Ocean
	MidnightOcean = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(10, 20, 34)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(5, 10, 18)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(10, 20, 34))
		}),
		["Color Hub 2"] = Color3.fromRGB(13, 24, 38),
		["Color Stroke"] = Color3.fromRGB(32, 62, 95),
		["Color Theme"] = Color3.fromRGB(65, 175, 255),
		["Color Text"] = Color3.fromRGB(238, 247, 255),
		["Color Dark Text"] = Color3.fromRGB(110, 138, 165)
	},
	-- 5. Royal Amethyst
	RoyalAmethyst = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(22, 12, 34)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(10, 5, 16)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(22, 12, 34))
		}),
		["Color Hub 2"] = Color3.fromRGB(24, 15, 36),
		["Color Stroke"] = Color3.fromRGB(72, 38, 105),
		["Color Theme"] = Color3.fromRGB(185, 95, 255),
		["Color Text"] = Color3.fromRGB(248, 240, 255),
		["Color Dark Text"] = Color3.fromRGB(140, 115, 165)
	},
	-- 6. Solar Amber
	SolarAmber = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(28, 18, 6)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(12, 8, 2)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(28, 18, 6))
		}),
		["Color Hub 2"] = Color3.fromRGB(26, 19, 9),
		["Color Stroke"] = Color3.fromRGB(85, 58, 20),
		["Color Theme"] = Color3.fromRGB(255, 185, 45),
		["Color Text"] = Color3.fromRGB(255, 248, 232),
		["Color Dark Text"] = Color3.fromRGB(155, 132, 95)
	},
	-- 7. Sunset Coral
	SunsetCoral = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(30, 13, 14)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(14, 6, 8)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(30, 13, 14))
		}),
		["Color Hub 2"] = Color3.fromRGB(28, 15, 17),
		["Color Stroke"] = Color3.fromRGB(88, 40, 44),
		["Color Theme"] = Color3.fromRGB(255, 110, 90),
		["Color Text"] = Color3.fromRGB(255, 242, 240),
		["Color Dark Text"] = Color3.fromRGB(158, 112, 112)
	},
	-- 8. Sakura Rose
	SakuraRose = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(28, 12, 20)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(13, 5, 10)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(28, 12, 20))
		}),
		["Color Hub 2"] = Color3.fromRGB(26, 14, 21),
		["Color Stroke"] = Color3.fromRGB(85, 36, 62),
		["Color Theme"] = Color3.fromRGB(255, 115, 180),
		["Color Text"] = Color3.fromRGB(255, 242, 248),
		["Color Dark Text"] = Color3.fromRGB(155, 110, 132)
	},
	-- 9. Arctic Frost
	ArcticFrost = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(14, 24, 30)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(7, 13, 17)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(14, 24, 30))
		}),
		["Color Hub 2"] = Color3.fromRGB(17, 27, 34),
		["Color Stroke"] = Color3.fromRGB(45, 78, 95),
		["Color Theme"] = Color3.fromRGB(130, 225, 255),
		["Color Text"] = Color3.fromRGB(242, 251, 255),
		["Color Dark Text"] = Color3.fromRGB(120, 150, 165)
	},
	-- 10. Graphite Slate
	GraphiteSlate = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(22, 25, 31)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(13, 15, 19)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(22, 25, 31))
		}),
		["Color Hub 2"] = Color3.fromRGB(25, 28, 35),
		["Color Stroke"] = Color3.fromRGB(56, 62, 74),
		["Color Theme"] = Color3.fromRGB(155, 175, 215),
		["Color Text"] = Color3.fromRGB(240, 244, 250),
		["Color Dark Text"] = Color3.fromRGB(125, 133, 148)
	},
	-- 11. Toxic Lime
	ToxicLime = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(17, 25, 8)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(8, 12, 3)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(17, 25, 8))
		}),
		["Color Hub 2"] = Color3.fromRGB(20, 27, 11),
		["Color Stroke"] = Color3.fromRGB(56, 82, 24),
		["Color Theme"] = Color3.fromRGB(175, 255, 45),
		["Color Text"] = Color3.fromRGB(246, 255, 232),
		["Color Dark Text"] = Color3.fromRGB(132, 154, 102)
	},
	-- 12. Volcano Magma
	VolcanoMagma = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(30, 11, 5)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(13, 4, 2)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(30, 11, 5))
		}),
		["Color Hub 2"] = Color3.fromRGB(27, 13, 7),
		["Color Stroke"] = Color3.fromRGB(88, 34, 16),
		["Color Theme"] = Color3.fromRGB(255, 85, 25),
		["Color Text"] = Color3.fromRGB(255, 240, 232),
		["Color Dark Text"] = Color3.fromRGB(156, 106, 90)
	},
	-- 13. Synthwave Violet
	SynthwaveViolet = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(25, 10, 32)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(11, 4, 15)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(25, 10, 32))
		}),
		["Color Hub 2"] = Color3.fromRGB(27, 13, 35),
		["Color Stroke"] = Color3.fromRGB(82, 32, 105),
		["Color Theme"] = Color3.fromRGB(240, 65, 215),
		["Color Text"] = Color3.fromRGB(252, 238, 252),
		["Color Dark Text"] = Color3.fromRGB(148, 108, 155)
	},
	-- 14. Mocha Espresso
	MochaEspresso = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(24, 17, 13)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(11, 8, 6)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(24, 17, 13))
		}),
		["Color Hub 2"] = Color3.fromRGB(26, 19, 15),
		["Color Stroke"] = Color3.fromRGB(68, 49, 38),
		["Color Theme"] = Color3.fromRGB(215, 165, 125),
		["Color Text"] = Color3.fromRGB(248, 240, 234),
		["Color Dark Text"] = Color3.fromRGB(140, 120, 108)
	},
	-- 15. Carbon Gold
	CarbonGold = {
		["Color Hub 1"] = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(20, 18, 12)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(6, 6, 4)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(20, 18, 12))
		}),
		["Color Hub 2"] = Color3.fromRGB(21, 19, 14),
		["Color Stroke"] = Color3.fromRGB(78, 64, 30),
		["Color Theme"] = Color3.fromRGB(255, 210, 75),
		["Color Text"] = Color3.fromRGB(252, 249, 236),
		["Color Dark Text"] = Color3.fromRGB(148, 136, 102)
	}
}

local Icons = {
	["accessibility"] = "rbxassetid://10709751939",
	["activity"] = "rbxassetid://10709752035",
	["alertcircle"] = "rbxassetid://10709752996",
	["alerttriangle"] = "rbxassetid://10709753149",
	["arrowdown"] = "rbxassetid://10709767827",
	["arrowleft"] = "rbxassetid://10709768114",
	["arrowright"] = "rbxassetid://10709768347",
	["arrowup"] = "rbxassetid://10709768939",
	["bot"] = "rbxassetid://10709782230",
	["check"] = "rbxassetid://10709790644",
	["chevrondown"] = "rbxassetid://10709790948",
	["chevronup"] = "rbxassetid://10709791523",
	["code"] = "rbxassetid://10709810463",
	["coins"] = "rbxassetid://10709811110",
	["eye"] = "rbxassetid://10723346959",
	["folder"] = "rbxassetid://10723387563",
	["gamepad"] = "rbxassetid://10723395457",
	["home"] = "rbxassetid://10723407389",
	["info"] = "rbxassetid://10723415903",
	["palette"] = "rbxassetid://10734910430",
	["search"] = "rbxassetid://10734943674",
	["settings"] = "rbxassetid://10734950309",
	["shield"] = "rbxassetid://10734951847",
	["sliders"] = "rbxassetid://10734963400",
	["user"] = "rbxassetid://10747373176",
	["users"] = "rbxassetid://10747373426",
	["wrench"] = "rbxassetid://10747383470",
	["x"] = "rbxassetid://10747384394"
}

local Library = ctx.Library
if type(Library) ~= "table" then
	Library = {}
	ctx.Library = Library
end

Library.Themes = Themes
Library.Icons = Icons
Library.Instances = Library.Instances or {}
Library.Save = Library.Save or {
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

local CurrentTheme = Themes[Library.Save.Theme] or Themes.Darker

local function VerifyTheme(themeName)
	return type(themeName) == "string" and Themes[themeName] ~= nil
end

local function GetThemeValue(key, fallback)
	return (CurrentTheme and CurrentTheme[key] ~= nil) and CurrentTheme[key] or fallback
end

local function GetThemeColor3(key, fallback)
	local val = GetThemeValue(key, fallback)
	if typeof(val) == "Color3" then return val end
	if typeof(val) == "ColorSequence" and #val.Keypoints > 0 then return val.Keypoints[1].Value end
	return fallback
end

local function GetThemeSequence(key, fallback)
	local val = GetThemeValue(key, fallback)
	if typeof(val) == "ColorSequence" then return val end
	if typeof(val) == "Color3" then return ColorSequence.new(val) end
	return ColorSequence.new(fallback or Color3.fromRGB(20, 20, 20))
end

local function GetColor(inst)
	if inst:IsA("Frame") or inst:IsA("TextButton") then return "BackgroundColor3"
	elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then return "ImageColor3"
	elseif inst:IsA("TextLabel") or inst:IsA("TextBox") then return "TextColor3"
	elseif inst:IsA("ScrollingFrame") then return "ScrollBarImageColor3"
	elseif inst:IsA("UIStroke") then return "Color" end
end

local function InsertTheme(inst, themeType)
	table.insert(Library.Instances, { Instance = inst, Type = themeType })
	return inst
end

function Library:GetIcon(index)
	if type(index) ~= "string" or index:find("rbxassetid://") or #index == 0 then return index end
	index = string.lower(index):gsub("lucide", ""):gsub("-", "")
	if Icons[index] then return Icons[index] end
	for name, icon in pairs(Icons) do
		if name:find(index, 1, true) then return icon end
	end
	return index
end

function Library:SetTheme(newTheme)
	if not VerifyTheme(newTheme) then return end

	Library.Save.Theme = newTheme
	CurrentTheme = Themes[newTheme]

	if ctx.Config and type(ctx.Config.SaveConfig) == "function" and Library.Save.AutoSave ~= false then
		ctx.Config.SaveConfig(Library.Save)
	end

	if ctx.Signals and type(ctx.Signals.FireConnection) == "function" then
		ctx.Signals:FireConnection("ThemeChanged", newTheme)
	end

	local hub1Seq = GetThemeSequence("Color Hub 1", Color3.fromRGB(15, 15, 15))
	local themeSeq = GetThemeSequence("Color Theme", Color3.fromRGB(255, 255, 255))
	local themeColor = GetThemeColor3("Color Theme", Color3.fromRGB(255, 255, 255))
	local strokeColor = GetThemeColor3("Color Stroke", Color3.fromRGB(45, 45, 45))
	local textColor = GetThemeColor3("Color Text", Color3.fromRGB(245, 245, 245))
	local darkTextColor = GetThemeColor3("Color Dark Text", Color3.fromRGB(120, 120, 120))
	local hub2Color = GetThemeColor3("Color Hub 2", Color3.fromRGB(18, 18, 18))

	for i = #Library.Instances, 1, -1 do
		local entry = Library.Instances[i]
		local inst = entry.Instance
		if not inst or not inst.Parent then
			table.remove(Library.Instances, i)
			continue
		end

		local t = entry.Type
		local isImg = inst:IsA("ImageLabel") or inst:IsA("ImageButton")
		local keepImg = isImg and inst:GetAttribute("KeepImageColor") == true
		local prop = (not keepImg) and GetColor(inst) or nil

		if t == "Main" then
			local grad = inst:FindFirstChildOfClass("UIGradient")
			if grad then grad.Color = hub1Seq end
			if inst:IsA("GuiObject") then
				inst.BackgroundColor3 = grad and Color3.new(1, 1, 1) or hub2Color
			end
		elseif t == "Gradient" and inst:IsA("UIGradient") then
			local pName = inst.Parent and inst.Parent.Name:lower() or ""
			local isGlow = inst.Name:lower():find("glow", 1, true) ~= nil or pName:find("fill", 1, true) ~= nil
			inst.Color = isGlow and themeSeq or hub1Seq
		elseif t == "Frame" and not keepImg then
			if prop then inst[prop] = hub2Color end
		elseif t == "Stroke" then
			if prop then inst[prop] = strokeColor end
		elseif t == "Theme" then
			if inst:IsA("UIGradient") then inst.Color = themeSeq
			elseif keepImg then inst.ImageColor3 = Color3.new(1, 1, 1)
			elseif prop then inst[prop] = themeColor end
		elseif t == "Text" or t == "DarkText" then
			local col = (t == "Text") and textColor or darkTextColor
			if keepImg then inst.ImageColor3 = Color3.new(1, 1, 1)
			elseif prop then inst[prop] = col end
		elseif t == "ScrollBar" and inst:IsA("ScrollingFrame") then
			inst.ScrollBarImageColor3 = themeColor
		end
	end
end

function Library:SetScale(newScale)
	local camera = workspace.CurrentCamera
	local viewportY = (camera and camera.ViewportSize.Y) or 720
	local uiScale = viewportY / math.clamp(newScale, 300, 2000)

	if ctx.UIScale then
		TweenService:Create(ctx.UIScale, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			Scale = uiScale
		}):Play()
	end
	ctx.UIScaleValue = uiScale
end

local Module = {
	Themes = Themes,
	Icons = Icons,
	VerifyTheme = VerifyTheme,
	GetColor = GetColor,
	InsertTheme = InsertTheme,
	GetThemeValue = GetThemeValue,
	GetThemeColor3 = GetThemeColor3,
	GetThemeSequence = GetThemeSequence,
	GetCurrentTheme = function() return CurrentTheme end,
}

ctx.Themes = Module
return Module
