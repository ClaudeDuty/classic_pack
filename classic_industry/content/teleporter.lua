-- Teleporter: takes a player to another one that it is linked to, chosen by its name.
--
-- The list of all Teleporters is kept in mod storage, because most of them are in
-- parts of the map that are not loaded.
local S = core.get_translator("classic_industry")
local logic = dofile(core.get_modpath("classic_industry") .. "/logic/teleporter.lua")
local lib, machine, energy = classic_lib, classic_industry.machine, classic_industry.energy
local compat, window, values, F = lib.compat, lib.window, classic_industry.balance.teleporter, core.formspec_escape
local storage = core.get_mod_storage()
local CI = "classic_industry:"
local NAME, LINKER = CI .. "teleporter", CI .. "teleport_linker"
local UP = vector.new(0, 1, 0)

local teleporters = {}
classic_industry.teleporters = teleporters

-------------------------------------------------------------------- the list

-- position as text -> { pos =, name =, links = { [position as text] = true } }; a link
-- is always in both of them.
local records = core.deserialize(storage:get_string("teleporters"), true) or {}
for _, rec in pairs(records) do rec.links = rec.links or {} end
local changed = lib.saver(function() storage:set_string("teleporters", core.serialize(records)) end)

local function is_teleporter(name) return name == NAME or name == NAME .. "_active" end

local function record_at(pos)
	local id = core.pos_to_string(pos)
	if not records[id] then
		local names = {}
		for _, rec in pairs(records) do names[#names + 1] = rec.name end
		records[id] = {
			pos = vector.copy(pos), name = "Teleporter " .. logic.free_number(names, "Teleporter %d"), links = {},
		}
		changed("all")
	end
	return records[id], id
end

local function forget(pos)
	local gone = core.pos_to_string(pos)
	for id in pairs(records[gone] and records[gone].links or {}) do records[id].links[gone] = nil end
	records[gone] = nil
	changed("all")
end

-- Links two Teleporters, or parts them if `parted`. Returns false if nothing changed.
function teleporters.link(a, b, parted)
	local first, first_id = record_at(a)
	local second, second_id = record_at(b)
	local value = not parted or nil
	if first == second or first.links[second_id] == value then return false end
	first.links[second_id], second.links[first_id] = value, value
	changed("all")
	machine.refresh(a)
	machine.refresh(b)
	return true
end

-- Everywhere one can go from here, the nearest first.
function teleporters.destinations(pos)
	local list = {}
	for id in pairs(record_at(pos).links) do
		local rec = records[id]
		local distance = vector.distance(pos, rec.pos)
		list[#list + 1] = {
			id = id, pos = rec.pos, name = rec.name, distance = distance, cost = logic.cost(distance, values),
		}
	end
	table.sort(list, function(a, b)
		if a.distance ~= b.distance then return a.distance < b.distance end
		return a.id < b.id
	end)
	return list
end

-- Returns whether the name could be used.
function teleporters.rename(pos, name)
	name = logic.clean_name(name)
	if not name then return false end
	record_at(pos).name = name
	core.get_meta(pos):set_string("infotext", name)
	changed("all")
	return true
end

------------------------------------------------------------------ travelling

-- What each player sees: shown = ids in the list, chosen = one of them, said = why
-- the last try failed, away = on the way.
local viewers = {}
core.register_on_leaveplayer(function(player) viewers[player:get_player_name()] = nil end)

local function view(name)
	viewers[name] = viewers[name] or { shown = {} }
	return viewers[name]
end

local function stands_on(player, pos)
	local at = player:get_pos()
	if not at or player:get_attach() then return false end
	return math.abs(at.x - pos.x) <= 0.8 and math.abs(at.z - pos.z) <= 0.8
		and at.y - pos.y >= 0.4 and at.y - pos.y <= 1.1
end

-- Room for a player, and nothing that hurts.
local function is_free(pos)
	local def = core.registered_nodes[core.get_node(pos).name]
	return def ~= nil and not def.walkable and (def.damage_per_second or 0) <= 0
end

local function flash(pos)
	core.sound_play(compat.sound_files.teleport, { pos = pos, gain = 0.7, max_hear_distance = 16 }, true)
	core.add_particlespawner({
		amount = 40, time = 0.3, texture = "classic_industry_teleporter_spark.png", glow = 14,
		minpos = vector.offset(pos, -0.4, 0.5, -0.4), maxpos = vector.offset(pos, 0.4, 2, 0.4),
		minvel = vector.new(0, 0.5, 0), maxvel = vector.new(0, 2, 0),
		minexptime = 0.4, maxexptime = 1, minsize = 1, maxsize = 2,
	})
end

-- Whether the player may leave now; if not, also why.
local function may_leave(pos, player, to)
	if not is_teleporter(core.get_node(pos).name) then return false end
	if not stands_on(player, pos) then return false, S("Stand on the Teleporter") end
	if energy.get(pos) < to.cost then return false, S("Needs @1 EU", lib.thousands(to.cost)) end
	return true
end

local function start(pos, player)
	local viewer = player:get_player_name()
	local state, to = view(viewer), nil
	if state.away then return end
	for _, one in ipairs(teleporters.destinations(pos)) do
		if one.id == state.chosen then to = one end
	end
	if not to then
		state.said = S("Choose a destination")
		return
	end
	local ok
	ok, state.said = may_leave(pos, player, to)
	if not ok then return end

	state.away = true
	core.emerge_area(to.pos, to.pos + UP * 2, function(_, _, left)
		if left > 0 then return end
		state.away = nil
		if not player:get_pos() then return end -- gone in the meantime
		ok, state.said = may_leave(pos, player, to)
		if ok and not is_teleporter(core.get_node(to.pos).name) then
			-- One that cannot be read may still be there.
			if core.get_node(to.pos).name ~= "ignore" then forget(to.pos) end
			ok, state.said = false, S("It is no longer there")
		elseif ok and not (is_free(to.pos + UP) and is_free(to.pos + UP * 2)) then
			ok, state.said = false, S("The way out is blocked")
		end
		if not ok then return machine.refresh(pos) end

		energy.set(pos, energy.get(pos) - to.cost)
		machine.wake(pos)
		window.forget(player)
		core.close_formspec(viewer, machine.FORM)
		flash(pos)
		player:set_pos(to.pos + UP * 0.5)
		flash(to.pos)
	end)
end

--------------------------------------------------------------------- windows

-- A window of its own, which is not drawn again while somebody writes in it.
local name_form = window.register(NAME .. "_name", {
	build = function(pos)
		return window.size(7, 3.1) .. window.label(0.375, 0.45, S("Name of this Teleporter"))
			.. "field[0.375,0.85;6.25,0.8;name;;" .. F(record_at(pos).name) .. "]field_close_on_enter[name;false]"
			.. "button[0.375,1.95;3,0.8;save;" .. F(S("Save")) .. "]"
			.. "button[3.625,1.95;3,0.8;back;" .. F(S("Back")) .. "]"
	end,
	on_fields = function(pos, fields, player)
		if not is_teleporter(core.get_node(pos).name) then return end
		if (fields.save or fields.key_enter) and window.may_change(pos, player) then
			teleporters.rename(pos, fields.name)
		end
		if fields.save or fields.back or fields.key_enter then machine.show(pos, player) end
	end,
})

local function list_window(pos, viewer)
	local state = view(viewer)
	local eu = energy.get(pos)
	local rows = {}
	state.shown = {}
	for i, one in ipairs(teleporters.destinations(pos)) do
		state.shown[i] = one.id
		rows[i] = table.concat({
			one.cost <= eu and "#ffffff" or "#9a9a9a", F(one.name),
			F(S("@1 blocks", lib.thousands(math.floor(one.distance + 0.5)))), F(S("@1 EU", lib.thousands(one.cost))),
		}, ",")
	end
	local chosen = state.chosen and table.indexof(state.shown, state.chosen) or -1
	if chosen < 1 then state.chosen = nil end
	local says = state.said or #rows == 0 and S("Not linked yet: use a Teleport Linker on it")
		or not state.chosen and S("Choose a destination")
	return machine.small_energy_gauge(0.375, 0.75, eu, values.capacity)
		.. machine.slot(pos, "battery", 1.625, 3.25, S("Battery to empty"), "energy")
		.. "tablecolumns[color;text,width=14;text,align=right,width=8;text,align=right,width=8]"
		.. "tableoptions[background=#1e1f24;highlight=#3a5f8a;border=false]"
		.. ("table[2.875,0.75;8.5,2.2;list;%s;%s]"):format(table.concat(rows, ","), chosen > 0 and chosen or "")
		.. machine.label(2.875, 3.25, says or "")
		.. "button[2.875,3.5;2.7,0.75;rename;" .. F(S("Rename")) .. "]"
		.. "button[5.775,3.5;2.7,0.75;unlink;" .. F(S("Unlink")) .. "]"
		.. "button[8.675,3.5;2.7,0.75;travel;" .. F(S("Travel")) .. "]"
end

local function on_fields(pos, fields, player)
	local viewer = player:get_player_name()
	local state = view(viewer)
	if fields.quit then
		state.said = nil
		return false
	end
	if fields.rename then
		if window.may_change(pos, player) then name_form.show(pos, player) end
		return false
	end
	local event = fields.list and core.explode_table_event(fields.list)
	if event and (event.type == "CHG" or event.type == "DCL") then
		state.chosen, state.said = state.shown[event.row], nil
	end
	if fields.unlink then
		local other = records[state.chosen or ""]
		if not other then
			state.said = S("Choose a destination")
		elseif window.may_change(pos, player) then
			teleporters.link(pos, other.pos, true)
			state.said = nil
		end
	end
	if fields.travel or event and event.type == "DCL" then start(pos, player) end
	return true
end

------------------------------------------------------------------ the Linker

-- Remembers the first Teleporter in its metadata, and links it to the second.
local function remember(stack, pos)
	local meta = stack:get_meta()
	meta:set_string("teleporter", pos and core.pos_to_string(pos) or "")
	meta:set_string("description", pos and S("Teleport Linker") .. "\n"
		.. core.colorize("#7ff0ee", S("Use it on another one to link it to @1", record_at(pos).name)) or "")
	return stack
end

local function use_linker(pos, stack, player)
	if stack:get_name() ~= LINKER then return false end
	if not window.may_change(pos, player) then return true, stack end
	local first = records[stack:get_meta():get_string("teleporter")]
	local name = record_at(pos).name
	local text, sound = nil, compat.sound_files.beep
	if not first then
		text = S("@1 remembered. Now use it on another Teleporter.", name)
		remember(stack, pos)
	elseif vector.equals(first.pos, pos) then
		text = S("@1 forgotten", name)
		remember(stack, nil)
	elseif window.may_change(first.pos, player) then
		if teleporters.link(first.pos, pos) then
			text, sound = S("@1 and @2 are linked", first.name, name), compat.sound_files.power_on
		else
			text = S("@1 and @2 were linked already", first.name, name)
		end
		remember(stack, nil)
	end
	if text then
		compat.notice(player, text)
		core.sound_play(sound, { pos = pos, gain = 0.5, max_hear_distance = 10 }, true)
	end
	return true, stack
end

core.register_craftitem(LINKER, {
	description = S("Teleport Linker"),
	_tt_help = S("Links two Teleporters"),
	_doc_items_longdesc = S("Teleporters only lead to those they are linked to. This links two of them, there and back. "
		.. "One Teleporter can have many links."),
	_doc_items_usagehelp = S("Use it on one Teleporter and then on another. Using it twice on the same one makes it "
		.. "forget. To undo a link, choose it in the window of a Teleporter and press Unlink."),
	inventory_image = "classic_industry_teleport_linker.png",
	stack_max = 1,
	groups = { craftitem = 1 },
})
core.register_craft({ output = LINKER, recipe = {
	{ compat.names.ender_pearl }, { CI .. "electronic_circuit" }, { CI .. "insulated_copper_cable" },
} })

------------------------------------------------------------------- the block

local side, bottom = "classic_industry_teleporter_side", "classic_industry_advanced_machine_side.png"
machine.register(NAME, {
	description = S("Teleporter"),
	title = function(pos) return record_at(pos).name end,
	tooltip = S("Takes you to another Teleporter"),
	longdesc = S("Link it to another with a Teleport Linker. Then stand on it, open its window, choose where to go and "
		.. "travel. A journey takes @1 EU and @2 more for each "
		.. "block, but never more than @3, out of the Teleporter you leave. Everybody can use every Teleporter.",
		lib.thousands(values.start), values.per_block, lib.thousands(values.most)),
	tiles = { "classic_industry_teleporter_top.png", bottom, side .. ".png" },
	active_tiles = {
		{ name = "classic_industry_teleporter_top_active.png",
			animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 1.6 } },
		bottom, side .. "_active.png",
	},
	active_light = 9,
	groups = { pickaxey = 1, deco_block = 1 },
	sounds = compat.sounds.metal(),
	hardness = 5,
	drop = CI .. "advanced_machine_block",
	capacity = values.capacity,
	max_input = values.max_input,
	placed = function(pos)
		core.get_meta(pos):set_string("infotext", record_at(pos).name)
	end,
	use = use_linker,
	fields = { on_destruct = forget },
	slots = { battery = machine.discharge_slot(values.tier) },
	slot_order = { "battery" },
	window = list_window,
	on_fields = on_fields,

	tick = function(pos, node, meta, ticks)
		local eu = meta:get_int("eu")
		local given = machine.discharge_item(meta, "battery", math.max(0, values.capacity - eu), math.huge, ticks,
			values.tier)
		meta:set_int("eu", eu + given)
		machine.set_active(pos, node, eu + given > values.start)
		return given > 0
	end,
})

local circuit, cable = CI .. "advanced_circuit", CI .. "glass_fibre_cable"
core.register_craft({ output = NAME, recipe = {
	{ circuit, compat.names.ender_pearl, circuit },
	{ cable, CI .. "advanced_machine_block", cable },
	{ circuit, compat.names.diamond, circuit },
} })
