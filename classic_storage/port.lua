-- The Storage Port: where hoppers and tubes reach a system. It takes everything
-- that a disk can hold, but gives only what its filter shows, so that no tube
-- empties the system by accident.
local S = core.get_translator("classic_storage")
local lib, system = classic_lib, classic_storage.system
local window, items, names = lib.window, lib.items, lib.compat.names
local NAME = "classic_storage:storage_port"
local SLOTS = 9

items.register_container(NAME, {
	identity = system.identity,
	insert = function(pos, _, stack) return system.insert(pos, stack) end,
	room = function(pos, _, stack) return system.room(pos, stack) end,
	extract = function(pos, _, filter, max)
		local tried = {}
		for _, wanted in ipairs(core.get_meta(pos):get_inventory():get_list("filter")) do
			local name = wanted:get_name()
			if name ~= "" and not tried[name] then
				tried[name] = true
				local stack = ItemStack(name)
				local count = math.min(system.count(pos, name), stack:get_stack_max(), max or math.huge)
				if count > 0 then
					stack:set_count(count)
					local allowed = not filter or filter(stack)
					if type(allowed) == "number" then count = math.min(count, allowed) end
					if allowed and count > 0 then
						stack:set_count(system.take(pos, name, count))
						return stack
					end
				end
			end
		end
		return ItemStack("")
	end,
})

local form = window.register(NAME, {
	build = function(pos)
		return table.concat({
			window.with_inventory(11.75, 3),
			window.label(0.375, 0.375, S("Storage Port")),
			window.slots(window.nodemeta(pos), "filter", 0.375, 0.75, SLOTS, 1),
			window.label(0.375, 2.2, S("Only what is shown here may leave the system. Everything may come in.")),
		})
	end,
})

local def = system.fields({ pickaxey = 1, deco_block = 1, classic_wrench = 1, unmovable_by_piston = 1, container = 1 })
for field, value in pairs(window.ghost_slots()) do def[field] = value end
for field, value in pairs({
	description = S("Storage Port"),
	_tt_help = S("Joins hoppers and tubes to a storage system"),
	_doc_items_longdesc = S("Stores what hoppers and tubes bring on the disks of its system, and hands out "
		.. "the items that its filter shows. With an empty filter nothing leaves."),
	_doc_items_usagehelp = S("Place it against a drive, a terminal or a cable. The filter only copies an item; it stays "
		.. "with you."),
	tiles = { "classic_storage_port.png" },
	sounds = lib.compat.sounds.metal(),
	_mcl_hardness = 3.5,
	_mcl_blast_resistance = 6,
	_on_hopper_in = items.on_hopper_in,
	_on_hopper_out = items.on_hopper_out,

	on_construct = function(pos)
		core.get_meta(pos):get_inventory():set_size("filter", SLOTS)
		classic_storage.disks.touch()
	end,
	on_destruct = function(pos)
		form.close_at(pos)
		classic_storage.disks.touch()
	end,
	on_rightclick = function(pos, _, player, stack)
		if player and player:is_player() then form.show(pos, player) end
		return stack
	end,
	-- The copies in the filter are not real items.
	_classic_on_wrench_take = function(pos)
		core.get_meta(pos):get_inventory():set_list("filter", {})
		return ItemStack(NAME)
	end,
}) do
	def[field] = value
end
core.register_node(NAME, def)

local iron, quartz = names.iron_ingot, names.quartz
core.register_craft({ output = NAME, recipe = { { iron, names.hopper, iron }, { quartz, "", quartz } } })
