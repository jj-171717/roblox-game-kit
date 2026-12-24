--!strict
-- Keeps each player's state between visits. One server at a time holds a save: a lock in the save itself says which, and until when.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fields = require(ReplicatedStorage.Shared.Fields)
local Valid = require(script.Parent.Valid)

export type State = Valid.State
export type Trouble = "down" | "locked"
type Session = { owner: string, state: State? }

local HELD = 180 -- seconds a lock lasts without a new save
-- A quick hop between servers finds the old one still saving, so the first tries come fast.
-- A crashed server leaves its lock behind until it runs out, so the rest wait for that.
local QUICK, REST, SLOW, LONGEST = 4, 2, 5, 190
-- Roblox's store has a hiccup now and then: so many seconds until each new try, then it counts as down.
local AGAIN = { 1, 2, 4, 8 }

local server, serial = HttpService:GenerateGUID(false), 0
local sessions: { [Player]: Session } = {}
local pending, closing = 0, false
local Save = {}

local function update(player: Player, transform: (any) -> any): (boolean, any)
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Fields.store):UpdateAsync("User_" .. player.UserId, transform)
	end)
	if not ok then
		warn(`Save store error: {result}`)
	end
	return ok, result
end

local function lease(record: any, owner: string): any
	record.owner, record.expires = owner, os.time() + HELD
	return record
end

type Try = { ok: boolean, record: any, state: State?, broken: boolean }

-- One try for the lock. `record` is there if the save is ours now, `broken` if it is beyond reading.
local function try(player: Player, owner: string): Try
	local out: Try = { ok = false, record = nil, state = nil, broken = false }
	out.ok = update(player, function(old)
		out.record = nil -- Roblox may run this more than once
		local record = if old == nil then { v = Fields.version } else old
		out.state = Valid.open(record)
		out.broken = out.state == nil
		if out.broken then error("this save is broken or from a newer version") end
		if record.owner and record.owner ~= owner and record.expires > os.time() then return nil end -- ours if a failed call got through after all
		out.record = lease(table.clone(record), owner)
		return out.record
	end)
	return out
end

-- Returns what `try` found, or why there is nothing. `docking` is called once if the wait gets long.
local function acquire(player: Player, session: Session, docking: () -> ()): (Try?, Trouble?)
	local deadline, attempt, failed = os.clock() + LONGEST, 0, 0
	while sessions[player] == session and os.clock() < deadline do
		local found = try(player, session.owner)
		if found.ok and found.record then return found, nil end
		if found.ok then attempt += 1 else failed += 1 end
		if found.broken or failed > #AGAIN then return nil, "down" end
		if found.ok and attempt == QUICK then docking() end
		task.wait(if not found.ok then AGAIN[failed] elseif attempt < QUICK then REST else SLOW)
	end
	return nil, "locked"
end

-- The stored record with this visit's state in it. Fields this version does not know stay as they are.
local function filled(old: any, state: State): any
	if not Valid.state(state) then
		error("the state of this visit is broken; the last good save stays")
	end
	local record = table.clone(old)
	for name in Fields.list do
		record[name] = Valid.copy(state[name])
	end
	record.v, record.savedAt = Fields.version, os.time()
	return record
end

-- Returns whether the store answered, and whether this save is in it. The state is read as late as possible, so a slow write never brings back old cash.
local function persist(player: Player, session: Session, final: boolean): (boolean, boolean)
	local written = false -- told here and not by what the store returns: the docs do not say what a refused write gives back
	local ok = update(player, function(old)
		written = false
		if type(old) ~= "table" or old.owner ~= session.owner then return nil end -- expired but untaken is still ours
		if not final and sessions[player] ~= session then return nil end
		local record = if session.state then filled(old, session.state) else table.clone(old)
		written = true
		if not final then return lease(record, session.owner) end
		record.owner, record.expires = nil, nil
		return record
	end)
	if ok and not written and (final or sessions[player] == session) then
		warn("Save lock lost")
	end
	return ok, ok and written
end

-- The last write has no autosave after it, so a failed one is tried again.
local function persistFinal(player: Player, session: Session)
	for attempt = 1, #AGAIN + 1 do
		if persist(player, session, true) then return end
		if AGAIN[attempt] then task.wait(AGAIN[attempt]) end
	end
end

-- Settles a load that may have taken minutes: the player can be gone, or the store down.
local function settle(player: Player, session: Session, found: Try?): boolean
	if sessions[player] == session and found then
		session.state = found.state
		return true
	elseif sessions[player] == session then
		sessions[player] = nil
	elseif found then
		persistFinal(player, session) -- only takes our lock off again
	end
	return false
end

-- Returns the state and the seconds since the last save, or why there is none.
-- Never treat "locked" as a new player: what they own is there.
function Save.load(player: Player, docking: (() -> ())?): (State?, Trouble?, number)
	if closing or sessions[player] then return nil, "down", 0 end
	serial += 1
	local session: Session = { owner = `{server}/{serial}` }
	sessions[player] = session
	pending += 1
	local found, trouble = acquire(player, session, docking or function() end)
	local ours = settle(player, session, found)
	pending -= 1
	if not ours or not found then return nil, trouble or "down", 0 end
	return found.state, nil, math.max(0, os.time() - (found.record.savedAt or os.time()))
end

-- Returns whether it is really stored: a purchase counts only then.
function Save.write(player: Player): boolean
	local session = sessions[player]
	if not session or not session.state then
		return false
	end
	local _, stored = persist(player, session, false)
	return stored
end

-- The last save of a visit, and the lock off. Also stops a load that is still waiting.
function Save.release(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session and session.state then
		pending += 1
		persistFinal(player, session)
		pending -= 1
	end
end

-- For a server that shuts down: nothing new, and wait for what is under way.
function Save.close()
	closing = true
	while pending > 0 do
		task.wait()
	end
end

return Save
