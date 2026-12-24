-- The kit belongs to no game: no word of an older game in it, and no colour, font or sound id outside the game's own files. Run: lune run tests/words.spec.luau
local fs = require("@lune/fs")
local OLD = { "ship", "sky", "deck", "hook", "captain", "cloud", "salvage", "storm", "harbour", "winch", "rope", "machine", "berth", "voyage" }
local GAME = { ["Theme.luau"] = true, ["Config.luau"] = true, ["Fields.luau"] = true, ["Rules.luau"] = true, ["Play.luau"] = true, ["Meshes.luau"] = true }
local OUTSIDE = { "Color3%.fromRGB", "Enum%.Font", "rbxassetid://%d", "SoundId = \"" }

local function each(folder, visit)
	for _, name in fs.readDir(folder) do
		if name:match("%.luau$") and not GAME[name] then visit(`{folder}/{name}`, fs.readFile(`{folder}/{name}`)) end
	end
end

local files = 0
for _, folder in { "src/shared", "src/server", "src/client", "tests/support", "tools" } do
	each(folder, function(path, text)
		files += 1
		for _, word in OLD do
			for _, form in { word, word .. "s" } do assert(not text:lower():find(`%f[%a]{form}%f[%A]`), `{path} speaks of a {word}`) end
		end
		for _, pattern in if folder:find("^src") then OUTSIDE else {} do assert(not text:find(pattern), `{path} has {pattern} of its own; it belongs in Theme`) end
	end)
end
assert(files > 20, "the kit's files were not found")
print(`ok  {files} kit files speak of no older game, and take every colour, font and sound from Theme`)
