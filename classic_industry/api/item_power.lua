-- EU inside items. An item becomes chargeable with item_power.register(name,
-- { capacity, tier, rate }). The charge is in its meta and shows as wear.
--
-- An item may have a twin for when it has less than one use left, registered as
-- <name>_empty: the game decides by name what a tool can dig.
local charge = dofile(core.get_modpath("classic_industry") .. "/logic/item_charge.lua")

local item_power = {}
classic_industry.item_power = item_power

local powers, twins, gives = {}, {}, {}

-- opts: gives = true for what machines may take energy from; least = the EU of
-- one use, for an item with an empty twin.
function item_power.register(name, power, opts)
	opts = opts or {}
	powers[name], gives[name] = power, opts.gives
	if opts.least then
		local empty = name .. "_empty"
		powers[empty] = power
		twins[name] = { full = name, empty = empty, least = opts.least }
		twins[empty] = twins[name]
	end
end

function item_power.gives(stack)
	return gives[stack:get_name()] == true
end

function item_power.get_power(stack)
	return powers[stack:get_name()]
end

-- An item that never was charged is full if it has no wear bar, as in the
-- creative inventory, and empty otherwise. Recipes give the empty one.
function item_power.get(stack)
	local power = powers[stack:get_name()]
	if not power then return 0 end
	local meta = stack:get_meta()
	if meta:contains("eu") then return meta:get_int("eu") end
	return stack:get_wear() == 0 and power.capacity or 0
end

function item_power.set(stack, eu)
	eu = math.floor(eu + 0.5)
	stack:get_meta():set_int("eu", eu)
	stack:set_wear(charge.wear(powers[stack:get_name()], eu))
	local twin = twins[stack:get_name()]
	if twin then stack:set_name(eu < twin.least and twin.empty or twin.full) end
end

function item_power.is_full(stack)
	local power = powers[stack:get_name()]
	return power ~= nil and item_power.get(stack) >= power.capacity
end

-- Both change the stack and return the EU that moved. `block_tier` is the tier
-- of the block doing it.
function item_power.charge(stack, offered, ticks, block_tier)
	local power = powers[stack:get_name()]
	if not power then return 0 end
	local stored = item_power.get(stack)
	local moved = charge.accepted(power, stored, offered, ticks, block_tier)
	if moved > 0 then item_power.set(stack, stored + moved) end
	return moved
end

function item_power.discharge(stack, wanted, ticks, block_tier)
	local power = powers[stack:get_name()]
	if not power or block_tier < power.tier then return 0 end
	local stored = item_power.get(stack)
	local moved = math.max(0, math.min(stored, wanted, power.rate * ticks))
	if moved > 0 then item_power.set(stack, stored - moved) end
	return moved
end

------------------------------------------------------- worn and in the hand

local compat = classic_lib.compat

-- What fills the tool in the hand of who wears it.
local function feeder(player)
	return next(compat.worn(player, "classic_feeder"))
end

function item_power.can_use(player, stack, eu)
	if core.is_creative_enabled(player:get_player_name()) or item_power.get(stack) >= eu then return true end
	local _, pack = feeder(player)
	return pack ~= nil and item_power.get(pack) >= eu
end

-- Pays for one use of the tool in the hand; the pack on the back pays first.
-- Changes the stack, and returns whether there was enough.
function item_power.use(player, stack, eu)
	if core.is_creative_enabled(player:get_player_name()) then return true end
	local slot, pack = feeder(player)
	local stored = item_power.get(stack)
	if slot and item_power.get(pack) >= eu then
		item_power.set(pack, item_power.get(pack) - eu)
		compat.put_worn(player, slot, pack)
		return true
	end
	if stored < eu then return false end
	item_power.set(stack, stored - eu)
	return true
end

-- Fills the tool in the hand. Not while digging, which would start over.
function classic_industry.feed_tool(player, ticks)
	local slot, pack = feeder(player)
	if not slot or player:get_player_control().dig then return end
	local tool = player:get_wielded_item()
	local pack_power = powers[pack:get_name()]
	local moved = item_power.charge(tool, item_power.get(pack), ticks, pack_power.tier)
	if moved == 0 then return end
	player:set_wielded_item(tool)
	item_power.set(pack, item_power.get(pack) - moved)
	compat.put_worn(player, slot, pack)
end

local FEED_EVERY, waited = 0.5, 0
core.register_globalstep(function(dtime)
	waited = waited + dtime
	if waited < FEED_EVERY then return end
	for _, player in ipairs(core.get_connected_players()) do
		classic_industry.feed_tool(player, math.floor(waited * 20))
	end
	waited = 0
end)

----------------------------------------------------------- electric armor

-- Wearables that soften blows for energy need the group classic_electric_armor
-- and the part of each blow they take.
local shields = {}
function item_power.register_shield(name, part)
	shields[name] = part
end

compat.on_blow(function(player, damage)
	local left, cost = damage, classic_industry.balance.eu_per_damage
	for slot, stack in pairs(compat.worn(player, "classic_electric_armor")) do
		local eu = item_power.get(stack)
		-- As far as the charge goes.
		local taken = math.min(damage * shields[stack:get_name()], eu / cost)
		if taken > 0 then
			item_power.set(stack, eu - taken * cost)
			compat.put_worn(player, slot, stack)
			left = left - taken
		end
	end
	return left
end)

-- What is made of charged items starts with their charge.
local function carry_charge(stack, _, grid)
	local power = powers[stack:get_name()]
	if not power then return end
	local eu = 0
	for _, ingredient in ipairs(grid) do eu = eu + item_power.get(ingredient) end
	item_power.set(stack, math.min(power.capacity, eu))
	return stack
end
core.register_on_craft(carry_charge)
core.register_craft_predict(carry_charge)

-- For item definitions: the charge in the tooltip.
local S = core.get_translator("classic_industry")
function item_power.empty_stack(name)
	return name .. " 1 65535"
end

function item_power.tooltip(power)
	return S("Holds up to @1 EU", classic_lib.thousands(power.capacity))
end
