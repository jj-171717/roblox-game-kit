-- Run in Studio (Edit) after tools/build-push.sh. Backs up to ServerStorage, then swaps the sources.
local built = game:GetObjects("rbxasset://gamekit/push.rbxm")[1]
local targets = {
	Shared = game.ReplicatedStorage,
	Remotes = game.ReplicatedStorage,
	Server = game.ServerScriptService,
	Client = game.StarterPlayer.StarterPlayerScripts,
}
local backup = Instance.new("Folder")
backup.Name = "Backup_" .. os.date("%m%d_%H%M%S")
backup.Parent = game:GetService("ServerStorage") -- first, so a swap that stops halfway loses nothing
for name, parent in targets do
	local old = parent:FindFirstChild(name)
	if old then
		old:Clone().Parent = backup
		old:Destroy()
	end
	built[name].Parent = parent
end
return backup.Name
