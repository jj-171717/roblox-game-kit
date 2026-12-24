--!strict
-- KIT. One small button in the top right corner, so the view stays free. A tap unfolds the picture buttons beside it, each
-- always in its own place; choosing one, `Gui.busy` or a second tap folds them up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Parts = require(ReplicatedStorage.Shared.Parts)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Gui = require(script.Parent.Gui)
local Thumbs = require(script.Parent.Thumbs)
local make = Parts.new
local colours = Theme.colours

local Menu = {}

local WIDE, TALL, GAP, ACROSS = 64, 54, 6, 3

-- A picture is a few painted bars: middle x and y, width and height (all of 1), turn, colour, roundness.
export type Bar = { any }
local BURGER: { Bar } = { { 0.5, 0.2, 0.9, 0.16, 0, colours.text, 0.5 }, { 0.5, 0.52, 0.9, 0.16, 0, colours.text, 0.5 }, { 0.5, 0.84, 0.9, 0.16, 0, colours.text, 0.5 } }

local function paint(button: TextButton, picture: { Bar })
	local frame = make("Frame", button, { Name = "Picture", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.1), Size = UDim2.fromScale(0.45, 0.54), BackgroundTransparency = 1 })
	for i, bar in picture do
		local one = make("Frame", frame, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(bar[1], bar[2]), Size = UDim2.fromScale(bar[3], bar[4]), Rotation = bar[5], BackgroundColor3 = bar[6], BorderSizePixel = 0, ZIndex = 1 + i })
		Gui.corner(one, UDim.new(bar[7], 0))
	end
end

local fold = make("Frame", Gui.screen, { Name = "Fold", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 4 }) :: Frame

-- Place 0 is the corner itself; the others stand in rows from the corner inward, as big as the screen allows.
local function seat(button: TextButton, place: number)
	local across = if place == 0 then 0 else 1 + (place - 1) % ACROSS
	local down = if place == 0 then 0 else (place - 1) // ACROSS
	Thumbs.sized(function()
		local k = Thumbs.scale()
		button.Position = UDim2.new(1, -(12 + across * (WIDE + GAP) * k), 0, 6 + down * (TALL + GAP) * k)
		button.Size, button.TextSize = UDim2.fromOffset(WIDE * k, TALL * k), 13 * k
	end)
end

local function plate(words: string, picture: { Bar }, place: number, tapped: () -> ()): TextButton
	local button = Gui.newButton(Vector2.new(1, 0), UDim2.new(), UDim2.new(), words, 13)
	button.Name, button.BackgroundColor3, button.TextYAlignment = words, colours.panel, Enum.TextYAlignment.Bottom
	make("UIPadding", button, { PaddingBottom = UDim.new(0, 3) })
	paint(button, picture)
	seat(button, place)
	button.Activated:Connect(tapped)
	return button
end

local main = plate(Theme.words.menu, BURGER, 0, function()
	local was = fold.Visible
	Gui.clear()
	fold.Visible = not was
	Gui.quiet(not was, "menu") -- it lies over the hint
end)
main.BackgroundTransparency, main.Visible = 0.35, false
table.insert(Gui.closers, function()
	fold.Visible = false
	Gui.quiet(false, "menu")
end)

-- It is there only while there is something in it.
RunService.RenderStepped:Connect(function()
	local any = false
	for _, button in fold:GetChildren() do
		any = any or (button :: GuiObject).Visible
	end
	main.Visible = any
end)

local added = 0

-- A tap folds the menu, shuts any other page and opens this one.
function Menu.add(words: string, picture: { Bar }, open: () -> ()): TextButton
	added += 1
	local button = plate(words, picture, added, function()
		Gui.clear()
		open()
	end)
	button.Parent, button.Visible = fold, true
	table.insert(Gui.side, button)
	return button
end

local function tagged(button: TextButton, words: string, red: boolean?)
	local tag = (button:FindFirstChild("Count") or make("TextLabel", button, {
		Name = "Count", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 3, 0, -4), Size = UDim2.fromOffset(0, 17), AutomaticSize = Enum.AutomaticSize.X,
		Font = Theme.font, TextSize = 13, TextColor3 = colours.text, ZIndex = 9,
	})) :: TextLabel
	if not tag:FindFirstChildOfClass("UICorner") then
		Gui.corner(tag, UDim.new(0.5, 0))
		make("UIPadding", tag, { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5) })
	end
	tag.Text, tag.BackgroundColor3, tag.Visible = words, if red then colours.alarm else colours.ink, words ~= ""
end

-- A small count on the button's corner. Red needs a look, and shows on MENU too.
function Menu.count(button: TextButton, words: string, red: boolean?)
	tagged(button, words, red)
	if red ~= nil then
		tagged(main, if red then "!" else "", red)
	end
end

return Menu
