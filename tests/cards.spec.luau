-- The card that waits for a tap, the yes-or-no question and the NOT SAVING badge. Run: lune run tests/cards.spec.luau
local Sim = require("./support/World")
Sim.start()
local Cards, Gui, words = Sim.modules.Cards, Sim.modules.Gui, Sim.require("Theme").words
local phase = Sim.services.ReplicatedStorage.Remotes.Phase
local panel, badge = Sim.player.PlayerGui.Cards.Card, Gui.screen.Unsaved
local yes, no, text = panel.Yes, panel.No, panel.Words

local function send(kind, info) phase:FireClient(Sim.player, kind, info) end

local function plain()
	assert(not panel.Visible and not badge.Visible, "something shows before any news")
	send("card", { text = "Hello", button = "GO" })
	assert(panel.Visible and text.Text == "Hello" and yes.Text == "GO" and yes.Visible and not no.Visible)
	assert(not Gui.hint.Visible, "the hint shows behind a card")
	Sim.advance(10)
	assert(panel.Visible, "a card left by itself")
	yes.Activated:Fire()
	assert(not panel.Visible and Gui.hint.Visible)
	send("card", { text = "Wait" })
	assert(panel.Visible and not yes.Visible, "a card with no button has one")
	send("card", {})
	assert(not panel.Visible and Gui.hint.Visible, "no text takes the card away")
	print("ok  a card waits for its tap, or for the next card")
end

local done = 0
local function ask() Cards.ask("Sure?", "DO IT", function() done += 1 end) end

local function asking()
	ask()
	assert(panel.Visible and no.Visible and no.Text == words.notYet and text.Text == "Sure?" and yes.Text == "DO IT")
	no.Activated:Fire()
	assert(not panel.Visible and done == 0, "NOT YET did it")
	yes.Activated:Fire()
	assert(done == 0, "a closed question still answers")
	ask()
	yes.Activated:Fire()
	yes.Activated:Fire() -- a second tap on a shut card
	assert(done == 1 and not panel.Visible, `done {done} times`)
	print("ok  a question is answered only by its big button, once")
end

local function replaced()
	ask()
	send("card", { text = "Other news", button = words.ok })
	assert(not no.Visible, "the next card kept NOT YET")
	yes.Activated:Fire()
	assert(done == 1, "the next card's button answered the old question")
	print("ok  the next card replaces a question, answer and all")
end

local function fresh()
	send("unsaved", {})
	assert(badge.Visible and badge.Text == words.notSaving and panel.Visible and text.Text == words.unsaved and yes.Text == words.ok)
	yes.Activated:Fire()
	assert(badge.Visible and not panel.Visible, "OK took the badge away")
	print("ok  a visit that cannot be saved says so, and the red badge stays")
end

local function late()
	send("unsaved", { late = true })
	assert(badge.Visible and text.Text == words.stopped)
	send("unsaved", { over = true })
	assert(not badge.Visible and not panel.Visible and Gui.banner.Text == words.savedAgain)
	send("unsaved", { late = true })
	send("card", { text = "Other news", button = words.ok })
	send("unsaved", { over = true })
	assert(panel.Visible and text.Text == "Other news", "saving again shut another card")
	yes.Activated:Fire()
	print("ok  saving that stops and comes back: badge and card follow")
end

-- The store goes down for two autosaves, through the real server.
local function outage()
	Sim.storeDown = true
	for _ = 1, 125 do Sim.tick() end
	assert(badge.Visible and text.Text == words.stopped, "two failed saves light no sign")
	Sim.storeDown = false
	for _ = 1, 60 do Sim.tick() end
	assert(not badge.Visible and not panel.Visible, "the sign stayed")
	print("ok  a store outage reaches the screen and leaves it")
end

for _, test in { plain, asking, replaced, fresh, late, outage } do test() end
