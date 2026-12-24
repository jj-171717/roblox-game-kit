--!strict
-- KIT. A full-screen page for thumbs, drawn from Theme. Gui.clear shuts it, so only one is open at a time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Parts = require(ReplicatedStorage.Shared.Parts)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Gui = require(script.Parent.Gui)
local make = Parts.new
local colours = Theme.colours

local Page = {}

-- It fills a phone and stays a page on a tablet.
function Page.new(title: string): Frame
	local screen = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Page" .. title, ResetOnSpawn = false, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local panel = make("Frame", screen, { Name = title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -24, 1, -12), BackgroundColor3 = colours.panel, Active = true, Visible = false }) :: Frame
	make("UISizeConstraint", panel, { MaxSize = Vector2.new(920, 600) })
	Gui.dress(panel)
	make("UIPadding", panel, { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) })
	table.insert(Gui.closers, function()
		panel.Visible = false
	end)
	return panel
end

function Page.label(parent: Instance, position: UDim2, size: UDim2, min: number, max: number): TextLabel
	local made = make("TextLabel", parent, { Position = position, Size = size, BackgroundTransparency = 1, Font = Theme.font, TextColor3 = colours.text, TextScaled = true, TextWrapped = true, Text = "" }) :: TextLabel
	Parts.readable(made, min, max)
	return made
end

function Page.button(parent: Instance, position: UDim2, size: UDim2, words: string, tapped: () -> ()): TextButton
	local made = Gui.newButton(Vector2.zero, position, size, words, 24)
	made.Parent = parent
	made.Activated:Connect(tapped)
	return made
end

-- The close button in the top right corner.
function Page.shut(parent: Instance, tapped: () -> ())
	Gui.shut(parent :: GuiObject, tapped).Position = UDim2.fromScale(1, 0)
end

function Page.enable(made: TextButton, on: boolean)
	made.Interactable, made.BackgroundTransparency = on, if on then 0 else 0.6
	-- A bright button's dark letters do not read when it is faded.
	made.TextColor3 = if on and made.BackgroundColor3 == colours.bright then colours.ink else colours.text
end

return Page
