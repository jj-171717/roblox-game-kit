--!strict
-- GAME FILE. What the player does on screen: press for the box, buy from the goal card, read how to play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Gui = require(script.Parent.Gui)
local Menu = require(script.Parent.Menu)
local Page = require(script.Parent.Page)
local Sounds = require(script.Parent.Sounds)
local Thumbs = require(script.Parent.Thumbs)
local colours = Theme.colours

local QUESTION: { Menu.Bar } = {
	{ 0.5, 0.14, 0.6, 0.16, 0, colours.text, 0.4 }, { 0.76, 0.3, 0.16, 0.36, 0, colours.text, 0.4 },
	{ 0.56, 0.52, 0.4, 0.16, -25, colours.text, 0.4 }, { 0.5, 0.88, 0.2, 0.2, 0, colours.bright, 0.5 },
}

local Play = {}

local function pop()
	local box = workspace:FindFirstChild("Box") :: BasePart?
	if box then
		local size = Vector3.one * Config.Box.size
		box.Size = size * 1.2
		TweenService:Create(box, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = size }):Play()
	end
end

local function press()
	Remotes.Action:FireServer("click")
	pop()
	Sounds.play("thump")
end

local function howTo()
	local panel = Page.new("HowTo")
	Page.label(panel, UDim2.new(), UDim2.new(1, -52, 0, 44), 18, 32).Text = Theme.words.howTo
	for i, line in Theme.words.howToLines do
		Page.label(panel, UDim2.fromOffset(0, 8 + i * 48), UDim2.new(1, 0, 0, 44), 14, 24).Text = line
	end
	Page.shut(panel, Gui.clear)
	Menu.add(Theme.words.howTo, QUESTION, function()
		panel.Visible = true
	end)
end

-- A click that paid: the server says how much, so nothing shows when it was too far away.
local function paid(info: any)
	if info.why == "reward" and info.gain > 0 then
		Gui.announce(`+{Gui.money(info.gain)}`, colours.coin)
	end
end

Play.hears = { cash = paid } :: { [string]: (any) -> () }

local function listen()
	Gui.button.InputBegan:Connect(function(input)
		if Thumbs.pointer(input) then
			press()
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR2) then
			press()
		end
	end)
	Gui.shop.Activated:Connect(function()
		Remotes.Action:FireServer("buy")
	end)
end

function Play.start()
	howTo()
	listen()
end

return Play
