-- Buttons sit under the thumbs on phones and tablets, and nothing covers anything. Run: lune run tests/thumbs.spec.luau
local roblox = require("@lune/roblox")
local Boxes = require("./support/Boxes")
local Sim = require("./support/World")
Sim.start()
local M, Input = Sim.modules, Sim.services.UserInputService
local Gui, Menu, gui = M.Gui, M.Menu, Sim.player.PlayerGui
local screen, phase = Gui.screen, Sim.services.ReplicatedStorage.Remotes.Phase
local main, menu = Gui.button.Text, Sim.require("Theme").words.menu

local function button(words)
	for _, node in screen:GetDescendants() do
		if node.ClassName == "TextButton" and node.Text == words then return node end
	end
	error("no button " .. words)
end
local function tap(words)
	button(words).Activated:Fire()
	Sim.advance(0.1)
end

-- The game has one page in the menu; five more make two full rows, and a second round button stands by the first.
local ITEMS, other = { "HOW TO" }, M.Page.new("Other")
for _, words in { "TWO", "THREE", "FOUR", "FIVE", "SIX" } do
	table.insert(ITEMS, words)
	Menu.add(words, {}, function() other.Visible = words == "TWO" end)
end
local second = Gui.round("second", "JOB")

local function send(cash, goal)
	phase:FireClient(Sim.player, "cash", { cash = cash, rate = 1500, gain = 0, why = "sync", goal = goal })
	Sim.advance(0.1)
end
local GOAL = { name = "A long goal name", does = "And what it does for you", cost = 5000 }

local function layout(input, wide, tall)
	Input.PreferredInput, screen.AbsoluteSize = roblox.Enum.PreferredInput[input], roblox.Vector2.new(wide, tall)
	M.Thumbs.all()
	local boxes = { money = Boxes.of(Gui.cash, screen), goal = Boxes.of(Gui.shop, screen) }
	for _, words in { main, menu } do
		assert(Boxes.seen(button(words), screen), `{words} is not there`)
		boxes[words] = Boxes.of(button(words), screen)
	end
	return boxes
end

local function clear(found, size, name)
	for a, one in found do
		assert(one[1] >= 0 and one[2] >= 0 and one[3] <= size[1] and one[4] <= size[2], `{a} leaves the {name}`)
		assert(a == "money" or one[3] - one[1] >= 44 and one[4] - one[2] >= (if a == "badge" then 24 else 44), `{a} is too small on the {name}`)
		for b, two in found do assert(a == b or Boxes.apart(one, two), `{a} covers {b} on the {name}`) end
	end
end

-- The share of the picture that is always covered, the 58 px under Roblox's own bar counted in.
local function covered(found, size)
	local sum = 0
	for _, one in found do sum += (one[3] - one[1]) * (one[4] - one[2]) end
	return sum / (size[1] * (size[2] + 58))
end

local SIZES = { ["small phone"] = { 568, 268, 95, 90, 70 }, phone = { 667, 317, 95, 90, 70 }, ["long phone"] = { 844, 332, 95, 90, 70 }, tablet = { 1024, 710, 170, 210, 120 }, ["big tablet"] = { 1366, 966, 170, 210, 120 } }

-- With the menu open every item is there and covers nothing.
local function opened(found, size, name)
	tap(menu)
	for _, words in ITEMS do
		assert(Boxes.seen(button(words), screen), `{words} is not in the menu`)
		found[words] = Boxes.of(button(words), screen)
	end
	clear(found, size, name)
	tap(menu)
end

-- Roblox's own jump button and thumbstick: 70 on a phone, 120 on a tablet.
local function thumbs(name, s)
	local found = layout("Touch", s[1], s[2])
	local share = covered(found, s)
	assert(share < 0.13, `the buttons cover {share} of the {name}`)
	print(`    {name}: {math.round(share * 1000) / 10}% of the view covered`)
	found.jump = { s[1] - s[3], s[2] - s[4], s[1] - s[3] + s[5], s[2] - s[4] + s[5] }
	found.stick = { 25, s[2] - s[4], 25 + s[5], s[2] - s[4] + s[5] }
	assert(s[1] - found[main][3] < 200, "the main button is by the right thumb")
	assert(Boxes.seen(screen.Unsaved, screen), "no badge")
	found.second, found.badge = Boxes.of(second, screen), Boxes.of(screen.Unsaved, screen)
	found.hint, found.banner = Boxes.of(Gui.hint, screen), Boxes.of(Gui.banner, screen)
	clear(found, s, name)
	found.hint, found.banner = nil, nil -- the open menu lies over the news for a moment
	opened(found, s, name)
end

phase:FireClient(Sim.player, "unsaved", { late = true })
gui.Cards.Card.Yes.Activated:Fire()
for _, cash in { 1.2e6, 10 } do -- the goal card open, then slim
	send(cash, GOAL)
	for name, s in SIZES do thumbs(name, s) end
end
print("ok  three phones and two tablets: thumbs reach the main button, nothing overlaps, no button under 44")

local desk = layout("KeyboardAndMouse", 1200, 700)
desk.second, desk.badge = Boxes.of(second, screen), Boxes.of(screen.Unsaved, screen)
clear(desk, { 1200, 700 }, "computer")
assert(desk[main][1] == 540)
opened(desk, { 1200, 700 }, "computer")
print("ok  with a mouse the main button stays in the middle")

local page = gui.PageHowTo.HowTo
local function folded()
	for _, words in ITEMS do if Boxes.seen(button(words), screen) then return false end end
	return true
end
assert(folded(), "the menu is open by itself")
tap(menu)
assert(not Gui.hint.Visible, "the open menu lies over the hint")
tap(menu)
assert(folded(), "a second tap folds it")
assert(Gui.hint.Visible, "the hint is back")
tap(menu)
tap("HOW TO")
assert(page.Visible and folded(), "a choice folds it")
tap("TWO")
assert(other.Visible and not page.Visible, "two pages at once")
tap(menu)
assert(not other.Visible, "MENU left a page open under its buttons")
tap(menu)
tap("TWO")
Gui.clear()
assert(not other.Visible)
print("ok  one small menu button, one page at a time")

tap(menu)
Gui.busy(true)
Sim.advance(0.1)
assert(folded() and not button(menu).Visible and not Gui.shop.Visible and Gui.cash.Visible ~= false and Gui.button.Visible ~= false)
Gui.busy(false)
Sim.advance(0.1)
assert(button(menu).Visible and Gui.shop.Visible)
send(10, nil)
assert(not Gui.shop.Visible, "a goal card with no goal")
print("ok  while busy only the money and the big button stay, and no goal shows no card")

local two = button("TWO")
M.Menu.count(two, "9/9", true)
assert(button(menu).Count.Visible and two.Count.Text == "9/9")
M.Menu.count(two, "1/9", false)
assert(not button(menu).Count.Visible and two.Count.Visible)
print("ok  a full count is seen without opening the menu")

for _, words in ITEMS do Gui.later(button(words)) end
Sim.advance(0.1)
assert(not button(menu).Visible, "MENU with nothing in it")
Gui.busy(true)
Gui.busy(false)
assert(not two.Visible, "busy showed a button that means nothing yet")
Gui.reveal(two)
Sim.advance(0.1)
assert(two.Visible and button(menu).Visible)
print("ok  MENU is there only when something is in it")
