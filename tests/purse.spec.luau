-- Cash reasons, money text and the rolling counter. Run: lune run tests/purse.spec.luau
local Sim = require("./support/World")
Sim.start()
local Gui, Sounds, Config = Sim.modules.Gui, Sim.modules.Sounds, Sim.require("Config")
local phase, player = Sim.services.ReplicatedStorage.Remotes.Phase, Sim.player
local frames = Sim.services.RunService.RenderStepped.handlers
local connections = #frames
local sounds, play = {}, Sounds.play
Sounds.play = function(name, loud, speed)
	if name == "coin" then table.insert(sounds, speed or 1) end
	play(name, loud, speed)
end

local function send(cash, gain, why, rate, goal)
	phase:FireClient(player, "cash", { cash = cash, rate = rate or 2.5, gain = gain, why = why, goal = goal })
end

local function rejoin()
	local players = Sim.services.Players
	players.PlayerRemoving:Fire(player)
	Sim.saved.User_1 = { v = 1, cash = 1160, level = 2 }
	send(5000, 0, "sync")
	table.clear(Sim.sent)
	players.PlayerAdded:Fire(player)
	assert(Gui.cash.Text == "$1.1K   +$2/s", "rejoin kept stale cash or rounded up: " .. Gui.cash.Text)
	assert(Gui.shop.Text == `Golden box\n{Config.Levels[3].does}\n$300` and Gui.shop.Interactable, Gui.shop.Text)
	print("ok  a rejoin shows the saved cash, income and goal at once")
end

local function goalCard()
	send(150, 0, "sync", 0, { name = "Thing", does = "Does it", cost = 300 })
	assert(Gui.shop.Text == "Thing\n$300" and not Gui.shop.Interactable and Gui.shop.BackgroundTransparency > 0, "card should be dim")
	assert(Gui.shop.Fill.Size.X.Scale == 0.5 and Gui.cash.Text == "$150", "half saved: " .. Gui.cash.Text)
	send(400, 0, "sync", 0, { name = "Thing", cost = 300 })
	assert(Gui.shop.Text == "Thing\n$300" and Gui.shop.Interactable and Gui.shop.BackgroundTransparency == 0)
	assert(Gui.shop.Fill.Size.X.Scale == 1 and Gui.purse() == 400)
	print("ok  the goal card is slim and dim while saving, open when it can be bought")
end

local function money()
	for n, label in { [0] = "$0", [950] = "$950", [999] = "$999", [1000] = "$1K", [1051] = "$1K", [1100] = "$1.1K", [1199.5] = "$1.1K", [4999] = "$4.9K", [999999] = "$999.9K", [1000000] = "$1M", [3399999] = "$3.3M" } do
		send(n, 0, "sync")
		assert(Gui.cash.Text == `{label}   +$2.5/s`, `sync {n} should show {label}, got {Gui.cash.Text}`)
	end
	print("ok  money is rounded down to a few letters")
end

local function rolls(cash, gain, why)
	send(cash, gain, why)
	local want = `{Gui.money(cash)}   +$2.5/s`
	if gain < 0 then assert(Gui.cash.Text == want, "counter overstated cash after spending") end
	Sim.advance(1.5)
	assert(Gui.cash.Text == want, `{why} left the counter at {Gui.cash.Text}`)
end

local function rolling()
	Sim.services.GuiService.ReducedMotionEnabled = false
	rolls(100, 0, "sync")
	send(900, 800, "reward")
	Sim.advance(0.3)
	assert(Gui.cash.Text ~= "$900   +$2.5/s" and Gui.cash.Text ~= "$100   +$2.5/s", "no roll: " .. Gui.cash.Text)
	Sim.advance(1.5)
	for i = 1, 5 do rolls(900 + i, 1, "earn") end
	rolls(90, -815, "spend")
	Sim.services.GuiService.ReducedMotionEnabled = true
	send(500, 410, "reward")
	assert(Gui.cash.Text == "$500   +$2.5/s", "rolled with reduced motion")
	print("ok  the counter rolls up and ends exact, debits and reduced motion show at once")
end

local function flying()
	local count, pool = 0, 0
	for _, item in Gui.screen:GetChildren() do
		if item.Name ~= "Coin" then continue end
		pool += 1
		if item.Visible then count += 1 end
	end
	assert(pool == 8, `expected a fixed pool of 8 coins, got {pool}`)
	return count
end

local function income()
	Sim.services.GuiService.ReducedMotionEnabled = false
	Sim.advance(2)
	local seen = 0
	for i = 1, 10 do
		send(500 + i, 1, "earn", 1)
		Sim.advance(0.05)
		seen += flying()
		Sim.advance(1)
	end
	assert(seen == 2, `{seen} small coins in ten seconds of income`)
	print("ok  income sends one small coin every fifth second")
end

local function handful(gain, rate, want)
	table.clear(sounds)
	send(600, gain, "reward", rate)
	Sim.advance(0.45)
	assert(flying() == want, `{flying()} coins for {gain} at {rate}, not {want}`)
	Sim.advance(1.5)
	assert(flying() == 0 and #sounds == 1, `{flying()} coins and {#sounds} sounds after`)
end

local function coins()
	handful(1, 0, 1)
	handful(3, 0, 3)
	handful(20, 10, 2)
	handful(1000, 2, 8)
	table.clear(sounds)
	Sim.services.GuiService.ReducedMotionEnabled = true
	send(900, 225, "reward")
	Sim.advance(1.5)
	assert(flying() == 0 and #sounds == 0, "coins with reduced motion")
	assert(#frames == connections, "cash messages leaked frame connections")
	print("ok  a reward sends 1 to 8 coins by its size beside the income, and one sound")
end

-- Through the real server: it tells the payment with the old goal, then the new goal.
local function purchase()
	Sim.services.Players.PlayerRemoving:Fire(player)
	Sim.saved.User_1 = { v = 1, cash = 20, level = 0 }
	Sim.services.Players.PlayerAdded:Fire(player)
	table.clear(sounds)
	Sim.action:FireServer("buy")
	assert(#sounds == 1 and sounds[1] == 1.3, `{#sounds} sounds for a purchase`)
	assert(Gui.cash.Text == "$10" and Gui.shop.Text:match("^Little helper"), Gui.cash.Text)
	Sim.action:FireServer("buy")
	assert(#sounds == 1, "a refused purchase made a sound")
	print("ok  only a real purchase sounds like one")
end

for _, test in { rejoin, goalCard, money, rolling, income, coins, purchase } do test() end
