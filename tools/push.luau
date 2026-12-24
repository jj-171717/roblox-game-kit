-- Run in Studio (Edit) after tools/build-push.sh. Backs up to ServerStorage, then swaps the sources.
local built = game:GetObjects("rbxasset://gamekit/push.rbxm")[1]
local targets = {
	Shared = game.ReplicatedStorage,
	Remotes = game.ReplicatedStorage,
	Server = game.ServerScriptService,
	Client = game.StarterPlayer.StarterPlayerScripts,
}
for name in targets do
	assert(built:FindFirstChild(name), "push.rbxm has no " .. name) -- before anything is taken away
end
if workspace.StreamingEnabled then
	warn("Turn Workspace.StreamingEnabled off by hand: the kit expects the whole world on every screen")
end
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
