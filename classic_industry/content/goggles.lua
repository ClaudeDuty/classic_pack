-- Night Vision Goggles: the personal light curve of Classic Fullbright, for energy.
local S = core.get_translator("classic_industry")
local lib, item_power, balance = classic_lib, classic_industry.item_power, classic_industry.balance.goggles
local compat, CI = lib.compat, "classic_industry:"

local NAME = CI .. "night_vision_goggles"
local PAY_EVERY = 1 -- seconds
local BRIGHT = {}
for i = 1, 16 do BRIGHT[i] = 255 end

compat.register_armor_piece(NAME, {
	description = S("Night Vision Goggles"), element = "head", groups = { classic_night_vision = 1 },
	tooltip = S("Night vision while worn") .. "\n" .. S("Uses @1 EU a second", balance.use) .. "\n"
		.. item_power.tooltip(balance),
	longdesc = S("Caves and nights look as bright as day, only for you. The dark is still there, and so is what "
		.. "lives in it."),
	image = "classic_industry_inv_night_vision_goggles.png", texture = "classic_industry_night_vision_goggles.png",
})
item_power.register(NAME, balance)
core.register_craft({
	output = item_power.empty_stack(NAME),
	recipe = {
		{ CI .. "rubber", CI .. "advanced_circuit", CI .. "rubber" },
		{ CI .. "reinforced_glass", CI .. "energy_crystal", CI .. "reinforced_glass" },
	},
})

-- Whether the game of this player can do it, or false and why not.
function classic_industry.can_see_in_the_dark(name)
	local needed = core.protocol_versions and core.protocol_versions["5.18.0"]
	local info = core.get_player_information(name)
	if needed and info and (info.protocol_version or 0) >= needed then return true end
	return false, S("The goggles need Luanti 5.18 or newer.")
end

local watchers = {} -- by player name: { can, on, unpaid, since }

local function is_bright(player)
	local lighting = player:get_lighting()
	local curve = lighting.static and lighting.static.light_curve
	return curve ~= nil and curve[1] == 255
end

local function set_bright(player, bright)
	player:set_lighting({ static = { light_curve = bright and BRIGHT or {} } })
end

local function switch(player, state, on)
	state.on, state.unpaid, state.since = on, 0, 0
	-- Classic Fullbright does the same on its own.
	local other = rawget(_G, "classic_fullbright")
	if on or not (other and other.is_active(player:get_player_name())) then set_bright(player, on) end
	core.sound_play(on and compat.sound_files.power_on or compat.sound_files.power_off,
		{ to_player = player:get_player_name(), gain = 0.3, pitch = 2 }, true)
end

-- One step for a player; also what the globalstep calls.
function classic_industry.night_vision(player, dtime)
	local name = player:get_player_name()
	local state, slot, stack = watchers[name], next(compat.worn(player, "classic_night_vision"))
	if not slot then
		if state and state.on then switch(player, state, false) end
		watchers[name] = nil
		return
	end
	if not state then
		local can, why = classic_industry.can_see_in_the_dark(name)
		state = { can = can, on = false }
		watchers[name] = state
		if not can then
			compat.notice(player, why)
		elseif item_power.get(stack) < balance.use then
			compat.notice(player, S("Not enough energy"))
		end
	end
	if not state.can then return end
	if not state.on then
		if item_power.get(stack) >= balance.use then switch(player, state, true) end
		return
	end

	if not core.is_creative_enabled(name) then state.unpaid = state.unpaid + balance.use * dtime end
	state.since = state.since + dtime
	if state.since < PAY_EVERY then return end
	local left = math.max(0, item_power.get(stack) - state.unpaid)
	if state.unpaid > 0 then
		item_power.set(stack, left)
		compat.put_worn(player, slot, stack)
	end
	state.since, state.unpaid = 0, 0
	if left <= 0 then
		switch(player, state, false)
		compat.notice(player, S("Not enough energy"))
	elseif not is_bright(player) then
		set_bright(player, true) -- another mod has set the light
	end
end

core.register_globalstep(function(dtime)
	for _, player in ipairs(core.get_connected_players()) do classic_industry.night_vision(player, dtime) end
end)
core.register_on_leaveplayer(function(player) watchers[player:get_player_name()] = nil end)
