-- Every number that may need tuning, in one place. Pure data.
-- "approx" marks values that are only a first guess.
return {
	-- max, insulation: EU per packet. loss: thousandths of EU per block, so that
	-- adding many of them up stays exact.
	cables = {
		tin_cable = { max = 5, loss = 25, insulation = 3 },
		copper_cable = { max = 32, loss = 300, insulation = 8 },
		insulated_copper_cable = { max = 32, loss = 200, insulation = 32 },
		gold_cable = { max = 128, loss = 500, insulation = 8 },
		insulated_gold_cable = { max = 128, loss = 400, insulation = 128 },
		glass_fibre_cable = { max = 512, loss = 25, insulation = 512 },
		hv_cable = { max = 2048, loss = 1000, insulation = 0 },
		insulated_hv_cable = { max = 2048, loss = 800, insulation = 2048 },
	},

	generator = {
		output = 10, -- EU per tick
		capacity = 4000, -- approx
		fuel = 50, -- approx, EU per second the fuel burns in a furnace
	},

	-- A fluid generator burns `fluid_step` mB for `step_eu` EU at a time.
	geothermal_generator = {
		output = 20, capacity = 4000, -- capacity: approx
		tank = 8000, fluid_step = 1, step_eu = 20, -- approx, 20,000 EU per bucket
	},
	water_mill = {
		per_block = 1, -- approx, hundredths of EU per tick
		output = 1, capacity = 1000, tank = 8000, fluid_step = 2, step_eu = 1, -- approx, for water poured in
	},
	solar_panel = { output = 1, capacity = 1000 }, -- capacity: approx
	wind_mill = {
		output = 5, capacity = 1000, -- capacity: approx
		sea_level = 0, best_height = 100, -- approx, world heights; no wind below the first, all of it at the second
		radius = 4, height = 3, -- approx, blocks to the sides, up and down that should be free
	},

	-- tier: which batteries they work with
	storage = {
		batbox = { capacity = 40000, packet = 32, tier = 1 },
		cesu = { capacity = 300000, packet = 128, tier = 2 },
		mfe = { capacity = 600000, packet = 128, tier = 2 },
		mfsu = { capacity = 10000000, packet = 512, tier = 3 },
	},

	-- Tried out in a simulator before it was built. Pieces: U Uranium Cell, C copper, I Packed Ice, K Coolant Cell.
	reactor = {
		columns = 5, rows = 4,
		power = 10, heat = 3, -- of a cell alone: EU per tick, and half its heat per second
		fuel = 10000, -- seconds a Uranium Cell lasts
		conduct = { U = 0.1, C = 0.45, I = 0.2, K = 0.2, ["."] = 0.03 }, -- the lower of two slots counts
		-- take: share of its own heat a piece absorbs per second, up to `most`. holds: heat until it is used up.
		coolers = {
			I = { take = 0.1, most = 14, holds = 12000 },
			K = { take = 0.15, most = 24, holds = 60000 },
		},
		copper_saves = 0.25, -- how much longer ice lasts for each copper block at a face
		wall = 0.002, water = 0.018 / 26, -- share of its heat a slot loses per side at the wall, and per block of water
		low = 600, high = 800, bonus = 1.5, -- the green band
		radiation = 900, melt = 1000,
		max_packet = 512,
		chart = { every = 5, points = 60 }, -- seconds between two points
		radiation_reach = 3, radiation_damage = 2, -- approx, blocks and half hearts per second
		explosion = { base = 3, per_cell = 0.5, most = 10 }, -- approx; TNT is 4
		boils = 2, -- blocks around it whose water is gone before it explodes; water would stop the blast
	},

	protection = {
		uses = 600, -- approx; seconds of radiation, or half hearts of a fall
		fall = 0.5, -- approx; the part of a fall that Rubber Boots take
		blast_resistance = 150, -- approx; of reinforced blocks. Stone has 6
	},

	-- EU per packet on each side.
	transformers = {
		lv_transformer = { high = 128, low = 32 },
		mv_transformer = { high = 512, low = 128 },
		hv_transformer = { high = 2048, low = 512 },
	},

	-- power: EU per tick. operation: EU. The time follows from both. capacity,
	-- and the numbers of all but the Macerator: approx.
	machines = {
		macerator = { power = 2, operation = 800, max_input = 32, capacity = 2000, tier = 1 },
		extractor = { power = 2, operation = 800, max_input = 32, capacity = 2000, tier = 1 },
		compressor = { power = 2, operation = 800, max_input = 32, capacity = 2000, tier = 1 },
		electric_furnace = { power = 3, operation = 390, max_input = 32, capacity = 2000, tier = 1 },
		recycler = { power = 1, operation = 45, max_input = 32, capacity = 2000, tier = 1 },
	},
	-- operation: EU per bucket. reach: blocks along any axis. most: sources it looks at. All approx.
	pump = { power = 1, operation = 80, max_input = 32, capacity = 2000, tier = 1, tank = 8000,
		reach = 16, most = 2000 },
	-- start, per_block, most: EU for a journey. capacity: approx, two of the longest.
	teleporter = { start = 10000, per_block = 50, most = 50000, capacity = 100000, max_input = 512, tier = 3 },
	scrap_one_in = 8, -- approx, items the Recycler eats for each Scrap

	-- All approx, for each upgrade; a machine has two slots. stack: most in one slot.
	-- Overclockers grow so hungry that far more of them would only starve a machine.
	upgrades = {
		overclocker = { time = 0.7, power = 1.6, stack = 4 },
		energy_storage = { capacity = 10000, stack = 4 },
		transformer = { voltage = 4, highest = 512, stack = 2 }, -- 32, 128, 512 EU
	},

	items = {
		re_battery = { capacity = 10000, tier = 1, rate = 100 }, -- rate: approx, EU per tick
		energy_crystal = { capacity = 100000, tier = 2, rate = 250 }, -- approx
		lapotron_crystal = { capacity = 1000000, tier = 3, rate = 600 }, -- approx
	},

	-- use: EU per block or use. All approx. speed: an iron tool has 6, a diamond one 8.
	electric_tools = {
		mining_drill = { capacity = 10000, tier = 1, rate = 100, use = 50, speed = 8, level = 4 },
		diamond_drill = { capacity = 10000, tier = 1, rate = 100, use = 80, speed = 12, level = 5 },
		chainsaw = { capacity = 10000, tier = 1, rate = 100, use = 50, speed = 8, level = 1,
			hit = 100, damage = 6, interval = 0.8 },
		electric_treetap = { capacity = 10000, tier = 1, rate = 100, use = 50 },
		electric_wrench = { capacity = 10000, tier = 1, rate = 100, use = 50 },
	},
	batpack = { capacity = 60000, tier = 1, rate = 100 }, -- approx

	-- use: EU per second. climb: blocks per second; the game's anti-cheat does not
	-- expect more than 6.6. speed, boost: times
	-- walking speed. absorbs: part of a blow. All approx.
	jetpacks = {
		electric_jetpack = { capacity = 30000, tier = 1, rate = 100, use = 160, climb = 4, speed = 1 },
		advanced_jetpack = { capacity = 200000, tier = 2, rate = 250, use = 240, climb = 5, speed = 1.3 },
		turbo_jetpack = { capacity = 1000000, tier = 3, rate = 600, use = 400, climb = 6, speed = 1.5,
			boost = 3, absorbs = 0.24 },
		gravity_jetpack = { capacity = 4000000, tier = 3, rate = 2000, use = 200, climb = 6.5, speed = 2,
			boost = 4, absorbs = 0.32, feeds = true },
	},
	-- absorbs: part of a blow. All approx. The armor bar shows a point for each 4%.
	nano_suit = {
		power = { capacity = 100000, tier = 2, rate = 250 },
		absorbs = { nano_helmet = 0.12, nano_chestplate = 0.32, nano_leggings = 0.24, nano_boots = 0.12 },
	},
	-- use: EU per second while it is on. damage: a netherite sword has 9. All approx.
	nano_saber = { capacity = 160000, tier = 2, rate = 250, use = 200, damage = 16, damage_off = 4, interval = 0.625 },
	-- For each mode, use: EU a shot. force: hardness of the blocks it digs, added up; stone
	-- has 1.5. pause: seconds. explosion: TNT has 4. damage: of the beam. All approx.
	mining_laser = {
		capacity = 200000, tier = 2, rate = 250, damage = 8,
		modes = {
			{ use = 500, reach = 8, force = 8, pause = 0.4, pitch = 2.2 },
			{ use = 2000, reach = 40, force = 24, pause = 1, pitch = 1.7 },
			{ use = 5000, reach = 40, explosion = 3, pause = 2, pitch = 1.2 },
		},
	},
	-- use: EU a reading. reach: blocks to each side. All approx.
	scanners = {
		od_scanner = { capacity = 10000, tier = 1, rate = 100, use = 50, reach = 5 },
		ov_scanner = { capacity = 100000, tier = 2, rate = 250, use = 250, reach = 8 },
	},
	goggles = { capacity = 200000, tier = 2, rate = 250, use = 40 }, -- approx, EU a second
	eu_per_damage = 500, -- approx, for each half heart an electric armor takes

	shock = {
		eu_per_damage = 64, -- approx, EU above the insulation for half a heart
		reach = 1.1, -- approx, blocks from the player's middle to the cable's
	},
	overvoltage_strength = 2, -- approx, explosion of a machine; TNT is 4

	-- Loops of working machines. reach: blocks; gain: a piston of the game has 0.3 and the
	-- files are as loud as its sound. per_sound, most: how many one player hears at once.
	-- stay: see logic/ambience.lua. All approx.
	sounds = {
		per_sound = 2, most = 6, stay = 1.5,
		each = {
			macerator = { gain = 0.45, reach = 10 }, extractor = { gain = 0.4, reach = 10 },
			compressor = { gain = 0.4, reach = 10 }, electric_furnace = { gain = 0.3, reach = 8 },
			recycler = { gain = 0.45, reach = 10 }, pump = { gain = 0.45, reach = 12 },
			generator = { gain = 0.45, reach = 12 }, geothermal_generator = { gain = 0.45, reach = 12 },
			-- These never rest, so they are heard only from close by.
			water_mill = { gain = 0.3, reach = 7 }, wind_mill = { gain = 0.3, reach = 7 },
			reactor = { gain = 0.6, reach = 16 },
		},
	},

	-- Heights are world heights. Veins are per 16x16 column.
	ores = {
		tin = { y_min = -60, y_max = 40, veins = 14, vein_size = 8 }, -- veins: approx
		uranium = { y_min = -120, y_max = -50, veins = 3, vein_size = 3 }, -- veins: approx
	},

	rubber_tree = {
		one_in = 3, -- approx, one try for this many 16x16 columns
		resin = { 1, 3 }, -- approx, Sticky Resin per use of the Treetap
		regrow = 600, -- approx, seconds
	},
	treetap_uses = 64, -- approx

	-- Iron has 250 uses in tools and 240 in armor.
	bronze = { tool_uses = 350, armor_durability = 300 }, -- approx
}
