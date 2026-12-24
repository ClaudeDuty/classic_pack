-- Classic Fullbright: a personal light curve. Only what the player sees is
-- changed; node light stays the same, so mobs keep spawning in the dark.
local S = core.get_translator("classic_fullbright")

local REQUIRED_VERSION = "5.18.0"
local required_protocol = core.protocol_versions and core.protocol_versions[REQUIRED_VERSION]
local require_privilege = core.settings:get_bool("classic_fullbright_require_privilege", false)
local show_button = core.settings:get_bool("classic_fullbright_inventory_button", true)

local FULL_CURVE = {}
for i = 1, 16 do FULL_CURVE[i] = 255 end

classic_fullbright = {}

-- Player name -> true. Kept in memory only: everybody starts with it off.
local active = {}

if require_privilege then
	core.register_privilege("fullbright", {
		description = S("Can use fullbright"),
		give_to_admin = true,
	})
end

function classic_fullbright.is_active(name)
	return active[name] == true
end

-- Returns true, or false and the reason.
function classic_fullbright.is_available(name)
	if not required_protocol then
		return false, S("Fullbright needs Luanti 5.18 or newer on the server.")
	end
	local info = core.get_player_information(name)
	if not info or (info.protocol_version or 0) < required_protocol then
		return false, S("Fullbright needs Luanti 5.18 or newer. Please update your game.")
	end
	if require_privilege and not core.check_player_privs(name, { fullbright = true }) then
		return false, S("You need the \"fullbright\" privilege.")
	end
	return true
end

function classic_fullbright.set(player, enabled)
	local name = player:get_player_name()
	active[name] = enabled or nil
	-- An empty table restores the default curve. Fields that are left out, such
	-- as corner shading, keep their current value.
	player:set_lighting({ static = { light_curve = enabled and FULL_CURVE or {} } })
end

-- Returns success and a message for the player.
function classic_fullbright.toggle(player)
	local name = player:get_player_name()
	local enable = not active[name]
	if enable then
		local ok, reason = classic_fullbright.is_available(name)
		if not ok then return false, reason end
	end
	classic_fullbright.set(player, enable)
	return true, enable and S("Fullbright: On") or S("Fullbright: Off")
end

local command = {
	description = S("Turn fullbright on or off"),
	func = function(name)
		local player = core.get_player_by_name(name)
		if not player then return false, S("You must be in the game to use this command.") end
		local ok, message = classic_fullbright.toggle(player)
		if ok and classic_fullbright.refresh_button then
			classic_fullbright.refresh_button(player)
		end
		return ok, message
	end,
}
core.register_chatcommand("fullbright", command)
core.register_chatcommand("fb", command)

core.register_on_joinplayer(function(player)
	active[player:get_player_name()] = nil
end)

core.register_on_leaveplayer(function(player)
	active[player:get_player_name()] = nil
end)

if show_button and core.get_modpath("mcl_inventory") then
	dofile(core.get_modpath("classic_fullbright") .. "/inventory_button.lua")
end
if rawget(_G, "classic_lib") then
	dofile(core.get_modpath("classic_fullbright") .. "/options.lua")
	dofile(core.get_modpath("classic_fullbright") .. "/guide.lua")
end
