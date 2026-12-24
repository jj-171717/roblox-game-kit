--!strict
-- Puts Theme.light on: Lighting itself, and one effect of each other class under it.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.Shared.Theme)

local Light = {}

function Light.apply()
	for class, props in Theme.light do
		local target: any = if class == "Lighting" then Lighting else Lighting:FindFirstChildOfClass(class) or Instance.new(class)
		for key, value in props do
			target[key] = value
		end
		if target ~= Lighting then
			target.Parent = Lighting
		end
	end
end

return Light
