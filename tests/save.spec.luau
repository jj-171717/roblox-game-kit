-- What is stored, and who may touch it: rejoining, locks, two servers, a store in trouble, shutdown. Run: lune run tests/save.spec.luau
local Sim = require("./support/World")
Sim.screen = false
Sim.start()
local Players, Fields, Valid = Sim.services.Players, Sim.require("Fields"), Sim.require("Valid")
local A = Sim.modules.Save

local function record(id) return Sim.saved[`User_{id}`] end
local function clock() return 100000 + math.floor(Sim.now) end
local function pass(seconds) for _ = 1, seconds * 4 do Sim.skip(0.25) end end
-- A visit to a server, past Main: the load runs in its own thread.
local function visit(server, id, seconds)
	local out = { player = Sim.newPlayer(id) }
	Players.children[#Players.children] = nil -- known to this test only
	out.player.props.Parent = nil
	local thread = coroutine.create(function() out.state, out.trouble, out.away = server.load(out.player, function() out.docking = true end); out.done = true end)
	Sim.run(thread)
	pass(seconds or 0)
	return out
end
local function stop(server, guest, seconds)
	Sim.run(coroutine.create(function() server.release(guest.player) end))
	pass(seconds or 0)
end
local function write(server, guest)
	local stored
	Sim.run(coroutine.create(function() stored = server.write(guest.player) end))
	return stored
end

local function rejoin()
	assert(record(1).owner and record(1).expires == clock() + 180, "a new player holds the lock")
	Players.PlayerRemoving:Fire(Sim.player)
	assert(not record(1).owner and not record(1).expires and record(1).savedAt == clock() and record(1).cash == 0 and record(1).v == Fields.version)
	local a = visit(A, 2)
	a.state.cash = 50
	assert(write(A, a) and record(2).cash == 50)
	a.state.cash = 60
	stop(A, a)
	assert(record(2).cash == 60 and not record(2).owner, "the last save has the last cash")
	pass(100)
	a = visit(A, 2)
	assert(a.state.cash == 60 and a.away == 100, `away {a.away}`)
	stop(A, a)
	print("ok  a visit is kept, and the time away is known")
end

local function shapes()
	Sim.saved.User_3 = { v = Fields.version }
	local a = visit(A, 3)
	for name, field in Fields.list do assert(field.ok(a.state[name]), `{name} is missing from an old save`) end
	stop(A, a)
	Sim.saved.User_3.later = "a field of a newer script"
	a = visit(A, 3)
	stop(A, a)
	assert(record(3).later == "a field of a newer script", "an unknown field was thrown away")
	for reason, broken in { ["below zero"] = { v = 1, cash = -1 }, ["not a number"] = { v = 1, cash = 0 / 0 }, endless = { v = 1, cash = math.huge }, text = { v = 1, cash = "9" }, newer = { v = Fields.version + 1, cash = 5 }, ["no version"] = { cash = 5 }, ["odd lock"] = { v = 1, owner = 5, expires = 1 }, list = "x" } do
		Sim.saved.User_3 = broken
		local guest = visit(A, 3, 1)
		assert(guest.done and not guest.state and guest.trouble == "down" and record(3) == broken, `{reason}: a broken save was loaded or changed`)
	end
	print("ok  missing fields are filled, unknown ones stay, broken and newer saves are never touched")
end

local function upgrades()
	local version, upgrade = Fields.version, Fields.upgrade
	Fields.version, Fields.upgrade = version + 1, function(old) return { cash = old.cash * 2 } end
	Sim.saved.User_4 = { v = version, cash = 21 }
	local a = visit(A, 4)
	assert(a.state.cash == 42 and record(4).cash == 21, "the old save stays until the first real save")
	stop(A, a)
	assert(record(4).cash == 42 and record(4).v == version + 1)
	Fields.upgrade = function() error("a slip in the upgrade") end
	Sim.saved.User_4 = { v = version, cash = 21 }
	a = visit(A, 4, 1)
	assert(not a.state and record(4).cash == 21, "a failed upgrade wiped a save")
	Fields.version, Fields.upgrade = version, upgrade
	print("ok  an older save is turned round once, and a slip in that never wipes it")
end

local function secondServer()
	Sim.services.HttpService.GenerateGUID = function() return "server-b" end
	Sim.modules.Save = nil
	local B = Sim.require("Save")
	Sim.modules.Save = A
	return B
end

local function twoServers()
	local B, a = secondServer(), visit(A, 5)
	a.state.cash = 50
	write(A, a)
	local b = visit(B, 5, 12)
	assert(not b.done and b.docking and record(5).cash == 50, "the second server took a held lock")
	pass(175)
	assert(b.state and b.state.cash == 50, "a lock that ran out was not taken over")
	a.state.cash = 999
	assert(not write(A, a), "the old server says it saved")
	stop(A, a)
	assert(record(5).cash == 50 and record(5).owner:match("^server%-b"), "the old server overwrote the new one")
	stop(B, b)
	print("ok  two servers: one holds the save, the old one cannot overwrite")
	return B
end

local function quickHop(B)
	local a = visit(A, 6)
	local b = visit(B, 6, 3)
	stop(A, a)
	pass(3)
	assert(b.state and not b.docking, "a quick hop waits too long")
	stop(B, b)
	print("ok  a quick hop to another server is quick")
end

local function trouble()
	Sim.storeDown = true
	local calls, a = Sim.calls, visit(A, 7, 20)
	assert(a.done and a.trouble == "down" and Sim.calls == calls + 5 and not record(7), "four more tries, then it is down")
	Sim.storeDown = false
	Sim.failures = 2
	a = visit(A, 7, 5)
	assert(a.state and a.state.cash == 0, "a hiccup was not waited out")
	print("ok  a store in trouble: bounded tries, a hiccup is waited out")
	return a
end

local function outage(a)
	Sim.storeDown = true
	pass(200)
	assert(not write(A, a), "a failed save counts as stored")
	Sim.storeDown = false
	a.state.cash = 70
	assert(write(A, a) and record(7).cash == 70 and record(7).expires > clock(), "saving stayed off after an outage")
	a.state.cash, Sim.failures = 90, 2
	stop(A, a, 5)
	assert(record(7).cash == 90 and not record(7).owner, "the last save was not tried again")
	print("ok  saving comes back after an outage, and the last save is retried")
end

local function late()
	local a = visit(A, 8)
	a.state.cash, Sim.slow = 5, 3
	Sim.run(coroutine.create(function() A.write(a.player) end))
	a.state.cash = 9
	pass(4)
	assert(record(8).cash == 9, "a slow save brought back old cash")
	a.state.cash = 0 / 0
	Sim.slow = nil
	assert(not write(A, a) and record(8).cash == 9, "a broken state was stored")
	stop(A, a, 5)
	print("ok  slow saves carry the newest cash, broken ones are refused")
end

local function early()
	Sim.slow = 1
	Sim.saved.User_9 = { v = 1, cash = 12 }
	local a = visit(A, 9)
	stop(A, a, 5)
	Sim.slow = nil
	assert(not a.state and record(9).cash == 12 and not record(9).owner, "leaving during a load left the lock behind")
	print("ok  leaving during a load unlocks and changes nothing")
end

local function shutdown()
	Sim.saved = {}
	local guests = {}
	for id = 21, 24 do
		guests[id] = Sim.newPlayer(id)
		Players.PlayerAdded:Fire(guests[id])
	end
	Sim.slow = 2
	for _, close in Sim.close do Sim.run(coroutine.create(close)) end
	pass(5)
	Sim.slow = nil
	for id = 21, 24 do assert(record(id).savedAt and not record(id).owner, "a player was not saved at shutdown") end
	Players.PlayerAdded:Fire(Sim.newPlayer(25))
	assert(not record(25), "a closing server took a new save")
	print("ok  a server that shuts down saves everyone and lets go")
end

rejoin()
shapes()
upgrades()
quickHop(twoServers())
outage(trouble())
late()
early()
shutdown()
