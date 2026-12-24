--!strict
-- GAME FILE. How this game looks, sounds and speaks. The kit draws every button, page and sound from here, so another game is another Theme.
local rgb = Color3.fromRGB

local Theme = {}

Theme.name = "Click a Box"
Theme.font = Enum.Font.FredokaOne

Theme.colours = {
	text = rgb(255, 250, 240), -- words on any panel
	ink = rgb(40, 44, 66), -- words on the bright button, and the rim round loose words
	bright = rgb(255, 196, 64), -- the one thing to do now
	buy = rgb(52, 168, 96), -- can be bought
	button = rgb(76, 110, 196), -- any other button
	panel = rgb(44, 50, 84), -- pages and cards
	cell = rgb(66, 76, 122), -- a box on a page
	rim = rgb(150, 176, 255), -- the line round buttons and pages
	alarm = rgb(200, 60, 60), -- close, not saving, needs a look
	good = rgb(150, 230, 170),
	coin = rgb(255, 210, 80),
	ground = rgb(112, 170, 96),
}
Theme.round = 12 -- corners, in pixels

Theme.words = {
	cash = "$", -- before every amount
	perSecond = "/s",
	main = "CLICK",
	menu = "MENU",
	docking = "Your save is still in use by another server.\nThis can take up to 3 minutes. Everything is safe.",
	locked = "Your save is still in use by another server. Nothing is lost. Please try again in a minute.",
	unsaved = "Saving is off right now.\nYou can play, but this visit will not be kept.",
	stopped = "Saving has stopped for the moment.\nStay until the red sign goes away, or the last minutes are lost.",
	savedAgain = "Your game is being saved again",
	notSaving = "NOT SAVING",
	ok = "OK",
	notYet = "NOT YET",
	howTo = "HOW TO",
	howToLines = { "Stand by the box and press CLICK.", "Tap the card under your money to buy.", "Later the box earns by itself." },
}

-- `with` names quieter layers played together: a bright edge over a low thump. Listen to every id in Studio before release.
export type Sound = { id: number | string, volume: number, speed: number?, with: { string }?, seconds: number?, group: string? }
Theme.sounds = {
	thump = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.5, speed = 0.6 },
	tap = { id = "rbxasset://sounds/action_jump_land.mp3", volume = 0.35, speed = 1.5 },
	coin = { id = 9116741241, volume = 0.5 },
	win = { id = 9043144476, volume = 0.5, with = { "thump" }, seconds = 8 },
} :: { [string]: Sound }

-- The light of the place, class by class (server/Light.luau). LightingStyle and PrioritizeLightingQuality are set by hand in Studio.
Theme.light = {
	Lighting = { ClockTime = 15.5, Brightness = 2, GlobalShadows = true, ShadowSoftness = 0.2, Ambient = rgb(96, 100, 128), OutdoorAmbient = rgb(130, 134, 160), EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.6 },
	Atmosphere = { Density = 0.28, Haze = 1.2, Color = rgb(200, 214, 235), Decay = rgb(110, 130, 170) },
	BloomEffect = { Intensity = 0.2, Size = 16, Threshold = 1.7 },
	ColorCorrectionEffect = { Contrast = 0.08, Saturation = 0.05 },
} :: { [string]: { [string]: any } }

return Theme
