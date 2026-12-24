--!strict
-- GAME FILE. What a player keeps between visits. Every field: what a new player has, and the test an old save must pass.
-- A new field: add it here, old saves get its `new`. A field that changes its meaning: raise `version` and turn old saves round in `upgrade`.
local Check = require(script.Parent.Check)
local Config = require(script.Parent.Config)

export type Field = { new: any, ok: Check.Test }

return {
	store = "ClickABox_v1", -- one name per game, never changed after release
	version = 1,
	list = {
		cash = { new = 0, ok = Check.amount }, -- the kit's Money needs this one
		level = { new = 0, ok = Check.between(0, #Config.Levels) },
	} :: { [string]: Field },
	-- Gets a save of an older version, returns it as the newest one.
	upgrade = function(old: any): any
		return old
	end,
}
