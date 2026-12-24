-- Pieces of windows that look like the game's own.
local S = core.get_translator("classic_lib")
local compat = classic_lib.compat

local window = {}
classic_lib.window = window

function window.label(x, y, text)
	return ("label[%s,%s;%s]"):format(x, y, core.formspec_escape(core.colorize(compat.label_color, text)))
end

function window.nodemeta(pos)
	return ("nodemeta:%d,%d,%d"):format(pos.x, pos.y, pos.z)
end

function window.slots(location, list, x, y, w, h, first)
	return compat.slot_background(x, y, w, h)
		.. ("list[%s;%s;%s,%s;%d,%d;%s]"):format(location, list, x, y, w, h, first or "")
end

function window.size(w, h)
	return ("formspec_version[4]size[%s,%s]"):format(w, h)
end

-- Starts a window of this width that ends with the player's own slots, whose title
-- is at height `y`. The height follows from that.
function window.with_inventory(width, y, x)
	x = x or 0.375
	return window.size(width, y + 5.725)
		.. window.label(x, y, S("Inventory"))
		.. window.slots("current_player", "main", x, y + 0.4, 9, 3, 9)
		.. window.slots("current_player", "main", x, y + 4.35, 9, 1)
end

-- Whether this player may change what is here; tells the protection mod if not.
function window.may_change(pos, player)
	local name = player:get_player_name()
	if core.is_protected(pos, name) then
		core.record_protection_violation(pos, name)
		return false
	end
	return true
end

-- Node fields that let anyone move items, except in protected areas.
function window.protected_slots()
	local function whole_stack(pos, _, _, stack, player)
		return window.may_change(pos, player) and stack:get_count() or 0
	end
	return {
		allow_metadata_inventory_put = whole_stack,
		allow_metadata_inventory_take = whole_stack,
		allow_metadata_inventory_move = function(pos, _, _, _, _, count, player)
			return window.may_change(pos, player) and count or 0
		end,
	}
end

window.REACH = 10 -- how far from a block its window still works
local forms = {}
function window.in_reach(pos, player) return vector.distance(pos, player:get_pos()) <= window.REACH end

-- Opens a window that needs no redrawing. Use this instead of the engine's
-- function, so that no block draws its own window over it a moment later.
function window.show(player, formname, spec)
	window.forget(player)
	core.show_formspec(player:get_player_name(), formname, spec)
end

-- This player no longer looks at the window of any block.
function window.forget(player)
	for _, found in pairs(forms) do found.viewers[player:get_player_name()] = nil end
end

--[[ A window that belongs to a block and is drawn again when the block changes.
def:
  build(pos, viewer)             formspec for the player of this name, or nil if
                                 there is none any more
  on_fields(pos, fields, player) optional; true if the window must be redrawn
  in_reach(pos, player)          optional; whether the window works from where the
                                 player is; if left out, within window.REACH
returns show(pos, player), refresh(pos), close_at(pos), redraw(viewer) and
viewers, which has the position each player looks at ]]
function window.register(name, def)
	local viewers = {}
	local form = { viewers = viewers }
	forms[name] = { def = def, form = form, viewers = viewers }

	function form.show(pos, player)
		window.show(player, name, def.build(pos, player:get_player_name()))
		viewers[player:get_player_name()] = vector.copy(pos)
	end
	function form.redraw(viewer)
		local spec = def.build(viewers[viewer], viewer)
		if spec then core.show_formspec(viewer, name, spec) else viewers[viewer] = nil end
	end
	function form.refresh(pos)
		for viewer, viewed in pairs(viewers) do
			if vector.equals(viewed, pos) then form.redraw(viewer) end
		end
	end
	function form.close_at(pos)
		for viewer, viewed in pairs(viewers) do
			if vector.equals(viewed, pos) then
				viewers[viewer] = nil
				core.close_formspec(viewer, name)
			end
		end
	end
	return form
end

core.register_on_player_receive_fields(function(player, formname, fields)
	local found = forms[formname]
	if not found then return end
	local viewer = player:get_player_name()
	local pos = found.viewers[viewer]
	if pos and found.def.on_fields and (found.def.in_reach or window.in_reach)(pos, player)
			and found.def.on_fields(pos, fields, player) then
		found.form.refresh(pos)
	end
	if fields.quit then found.viewers[viewer] = nil end
	return true
end)
core.register_on_leaveplayer(function(player) window.forget(player) end)

-- Node fields for slots that only show a copy of an item, as in filters. Nothing
-- goes in or out of them.
function window.ghost_slots()
	local function show(pos, list, index, stack, player)
		if window.may_change(pos, player) then
			stack = ItemStack(stack)
			if not stack:is_empty() then stack:set_count(1) end
			core.get_meta(pos):get_inventory():set_stack(list, index, stack)
		end
		return 0
	end
	return {
		allow_metadata_inventory_put = show,
		allow_metadata_inventory_take = function(pos, list, index, _, player)
			return show(pos, list, index, "", player)
		end,
		allow_metadata_inventory_move = function(pos, from, from_index, to, to_index, _, player)
			local stack = core.get_meta(pos):get_inventory():get_stack(from, from_index)
			show(pos, from, from_index, "", player)
			return show(pos, to, to_index, stack, player)
		end,
	}
end

-- A whole window for one big list called "main".
function window.chest(title, location, columns, rows)
	local width, inventory = columns * 1.25 + 0.5, rows * 1.25 + 0.95
	return window.with_inventory(width, inventory, 0.375 + (columns - 9) * 0.625)
		.. window.label(0.375, 0.375, title)
		.. window.slots(location, "main", 0.375, 0.75, columns, rows)
		.. ("listring[%s;main]listring[current_player;main]"):format(location)
end
