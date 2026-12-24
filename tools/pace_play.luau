-- GAME FILE. How a player of this game plays one second; tools/pace.luau calls it.
-- `n`: clicks this second. `send` is what the screen would fire at the server, so its rate limits apply.
local roblox = require("@lune/roblox")

return function(Sim, player, n: number, send: (string, ...any) -> ())
	if not player.Character then -- the box only counts clicks from close by
		player.LoadCharacterAsync()
		player.Character:PivotTo(roblox.CFrame.new(Sim.require("Config").Box.at))
	end
	for _ = 1, n do
		send("click")
	end
	send("buy")
end
