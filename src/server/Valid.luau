--!strict
-- Turns a stored save into the state of this version, or says it is broken. A broken one is never loaded and never written over.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Check = require(ReplicatedStorage.Shared.Check)
local Fields = require(ReplicatedStorage.Shared.Fields)

export type State = { [string]: any }
local Valid = {}

function Valid.copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local made = {}
	for key, item in value do
		made[key] = Valid.copy(item)
	end
	return made
end

-- What someone has who was never here.
function Valid.fresh(): State
	local state = {}
	for name, field in Fields.list do
		state[name] = Valid.copy(field.new)
	end
	return state
end

function Valid.lock(record: any): boolean
	if record.owner == nil and record.expires == nil then
		return true
	end
	return type(record.owner) == "string" and Check.whole(record.expires)
end

function Valid.state(state: any): boolean
	for name, field in Fields.list do
		if not field.ok(state[name]) then
			return false
		end
	end
	return true
end

-- The older shape made new. An error in the game's own upgrade counts as a broken save, not as an empty one.
local function newest(record: any): any?
	local old = Valid.copy(record)
	if record.v == Fields.version then
		return old
	end
	local ok, made = pcall(Fields.upgrade, old)
	return if ok and type(made) == "table" then made else nil
end

-- The state inside a stored record, or nil. One from a newer version than this server is not ours to touch.
function Valid.open(record: any): State?
	if type(record) ~= "table" or not Check.whole(record.v) or record.v > Fields.version then return nil end
	if not Valid.lock(record) or not Check.maybe(Check.whole)(record.savedAt) then return nil end
	local made = newest(record)
	if not made then return nil end
	local state = Valid.fresh()
	for name in Fields.list do
		if made[name] ~= nil then state[name] = made[name] end
	end
	return if Valid.state(state) then state else nil
end

return Valid
