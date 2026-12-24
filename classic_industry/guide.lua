-- What the Classic Guide says about this mod. Numbers come from logic/balance.lua.
local S = core.get_translator("classic_industry")
local lib, b = classic_lib, classic_industry.balance
local names, n = lib.compat.names, lib.thousands
local function ci(...)
	local list = {}
	for i, id in ipairs({ ... }) do list[i] = "classic_industry:" .. id end
	return list
end
local function eu(machine) return b.machines[machine].power, n(b.machines[machine].operation) end
local function percent(part) return math.floor(part * 100 + 0.5) end

local pages = {}
local function page(title, items, text, grids)
	pages[#pages + 1] = { title = title, items = items, text = text, grids = grids }
end

page(S("First steps"), ci("treetap", "refined_iron_ingot", "machine_block", "electronic_circuit", "generator",
		"insulated_copper_cable", "batbox", "re_battery", "macerator", "electric_furnace"), {
	S("From a wooden tool to a machine that turns one ore into two ingots:"),
	"- " .. S("*1.* Mine *tin* and *copper* with a stone pickaxe. Tin lies between heights @1 and @2.",
		b.ores.tin.y_min, b.ores.tin.y_max),
	"- " .. S("*2.* Find a *Rubber Tree* in a forest or swamp. Use a *Treetap* on a yellow spot of the trunk and smelt "
		.. "the Sticky Resin into Rubber."),
	"- " .. S("*3.* Smelt iron ingots a second time into *Refined Iron*. Eight of them make a Machine Block."),
	"- " .. S("*4.* Build a *Generator* and put coal or any other furnace fuel into it."),
	"- " .. S("*5.* Lead *Insulated Copper Cable* from it to a *Macerator*. It grinds one piece of raw metal into "
		.. "two dusts."),
	"- " .. S("*6.* Smelt the dusts, best in an *Electric Furnace*."),
	"- " .. S("*7.* Put a *BatBox* between the Generator and the machines, so that no energy is lost while they rest."),
	S("Click a machine to open it. The bar with the bolt shows its energy."),
	S("You hear machines while they work. The *blue gear in your inventory* sets how loud each kind is."),
})

page(S("Ores and metals"), ci("tin_ore", "deepslate_tin_ore", "raw_tin", "tin_ingot", "uranium_ore",
		"deepslate_uranium_ore", "raw_uranium", "iron_dust", "gold_dust", "copper_dust", "tin_dust", "coal_dust",
		"diamond_dust", "refined_iron_ingot"), {
	"- " .. S("*Tin* is common between heights @1 and @2. It needs a stone pickaxe.", b.ores.tin.y_min, b.ores.tin.y_max),
	"- " .. S("*Uranium* is rare and lies deep, between heights @1 and @2. It needs an iron pickaxe.",
		b.ores.uranium.y_min, b.ores.uranium.y_max),
	S("Both are only found in land that was made after this mod was enabled. In an old world, walk to places "
		.. "where nobody has been."),
	"# " .. S("Two ingots from one ore"),
	S("A furnace makes one ingot out of an ore. A Macerator grinds the same ore, or the raw metal, into *two dusts*, "
		.. "and each dust smelts into an ingot. This works for iron, gold, copper and tin."),
	S("Refined Iron is an iron ingot smelted once more. All machines are built from it."),
})

page(S("Rubber"), { names.rubber_sapling, names.rubber_log, "classic_industry:treetap", "classic_industry:sticky_resin",
		"classic_industry:rubber" }, {
	S("Rubber Trees grow in forests and swamps. Some of their trunks have a *yellow spot* of resin."),
	"- " .. S("Use a *Treetap* on the spot for @1 to @2 Sticky Resin. The spot dries out and fills up again after about "
		.. "@3 minutes.", b.rubber_tree.resin[1], b.rubber_tree.resin[2], b.rubber_tree.regrow / 60),
	"- " .. S("A furnace makes 1 Rubber out of a Sticky Resin, an *Extractor* makes 3."),
	"- " .. S("The leaves drop saplings. A planted tree has spots too, so grow a few beside your workshop and leave "
		.. "their trunks standing."),
	S("Rubber insulates cables and goes into batteries and circuits."),
})

page(S("Bronze"), ci("bronze_dust", "bronze_ingot", "pick_bronze", "axe_bronze", "shovel_bronze", "hoe_bronze",
		"sword_bronze", "helmet_bronze", "chestplate_bronze", "leggings_bronze", "boots_bronze"), {
	S("Bronze is copper with a little tin: mix the dusts and smelt them."),
	S("Its tools are as good as iron ones and last longer, @1 uses. The armor protects like iron and lasts longer too.",
		b.bronze.tool_uses),
})

page(S("Parts for machines"), ci("machine_block", "advanced_machine_block", "electronic_circuit", "advanced_circuit",
		"mixed_metal_ingot", "advanced_alloy", "carbon_fibre", "carbon_mesh", "carbon_plate", "energium_dust"), {
	"- " .. S("*Machine Block*: the casing every machine starts from."),
	"- " .. S("*Electronic Circuit*: the brain of simple machines. The *Advanced Circuit* is for the better ones."),
	"- " .. S("*Advanced Alloy*: layers of metal, pressed in a Compressor."),
	"- " .. S("*Carbon Plate*: coal dust made into fibres, then a mesh, then pressed in a Compressor."),
	"- " .. S("*Advanced Machine Block*: a Machine Block with alloy and carbon, for what handles a lot of energy."),
})

page(S("Energy and cables"), ci("tin_cable", "copper_cable", "insulated_copper_cable", "gold_cable",
		"insulated_gold_cable", "glass_fibre_cable", "hv_cable", "insulated_hv_cable"), {
	S("Energy is counted in *EU* and travels in packets. There are 20 ticks in a second."),
	"- " .. S("Every cable has a limit. A stronger packet *melts* it: a Generator already melts Tin Cable."),
	"- " .. S("Every cable loses some energy with each block. Keep generators close to what they feed, or use a higher "
		.. "voltage for long ways."),
	"- " .. S("*Bare cables hurt* whoever comes too close while they carry energy. Craft them with Rubber, or wear Rubber "
		.. "Boots."),
	"- " .. S("Tin Cable carries only up to @1 EU, but loses almost nothing. It suits Solar Panels and mills.",
		b.cables.tin_cable.max),
	"- " .. S("Machines that touch a source of energy need no cable at all."),
	S("Click a cable below to see its limit and its loss."),
})

page(S("Voltages"), ci("lv_transformer", "mv_transformer", "hv_transformer", "transformer_upgrade"), {
	S("A machine that gets a stronger packet than it can take *blows up*."),
	"- " .. S("*LV*, low voltage: packets up to @1 EU. Copper cables, BatBox, most machines.", 32),
	"- " .. S("*MV*, medium voltage: up to @1 EU. Gold cables, CESU and MFE.", 128),
	"- " .. S("*HV*, high voltage: up to @1 EU. Glass Fibre and HV Cable, MFSU.", 512),
	"# " .. S("Transformers"),
	S("A transformer turns one strong packet into four weaker ones. Its *front*, the face with the big ring, is the "
		.. "strong side; the weak packets leave through the other five. With a redstone signal it works the other way "
		.. "round. Turn it with the Wrench."),
	S("So behind an MFE put an LV Transformer, with its front towards the MFE, before you connect simple machines."),
	S("High voltage loses the least over a distance. After 100 blocks of the best cable, 84% of an HV packet arrives, "
		.. "69% of an MV one and 38% of an LV one."),
})

page(S("Storing energy"), ci("batbox", "cesu", "mfe", "mfsu", "re_battery", "energy_crystal", "lapotron_crystal"), {
	"- " .. S("*BatBox*: @1 EU, LV", n(b.storage.batbox.capacity)),
	"- " .. S("*CESU*: @1 EU, MV", n(b.storage.cesu.capacity)),
	"- " .. S("*MFE*: @1 EU, MV", n(b.storage.mfe.capacity)),
	"- " .. S("*MFSU*: @1 EU, HV", n(b.storage.mfsu.capacity)),
	S("They take energy through five faces and send it out of the one with the *dot*. Turn that face with the Wrench."),
	S("They also have a slot to charge batteries and electric tools, and one to empty batteries. A block only works "
		.. "with items of its own voltage or a lower one."),
	S("Taken with the Wrench they keep their energy."),
	"# " .. S("Batteries"),
	S("The *RE-Battery* holds @1 EU, the *Energy Crystal* @2 and the *Lapotron Crystal* @3. A battery in a machine runs "
		.. "it without any cable. Crafting something out of charged items keeps their charge.",
		n(b.items.re_battery.capacity), n(b.items.energy_crystal.capacity), n(b.items.lapotron_crystal.capacity)),
})

page(S("Generators"), ci("generator", "geothermal_generator", "water_mill", "wind_mill", "solar_panel", "reactor"), {
	"- " .. S("*Generator*, @1 EU per tick: burns any furnace fuel except lava.", b.generator.output),
	"- " .. S("*Geothermal Generator*, @1 EU per tick: burns lava, @2 EU for each bucket. Fill it with buckets or Fluid "
		.. "Tubes, or put a Pump beside it.", b.geothermal_generator.output,
		n(1000 / b.geothermal_generator.fluid_step * b.geothermal_generator.step_eu)),
	"- " .. S("*Water Mill*: a little energy from every block of water around it, up to 0.26 EU per tick. Water poured "
		.. "inside gives @1 EU per tick.", b.water_mill.output),
	"- " .. S("*Wind Mill*, up to @1 EU per tick: best @2 blocks above the sea with nothing around it.",
		b.wind_mill.output, b.wind_mill.best_height),
	"- " .. S("*Solar Panel*, @1 EU per tick: by day, under the open sky, without rain.", b.solar_panel.output),
	"- " .. S("*Nuclear Reactor*: from 10 up to several hundred EU per tick. It has pages of its own."),
	S("Generators stop by themselves while there is nowhere to put the energy, so no fuel is wasted."),
	S("Hoppers put fuel in from above."),
})

local machine_lines = {}
for _, entry in ipairs({
	{ "macerator", S("*Macerator*: ore or raw metal into two dusts; ingots, coal and diamonds into one dust.") },
	{ "extractor", S("*Extractor*: Sticky Resin into 3 Rubber, a Water Cell into a Coolant Cell.") },
	{ "compressor", S("*Compressor*: alloy, carbon plates, uranium fuel and crystals.") },
	{ "electric_furnace", S("*Electric Furnace*: everything a furnace smelts, without fuel.") },
	{ "recycler", S("*Recycler*: destroys anything and sometimes leaves Scrap.") },
}) do
	local power, operation = eu(entry[1])
	machine_lines[#machine_lines + 1] = "- " .. entry[2] .. " " .. S("@1 EU per tick, @2 EU each.", power, operation)
end
page(S("Machines"), ci("macerator", "extractor", "compressor", "electric_furnace", "recycler"),
	table.insert_all(machine_lines, {
		"# " .. S("Without your hands"),
		S("Items go in *from above*, batteries from the sides, and results come out *below*. So a hopper on top of a "
			.. "Macerator, one between it and an Electric Furnace and one below that turn every ore into two ingots."),
		S("All of them take packets of up to @1 EU. More blows them up, unless they have a Transformer Upgrade.",
			b.machines.macerator.max_input),
	}))

page(S("What machines make"), nil, {
	S("Click a picture to read more. The Electric Furnace makes what a furnace makes."),
})
pages[#pages].machines = true

page(S("Upgrades"), ci("overclocker_upgrade", "energy_storage_upgrade", "transformer_upgrade"), {
	S("A machine has two slots for upgrades, on the right of its window."),
	"- " .. S("*Overclocker*: faster, but hungrier. Two of them double the speed for about 25% more energy in all. Up to "
		.. "@1 fit in one slot.", b.upgrades.overclocker.stack),
	"- " .. S("*Energy Storage*: room for @1 EU more. Up to @2 fit in one slot.",
		n(b.upgrades.energy_storage.capacity), b.upgrades.energy_storage.stack),
	"- " .. S("*Transformer*: takes the next voltage, @1 EU with one and @2 EU with two.", 128, 512),
	S("With many Overclockers a machine may use more than one packet brings. Give it an Energy Storage Upgrade too."),
})

page(S("Cells and the Pump"), ci("empty_cell", "water_cell", "coolant_cell", "uranium_cell", "pump"), {
	S("A *cell* is a tin can that holds one bucket. Use an Empty Cell on water to fill it."),
	"# " .. S("Pump"),
	S("Put a *Pump* where any of its faces touches water or lava. It takes the whole lake, up to @1 blocks away, "
		.. "beginning at the far end.", b.pump.reach),
	"- " .. S("One bucket costs @1 EU and takes @2 seconds. It holds @3 buckets.", b.pump.operation,
		b.pump.operation / b.pump.power / 20, b.pump.tank / 1000),
	"- " .. S("Water that comes back by itself never runs out. Lava does."),
	"- " .. S("It hands everything on to machines, tanks and Fluid Tubes that touch it. Beside a lake of lava, a "
		.. "Geothermal Generator that touches the Pump needs nothing else."),
})

page(S("Scrap"), ci("recycler", "scrap", "scrap_box"), {
	S("The *Recycler* eats anything. One thing in @1 leaves a piece of Scrap.", b.scrap_one_in),
	S("Nine Scrap make a *Scrap Box*. Use it to see what is inside: mostly rubbish, often something useful, and with "
		.. "luck an emerald or a diamond."),
	S("It is a good end for a line of tubes that carries more cobblestone than you will ever need."),
})

local r = b.reactor
page(S("Nuclear Reactor"), ci("reactor", "refined_uranium", "uranium_cell", "coolant_cell"), {
	S("A Compressor turns uranium into *Refined Uranium*, and with an Empty Cell it becomes a *Uranium Cell*. It lasts @1 "
		.. "seconds.", n(r.fuel)),
	S("The core has @1 columns and @2 rows. What matters is *which pieces lie side by side*:", r.columns, r.rows),
	"- " .. S("*Uranium Cell*: @1 EU per tick, and @2 more for each Uranium Cell beside it, but the heat grows "
		.. "much faster.",
		r.power, r.power),
	"- " .. S("*Block of Copper*: carries heat from slot to slot, best towards the walls."),
	"- " .. S("*Packed Ice*: takes heat away until it has melted."),
	"- " .. S("*Coolant Cell*: takes more, for longer, and leaves an Empty Cell."),
	"# " .. S("Around the reactor"),
	"- " .. S("*Water* in the 26 blocks around it cools the walls. Each one counts."),
	"- " .. S("A *Block of Copper* that touches the reactor and has water beside it makes Packed Ice last @1% longer.",
		percent(r.copper_saves)),
	"- " .. S("Cables at any face take the energy, in packets of up to @1 EU.", r.max_packet),
	"- " .. S("Tubes and hoppers at any face replace pieces that ran out, each slot with the same piece as before."),
	"- " .. S("A redstone signal stops it."),
})

page(S("Heat and danger"), ci("hazmat_helmet", "hazmat_suit", "hazmat_leggings", "rubber_boots", "reinforced_stone",
		"reinforced_glass"), {
	S("What counts is the *hottest Uranium Cell*. The window shows it in a chart:"),
	"- " .. S("*@1 to @2*: the green band, with @3% more energy. Aim for this.", r.low, r.high - 1, percent(r.bonus - 1)),
	"- " .. S("*@1*: an alarm sounds, and the safety lock turns the reactor off.", r.high),
	"- " .. S("*@1*: radiation hurts everyone within @2 blocks.", r.radiation, r.radiation_reach),
	"- " .. S("*@1*: meltdown, a big explosion.", n(r.melt)),
	S("Leave the *safety lock* on until you know that your core is stable. The Wrench takes the reactor out, but its "
		.. "heat goes along."),
	"# " .. S("Protection"),
	"- " .. S("The *Hazmat Suit* has four pieces with the Rubber Boots. Each takes a quarter of the radiation."),
	"- " .. S("*Rubber Boots* also keep away the current of bare cables and take half of a fall."),
	"- " .. S("One layer of *Reinforced Stone* or *Reinforced Glass* holds back a meltdown."),
})

local key = { U = "classic_industry:uranium_cell", C = names.copper_block, I = names.packed_ice,
	K = "classic_industry:coolant_cell" }
local grids = {}
for i, core_of in ipairs({
	{ "CCCCC CUUUC CCCCC CCCCC", 70 }, { "ICCCI CUUCI CUUCI ICCCI", 180 }, { "IIUII UIUIU UIUIU IIUII", 270 },
	{ "UUCUU CCUCC CCUCC UUCUU", 300 }, { "UUUUU IICII IICII UUUUU", 390 }, { "UUKUU UKCKU UKCKU UUKUU", 480 },
}) do
	grids[i] = { title = S("@1 EU per tick", core_of[2]), rows = core_of[1]:split(" "), key = key }
end
page(S("Reactor cores that work"), nil, {
	S("These stay stable with water *all around* the reactor. The one with 270 EU needs no water at all."),
	S("Ice and Coolant Cells run out: let a hopper or a tube bring new ones, or look after them yourself."),
}, grids)

page(S("Electric tools"), ci("mining_drill", "diamond_drill", "chainsaw", "electric_treetap", "electric_wrench",
		"batpack"), {
	S("They hold energy, *never break*, and stop when they are empty. Charge them in a storage block of their voltage or "
		.. "in a Generator."),
	"- " .. S("*Mining Drill* and *Diamond Drill*: pickaxe and shovel in one, faster than iron and diamond."),
	"- " .. S("*Chainsaw*: wood, leaves and monsters."),
	"- " .. S("*Electric Treetap* and *Electric Wrench*: like the simple ones, without wear."),
	"- " .. S("*BatPack*: worn on the back, it pays for the tool in your hand and fills it up. It holds @1 EU.",
		n(b.batpack.capacity)),
})

local j = b.jetpacks
page(S("Jetpacks"), ci("electric_jetpack", "advanced_jetpack", "turbo_jetpack", "gravity_jetpack"), {
	"- " .. S("*Hold jump* to rise and let go to fall."),
	"- " .. S("*Press jump twice* to stay in the air. There, jump goes up and sneak goes down. Press it twice again, or "
		.. "land, to turn it off."),
	"- " .. S("A fall does not hurt *while the jetpack is on*, so turning it on just above the ground saves you. "
		.. "*Holding sneak* as you land does the same, as long as there is charge. Otherwise falls hurt as usual."),
	"# " .. S("Four of them, each made out of the last"),
	"- " .. S("*Electric Jetpack*, @1 EU, LV: flight.", n(j.electric_jetpack.capacity)),
	"- " .. S("*Advanced Jetpack*, @1 EU, MV: faster.", n(j.advanced_jetpack.capacity)),
	"- " .. S("*Turbo Jetpack*, @1 EU, HV: a boost when you sprint, and armor like iron.", n(j.turbo_jetpack.capacity)),
	"- " .. S("*Gravity Jetpack*, @1 EU, HV: silent and the fastest, armor like diamond, and it feeds the tool in "
		.. "your hand.",
		n(j.gravity_jetpack.capacity)),
})

page(S("NanoSuit and Nano Saber"), ci("nano_helmet", "nano_chestplate", "nano_leggings", "nano_boots", "nano_saber",
		"nano_chestplate_electric_jetpack", "nano_chestplate_advanced_jetpack", "nano_chestplate_turbo_jetpack",
		"nano_chestplate_gravity_jetpack"), {
	S("With all four pieces the *NanoSuit* takes 80% of every blow. It pays @1 EU for each half heart instead of wearing "
		.. "out. A piece holds @2 EU, needs MV and protects from nothing once it is empty. By itself it does not help "
		.. "against falls.", b.eu_per_damage, n(b.nano_suit.power.capacity)),
	"# " .. S("With a jetpack inside"),
	S("Craft the *Nano Chestplate* together with any jetpack: it then flies like that jetpack, and both share one charge. "
		.. "Later only a *better* jetpack fits, and the one inside is lost."),
	"# " .. S("Nano Saber"),
	S("Use it to turn it on and off; with a shield in the other hand, sneak and use. On, it has @1 damage and "
		.. "takes @2 EU a "
		.. "second while you hold it. Off, it has @3.", b.nano_saber.damage, b.nano_saber.use, b.nano_saber.damage_off),
})

local modes = b.mining_laser.modes
page(S("Mining Laser"), ci("mining_laser"), {
	S("It holds @1 EU and needs MV. *Punch* to shoot. *Use* changes the mode, or sneak and use with a shield in the other "
		.. "hand.", n(b.mining_laser.capacity)),
	"- " .. S("*Short*, @1 EU: reaches @2 blocks and goes through 5 stones in a row.", n(modes[1].use), modes[1].reach),
	"- " .. S("*Long*, @1 EU: reaches @2 blocks and goes through 16 stones in a row.", n(modes[2].use), modes[2].reach),
	"- " .. S("*Explosive*, @1 EU: blows up what it hits, and every block drops.", n(modes[3].use)),
	S("Harder blocks use up the beam sooner. It stops at obsidian, at blocks that hold items and in protected areas."),
	S("It drops what a diamond pickaxe would, and hurts creatures for @1.", b.mining_laser.damage),
})

local od, ov = b.scanners.od_scanner, b.scanners.ov_scanner
page(S("Scanners and goggles"), ci("od_scanner", "ov_scanner", "night_vision_goggles"), {
	"- " .. S("*OD Scanner*, LV: counts the ores up to @1 blocks away, for @2 EU.", od.reach, od.use),
	"- " .. S("*OV Scanner*, MV: lists every kind of ore up to @1 blocks away, for @2 EU.", ov.reach, ov.use),
	"- " .. S("*Night Vision Goggles*, MV: while you wear them, caves and nights look like day, only for you, for @1 EU a "
		.. "second. They work as soon as they are on your head. They need Luanti 5.18.", b.goggles.use),
})

local t = b.teleporter
page(S("Teleporter"), ci("teleporter", "teleport_linker"), {
	S("A Teleporter only leads to those it is *linked* to."),
	"- " .. S("*1.* Place two of them and lead energy to each one you want to leave from. They take packets of up "
		.. "to @1 EU.",
		t.max_input),
	"- " .. S("*2.* Use a *Teleport Linker* on one and then on the other. Now they are linked, there and back."),
	"- " .. S("*3.* Stand on one, open its window, choose where to go and press *Travel*."),
	S("A journey costs @1 EU and @2 for each block, but never more than @3. The one you leave pays. It holds @4 EU.",
		n(t.start), t.per_block, n(t.most), n(t.capacity)),
	S("One Teleporter can have many links. Give each a name in its window, where *Unlink* also undoes a link. They "
		.. "reach the Nether and the End too."),
	S("Everybody can use every Teleporter. The two blocks above the other one have to be free."),
})

local ore = S("Found underground. The page about ores says how deep.")
lib.guide.register("classic_industry", {
	title = S("Classic Industry"), icon = "classic_industry:macerator", order = 2, pages = pages,
	also = {
		["classic_industry:rubber_wood_resin"] = names.rubber_log,
		["classic_industry:rubber_wood_resin_dry"] = names.rubber_log,
	},
	sources = {
		["classic_industry:tin_ore"] = ore, ["classic_industry:deepslate_tin_ore"] = ore,
		["classic_industry:uranium_ore"] = ore, ["classic_industry:deepslate_uranium_ore"] = ore,
		["classic_industry:raw_tin"] = S("Mine Tin Ore to get it."),
		["classic_industry:raw_uranium"] = S("Mine Uranium Ore to get it."),
		["classic_industry:sticky_resin"] = S("Use a Treetap on the yellow spot of a Rubber Tree."),
		["classic_industry:water_cell"] = S("Use an Empty Cell on water."),
		["classic_industry:scrap"] = S("A Recycler leaves it, one time out of @1.", b.scrap_one_in),
		[names.rubber_log] = S("The trunk of a Rubber Tree, from forests and swamps."),
		[names.rubber_sapling] = S("The leaves of Rubber Trees drop it."),
	},
})
