-- Disks. The item only has a number; what it holds is in mod storage, so that
-- thousands of items weigh nothing in an inventory.
local S = core.get_translator("classic_storage")
local lib = classic_lib
local logic = dofile(core.get_modpath("classic_storage") .. "/logic/disks.lua")
local names = lib.compat.names
local storage = core.get_mod_storage()
local MOD = "classic_storage:"

local disks = {
	logic = logic,
	capacity = {}, -- item name -> items it holds
	revision = 0, -- grows whenever anything a terminal shows may have changed
	layout = 0, -- grows whenever a disk or a block of a system came, went or moved
}
classic_storage.disks = disks

function disks.touch()
	disks.layout = disks.layout + 1
	disks.revision = disks.revision + 1
end

------------------------------------------------------------------- contents

local open = {} -- number -> disk, as in logic/disks.lua, with its id and item
local after_write = {}

local write = lib.saver(function(id)
	local disk = open[id]
	storage:set_string("disk:" .. id, core.serialize({ item = disk.item, items = disk.items }))
	for _, fn in ipairs(after_write) do fn(id) end
end)

-- fn(id) runs once at the end of each step in which a disk changed.
function disks.register_on_change(fn) after_write[#after_write + 1] = fn end

function disks.changed(disk)
	write(disk.id)
	disks.revision = disks.revision + 1
end

local function add(id, item, items)
	local disk = logic.new(disks.capacity[item], items)
	disk.id, disk.item = id, item
	open[id] = disk
	return disk
end

local function create(item, items)
	local id = storage:get_int("last_disk") + 1
	storage:set_int("last_disk", id)
	disks.changed(add(id, item, items))
	return id
end

-- The disk with this number, or nil if there never was one.
function disks.get(id)
	if open[id] then return open[id] end
	local saved = core.deserialize(storage:get_string("disk:" .. id), true)
	if not saved or not disks.capacity[saved.item] then return nil end
	local items = {}
	for name, count in pairs(saved.items) do
		name = ItemStack(name):get_name() -- the item may have a new name
		items[name] = (items[name] or 0) + count
	end
	return add(id, saved.item, items)
end

---------------------------------------------------------------------- items

function disks.is_disk(stack) return disks.capacity[stack:get_name()] ~= nil end

local function describe(stack, disk)
	local kinds = 0
	for _ in pairs(disk.items) do kinds = kinds + 1 end
	stack:get_meta():set_string("description", ItemStack(disk.item):get_description() .. "\n"
		.. core.colorize("#a8a8a8", S("@1 of @2 items, kinds: @3", lib.thousands(disk.used), lib.thousands(disk.capacity),
			kinds) .. "\n" .. S("Disk number @1", disk.id)))
end

-- Finds the disk that an item stands for. A new disk gets its number now.
-- Also brings the tooltip up to date; the second value says if the item changed.
function disks.of(stack)
	local before = stack:to_string()
	local meta = stack:get_meta()
	local disk = disks.get(meta:get_int("disk"))
	if not disk then
		disk = disks.get(create(stack:get_name()))
		meta:set_int("disk", disk.id)
	end
	describe(stack, disk)
	return disk, stack:to_string() ~= before
end

local function disk_item(id, description, capacity)
	disks.capacity[MOD .. id] = capacity
	core.register_craftitem(MOD .. id, {
		description = description,
		_tt_help = S("Holds @1 items of any kind that stacks", lib.thousands(capacity)),
		_doc_items_longdesc = S("Stores items for a Storage Terminal. Everything stays on the disk when you take it "
			.. "out of its drive. Tools, armor and items with a name or other data of their own do not fit."),
		_doc_items_usagehelp = S("Put it into a Disk Drive. Used disks can be crafted into a bigger one, which then "
			.. "holds everything they had."),
		inventory_image = "classic_storage_" .. id .. ".png",
		stack_max = 1,
		-- Neither fire nor lava destroys it, and it stays where it was dropped.
		groups = { craftitem = 1, fire_immune = 1 },
		_on_entity_step = function(self) self.age = math.min(self.age, 60) end,
	})
end
disk_item("disk_1k", S("1k Disk"), 1024)
disk_item("disk_4k", S("4k Disk"), 4096)
disk_item("disk_16k", S("16k Disk"), 16384)
disk_item("disk_64k", S("64k Disk"), 65536)

------------------------------------------------------------------- crafting

local quartz, red, gold = names.quartz, names.redstone, names.gold_ingot
core.register_craft({
	output = MOD .. "disk_1k",
	recipe = { { quartz, red, quartz }, { red, gold, red }, { quartz, red, quartz } },
})
-- Three disks in the middle, between two rows of what the next one costs.
local function upgrade(from, to, corner, middle)
	from = MOD .. from
	local row = { corner, middle, corner }
	core.register_craft({ output = MOD .. to, recipe = { row, { from, from, from }, row } })
end
upgrade("disk_1k", "disk_4k", names.glowstone_dust, names.diamond)
upgrade("disk_4k", "disk_16k", names.popped_chorus_fruit, names.diamond)
upgrade("disk_16k", "disk_64k", names.diamond, names.shulker_shell)

-- A bigger disk gets what the smaller ones had, and leaves them empty.
core.register_on_craft(function(stack, _, grid)
	if not disks.is_disk(stack) then return end
	local used, seen = {}, {}
	for _, ingredient in ipairs(grid) do
		local id = disks.is_disk(ingredient) and ingredient:get_meta():get_int("disk") or 0
		local disk = id > 0 and not seen[id] and disks.get(id)
		if disk then
			used[#used + 1] = disk
			seen[id] = true
		end
	end
	if #used == 0 then return end
	local disk = disks.get(create(stack:get_name(), logic.sum(used)))
	for _, old in ipairs(used) do
		old.items, old.used = {}, 0
		disks.changed(old)
	end
	stack:get_meta():set_int("disk", disk.id)
	describe(stack, disk)
	return stack
end)

core.register_chatcommand("storage_disk", {
	params = S("<number>"),
	description = S("Make a lost disk again, with the same number and everything on it"),
	privs = { server = true },
	func = function(name, param)
		local player, disk = core.get_player_by_name(name), disks.get(tonumber(param) or 0)
		if not player then return false, S("Only for players in the game.") end
		if not disk then return false, S("There is no disk with this number.") end
		local stack = ItemStack(disk.item)
		stack:get_meta():set_int("disk", disk.id)
		describe(stack, disk)
		lib.items.give(player, stack)
		return true, S("Here it is. If the old one turns up, only the first in a drive works.")
	end,
})
