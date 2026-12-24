-- The 16 dye colours, in the order of Mineclonia's palette.
local logic = dofile(core.get_modpath("classic_lib") .. "/logic/colors.lua")

local colors = { connects = logic.connects, list = logic.ordered(classic_lib.compat.dye_colors), by_id = {} }
classic_lib.colors = colors

local by_dye = {}
for _, color in ipairs(colors.list) do
	color.dye = classic_lib.compat.dye_item(color.id)
	colors.by_id[color.id] = color
	by_dye[color.dye] = color.id
end

function colors.from_dye(item_name) return by_dye[item_name] end

------------------------------------------------------------- painted blocks

-- A block of one colour has the node field _classic_color = id. One that takes dyes
-- has _classic_on_dye(pos, node, color_id), which returns true if it changed.

local function of_node(node)
	local def = node and core.registered_nodes[node.name]
	return def and def._classic_color
end

-- As `connects` of a network: may the lines of these two nodes touch?
function colors.joins(_, a, _, _, b) return logic.connects(of_node(a), of_node(b)) end

classic_lib.compat.on_dye(function(stack, player, pointed, color_id)
	local pos = pointed.under
	local node = core.get_node(pos)
	local def = core.registered_nodes[node.name]
	if not def or not def._classic_on_dye then return false end
	if not player or not player:is_player() then return true end
	local name = player:get_player_name()
	if core.is_protected(pos, name) then
		core.record_protection_violation(pos, name)
	elseif def._classic_on_dye(pos, node, color_id) then
		core.sound_play(classic_lib.compat.sound_files.paint, { pos = pos, gain = 0.5, max_hear_distance = 16 }, true)
		if not core.is_creative_enabled(name) then stack:take_item() end
	end
	return true
end)
