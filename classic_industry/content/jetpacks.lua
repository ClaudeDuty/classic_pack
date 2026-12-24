-- Four jetpacks, each made out of the last. How they fly is in logic/flight.lua.
local S = core.get_translator("classic_industry")
local lib, item_power, balance = classic_lib, classic_industry.item_power, classic_industry.balance
local compat, names, CI = lib.compat, lib.compat.names, "classic_industry:"
local flight = dofile(core.get_modpath("classic_industry") .. "/logic/flight.lua")

local ID = "classic_industry:jetpack"
local PAY_EVERY = 0.5 -- seconds between writes to the jetpack
local FEET = 0.3 -- half the width of a player

------------------------------------------------------------------- the items

local packs, order = {}, {} -- what flies, by item name; the four ids, worst first
classic_industry.jetpacks = { order = order }

-- Lets something worn with the group classic_jetpack fly. pack: see
-- balance.jetpacks. The empty twin of an item is the same thing in flight.
local function register(name, pack, effects)
	packs[name] = { pack = pack, effects = effects }
	packs[name .. "_empty"] = packs[name]
end

-- The same for an item that has a jetpack built in.
function classic_industry.jetpacks.register_as(name, id, pack)
	register(name, pack, packs[CI .. id].effects)
end

local function jetpack(id, description, news, help, effects)
	local pack, name = balance.jetpacks[id], CI .. id
	compat.register_armor_piece(name, {
		description = description, element = "torso",
		groups = { classic_jetpack = 1, classic_feeder = pack.feeds and 1 or nil,
			classic_electric_armor = pack.absorbs and 1 or nil },
		tooltip = S("Hold jump to rise; press it twice to hover, sneak to go down") .. "\n" .. (news and news .. "\n" or "")
			.. item_power.tooltip(pack),
		longdesc = help .. " " .. S("Hold jump to rise and let go to fall. Press jump twice to stay in the air: jump goes "
			.. "up, sneak goes down. Press it twice again, or land, to turn it off. Falls do not hurt while it "
			.. "is on, or while you hold sneak."),
		image = "classic_industry_inv_" .. id .. ".png", texture = "classic_industry_" .. id .. ".png",
	})
	item_power.register(name, pack)
	if pack.absorbs then item_power.register_shield(name, pack.absorbs) end
	register(name, pack, effects or {})
	order[#order + 1] = id
end

jetpack("electric_jetpack", S("Electric Jetpack"), nil,
	S("The first way up, for as long as its batteries last."),
	{ flame = compat.textures.flame, smoke = "classic_industry_smoke.png", sound = 0.35 })
jetpack("advanced_jetpack", S("Advanced Jetpack"), S("Faster, and flies far longer"),
	S("Two Energy Crystals carry you faster, and for much longer."),
	{ flame = compat.textures.flame, sound = 0.25 })
jetpack("turbo_jetpack", S("Turbo Jetpack"),
	S("Sprint in the air for a boost") .. "\n" .. S("Protects like an iron chestplate"),
	S("Sprinting gives a boost, for twice the energy."),
	{ flame = compat.textures.soul_flame, sound = 0.2 })
jetpack("gravity_jetpack", S("Gravity Jetpack"),
	S("Silent, and the fastest of all") .. "\n" .. S("Feeds the electric tool in your hand") .. "\n"
		.. S("Protects like a diamond chestplate"),
	S("It burns nothing: gravity just lets go of you. It also feeds the tool in your hand, like a BatPack."))

local iron, circuit, better = CI .. "refined_iron_ingot", CI .. "electronic_circuit", CI .. "advanced_circuit"
local alloy, carbon, fibre = CI .. "advanced_alloy", CI .. "carbon_plate", CI .. "glass_fibre_cable"
local crystal, lapotron = CI .. "energy_crystal", CI .. "lapotron_crystal"
local red, gold, rod = names.redstone, names.gold_ingot, names.blaze_rod
for id, recipe in pairs({
	electric_jetpack = { { iron, circuit, iron }, { iron, CI .. "batbox", iron }, { red, "", red } },
	advanced_jetpack = { { alloy, better, alloy }, { crystal, CI .. "electric_jetpack", crystal }, { gold, "", gold } },
	turbo_jetpack = { { carbon, better, carbon }, { lapotron, CI .. "advanced_jetpack", lapotron }, { rod, "", rod } },
	gravity_jetpack = { { lapotron, names.nether_star, lapotron }, { fibre, CI .. "turbo_jetpack", fibre },
		{ "", CI .. "advanced_machine_block", "" } },
}) do
	core.register_craft({ output = item_power.empty_stack(CI .. id), recipe = recipe })
end

------------------------------------------------------------------- in flight

local flights = {} -- by player name

local function worn(player)
	local slot, stack = next(compat.worn(player, "classic_jetpack"))
	return slot, stack, stack and packs[stack:get_name()]
end

local function walkable(pos)
	local def = core.registered_nodes[core.get_node(pos).name]
	return not def or def.walkable or def.climbable or def.liquidtype ~= "none"
end

-- Standing, swimming or climbing. Unknown nodes count, so nobody flies into them.
local function is_grounded(pos, speed)
	if walkable(vector.offset(pos, 0, 0.5, 0)) then return true end
	if speed > 0.5 then return false end
	for _, x in ipairs({ -FEET, FEET }) do
		for _, z in ipairs({ -FEET, FEET }) do
			if walkable(vector.offset(pos, x, -0.2, z)) then return true end
		end
	end
	return false
end

local function pay(player, state)
	local slot, stack, kind = worn(player)
	if slot and state.unpaid > 0 and kind == state.kind then
		item_power.set(stack, math.max(0, item_power.get(stack) - math.ceil(state.unpaid)))
		compat.put_worn(player, slot, stack)
	end
	state.unpaid, state.since_paid = 0, 0
end

local function show_charge(player, state, share)
	local percent = math.ceil(share * 100)
	local text, color = S("Jetpack: @1%", percent), percent < 10 and 0xff5050 or 0xffffff
	if state.flight.hover then text = text .. " - " .. S("hovering") end
	if text == state.text then return end
	if state.hud then
		player:hud_change(state.hud, "text", text)
		player:hud_change(state.hud, "number", color)
	else
		state.hud = player:hud_add({
			type = "text", position = { x = 0.5, y = 1 }, offset = { x = 0, y = -130 }, text = text, number = color,
			alignment = { x = 0, y = 0 }, z_index = 100,
		})
	end
	state.text = text
end

-- Two short flames under the tanks on the back.
local function flames(player, effects)
	local back = core.yaw_to_dir(player:get_look_horizontal()) * -0.3
	local side = vector.new(back.z, 0, -back.x) * 0.5
	local pos, speed = player:get_pos() + back, player:get_velocity()
	pos.y = pos.y + 0.65 + math.max(0, speed.y) * 0.12 -- the player rises while this is on its way
	for _, image in ipairs({ effects.flame, effects.smoke }) do
		for _, sign in ipairs({ -1, 1 }) do
			local at = pos + side * sign
			core.add_particlespawner({
				amount = image == effects.smoke and 1 or 3, time = 0.1, texture = image, glow = image == effects.flame and 14 or 0,
				pos = { min = at - vector.new(0.04, 0.1, 0.04), max = at + vector.new(0.04, 0, 0.04) },
				vel = { min = speed + vector.new(-0.2, -4, -0.2), max = speed + vector.new(0.2, -3, 0.2) },
				exptime = { min = 0.1, max = image == effects.smoke and 0.7 or 0.25 },
				size = { min = 0.8, max = 1.4 }, collisiondetection = false,
			})
		end
	end
end

local function land(player, state)
	pay(player, state)
	if state.sound then core.sound_fade(state.sound, 2, 0) end
	if state.hud then player:hud_remove(state.hud) end
	state.sound, state.hud, state.text, state.flying = nil, nil, nil, false
	compat.set_physics(player, "gravity", ID, nil)
	compat.set_physics(player, "speed", ID, nil)
	state.pace = nil
end

local function take_off(player, state, effects)
	state.flying = true
	compat.set_physics(player, "gravity", ID, 0)
	if effects.sound then
		state.sound = core.sound_play(compat.sound_files.flame,
			{ object = player, gain = effects.sound, max_hear_distance = 16, loop = true })
	end
end

-- One step for a player; also what the globalstep calls.
function classic_industry.fly(player, dtime)
	local name = player:get_player_name()
	local state = flights[name]
	local slot, stack, kind = worn(player)
	if not slot or player:get_attach() or state and state.kind ~= kind then
		if state and state.flying then land(player, state) end
		flights[name] = nil
		return
	end
	if not state then
		state = { kind = kind, flight = flight.new(), unpaid = 0, since_paid = 0, flying = false }
		flights[name] = state
	end

	local pack, control, pos, speed = kind.pack, player:get_player_control(), player:get_pos(), player:get_velocity().y
	local eu = item_power.get(stack) - state.unpaid
	local result = flight.step(pack, state.flight, {
		jump = control.jump, sneak = control.sneak, sprint = pack.boost and compat.is_sprinting(player),
		ground = is_grounded(pos, speed), eu = eu, vy = speed, dt = dtime,
	})
	if not state.flight.on then
		if state.flying then land(player, state) end
		return
	end

	if not state.flying then take_off(player, state, kind.effects) end
	if result.push ~= 0 then player:add_velocity(vector.new(0, result.push, 0)) end
	local pace = result.boost and pack.boost or pack.speed
	if pace ~= state.pace then
		state.pace = pace
		compat.set_physics(player, "speed", ID, pace)
	end
	if kind.effects.flame then flames(player, kind.effects) end
	if not core.is_creative_enabled(name) then state.unpaid = state.unpaid + result.cost end
	state.since_paid = state.since_paid + dtime
	show_charge(player, state, math.max(0, eu - result.cost) / pack.capacity)
	if state.since_paid >= PAY_EVERY or eu - result.cost <= 0 then pay(player, state) end
end

-- Whether the jetpack takes the blow of a fall that ends now: it works, or sneak is held.
function classic_industry.jetpacks.breaks_fall(player)
	local state = flights[player:get_player_name()]
	local _, _, kind = worn(player)
	return state ~= nil and state.kind == kind and flight.breaks_fall(state.flight)
end

core.register_globalstep(function(dtime)
	for _, player in ipairs(core.get_connected_players()) do
		if player:get_hp() > 0 then classic_industry.fly(player, dtime) end
	end
end)

local function forget(player)
	local state = flights[player:get_player_name()]
	if state and state.flying then land(player, state) end
	flights[player:get_player_name()] = nil
end
core.register_on_leaveplayer(forget)
core.register_on_dieplayer(forget)
-- The game remembers these, so a server that crashed would leave a player floating.
core.register_on_joinplayer(function(player)
	compat.set_physics(player, "gravity", ID, nil)
	compat.set_physics(player, "speed", ID, nil)
end)
