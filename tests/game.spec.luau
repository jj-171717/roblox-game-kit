-- Click a Box from the player's side, through the real server. Run: lune run tests/game.spec.luau
local roblox = require("@lune/roblox")
local Sim = require("./support/World")
Sim.start()
local M, Config, Theme = Sim.modules, Sim.require("Config"), Sim.require("Theme")
local Gui, Input = M.Gui, Sim.services.UserInputService
local gui, spot = Sim.player.PlayerGui, roblox.CFrame.new(Config.Box.at)
local TOUCH = { UserInputType = roblox.Enum.UserInputType.Touch, KeyCode = roblox.Enum.KeyCode.Unknown }
local box = Sim.workspace.Box
local heard, play = {}, M.Sounds.play
M.Sounds.play = function(name, loud, speed)
	table.insert(heard, name)
	play(name, loud, speed)
end

local function cash() return Gui.purse() end
local function click() Gui.button.InputBegan:Fire(TOUCH) end
local function key(code, processed)
	Input.InputBegan:Fire({ KeyCode = roblox.Enum.KeyCode[code], UserInputType = roblox.Enum.UserInputType.Keyboard }, processed or false)
end

local function reach()
	click()
	assert(cash() == 0, "paid with no character")
	Sim.player:LoadCharacterAsync()
	Sim.player.Character:PivotTo(spot + roblox.Vector3.new(Config.Box.reach + 1, 0, 0))
	click()
	assert(cash() == 0 and Gui.banner.Text == "", "paid from too far")
	Sim.player.Character:PivotTo(spot)
	click()
	assert(cash() == 1 and Gui.banner.Text == "+$1", "no pay or no +$1")
	assert(box.Size.X > Config.Box.size and table.find(heard, "thump"), "no pop or sound")
	Sim.advance(1.5)
	assert(Gui.cash.Text == "$1", Gui.cash.Text)
	print("ok  a press at the box pays, pops and sounds; from too far away it pays nothing")
end

local function keys()
	key("F")
	key("ButtonR2")
	assert(cash() == 3, `keys paid {cash() - 1}`)
	key("F", true)
	key("G")
	Gui.button.InputBegan:Fire({ UserInputType = roblox.Enum.UserInputType.MouseMovement })
	assert(cash() == 3, "a typed or passing input clicked")
	print("ok  F and R2 press too, typing and passing over do not")
end

local function buying()
	Sim.tick()
	Gui.shop.Activated:Fire()
	assert(cash() == 3 and Gui.shop.Text:match("^Bigger box"), "bought without the money")
	for _ = 1, 7 do click() end
	assert(cash() == 10 and Gui.shop.Interactable)
	Sim.tick()
	Gui.shop.Activated:Fire()
	assert(cash() == 0 and Gui.shop.Text:match("^Little helper"), Gui.shop.Text)
	assert(Gui.banner.Text == "Bigger box!", "no shout: " .. Gui.banner.Text)
	click()
	assert(cash() == Config.Levels[1].pay, "level 1 pays " .. cash())
	print("ok  the goal card buys, the shout shows, and level 1 pays more")
end

local function menu()
	Sim.advance(0.1)
	local button = Gui.screen[Theme.words.menu]
	local item, page = Gui.screen.Fold["HOW TO"], gui.PageHowTo.HowTo
	assert(button.Visible and not Gui.screen.Fold.Visible and not page.Visible)
	button.Activated:Fire()
	assert(Gui.screen.Fold.Visible)
	item.Activated:Fire()
	assert(page.Visible and not Gui.screen.Fold.Visible)
	for _, node in page:GetChildren() do
		if node.ClassName == "TextButton" then node.Activated:Fire() end
	end
	assert(not page.Visible, "X left the page open")
	print("ok  MENU opens HOW TO and X closes it")
end

local function hush(service)
	for _, old in service:GetChildren() do
		if old.ClassName == "Sound" then old:Destroy() end
	end
end

local function effects()
	M.Sounds.mute("music", true)
	local groups = Sim.services.SoundService
	assert(M.Sounds.loop("coin").Looped and M.Sounds.loop("nothing") == nil)
	hush(groups)
	M.Sounds.play("win")
	local names = {}
	for _, sound in groups:GetChildren() do
		if sound.ClassName == "Sound" then names[sound.Name] = sound.SoundId end
	end
	assert(names.win and names.thump, "the layer of a sound is missing")
	local made = Sim.require("Parts").new("Sound", Sim.workspace, {})
	Sim.workspace.DescendantAdded:Fire(made)
	assert(made.SoundGroup.Name == "effects", "a sound of the world has no switch")
	print("ok  sounds play with their layers, and a world sound goes with the effects")
end

local function particles()
	local Fx = Sim.require("Fx")
	local ghost = Fx.ghost(Config.Box.at, 1)
	local smoke = Fx.smoke(ghost, Theme.colours.text, { Rate = 10 })
	Fx.burst(smoke, 4)
	Fx.glitter(ghost, Theme.colours.coin, {})
	Fx.ring(Config.Box.at, Theme.colours.coin, 10, 1)
	assert(smoke.Rate == 10 and smoke:HasTag("AmbientFx"))
	Sim.advance(1.2)
	assert(ghost.destroyed, "an effect stayed in the world")
	print("ok  effects are made and cleared away")
end

for _, test in { reach, keys, buying, menu, effects, particles } do test() end
