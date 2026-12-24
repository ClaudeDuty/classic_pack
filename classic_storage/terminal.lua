-- The Storage Terminal: everything on the disks of its system in one list. The
-- Crafting Terminal is the same with a crafting grid.
--
-- The list is a real inventory of the player who looks at it, so items are taken
-- as from a chest. It only mirrors the disks: a stack leaves it only if the disks
-- still have the items, and that is checked and written in one go.
local S = core.get_translator("classic_storage")
local lib, disks, system = classic_lib, classic_storage.disks, classic_storage.system
local listing = dofile(core.get_modpath("classic_storage") .. "/logic/listing.lua")
local recipes = dofile(core.get_modpath("classic_storage") .. "/logic/recipe.lua")
local window, names, F = lib.window, lib.compat.names, core.formspec_escape
local textures = lib.compat.textures
local NAME, CRAFTING = "classic_storage:storage_terminal", "classic_storage:crafting_terminal"
local COLUMNS, ROWS = 9, 5
local PAGE = COLUMNS * ROWS
local MOST = 65535 -- a stack cannot show more

local terminal = {}
classic_storage.terminal = terminal

--[[ player name -> what this player looks at:
  search, page, inv    the list
  revision, header     what it was made from, and the words above it
  acted                did something since the window was drawn
  in_reach             set by whatever opens the window from elsewhere
  book                 looks at the recipe book, and will be back
  missing              how many ingredients the last recipe lacked ]]
local views = {}
local form

function terminal.is_at(pos)
	local node = core.get_node_or_nil(pos)
	return node ~= nil and (node.name == NAME or node.name == CRAFTING)
end

local function in_reach(pos, player)
	local view = views[player:get_player_name()]
	return (view and view.in_reach or window.in_reach)(pos, player)
end

---------------------------------------------------------------------- names

local titles = {} -- language -> item name -> what the player reads, lower case

local function title_in(language)
	titles[language] = titles[language] or {}
	local known = titles[language]
	return function(name)
		if not known[name] then
			local text = ItemStack(name):get_short_description()
			known[name] = core.strip_colors(core.get_translated_string(language, text)):lower()
		end
		return known[name]
	end
end

------------------------------------------------------------------- the list

-- Where this player looks at a terminal and may use it.
local function terminal_of(player)
	local pos = form.viewers[player:get_player_name()]
	if pos and terminal.is_at(pos) and in_reach(pos, player) and window.may_change(pos, player) then return pos end
end

-- The grid of three by three needs a player beside the block.
local function has_grid(pos, viewer)
	return core.get_node(pos).name == CRAFTING and not (views[viewer] and views[viewer].in_reach)
end

local function view_of(viewer)
	if views[viewer] then return views[viewer] end
	local view = { search = "", page = 1 }
	view.inv = core.create_detached_inventory("classic_storage:terminal_" .. viewer, {
		allow_put = function(_, list, _, stack, player)
			local pos = list == "store" and terminal_of(player)
			return pos and system.room(pos, stack) or 0
		end,
		-- The slot is only a door: what is put in goes to the disks at once.
		on_put = function(inv, list, index, stack, player)
			local left = system.insert(form.viewers[player:get_player_name()], stack)
			inv:set_stack(list, index, "")
			if not left:is_empty() then lib.items.give(player, left) end
			view.acted = true
		end,
		allow_move = function() return 0 end,
		allow_take = function(_, _, _, stack, player)
			local pos = terminal_of(player)
			if not pos then return 0 end
			return math.min(stack:get_count(), stack:get_stack_max(), system.count(pos, stack:get_name()))
		end,
		on_take = function(_, _, _, stack, player)
			local pos = form.viewers[player:get_player_name()]
			local taken = system.take(pos, stack:get_name(), stack:get_count())
			if taken ~= stack:get_count() then
				core.log("error", "[classic_storage] a terminal gave more than the disks had: " .. stack:to_string())
			end
			view.acted = true
		end,
	}, viewer)
	view.inv:set_size("items", PAGE)
	view.inv:set_size("store", 1)
	views[viewer] = view
	return view
end

core.register_on_leaveplayer(function(player)
	local viewer = player:get_player_name()
	if views[viewer] then core.remove_detached_inventory("classic_storage:terminal_" .. viewer) end
	views[viewer] = nil
end)

-- Reads the disks again. Sets the list, and the words above it.
local function read(pos, viewer)
	local view = view_of(viewer)
	local list, off, incomplete = system.disks(pos)
	local language = (core.get_player_information(viewer) or {}).lang_code or ""
	local found = listing.find(disks.logic.sum(list), title_in(language), view.search)
	view.pages = listing.pages(found, PAGE)
	view.page = math.max(1, math.min(view.pages, view.page))
	local stacks = {}
	for i = 1, PAGE do
		local entry = found[(view.page - 1) * PAGE + i]
		stacks[i] = entry and ItemStack({ name = entry.name, count = math.min(MOST, entry.count) }) or ItemStack("")
	end
	view.inv:set_list("items", stacks)

	local used, capacity = 0, 0
	for _, disk in ipairs(list) do used, capacity = used + disk.used, capacity + disk.capacity end
	view.header = #list == 0 and S("No disks. Put some into a Disk Drive that touches this block.")
		or S("@1 of @2 items", lib.thousands(used), lib.thousands(capacity))
	view.warning = off > 0 and S("Disk Drives switched off, too far away: @1", off)
		or incomplete and S("Part of the system is too far away.") or ""
	view.revision = disks.revision
end

--------------------------------------------------------------------- the grid

-- Everything in the grid goes back to the disks, and what they do not take, or if
-- `pos` is nil, to the player.
local function clear_grid(pos, player)
	local inv = player:get_inventory()
	for i, stack in ipairs(inv:get_list("craft") or {}) do
		if not stack:is_empty() then
			inv:set_stack("craft", i, "")
			if pos then stack = system.insert(pos, stack) end
			if not stack:is_empty() then lib.items.give(player, stack) end
		end
	end
end

-- Every ingredient that was used is replaced from the disks.
core.register_on_craft(function(_, player, old, inv)
	local viewer = player and player:is_player() and player:get_player_name()
	local view = viewer and views[viewer]
	if not view or view.book or not form.viewers[viewer] or not has_grid(form.viewers[viewer], viewer) then return end
	local pos = terminal_of(player)
	if not pos then return end
	for i, before in ipairs(old) do
		local now = inv:get_stack("craft", i)
		-- An empty bucket, for example, stays where the full one was.
		if system.accepts(before) and now:get_count() < before:get_count()
				and (now:is_empty() or now:get_name() == before:get_name())
				and system.take(pos, before:get_name(), 1) == 1 then
			before:set_count(now:get_count() + 1)
			inv:set_stack("craft", i, before)
			view.acted = true
		end
	end
end)

local function has_groups(name, groups)
	for _, group in ipairs(groups) do
		if core.get_item_group(name, group) == 0 then return false end
	end
	return true
end

-- Lays out a recipe with what is on the disks and what the player carries.
function terminal.fill(player, recipe)
	local viewer = player:get_player_name()
	local pos = terminal_of(player)
	if not pos or not has_grid(pos, viewer) then return end
	local view, inv = views[viewer], player:get_inventory()
	view.book = false
	clear_grid(pos, player)
	local counts = disks.logic.sum((system.disks(pos)))
	for _, stack in ipairs(inv:get_list("main")) do
		local name = stack:get_name()
		if name ~= "" then counts[name] = (counts[name] or 0) + stack:get_count() end
	end
	local slots, missing = recipes.choose(recipe.items, recipe.width, counts, has_groups)
	for slot, name in pairs(slots or {}) do
		if system.take(pos, name, 1) == 1 then
			inv:set_stack("craft", slot, name)
		else
			for i, stack in ipairs(inv:get_list("main")) do
				if stack:get_name() == name then
					inv:set_stack("craft", slot, stack:take_item(1))
					inv:set_stack("main", i, stack)
					break
				end
			end
		end
	end
	view.missing = missing
	form.show(pos, player)
end

lib.compat.add_recipe_button("classic_storage_craft", {
	label = S("Craft from storage"),
	shown = function(viewer)
		local view, pos = views[viewer], form.viewers[viewer]
		return view and view.book and pos and has_grid(pos, viewer)
	end,
	action = terminal.fill,
})

local function on_quit(player, formname, fields)
	local viewer = player:get_player_name()
	local pos, view = form.viewers[viewer], views[viewer]
	if not fields.quit or not pos or not view then return end
	if has_grid(pos, viewer) then clear_grid(terminal_of(player), player) end
	view.missing = nil
	if formname ~= NAME then -- closed the recipe book
		view.book = false
		form.viewers[viewer] = nil
	end
end
-- The newest callback runs first. The game empties the grid into the inventory when
-- a window closes, so this one has to be newer.
core.register_on_mods_loaded(function() core.register_on_player_receive_fields(on_quit) end)

--------------------------------------------------------------------- window

local function grid_beside(view)
	local x = 11.9
	return table.concat({
		window.label(x, 0.375, S("Crafting")),
		("button[%s,0.75;3.5,0.75;clear;%s]"):format(x, F(S("Clear grid"))),
		window.slots("current_player", "craft", x, 1.75, 3, 3),
		("image[%s,5.5;1,1.5;%s]"):format(x + 1.25, F(textures.crafting_arrow .. "^[transformR270")),
		window.slots("current_player", "craftpreview", x + 1.25, 7.2, 1, 1),
		("image_button[%s,7.2;1,1;%s;recipes;]tooltip[recipes;%s]"):format(x, textures.recipe_book, F(S("Recipe book"))),
		(view.missing or 0) > 0 and window.label(x, 8.6, S("Ingredients missing: @1", view.missing)) or "",
	})
end

form = window.register(NAME, {
	in_reach = in_reach,
	build = function(pos, viewer)
		read(pos, viewer)
		local view = views[viewer]
		view.shown, view.acted = view.header .. view.warning .. view.pages, false
		local list, grid = "detached:classic_storage:terminal_" .. viewer, has_grid(pos, viewer)
		return table.concat({
			window.with_inventory(grid and 15.8 or 11.75, 9.175),
			window.label(0.375, 0.375, grid and S("Crafting Terminal") or S("Storage Terminal")),
			window.label(5.2, 0.375, view.header),
			("field[0.375,0.75;4.6,0.75;search;;%s]field_close_on_enter[search;false]"):format(F(view.search)),
			("button[5.1,0.75;1.6,0.75;find;%s]"):format(F(S("Search"))),
			("button[8.4,0.75;0.8,0.75;back;<]button[10.55,0.75;0.8,0.75;next;>]"),
			window.label(9.4, 1.15, S("@1 / @2", view.page, view.pages)),
			window.slots(list, "items", 0.375, 1.75, COLUMNS, ROWS),
			window.label(0.375, 8.3, S("Store")),
			window.slots(list, "store", 1.6, 7.95, 1, 1),
			("tooltip[1.6,7.95;1,1;%s]"):format(F(S("Put items here, or shift-click them, to store them"))),
			window.label(2.95, 8.3, view.warning),
			grid and grid_beside(view) or "",
			("listring[%s;items]listring[current_player;main]listring[%s;store]"):format(list, list),
			grid and ("listring[current_player;craft]listring[%s;store]"):format(list) or "",
		})
	end,
	on_fields = function(pos, fields, player)
		local view = view_of(player:get_player_name())
		if fields.quit then return false end
		if fields.search and (fields.find or fields.key_enter_field == "search") then
			view.search, view.page = fields.search:sub(1, 60), 1
		elseif fields.back then
			view.page = view.page - 1
		elseif fields.next then
			view.page = view.page + 1
		elseif fields.clear and has_grid(pos, player:get_player_name()) then
			clear_grid(terminal_of(player), player)
			view.missing = nil
		elseif fields.recipes and has_grid(pos, player:get_player_name()) then
			view.book, view.acted = true, false -- or the terminal would be drawn over the book
			lib.compat.open_recipe_book(player)
			return false
		else
			return false
		end
		form.redraw(player:get_player_name())
		return false -- the others who look at this terminal keep their page
	end,
})

-- Twice a second at most, and only for those who look at one.
local function update_viewers()
	core.after(0.5, update_viewers)
	for viewer, pos in pairs(table.copy(form.viewers)) do
		local view = views[viewer]
		if terminal.is_at(pos) and view and view.revision ~= disks.revision then
			read(pos, viewer)
			-- Drawing the window again would undo what someone is typing, so the
			-- numbers wait until this player does something.
			if view.acted and view.shown ~= view.header .. view.warning .. view.pages then form.redraw(viewer) end
		end
	end
end
core.after(0.5, update_viewers)

-- in_reach(pos, player) is for windows that are opened from elsewhere, and says how
-- long they work.
function terminal.show(pos, player, reach)
	local view = view_of(player:get_player_name())
	view.in_reach, view.book, view.missing = reach, false, nil
	form.show(pos, player)
end

------------------------------------------------------------------ the blocks

local side = "classic_storage_casing.png"
local function register(name, fields)
	local def = system.fields({ pickaxey = 1, deco_block = 1, classic_wrench = 1, unmovable_by_piston = 1 })
	for group, value in pairs(fields.groups or {}) do def.groups[group] = value end
	fields.groups = nil
	for field, value in pairs({
		paramtype2 = "facedir",
		light_source = 5,
		sounds = lib.compat.sounds.metal(),
		_mcl_hardness = 3.5,
		_mcl_blast_resistance = 6,
		on_rotate = false,

		on_destruct = function(pos)
			for viewer, viewed in pairs(form.viewers) do
				local player = vector.equals(viewed, pos) and has_grid(pos, viewer) and core.get_player_by_name(viewer)
				if player then clear_grid(nil, player) end
			end
			form.close_at(pos)
			disks.touch()
		end,
		on_rightclick = function(pos, _, player, stack)
			if player and player:is_player() then terminal.show(pos, player) end
			return stack
		end,
	}) do
		def[field] = value
	end
	for field, value in pairs(fields) do def[field] = value end
	core.register_node(name, def)
end

register(NAME, {
	description = S("Storage Terminal"),
	_tt_help = S("Shows everything on the disks of its system"),
	_doc_items_longdesc = S("Lists the items on all disks it is joined to, with a search. "
		.. "Several players can use the same system at once."),
	_doc_items_usagehelp = S("Take items out of the list as from a chest. Shift-click your own to store them. "
		.. "Things that do not stack, or have a name or data of their own, belong in a chest."),
	tiles = { side, side, side, side, side, "classic_storage_terminal_front.png" },
})
register(CRAFTING, {
	description = S("Crafting Terminal"),
	_tt_help = S("Storage Terminal with a crafting grid that refills itself"),
	_doc_items_longdesc = S("Lists the items on all disks it is joined to, beside a 3×3 crafting grid. "
		.. "Ingredients that are used up are replaced from the disks."),
	_doc_items_usagehelp = S("Drag items from the list into the grid, or open the recipe book, pick a recipe and press "
		.. "“Craft from storage”. What is left in the grid goes back to the disks when you close the window."),
	-- The game only allows grids of three by three beside a block of this group.
	groups = { crafting_table = 1 },
	tiles = { "classic_storage_crafting_top.png", side, side, side, side, "classic_storage_crafting_front.png" },
})

local iron, glass, chorus = names.iron_ingot, names.glass, names.popped_chorus_fruit
core.register_craft({
	output = NAME,
	recipe = { { iron, glass, iron }, { glass, names.ender_pearl, glass }, { iron, names.quartz, iron } },
})
core.register_craft({ output = CRAFTING, recipe = { { chorus, names.crafting_table, chorus }, { "", NAME, "" } } })
