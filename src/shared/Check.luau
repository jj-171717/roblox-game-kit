--!strict
-- Small questions about a value that came from outside: a save, or a player's device. Used by Fields.luau and by Rules.acts.
export type Test = (any) -> boolean
local Check = {}

local MOST = 2 ^ 53 -- past this a number no longer counts one by one

-- Any sum of money: not below zero, not endless, and not "not a number".
function Check.amount(n: any): boolean
	return type(n) == "number" and n >= 0 and n < math.huge
end

function Check.whole(n: any): boolean
	return type(n) == "number" and n >= 0 and n <= MOST and n % 1 == 0
end

function Check.flag(value: any): boolean
	return type(value) == "boolean"
end

-- A number from `low` to `high`.
function Check.between(low: number, high: number): Test
	return function(n)
		return type(n) == "number" and n >= low and n <= high
	end
end

-- A text of at most `most` letters.
function Check.text(most: number): Test
	return function(value)
		return type(value) == "string" and #value <= most and utf8.len(value) ~= nil
	end
end

-- The name of something in `known`, for example an item of Config.
function Check.key(known: { [any]: any }): Test
	return function(value)
		return type(value) == "string" and known[value] ~= nil
	end
end

function Check.maybe(test: Test): Test
	return function(value)
		return value == nil or test(value)
	end
end

-- 1, 2, 3 and so on without a gap, at most `most`.
function Check.list(test: Test, most: number): Test
	return function(value)
		if type(value) ~= "table" or #value > most then return false end
		local count = 0
		for _, item in value do
			if not test(item) then return false end
			count += 1
		end
		return count == #value
	end
end

function Check.map(key: Test, test: Test): Test
	return function(value)
		if type(value) ~= "table" then return false end
		for name, item in value do
			if type(name) ~= "string" then return false end -- the store turns number keys into text; use tostring
			if not key(name) or not test(item) then return false end
		end
		return true
	end
end

-- Exactly these fields.
function Check.record(fields: { [string]: Test }): Test
	return function(value)
		if type(value) ~= "table" then return false end
		for name, test in fields do
			if not test(value[name]) then return false end
		end
		for name in value do
			if not fields[name] then return false end
		end
		return true
	end
end

return Check
