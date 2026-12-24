local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local TweenService = Services.TweenService or game:GetService("TweenService")
local UserInputService = Services.UserInputService or game:GetService("UserInputService")

local Library = ctx.Library or {}
ctx.Library = Library
Library.Instances = Library.Instances or {}
Library.Elements = Library.Elements or {}

local function GetColor(inst)
	if inst:IsA("Frame") or inst:IsA("TextButton") then
		return "BackgroundColor3"
	elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
		return "ImageColor3"
	elseif inst:IsA("TextLabel") or inst:IsA("TextBox") then
		return "TextColor3"
	elseif inst:IsA("ScrollingFrame") then
		return "ScrollBarImageColor3"
	elseif inst:IsA("UIStroke") then
		return "Color"
	end
	return nil
end

local function InsertTheme(inst, themeType)
	if ctx.Themes and type(ctx.Themes.InsertTheme) == "function" then
		return ctx.Themes.InsertTheme(inst, themeType)
	end
	table.insert(Library.Instances, { Instance = inst, Type = themeType })
	return inst
end

local function SetProps(inst, props)
	if props then
		for prop, value in pairs(props) do
			inst[prop] = value
		end
	end
	return inst
end

local function SetChildren(inst, children)
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	return inst
end

local function Create(...)
	local args = { ... }
	if type(args) ~= "table" or type(args[1]) ~= "string" then return nil end
	local new = Instance.new(args[1])
	if type(args[2]) == "table" then
		SetProps(new, args[2])
		SetChildren(new, args[3])
	elseif typeof(args[2]) == "Instance" then
		new.Parent = args[2]
		SetProps(new, args[3])
		SetChildren(new, args[4])
	end
	return new
end

local function AddEle(name, func)
	Library.Elements[name] = func
end

local function Make(ele, inst, props, ...)
	local fn = Library.Elements[ele]
	return fn and fn(inst, props, ...)
end

local function GetStr(val)
	return type(val) == "function" and val() or val
end

local function CreateTween(configs)
	local inst = configs[1] or configs.Instance
	local prop = configs[2] or configs.Prop
	local newVal = configs[3] or configs.NewVal
	local timeLen = configs[4] or configs.Time or 0.5
	local waitDone = configs[5] or configs.wait or false
	local style = configs[6] or Enum.EasingStyle.Quint
	local dir = configs[7] or Enum.EasingDirection.Out

	local tween = TweenService:Create(inst, TweenInfo.new(timeLen, style, dir), { [prop] = newVal })
	tween:Play()
	if waitDone then
		tween.Completed:Wait()
	end
	return tween
end

local function MakeDrag(inst)
	SetProps(inst, { Active = true, AutoButtonColor = false })
	local dragging, activeInput, dragStart, startPos = false, nil, nil, nil

	inst.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, activeInput, dragStart, startPos = true, input, input.Position, inst.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and input == activeInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			local scale = (ctx.UIScaleValue and ctx.UIScaleValue > 0) and ctx.UIScaleValue or 1
			inst.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + (delta.X / scale),
				startPos.Y.Scale, startPos.Y.Offset + (delta.Y / scale)
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if dragging and input == activeInput then
			dragging, activeInput = false, nil
		end
	end)
	return inst
end

local function currentTheme()
	if ctx.Themes and type(ctx.Themes.GetCurrentTheme) == "function" then
		return ctx.Themes.GetCurrentTheme()
	end
	return (Library.Themes and Library.Themes.Darker) or {}
end

AddEle("Corner", function(parent, cornerRadius)
	return Create("UICorner", parent, { CornerRadius = cornerRadius or UDim.new(0, 7) })
end)

AddEle("Stroke", function(parent, props, ...)
	local args = { ... }
	local theme = currentTheme()
	return InsertTheme(SetProps(Create("UIStroke", parent, {
		Color = args[1] or theme["Color Stroke"],
		Thickness = args[2] or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	}), props), "Stroke")
end)

AddEle("Button", function(parent, props, ...)
	local args = { ... }
	local theme = currentTheme()
	local newBtn = InsertTheme(SetProps(Create("TextButton", parent, {
		Text = "",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme["Color Hub 2"],
		AutoButtonColor = false
	}), props), "Frame")
	newBtn.MouseEnter:Connect(function() newBtn.BackgroundTransparency = 0.4 end)
	newBtn.MouseLeave:Connect(function() newBtn.BackgroundTransparency = 0 end)
	if args[1] then newBtn.Activated:Connect(args[1]) end
	return newBtn
end)

AddEle("Gradient", function(parent, props)
	local theme = currentTheme()
	return InsertTheme(SetProps(Create("UIGradient", parent, {
		Color = theme["Color Hub 1"]
	}), props), "Gradient")
end)

local function ButtonFrame(inst, title, description, holderSize)
	local theme = currentTheme()
	local titleL = InsertTheme(Create("TextLabel", {
		Font = Enum.Font.Ubuntu,
		TextColor3 = theme["Color Text"],
		Size = UDim2.new(1, -20, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		RichText = true
	}), "Text")

	local descL = InsertTheme(Create("TextLabel", {
		Font = Enum.Font.Ubuntu,
		TextColor3 = theme["Color Dark Text"],
		Size = UDim2.new(1, -20, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextWrapped = true,
		TextSize = 8,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		RichText = true
	}), "DarkText")

	local frame = Make("Button", inst, {
		Size = UDim2.new(1, 0, 0, 25),
		AutomaticSize = Enum.AutomaticSize.Y,
		Name = "Option"
	})
	Make("Corner", frame, UDim.new(0, 6))

	local labelHolder = Create("Frame", frame, {
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Size = holderSize,
		Position = UDim2.new(0, 10, 0, 0),
		AnchorPoint = Vector2.new(0, 0)
	}, {
		Create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 2)
		}),
		Create("UIPadding", { PaddingBottom = UDim.new(0, 5), PaddingTop = UDim.new(0, 5) }),
		titleL,
		descL
	})

	local label = {}
	function label:SetTitle(newTitle)
		if type(newTitle) == "string" and newTitle:gsub(" ", ""):len() > 0 then
			titleL.Text = newTitle
		end
	end
	function label:SetDesc(newDesc)
		if type(newDesc) == "string" and newDesc:gsub(" ", ""):len() > 0 then
			descL.Visible = true
			descL.Text = newDesc
			labelHolder.Position = UDim2.new(0, 10, 0, 0)
			labelHolder.AnchorPoint = Vector2.new(0, 0)
		else
			descL.Visible = false
			descL.Text = ""
			labelHolder.Position = UDim2.new(0, 10, 0.5, 0)
			labelHolder.AnchorPoint = Vector2.new(0, 0.5)
		end
	end

	label:SetTitle(title)
	label:SetDesc(description)
	return frame, label
end

local Module = {
	GetColor = GetColor,
	InsertTheme = InsertTheme,
	SetProps = SetProps,
	SetChildren = SetChildren,
	Create = Create,
	AddEle = AddEle,
	Make = Make,
	GetStr = GetStr,
	CreateTween = CreateTween,
	MakeDrag = MakeDrag,
	ButtonFrame = ButtonFrame,
}

ctx.Elements = Module
return Module
