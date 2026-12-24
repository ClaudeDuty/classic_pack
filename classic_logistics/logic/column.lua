-- Tanks on top of each other share one fluid, and it sinks. Pure Lua, no engine.
local column = {}

-- Amounts for `count` tanks, the lowest first, that hold `total` together.
function column.spread(total, count, capacity)
	local amounts = {}
	for i = 1, count do
		amounts[i] = math.min(capacity, total)
		total = total - amounts[i]
	end
	return amounts
end

--[[ Which tanks around the one at 0 belong to its column.
at(offset): fluid of the tank that many blocks above (false if it is empty), or
            nil if there is no tank
returns the lowest and highest offset, and the fluid

An empty tank between two fluids belongs to the one below it. ]]
function column.find(at)
	local fluid = at(0)
	local function look(step)
		local offset = step
		while true do
			local found = at(offset)
			if found == nil or found and fluid and found ~= fluid then return offset - step end
			fluid = fluid or found
			offset = offset + step
		end
	end
	local low = look(-1) -- first, so that the lower fluid wins
	local high = look(1)
	return low, high, fluid or nil
end

return column
