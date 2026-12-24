--!strict
-- Big numbers in a few letters: 1160 is 1.1K. Rounded down, so nobody reads more than they have.
local UNITS = { { 1, "" }, { 1e3, "K" }, { 1e6, "M" }, { 1e9, "B" }, { 1e12, "T" }, { 1e15, "Qa" }, { 1e18, "Qi" } }

local Short = {}

function Short.number(n: number): string
	local value, suffix = 0, ""
	for _, unit in UNITS do
		value, suffix = math.floor(n * 10 / (unit[1] :: number)) / 10, unit[2] :: string
		if value < 1000 then
			break
		end
	end
	return `{value}{suffix}`
end

return Short
