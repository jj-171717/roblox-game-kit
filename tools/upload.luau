-- EVERY UPLOAD NEEDS THE OWNER'S YES FIRST: ask, and wait for it, before running this.
-- Run in Studio (Edit). Uploads the meshes of models/payload.py (copied into content/gamekit), with no 3D importer
-- and no key (needs the asset:write Assistant permission). Returns the JSON that models/pack.py reads.
-- Ids already made are kept on ServerStorage.MeshIds (save the place), so a rerun skips them. At most LIMIT new ones a run.
local GAME = "Game" -- goes before every asset name
local FILE, LIMIT = "rbxasset://gamekit/meshdata.rbxmx", 20
local Assets = game:GetService("AssetService")
local Http = game:GetService("HttpService")
local Store = game:GetService("ServerStorage")

-- Calls add once for every three numbers and keeps what it returns.
local function threes(list, add)
	local made = {}
	for i = 1, #list, 3 do
		made[#made + 1] = add(list[i], list[i + 1], list[i + 2]) -- table.insert would refuse an add that gives nothing back
	end
	return made
end

local function build(data)
	local mesh = Assets:CreateEditableMesh()
	local vertices = threes(data.v, function(x, y, z) return mesh:AddVertex(Vector3.new(x, y, z)) end)
	local normals = threes(data.n, function(x, y, z) return mesh:AddNormal(Vector3.new(x, y, z)) end)
	threes(data.i, function(a, b, c)
		local face = mesh:AddTriangle(vertices[a + 1], vertices[b + 1], vertices[c + 1])
		mesh:SetFaceNormals(face, { normals[a + 1], normals[b + 1], normals[c + 1] })
	end)
	return mesh
end

local function upload(name, data)
	local mesh = build(data)
	local content = Assets:CreatePlatformContentAsync(mesh, Enum.AssetType.Mesh, { Name = `{GAME} {name}` })
	mesh:Destroy()
	return "rbxassetid://" .. string.match(content.Uri, "%d+")
end

local function entry(name, id)
	local part = Assets:CreateMeshPartAsync(Content.fromUri(id))
	local size = part.MeshSize
	part:Destroy()
	return { name = name, mesh = id, size = { size.X, size.Y, size.Z } }
end

local ids = Store:FindFirstChild("MeshIds") or Instance.new("Folder")
ids.Name, ids.Parent = "MeshIds", Store
local made, failed = 0, nil

-- The kept id, or a new upload while there is room. The first failure stops further uploads.
local function idOf(name, data)
	local id = ids:GetAttribute(data.key)
	if id or made >= LIMIT or failed then return id end
	local ok, result = pcall(upload, name, data)
	if not ok then
		failed = if type(result) == "table" then `{result.Code}: {result.Message} {result.RetryAfter}` else tostring(result)
		return nil
	end
	made += 1
	ids:SetAttribute(data.key, result)
	return result
end

local dump = {}
for _, value in game:GetObjects(FILE)[1]:GetChildren() do
	local id = idOf(value.Name, Http:JSONDecode(value.Value))
	if id then
		table.insert(dump, entry(value.Name, id))
	end
	task.wait()
end
return Http:JSONEncode({ made = made, total = #dump, failed = failed, dump = dump })
