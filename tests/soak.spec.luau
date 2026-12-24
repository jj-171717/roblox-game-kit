-- Four players doing anything, with nonsense in between, for an hour, while the store has bad moments. Run: lune run tests/soak.spec.luau
-- It sends every message Rules.acts knows, so a new game is covered without a change here.
local roblox = require("@lune/roblox")
local Sim = require("./support/World")
Sim.screen = false
Sim.start()
local Rules, Valid, Players = Sim.modules.Rules, Sim.modules.Valid, Sim.services.Players
math.randomseed(5)
local guests = { Sim.player }
local JUNK = { 0 / 0, math.huge, -math.huge, 1e300, "x", {}, true, -1, 0.5, 5e9, 1, 2 }
local KINDS = { "nothing", 7 }
for kind in Rules.acts do table.insert(KINDS, kind) end
local function junk() return JUNK[math.random(#JUNK)] end

local function enter(id)
	local player = Sim.newPlayer(id)
	guests[id] = player
	player:LoadCharacterAsync()
	Players.PlayerAdded:Fire(player)
end

local hops = 0
local function hop(id)
	hops += 1
	Players.PlayerRemoving:Fire(guests[id])
	guests[id].Parent = nil
	Sim.skip(4) -- the last save may need its three tries
	enter(id)
end

local function act(id)
	local player, dice = guests[id], math.random()
	if dice < 0.01 then return hop(id) end
	if dice < 0.1 then player.Character:PivotTo(roblox.CFrame.new(math.random(-60, 60), 3, math.random(-60, 60))) end
	local kind = KINDS[math.random(#KINDS)]
	if dice < 0.4 then Sim.action.OnServerEvent:Fire(player, kind, junk(), junk(), junk()) else Sim.action.OnServerEvent:Fire(player, kind) end
end

local function check()
	for key, record in Sim.saved do
		assert(Valid.open(record), `{key} holds a broken save`)
	end
end

Sim.player:LoadCharacterAsync()
for id = 2, 4 do enter(id) end
for second = 1, 3600 do
	if second % 300 == 0 then Sim.failures = 2 end
	for id = 1, 4 do
		for _ = 1, 3 do act(id) end
	end
	Sim.tick()
	check()
end
for _, player in guests do Players.PlayerRemoving:Fire(player) end
for _ = 1, 10 do Sim.skip(1) end
for key, record in Sim.saved do assert(not record.owner, `{key} is still locked`) end
for _, text in Sim.warnings do assert(text:find("Save store error", 1, true), text) end
assert(hops > 20, `the hour was too quiet: {hops} rejoins`)
print(`ok  an hour of four players, nonsense and a shaky store: no errors, no broken save, {hops} rejoins`)
