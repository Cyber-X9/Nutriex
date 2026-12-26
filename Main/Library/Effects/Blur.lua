-- Effects/Blur.lua
local ctx = ...
ctx = (type(ctx) == "table") and ctx or {}

local Services = ctx.Services or {}
local RunService = Services.RunService or game:GetService("RunService")
local Lighting = Services.Lighting or game:GetService("Lighting")

local Active = {}
local Counter = 0

local function drawTriangle(v1, v2, v3, p0, p1)
	local sz = 0.22
	local e1, e2, e3 = (v1 - v2).Magnitude, (v2 - v3).Magnitude, (v3 - v1).Magnitude
	local smax = math.max(e1, e2, e3)
	local a, b, c = v1, v2, v3
	if e1 == smax then
		a, b, c = v1, v2, v3
	elseif e2 == smax then
		a, b, c = v2, v3, v1
	else
		a, b, c = v3, v1, v2
	end

	local ab = b - a
	local abLen = math.max(ab.Magnitude, 1e-4)
	local para = ab:Dot(c - a) / abLen
	local perp = math.sqrt(math.max((c - a).Magnitude ^ 2 - para ^ 2, 0))
	local difPara = abLen - para

	local st = CFrame.lookAt(b, a)
	local za = CFrame.Angles(math.pi / 2, 0, 0)
	local midPoint = a + (ab.Unit * para)
	local neededLook = (c - midPoint)
	if neededLook.Magnitude > 1e-4 then
		neededLook = neededLook.Unit
	end

	local topLook = (st * za).LookVector
	local dot = math.clamp(topLook:Dot(neededLook), -1, 1)
	local ac = CFrame.Angles(0, 0, math.acos(dot))
	local cf0 = st * ac
	if ((cf0 * za).LookVector - neededLook).Magnitude > 0.01 then
		cf0 = st * CFrame.Angles(0, 0, -math.acos(dot))
	end
	cf0 = cf0 * CFrame.new(0, perp / 2, -(difPara + para / 2))

	local cf1 = st * ac * CFrame.Angles(0, math.pi, 0)
	if ((cf1 * za).LookVector - neededLook).Magnitude > 0.01 then
		cf1 = st * CFrame.Angles(0, math.pi, -math.acos(dot))
	end
	cf1 = cf1 * CFrame.new(0, perp / 2, difPara / 2)

	if not p0 then
		p0 = Instance.new("Part")
		p0.Material = Enum.Material.Glass
		p0.Anchored = true
		p0.CanCollide = false
		p0.CastShadow = false
		p0.Size = Vector3.new(sz, sz, sz)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Wedge
		mesh.Name = "WedgeMesh"
		mesh.Parent = p0
	end
	p0.Mesh.Scale = Vector3.new(0, perp / sz, para / sz)
	p0.CFrame = cf0

	if not p1 then
		p1 = p0:Clone()
	end
	p1.Mesh.Scale = Vector3.new(0, perp / sz, difPara / sz)
	p1.CFrame = cf1

	return p0, p1
end

local function drawQuad(v1, v2, v3, v4, parts)
	parts[1], parts[2] = drawTriangle(v1, v2, v3, parts[1], parts[2])
	parts[3], parts[4] = drawTriangle(v3, v2, v4, parts[3], parts[4])
end

local Module = {}

function Module.Attach(targetFrame)
	if typeof(targetFrame) ~= "Instance" or not targetFrame:IsA("GuiObject") then
		return nil
	end
	if Active[targetFrame] then
		return Active[targetFrame]
	end

	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end

	Counter += 1
	local uid = "NutriexBlur_" .. tostring(Counter)

	local root = Instance.new("Folder")
	root.Name = uid
	root.Parent = camera

	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "DOF_" .. uid
	dof.FarIntensity = 0
	dof.FocusDistance = 51.6
	dof.InFocusRadius = 50
	dof.NearIntensity = 6
	dof.Parent = Lighting

	local host = Instance.new("Frame")
	host.Name = "BlurHost"
	host.Size = UDim2.fromScale(0.95, 0.95)
	host.Position = UDim2.fromScale(0.5, 0.5)
	host.AnchorPoint = Vector2.new(0.5, 0.5)
	host.BackgroundTransparency = 1
	host.Parent = targetFrame

	local parts = {}
	local initialized = false

	local function updateOrientation()
		local cam = workspace.CurrentCamera
		if not cam or not targetFrame.Parent or not host.Parent then
			return
		end

		local zIndex = 1 - 0.05 * host.ZIndex
		local tl = host.AbsolutePosition
		local br = tl + host.AbsoluteSize
		local tr = Vector2.new(br.x, tl.y)
		local bl = Vector2.new(tl.x, br.y)

		drawQuad(
			cam:ScreenPointToRay(tl.x, tl.y, zIndex).Origin,
			cam:ScreenPointToRay(tr.x, tr.y, zIndex).Origin,
			cam:ScreenPointToRay(bl.x, bl.y, zIndex).Origin,
			cam:ScreenPointToRay(br.x, br.y, zIndex).Origin,
			parts
		)

		if not initialized then
			initialized = true
			for _, pt in ipairs(parts) do
				pt.Transparency = 0.98
				pt.BrickColor = BrickColor.new("Institutional white")
				pt.Parent = root
			end
		end
	end

	updateOrientation()
	RunService:BindToRenderStep(uid, 2000, updateOrientation)

	local handle = {
		Destroy = function()
			pcall(function()
				RunService:UnbindFromRenderStep(uid)
			end)
			for _, pt in ipairs(parts) do
				if typeof(pt) == "Instance" then
					pt:Destroy()
				end
			end
			host:Destroy()
			root:Destroy()
			dof:Destroy()
			Active[targetFrame] = nil
		end,
	}

	Active[targetFrame] = handle
	return handle
end

function Module.ClearAll()
	for _, handle in pairs(Active) do
		handle.Destroy()
	end
end

ctx.Blur = Module
return Module
