-- The fake server and one fake player, with a clock the test can move forward.
local luau, fs, roblox = require("@lune/luau"), require("@lune/fs"), require("@lune/roblox")
local serde = require("@lune/serde")
local Fake = require("./Fake")

local TYPES = { "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "Enum" }

-- Every script by name: "Save" is in "server". Read up front: fs.readFile yields, which would pause the server coroutine.
local FOLDERS, sources = {}, {}
for _, side in { "shared", "server", "client" } do
	for _, file in fs.readDir(`src/{side}`) do
		local name = file:match("^(%w+)%.luau$")
		if name then
			assert(not FOLDERS[name], `two modules named {name}`)
			FOLDERS[name] = side
		end
		sources[`src/{side}/{file}`] = fs.readFile(`src/{side}/{file}`)
	end
end

local Sim = { now = 0, timers = {}, sent = {}, saved = {}, close = {} }

Sim.warnings = {}

-- Through text and back, as the real store does: number keys with gaps and odd values do not survive that.
local function copy(value)
	return if type(value) == "table" then serde.decode("json", serde.encode("json", value)) else value
end

-- Like the real store: values are copied in and out, a call can take `Sim.slow` seconds, and `Sim.failures` calls fail (or all, with Sim.storeDown).
function Sim.update(_, key, transform)
	Sim.calls = (Sim.calls or 0) + 1
	if Sim.slow then coroutine.yield(Sim.slow) end
	assert(not Sim.storeDown, "API access is off")
	if (Sim.failures or 0) > 0 then
		Sim.failures -= 1
		error("request failed")
	end
	local value = copy(transform(copy(Sim.saved[key])))
	if value then Sim.saved[key] = value end
	return copy(value)
end

-- While the server starts, nobody has joined yet.
local function everyone(players)
	local found = {}
	for _, node in if Sim.serverLoop then players.children else {} do
		if node.ClassName == "Player" then table.insert(found, node) end
	end
	return found
end

local function newServices()
	local services = {}
	services.AssetService = { CreateMeshPartAsync = Fake.createMeshPart }
	for _, name in { "ReplicatedStorage", "Lighting", "Players", "RunService", "TweenService", "UserInputService", "CollectionService", "DataStoreService", "GuiService", "AnalyticsService", "SocialService", "SoundService", "StarterGui", "ProximityPromptService", "MarketplaceService" } do
		services[name] = Fake.new(name)
	end
	services.HttpService = { GenerateGUID = function() return "studio-guid" end }
	local store = { UpdateAsync = Sim.update }
	services.DataStoreService.props.GetDataStore = function() return store end
	services.TweenService.props.Create = function() return Fake.new("Tween") end
	services.Players.props.GetPlayers = everyone
	services.CollectionService.props.GetTagged = function() return {} end
	return services
end

local function newShared(services)
	local shared = Fake.new("Folder", "Shared", services.ReplicatedStorage)
	for name, side in FOLDERS do
		if side == "shared" then Fake.new("ModuleScript", name, shared) end
	end
end

local function newRemotes(services)
	local folder = Fake.new("Folder", "Remotes", services.ReplicatedStorage)
	local action, phase = Fake.new("RemoteEvent", "Action", folder), Fake.new("RemoteEvent", "Phase", folder)
	action.props.FireServer = function(_, ...) action.OnServerEvent:Fire(Sim.player, ...) end
	phase.props.FireClient = function(_, player, kind, info)
		table.insert(Sim.sent, { player = player, kind = kind, info = info })
		if player == Sim.player then phase.OnClientEvent:Fire(kind, info) end -- there is one screen: the first player's
	end
	phase.props.FireAllClients = function(_, ...)
		for _, player in everyone(services.Players) do phase:FireClient(player, ...) end
	end
	Sim.action = action
end

local function newScript(side)
	local holder = Fake.new("Folder", side)
	for name, where in FOLDERS do
		if where == side then
			Fake.new("ModuleScript", name, holder)
		end
	end
	return Fake.new("Script", "Main", holder)
end

local function resumeTask(thread, ...)
	local ok, seconds = coroutine.resume(thread, ...)
	if not ok then error(`{seconds}\n{debug.traceback(thread)}`) end
	if coroutine.status(thread) == "suspended" then
		table.insert(Sim.timers, { at = Sim.now + (seconds or 1 / 60), f = resumeTask, args = { thread } })
	end
end

-- Every event handler runs in a thread of its own, so it may wait, as in Roblox.
function Fake.run(f, ...)
	resumeTask(coroutine.create(f), ...)
end

Sim.run = resumeTask -- for a thread a test made itself

local function newTask()
	return {
		delay = function(seconds, f, ...) table.insert(Sim.timers, { at = Sim.now + seconds, f = f, args = { ... } }) end,
		defer = function(f, ...) f(...) end,
		spawn = Fake.run,
		wait = function(seconds) return coroutine.yield(seconds) end,
	}
end

local function newEnvironment(services)
	local env = { task = newTask(), os = { time = function() return 100000 + math.floor(Sim.now) end, clock = function() return Sim.now end },
		TweenInfo = { new = function() return {} end }, Instance = { new = function(class) return Fake.new(class) end } }
	for _, name in TYPES do
		env[name] = (roblox :: any)[name]
	end
	env.game = { GetService = function(_, name) return services[name] end, BindToClose = function(_, f) table.insert(Sim.close, f) end }
	env.warn = function(text) table.insert(Sim.warnings, text); warn(text) end
	env.Content = { fromUri = function(uri) return { Uri = uri } end }
	env.workspace = Sim.workspace
	return env
end

local modules = {}
Sim.modules = modules
local function loadFile(path, side)
	local env = newEnvironment(Sim.services)
	env.script = newScript(side)
	env.require = Sim.require
	return luau.load(sources[path], { debugName = path, environment = env })
end

function Sim.require(node)
	local name = if type(node) == "string" then node:match("[^/]+$") else node.Name
	modules[name] = modules[name] or loadFile(`src/{FOLDERS[name]}/{name}.luau`, FOLDERS[name])()
	return modules[name]
end

function Sim.newPlayer(id)
	local player = Fake.new("Player", "Tester", Sim.services.Players)
	Fake.new("PlayerGui", "PlayerGui", player)
	player.props.UserId, player.props.DisplayName = id, "Tester"
	player.props.LoadCharacterAsync = function()
		local character = Fake.new("Model", "Character", Sim.workspace)
		Fake.new("Humanoid", "Humanoid", character).Health = 100
		player.props.Character = character
		player.CharacterAdded:Fire(character)
	end
	return player
end

function Sim.scene()
	Sim.services, Sim.workspace = newServices(), Fake.new("Workspace")
	Sim.workspace.props.CurrentCamera = { CFrame = { LookVector = roblox.Vector3.new(0, 0, -1) } }
	newShared(Sim.services)
	newRemotes(Sim.services)
end

function Sim.start()
	Sim.scene()
	if Sim.before then Sim.before() end -- a test changes the world before any script runs
	Sim.player = Sim.newPlayer(1)
	Sim.services.Players.props.LocalPlayer = Sim.player
	Sim.serverLoop = nil
	local loop = coroutine.create(loadFile("src/server/Main.server.luau", "server"))
	assert(coroutine.resume(loop))
	Sim.serverLoop = loop
	Sim.services.Players.PlayerAdded:Fire(Sim.player)
	if Sim.screen == false then return end -- for a test of the server alone
	loadFile("src/client/Main.client.luau", "client")()
	for _, one in table.clone(Sim.sent) do -- Roblox keeps what was sent before the screen listened
		if one.player == Sim.player then Sim.services.ReplicatedStorage.Remotes.Phase.OnClientEvent:Fire(one.kind, one.info) end
	end
end

-- The last message of a kind sent to a player's screen.
function Sim.last(kind, player)
	for i = #Sim.sent, 1, -1 do
		local one = Sim.sent[i]
		if one.kind == kind and (not player or one.player == player) then return one.info end
	end
	return nil
end

local function runTimers()
	for i = #Sim.timers, 1, -1 do
		local timer = Sim.timers[i]
		if timer.at <= Sim.now then
			table.remove(Sim.timers, i)
			timer.f(table.unpack(timer.args))
		end
	end
end

-- The clock alone, without drawing: for tests of long times.
function Sim.skip(seconds)
	Sim.now += seconds
	runTimers()
end

-- One second of the server's clock.
function Sim.tick()
	Sim.skip(1)
	assert(coroutine.resume(Sim.serverLoop, true))
end

-- Draws frames at 60 per second; `eachFrame` may press or release buttons.
function Sim.advance(seconds, eachFrame)
	for _ = 1, math.ceil(seconds * 60) do
		Sim.now += 1 / 60
		if eachFrame then eachFrame() end
		Sim.services.RunService.RenderStepped:Fire(1 / 60)
		Sim.services.RunService.Heartbeat:Fire(1 / 60)
		runTimers()
	end
end

return Sim
