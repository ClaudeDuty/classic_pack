-- Spot Loader and Chunk Loader: keep an area working while nobody is near.
--
-- What each loader does is kept in mod storage, not in the block, because the
-- areas have to be loaded again before any block can say so.
local S = core.get_translator("ender_links")
local lib = classic_lib
local logic = dofile(core.get_modpath("ender_links") .. "/logic/loaders.lua")
local compat, window, names, F = lib.compat, lib.window, lib.compat.names, core.formspec_escape
local storage = core.get_mod_storage()
local SPOT, CHUNK = "ender_links:spot_loader", "ender_links:chunk_loader"

local function limit(name, default) return tonumber(core.settings:get("ender_links_" .. name)) or default end
local loaders = {
	limits = { player = limit("max_blocks_per_player", 27), total = limit("max_blocks_total", 200) },
	when_offline = core.settings:get_bool("ender_links_load_when_owner_offline", true),
	enabled = core.settings:get_bool("ender_links_enable_chunk_loader", true),
}
ender_links.loaders = loaders

-- Transient, as the list below is what counts. The engine's own limit of 16 is for
-- mods without one, so ours goes past it.
local function corner(block) return vector.multiply(block, logic.SIZE) end
local book = logic.new(loaders.limits,
	function(block) core.forceload_block(corner(block), true, -1) end,
	function(block) core.forceload_free_block(corner(block), true) end)

function loaders.used(owner) return book:used(owner) end

-------------------------------------------------------------------- records

--[[ position as text -> {
  pos, name    of the block; `name` is without _active
  owner        whose limit counts
  on           what the owner wants
  area         number in logic.AREAS
  redstone     whether a signal turns it off
  powered      whether there is one
  waiting      "player" or "total": on, but this limit is in the way (not saved) } ]]
local records = core.deserialize(storage:get_string("loaders"), true) or {}
local changed = lib.saver(function()
	local saved = {}
	for id, rec in pairs(records) do
		saved[id] = table.copy(rec)
		saved[id].waiting = nil
	end
	storage:set_string("loaders", core.serialize(saved))
end)

local function base_name(name) return (name:gsub("_active$", "")) end
local function is_loader(name) return core.get_item_group(name, "classic_loader") > 0 end
local function area_of(rec) return rec.name == SPOT and logic.SPOT or logic.AREAS[rec.area] or logic.AREAS[1] end

local function record_at(pos)
	local id = core.pos_to_string(pos)
	if not records[id] then
		records[id] = {
			pos = vector.copy(pos), name = base_name(core.get_node(pos).name), area = 1, on = false,
			owner = core.get_meta(pos):get_string("owner"),
		}
		changed("all")
	end
	return records[id], id
end

local form -- the windows of both blocks, further down
local forms = {}
local online = {}

-- The block glows while it works. If it is not loaded, the LBM does this later.
local function show_state(id, rec)
	local node = core.get_node_or_nil(rec.pos)
	if not node or not is_loader(node.name) then return end
	local name = rec.name .. (book:holds(id) and "_active" or "")
	if node.name ~= name then core.swap_node(rec.pos, { name = name, param1 = node.param1, param2 = node.param2 }) end
	form.refresh(rec.pos)
end

local function wants(rec)
	return loaders.enabled and rec.on and not (rec.redstone and rec.powered)
		and (loaders.when_offline or online[rec.owner] == true)
end

local function apply(id, rec)
	local ok, why = book:set(id, rec.owner, wants(rec) and logic.blocks(logic.block_of(rec.pos), area_of(rec)) or {})
	rec.waiting = not ok and why or nil
	show_state(id, rec)
	return ok, why
end

-- Loaders that wait for a free place, always in the same order.
local function retry()
	local waiting = {}
	for id, rec in pairs(records) do
		if rec.waiting then waiting[#waiting + 1] = id end
	end
	table.sort(waiting)
	for _, id in ipairs(waiting) do apply(id, records[id]) end
end

-- Brings one loader up to date with its record, and those that waited for it.
local function refresh(id)
	local ok, why = apply(id, records[id])
	retry()
	return ok, why
end

local function forget(id)
	if not records[id] then return end
	book:set(id, records[id].owner, {})
	records[id] = nil
	changed("all")
	retry()
end

-- Sets one thing. If a limit is in the way, everything stays as it was.
local function change(id, field, value)
	local rec = records[id]
	local before = rec[field]
	rec[field] = value
	local ok, why = refresh(id)
	if not ok then
		rec[field] = before
		refresh(id)
	end
	changed("all")
	return ok, why
end

------------------------------------------------------------- owners, start

function loaders.refresh_owner(owner, is_online)
	online[owner] = is_online or nil
	if loaders.when_offline then return end
	for id, rec in pairs(records) do
		if rec.owner == owner then refresh(id) end
	end
end
core.register_on_joinplayer(function(player) loaders.refresh_owner(player:get_player_name(), true) end)
core.register_on_leaveplayer(function(player) loaders.refresh_owner(player:get_player_name(), false) end)

core.register_on_mods_loaded(function()
	local ids = {}
	for id in pairs(records) do ids[#ids + 1] = id end
	table.sort(ids)
	-- The engine takes orders only once the map is there.
	core.after(0, function()
		for _, id in ipairs(ids) do
			if records[id] then apply(id, records[id]) end
		end
	end)
end)

-- A loader may vanish without a word, for example when an old map is put back.
local function sweep()
	core.after(10, sweep)
	for id, rec in pairs(table.copy(records)) do
		local node = core.get_node_or_nil(rec.pos)
		if node and not is_loader(node.name) then forget(id) end
	end
end
core.after(10, sweep)

--------------------------------------------------------------------- window

local said = {} -- player name -> answer to the last button
core.register_on_leaveplayer(function(player) said[player:get_player_name()] = nil end)

local function refusal(rec, why)
	local count = #logic.blocks({ x = 0, y = 0, z = 0 }, area_of(rec))
	if why == "total" then return S("The server has no room for @1 more mapblocks.", count) end
	return S("Not possible: this needs @1 mapblocks, and each player may use @2.", count, loaders.limits.player)
end

local function status(rec, id)
	if not loaders.enabled then return S("Loaders are switched off on this server") end
	if book:holds(id) then return S("Working, even with nobody near") end
	if rec.waiting then return S("Waiting: no free mapblocks") end
	if rec.on and rec.redstone and rec.powered then return S("Stopped by a redstone signal") end
	return S("Off")
end

-- One without an owner, set by a command for example, is free for everybody.
local function may_set(rec, name)
	return rec.owner == name or rec.owner == "" or core.check_player_privs(name, { server = true })
end

local function size_text(area)
	local width, height = logic.extent(area)
	return width .. " × " .. height .. " × " .. width
end

local function build(pos, viewer)
	local rec, id = record_at(pos)
	local mine, payer = may_set(rec, viewer), rec.owner ~= "" and rec.owner or viewer
	local chunk = rec.name == CHUNK
	local height = chunk and 6.85 or 5.8
	local parts = {
		window.size(10.6, height),
		window.label(0.375, 0.45, chunk and S("Chunk Loader") or S("Spot Loader")),
		window.label(0.375, 1.05, status(rec, id)),
	}
	local function add(...) parts[#parts + 1] = ("button[%s,%s;%s,0.85;%s;%s]"):format(...) end
	local y = 1.5
	if mine then
		add(0.375, y, 4.8, "switch", F(rec.on and S("Turn off") or S("Turn on")))
		add(5.425, y, 4.8, "redstone", F(rec.redstone and S("Redstone: turns it off") or S("Redstone: ignored")))
	else
		parts[#parts + 1] = window.label(0.375, y + 0.4, S("Only @1 can change this.", rec.owner))
	end
	if chunk then
		y = y + 1.4
		parts[#parts + 1] = window.label(0.375, y, S("Area in blocks: width × height × width"))
		for i, area in ipairs(logic.AREAS) do
			if mine then
				if i == rec.area then parts[#parts + 1] = ("style[area_%d;bgcolor=#5cc443]"):format(i) end
				add(0.375 + (i - 1) * 3.3, y + 0.25, 3.25, "area_" .. i, F(size_text(area)))
			elseif i == rec.area then
				parts[#parts + 1] = window.label(0.375, y + 0.65, size_text(area))
			end
		end
		y = y + 0.3
	else
		parts[#parts + 1] = window.label(0.375, y + 1.4, S("Area in blocks: @1", size_text(logic.SPOT)))
		y = y + 0.65
	end
	add(0.375, y + 1.1, 4.8, "outline", F(S("Show the outline")))
	parts[#parts + 1] = window.label(0.375, y + 2.45, S("@1 uses @2 of @3 mapblocks (16 × 16 × 16 blocks each).",
		payer, book:used(payer), loaders.limits.player))
	parts[#parts + 1] = window.label(0.375, y + 3, said[viewer]
		or S("Careful: a reactor in the area goes on heating up while nobody is near."))
	return table.concat(parts)
end

-- Draws the edges of the area for this player.
local SECONDS = 10
local function outline(rec, player)
	local low, high = logic.corners(rec.pos, area_of(rec))
	low, high = vector.offset(low, -0.5, -0.5, -0.5), vector.offset(high, 0.5, 0.5, 0.5)
	local viewer = player:get_player_name()
	local function edge(axis, from)
		local step = vector.new(0, 0, 0)
		step[axis] = 1
		for i = 0, high[axis] - low[axis] do
			core.add_particle({
				pos = vector.add(from, vector.multiply(step, i)), expirationtime = SECONDS, size = 5,
				texture = "ender_links_outline.png", glow = 14, playername = viewer,
			})
		end
	end
	for _, axis in ipairs({ "x", "y", "z" }) do
		local a, b = axis == "x" and "y" or "x", axis == "z" and "y" or "z"
		for _, first in ipairs({ low, high }) do
			for _, second in ipairs({ low, high }) do
				local from = vector.copy(low)
				from[a], from[b] = first[a], second[b]
				edge(axis, from)
			end
		end
	end
end

local function on_fields(pos, fields, player)
	local viewer = player:get_player_name()
	local rec, id = record_at(pos)
	said[viewer] = nil
	if fields.quit then return false end
	if fields.outline then
		outline(rec, player)
		core.close_formspec(viewer, rec.name)
		forms[rec.name].viewers[viewer] = nil
		return false
	end
	if not may_set(rec, viewer) or not window.may_change(pos, player) then return false end
	if rec.owner == "" then -- it belongs to whoever sets it up first
		rec.owner = viewer
		core.get_meta(pos):set_string("owner", viewer)
		changed("all")
	end
	local ok, why = true, nil
	local tried = table.copy(rec) -- what a refusal talks about
	if fields.switch then
		ok, why = change(id, "on", not rec.on)
	elseif fields.redstone then
		rec.powered = compat.is_powered(pos)
		ok, why = change(id, "redstone", not rec.redstone)
	else
		for i in ipairs(logic.AREAS) do
			if fields["area_" .. i] and rec.name == CHUNK then
				tried.area = i
				-- The choice counts against the limit also while it is off.
				if #logic.blocks({ x = 0, y = 0, z = 0 }, area_of(tried)) > loaders.limits.player then
					ok, why = nil, "player"
				else
					ok, why = change(id, "area", i)
				end
			end
		end
	end
	if not ok then said[viewer] = refusal(tried, why) end
	return true
end

------------------------------------------------------------------ the blocks

for _, name in ipairs({ SPOT, CHUNK }) do
	forms[name] = window.register(name, { build = build, on_fields = on_fields })
end
form = {
	refresh = function(pos) for _, one in pairs(forms) do one.refresh(pos) end end,
	close_at = function(pos) for _, one in pairs(forms) do one.close_at(pos) end end,
}

local function register(name, picture, def)
	for _, active in ipairs({ false, true }) do
		local tile = picture .. (active and "_active" or "") .. ".png"
		core.register_node(name .. (active and "_active" or ""), {
			description = def.description,
			_tt_help = def.tooltip,
			_doc_items_create_entry = not active,
			_doc_items_longdesc = def.longdesc,
			_doc_items_usagehelp = S("Place it, and it works at once. Its window turns it on and off, shows the outline "
				.. "of the area and says how much of your limit is in use. Only its owner can change it."),
			tiles = { tile },
			light_source = active and 7 or 0,
			is_ground_content = false,
			drop = name,
			groups = {
				pickaxey = 1, deco_block = 1, classic_wrench = 1, classic_loader = 1, unmovable_by_piston = 1,
				not_in_creative_inventory = active and 1 or nil,
			},
			sounds = compat.sounds.stone(),
			_mcl_hardness = 5,
			_mcl_blast_resistance = 1200,

			after_place_node = function(pos, player)
				local owner = player and player:is_player() and player:get_player_name() or ""
				core.get_meta(pos):set_string("owner", owner)
				local rec, id = record_at(pos)
				rec.owner = owner
				local ok, why = change(id, "on", true)
				if not ok and owner ~= "" then core.chat_send_player(owner, refusal(rec, why)) end
			end,
			on_destruct = function(pos)
				form.close_at(pos)
				forget(core.pos_to_string(pos))
			end,
			on_rightclick = function(pos, _, player, stack)
				if player and player:is_player() then
					said[player:get_player_name()] = nil
					forms[name].show(pos, player)
				end
				return stack
			end,
			_mcl_redstone = compat.redstone_input(function(pos, powered)
				local rec, id = record_at(pos)
				if (rec.powered or false) == powered then return end
				rec.powered = powered
				changed("all")
				if rec.redstone then refresh(id) end
			end),
			_classic_on_wrench_take = function() return ItemStack(name) end,
		})
	end
end

register(SPOT, "ender_links_spot_loader", {
	description = S("Spot Loader"),
	tooltip = S("Keeps the 16 × 16 × 16 blocks around it working"),
	longdesc = S("Keeps its own mapblock active while nobody is near, so that machines, furnaces and crops there go on. "
		.. "A mapblock is a cube of 16 blocks that always starts at multiples of 16. It needs no energy."),
})
register(CHUNK, "ender_links_chunk_loader", {
	description = S("Chunk Loader"),
	tooltip = S("Keeps a whole base working, up to 80 × 48 × 80 blocks"),
	longdesc = S("Keeps a larger area active while nobody is near, so that machines, furnaces and crops there go on. "
		.. "You choose the size. It needs no energy."),
})

core.register_lbm({
	label = "State of loaders",
	name = "ender_links:loaders",
	nodenames = { "group:classic_loader" },
	run_at_every_load = true,
	action = function(pos)
		local rec, id = record_at(pos)
		show_state(id, rec)
	end,
})

if loaders.enabled then
	local iron, red, gold, obsidian = names.iron_ingot, names.redstone, names.gold_ingot, names.obsidian
	core.register_craft({
		output = SPOT,
		recipe = { { red, iron, red }, { iron, names.ender_pearl, iron }, { red, iron, red } },
	})
	core.register_craft({
		output = CHUNK,
		recipe = { { obsidian, gold, obsidian }, { gold, names.ender_eye, gold }, { obsidian, gold, obsidian } },
	})
end
