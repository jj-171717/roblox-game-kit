--!strict
-- The cash. Only the server changes it, and only through here, so the counter on screen is always right.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Check = require(ReplicatedStorage.Shared.Check)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

-- The next thing to save for, shown under the counter. The game sets `session.goal`; nil shows nothing.
export type Goal = { name: string, does: string?, cost: number }
export type Session = {
	player: Player, state: { [string]: any }, ready: boolean, leaving: boolean, canSave: boolean, failed: number, calls: { [string]: number },
	rate: number, -- cash each second, set by the game
	goal: Goal?,
	data: { [string]: any }, -- for the game, never saved
}

local MOST = 1e300 -- past this a number turns endless, and an endless one cannot be saved
local Money = {}

-- `why` is "reward", "earn", "spend" or "sync"; the screen shows each its own way.
local function tell(session: Session, gain: number, why: string)
	Remotes.Phase:FireClient(session.player, "cash", { cash = session.state.cash, rate = session.rate, gain = gain, why = why, goal = session.goal })
end

-- After a change of `rate` or `goal`, and once after loading.
function Money.sync(session: Session)
	tell(session, 0, "sync")
end

function Money.add(session: Session, amount: number, why: string?)
	assert(Check.amount(amount), "cash comes in as a plain amount")
	session.state.cash = math.min(session.state.cash + amount, MOST)
	tell(session, amount, why or "reward")
end

-- Returns whether it was paid. Hand over what was bought only then, and before anything that waits.
function Money.spend(session: Session, price: number): boolean
	assert(Check.amount(price), "a price is a plain amount")
	if session.leaving or session.state.cash < price then
		return false
	end
	session.state.cash -= price
	tell(session, -price, "spend")
	return true
end

-- Once a second.
function Money.earn(session: Session)
	if session.rate > 0 then
		Money.add(session, session.rate, "earn")
	end
end

return Money
