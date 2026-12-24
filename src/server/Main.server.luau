--!strict
-- KIT. Lets players in, keeps their save, checks every message from a device, and runs the game's own code (Rules.luau) around that.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Rules = require(script.Parent.Rules)
local Light = require(script.Parent.Light)
local Money = require(script.Parent.Money)
local Save = require(script.Parent.Save)
local Valid = require(script.Parent.Valid)

local Phase, words = Remotes.Phase, Theme.words
local AUTOSAVE = 60
local sessions: { [Player]: Money.Session } = {}

-- A card stays on screen until its button is tapped or the next card comes. No text takes it away.
local function card(player: Player, text: string?, button: string?)
	Phase:FireClient(player, "card", { text = text, button = button })
end

-- Two failed saves in a row light a red sign; it goes out when saving works again.
local function save(session: Money.Session)
	if not session.canSave then
		return
	end
	local before = session.failed
	session.failed = if Save.write(session.player) then 0 else before + 1
	if session.failed == 2 then
		Phase:FireClient(session.player, "unsaved", { late = true })
	elseif session.failed == 0 and before >= 2 then
		Phase:FireClient(session.player, "unsaved", { over = true })
	end
end

-- Returns what to play with. A save that is held elsewhere is never replaced by an empty one.
local function restore(player: Player): (Save.State?, boolean, number)
	local state, trouble, away = Save.load(player, function()
		card(player, words.docking)
	end)
	card(player, nil)
	if state then
		return state, true, away
	elseif trouble == "locked" then
		player:Kick(words.locked)
		return nil, false, 0
	end
	Phase:FireClient(player, "unsaved", {})
	return Valid.fresh(), false, 0
end

local function join(player: Player)
	if sessions[player] then return end -- both told of and found on the list
	local session: Money.Session = { player = player, state = {}, ready = false, leaving = false, canSave = false, failed = 0, calls = {}, rate = 0, goal = nil, data = {} }
	sessions[player] = session
	local state, canSave, away = restore(player)
	if not state or sessions[player] ~= session then
		return -- they left while the store was answering
	end
	session.state, session.canSave = state, canSave
	Rules.joined(session, away)
	session.ready = true
	Money.sync(session)
end

-- The game's last words must not keep the save from being written.
local function leave(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session and session.ready then
		session.leaving = true
		local ok, problem = pcall(Rules.left, session)
		if not ok then warn(`Rules.left: {problem}`) end
	end
	Save.release(player)
end

-- What a device sends is believed only if the game knows the message, it does not come too often, and everything in it is of the right kind.
local function fits(session: Money.Session, kind: any, given: { [number]: any, n: number }): boolean
	local act = if type(kind) == "string" then Rules.acts[kind] else nil
	if not act or not session.ready or given.n > #act.takes then
		return false
	end
	local calls = (session.calls[kind] or 0) + 1
	session.calls[kind] = calls
	if calls > act.most then
		return false
	end
	for i, test in act.takes do
		if not test(given[i]) then return false end
	end
	return true
end

Remotes.Action.OnServerEvent:Connect(function(player, kind, ...)
	local session = sessions[player]
	if session and fits(session, kind, table.pack(...)) then
		Rules.acts[kind].run(session, ...)
	end
end)

local function tick(session: Money.Session)
	if session.ready then
		Money.earn(session)
		Rules.tick(session)
	end
end

-- One player's trouble must never stop the clock for the others. A tick that waits runs in its own thread, and only once at a time.
local function tryTick(session: Money.Session)
	if session.data.ticking then return end
	session.data.ticking = true
	local ok, problem = pcall(tick, session)
	session.data.ticking = false
	if not ok and not session.data.warned then
		session.data.warned = true
		warn(`Tick of {session.player.Name}: {problem}`)
	end
end

Light.apply()
Rules.start(sessions)
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
game:BindToClose(function()
	for player in table.clone(sessions) do
		task.spawn(leave, player)
	end
	Save.close()
end)

local seconds = 0
while task.wait(1) do
	seconds += 1
	for _, session in table.clone(sessions) do
		session.calls = {}
		task.spawn(tryTick, session)
		if seconds % AUTOSAVE == 0 then
			task.spawn(save, session)
		end
	end
end
