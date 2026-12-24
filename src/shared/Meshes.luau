--!strict
-- KIT. Uploaded meshes for a game's models (models/README.md). Only the block between the markers is written by models/pack.py.
-- No ids, or one that will not load: `place` says false and the caller builds the thing from parts instead.
local AssetService = game:GetService("AssetService")
local Parts = require(script.Parent.Parts)

-- One mesh per material, and one for each thing that moves. `motion` becomes a tag the game's client moves it by.
export type Piece = { mesh: string, color: Color3, material: Enum.Material, size: Vector3, offset: Vector3, motion: string? }

local Meshes = {}

Meshes.pieces = {} :: { [string]: { Piece } }
-- BEGIN imported (models/pack.py)
-- END imported

local loaded: { [string]: { MeshPart } } = {}

local function create(piece: Piece): MeshPart
	local part = AssetService:CreateMeshPartAsync(Content.fromUri(piece.mesh))
	part.Name, part.Size, part.CFrame = "Mesh", piece.size, CFrame.new(piece.offset)
	part.Color, part.Material, part.Anchored = piece.color, piece.material, true
	Parts.decor(part)
	part.CastShadow = true
	if piece.motion then
		part:AddTag(piece.motion)
	end
	return part
end

-- Asked twice, so one lost download does not cost the whole model.
local function fetch(piece: Piece): (boolean, any)
	local ok, part = pcall(create, piece)
	if not ok then
		ok, part = pcall(create, piece)
	end
	return ok, part
end

-- All pieces or none, so a half model is never shown. Waits while they download.
function Meshes.load(name: string): boolean
	if loaded[name] then return true end
	local made: { MeshPart } = {}
	for _, piece in (Meshes.pieces[name] or {}) :: { Piece } do
		local ok, part = fetch(piece)
		if not ok then
			warn(`Mesh for {name} did not load: {part}`)
			return false
		end
		table.insert(made, part)
	end
	if #made == 0 then return false end
	loaded[name] = made
	return true
end

-- Puts a copy of the model under `parent`, with its foot at `cframe`. Loads it first if need be, so it can wait.
function Meshes.place(parent: Instance, cframe: CFrame, name: string): boolean
	if not Meshes.load(name) then return false end
	for _, template in loaded[name] do
		local part = template:Clone()
		part.CFrame = cframe * template.CFrame
		part.Parent = parent
	end
	return true
end

return Meshes
