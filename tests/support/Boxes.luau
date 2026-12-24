-- Where everything on screen stands, worked out the way Roblox does it: scale and offset of the parent, then the anchor.
local Boxes = {}

local function up(node, screen)
	return if node.Parent == screen then { 0, 0, screen.AbsoluteSize.X, screen.AbsoluteSize.Y } else Boxes.of(node.Parent, screen)
end

-- Left, top, right, bottom.
function Boxes.of(node, screen)
	local p, at, size, anchor = up(node, screen), node.Position, node.Size, node.AnchorPoint
	local wide, tall = p[3] - p[1], p[4] - p[2]
	local w, h = size.X.Scale * wide + size.X.Offset, size.Y.Scale * tall + size.Y.Offset
	local x = p[1] + (if at then at.X.Scale * wide + at.X.Offset else 0) - (if anchor then anchor.X * w else 0)
	local y = p[2] + (if at then at.Y.Scale * tall + at.Y.Offset else 0) - (if anchor then anchor.Y * h else 0)
	return { x, y, x + w, y + h }
end

function Boxes.seen(node, screen)
	while node and node ~= screen do
		if node.Visible == false then return false end
		node = node.Parent
	end
	return node == screen and screen.Enabled ~= false
end

function Boxes.apart(a, b)
	return a[3] <= b[1] or b[3] <= a[1] or a[4] <= b[2] or b[4] <= a[2]
end

return Boxes
