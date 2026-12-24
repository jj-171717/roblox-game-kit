-- EVERY UPLOAD NEEDS THE OWNER'S YES FIRST: ask, and wait for it, before running this.
-- Run in Studio (Edit). Uploads content/gamekit/<name>.png for each name below (needs the asset:write Assistant
-- permission) and returns { name = id } as JSON; put the ids in the game's own file.
-- Ids already made are kept in ServerStorage.PictureIds (save the place). After changing a picture, delete its entry there.
local GAME = "Game" -- goes before every asset name
local NAMES = {} -- file names without .png, e.g. { "logo" }
local LIMIT = 20 -- new uploads a run
local Assets = game:GetService("AssetService")
local Store = game:GetService("ServerStorage")

local kept = Store:FindFirstChild("PictureIds") or Instance.new("Folder")
kept.Name, kept.Parent = "PictureIds", Store

local function upload(name)
	local image = Assets:CreateEditableImageAsync(Content.fromUri(`rbxasset://gamekit/{name}.png`))
	local made = Assets:CreatePlatformContentAsync(image, Enum.AssetType.Image, { Name = `{GAME} {name}` })
	image:Destroy()
	local value = Instance.new("StringValue")
	value.Name, value.Value, value.Parent = name, `rbxassetid://{string.match(made.Uri, "%d+")}`, kept
	return value
end

local ids, made, failed = {}, 0, nil
for _, name in NAMES do
	local value = kept:FindFirstChild(name)
	if not value and made < LIMIT and not failed then
		local ok, result = pcall(upload, name)
		if ok then
			value, made = result, made + 1
		else
			failed = tostring(result)
		end
	end
	ids[name] = value and value.Value
end
return game:GetService("HttpService"):JSONEncode({ made = made, failed = failed, ids = ids })
