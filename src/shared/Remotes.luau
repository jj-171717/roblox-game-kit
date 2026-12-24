--!strict
-- The two remotes, found the same way by server and client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("Remotes")

return {
	Action = folder:WaitForChild("Action") :: RemoteEvent, -- client to server
	Phase = folder:WaitForChild("Phase") :: RemoteEvent, -- server to client
}
