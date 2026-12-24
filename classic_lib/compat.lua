-- The only file of the pack, with compat_levelgen.lua, that knows Mineclonia.
-- Checked against Mineclonia 0.124.1. What each choice is based on is written
-- in docs/CONFIRMED.md.
local sides, items, fluids = classic_lib.sides, classic_lib.items, classic_lib.fluids

local compat = {}
classic_lib.compat = compat

----------------------------------------------------------------------- names

-- Every vanilla item used by a recipe or a rule of these mods. An engine test
-- fails if one of them stops existing.
compat.names = {
	iron_ingot = "mcl_core:iron_ingot",
	gold_ingot = "mcl_core:gold_ingot",
	copper_ingot = "mcl_copper:copper_ingot",
	raw_copper = "mcl_copper:raw_copper",
	raw_iron = "mcl_raw_ores:raw_iron",
	raw_gold = "mcl_raw_ores:raw_gold",
	iron_ore = "mcl_core:stone_with_iron",
	gold_ore = "mcl_core:stone_with_gold",
	copper_ore = "mcl_copper:stone_with_copper",
	deepslate_iron_ore = "mcl_deepslate:deepslate_with_iron",
	deepslate_gold_ore = "mcl_deepslate:deepslate_with_gold",
	deepslate_copper_ore = "mcl_deepslate:deepslate_with_copper",
	coal = "mcl_core:coal_lump",
	emerald = "mcl_core:emerald",
	dirt = "mcl_core:dirt",
	gravel = "mcl_core:gravel",
	netherrack = "mcl_nether:netherrack",
	rotten_flesh = "mcl_mobitems:rotten_flesh",
	string = "mcl_mobitems:string",
	bone = "mcl_mobitems:bone",
	feather = "mcl_mobitems:feather",
	slimeball = "mcl_mobitems:slimeball",
	bread = "mcl_farming:bread",
	apple = "mcl_core:apple",
	diamond = "mcl_core:diamond",
	lapis = "mcl_core:lapis",
	redstone = "mcl_redstone:redstone",
	redstone_block = "mcl_redstone_torch:redstoneblock",
	glowstone_dust = "mcl_nether:glowstone_dust",
	quartz = "mcl_nether:quartz",
	flint = "mcl_core:flint",
	obsidian = "mcl_core:obsidian",
	stone = "mcl_core:stone",
	deepslate = "mcl_deepslate:deepslate",
	cobble = "mcl_core:cobble",
	glass = "mcl_core:glass",
	ice = "mcl_core:ice",
	packed_ice = "mcl_core:packed_ice",
	copper_block = "mcl_copper:block",
	stick = "mcl_core:stick",
	book = "mcl_books:book",
	leather = "mcl_mobitems:leather",
	blaze_powder = "mcl_mobitems:blaze_powder",
	blaze_rod = "mcl_mobitems:blaze_rod",
	nether_star = "mcl_mobitems:nether_star",
	shulker_shell = "mcl_mobitems:shulker_shell",
	ender_pearl = "mcl_throwing:ender_pearl",
	ender_eye = "mcl_end:ender_eye",
	popped_chorus_fruit = "mcl_end:chorus_fruit_popped",
	bucket_empty = "mcl_buckets:bucket_empty",
	bucket_water = "mcl_buckets:bucket_water",
	bucket_lava = "mcl_buckets:bucket_lava",
	cauldron = "mcl_cauldrons:cauldron",
	chest = "mcl_chests:chest",
	chest_placed = "mcl_chests:chest_small",
	crafting_table = "mcl_crafting_table:crafting_table",
	furnace = "mcl_furnaces:furnace",
	hopper = "mcl_hoppers:hopper",
	piston = "mcl_pistons:piston_off",
	comparator = "mcl_comparators:comparator_off_comp",
	tnt = "mcl_tnt:tnt",
	water_source = "mcl_core:water_source",
	river_water_source = "mclx_core:river_water_source",
	lava_source = "mcl_core:lava_source",
	nether_lava_source = "mcl_nether:nether_lava_source",
}
local names = compat.names

-- A block of copper turns green with time, and wax stops that; all are copper.
local copper_blocks = {}
for _, stage in ipairs({ "", "_exposed", "_weathered", "_oxidized" }) do
	copper_blocks["mcl_copper:block" .. stage] = true
	copper_blocks["mcl_copper:block" .. stage .. "_preserved"] = true
end
function compat.is_copper_block(name) return copper_blocks[name] == true end

-- Families of items, for recipes.
compat.groups = { planks = "group:wood", wool = "group:wool", water = "group:water" }

compat.dye_colors = mcl_dyes.colors
function compat.dye_item(color_id) return "mcl_dyes:" .. color_id end

-- fn(stack, player, pointed, color_id) sees every use of a dye on a block first, and
-- returns true if that was all. The game's own field for this leaves out the player.
function compat.on_dye(fn)
	for color_id in pairs(mcl_dyes.colors) do
		local name = compat.dye_item(color_id)
		local original = core.registered_items[name].on_place
		core.override_item(name, {
			on_place = function(stack, player, pointed)
				if pointed.type == "node" and fn(stack, player, pointed, color_id) then return stack end
				return original(stack, player, pointed)
			end,
		})
	end
end

------------------------------------------------------------ looks and sounds

compat.sounds = {
	stone = mcl_sounds.node_sound_stone_defaults,
	metal = mcl_sounds.node_sound_metal_defaults,
	wood = mcl_sounds.node_sound_wood_defaults,
	glass = mcl_sounds.node_sound_glass_defaults,
}
compat.sound_files = {
	leather = "mcl_armor_equip_leather", alarm = "mesecons_noteblock_bell", flame = "fire_fire",
	power_on = "mcl_beacons_activate", power_off = "mcl_beacons_deactivate",
	shot = "mcl_bows_crossbow_shoot", beep = "mesecons_noteblock_bell",
	piston = "piston_extend", water = "default_water_footstep", paint = "slimenodes_place",
	teleport = "mcl_portals_teleport", metal_turn = "default_dig_metal", metal_take = "default_dug_metal",
}
-- Size in the hand of a tool with a handle. Together with the item field
-- _mcl_toollike_wield, players hold it by the handle, like a pickaxe.
compat.tool_wield_scale = mcl_vars.tool_wield_scale
-- Pictures of the game that ours are drawn on top of.
compat.textures = {
	stone = { "default_stone.png" },
	-- These two go with _bg.png and _fg.png.
	fire = "default_furnace_fire", arrow = "gui_furnace_arrow",
	crafting_arrow = "gui_crafting_arrow.png", recipe_book = "craftguide_book.png",
	flame = "mcl_particles_fire_flame.png", soul_flame = "mcl_particles_soul_fire_flame.png",
	packed_ice = "mcl_core_ice_packed.png", copper_block = "mcl_copper_block.png",
	deepslate = { "mcl_deepslate_top.png", "mcl_deepslate_top.png", "mcl_deepslate.png" },
}
compat.label_color = mcl_formspec.label_color

-- A line above the hotbar for three seconds.
function compat.notice(player, text)
	mcl_title.set(player, "actionbar", { text = text, color = "white", stay = 60 })
end

compat.slot_background = mcl_formspec.get_itemslot_bg_v4

-- Adds formspec elements to the main page of the survival inventory: build(player). The
-- game has no function for that, but its list of pages is public; see docs/CONFIRMED.md.
compat.inventory_buttons = {}
function compat.add_inventory_button(build)
	for _, tab in ipairs(mcl_inventory.registered_survival_inventory_tabs or {}) do
		if tab.id == "main" then
			local before = tab.build
			tab.build = function(player) return before(player) .. build(player) end
			table.insert(compat.inventory_buttons, build)
			return
		end
	end
	core.log("warning", "[classic_lib] main inventory page not found; the button is missing")
end

-- Lets a clicked block react before the item in hand does.
compat.call_on_rightclick = mcl_util.call_on_rightclick

------------------------------------------------------------- recipe guide

-- Shows recipes of our machines in the game's recipe book, and keeps them for our guide.
compat.machine_recipes = {} -- list of { machine = its title, input, output }
local machine_titles = {}
function compat.register_recipe_type(id, description, icon)
	machine_titles[id] = description
	mcl_craftguide.register_craft_type(id, { description = description, icon = icon })
end
function compat.show_recipe(id, input, output)
	table.insert(compat.machine_recipes, { machine = machine_titles[id], input = input, output = output })
	mcl_craftguide.register_craft({ type = id, width = 1, items = { input }, output = output })
end

-- Opens the recipe book of the game.
local reader -- whose book is being drawn right now
local readers = setmetatable({}, { __mode = "k" }) -- the book's data of a player -> name
function compat.open_recipe_book(player)
	reader = player:get_player_name()
	mcl_craftguide.make_formspec(reader) -- the book does not tell buttons whose it is
	reader = nil
	mcl_craftguide.show(player:get_player_name())
end

--[[ A button beside the recipe that the book shows.
def: label, shown(player_name) -> bool, action(player, recipe)
recipe: { width = 0 to 3, items = { [place] = name or "group:..." } } ]]
function compat.add_recipe_button(id, def)
	mcl_craftguide.add_formspec_element(id, {
		type = "button",
		element = function(data)
			readers[data] = readers[data] or reader
			local recipe = data.recipes and data.recipes[data.rnum]
			if not recipe or recipe.type ~= "normal" or not readers[data] or not def.shown(readers[data]) then return nil end
			return { data.iX - 3.2, data.iX - 5 + 3.25, 2.6, 0.8, core.formspec_escape(def.label) }
		end,
		action = function(player, data)
			local recipe = data.recipes and data.recipes[data.rnum]
			if recipe and recipe.type == "normal" then def.action(player, recipe) end
		end,
	})
end

--------------------------------------------------- fuel, damage and contents

-- Seconds a stack's item burns in a furnace; 0 if it is no fuel. Lava is left
-- out, because machines burn it in a way of their own.
function compat.fuel_time(stack)
	local name = stack:get_name()
	if name == "" or name == names.bucket_lava then return 0 end
	return mcl_util.get_burntime(name)
end

-- Damage type for "was electrocuted"; the message is translated by the game's
-- own mod, so ours stays in English.
mcl_damage.register_type("classic_shock", { bypasses_armor = true })
mcl_death_messages.messages.classic_shock = {
	plain = "@1 touched a live cable",
	assist = "@1 touched a live cable whilst trying to escape @2",
}
mcl_damage.register_type("classic_radiation", { bypasses_armor = true })
mcl_death_messages.messages.classic_radiation = {
	plain = "@1 stood too close to a hot reactor",
	assist = "@1 stood too close to a hot reactor whilst trying to escape @2",
}
function compat.hurt(object, amount, damage_type)
	mcl_util.deal_damage(object, amount, { type = damage_type })
end

-- A player's shot hits a creature or another player.
mcl_damage.register_type("classic_laser", { is_projectile = true })
mcl_death_messages.messages.classic_laser = { killer = "@1 was shot by @2", item = "@1 was shot by @2 using @3" }
function compat.shoot(object, damage, player)
	if object:is_player() and not core.settings:get_bool("enable_pvp") then return end
	mcl_util.deal_damage(object, damage, { type = "classic_laser", source = player, direct = player })
end

-- Value for after_dig_node: throws the contents of these lists on the ground.
compat.drop_contents = mcl_util.drop_items_from_meta_container

-- fn(player, damage) returns the damage of a fall that is left.
function compat.on_fall(fn)
	mcl_damage.register_modifier(function(object, damage, reason)
		if reason.type == "fall" and object:is_player() then return fn(object, damage) end
	end)
end

-- fn(player, damage) returns what is left of a blow that armor could stop. It runs
-- before the game's own armor.
function compat.on_blow(fn)
	mcl_damage.register_modifier(function(object, damage, reason)
		if object:is_player() and not (reason.flags and reason.flags.bypasses_armor) then
			return fn(object, damage)
		end
	end, -1)
end

-- fn(player) runs after a player hits a mob or another player with what they hold.
function compat.on_hit(fn)
	local function hit(_, _, reason)
		if reason.type == "player" and reason.source and reason.source:is_player() then fn(reason.source) end
	end
	mcl_damage.register_on_damage(hit)
	mcl_damage.register_on_death(function(object, reason)
		-- For a player this comes on top of the damage.
		if not object:is_player() then hit(object, nil, reason) end
	end)
end

--------------------------------------------------------------------- movement

-- Multiplies "speed", "gravity" or "jump" of a player; nil takes it back.
function compat.set_physics(player, attribute, id, factor)
	if factor then
		playerphysics.add_physics_factor(player, attribute, id, factor)
	else
		playerphysics.remove_physics_factor(player, attribute, id)
	end
end

function compat.is_sprinting(player)
	return player:get_player_control().aux1 or mcl_sprint.is_sprinting(player:get_player_name()) or false
end

------------------------------------------------------ explosions and redstone

-- opts: fire, drop_chance, griefing, sound, particles; see mcl_explosions.
function compat.explode(pos, strength, opts, source)
	mcl_explosions.explode(pos, strength, opts or {}, nil, source)
end

-- Do explosions break blocks in this world? Since 0.125 this is one of the game rules.
function compat.explosions_break_blocks()
	local rule = mcl_vars.explosions_griefing
	if rule ~= nil then return rule end
	return core.settings:get_bool("mcl_explosions_griefing", true)
end

function compat.is_powered(pos)
	return mcl_redstone.get_power(pos) ~= 0
end

-- Value for the node field _mcl_redstone. Mineclonia may call it although
-- nothing changed, so on_change(pos, powered) must cope with repeated calls.
function compat.redstone_input(on_change)
	return {
		connects_to = function() return true end,
		update = function(pos)
			on_change(pos, compat.is_powered(pos))
		end,
	}
end

--------------------------------------------------------------------- weather

-- Is the sun shining on the block at `pos`? By day, under open sky, in the
-- Overworld, without rain, snow or a storm.
function compat.sun_shines_on(pos)
	local above = vector.offset(pos, 0, 1, 0)
	local time = core.get_timeofday()
	return time >= 0.25 and time <= 0.75
		and mcl_worlds.has_weather(above)
		and core.get_natural_light(above, 0.5) == core.LIGHT_MAX + 1
		and not (mcl_weather.state ~= "none" and mcl_weather.has_rain(above))
end

function compat.container_changed(pos)
	mcl_redstone.update_comparators(pos)
end

--------------------------------------------------------------- item containers

local function inv_at(pos) return core.get_meta(pos):get_inventory() end

-- Some containers show what is in them, such as shelves. They wait for what hoppers call.
local function moved(pos, way)
	compat.container_changed(pos)
	local def = core.registered_nodes[core.get_node(pos).name]
	local tell = def and def["_after_hopper_" .. way]
	if tell then tell(pos) end
end

-- Groups container = 2 and 3: one list called "main".
local function simple(accepts)
	return items.from_inventory({
		targets = function(pos, _, stack)
			if accepts and not accepts(stack) then return {} end
			return { { inv = inv_at(pos), list = "main" } }
		end,
		sources = function(pos) return { { inv = inv_at(pos), list = "main" } } end,
		changed = moved,
	})
end

local vanilla = {}
vanilla[2] = simple()
vanilla[3] = simple(function(stack)
	return core.get_item_group(stack:get_name(), "shulker_box") == 0
end)

-- Group container = 4: furnace, blast furnace and smoker.
vanilla[4] = items.from_inventory({
	targets = function(pos, side, stack)
		local list = sides.furnace_insert_list(side)
		if not list then return {} end
		local inv = inv_at(pos)
		if list == "fuel" and not mcl_furnaces.is_transferrable_fuel(stack, nil, nil, inv, "fuel") then
			return {}
		end
		return { { inv = inv, list = list } }
	end,
	sources = function(pos, side)
		if not sides.furnace_can_extract(side) then return {} end
		local inv = inv_at(pos)
		return {
			{ inv = inv, list = "dst" },
			-- What fuel leaves behind, such as the bucket of a lava bucket.
			{ inv = inv, list = "fuel", filter = function(stack) return not mcl_util.is_fuel(stack) end },
		}
	end,
	changed = function(pos)
		compat.container_changed(pos)
		local timer = core.get_node_timer(pos)
		if not timer:is_started() then timer:start(1.0) end
	end,
})

-- Groups container = 5 and 6: the left and right half of a double chest.
local function halves(pos)
	local node = core.get_node(pos)
	local is_left = core.get_item_group(node.name, "container") == 5
	local other = mcl_util.get_double_container_neighbor_pos(pos, node.param2, is_left and "left" or "right")
	if not other or core.get_item_group(core.get_node(other).name, "double_chest") == 0 then
		return { { inv = inv_at(pos), list = "main" } }
	end
	return {
		{ inv = inv_at(is_left and pos or other), list = "main" },
		{ inv = inv_at(is_left and other or pos), list = "main" },
	}
end
vanilla[5] = items.from_inventory({
	targets = halves, sources = halves,
	identity = function(pos)
		local node = core.get_node(pos)
		if core.get_item_group(node.name, "container") == 6 then
			pos = mcl_util.get_double_container_neighbor_pos(pos, node.param2, "right") or pos
		end
		return core.pos_to_string(pos)
	end,
	changed = function(pos)
		compat.container_changed(pos)
		local node = core.get_node(pos)
		local is_left = core.get_item_group(node.name, "container") == 5
		compat.container_changed(
			mcl_util.get_double_container_neighbor_pos(pos, node.param2, is_left and "left" or "right"))
	end,
})
vanilla[6] = vanilla[5]

items.register_fallback(function(node)
	return vanilla[core.get_item_group(node.name, "container")]
end)

---------------------------------------------------------------------- fluids

local S = core.get_translator("classic_lib")
fluids.register("water", {
	description = S("Water"), texture = "default_water_source_animated.png",
	source = names.water_source, also_from = { names.river_water_source }, bucket = names.bucket_water,
})
fluids.register("lava", {
	description = S("Lava"), texture = "default_lava_source_animated.png",
	source = names.lava_source, also_from = { names.nether_lava_source }, bucket = names.bucket_lava,
})

-------------------------------------------------------------- animated chests

-- The lid is an entity of mcl_chests. It is recreated by an LBM of that mod for
-- every node in the group chest_entity, which reads the _chest_entity_* fields.
local animated = core.settings:get_bool("animated_chests") ~= false
local CHEST_BOX = { type = "fixed", fixed = { -0.4375, -0.5, -0.4375, 0.4375, 0.375, 0.4375 } }

local function find_lid(pos)
	for _, obj in ipairs(core.get_objects_inside_radius(pos, 0.1)) do
		local entity = obj:get_luaentity()
		if entity and entity.name == "mcl_chests:chest" then return entity end
	end
end

local function ensure_lid(pos)
	if not animated then return nil end
	local node, lid = core.get_node(pos), find_lid(pos)
	if lid then
		if lid.node_name == node.name then return lid end
		lid.object:remove() -- of the chest that was here before
	end
	local def = core.registered_nodes[node.name]
	if not def or not def._chest_entity_textures then return nil end
	local obj = core.add_entity(pos, "mcl_chests:chest", core.serialize({
		pos, node.name, def._chest_entity_textures, core.facedir_to_dir(node.param2), false,
		def._chest_entity_sound, def._chest_entity_mesh, def._chest_entity_animation_type, node.param2,
		"###mcl_chests:chest###",
	}))
	return obj and obj:get_luaentity()
end

compat.ensure_chest_lid = ensure_lid

-- For chests that do not all look the same. Goes away with the lid, so it has
-- to be repeated when the area loads.
function compat.set_chest_texture(pos, texture)
	local lid = ensure_lid(pos)
	if not lid then return end
	lid._texture_list = { default = { texture } }
	lid.object:set_properties({ textures = { texture } })
end

--[[ A one-block chest with the game's animated lid. As in Mineclonia there are
two nodes: `name`, with a model for the inventory, which turns itself into
<name>_placed, whose model is the lid entity.
def: description, longdesc, usagehelp, tooltip, sounds, hardness
  texture         in the layout of mcl_chests_normal.png
  model           optional; name of an .obj and a .b3d made like the game's
  groups          for the placed node, besides the usual ones
  blast           optional; blast resistance
  on_place(pos, player, stack)   optional; after a player placed it
  placed          more fields for the placed node ]]
function compat.register_chest(name, def)
	local placed = name .. "_placed"
	-- ":mod:name" is how one mod registers a node for another.
	local public = name:gsub("^:", "")
	local public_placed = public .. "_placed"
	local model = def.model or "mcl_chests_chest"
	local shared = {
		description = def.description,
		_tt_help = def.tooltip,
		_doc_items_longdesc = def.longdesc,
		_doc_items_usagehelp = def.usagehelp,
		paramtype = "light",
		paramtype2 = "facedir",
		is_ground_content = false,
		sounds = def.sounds,
		_mcl_hardness = def.hardness,
		_mcl_blast_resistance = def.blast or def.hardness,
	}

	local item = table.copy(shared)
	item.drawtype, item.mesh, item.tiles = "mesh", model .. ".obj", { def.texture }
	item.groups = { deco_block = 1 }
	item.on_construct = function(pos)
		core.set_node(pos, { name = public_placed, param2 = core.get_node(pos).param2 })
	end
	item.after_place_node = def.on_place
	core.register_node(name, item)

	local node = table.copy(shared)
	node.drawtype = animated and "nodebox" or "mesh"
	node.mesh = not animated and model .. ".obj" or nil
	node.node_box = animated and CHEST_BOX or nil
	node.collision_box, node.selection_box = CHEST_BOX, CHEST_BOX
	node.tiles = { animated and "blank.png^[resize:16x16" or def.texture }
	node.use_texture_alpha = "clip"
	node.drop = public
	node.on_construct = ensure_lid
	node.on_rotate = false
	node._doc_items_create_entry = false
	node._mcl_baseitem = public
	node._chest_entity_textures = { default = { def.texture } }
	node._chest_entity_sound = "default_chest"
	node._chest_entity_mesh = model
	node._chest_entity_animation_type = "chest"
	node.groups = table.copy(def.groups)
	for group, value in pairs({ handy = 1, container = 2, chest_entity = 1, deco_block = 1, unmovable_by_piston = 1,
			not_in_creative_inventory = 1, piglin_protected = 1, pathfinder_partial = 2 }) do
		node.groups[group] = node.groups[group] or value
	end
	for field, value in pairs(def.placed or {}) do node[field] = value end
	core.register_node(placed, node)
end

-- Like the game's chests, ours stay shut under a solid block.
function compat.chest_is_blocked(pos)
	local def = core.registered_nodes[core.get_node(vector.offset(pos, 0, 1, 0)).name]
	return not def or def.groups.opaque == 1
end

local open_chests = {} -- player name -> position

function compat.close_chest(player)
	local name = player:get_player_name()
	local pos = open_chests[name]
	open_chests[name] = nil
	local lid = pos and find_lid(pos)
	if lid then lid:close(name) end
end

function compat.open_chest(pos, player)
	compat.close_chest(player)
	open_chests[player:get_player_name()] = pos
	local lid = ensure_lid(pos)
	if lid then lid:open(player:get_player_name()) end
end

core.register_on_leaveplayer(compat.close_chest)
core.register_on_player_receive_fields(function(player, _, fields)
	if fields.quit then compat.close_chest(player) end
end)

------------------------------------------------------------------------ ores

-- Mineclonia has two map generators, with separate ore systems: the engine's,
-- through core.register_ore, and one written in Lua, which runs in other
-- threads and only sees scripts and core.ipc_* data.
local STONES = { "mcl_core:stone", "mcl_core:diorite", "mcl_core:andesite", "mcl_core:granite" }
local DEEP_STONES = { "mcl_deepslate:deepslate", "mcl_deepslate:tuff" }
local our_ores = {}
local levelgen_ores = {}

local script_added = false
local function add_levelgen_script()
	if script_added then return end
	script_added = true
	mcl_levelgen.register_levelgen_script(core.get_modpath("classic_lib") .. "/compat_levelgen.lua")
end

--[[ def: name             unique id, "modname:ore"
          stone, deepslate nodes to place in each kind of rock
          y_min, y_max     world heights
          veins_per_chunk  average per 16x16 column over the whole range
          vein_size        most nodes in a vein ]]
function compat.register_ore(def)
	our_ores[def.stone], our_ores[def.deepslate] = def.stone, def.stone
	assert(def.y_min < def.y_max and def.veins_per_chunk > 0 and def.vein_size > 0)
	if mcl_vars.superflat then return end

	if mcl_levelgen.levelgen_enabled then
		levelgen_ores[#levelgen_ores + 1] = {
			name = def.name, stone = def.stone, deepslate = def.deepslate,
			-- A vein of the same "size" is smaller there. Measured with the terrain
			-- tests, so that both generators give about as much ore.
			count = def.veins_per_chunk, size = math.floor(def.vein_size * 1.2 + 1.5),
			-- Heights in the Lua generator start at -64, as in Minecraft.
			y_min = def.y_min - mcl_vars.mg_overworld_min - 64,
			y_max = def.y_max - mcl_vars.mg_overworld_min - 64,
		}
		core.ipc_set("classic_lib:ores", levelgen_ores)
		add_levelgen_script()
		return
	end

	for node, rocks in pairs({ [def.stone] = STONES, [def.deepslate] = DEEP_STONES }) do
		core.register_ore({
			ore_type = "scatter",
			ore = node,
			wherein = rocks,
			clust_scarcity = math.floor(256 * (def.y_max - def.y_min + 1) / def.veins_per_chunk),
			clust_num_ores = def.vein_size,
			clust_size = math.max(2, math.ceil((def.vein_size * 1.5) ^ (1 / 3))),
			y_min = def.y_min,
			y_max = def.y_max,
		})
	end
end

-- Every ore there is, whoever made it: names, a list, and of, which gives the kind
-- of each as the name of its block in stone. Call after all mods have loaded.
local ore_kinds
function compat.ore_kinds()
	if ore_kinds then return ore_kinds end
	ore_kinds = { names = {}, of = {
		["mcl_nether:quartz_ore"] = "mcl_nether:quartz_ore", ["mcl_nether:ancient_debris"] = "mcl_nether:ancient_debris",
		["mcl_blackstone:nether_gold"] = "mcl_blackstone:nether_gold",
	} }
	for name, kind in pairs(our_ores) do ore_kinds.of[name] = kind end
	-- The game calls them mcl_core:stone_with_iron, mcl_deepslate:deepslate_with_iron,
	-- and stone_with_redstone_lit for one that glows.
	local in_stone = {}
	for name in pairs(core.registered_nodes) do
		local metal = name:match(":stone_with_(.+)$")
		if metal then in_stone[metal] = name end
	end
	for name in pairs(core.registered_nodes) do
		local metal = name:match(":stone_with_(.+)$") or name:match(":deepslate_with_(.+)$")
		if metal then ore_kinds.of[name] = in_stone[(metal:gsub("_lit$", ""))] or name end
	end
	for name in pairs(ore_kinds.of) do ore_kinds.names[#ore_kinds.names + 1] = name end
	return ore_kinds
end

-- Node fields that every ore shares. level: 3 needs stone, 4 needs iron.
function compat.ore_fields(rock, overlay, level, drop, smelts_to)
	local tiles = {}
	for i, tile in ipairs(compat.textures[rock]) do tiles[i] = tile .. "^" .. overlay end
	return {
		tiles = tiles,
		groups = { pickaxey = level, building_block = 1, material_stone = 1, blast_furnace_smeltable = smelts_to and 1 },
		is_ground_content = true,
		drop = drop,
		sounds = compat.sounds.stone(),
		_mcl_blast_resistance = 3,
		_mcl_hardness = rock == "deepslate" and 4.5 or 3,
		_mcl_silk_touch_drop = true,
		_mcl_fortune_drop = mcl_core.fortune_drop_ore,
		_mcl_cooking_output = smelts_to,
	}
end

----------------------------------------------------------------------- trees

local levelgen_trees = {}
local NONE = { "bark", "stripped", "stripped_bark", "fence", "fence_gate", "door", "trapdoor", "sign",
	"hanging_sign", "pressure_plate", "button", "boat", "chest_boat", "shelf" }

--[[ A new kind of tree. Its nodes are called mcl_trees:<part>_<id>, as the
game's saplings only grow under that name. Call while the owner mod loads.
def: id, title        "rubber", "Rubber"
     textures         prefix; <prefix>_log.png, _log_top, _planks, _leaves, _sapling
     schematics       list of .mts files, odd in width, with the trunk in the middle
     one_in           one try for this many 16x16 columns of forest or swamp
     height           free space needed above the ground
returns names of the nodes: log, planks, leaves, sapling ]]
function compat.register_tree(def)
	local id, prefix = def.id, def.textures
	local wood = {
		readable_name = def.title,
		tree_schems = {},
		tree = { tiles = { prefix .. "_log_top.png", prefix .. "_log_top.png", prefix .. "_log.png" } },
		wood = { tiles = { prefix .. "_planks.png" } },
		-- The game tints leaves by biome; ours have a colour of their own.
		leaves = { tiles = { prefix .. "_leaves.png" }, paramtype2 = "none", palette = "" },
		sapling = {
			tiles = { prefix .. "_sapling.png" },
			inventory_image = prefix .. "_sapling.png", wield_image = prefix .. "_sapling.png",
		},
		potted_sapling = { image = prefix .. "_sapling.png" },
	}
	for _, part in ipairs(NONE) do wood[part] = false end
	for i, file in ipairs(def.schematics) do wood.tree_schems[i] = { file = file } end
	mcl_trees.register_wood(id, wood)

	local nodes = {
		log = "mcl_trees:tree_" .. id, planks = "mcl_trees:wood_" .. id,
		leaves = "mcl_trees:leaves_" .. id, sapling = "mcl_trees:sapling_" .. id,
	}
	for part, name in pairs(nodes) do names[id .. "_" .. part] = name end
	if mcl_vars.superflat then return nodes end

	if mcl_levelgen.levelgen_enabled then
		local ids = {}
		for i, file in ipairs(def.schematics) do
			ids[i] = ("classic_lib:%s_%d"):format(id, i)
			mcl_levelgen.register_portable_schematic(ids[i], file, true)
		end
		levelgen_trees[#levelgen_trees + 1] = {
			name = "classic_lib:tree_" .. id, sapling = nodes.sapling,
			schematics = ids, one_in = def.one_in, height = def.height,
		}
		core.ipc_set("classic_lib:trees", levelgen_trees)
		add_levelgen_script()
		return nodes
	end

	for _, file in ipairs(def.schematics) do
		core.register_decoration({
			deco_type = "schematic",
			place_on = { "group:grass_block_no_snow", "mcl_core:dirt" },
			sidelen = 16,
			fill_ratio = 1 / (256 * def.one_in * #def.schematics),
			biomes = { "Forest", "FlowerForest", "BirchForest", "BirchForestM", "RoofedForest", "Swampland",
				"Swampland_shore" },
			y_min = 1,
			y_max = mcl_vars.mg_overworld_max,
			schematic = file,
			flags = "place_center_x, place_center_z",
			rotation = "random",
		})
	end
	return nodes
end

-- Trunk with something on one of its faces, such as a spot of resin. The caller
-- adds the rest. It counts as a log of the tree for the leaves around it.
function compat.trunk_fields(id, prefix, overlay)
	local side, top = prefix .. "_log.png", prefix .. "_log_top.png"
	return {
		tiles = { top, top, side, side, side, side .. "^" .. overlay },
		paramtype2 = "facedir",
		drop = "mcl_trees:tree_" .. id,
		groups = {
			handy = 1, axey = 1, tree = 1, material_wood = 1, flammable = 2, fire_encouragement = 5,
			fire_flammability = 5, not_in_creative_inventory = 1,
		},
		sounds = compat.sounds.wood(),
		_mcl_blast_resistance = 2,
		_mcl_hardness = 2,
		_mcl_silk_touch_drop = { "mcl_trees:tree_" .. id },
	}
end

------------------------------------------------------------- tools and armor

--[[ A single piece of armor.
def: description, tooltip, longdesc, element ("head", "torso", "legs" or "feet"),
  groups, points, uses, repair (item), image, texture (worn on the skin),
  sound (a material of the game's armor)
Without uses it is something to wear that no blow ever wears down. Its points, if
any, only fill the armor bar on the screen: protecting is up to its mod. ]]
function compat.register_armor_piece(name, def)
	local groups = table.copy(def.groups)
	groups.armor, groups["armor_" .. def.element] = 1, 1
	groups.mcl_armor_points = def.points
	if def.uses then
		groups.combat_armor, groups["combat_armor_" .. def.element] = 1, 1
		groups.mcl_armor_uses, groups.enchantability = def.uses, 9
	else
		groups.non_combat_armor, groups.disable_repair = 1, 1
	end
	local sound = def.sound or "leather"
	core.register_tool(name, {
		description = def.description,
		_tt_help = def.tooltip,
		_doc_items_longdesc = def.longdesc,
		_doc_items_usagehelp = mcl_armor.usage,
		inventory_image = def.image,
		groups = groups,
		sounds = { _mcl_armor_equip = "mcl_armor_equip_" .. sound, _mcl_armor_unequip = "mcl_armor_unequip_" .. sound },
		on_place = mcl_armor.equip_on_use,
		on_secondary_use = mcl_armor.equip_on_use,
		_repair_material = def.repair,
		_mcl_armor_element = def.element,
		_mcl_armor_texture = def.texture,
	})
end

-- Fields of a tool that digs. digs: { pickaxe = level, ... } in the game's terms: 4
-- is iron, 5 is diamond; axes, shovels and swords have only level 1.
function compat.digging_fields(digs, speed)
	local groups = {}
	for kind, level in pairs(digs) do
		-- The game asks for the uses, but whoever has after_use wears as they like.
		groups[({ pickaxe = "pickaxey", shovel = "shovely", axe = "axey", sword = "swordy" })[kind]] =
			{ speed = speed, level = level, uses = 1000 }
	end
	return { _mcl_diggroups = groups, _mcl_toollike_wield = true, wield_scale = compat.tool_wield_scale }
end

-- Uses an item as an axe on a block, which strips logs. Returns whether it did.
function compat.use_axe(player, pointed)
	local before = core.get_node(pointed.under).name
	mcl_tools.tool_place_funcs.axe(ItemStack("mcl_tools:axe_iron"), player, pointed)
	return core.get_node(pointed.under).name ~= before
end

-- The pieces a player wears that are in this group: { slot = stack }.
function compat.worn(player, group)
	local inv, found = player:get_inventory(), {}
	for _, element in pairs(mcl_armor.elements) do
		local stack = inv:get_stack("armor", element.index)
		if core.get_item_group(stack:get_name(), group) > 0 then found[element.index] = stack end
	end
	return found
end

-- Puts a piece found by compat.worn back after a change.
function compat.put_worn(player, slot, stack)
	local inv = player:get_inventory()
	local before = inv:get_stack("armor", slot):get_name()
	inv:set_stack("armor", slot, stack)
	-- The look and the armor bar go by name.
	if stack:get_name() ~= before then mcl_armor.update(player) end
end

-- Does the use button raise a shield, whatever is in the main hand?
function compat.has_shield_ready(player)
	return mcl_shields.wielding_shield(player, 1) and true or false
end

-- Wears down a piece found by compat.worn.
function compat.wear_down(player, slot, stack, uses)
	mcl_armor.use_durability(player, player:get_inventory(), slot, stack, uses)
	if stack:is_empty() then mcl_armor.update(player) end
end

--[[ Tools and armor with the strength of iron. Items are called <owner
mod>:pick_<id>, :helmet_<id> and so on; textures <owner mod>_pick_<id>.png,
_inv_helmet_<id>.png and _helmet_<id>.png. Call while the owner mod loads.
def: id, material, tool_uses, armor_durability, descriptions { pick = ... } ]]
function compat.register_iron_like_gear(def)
	local modname, text = core.get_current_modname(), def.descriptions
	local tools = {}
	for tool, stats in pairs({
		pick = { 0.83333333, 4 }, shovel = { 1, 4 }, sword = { 0.625, 6 }, axe = { 1.11111111, 9 },
		hoe = { 0.33333333, 1 },
	}) do
		tools[tool] = {
			description = text[tool],
			inventory_image = ("%s_%s_%s.png"):format(modname, tool, def.id),
			tool_capabilities = { full_punch_interval = stats[1], damage_groups = { fleshy = stats[2] } },
		}
	end
	mcl_tools.register_set(def.id, {
		craftable = true, material = def.material, uses = def.tool_uses, level = 4, speed = 6, max_drop_level = 4,
		groups = { dig_speed_class = 4, enchantability = 14 },
	}, tools)

	mcl_armor.register_set({
		name = def.id,
		descriptions = { head = text.helmet, torso = text.chestplate, legs = text.leggings, feet = text.boots },
		durability = def.armor_durability,
		enchantability = 9,
		points = { head = 2, torso = 6, legs = 5, feet = 2 },
		craft_material = def.material,
		sound_equip = "mcl_armor_equip_iron",
		sound_unequip = "mcl_armor_unequip_iron",
	})
end
