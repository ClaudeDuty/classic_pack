-- What the Classic Guide says about this mod.
local S = core.get_translator("ender_links")
local EL = "ender_links:"
local settings = core.settings
local each = tonumber(settings:get("ender_links_max_blocks_per_player")) or 27

classic_lib.guide.register("ender_links", {
	title = S("Ender Links"), icon = EL .. "linked_chest", order = 4,
	pages = {
		{
			title = S("Linked Chests"), items = { EL .. "linked_chest", EL .. "linked_pouch" },
			text = {
				S("All Linked Chests with the same *three colors* are the same chest, over any distance. What you put into one "
					.. "comes out of every other."),
				"- " .. S("The lid has three buttons of wool. Use a *dye* on a button to paint it."),
				"- " .. S("There are 4,096 combinations. They are public: whoever knows the colors can open the chest."),
				"- " .. S("Breaking a chest never drops what is inside, and it keeps its colors."),
				"- " .. S("Hoppers and tubes can fill and empty it."),
				"# " .. S("Linked Pouch"),
				S("A chest for your pocket. Use it on a Linked Chest to tune it to those colors, then use it anywhere to open "
					.. "them."),
			},
		},
		{
			title = S("Linked Tank"), items = { EL .. "linked_tank" },
			text = {
				S("Shares 16 buckets of one fluid in the same way. Tanks and chests of the same colors are not linked to each "
					.. "other."),
				"- " .. S("Click it with a bucket, or use Fluid Tubes."),
				"- " .. S("The small tap below the window is a *valve*. Click it to open it: one bucket a second flows into tanks, "
					.. "machines and Fluid Tubes that touch any side, without an extractor."),
				"- " .. S("A redstone signal turns the valve the other way."),
				"- " .. S("Sneak to place a block against it."),
				S("With a Pump at a lake of lava in the Nether and one of these tanks at each end, your generators at home "
					.. "never go cold."),
			},
		},
		{
			title = S("Loaders"), items = { EL .. "spot_loader", EL .. "chunk_loader" },
			text = {
				S("Machines, furnaces and crops stop when nobody is near. A loader keeps an area working, also while its owner is "
					.. "not in the game."),
				"- " .. S("*Spot Loader*: 16 x 16 x 16 blocks."),
				"- " .. S("*Chunk Loader*: 48 x 16 x 48, 48 x 48 x 48 or 80 x 48 x 80, chosen in its window."),
				S("They need no energy and work as soon as they are placed. The window turns them on and off and shows the "
					.. "outline of the area. Redstone is ignored unless you choose it there. Only the owner can change a loader."),
				S("Each player may keep @1 cubes of 16 blocks active in this world. The largest area needs 75.", each),
			},
		},
	},
})
