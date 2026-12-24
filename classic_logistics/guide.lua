-- What the Classic Guide says about this mod.
local S = core.get_translator("classic_logistics")
local CL = "classic_logistics:"

classic_lib.guide.register("classic_logistics", {
	title = S("Classic Logistics"), icon = CL .. "item_extractor", order = 3,
	pages = {
		{
			title = S("Moving items"), items = { CL .. "item_tube", CL .. "item_extractor", CL .. "sorter" },
			text = {
				S("Tubes join chests and machines. They need no energy, and one rule comes before all others: *nothing leaves "
					.. "its chest unless there is room for it at the other end*. No item is ever inside a tube, so none can "
					.. "drop, clog or get lost."),
				"# " .. S("Your first line"),
				"- " .. S("*1.* Place an *Item Extractor* against a chest. Its mouth faces the chest."),
				"- " .. S("*2.* Lead *Item Tubes* from any other face to another chest."),
				"- " .. S("*3.* That is all: it moves 16 items a second."),
				"# " .. S("Good to know"),
				"- " .. S("The nearest container is filled first. Those at the same distance take turns."),
				"- " .. S("Tubes follow the rules of hoppers: into a furnace, ore goes in from above and fuel from the sides. "
					.. "Results are taken from below."),
				"- " .. S("The Wrench turns the mouth to the face you click."),
				"- " .. S("A redstone signal stops an extractor or a sorter."),
			},
		},
		{
			title = S("Filters and sorting"), items = { CL .. "item_extractor", CL .. "sorter" },
			text = {
				S("Filter slots only copy an item: yours stays with you."),
				"- " .. S("The *Item Extractor* has nine, for \"only these\" or \"all but these\". Empty, it takes everything."),
				"- " .. S("The *Sorter* has a row of filters for each colored face, and sends every item out of the face it "
					.. "belongs to. One face may take the rest."),
				S("If a face is full, its items wait. They do not go to the rest."),
				S("Tubes and hoppers can also push items into the mouth of a Sorter, so several of them can stand in one line."),
			},
		},
		{
			title = S("Colors"), items = { CL .. "item_tube", CL .. "fluid_tube" },
			text = {
				S("Tubes of *different colors do not connect*, so lines can run side by side. A tube without color connects to "
					.. "all of them."),
				"- " .. S("Use a dye on a tube to paint its rings. That takes one dye."),
				"- " .. S("Eight tubes around one dye in the crafting grid cost only that dye."),
				"- " .. S("A painted tube alone in the crafting grid loses its color."),
			},
		},
		{
			title = S("Fluids"), items = { CL .. "fluid_tube", CL .. "fluid_extractor", CL .. "tank" },
			text = {
				"- " .. S("A *Tank* holds 16 buckets of one fluid. Click it with a bucket to fill or empty it. Tanks on top of "
					.. "each other are one tank. A broken tank keeps its fluid."),
				"- " .. S("A *Fluid Extractor* takes one bucket a second from the block at its mouth."),
				"- " .. S("*Fluid Tubes* carry it to tanks and machines. Breaking one spills nothing."),
				S("Item Tubes and Fluid Tubes never connect to each other."),
			},
		},
	},
})
