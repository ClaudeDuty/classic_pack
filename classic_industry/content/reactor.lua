-- The Nuclear Reactor: a core laid out like a board game, in one block. What the
-- heat does is in logic/reactor.lua; this file is about the block and its window.
local S = core.get_translator("classic_industry")
local F = core.formspec_escape
local logic = dofile(core.get_modpath("classic_industry") .. "/logic/reactor.lua")
local lib, settings = classic_lib, classic_industry.settings
local compat, items, energy, machine = lib.compat, lib.items, classic_industry.energy, classic_industry.machine
local names, rules = compat.names, classic_industry.balance.reactor
local CI = "classic_industry:"
local NAME, ACTIVE = CI .. "reactor", CI .. "reactor_active"
local SLOTS = rules.columns * rules.rows
local EMPTY_CELL = CI .. "empty_cell"

local reactor = {}
classic_industry.reactor = reactor

----------------------------------------------------------------- what is inside

local PIECES = { [CI .. "uranium_cell"] = "U", [names.packed_ice] = "I", [CI .. "coolant_cell"] = "K" }
local function piece_of(stack)
	local name = stack:get_name()
	return PIECES[name] or compat.is_copper_block(name) and "C" or "."
end

local function inventory(pos) return core.get_meta(pos):get_inventory() end

-- The state of the core, up to date with what lies in the slots.
function reactor.load(pos)
	local state = logic.load(core.get_meta(pos):get_string("core"), rules)
	local pieces, left = {}, {}
	for i, stack in ipairs(inventory(pos):get_list("core")) do
		pieces[i] = piece_of(stack)
		if pieces[i] == "U" then left[i] = logic.left_of(stack:get_wear(), rules) end
	end
	logic.sync(state, pieces, left, rules)
	return state
end

function reactor.store(pos, state)
	core.get_meta(pos):set_string("core", logic.save(state))
end

-- Water and copper in the 3x3x3 cube, or nil if part of it is not loaded.
local function look_around(pos)
	local loaded = true
	local around = logic.surroundings(function(x, y, z)
		local node = core.get_node_or_nil(vector.offset(pos, x, y, z))
		if not node then
			loaded = false
		elseif core.get_item_group(node.name, "water") > 0 then
			return "water"
		elseif compat.is_copper_block(node.name) then
			return "copper"
		end
	end)
	return loaded and around or nil
end

-- For the window and for tests: water, coppers, heat, output in EU per tick, cells,
-- and lost, true if the energy of the last second had nowhere to go.
function reactor.info(pos, state)
	state = state or reactor.load(pos)
	local info = look_around(pos) or { water = 0, coppers = 0 }
	info.heat, info.output, info.cells = logic.hottest(state), logic.output(state, rules), logic.cells(state)
	info.lost = core.get_meta(pos):get_int("lost") == 1
	return info
end

------------------------------------------------------------------------ window

local RAMP = {
	{ rules.radiation, "#8a1010" }, { rules.high, "#b04a00" }, { rules.low, "#1f6b1f" }, { 0, compat.label_color },
}
local BARS = {
	{ rules.radiation, "#d8352aff" }, { rules.high, "#f08a24ff" }, { rules.low, "#62c23cff" }, { 0, "#8fa3b5ff" },
}
local function color_at(ramp, heat)
	for _, step in ipairs(ramp) do
		if heat >= step[1] then return step[2] end
	end
end

local GHOSTS = {
	U = "classic_industry_uranium_cell.png", I = compat.textures.packed_ice, K = "classic_industry_coolant_cell.png",
	C = compat.textures.copper_block,
}

local function slots(here, state, x0, y0)
	local parts = { compat.slot_background(x0, y0, rules.columns, rules.rows), "style_type[label;font_size=*0.7]" }
	local function add(...) parts[#parts + 1] = (...) end
	for i = 1, SLOTS do
		local x = x0 + (i - 1) % rules.columns * 1.25
		local y = y0 + math.floor((i - 1) / rules.columns) * 1.25
		local heat = state.heat[i]
		if heat >= 1 then
			local share = math.min(1, heat / rules.melt)
			add(("box[%s,%s;1,1;#ff%02x18%02x]"):format(x, y, math.floor(190 * (1 - share)), math.floor(40 + 150 * share)))
			add(machine.label(x + 0.02, y + 1.12, ("%d"):format(heat)))
		end
		-- A pale picture of what a tube may bring.
		if state.grid[i] == "." and GHOSTS[state.want[i]] then
			add(("image[%s,%s;0.8,0.8;%s]"):format(x + 0.1, y + 0.1, F(GHOSTS[state.want[i]] .. "^[opacity:70")))
		end
	end
	add("style_type[label;font_size=]")
	add(("list[%s;core;%s,%s;%d,%d;]"):format(here, x0, y0, rules.columns, rules.rows))
	return table.concat(parts)
end

-- Bars from 0 up to a bit more than the point where it melts.
local function chart(state, x, y, w, h)
	local top = rules.melt * 1.08
	local function height(heat) return math.min(1, heat / top) * h end
	local function band(from, to, color)
		return ("box[%s,%.3f;%s,%.3f;%s]"):format(x, y + h - height(to), w, height(to) - height(from), color)
	end
	local parts = {
		band(0, top, "#1b1e24ff"), band(rules.low, rules.high, "#2f5a26ff"), band(rules.melt, rules.melt * 1.02, "#ff4a3aff"),
	}
	local step, count = w / rules.chart.points, #state.chart
	for i, heat in ipairs(state.chart) do
		parts[#parts + 1] = ("box[%.3f,%.3f;%.3f,%.3f;%s]"):format(x + w - (count - i + 1) * step, y + h - height(heat),
			step, height(heat), color_at(BARS, heat))
	end
	parts[#parts + 1] = ("tooltip[%s,%s;%s,%s;%s]"):format(x, y, w, h, F(S("Hottest Uranium Cell in the last @1 minutes.",
		rules.chart.points * rules.chart.every / 60) .. "\n" .. S("Green band, @1 to @2: 50% more energy", rules.low,
		rules.high - 1) .. "\n" .. S("Red line, @1: meltdown", lib.thousands(rules.melt))))
	return table.concat(parts)
end

local function status(state, info)
	if state.paused then return S("Stopped by a redstone signal") end
	if info.heat >= rules.radiation then return S("Radiation! Stay away") end
	if info.heat >= rules.high then return S("Far too hot!") end
	if not state.on then
		if state.tripped then return S("The safety lock stopped it") end
		return info.cells == 0 and S("Needs Uranium Cells") or S("Off")
	end
	if info.cells == 0 then return S("Waiting for Uranium Cells") end
	if info.lost then return S("Energy lost: no way out") end
	if logic.in_green(info.heat, rules) then return S("In the green: +50%") end
	return S("Running")
end

local function formspec(pos)
	local here, state = lib.window.nodemeta(pos), reactor.load(pos)
	local info, label = reactor.info(pos, state), machine.label
	local x = 7
	return table.concat({
		lib.window.with_inventory(11.75, 6.75),
		label(0.375, 0.375, S("Nuclear Reactor")),
		slots(here, state, 0.375, 0.75),
		label(0.375, 6.2, S("Water around it: @1 of 26", info.water) .. "    " .. S("Copper: @1", info.coppers)),
		("tooltip[0.375,5.95;6,0.5;%s]"):format(F(S("Counted in the 3x3x3 cube around the reactor.") .. "\n"
			.. S("Water cools the walls. A block of copper at a face of the reactor, with water beside it, "
			.. "makes ice last 25% longer."))),
		"style_type[label;font_size=*2]",
		("label[%s,0.95;%s]"):format(x, F(core.colorize(color_at(RAMP, info.heat), ("%d"):format(info.heat)))),
		label(x + 2, 0.95, ("%g"):format(info.output)),
		"style_type[label;font_size=]",
		label(x, 1.5, S("Heat")),
		label(x + 2, 1.5, S("EU per tick")),
		label(x + 2, 1.95, S("@1 per cell", info.cells > 0 and ("%.3g"):format(info.output / info.cells) or 0)),
		chart(state, x, 2.35, 4.375, 1.9),
		label(x, 4.65, status(state, info)),
		("button[%s,5;2.1,0.8;power;%s]"):format(x, F(state.on and S("Turn off") or S("Turn on"))),
		("button[%s,5;2.15,0.8;lock;%s]"):format(x + 2.225, F(state.lock and S("Lock: on") or S("Lock: off"))),
		("tooltip[lock;%s]"):format(F(S("The safety lock turns the reactor off at @1.", rules.high) .. "\n"
			.. S("Without it, the reactor explodes at @1.", lib.thousands(rules.melt)))),
		-- Shift-click takes pieces out. The list "none" keeps it from filling the
		-- whole core with one stack.
		("listring[%s;core]listring[current_player;main]listring[%s;none]"):format(here, here),
	})
end

local form = lib.window.register("classic_industry:reactor", {
	build = function(pos)
		return core.get_item_group(core.get_node(pos).name, "classic_reactor") > 0 and formspec(pos) or nil
	end,
	on_fields = function(pos, fields, player)
		if not (fields.power or fields.lock) or not lib.window.may_change(pos, player) then return end
		local state = reactor.load(pos)
		if fields.power then
			state.on, state.tripped = not state.on and logic.cells(state) > 0, false
		else
			state.lock = not state.lock
		end
		reactor.store(pos, state)
		machine.wake(pos)
		return true
	end,
})

local function changed(pos)
	reactor.store(pos, reactor.load(pos))
	compat.container_changed(pos)
	machine.wake(pos)
	form.refresh(pos)
end

----------------------------------------------------------------------- running

local function show_glow(pos, state)
	local node = core.get_node(pos)
	local wanted = logic.output(state, rules) > 0 and ACTIVE or NAME
	if node.name ~= wanted then core.swap_node(pos, { name = wanted }) end
end

local rest = {} -- hash of a position -> EU too few for one more packet
-- Sends what was made in a second. What finds no way out is lost.
local function send(pos, output)
	if output <= 0 then return end
	local hash, packet = core.hash_node_position(pos), math.min(rules.max_packet, math.floor(output))
	local eu = output * energy.math.ticks(1) + (rest[hash] or 0)
	local count = math.floor(eu / packet)
	local sent = energy.send(pos, packet, count)
	rest[hash] = eu - count * packet
	core.get_meta(pos):set_int("lost", sent < count * packet and 1 or 0)
end

local function radiate(pos)
	local reach = rules.radiation_reach + 0.5
	for _, player in ipairs(core.get_connected_players()) do
		local way = vector.subtract(player:get_pos(), pos)
		-- The head is close enough, too.
		if math.abs(way.x) <= reach and math.abs(way.z) <= reach and way.y <= reach and way.y >= -reach - 1.5 then
			classic_industry.irradiate(player, rules.radiation_damage)
		end
	end
end

local function boil(pos)
	if not compat.explosions_break_blocks() then return end
	local reach, gone = vector.new(rules.boils, rules.boils, rules.boils), {}
	for _, p in ipairs(core.find_nodes_in_area(pos - reach, pos + reach, compat.groups.water)) do
		if not core.is_protected(p, "") then gone[#gone + 1] = p end
	end
	core.bulk_set_node(gone, { name = "air" })
end

local function melt_down(pos, state)
	core.log("action", "[classic_industry] the reactor at " .. core.pos_to_string(pos) .. " melted down")
	inventory(pos):set_list("core", {})
	if not settings.reactor_meltdown then
		reactor.store(pos, logic.new(rules))
		core.swap_node(pos, { name = NAME })
		form.refresh(pos)
		return
	end
	form.close_at(pos)
	core.remove_node(pos)
	boil(pos)
	local blast = rules.explosion
	compat.explode(pos, math.min(blast.most, blast.base + blast.per_cell * logic.cells(state)))
end

-- Puts what the core used up into the slots.
local function update_slots(pos, state, events)
	local inv = inventory(pos)
	for _, event in ipairs(events) do
		if event.kind == "used_up" then
			inv:set_stack("core", event.slot, event.piece == "K" and EMPTY_CELL or "")
		end
	end
	for i, piece in ipairs(state.grid) do
		if piece == "U" then
			local stack, wear = inv:get_stack("core", i), logic.wear(state.left[i], rules)
			if stack:get_wear() ~= wear then
				stack:set_wear(wear)
				inv:set_stack("core", i, stack)
			end
		end
	end
end

local function warm(state)
	for _, heat in ipairs(state.heat) do
		if heat >= 1 then return true end
	end
	return false
end

-- One second, however long it was away: a reactor must not melt while loading.
local function on_timer(pos)
	local around = look_around(pos)
	if not around then return true end
	local state = reactor.load(pos)
	state.paused = compat.is_powered(pos)
	if state.on and logic.cells(state) == 0 and not table.concat(state.want):find("U") then state.on = false end

	send(pos, logic.output(state, rules))
	-- Too strong a packet may have blown up a neighbour, and this block with it.
	if core.get_item_group(core.get_node(pos).name, "classic_reactor") == 0 then return false end

	local events = logic.step(state, around, rules)
	for _, event in ipairs(events) do
		if event.kind == "melted" then
			melt_down(pos, state)
			return false
		end
	end
	update_slots(pos, state, events)
	reactor.store(pos, state)
	show_glow(pos, state)
	classic_industry.hum.note(pos, "reactor", core.get_node(pos).name == ACTIVE)

	local heat = logic.hottest(state)
	if heat >= rules.high then
		core.sound_play(compat.sound_files.alarm, { pos = pos, gain = 1, max_hear_distance = 32 }, true)
	end
	if heat >= rules.radiation then radiate(pos) end
	form.refresh(pos)
	return state.on or warm(state)
end

----------------------------------------------------------------- tubes, hoppers

local container = {}

-- Slots that wait for this kind of piece.
local function waiting(pos, stack)
	local piece, state, inv, list = piece_of(stack), reactor.load(pos), inventory(pos), {}
	if piece == "." then return list, inv end
	for i, want in ipairs(state.want) do
		if want == piece and inv:get_stack("core", i):is_empty() then list[#list + 1] = i end
	end
	return list, inv
end

function container.room(pos, _, stack)
	return math.min(stack:get_count(), #waiting(pos, stack))
end

function container.insert(pos, _, stack)
	local list, inv = waiting(pos, stack)
	if #list == 0 then return stack end
	for _, i in ipairs(list) do
		if stack:is_empty() then break end
		inv:set_stack("core", i, stack:take_item(1))
	end
	changed(pos)
	return stack
end

container.extract = items.from_inventory({
	targets = function() return {} end,
	sources = function(pos)
		return { { inv = inventory(pos), list = "core",
			filter = function(stack) return stack:get_name() == EMPTY_CELL end } }
	end,
	changed = changed,
}).extract

--------------------------------------------------------------------- the block

local def = {
	description = S("Nuclear Reactor"),
	_tt_help = S("Makes up to 512 EU packets. May explode"),
	_doc_items_longdesc = S("Uranium Cells side by side make each other stronger, and far hotter. Lay out the core so "
		.. "that its hottest cell stays between @1 and @2: there it gives 50% more energy. At @3 it melts down.",
		rules.low, rules.high - 1, lib.thousands(rules.melt)),
	_doc_items_usagehelp = S("Copper blocks carry heat to the walls, and water around the reactor cools them. Packed Ice "
		.. "and Coolant Cells take heat away until they are used up. Tubes and hoppers replace pieces that ran out. "
		.. "A redstone signal stops the reactor."),
	is_ground_content = false,
	sounds = compat.sounds.metal(),
	drop = CI .. "advanced_machine_block",
	_mcl_hardness = 5,
	_mcl_blast_resistance = 5,
	_mcl_redstone = compat.redstone_input(function(pos) machine.wake(pos) end),

	on_construct = function(pos)
		local meta = core.get_meta(pos)
		meta:mark_as_private({ "core", "lost" })
		meta:get_inventory():set_size("core", SLOTS)
		meta:get_inventory():set_size("none", 1)
	end,
	after_place_node = function(pos, _, stack)
		core.get_meta(pos):set_string("core", stack:get_meta():get_string("core"))
		machine.wake(pos)
	end,
	after_dig_node = compat.drop_contents({ "core" }),
	on_destruct = function(pos) rest[core.hash_node_position(pos)] = nil end,
	on_timer = on_timer,

	on_rightclick = function(pos, _, player, stack)
		if player and player:is_player() then form.show(pos, player) end
		return stack
	end,
	allow_metadata_inventory_put = function(pos, list, i, stack, player)
		return list == "core" and piece_of(stack) ~= "." and inventory(pos):get_stack(list, i):is_empty()
			and lib.window.may_change(pos, player) and 1 or 0
	end,
	allow_metadata_inventory_take = function(pos, _, _, stack, player)
		return lib.window.may_change(pos, player) and stack:get_count() or 0
	end,
	allow_metadata_inventory_move = function(pos, _, _, list, i, count, player)
		return list == "core" and inventory(pos):get_stack(list, i):is_empty()
			and lib.window.may_change(pos, player) and count or 0
	end,
	on_metadata_inventory_put = changed,
	on_metadata_inventory_take = changed,
	on_metadata_inventory_move = changed,

	_on_hopper_in = items.on_hopper_in,
	_on_hopper_out = items.on_hopper_out,

	-- The heat goes along, or taking it out would be the best cooler of all.
	_classic_on_wrench_take = function(pos)
		local stack, state = ItemStack(NAME), reactor.load(pos)
		if not warm(state) then return stack end
		local hottest = 0
		for i, heat in ipairs(state.heat) do
			hottest = math.max(hottest, heat)
			logic.put(state, i, ".", rules)
		end
		state.on, state.tripped = false, false
		local meta = stack:get_meta()
		meta:set_string("core", logic.save(state))
		meta:set_string("description", S("Nuclear Reactor") .. "\n"
			.. core.colorize("#ffb070", S("Still hot: @1", math.floor(hottest))))
		return stack
	end,
}

local groups = { pickaxey = 1, deco_block = 1, classic_eu = 1, classic_wrench = 1, classic_reactor = 1, container = 1,
	unmovable_by_piston = 1 }
for name, look in pairs({ [NAME] = "", [ACTIVE] = "_active" }) do
	local node = table.copy(def)
	local top, side = "classic_industry_advanced_machine_top.png", "classic_industry_reactor_front" .. look .. ".png"
	node.tiles = { top, "classic_industry_advanced_machine_side.png", side }
	node.groups = table.copy(groups)
	if name == ACTIVE then
		node.groups.not_in_creative_inventory = 1
		node.light_source = 10
		node._doc_items_create_entry = false
	end
	core.register_node(name, node)
	energy.register_device(name, { capacity = 0, max_input = 0 })
	items.register_container(name, container)
end

local alloy, circuit = CI .. "advanced_alloy", CI .. "advanced_circuit"
core.register_craft({
	output = NAME,
	recipe = {
		{ alloy, circuit, alloy },
		{ names.copper_block, CI .. "advanced_machine_block", names.copper_block },
		{ alloy, CI .. "generator", alloy },
	},
})
