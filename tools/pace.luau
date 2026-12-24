-- How long each goal lasts, by the game's own rules: lune run tools/pace.luau [fast clicks] [slow clicks] (a second).
-- The server runs on tests/support/World; how a player plays is the game's tools/pace_play.luau.
-- Flags waits over 3 minutes, and a goal not reached in 4 hours (nothing after it can be reached either).
local Sim = require("../tests/support/World")
local play = require("./pace_play")
local args = require("@lune/process").args

local LONG, NEVER, GOALS = 3 * 60, 4 * 3600, 100 -- the last one ends a game whose goals never end

Sim.screen = false
Sim.start()

local function join(id)
	Sim.player = Sim.newPlayer(id)
	Sim.services.Players.PlayerAdded:Fire(Sim.player)
	return Sim.player
end

local function goalOf(player, last)
	local info = Sim.last("cash", player)
	table.clear(Sim.sent) -- or it grows by thousands a minute
	if info then return info.goal end
	return last
end

local function row(name, waited, at, flag)
	print(string.format("%-22s %8.1f %8.1f  %s", name, waited / 60, at / 60, flag))
end

local function send(kind, ...)
	Sim.action.OnServerEvent:Fire(Sim.player, kind, ...)
end

local function key(goal)
	return goal and `{goal.name} {goal.cost}`
end

-- Plays second by second until there is no goal left, or one takes too long.
local function run(player, clicks)
	local goal, since, seconds, done = goalOf(player), 0, 0, 0
	if not goal then return print("no goal is set: nothing to time") end
	while goal and done < GOALS do
		seconds += 1
		play(Sim, player, math.floor(clicks * seconds) - math.floor(clicks * (seconds - 1)), send)
		Sim.tick()
		local now = goalOf(player, goal)
		if key(now) ~= key(goal) then
			row(goal.name, seconds - since, seconds, if seconds - since > LONG then "TOO LONG" else "")
			goal, since, done = now, seconds, done + 1
		elseif seconds - since >= NEVER then
			return row(goal.name, seconds - since, seconds, "NEVER REACHED")
		end
	end
end

math.randomseed(42)
for i, kind in { "fast", "slow" } do
	local clicks = tonumber(args[i]) or ({ 6, 2 })[i]
	print(`\n{kind} player, {clicks} clicks a second`)
	print(string.format("%-22s %8s %8s", "goal", "wait min", "at min"))
	local player = join(100 + i)
	run(player, clicks)
	Sim.services.Players.PlayerRemoving:Fire(player)
end
