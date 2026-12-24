-- The Tank: 16 buckets of one fluid. Tanks on top of each other work as one.
local S = core.get_translator("classic_logistics")
local lib = classic_lib
local column = dofile(core.get_modpath("classic_logistics") .. "/logic/column.lua")
local NAME, CAPACITY = "classic_logistics:tank", 16 * lib.fluids.BUCKET
local names = lib.compat.names

local function amount_at(pos) return core.get_meta(pos):get_int("amount") end

-- The tanks that work as one with the one at `pos`: their positions, the lowest
-- first, the fluid, and how much of it they hold.
local function column_at(pos)
	local low, high, fluid = column.find(function(offset)
		local node = core.get_node_or_nil(vector.offset(pos, 0, offset, 0))
		if not node then return nil end
		local name, held = lib.tank.of(node)
		if name ~= NAME then return nil end
		return held or false
	end)
	local list, total = {}, 0
	for offset = low, high do
		list[#list + 1] = vector.offset(pos, 0, offset, 0)
		total = total + amount_at(list[#list])
	end
	return list, fluid, total
end

local function pour(list, fluid, total)
	for i, amount in ipairs(column.spread(total, #list, CAPACITY)) do
		if amount_at(list[i]) ~= amount then core.get_meta(list[i]):set_int("amount", amount) end
		lib.tank.show(list[i], fluid, amount, CAPACITY)
	end
end

-- Lets the fluid sink after a tank was added.
local function settle(pos) pour(column_at(pos)) end

lib.tank.register(NAME, {
	description = S("Tank"),
	tooltip = S("Holds @1 buckets of a fluid", CAPACITY / lib.fluids.BUCKET),
	longdesc = S("Shows how full it is. Tanks on top of each other work as one, and the lower ones fill first. "
		.. "Taken away, a Tank keeps what is inside."),
	usagehelp = S("Click it with a bucket to fill or empty it, or join it to a Fluid Extractor with Fluid Tubes."),
	texture = "classic_logistics_tank.png",
	container = {
		identity = function(pos) return core.pos_to_string(column_at(pos)[1]) end,
		get = function(pos)
			local list, fluid, total = column_at(pos)
			return total > 0 and fluid or nil, total, #list * CAPACITY
		end,
		fill = function(pos, _, fluid, amount)
			local list, held, total = column_at(pos)
			if held and held ~= fluid then return 0 end
			local accepted = math.min(amount, #list * CAPACITY - total)
			if accepted > 0 then pour(list, fluid, total + accepted) end
			return math.max(0, accepted)
		end,
		drain = function(pos, _, fluid, amount)
			local list, held, total = column_at(pos)
			if held ~= fluid then return 0 end
			local drained = math.min(amount, total)
			if drained > 0 then pour(list, fluid, total - drained) end
			return drained
		end,
	},
	fields = {
		on_construct = function(pos) core.get_meta(pos):mark_as_private("amount") end,
		after_place_node = function(pos, _, stack)
			local meta = stack:get_meta()
			local fluid, amount = meta:get_string("fluid"), meta:get_int("amount")
			if lib.fluids.registered[fluid] and amount > 0 then
				core.get_meta(pos):set_int("amount", math.min(CAPACITY, amount))
				lib.tank.show(pos, fluid, amount, CAPACITY)
			end
			settle(pos)
		end,
		preserve_metadata = function(_, node, meta, drops)
			local _, fluid = lib.tank.of(node)
			local amount = tonumber(meta.amount) or 0
			if not fluid or amount <= 0 then return end
			for _, stack in ipairs(drops) do
				if stack:get_name() == NAME then
					local item = stack:get_meta()
					item:set_string("fluid", fluid)
					item:set_int("amount", amount)
					item:set_string("description", S("Tank") .. "\n" .. core.colorize("#a8a8a8",
						S("@1: @2 of @3 mB", lib.fluids.registered[fluid].description, lib.thousands(amount), lib.thousands(CAPACITY))))
				end
			end
		end,
	},
})

local glass, iron = names.glass, names.iron_ingot
core.register_craft({
	output = NAME,
	recipe = { { iron, glass, iron }, { glass, "", glass }, { iron, glass, iron } },
})
