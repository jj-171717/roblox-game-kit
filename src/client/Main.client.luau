--!strict
-- KIT. Shows what the server says and starts the game's own screen code (Play.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
for _, name in { "Config", "Parts", "Remotes", "Short", "Theme" } do
	Shared:WaitForChild(name)
end
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Cards = require(script.Parent.Cards)
local Gui = require(script.Parent.Gui)
local Play = require(script.Parent.Play)
local Purse = require(script.Parent.Purse)
local Quality = require(script.Parent.Quality)
local Sounds = require(script.Parent.Sounds)

local function shout(info: any)
	if info.message then
		Gui.announce(info.message)
	end
end

local handlers: { [string]: (any) -> () } = { cash = Purse.cash, card = Cards.card, unsaved = Cards.unsaved, shout = shout }

-- The kit shows its part first, then the game may add its own.
Remotes.Phase.OnClientEvent:Connect(function(kind: string, info: any)
	for _, handler in { handlers[kind] or false, Play.hears[kind] or false } :: { any } do
		if handler then
			handler(info)
		end
	end
end)

RunService.RenderStepped:Connect(Quality.watch)
Sounds.sort(workspace)

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- on a wide screen it would lie over the menu; Roblox's own menu still lists everyone
-- Roblox's chat window lies over the money, so it starts folded; its button in the top bar opens it.
task.spawn(function()
	while not pcall(StarterGui.SetCore, StarterGui, "ChatActive", false) do
		task.wait(0.5) -- the chat is not there yet
	end
end)
Play.start()
