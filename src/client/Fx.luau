--!strict
-- KIT. The few building blocks every effect here is made of.
local TweenService = game:GetService("TweenService")
local Parts = require(game:GetService("ReplicatedStorage").Shared.Parts)
local Quality = require(script.Parent.Quality)

local Fx = {}
Fx.SMOKE, Fx.SPARK = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/sparkles_main.dds"

-- An unseen part to hang effects on, gone after `seconds` when given.
function Fx.ghost(at: Vector3, seconds: number?): Part
	local part = Parts.make(workspace, Vector3.one, CFrame.new(at), Color3.new(1, 1, 1), Enum.Material.Neon)
	Parts.decor(part)
	part.Name, part.Transparency = "Fx", 1
	if seconds then
		task.delay(seconds, part.Destroy, part)
	end
	return part
end

local function emitter(parent: Instance, base: { [string]: any }, props: { [string]: any }): ParticleEmitter
	for key, value in props do
		base[key] = value
	end
	base.Rate = Quality.rate(base.Rate)
	local made = Parts.new("ParticleEmitter", parent, base)
	if made.Rate > 0 then
		made:AddTag("AmbientFx")
	end
	return made
end

-- A burst, smaller on phones and slow devices.
function Fx.burst(made: ParticleEmitter, amount: number)
	made:Emit(math.ceil(Quality.rate(amount)))
end

-- Soft matter: smoke, steam, dust. Lit by the scene.
function Fx.smoke(parent: Instance, color: Color3, props: { [string]: any }): ParticleEmitter
	return emitter(parent, {
		Texture = Fx.SMOKE, Color = ColorSequence.new(color), Rate = 0, SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30), Transparency = NumberSequence.new(0.35, 1), LightInfluence = 0.8, Drag = 2,
	}, props)
end

-- Energy: sparks and glitter. Makes its own light.
function Fx.glitter(parent: Instance, color: Color3, props: { [string]: any }): ParticleEmitter
	return emitter(parent, {
		Texture = Fx.SPARK, Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(color, 0.5), color), Rate = 0, SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360), Size = NumberSequence.new(1, 0), LightEmission = 0.8, LightInfluence = 0,
	}, props)
end

-- A flat ring that grows and fades: shows the push of a hit.
function Fx.ring(at: Vector3, color: Color3, wide: number, seconds: number)
	local part = Fx.ghost(at, seconds)
	part.Shape, part.Color = Enum.PartType.Cylinder, color:Lerp(Color3.new(), 0.25)
	part.Size, part.Transparency = Vector3.new(0.3, 2, 2), 0.75
	part.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, wide, wide), Transparency = 1 }):Play()
end

-- A beam that hangs like a cord between two attachments on unturned parts; it dips `sag` studs in the middle.
function Fx.hang(from: Attachment, to: Attachment, sag: number, props: { [string]: any }): Beam
	from.CFrame, to.CFrame = CFrame.new(from.Position) * CFrame.Angles(0, 0, math.rad(-90)), CFrame.new(to.Position) * CFrame.Angles(0, 0, math.rad(90))
	local beam = Parts.new("Beam", from, props)
	beam.Attachment0, beam.Attachment1 = from, to
	beam.CurveSize0, beam.CurveSize1, beam.FaceCamera, beam.Segments = sag / 0.75, sag / 0.75, true, 14
	return beam
end

return Fx
