-- Adds one button to Mineclonia's survival inventory.
--
-- mcl_inventory can register whole tabs, but has no function to add a button to
-- the main one. Its tab list is public though, so the button is appended to
-- whatever the game builds. Nothing is copied and no slot moves, and the button
-- comes back by itself each time the game redraws the screen.
local S = core.get_translator("classic_fullbright")
local F = core.formspec_escape

local FIELD = "classic_fullbright_toggle"

local function button(player)
	local name = player:get_player_name()
	if not classic_fullbright.is_available(name) then return "" end
	local on = classic_fullbright.is_active(name)
	-- Free space above the offhand slot, beside the player preview.
	return ("image_button[5.375,2.875;1,1;%s;%s;]tooltip[%s;%s]"):format(
		on and "classic_fullbright_on.png" or "classic_fullbright_off.png",
		FIELD, FIELD, F(on and S("Fullbright: On") or S("Fullbright: Off")))
end

local function refresh(player)
	mcl_inventory.update_inventory_formspec(player)
end

core.register_on_mods_loaded(function()
	for _, tab in ipairs(mcl_inventory.registered_survival_inventory_tabs or {}) do
		if tab.id == "main" then
			local build = tab.build
			tab.build = function(player)
				return build(player) .. button(player)
			end
			classic_fullbright.refresh_button = refresh
			return
		end
	end
	core.log("warning", "[classic_fullbright] main inventory tab not found; only the command is available")
end)

core.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= "" or not fields[FIELD] then return end
	classic_fullbright.toggle(player)
	refresh(player)
end)
