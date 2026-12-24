-- Energy between blocks: buffers, delivery through cables, what goes wrong with
-- too much voltage. The rules themselves are in logic/energy_math.lua.
--
-- A block that holds EU registers itself:
--   energy.register_device(node_name, {
--     capacity, max_input   EU, and EU per packet it survives; each may also be
--                           a function(pos)
--     accepts(node, side)   optional; may energy enter through this face?
--     on_receive(pos)       optional; called after EU arrived
--   })
-- and needs the group classic_eu = 1. Its EU is the integer "eu" in its meta.
local lib = classic_lib
local math_eu = dofile(core.get_modpath("classic_industry") .. "/logic/energy_math.lua")
local balance, settings = classic_industry.balance, classic_industry.settings

local energy = { math = math_eu }
classic_industry.energy = energy

local devices, cables = {}, {}
local LIVE_FOR = 2.5 -- seconds a cable stays dangerous after its last packet

function energy.register_device(node_name, def)
	devices[node_name] = def
end

function energy.register_cable(node_name, cable)
	cables[node_name] = cable
end

function energy.get_device(pos)
	return devices[core.get_node(pos).name]
end

-- A field of a device that may be a number or a function(pos).
local function value(field, pos)
	return type(field) == "function" and field(pos) or field
end

function energy.get(pos)
	return core.get_meta(pos):get_int("eu")
end

function energy.set(pos, eu)
	core.get_meta(pos):set_int("eu", eu)
end

local net = lib.networks.new({
	name = "classic_industry",
	is_conductor = function(node) return cables[node.name] ~= nil end,
	is_endpoint = function(node, _, side)
		local device = devices[node.name]
		return device ~= nil and device.max_input ~= 0 and (not device.accepts or device.accepts(node, side))
	end,
	initial = math_eu.start_route(),
	step = function(acc, node, pos) return math_eu.extend(acc, cables[node.name], pos) end,
	watches = function(name)
		return core.get_item_group(name, "classic_cable") > 0 or core.get_item_group(name, "classic_eu") > 0
	end,
	max_conductors = settings.max_network_size,
})
energy.network = net

local function melt(pos)
	core.remove_node(pos)
	core.sound_play("fire_extinguish_flame", { pos = pos, max_hear_distance = 16, gain = 0.5 }, true)
	core.add_particlespawner({
		amount = 12, time = 0.2, texture = "classic_industry_smoke.png",
		minpos = vector.offset(pos, -0.2, -0.2, -0.2), maxpos = vector.offset(pos, 0.2, 0.2, 0.2),
		minvel = vector.new(-0.4, 0.4, -0.4), maxvel = vector.new(0.4, 1.4, 0.4),
		minexptime = 0.5, maxexptime = 1.2, minsize = 1, maxsize = 3,
	})
end

-- The block is gone; what it had inside lies in the crater.
local function blow_up(pos)
	local contents = {}
	for _, list in pairs(core.get_meta(pos):get_inventory():get_lists()) do
		for _, stack in ipairs(list) do
			if not stack:is_empty() then contents[#contents + 1] = stack end
		end
	end
	core.remove_node(pos)
	lib.compat.explode(pos, balance.overvoltage_strength, { drop_chance = 1 })
	for _, stack in ipairs(contents) do core.add_item(pos, stack) end
end

-- Sends up to `count` packets of `packet` EU from the block at `pos`, through
-- the faces in `dirs` or all of them. Returns the EU that left the block.
function energy.send(pos, packet, count, dirs)
	if count < 1 then return 0 end
	local routes, found = net:routes(pos, dirs)
	if #routes == 0 then return 0 end

	local targets = {}
	for i, route in ipairs(routes) do
		local device = energy.get_device(route.pos)
		if not device then -- another mod changed the map without a callback
			net:invalidate(route.pos)
			return 0
		end
		targets[i] = {
			acc = route.acc, max_input = value(device.max_input, route.pos), stored = energy.get(route.pos),
			capacity = value(device.capacity, route.pos),
		}
	end
	local result = math_eu.deliver(packet, count, targets, found.next_target or 1, not settings.machine_explosions)
	found.next_target = result.next
	if result.packets > 0 then
		found.live_packet, found.live_until = packet, core.get_us_time() / 1e6 + LIVE_FOR
	end

	for i, eu in ipairs(result.received) do
		if eu > 0 then
			local target = routes[i].pos
			energy.set(target, targets[i].stored + eu)
			local device = energy.get_device(target)
			if device.on_receive then device.on_receive(target) end
		end
	end
	-- Last, because it changes the network.
	local failure = result.failure
	if failure then
		local route = routes[failure.target]
		local where = failure.kind == "cable" and route.acc.weakest or route.pos
		core.log("action", ("[classic_industry] %d EU packet from %s destroyed the %s at %s"):format(
			packet, core.pos_to_string(pos), failure.kind, core.pos_to_string(where)))
		if failure.kind == "cable" then melt(where) else blow_up(where) end
	end
	return result.packets * packet
end

---------------------------------------------------------------------- shock

-- Damage of the cable at `pos` right now.
local function shock_at(pos)
	local cable, now, worst = cables[core.get_node(pos).name], core.get_us_time() / 1e6, 0
	for _, found in ipairs(net:searches_through(pos)) do
		if found.live_until and found.live_until > now then
			worst = math.max(worst, math_eu.shock(found.live_packet, cable, balance.shock.eu_per_damage))
		end
	end
	return worst
end

-- Hurts a player who stands close to a bare cable with current.
function classic_industry.shock_player(player)
	local feet = player:get_pos()
	local worst = 0
	for _, pos in ipairs(core.find_nodes_in_area(vector.offset(feet, -1.5, -1.5, -1.5),
			vector.offset(feet, 1.5, 3, 1.5), "group:classic_bare_cable")) do
		-- Distance from the cable to the line between the feet and the head.
		local height = math.max(0, math.min(1.6, pos.y - feet.y))
		if vector.distance(pos, vector.offset(feet, 0, height, 0)) <= balance.shock.reach then
			worst = math.max(worst, shock_at(pos))
		end
	end
	if worst > 0 and not next(lib.compat.worn(player, "classic_insulating")) then
		lib.compat.hurt(player, worst, "classic_shock")
	end
end

local function shock_everyone()
	core.after(1, shock_everyone)
	for _, player in ipairs(core.get_connected_players()) do
		if player:get_hp() > 0 then classic_industry.shock_player(player) end
	end
end
core.after(1, shock_everyone)
