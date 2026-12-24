--!strict
-- Small helpers so every model is built the same way.
local Parts = {}

-- Instance.new plus its properties, with Parent set last.
function Parts.new(class: string, parent: Instance, props: { [string]: any }): any
	local made = Instance.new(class)
	for key, value in props do
		(made :: any)[key] = value
	end
	made.Parent = parent
	return made
end

function Parts.make(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Size, part.CFrame, part.Color, part.Material = size, cf, color, material
	part.Anchored = true
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function Parts.ball(parent: Instance, d: number, cf: CFrame, color: Color3, material: Enum.Material): Part
	local part = Parts.make(parent, Vector3.one * d, cf, color, material)
	part.Shape = Enum.PartType.Ball
	return part
end

-- An upright cylinder: height along Y.
function Parts.drum(parent: Instance, d: number, height: number, cf: CFrame, color: Color3, material: Enum.Material): Part
	local part = Parts.make(parent, Vector3.new(height, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, material)
	part.Shape = Enum.PartType.Cylinder
	return part
end

function Parts.decor(part: BasePart)
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
end

-- An unseen block, so nobody walks through what a mesh draws. Clicks, prompts and the camera pass it.
function Parts.block(parent: Instance, size: Vector3, cf: CFrame): Part
	local part = Parts.make(parent, size, cf, Color3.new(), Enum.Material.SmoothPlastic)
	part.Name, part.Transparency, part.CanQuery, part.CastShadow = "Solid", 1, false, false
	return part
end

-- Text scales with its box, but never outside `min` to `max` pixels.
function Parts.readable(label: Instance, min: number, max: number)
	(label :: any).TextScaled = true
	Parts.new("UITextSizeConstraint", label, { MinTextSize = min, MaxTextSize = max })
end

return Parts
