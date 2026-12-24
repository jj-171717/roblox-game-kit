-- What a cheater can send: unknown messages, wrong kinds, too many, too early, too late. Run: lune run tests/limits.spec.luau
local roblox = require("@lune/roblox")
local Sim = require("./support/World")
Sim.screen = false
Sim.start()
local Rules, Check, Players = Sim.modules.Rules, Sim.modules.Check, Sim.services.Players
local HUGE, NAN = math.huge, 0 / 0
local calls = {}
Rules.acts.probe = { most = 3, takes = { Check.whole, Check.maybe(Check.text(5)) }, run = function(session, ...) table.insert(calls, { session, ... }) end }
local function send(player, ...) Sim.action.OnServerEvent:Fire(player, ...) end
local function count(...)
	Sim.tick()
	table.clear(calls)
	send(Sim.player, ...)
	return #calls
end

assert(count("probe", 1) == 1 and count("probe", 0, "abcde") == 1, "a good message was thrown away")
for _, junk in { NAN, HUGE, -HUGE, -1, 0.5, 2 ^ 60, "1", {}, true } do
	assert(count("probe", junk) == 0, `took {junk}`)
end
assert(count("probe") == 0 and count("probe", 1, "abcdef") == 0 and count("probe", 1, "\255") == 0 and count("probe", 1, "a", 1) == 0)
for _, kind in { "nothing", 7, {}, true, "__index", "Probe" } do assert(count(kind, 1) == 0) end
send(Sim.player) -- nothing at all
print("ok  only known messages with the right things in them get through")

Sim.tick()
table.clear(calls)
for _ = 1, 10 do send(Sim.player, "probe", 1) end
assert(#calls == 3, "the limit does not hold")
Sim.tick()
send(Sim.player, "probe", 1)
assert(#calls == 4, "the limit never lets go")
for _ = 1, 10 do send(Sim.player, "probe", "junk") end
send(Sim.player, "probe", 1)
assert(#calls == 4, "junk is not counted")
print("ok  no more than so many a second, junk counted too")

table.clear(calls)
Sim.slow = 2
local late = Sim.newPlayer(2)
Players.PlayerAdded:Fire(late)
send(late, "probe", 1)
assert(#calls == 0, "a message before the save was loaded got through")
Sim.skip(2)
send(late, "probe", 1)
assert(#calls == 1)
Players.PlayerRemoving:Fire(late)
send(late, "probe", 1)
assert(#calls == 1, "a message after leaving got through")
send(Sim.newPlayer(3), "probe", 1)
assert(#calls == 1, "a stranger got through")
Sim.skip(3)
Sim.slow = nil
print("ok  nothing before loading, nothing after leaving")

-- Money: nothing but plain amounts, and never below zero.
local Money, session = Sim.modules.Money, calls[1][1]
session.leaving, session.state.cash = false, 100
for _, junk in { NAN, HUGE, -5 } do
	assert(not pcall(Money.add, session, junk) and not pcall(Money.spend, session, junk) and session.state.cash == 100, `cash took {junk}`)
end
assert(Money.spend(session, 100) and not Money.spend(session, 1) and session.state.cash == 0)
session.leaving, session.state.cash = true, 100
assert(not Money.spend(session, 1), "someone who is leaving can still buy")
print("ok  cash takes plain amounts only and never goes below zero")

-- Checks used by saves and messages.
local list, map = Check.list(Check.whole, 3), Check.map(Check.key({ a = 1 }), Check.flag)
assert(list({}) and list({ 1, 2, 3 }) and not list({ 1, 2, 3, 4 }) and not list({ 1, nil, 3 }) and not list({ a = 1 }) and not list({ 1, x = 2 }) and not list(5))
assert(map({}) and map({ a = true }) and not map({ b = true }) and not map({ a = 1 }))
local record = Check.record({ x = Check.amount, y = Check.maybe(Check.amount) })
assert(record({ x = 1 }) and record({ x = 1, y = 2 }) and not record({ y = 2 }) and not record({ x = 1, z = 1 }) and not record(nil))
assert(roblox and Check.between(1, 2)(1.5) and not Check.between(1, 2)(NAN))
print("ok  lists, maps and records are checked to the last field")

session.leaving, session.state.cash = false, 1e300
Money.add(session, 1e300)
assert(Check.amount(session.state.cash), "cash became endless, which cannot be saved")
assert(not Check.map(Check.whole, Check.whole)({ [5] = 1 }), "the store cannot keep number keys")

-- A tick that waits holds up nobody else.
local ticks, tick = {}, Rules.tick
Rules.tick = function(one)
	ticks[one] = (ticks[one] or 0) + 1
	if one.player == Sim.player then coroutine.yield(30) end
end
Players.PlayerAdded:Fire(Sim.newPlayer(4))
for _ = 1, 10 do Sim.tick() end
local most, least = 0, math.huge
for _, count in ticks do most, least = math.max(most, count), math.min(least, count) end
assert(most == 10 and least == 1, `one waiting player stopped the clock: {most} and {least} ticks`)
Rules.tick = tick
print("ok  endless cash, number keys and a waiting tick do no harm")
