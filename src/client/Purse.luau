--!strict
-- KIT. The money on screen: the counter rolls to each new balance and coins fly into it.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local make = require(ReplicatedStorage.Shared.Parts).new
local Theme = require(ReplicatedStorage.Shared.Theme)
local Gui = require(script.Parent.Gui)
local Sounds = require(script.Parent.Sounds)

local ROLL, EARN_ROLL, FLIGHT, GAP = 0.7, 1, 0.6, 0.05 -- seconds

type Coin = { frame: Frame, from: UDim2, age: number, last: boolean, busy: boolean }

local Purse = {}

local shown, start, target, rate = 0, 0, 0, 0
local displayed, displayedRate = -1, -1
local age, length, earns = 0, ROLL, 0
local seen = false
local coins: { Coin } = {}
local scale = make("UIScale", Gui.cash, {})

for i = 1, 8 do
	local frame = make("Frame", Gui.screen, { Name = "Coin", AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Theme.colours.coin, Visible = false, ZIndex = 8 }) :: Frame
	Gui.corner(frame, UDim.new(1, 0))
	make("UIStroke", frame, { Color = Theme.colours.ink, Thickness = 2 })
	coins[i] = { frame = frame, from = Gui.cash.Position, age = 0, last = false, busy = false }
end

local function render()
	local cash = math.floor(shown)
	if cash ~= displayed or rate ~= displayedRate then
		displayed, displayedRate = cash, rate
		local income = if rate > 0 then `   +{Gui.money(rate)}{Theme.words.perSecond}` else ""
		Gui.cash.Text = Gui.money(cash) .. income
	end
end

-- Takes a free coin, if any, and sends it off after `wait` seconds.
local function launch(size: number, wait: number): Coin?
	for _, coin in coins do
		if not coin.busy then
			coin.busy, coin.age, coin.last = true, -wait, false
			coin.from = UDim2.new(0.5, math.random(-90, 90), 0.6, math.random(-30, 30))
			coin.frame.Size = UDim2.fromOffset(size, size)
			return coin
		end
	end
	return nil
end

local function landed()
	Sounds.play("coin")
	scale.Scale = 1.3
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

local function fly(coin: Coin, dt: number)
	coin.age += dt
	local t = math.clamp(coin.age / FLIGHT, 0, 1)
	coin.frame.Visible = coin.age >= 0 and t < 1
	coin.frame.Position = coin.from:Lerp(Gui.cash.Position, t * t)
	if t >= 1 then
		coin.busy = false
		if coin.last then
			landed()
		end
	end
end

-- The bigger the gain beside the income, the more coins. The sound rides on the last one that really left.
local function handful(gain: number)
	local count = math.clamp(math.ceil(gain / math.max(rate, 1)), 1, 8)
	local final: Coin? = nil
	for i = 1, count do
		final = launch(22, (i - 1) * GAP) or final
	end
	if final then
		final.last = true
	end
end

-- A reward sends a handful; income sends one small coin every fifth second.
local function send(why: string, gain: number)
	if why == "reward" then
		handful(gain)
	elseif why == "earn" then
		earns += 1
		if earns % 5 == 0 then
			launch(14, 0)
		end
	end
end

-- The remote "cash" message.
function Purse.cash(info: any)
	if Gui.showCash(info) then
		Sounds.play("coin", 1, 1.3)
	end
	start, target, rate, age = shown, info.cash, info.rate, 0
	length = if info.why == "earn" then EARN_ROLL else ROLL
	-- Only animate increases. A debit or restored balance must be right at once.
	local reduced = GuiService.ReducedMotionEnabled
	if not seen or info.why == "sync" or info.gain <= 0 or target < shown or reduced then
		seen, shown, start = true, target, target
	end
	render()
	if info.gain > 0 and not reduced then
		send(info.why, info.gain)
	end
end

RunService.RenderStepped:Connect(function(dt: number)
	if shown ~= target then
		age += dt
		shown = if age >= length then target else start + (target - start) * age / length
		render()
	end
	for _, coin in coins do
		if coin.busy then
			fly(coin, dt)
		end
	end
end)

return Purse
