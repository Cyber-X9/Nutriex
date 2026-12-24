local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Library = ctx.Library or {}
ctx.Library = Library

local Signals = ctx.Signals or {}
local Elements = ctx.Elements or {}

local Funcs = Signals.Funcs or {}

local ButtonFrame = Elements.ButtonFrame
local GetStr = Elements.GetStr

local function hyperStr(val)
	if type(GetStr) == "function" then
		return GetStr(val)
	end
	return tostring(val or "")
end

local ParagraphComponent = {}

function ParagraphComponent.AttachTab(Tab, _)
	if type(Tab) ~= "table" then return end

	local tabState = Tab._State or {}
	local Container = tabState.Container or Tab.Cont
	if not Container or type(ButtonFrame) ~= "function" then return end

	function Tab:AddParagraph(Configs)
		Configs = Configs or {}
		local PName = hyperStr(Configs[1] or Configs.Title or Configs.Name or "Paragraph")
		local PDesc = hyperStr(Configs[2] or Configs.Text or Configs.Desc or Configs.Description or "")
		local Frame, LabelFunc = ButtonFrame(Container, PName, PDesc, UDim2.new(1, -16))

		local Paragraph = {}
		function Paragraph:Visible(...)
			if Funcs and type(Funcs.ToggleVisible) == "function" then
				Funcs:ToggleVisible(Frame, ...)
			elseif Frame then
				Frame.Visible = not Frame.Visible
			end
		end
		function Paragraph:Destroy()
			if Frame and Frame.Parent then
				Frame:Destroy()
			end
		end
		function Paragraph:SetTitle(Val)
			if LabelFunc and type(LabelFunc.SetTitle) == "function" then
				LabelFunc:SetTitle(hyperStr(Val))
			end
		end
		function Paragraph:SetDesc(Val)
			if LabelFunc and type(LabelFunc.SetDesc) == "function" then
				LabelFunc:SetDesc(hyperStr(Val))
			end
		end
		function Paragraph:Set(Val1, Val2)
			if Val1 and Val2 then
				Paragraph:SetTitle(Val1)
				Paragraph:SetDesc(Val2)
			elseif Val1 then
				Paragraph:SetDesc(Val1)
			end
		end
		return Paragraph
	end
end

ParagraphComponent.Attach = ParagraphComponent.AttachTab
return ParagraphComponent