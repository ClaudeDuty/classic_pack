-- NanoSuit, whose chestplate takes a jetpack, and Nano Saber.
local S = core.get_translator("classic_industry")
local item_power, balance, jetpacks = classic_industry.item_power, classic_industry.balance, classic_industry.jetpacks
local compat, CI = classic_lib.compat, "classic_industry:"
local names, suit = compat.names, balance.nano_suit

------------------------------------------------------------------ NanoSuit

local HELP = S("Every blow it takes costs energy instead of wearing it out. Without energy it protects from nothing. "
	.. "It does not help against falls.")

local function empty_tip(tooltip)
	return core.colorize("#ff7070", S("Empty")) .. "\n" .. tooltip
end

-- A piece and its empty twin. more: groups, tooltip, help, power.
local function piece(id, element, description, absorbs, more)
	local power, name = more.power or suit.power, CI .. id
	local tooltip = S("Takes @1% of every blow", math.floor(absorbs * 100 + 0.5)) .. "\n"
		.. (more.tooltip and more.tooltip .. "\n" or "") .. item_power.tooltip(power)
	local def = {
		description = description, element = element, tooltip = tooltip, sound = "diamond",
		longdesc = more.help and more.help .. " " .. HELP or HELP,
		groups = table.copy(more.groups or {}), points = math.floor(absorbs * 25 + 0.5),
		image = "classic_industry_inv_" .. id .. ".png", texture = "classic_industry_" .. id .. ".png",
	}
	def.groups.classic_electric_armor = 1
	compat.register_armor_piece(name, def)

	def.groups.classic_electric_armor, def.groups.not_in_creative_inventory, def.points = nil, 1, nil
	def.tooltip = empty_tip(tooltip)
	def.image = def.image .. "^[multiply:#9a9a9a"
	compat.register_armor_piece(name .. "_empty", def)

	item_power.register(name, power, { least = balance.eu_per_damage })
	item_power.register_shield(name, absorbs)
end

piece("nano_helmet", "head", S("Nano Helmet"), suit.absorbs.nano_helmet, {})
piece("nano_leggings", "legs", S("Nano Leggings"), suit.absorbs.nano_leggings, {})
piece("nano_boots", "feet", S("Nano Boots"), suit.absorbs.nano_boots, {})

-- The chestplate alone and with each jetpack. One in the group classic_takes_<id>
-- can still take that jetpack: only a better one than it has, which is then lost.
local function chestplate(level, id, description, more)
	more.groups = more.groups or {}
	for better = level + 1, #jetpacks.order do
		more.groups["classic_takes_" .. jetpacks.order[better]] = 1
	end
	piece(id, "torso", description, suit.absorbs.nano_chestplate, more)
end

chestplate(0, "nano_chestplate", S("Nano Chestplate"), { tooltip = S("Craft it with a jetpack to join them") })

for level, id in ipairs(jetpacks.order) do
	local pack, joined = balance.jetpacks[id], "nano_chestplate_" .. id
	local power = table.copy(pack)
	power.capacity = pack.capacity + suit.power.capacity
	power.tier, power.rate = math.max(pack.tier, suit.power.tier), math.max(pack.rate, suit.power.rate)
	local jetpack = core.registered_items[CI .. id].description
	local best = level == #jetpacks.order
	chestplate(level, joined, S("Nano Chestplate with @1", jetpack), {
		power = power, groups = { classic_jetpack = 1, classic_feeder = pack.feeds and 1 or nil },
		tooltip = S("Hold jump to rise; press it twice to hover, sneak to go down")
			.. (best and "" or "\n" .. S("Only a better jetpack can replace this one, which is lost")),
		help = S("The jetpack and the chestplate share one charge."),
	})
	jetpacks.register_as(CI .. joined, id, power)
	core.register_craft({ type = "shapeless", output = item_power.empty_stack(CI .. joined),
		recipe = { "group:classic_takes_" .. id, CI .. id } })
end

---------------------------------------------------------------- Nano Saber

local saber, OFF, ON = balance.nano_saber, CI .. "nano_saber", CI .. "nano_saber_active"
local PAY_EVERY = 10 -- seconds between writes, as each one makes the hand bob
local HELD = 0.35 -- seconds; a button held down repeats itself faster than this

local sabers = {} -- by player name: { index, unpaid, waited }
local last_use = {}

-- Takes what the saber has used; it goes off with its last EU.
local function pay(player, stack, state)
	if state.unpaid > 0 and not item_power.use(player, stack, math.ceil(state.unpaid)) then
		item_power.set(stack, 0)
		stack:set_name(OFF)
	end
	state.unpaid, state.waited = 0, 0
end

local function play(player, file)
	core.sound_play(file, { object = player, gain = 0.4, pitch = 1.8, max_hear_distance = 10 }, true)
end

local function toggle(stack, player)
	if not player or not player:is_player() then return stack end
	if compat.has_shield_ready(player) and not player:get_player_control().sneak then return stack end
	local name, now = player:get_player_name(), core.get_us_time() / 1e6
	local held = now - (last_use[name] or -1) < HELD
	last_use[name] = now
	if held then return stack end
	if stack:get_name() == ON then
		if sabers[name] then pay(player, stack, sabers[name]) end
		sabers[name] = nil
		stack:set_name(OFF)
		play(player, compat.sound_files.power_off)
	elseif item_power.can_use(player, stack, saber.use) then
		stack:set_name(ON)
		play(player, compat.sound_files.power_on)
	end
	return stack
end

-- Pays for the saber that this player just put away, if it is still there.
local function put_away(player, name)
	local state, inv = sabers[name], player:get_inventory()
	local stack = inv:get_stack("main", state.index)
	if stack:get_name() == ON then
		pay(player, stack, state)
		inv:set_stack("main", state.index, stack)
	end
	sabers[name] = nil
end

-- One step for a player; also what the globalstep calls.
function classic_industry.drain_saber(player, dtime)
	local name, index = player:get_player_name(), player:get_wield_index()
	if sabers[name] and sabers[name].index ~= index then put_away(player, name) end
	local stack = player:get_wielded_item()
	if stack:get_name() ~= ON then
		sabers[name] = nil
		return
	end
	local state = sabers[name] or { index = index, unpaid = 0, waited = 0 }
	sabers[name] = state
	state.unpaid, state.waited = state.unpaid + saber.use * dtime, state.waited + dtime
	if state.waited < PAY_EVERY and item_power.can_use(player, stack, math.ceil(state.unpaid)) then return end
	pay(player, stack, state)
	if stack:get_name() == OFF then play(player, compat.sound_files.power_off) end
	player:set_wielded_item(stack)
end

core.register_globalstep(function(dtime)
	for _, player in ipairs(core.get_connected_players()) do classic_industry.drain_saber(player, dtime) end
end)
core.register_on_leaveplayer(function(player)
	local name = player:get_player_name()
	if sabers[name] then put_away(player, name) end
	last_use[name] = nil
end)

for name, look in pairs({
	[OFF] = { damage = saber.damage_off, image = "classic_industry_nano_saber.png" },
	[ON] = { damage = saber.damage, image = "classic_industry_nano_saber_active.png", glow = 12 },
}) do
	local def = compat.digging_fields({ sword = 1 }, balance.electric_tools.chainsaw.speed)
	def.description = S("Nano Saber")
	def._tt_help = S("Use: turn it on and off") .. "\n" .. S("Uses @1 EU a second while it is on", saber.use) .. "\n"
		.. item_power.tooltip(saber)
	def._doc_items_longdesc = S("A blade of light, almost twice as strong as a netherite sword while it is on. Off, it "
		.. "is little more than a stick.")
	def._doc_items_usagehelp = S("Use it to turn it on and off; with a shield in the other hand, sneak and use. It only "
		.. "needs energy while it is on and in your hand.")
	def.inventory_image, def.wield_image, def.light_source = look.image, look.image, look.glow
	def.groups = { tool = 1, weapon = 1, disable_repair = 1, not_in_creative_inventory = name == ON and 1 or nil }
	def.tool_capabilities = { full_punch_interval = saber.interval, damage_groups = { fleshy = look.damage } }
	def._on_repair = function(stack) item_power.set(stack, 0) end
	def.after_use = function(stack) return stack end -- digging is free
	def.on_secondary_use = toggle
	def.on_place = function(stack, player, pointed)
		return player and compat.call_on_rightclick(stack, player, pointed) or toggle(stack, player)
	end
	core.register_tool(name, def)
	item_power.register(name, saber)
end

------------------------------------------------------------------- recipes

local plate, crystal = CI .. "carbon_plate", CI .. "energy_crystal"
for id, recipe in pairs({
	nano_helmet = { { plate, crystal, plate }, { plate, CI .. "reinforced_glass", plate } },
	nano_chestplate = { { plate, "", plate }, { plate, crystal, plate }, { plate, plate, plate } },
	nano_leggings = { { plate, crystal, plate }, { plate, "", plate }, { plate, "", plate } },
	nano_boots = { { plate, "", plate }, { plate, crystal, plate } },
	nano_saber = { { "", names.glowstone_dust, "" }, { "", CI .. "advanced_alloy", "" }, { plate, crystal, plate } },
}) do
	core.register_craft({ output = item_power.empty_stack(CI .. id), recipe = recipe })
end
