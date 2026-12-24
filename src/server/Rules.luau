--!strict
-- GAME FILE. The rules of this game: click the box, buy levels. The kit (Main.server.luau) calls everything here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Parts = require(ReplicatedStorage.Shared.Parts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Short = require(ReplicatedStorage.Shared.Short)
local Theme = require(ReplicatedStorage.Shared.Theme)
local Money = require(script.Parent.Money)

type Session = Money.Session
-- `most`: how many a second. `takes`: one test (Check.luau) for each thing sent along; anything else is thrown away.
type Act = { most: number, takes: { (any) -> boolean }, run: (Session, ...any) -> () }

local Rules = {}

local function level(session: Session): any
	return Config.Levels[session.state.level]
end

-- What follows from the level: the income and the next thing to save for.
local function refresh(session: Session)
	local now, nextUp = level(session), Config.Levels[session.state.level + 1]
	session.rate = if now then now.rate else 0
	session.goal = if nextUp then { name = nextUp.name, does = nextUp.does, cost = nextUp.cost } else nil
end

local function near(session: Session): boolean
	local character = session.player.Character
	return character ~= nil and (character:GetPivot().Position - Config.Box.at).Magnitude <= Config.Box.reach
end

local function click(session: Session)
	if near(session) then
		local now = level(session)
		Money.add(session, if now then now.pay else Config.Box.pay)
	end
end

local function buy(session: Session)
	local goal = session.goal
	if goal and Money.spend(session, goal.cost) then
		session.state.level += 1
		refresh(session)
		Money.sync(session)
		Remotes.Phase:FireClient(session.player, "shout", { message = goal.name .. "!" })
	end
end

Rules.acts = {
	click = { most = 12, takes = {}, run = click },
	buy = { most = 4, takes = {}, run = buy },
} :: { [string]: Act }

-- Once, before anyone joins: build the world.
function Rules.start(_sessions: { [Player]: Session })
	local spec = Config.Box
	local box = Parts.make(workspace, Vector3.one * spec.size, CFrame.new(spec.at), Theme.colours.bright, Enum.Material.Wood)
	box.Name = "Box"
	Parts.make(workspace, Vector3.new(80, 1, 80), CFrame.new(0, -0.5, 0), Theme.colours.ground, Enum.Material.Grass).Name = "Ground"
end

-- A player is in; `away` is how many seconds they were gone.
function Rules.joined(session: Session, away: number)
	refresh(session)
	local paid = math.floor(math.min(away, Config.Away.most) * session.rate * Config.Away.share)
	if paid > 0 then
		Money.add(session, paid)
		Remotes.Phase:FireClient(session.player, "card", { text = `Welcome back!\nWhile you were away: {Short.number(paid)}`, button = "COLLECT" })
	end
end

-- Every second, for each player.
function Rules.tick(_session: Session) end

-- Just before the last save of a visit. Nothing in here may wait.
function Rules.left(_session: Session) end

return Rules
