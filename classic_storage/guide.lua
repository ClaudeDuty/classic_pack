-- What the Classic Guide says about this mod.
local S = core.get_translator("classic_storage")
local function cs(...)
	local list = {}
	for i, id in ipairs({ ... }) do list[i] = "classic_storage:" .. id end
	return list
end

classic_lib.guide.register("classic_storage", {
	title = S("Classic Storage"), icon = "classic_storage:iron_chest", order = 5,
	pages = {
		{
			title = S("Bigger chests"),
			items = cs("bronze_chest", "iron_chest", "gold_chest", "diamond_chest", "obsidian_chest", "bronze_upgrade_kit",
				"iron_upgrade_kit", "gold_upgrade_kit", "diamond_upgrade_kit", "obsidian_upgrade_kit"),
			text = {
				S("Each takes a single block and is made out of the one before:"),
				"- " .. S("*Bronze*, @1 slots", 45), "- " .. S("*Iron*, @1 slots", 54), "- " .. S("*Gold*, @1 slots", 81),
				"- " .. S("*Diamond*, @1 slots", 108),
				"- " .. S("*Obsidian*, @1 slots, and it survives explosions", 108),
				"# " .. S("Upgrade Kits"),
				S("Use a kit on a *placed chest of the level before*. The chest becomes the better one, and the contents stay "
					.. "inside. Take a double chest apart first."),
				S("Hoppers and tubes work with every chest. Comparators do not."),
			},
		},
		{
			title = S("Your first storage system"), items = cs("disk_1k", "disk_drive", "storage_terminal", "storage_cable"),
			text = {
				S("Put everything you own on disks and find it with a search. It needs *no energy* and no controller."),
				"- " .. S("*1.* Place a *Disk Drive* and put a *disk* into it."),
				"- " .. S("*2.* Place a *Storage Terminal* beside it, or join both with *Storage Cable*."),
				"- " .. S("*3.* Open the terminal. Put items into the slot called Store, or shift-click them. Click an item of the "
					.. "list to take it."),
				S("Drives and terminals that touch, or are joined by cable, are one system."),
				S("Disks take anything that stacks. Tools, armor and items with a name belong in a chest."),
			},
		},
		{
			title = S("Disks"), items = cs("disk_1k", "disk_4k", "disk_16k", "disk_64k", "disk_drive"),
			text = {
				"- " .. S("*1k*: @1 items", "1,024"), "- " .. S("*4k*: @1 items", "4,096"),
				"- " .. S("*16k*: @1 items", "16,384"), "- " .. S("*64k*: @1 items", "65,536"),
				S("Items of any number of kinds share that space. With more than about 20 kinds, a 1k Disk already holds more "
					.. "than a Chest."),
				"- " .. S("A disk keeps everything on it when you take it out."),
				"- " .. S("Used disks crafted into a bigger one hand over what they had."),
				"- " .. S("Its light in the drive is *blue* when empty, *green* in use and *red* when full."),
				"- " .. S("Disks survive fire, lava and explosions and do not vanish on the ground."),
			},
		},
		{
			title = S("Terminals"), items = cs("storage_terminal", "crafting_terminal", "portable_terminal"),
			text = {
				"- " .. S("*Storage Terminal*: the list of everything, with a search."),
				"- " .. S("*Crafting Terminal*: adds a crafting grid. What you use up is replaced from the disks, so one torch in "
					.. "the grid makes as many as you like."),
				"- " .. S("*Portable Terminal*: use it on a terminal to link it, then anywhere else to open that system. The area "
					.. "of the terminal has to be loaded, by a player nearby or by a loader."),
				"# " .. S("Craft from storage"),
				S("The Crafting Terminal has a button for the recipe book of the game. Pick a recipe there and press *Craft from "
					.. "storage* to lay it out with what is on the disks and in your inventory."),
			},
		},
		{
			title = S("Hoppers and tubes"), items = cs("storage_port", "storage_cable"),
			text = {
				S("The *Storage Port* is the way in and out for hoppers and tubes."),
				"- " .. S("It stores everything that fits on a disk."),
				"- " .. S("It only hands out the items shown in its *filter*. With an empty filter nothing leaves, so a "
					.. "tube cannot "
					.. "drain the system by accident."),
			},
		},
	},
})
