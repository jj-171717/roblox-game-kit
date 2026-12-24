--!strict
-- KIT. Phones, and any device that turns out slow, get fewer particles and less scenery.
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")

local Quality = {}

Quality.low = UserInputService.PreferredInput == Enum.PreferredInput.Touch
Quality.eased = false -- true once the frame rate has stayed poor
Quality.slowed = nil :: (() -> ())? -- called once if the frame rate stays poor

Quality.strained = nil :: (() -> ())? -- called once if it settles under 55 a second; it may set the next step, for if that was not enough

local SLOW_FRAME, PATIENCE = 1 / 30, 3
local FULL_FRAME, SETTLE = 1 / 55, 6
local usual, strainedFor = 1 / 60, 0
local slowFor = 0
local WARMUP = 15 -- seconds: loading a place stutters on any device and says nothing about it
local awake = 0

function Quality.rate(full: number): number
	return full * (if Quality.low then 0.5 else 1) * (if Quality.eased then 0.5 else 1)
end

local function ease()
	Quality.eased = true
	for _, emitter in CollectionService:GetTagged("AmbientFx") do
		(emitter :: ParticleEmitter).Rate *= 0.5
	end
	if Quality.slowed then
		Quality.slowed()
	end
end

local function strain(dt: number)
	usual += (dt - usual) * 0.02
	strainedFor = if usual > FULL_FRAME then strainedFor + dt else 0
	local call = Quality.strained
	if strainedFor > SETTLE and call then
		strainedFor, Quality.strained = 0, nil -- first, so an error in it cannot come back every frame
		call()
	end
end

function Quality.watch(dt: number)
	awake += dt
	if awake < WARMUP then
		return
	end
	strain(dt)
	slowFor = if dt > SLOW_FRAME then slowFor + dt else math.max(0, slowFor - dt)
	if slowFor > PATIENCE and not Quality.eased then
		ease()
	end
end

return Quality
