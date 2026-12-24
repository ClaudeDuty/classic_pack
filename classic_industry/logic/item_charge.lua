-- EU stored inside items. `power` is { capacity, tier, rate }. Pure Lua.
local charge = {}

-- How much an item with `stored` EU takes from `offered` in this many ticks.
function charge.accepted(power, stored, offered, ticks, block_tier)
	if block_tier < power.tier then return 0 end
	return math.max(0, math.min(power.capacity - stored, offered, power.rate * ticks))
end

-- Wear that shows the charge. A full item has no bar; an empty one still exists.
function charge.wear(power, stored)
	if stored >= power.capacity then return 0 end
	return math.max(1, math.min(65535, math.floor((1 - stored / power.capacity) * 65535)))
end

return charge
