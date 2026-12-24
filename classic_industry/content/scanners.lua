-- OD Scanner, which counts the ores around you, and OV Scanner, which lists them.
local S = core.get_translator("classic_industry")
local lib, item_power, balance = classic_lib, classic_industry.item_power, classic_industry.balance.scanners
local compat, names, CI = lib.compat, lib.compat.names, "classic_industry:"
local window = lib.window

-- What ores there are up to `reach` blocks around: a list of { name, count }, the
-- most first. An ore in deepslate counts as the one in stone.
function classic_industry.scan(pos, reach)
	pos = vector.round(pos)
	local kinds, counts, found = compat.ore_kinds(), {}, {}
	local places = core.find_nodes_in_area(vector.offset(pos, -reach, -reach, -reach),
		vector.offset(pos, reach, reach, reach), kinds.names, true)
	for name, at in pairs(places) do
		counts[kinds.of[name]] = (counts[kinds.of[name]] or 0) + #at
	end
	for name, count in pairs(counts) do
		if count > 0 then found[#found + 1] = { name = name, count = count } end
	end
	table.sort(found, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.name < b.name
	end)
	return found
end

local COLUMNS = 6
local function show_list(player, found, reach)
	local rows = math.max(1, math.ceil(#found / COLUMNS))
	local spec = window.size(COLUMNS * 1.25 + 0.5, rows * 1.25 + 1.2)
		.. window.label(0.375, 0.45, S("Ores up to @1 blocks away", reach))
	if #found == 0 then spec = spec .. window.label(0.375, 1.3, S("Nothing but rock")) end
	for i, ore in ipairs(found) do
		local x, y = 0.375 + (i - 1) % COLUMNS * 1.25, 0.9 + math.floor((i - 1) / COLUMNS) * 1.25
		spec = spec .. ("item_image[%f,%f;1,1;%s %d]"):format(x, y, ore.name, ore.count)
			.. ("tooltip[%f,%f;1,1;%s]"):format(x, y,
				core.formspec_escape(ItemStack(ore.name):get_short_description() .. ": " .. ore.count))
	end
	window.show(player, CI .. "ov_scanner", spec)
end

local function show_count(player, found)
	local count = 0
	for _, ore in ipairs(found) do count = count + ore.count end
	compat.notice(player, S("Ores nearby: @1", count))
end

local function scanner(id, show, description, tooltip, help)
	local power = balance[id]
	local function use(stack, player)
		if not player or not player:is_player() then return stack end
		if compat.has_shield_ready(player) and not player:get_player_control().sneak then return stack end
		if not item_power.can_use(player, stack, power.use) then
			compat.notice(player, S("Not enough energy"))
			return stack
		end
		item_power.use(player, stack, power.use)
		core.sound_play(compat.sound_files.beep, { to_player = player:get_player_name(), gain = 0.4, pitch = 1.6 }, true)
		show(player, classic_industry.scan(player:get_pos(), power.reach), power.reach)
		return stack
	end
	core.register_tool(CI .. id, {
		description = description,
		_tt_help = tooltip .. "\n" .. item_power.tooltip(power),
		_doc_items_longdesc = help,
		_doc_items_usagehelp = S("Use it anywhere. Each reading takes @1 EU.", power.use),
		inventory_image = "classic_industry_" .. id .. ".png",
		groups = { tool = 1, disable_repair = 1 },
		_on_repair = function(stack) item_power.set(stack, 0) end,
		on_secondary_use = use,
		on_place = function(stack, player, pointed)
			return player and compat.call_on_rightclick(stack, player, pointed) or use(stack, player)
		end,
	})
	item_power.register(CI .. id, power)
end

scanner("od_scanner", show_count, S("OD Scanner"), S("Counts the ores up to @1 blocks away", balance.od_scanner.reach),
	S("Tells how many ores there are around you, even behind rock, but not which ones."))
scanner("ov_scanner", show_list, S("OV Scanner"), S("Lists the ores up to @1 blocks away", balance.ov_scanner.reach),
	S("Shows every kind of ore around you, even behind rock, and how much there is of it."))

local dust, cable = names.glowstone_dust, CI .. "insulated_copper_cable"
local circuit, better = CI .. "electronic_circuit", CI .. "advanced_circuit"
core.register_craft({
	output = item_power.empty_stack(CI .. "od_scanner"),
	recipe = { { "", dust, "" }, { circuit, CI .. "re_battery", circuit }, { cable, cable, cable } },
})
core.register_craft({
	output = item_power.empty_stack(CI .. "ov_scanner"),
	recipe = { { dust, CI .. "od_scanner", dust }, { better, CI .. "energy_crystal", better } },
})
