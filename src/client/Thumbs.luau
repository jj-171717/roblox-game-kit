--!strict
-- KIT. Big buttons where thumbs rest. With touch the main button sits beside the jump button under the right thumb, so
-- nobody has to let go of a tablet to reach it; a second button stands next to it. With a mouse both stay in the middle.
-- They are round and no bigger than a thumb needs: the view matters more than the buttons.
local UserInputService = game:GetService("UserInputService")

local Thumbs = {}
local GAP = 12
local screen: ScreenGui
type Spot = "main" | "second"
local tells: { (number) -> () } = {}
local placed: { { button: GuiObject, spot: Spot } } = {}

function Thumbs.tablet(tall: number): boolean
	return tall > 450
end

-- What stands along the top is a quarter bigger on a tablet, read at arm's length, and smaller on the narrowest phones.
function Thumbs.scale(): number
	return if Thumbs.tablet(screen.AbsoluteSize.Y) then 1.25 elseif screen.AbsoluteSize.X < 600 then 0.85 else 1
end

-- How far the jump button reaches in from the corner, and how high the main button stands: Roblox draws it bigger on tablets.
local function corner(tall: number): (number, number)
	if Thumbs.tablet(tall) then
		return 190, 100
	end
	return 107, 20
end

-- Across the main button, and across the one beside it.
local function sizes(): (number, number)
	if Thumbs.tablet(screen.AbsoluteSize.Y) then
		return 120, 104
	end
	return 96, 84
end

-- A finger or the mouse, whichever plays.
function Thumbs.pointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

-- Whether this is the press that began as `by`: a finger stays one object, a mouse button does not.
function Thumbs.same(by: InputObject, input: InputObject): boolean
	return input == by or (input.UserInputType == Enum.UserInputType.MouseButton1 and by.UserInputType == input.UserInputType)
end

-- Whether this is that press being dragged.
function Thumbs.moves(by: InputObject, input: InputObject): boolean
	return input == by or (input.UserInputType == Enum.UserInputType.MouseMovement and by.UserInputType == Enum.UserInputType.MouseButton1)
end

local function touch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

local function move(button: GuiObject, spot: Spot)
	local big, small = sizes()
	local size, aside = if spot == "main" then big else small, if spot == "main" then 0 else big + GAP
	button.Size = UDim2.fromOffset(size, size)
	if touch() then
		local inset, foot = corner(screen.AbsoluteSize.Y)
		button.AnchorPoint, button.Position = Vector2.new(1, 1), UDim2.new(1, -inset - aside, 1, -foot)
	else
		button.AnchorPoint, button.Position = Vector2.new(0, 1), UDim2.new(0.5, aside - big / 2, 1, -24)
	end
end

-- Every button again: another way of playing, or another screen.
function Thumbs.all()
	for _, item in placed do
		move(item.button, item.spot)
	end
	for _, tell in tells do
		tell(screen.AbsoluteSize.Y)
	end
end

function Thumbs.place(button: GuiObject, spot: Spot)
	table.insert(placed, { button = button, spot = spot })
	move(button, spot)
end

-- Before the first button is placed.
function Thumbs.start(gui: ScreenGui)
	screen = gui
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Thumbs.all)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(Thumbs.all)
end

-- Calls back with the screen's height, now and when it changes.
function Thumbs.sized(tell: (number) -> ())
	table.insert(tells, tell)
	tell(screen.AbsoluteSize.Y)
end

return Thumbs
