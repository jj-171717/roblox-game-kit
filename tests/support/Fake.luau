-- A tiny stand-in for the Roblox engine, so the game's scripts can run outside Studio.
-- shortcut: only what this game touches; extend it when a script uses something new.
local roblox = require("@lune/roblox")

local EVENTS = { MouseClick = true, PlayerAdded = true, PlayerRemoving = true, CharacterAdded = true,
	OnServerEvent = true, OnClientEvent = true, InputBegan = true, InputEnded = true, InputChanged = true, MenuOpened = true, ChildAdded = true, WindowFocusReleased = true, RenderStepped = true, Heartbeat = true, Activated = true, Destroying = true, DescendantAdded = true, PromptGamePassPurchaseFinished = true, Triggered = true, PromptTriggered = true }

local Fake = {}

function Fake.run(f, ...) f(...) end -- World.luau gives each handler its own thread

function Fake.signal()
	local signal = { handlers = {} }
	function signal:Connect(handler)
		local entry = { handler }
		table.insert(self.handlers, entry)
		return { Disconnect = function() table.remove(self.handlers, table.find(self.handlers, entry)) end }
	end
	signal.Once = signal.Connect -- shortcut: never drops itself; fix when a test fires one twice
	function signal:Fire(...)
		for _, entry in table.clone(self.handlers) do
			Fake.run(entry[1], ...)
		end
	end
	return signal
end

local methods = {}
function Fake.createMeshPart(_, content)
	assert(content.Uri ~= "rbxassetid://0", "asset unavailable")
	local part = Fake.new("MeshPart")
	part.MeshContent = content
	return part
end

function methods:Clone()
	local copy = Fake.new(self.ClassName)
	copy.props = table.clone(self.props)
	return copy
end

function methods:FindFirstChild(name)
	for _, child in self.children do
		if child.Name == name then
			return child
		end
	end
	return nil
end
methods.WaitForChild = methods.FindFirstChild
-- Nothing is laid out here, so a property never changes by itself.
function methods.GetPropertyChangedSignal() return Fake.signal() end
methods.GetAttributeChangedSignal = methods.GetPropertyChangedSignal

function methods:FindFirstChildOfClass(class)
	for _, child in self.children do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end

function methods:GetChildren()
	return table.clone(self.children)
end

function methods:GetDescendants()
	local found = {}
	for _, child in self.children do
		table.insert(found, child)
		for _, deeper in child:GetDescendants() do
			table.insert(found, deeper)
		end
	end
	return found
end

function methods:Destroy()
	self.Parent = nil
	self.destroyed = true
end

function methods:SetAttribute(key, value) self.attributes[key] = value end
function methods:GetAttribute(key) return self.attributes[key] end
function methods:AddTag(tag) self.tags[tag] = true end
function methods:RemoveTag(tag) self.tags[tag] = nil end
function methods:HasTag(tag) return self.tags[tag] == true end
function methods:IsDescendantOf(ancestor)
	local node = self.Parent
	while node do
		if node == ancestor then return true end
		node = node.Parent
	end
	return false
end
function methods:IsA(class) return self.ClassName == class or (class == "BasePart" and (self.ClassName == "Part" or self.ClassName == "MeshPart")) or (class == "Light" and self.ClassName:find("Light$") ~= nil) end
function methods:FindFirstChildWhichIsA(class, deep)
	for _, child in if deep then self:GetDescendants() else self.children do
		if child:IsA(class) then return child end
	end
end
function methods:Kick(text) self.props.kicked, self.Parent = text, nil end
function methods:PivotTo(cf) self.props.Pivot = cf end
function methods:GetPivot() return self.props.Pivot or roblox.CFrame.new() end
function methods:GetBoundingBox() return self:GetPivot(), roblox.Vector3.one end
function methods:IsKeyDown(key) return self.keys ~= nil and self.keys[key.Name] == true end
function methods:Play() end
function methods:SetCoreGuiEnabled() end
function methods:Emit() end

local function adopt(node, parent)
	local old = node.props.Parent
	if old then
		table.remove(old.children, table.find(old.children, node))
	end
	node.props.Parent = parent
	if parent then
		table.insert(parent.children, node)
	end
end

local function read(node, key)
	local child = node.ClassName == "Folder" and methods.FindFirstChild(node, key) -- a module may be named like a method, such as Play
	if child then
		return child
	elseif methods[key] then
		return methods[key]
	elseif EVENTS[key] then
		node.props[key] = node.props[key] or Fake.signal()
	end
	if node.props[key] ~= nil then
		return node.props[key]
	end
	return methods.FindFirstChild(node, key)
end

local function write(node, key, value)
	if key == "Parent" then
		adopt(node, value)
	else
		node.props[key] = value
	end
end

function Fake.new(class, name, parent)
	local node = { ClassName = class, props = { Name = name or class }, children = {}, attributes = {}, tags = {} }
	setmetatable(node, {
		__index = function(self, key) return read(self, key) end,
		__newindex = function(self, key, value)
			if key == "destroyed" then rawset(self, key, value) else write(self, key, value) end
		end,
	})
	if class == "ScreenGui" then node.AbsoluteSize = roblox.Vector2.new(667, 317) end
	if class == "ViewportFrame" then node.AbsoluteSize = roblox.Vector2.new(100, 100) end
	if parent then
		node.Parent = parent
	end
	return node
end

return Fake
