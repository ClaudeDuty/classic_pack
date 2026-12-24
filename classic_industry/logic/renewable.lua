-- Energy out of water and wind. Pure Lua. Output is counted in hundredths of an
-- EU per tick, so that nothing gets lost by rounding.
local renewable = {}

function renewable.water(blocks, values)
	return blocks * values.per_block
end

-- Every block in the way counts as one block less of height.
function renewable.wind(y, blocked, values)
	local height = y - blocked - values.sea_level
	local share = math.max(0, math.min(1, height / (values.best_height - values.sea_level)))
	return math.floor(share * values.output * 100 + 0.5)
end

-- rest: hundredths left from before. Returns whole EU and the new rest.
function renewable.collect(rest, hundredths, ticks)
	local sum = rest + hundredths * ticks
	return math.floor(sum / 100), sum % 100
end

function renewable.packet(hundredths)
	return math.max(1, math.ceil(hundredths / 100))
end

return renewable
