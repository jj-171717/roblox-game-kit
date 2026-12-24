-- Studio test bot, run on the Client in Play (needs VirtualInput). NOT TESTED in Studio yet.
-- Presses the buttons on ScreenGui "Hud" and pages "Page*" with a finger; ReplicatedStorage.BotLog says what each did
-- and which are under 44 px. "NOTHING" is also what a goal not yet paid for, or a box too far away, gives.
local RS = game:GetService("ReplicatedStorage")
local input = game:GetService("UserInputService"):CreateVirtualInput()
local INSET = game:GetService("GuiService"):GetGuiInset()
local words_ = require(RS.Shared.Theme).words
local screens = game.Players.LocalPlayer:WaitForChild("PlayerGui")
if RS:FindFirstChild("BotLog") then RS.BotLog:Destroy() end
local out = Instance.new("StringValue")
out.Name, out.Parent = "BotLog", RS
local goal, replies, small = nil, 0, {}
local function log(text) out.Value ..= text .. "\n" end
-- Money that comes in by itself is no answer to a press.
RS.Remotes.Phase.OnClientEvent:Connect(function(kind, info)
	if kind == "cash" then goal = info.goal end
	if kind ~= "cash" or info.why ~= "earn" then replies += 1 end
end)

local function shown(g)
	while g and g:IsA("GuiObject") do
		if not g.Visible then return false end
		g = g.Parent
	end
	return not (g and g:IsA("ScreenGui")) or g.Enabled
end
local function words(g) -- its own text and its labels'
	local text = if g:IsA("TextButton") then g.Text else ""
	for _, child in g:GetDescendants() do
		if child:IsA("TextLabel") and shown(child) then text ..= " " .. child.Text end
	end
	return (text:gsub("\n", " "))
end
-- Every button that can be seen under `root`; small ones are reported once.
local function buttons(root)
	local found = {}
	for _, g in (root or screens):GetDescendants() do
		if g:IsA("GuiButton") and shown(g) then
			table.insert(found, g)
			local size = g.AbsoluteSize
			if not small[g] and math.min(size.X, size.Y) < 44 then
				small[g] = true
				log(`SMALL {g.Name} "{words(g)}" {math.floor(size.X)}x{math.floor(size.Y)}`)
			end
		end
	end
	return found
end
-- What can be seen: the buttons, their words and the open pages.
local function picture()
	local lines = {}
	for _, g in screens:GetDescendants() do
		if (g:IsA("GuiButton") or g.Name:match("^Page")) and shown(g) then table.insert(lines, g:GetFullName() .. words(g)) end
	end
	table.sort(lines)
	return table.concat(lines, "|")
end
local function touch(at)
	input:SendTouch(1, Enum.UserInputState.Begin, at)
	task.wait(0.06)
	input:SendTouch(1, Enum.UserInputState.End, at)
end
local function press(g, label)
	local before, heard, name = picture(), replies, `{label} "{words(g)}"`
	touch(g.AbsolutePosition + g.AbsoluteSize / 2 + INSET)
	task.wait(0.8)
	log(`{if picture() ~= before or replies ~= heard then "OK" else "NOTHING"} {name}`)
end
local function find(test)
	for _, g in buttons() do
		if test(words(g)) then return g end
	end
	return nil
end
local function exact(word)
	return find(function(text) return text == word end) -- the whole label
end
-- Gets a card or an open page out of the way.
local function close()
	for _, word in { words_.ok, "COLLECT", "X" } do
		local g = exact(word)
		if g then press(g, "close") end
	end
end
local function hud()
	local main, menu = exact(words_.main), exact(words_.menu)
	local card = goal and find(function(text) return text:find(goal.name, 1, true) ~= nil end) -- named by the server
	log(`main button {if main then "found" else "MISSING"}, goal card {if card then "found" else "MISSING"}, MENU {if menu then "found" else "MISSING"}`)
	if main then press(main, "main button") end
	if card then press(card, "goal card") end
	for _, g in buttons(screens:FindFirstChild("Hud")) do
		if g ~= main and g ~= card and g ~= menu and g.Parent and shown(g) then press(g, "Hud " .. g.Name) end
		close()
	end
end
local function openMenu()
	local menu = exact(words_.menu)
	if menu then press(menu, "MENU") end
end
-- The menu's items are the buttons that were not there before it opened.
local function items()
	local before, new = {}, {}
	for _, g in buttons() do before[g] = true end
	openMenu()
	for _, g in buttons() do
		if not before[g] and words(g) ~= "X" then table.insert(new, words(g)) end
	end
	close()
	return new
end

close()
hud()
for _, item in items() do
	if not exact(item) then openMenu() end
	local g = exact(item)
	if g then press(g, "menu item") else log("GONE menu item " .. item) end
	close() -- looking for the close button also reports the small ones on the page
end
log("DONE")
