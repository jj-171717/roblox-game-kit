--!strict
-- KIT. Messages that matter: a card that waits for a tap, and the badge that says nothing is being saved.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Parts = require(ReplicatedStorage.Shared.Parts)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Gui = require(script.Parent.Gui)
local Thumbs = require(script.Parent.Thumbs)
local make = Parts.new
local colours, words = Theme.colours, Theme.words

local Cards = {}

local screen = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Cards", ResetOnSpawn = false, DisplayOrder = 8 })

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local made = make("TextLabel", parent, { Font = Theme.font, TextColor3 = colours.text, TextWrapped = true, BackgroundTransparency = 1 }) :: any
	for key, value in props do
		made[key] = value
	end
	return made
end

-- Sized to fit the smallest phone.
local panel = make("Frame", screen, { Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(340, 170), BackgroundColor3 = colours.panel, Active = true, BackgroundTransparency = 0.05, Visible = false }) :: Frame
Gui.dress(panel)
local text = label(panel, { Name = "Words", Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 84) })
Parts.readable(text, 14, 22)

local function button(name: string): TextButton
	local made = Gui.newButton(Vector2.new(0.5, 1), UDim2.new(), UDim2.new(), "", 24)
	made.Name, made.Parent = name, panel
	return made
end

local yes, no = button("Yes"), button("No")
Gui.bright(yes)
no.AnchorPoint, no.Position, no.Size = Vector2.new(0, 1), UDim2.new(0, 16, 1, -14), UDim2.fromOffset(120, 48)
no.BackgroundColor3, no.Text, no.Visible = colours.cell, words.notYet, false
local onYes: (() -> ())? = nil

local function shut()
	panel.Visible, onYes = false, nil
	Gui.quiet(false, "card")
end
no.Activated:Connect(shut)
yes.Activated:Connect(function()
	local chosen = onYes
	shut()
	if chosen then
		chosen()
	end
end)

-- One button in the middle, or two side by side.
local function lay(question: boolean)
	no.Visible = question
	panel.Size = UDim2.fromOffset(340, if question then 210 else 170)
	text.Size = UDim2.new(1, -32, 0, if question then 124 else 84)
	yes.AnchorPoint = Vector2.new(if question then 1 else 0.5, 1)
	yes.Position = if question then UDim2.new(1, -16, 1, -14) else UDim2.new(0.5, 0, 1, -14)
	yes.Size = UDim2.fromOffset(if question then 176 else 180, 48)
end

-- The remote "card" message. No text takes the card away; no button means it goes by itself later.
function Cards.card(info: any)
	onYes = nil
	lay(false)
	panel.Visible = info.text ~= nil
	Gui.quiet(panel.Visible, "card")
	text.Text, yes.Text, yes.Visible = info.text or "", info.button or "", info.button ~= nil
end

-- A choice that matters: nothing happens unless the big button is tapped.
function Cards.ask(question: string, answer: string, chosen: () -> ())
	Cards.card({ text = question, button = answer })
	lay(true)
	onYes = chosen
end

-- Under the goal card at its tallest: clear of the money, MENU and its open rows on every screen.
local badge = label(Gui.screen, { Name = "Unsaved", Size = UDim2.fromOffset(110, 28), Active = true, ZIndex = 3, BackgroundTransparency = 0, BackgroundColor3 = colours.alarm, TextSize = 15, Text = words.notSaving, Visible = false })
Gui.corner(badge)
Thumbs.sized(function()
	badge.Position = UDim2.fromOffset(12, 16 + 96 * Thumbs.scale())
end)

-- The remote "unsaved" message.
function Cards.unsaved(info: any)
	badge.Visible = not info.over
	if not info.over then
		Cards.card({ text = if info.late then words.stopped else words.unsaved, button = words.ok })
		return
	end
	if panel.Visible and text.Text == words.stopped then
		shut() -- nobody tapped it, and it is no longer true
	end
	Gui.announce(words.savedAgain, colours.good)
end

return Cards
