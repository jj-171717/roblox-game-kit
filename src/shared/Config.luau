--!strict
-- GAME FILE. Every number of the game, in one place.
local Config = {}

Config.Box = { pay = 1, reach = 14, at = Vector3.new(0, 3, -12), size = 6 }

-- Each level: its price, what every click pays, and what comes in by itself each second.
Config.Levels = {
	{ name = "Bigger box", does = "Every click pays 3", cost = 10, pay = 3, rate = 0 },
	{ name = "Little helper", does = "Clicks by itself", cost = 60, pay = 3, rate = 2 },
	{ name = "Golden box", does = "Every click pays 12", cost = 300, pay = 12, rate = 5 },
}

Config.Away = { share = 0.1, most = 8 * 3600 } -- part of the income while away, for so many seconds at most

return Config
