-- What a Scrap Box may hold. All weights are approx. Pure data and Lua.
-- `item` is a name of ours without the mod, or a key of compat.names.
local box = {}

box.prizes = {
	-- mostly rubbish
	{ weight = 60, item = "dirt" },
	{ weight = 60, item = "gravel" },
	{ weight = 60, item = "netherrack" },
	{ weight = 50, item = "stick" },
	{ weight = 40, item = "rotten_flesh" },
	{ weight = 40, item = "string" },
	-- useful things
	{ weight = 40, item = "bone" },
	{ weight = 30, item = "feather" },
	{ weight = 30, item = "leather" },
	{ weight = 30, item = "bread" },
	{ weight = 30, item = "apple" },
	{ weight = 25, item = "sticky_resin", ours = true },
	{ weight = 25, item = "coal_dust", ours = true },
	{ weight = 20, item = "copper_dust", ours = true },
	{ weight = 20, item = "tin_dust", ours = true },
	{ weight = 20, item = "iron_dust", ours = true },
	{ weight = 20, item = "redstone" },
	{ weight = 15, item = "glowstone_dust" },
	{ weight = 12, item = "slimeball" },
	{ weight = 10, item = "gold_dust", ours = true },
	{ weight = 8, item = "raw_uranium", ours = true },
	-- a good day
	{ weight = 5, item = "ender_pearl" },
	{ weight = 3, item = "emerald" },
	{ weight = 2, item = "diamond" },
}

function box.total()
	local total = 0
	for _, prize in ipairs(box.prizes) do total = total + prize.weight end
	return total
end

-- ticket: a whole number from 1 to total()
function box.draw(ticket)
	for _, prize in ipairs(box.prizes) do
		ticket = ticket - prize.weight
		if ticket <= 0 then return prize end
	end
end

return box
