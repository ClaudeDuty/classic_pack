-- What all blocks with EU and a window share: buffer, slots, hoppers, window,
-- timer, Wrench, protection.
--[[ machine.register(name, {
  description, longdesc, tiles, groups, sounds, drop, hardness
  active_tiles, active_light   optional; adds the node <name>_active
  capacity, max_input, accepts see energy.register_device
  capacity_at, max_input_at    optional; function(pos), when the numbers change
  use(pos, stack, player)      optional; a click with an item in hand: true and the
                               new stack if that did something, else the window opens
  placed(pos, player)          optional; called when someone has placed the block
  fields                       optional; more fields for the node
  private                      optional; more meta fields only the server needs
  slots = { list = {           inventories of one slot each
      accepts(stack)           what may go in, by hand or hopper
      from = "top" | "side"    hoppers put things in through this face
      done(stack)              optional; a hopper below may take it away
      limit(stack)             optional; most of these items in the slot
  } }
  slot_order                   names of the slots, for shift-click
  window(pos, viewer)          formspec elements above the player's inventory
  title(pos)                   optional; heading of the window, instead of the description
  on_fields(pos, fields, player)  optional; for buttons: true to draw the window again
  tick(pos, node, meta, ticks) -> true while there is something left to do
})
The block sleeps when tick returns nothing, and wakes up when its contents
change or energy arrives. ]]
local S = core.get_translator("classic_industry")
local F = core.formspec_escape
local lib, energy = classic_lib, classic_industry.energy
local compat, items = lib.compat, lib.items

local machine = {}
classic_industry.machine = machine


local machines = {} -- node name -> def

--------------------------------------------------------------------- window

machine.label = lib.window.label

-- `picture` is what an empty slot shows faintly: by default the one named like
-- the list, or none if it is false.
function machine.slot(pos, list, x, y, tooltip, picture)
	local empty = core.get_meta(pos):get_inventory():is_empty(list)
	return compat.slot_background(x, y, 1, 1)
		.. (empty and picture ~= false
			and ("image[%s,%s;1,1;classic_industry_gui_slot_%s.png]"):format(x, y, picture or list) or "")
		.. ("list[context;%s;%s,%s;1,1;]"):format(list, x, y)
		.. ("tooltip[%s,%s;1,1;%s]"):format(x, y, F(tooltip))
end

-- A picture filled from the bottom up; share goes from 0 to 1.
function machine.gauge(x, y, w, h, picture, share)
	return ("image[%s,%s;%s,%s;%s_bg.png^[lowpart:%d:%s_fg.png]"):format(
		x, y, w, h, picture, math.floor(math.min(1, share) * 100 + 0.5), picture)
end

local thousands = classic_lib.thousands

function machine.energy_gauge(x, y, eu, capacity)
	return machine.gauge(x, y, 1, 3, "classic_industry_gui_energy", eu / capacity)
		.. machine.label(x + 1.35, y + 1.2, S("Energy"))
		.. machine.label(x + 1.35, y + 1.7, S("@1 / @2 EU", thousands(math.min(eu, capacity)), thousands(capacity)))
end

-- The same, standing alone, with the numbers in the tooltip.
function machine.small_energy_gauge(x, y, eu, capacity)
	return machine.gauge(x, y, 1, 3.5, "classic_industry_gui_energy", eu / capacity)
		.. ("tooltip[%s,%s;1,3.5;%s]"):format(x, y, F(S("@1 / @2 EU", thousands(math.min(eu, capacity)),
			thousands(capacity))))
end

function machine.arrow(x, y, share)
	return ("image[%s,%s;1.5,1;%s_bg.png^[lowpart:%d:%s_fg.png^[transformR270]"):format(
		x, y, compat.textures.arrow, math.floor(math.min(1, share) * 100 + 0.5), compat.textures.arrow)
end

local function formspec(pos, def, viewer)
	local here = lib.window.nodemeta(pos)
	local parts = {
		lib.window.with_inventory(11.75, 4.7),
		-- The window is ours, but the slots belong to the block.
		(def.window(pos, viewer):gsub("list%[context;", "list[" .. here .. ";")),
		machine.label(0.375, 0.375, def.title and def.title(pos) or def.description),
	}
	for _, list in ipairs(def.slot_order) do
		parts[#parts + 1] = ("listring[%s;%s]listring[current_player;main]"):format(here, list)
	end
	return table.concat(parts)
end

machine.FORM = "classic_industry:machine"
local form = lib.window.register(machine.FORM, {
	build = function(pos, viewer)
		local def = machines[core.get_node(pos).name]
		return def and formspec(pos, def, viewer)
	end,
	on_fields = function(pos, fields, player)
		local def = machines[core.get_node(pos).name]
		return def and def.on_fields and def.on_fields(pos, fields, player)
	end,
})
local refresh = form.refresh
machine.show, machine.refresh = form.show, refresh

---------------------------------------------------------------------- timer

function machine.wake(pos)
	local timer = core.get_node_timer(pos)
	if not timer:is_started() then timer:start(1) end
end
local wake = machine.wake

local function changed(pos)
	compat.container_changed(pos)
	wake(pos)
	refresh(pos)
end

local function on_timer(pos, elapsed)
	local node = core.get_node(pos)
	local def = machines[node.name]
	local more = def.tick(pos, node, core.get_meta(pos), energy.math.ticks(elapsed))
	classic_industry.hum.note(pos, def.name:match(":(.+)$"), core.get_node(pos).name == def.name .. "_active")
	refresh(pos)
	return more == true
end

-- Shows the working or the resting look, keeping direction and contents.
function machine.set_active(pos, node, active)
	local base = machines[node.name].name
	local name = active and base .. "_active" or base
	if node.name ~= name then core.swap_node(pos, { name = name, param2 = node.param2 }) end
end

------------------------------------------------------------------- the block

-- The face that looks at whoever placed the block.
function machine.front(node)
	return vector.multiply(core.facedir_to_dir(node.param2), -1)
end

local function hopper_container(def)
	return items.from_inventory({
		targets = function(pos, side, stack)
			local kind = lib.sides.kind(side)
			local list = {}
			for _, name in ipairs(def.slot_order) do
				local slot = def.slots[name]
				if slot.from == kind and slot.accepts(stack) and not (slot.done and slot.done(stack)) then
					list[#list + 1] = { inv = core.get_meta(pos):get_inventory(), list = name }
				end
			end
			return list
		end,
		sources = function(pos, side)
			local list = {}
			if lib.sides.kind(side) == "bottom" then
				for _, name in ipairs(def.slot_order) do
					if def.slots[name].done then
						list[#list + 1] = {
							inv = core.get_meta(pos):get_inventory(), list = name, filter = def.slots[name].done,
						}
					end
				end
			end
			return list
		end,
		changed = changed,
	})
end

function machine.register(name, def)
	def.name = name
	local lists = def.slot_order
	local groups = table.copy(def.groups)
	groups.classic_eu, groups.classic_wrench, groups.container, groups.unmovable_by_piston = 1, 1, 1, 1

	local tooltip = def.tooltip
	if def.max_input > 0 then
		tooltip = tooltip .. "\n" .. S("Takes packets of up to @1 EU", thousands(def.max_input))
	end

	-- How many of `count` items a player may put into a slot.
	local function allowed(pos, list, stack, count)
		local slot = def.slots[list]
		if not slot or not slot.accepts(stack) then return 0 end
		if not slot.limit then return count end
		local held = core.get_meta(pos):get_inventory():get_stack(list, 1):get_count()
		return math.max(0, math.min(count, slot.limit(stack) - held))
	end

	local function register(node_name, tiles, extra_groups, light)
		machines[node_name] = def
		energy.register_device(node_name, {
			capacity = def.capacity_at or def.capacity, max_input = def.max_input_at or def.max_input,
			accepts = def.accepts, on_receive = wake,
		})
		items.register_container(node_name, hopper_container(def))
		local node_groups = table.copy(groups)
		for group, value in pairs(extra_groups) do node_groups[group] = value end

		local node_def = {
			description = def.description,
			_doc_items_longdesc = def.longdesc,
			_doc_items_create_entry = node_name == name,
			_tt_help = tooltip,
			tiles = tiles,
			paramtype2 = "facedir",
			light_source = light,
			is_ground_content = false,
			groups = node_groups,
			sounds = def.sounds,
			drop = def.drop or name,
			_mcl_hardness = def.hardness,
			_mcl_blast_resistance = def.hardness,

			on_construct = function(pos)
				local meta = core.get_meta(pos)
				-- Changes every second; nobody outside the server needs it.
				meta:mark_as_private({ "eu", "fuel", "fuel_total" })
				meta:mark_as_private(def.private or {})
				for _, list in ipairs(lists) do meta:get_inventory():set_size(list, 1) end
			end,
			after_place_node = function(pos, player, stack)
				if def.placed then def.placed(pos, player) end
				energy.set(pos, math.min(def.capacity, stack:get_meta():get_int("eu")))
				wake(pos)
			end,
			after_dig_node = compat.drop_contents(lists),
			on_timer = on_timer,
			on_rotate = false,

			on_rightclick = function(pos, _, player, stack)
				if not player or not player:is_player() then return stack end
				if def.use then
					local used, left = def.use(pos, stack, player)
					if used then
						changed(pos)
						return left
					end
				end
				form.show(pos, player)
				return stack
			end,
			allow_metadata_inventory_put = function(pos, list, _, stack, player)
				return lib.window.may_change(pos, player) and allowed(pos, list, stack, stack:get_count()) or 0
			end,
			allow_metadata_inventory_take = function(pos, _, _, stack, player)
				return lib.window.may_change(pos, player) and stack:get_count() or 0
			end,
			allow_metadata_inventory_move = function(pos, from, index, to, _, count, player)
				local stack = core.get_meta(pos):get_inventory():get_stack(from, index)
				return lib.window.may_change(pos, player) and allowed(pos, to, stack, count) or 0
			end,
			on_metadata_inventory_put = changed,
			on_metadata_inventory_take = changed,
			on_metadata_inventory_move = changed,

			_on_hopper_in = items.on_hopper_in,
			_on_hopper_out = items.on_hopper_out,

			_classic_on_wrench_take = function(pos)
				-- Upgrades drop, and with them the room they gave.
				local stack, eu = ItemStack(name), math.min(def.capacity, energy.get(pos))
				if eu > 0 then
					local meta = stack:get_meta()
					meta:set_int("eu", eu)
					meta:set_string("description", def.description .. "\n"
						.. core.colorize("#7fd4ff", S("@1 / @2 EU", thousands(eu), thousands(def.capacity))))
				end
				return stack
			end,
		}
		for field, content in pairs(def.fields or {}) do node_def[field] = content end
		core.register_node(node_name, node_def)
	end

	register(name, def.tiles, {}, nil)
	if def.active_tiles then
		register(name .. "_active", def.active_tiles, { not_in_creative_inventory = 1 }, def.active_light)
	end
end

------------------------------------------------------------ slots for charge

local power = classic_industry.item_power
local function chargeable(tier)
	return function(stack)
		local def = power.get_power(stack)
		return def ~= nil and def.tier <= tier
	end
end

function machine.charge_slot(tier)
	return { accepts = chargeable(tier), from = "side", done = power.is_full }
end

function machine.discharge_slot(tier)
	return {
		accepts = function(stack) return power.gives(stack) and chargeable(tier)(stack) end, from = "side",
		done = function(stack) return power.get(stack) == 0 end,
	}
end

-- Moves EU between a block's buffer and the item in one of its slots.
function machine.charge_item(meta, list, eu, most, ticks, tier)
	local inv = meta:get_inventory()
	local stack = inv:get_stack(list, 1)
	local moved = power.charge(stack, math.min(eu, most), ticks, tier)
	if moved > 0 then inv:set_stack(list, 1, stack) end
	return moved
end

function machine.discharge_item(meta, list, room, most, ticks, tier)
	local inv = meta:get_inventory()
	local stack = inv:get_stack(list, 1)
	local moved = power.discharge(stack, math.min(room, most), ticks, tier)
	if moved > 0 then inv:set_stack(list, 1, stack) end
	return moved
end
