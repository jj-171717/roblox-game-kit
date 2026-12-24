--!strict
-- KIT. What is always on screen: the big button, the money, the goal card under it, a hint and a banner. All looks come from Theme.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Parts = require(ReplicatedStorage.Shared.Parts)
local Short = require(ReplicatedStorage.Shared.Short)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Sounds = require(script.Parent.Sounds)
local Thumbs = require(script.Parent.Thumbs)
local make = Parts.new
local colours, words = Theme.colours, Theme.words

local Gui = {}

local screen = make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Hud", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }) -- so a page covers the pictures on the buttons under it
Gui.screen = screen
Thumbs.start(screen)

function Gui.corner(parent: Instance, radius: UDim?): UICorner
	return make("UICorner", parent, { CornerRadius = radius or UDim.new(0, Theme.round) })
end

-- Round corners and the rim: the look of every button and page.
function Gui.dress(parent: GuiObject)
	Gui.corner(parent)
	make("UIStroke", parent, { Color = colours.rim, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Sinks while held and springs back, with a tap, so every press is felt.
function Gui.springy(button: GuiButton)
	local scale = make("UIScale", button, {})
	local function to(size: number, time: number)
		TweenService:Create(scale, TweenInfo.new(time, Enum.EasingStyle.Back), { Scale = size }):Play()
	end
	button.InputBegan:Connect(function(input)
		if Thumbs.pointer(input) then
			to(0.9, 0.08)
			Sounds.play("tap")
		end
	end)
	button.InputEnded:Connect(function()
		to(1, 0.22)
	end)
end

-- The one bright button: dark letters on a light colour.
function Gui.bright(button: TextButton)
	button.BackgroundColor3, button.TextColor3 = colours.bright, colours.ink
end

function Gui.newButton(anchor: Vector2, position: UDim2, size: UDim2, label: string, textSize: number): TextButton
	local made = make("TextButton", screen, {
		AnchorPoint = anchor, Position = position, Size = size, Text = label, TextSize = textSize, TextWrapped = true,
		BackgroundColor3 = colours.button, Font = Theme.font, TextColor3 = colours.text, AutoButtonColor = false,
	}) :: TextButton
	Gui.dress(made)
	Gui.springy(made)
	return made
end

-- The close button in the top right corner of a page.
function Gui.shut(page: GuiObject, tapped: () -> ()): TextButton
	local made = Gui.newButton(Vector2.new(1, 0), UDim2.new(1, -5, 0, 5), UDim2.fromOffset(44, 44), "X", 24)
	made.Parent, made.ZIndex, made.BackgroundColor3 = page, 13, colours.alarm
	made.Activated:Connect(tapped)
	return made
end

-- A round button for a thumb, its words as big as fit.
function Gui.round(spot: "main" | "second", label: string): TextButton
	local made = Gui.newButton(Vector2.zero, UDim2.new(), UDim2.new(), label, 28);
	(made:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0.5, 0)
	make("UIPadding", made, { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9), PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) })
	Parts.readable(made, 12, 28)
	Thumbs.place(made, spot)
	return made
end

Gui.button = Gui.round("main", words.main)
Gui.button.Name = "Main"
Gui.bright(Gui.button)

-- Loose words over the world, with a dark rim so they read over anything.
local function line(name: string, min: number, max: number): TextLabel
	local label = make("TextLabel", screen, {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = Theme.font,
		TextColor3 = colours.text, TextStrokeColor3 = colours.ink, TextStrokeTransparency = 0.4, TextScaled = true, Text = "",
	}) :: TextLabel
	Parts.readable(label, min, max)
	return label
end

-- A plate behind the words, only as big as they are.
local function backed(label: TextLabel)
	local plate = make("Frame", screen, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = colours.panel, BackgroundTransparency = 0.25, Visible = false, ZIndex = 0 })
	Gui.corner(plate)
	local function fit()
		local bounds = label.TextBounds
		plate.Position, plate.Size = label.Position, UDim2.fromOffset(bounds.X + 28, bounds.Y + 10)
		plate.Visible = label.Visible and label.Text ~= ""
	end
	for _, name in { "TextBounds", "Text", "Visible", "Position" } do
		label:GetPropertyChangedSignal(name):Connect(fit)
	end
end

Gui.hint = line("Hint", 16, 22)
Gui.banner = line("Banner", 16, 28)
backed(Gui.hint)
backed(Gui.banner)

-- Purse.luau writes the counter. No box behind it, so it hides nothing.
Gui.cash = line("Cash", 16, 30)
Gui.cash.TextXAlignment = Enum.TextXAlignment.Left

-- One place for how money reads.
function Gui.money(amount: number): string
	return words.cash .. Short.number(amount)
end

-- The goal card: the next thing to save for, with a bar along its bottom.
Gui.shop = Gui.newButton(Vector2.zero, UDim2.new(), UDim2.new(), "", 24)
Gui.shop.Name, Gui.shop.Visible = "Goal", false
Parts.readable(Gui.shop, 13, 19)
make("UIPadding", Gui.shop, { PaddingBottom = UDim.new(0, 9), PaddingTop = UDim.new(0, 2) }) -- clear of the bar
local fill = make("Frame", Gui.shop, { Name = "Fill", Position = UDim2.new(0, 8, 1, 1), BorderSizePixel = 0, BackgroundColor3 = colours.coin }) :: Frame

local money: any = nil -- the last "cash" message
local ready = false -- the goal can be bought

-- The last balance heard, for buttons with a price.
function Gui.purse(): number
	return if money then money.cash else 0
end

-- As wide as there is room between the goal card and the right edge.
local function room(): UDim2
	return UDim2.new(if Thumbs.scale() < 1 then 0.36 else 0.4, 0, 0, 44)
end

local function stack()
	local y = math.max(76, 84 * Thumbs.scale())
	Gui.hint.Position, Gui.hint.Size = UDim2.new(0.5, 0, 0, y), room()
	Gui.banner.Position, Gui.banner.Size = UDim2.new(0.5, 0, 0, y + 48), room()
end

-- The card is a slim strip while they save up, and opens when it can be bought.
local function stand()
	local k = Thumbs.scale()
	Gui.cash.Size, Gui.cash.Position = UDim2.fromOffset(200 * k, 30 * k), UDim2.fromOffset(14 + 100 * k, 4 + 15 * k)
	Gui.shop.Position, Gui.shop.Size = UDim2.fromOffset(12, 10 + 30 * k), UDim2.fromOffset(172 * k, if ready then 64 * k else math.max(44, 44 * k))
	stack()
end
Thumbs.sized(stand)

-- While `busy` only the big button and the money matter.
Gui.side = {} :: { GuiObject }
Gui.closers = {} :: { () -> () }
Gui.working = false
local unknown: { [GuiObject]: boolean } = {}

function Gui.clear()
	for _, close in Gui.closers do
		close()
	end
end

local function showGoal()
	Gui.shop.Visible = money ~= nil and money.goal ~= nil and not Gui.working
end

-- A side button that stays away until it first means something.
function Gui.later(item: GuiObject)
	unknown[item], item.Visible = true, false
	table.insert(Gui.side, item)
end

function Gui.reveal(item: GuiObject)
	if unknown[item] then
		unknown[item], item.Visible = nil, not Gui.working
	end
end

function Gui.busy(on: boolean)
	Gui.working = on
	showGoal()
	for _, item in Gui.side do
		item.Visible = not on and not unknown[item]
	end
	if on then
		Gui.clear()
	end
end

-- No hint while a card or the menu is open: one thing to read at a time.
local loud: { [string]: boolean } = {} -- what lies over the hint now
function Gui.quiet(on: boolean, why: string)
	loud[why] = on or nil
	Gui.hint.Visible = next(loud) == nil
end

local function dressGoal(cash: number, goal: any)
	if not goal then
		ready = false
		return
	end
	ready = cash >= goal.cost
	local does = if ready and goal.does then `{goal.does}\n` else ""
	Gui.shop.Text, Gui.shop.Interactable = `{goal.name}\n{does}{Gui.money(goal.cost)}`, ready
	Gui.shop.BackgroundColor3, Gui.shop.BackgroundTransparency = if ready then colours.buy else colours.panel, if ready then 0 else 0.35
	local share = if ready then 1 else cash / goal.cost
	fill.Size = UDim2.new(share, -16 * share, 0, 4)
end

-- Takes the server's "cash" message. True when it shows that the goal was just bought.
function Gui.showCash(info: any): boolean
	local before, last = money and money.goal, money and money.why
	money = info
	dressGoal(info.cash, info.goal)
	stand()
	showGoal()
	-- The new goal may only come with the message after the payment.
	local paid = info.why == "spend" or last == "spend"
	return paid and before ~= nil and (not info.goal or info.goal.name ~= before.name)
end

local news = 0 -- the number of the newest line, so an older one never wipes it
function Gui.announce(message: string, colour: Color3?)
	local banner = Gui.banner
	news += 1
	local mine = news
	banner.Text, banner.TextColor3, banner.Size = message, colour or colours.text, UDim2.fromOffset(200, 28)
	TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = room() }):Play()
	task.delay(2.5, function()
		if news == mine then
			banner.Text = ""
		end
	end)
end

return Gui
