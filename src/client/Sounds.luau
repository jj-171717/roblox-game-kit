--!strict
-- KIT. Plays the sounds Theme lists, in two groups that can each be switched off.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Parts = require(ReplicatedStorage.Shared.Parts)
local Theme = require(ReplicatedStorage.Shared.Theme)

local Sounds = {}

Sounds.list = Theme.sounds

local groups: { [string]: SoundGroup } = {}
for _, name in { "music", "effects" } do
	groups[name] = Parts.new("SoundGroup", SoundService, { Name = name, Volume = 1 })
end

function Sounds.mute(name: string, on: boolean)
	groups[name].Volume = if on then 0 else 1
end

-- Every sound that comes into being under `root` and is not music goes with the effects.
function Sounds.sort(root: Instance)
	root.DescendantAdded:Connect(function(made)
		if made:IsA("Sound") and not made.SoundGroup then
			made.SoundGroup = groups.effects
		end
	end)
end

local function make(name: string, parent: Instance, props: { [string]: any }): Sound?
	local entry = Sounds.list[name]
	if not entry then
		return nil
	end
	local sound = Parts.new("Sound", parent, { Name = name, SoundId = if type(entry.id) == "number" then `rbxassetid://{entry.id}` else entry.id, SoundGroup = groups[entry.group or "effects"], Volume = entry.volume, PlaybackSpeed = entry.speed or 1 })
	for key, value in props do
		sound[key] = value
	end
	return sound
end

local function single(name: string, loud: number, speed: number)
	local entry, sound = Sounds.list[name], make(name, SoundService, {})
	if not (entry and sound) then
		return
	end
	sound.Volume *= loud
	sound.PlaybackSpeed *= speed * (0.96 + math.random() * 0.08)
	sound:Play()
	task.delay(entry.seconds or 6, sound.Destroy, sound)
end

-- Plays once with its layers. `loud` and `speed` multiply the entry's own numbers.
function Sounds.play(name: string, loud: number?, speed: number?)
	single(name, loud or 1, speed or 1)
	local entry = Sounds.list[name]
	for _, layer in (entry and entry.with or {}) :: { string } do
		single(layer, loud or 1, speed or 1)
	end
end

-- Starts silent; the caller sets Volume.
function Sounds.loop(name: string): Sound?
	local sound = make(name, SoundService, { Looped = true, Volume = 0 })
	if sound then
		sound:Play()
	end
	return sound
end

return Sounds
