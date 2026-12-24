-- Mining Laser: a shot digs what is in its way, like a diamond pickaxe would.
local S = core.get_translator("classic_industry")
local lib, item_power, balance = classic_lib, classic_industry.item_power, classic_industry.balance.mining_laser
local compat, CI = lib.compat, "classic_industry:"
local laser = dofile(core.get_modpath("classic_industry") .. "/logic/laser.lua")

local NAME, BEAM = CI .. "mining_laser", CI .. "laser_beam"
local MODE_NAMES = { S("Short"), S("Long"), S("Explosive") }
local ready_at = {} -- by player name, in seconds

core.register_entity(BEAM, {
	initial_properties = {
		visual = "cube", textures = { "[fill:1x1:#ff5a4a", "[fill:1x1:#ff5a4a", "[fill:1x1:#ff5a4a", "[fill:1x1:#ff5a4a",
			"[fill:1x1:#ffd0c0", "[fill:1x1:#ffd0c0" },
		visual_size = { x = 0.03, y = 0.03, z = 1 }, glow = 14, shaded = false,
		physical = false, pointable = false, static_save = false,
	},
	on_step = function(self, dtime)
		self.age = (self.age or 0) + dtime
		if self.age > 0.15 then self.object:remove() end
	end,
})

-- From the right hand to where the shot ended.
local function show_beam(eyes, look, target)
	local side = vector.normalize(vector.new(look.z, 0, -look.x))
	local hand = eyes + side * 0.31 + look * 0.6 + vector.new(0, -0.2, 0)
	local length = vector.distance(hand, target)
	if length < 0.1 then return end
	local beam = core.add_entity((hand + target) / 2, BEAM)
	if beam then
		beam:set_rotation(vector.dir_to_rotation(vector.direction(hand, target)))
		beam:set_properties({ visual_size = { x = 0.03, y = 0.03, z = length } })
	end
	core.add_particlespawner({
		amount = 12, time = 0.05, texture = compat.textures.flame, glow = 14,
		pos = target, vel = { min = vector.new(-1.5, -1, -1.5), max = vector.new(1.5, 2, 1.5) },
		exptime = { min = 0.1, max = 0.4 }, size = { min = 0.4, max = 1 },
	})
end

-- Digs a block for the player. Returns the force left, or nil if the shot ends here.
local function dig(player, pos, force)
	local node = core.get_node(pos)
	local def = core.registered_nodes[node.name]
	if not def or core.get_item_group(node.name, "container") > 0 then return nil end
	local left = laser.cut(force, def._mcl_hardness or 0)
	if not left then return nil end
	def.on_dig(pos, node, player)
	return core.get_node(pos).name ~= node.name and left or nil
end

-- Shots pass items on the ground, or they would stop at what they have just dug.
local function is_dropped(object)
	local entity = object:get_luaentity()
	return entity ~= nil and entity.name == "__builtin:item"
end

-- One shot. Returns where it ended.
local function shoot(player, mode, eyes, look)
	local goal = eyes + look * mode.reach
	local hits = {}
	for hit in core.raycast(eyes, goal, true, false) do
		if hit.type == "node" or hit.ref ~= player and not is_dropped(hit.ref) then hits[#hits + 1] = hit end
	end
	local force = mode.force
	for _, hit in ipairs(hits) do
		-- What stood on a block that is gone may be gone too.
		local there = hit.type == "object" or core.get_node(hit.under).name ~= "air"
		if there and mode.explosion then
			local at = hit.intersection_point
			compat.explode(at - look * 0.1, mode.explosion, { drop_chance = 1 }, player)
			return at
		elseif hit.type == "object" then
			compat.shoot(hit.ref, balance.damage, player)
			return hit.intersection_point
		elseif there then
			force = dig(player, hit.under, force)
			if not force then return hit.intersection_point end
		end
	end
	return goal
end

local function get_mode(stack)
	local index = math.max(1, stack:get_meta():get_int("mode"))
	return balance.modes[index], index
end

local function fire(stack, player)
	if not player or not player:is_player() then return stack end
	local name, now, mode = player:get_player_name(), core.get_us_time() / 1e6, get_mode(stack)
	if now < (ready_at[name] or 0) then return stack end
	ready_at[name] = now + mode.pause
	if not item_power.can_use(player, stack, mode.use) then
		compat.notice(player, S("Not enough energy"))
		return stack
	end
	item_power.use(player, stack, mode.use)
	-- Digging looks at the item in the hand, and puts it back.
	player:set_wielded_item(stack)
	local eyes = player:get_pos()
	eyes.y = eyes.y + player:get_properties().eye_height
	local look = player:get_look_dir()
	core.sound_play(compat.sound_files.shot, { pos = eyes, gain = 0.4, pitch = mode.pitch, max_hear_distance = 24 }, true)
	show_beam(eyes, look, shoot(player, mode, eyes, look))
	return stack
end

local function change_mode(stack, player)
	if not player or not player:is_player() then return stack end
	if compat.has_shield_ready(player) and not player:get_player_control().sneak then return stack end
	local _, index = get_mode(stack)
	index = laser.next_mode(index, #balance.modes)
	stack:get_meta():set_int("mode", index)
	compat.notice(player, S("Mining Laser: @1, @2 EU a shot", MODE_NAMES[index],
		lib.thousands(balance.modes[index].use)))
	return stack
end

core.register_on_leaveplayer(function(player) ready_at[player:get_player_name()] = nil end)

-- The levels only decide what a dug block drops: with on_use it never digs by itself.
local def = compat.digging_fields({ pickaxe = 5, shovel = 1, axe = 1, sword = 1 }, 1)
def.description = S("Mining Laser")
def._tt_help = S("Punch: shoot") .. "\n" .. S("Use: change the mode") .. "\n" .. item_power.tooltip(balance)
def._doc_items_longdesc = S("Shoots a beam that digs through rock and hurts what stands in its way. The short mode "
	.. "goes through a few blocks, the long one much further, and the explosive one blows up where it hits.")
def._doc_items_usagehelp = S("Punch to shoot, use to change the mode; with a shield in the other hand, sneak and use. "
	.. "Hard blocks use up the beam sooner. It stops at obsidian and at blocks that hold items.")
def.inventory_image = "classic_industry_mining_laser.png"
-- Tools are held with their upper end up. Mirrored, the barrel looks ahead instead.
def.wield_image = "classic_industry_mining_laser.png^[transformFX"
def.groups = { tool = 1, disable_repair = 1 }
def._on_repair = function(stack) item_power.set(stack, 0) end
def.after_use = function(stack) return stack end
def.on_use = fire
def.on_secondary_use = change_mode
def.on_place = function(stack, player, pointed)
	return player and compat.call_on_rightclick(stack, player, pointed) or change_mode(stack, player)
end
-- Others see it held by the grip, barrel down: a larger picture, with the hand where tools
-- have the lower end of their handle.
def._mcl_wieldview_item = NAME .. "_held"
core.register_tool(NAME, def)
core.register_craftitem(NAME .. "_held", {
	description = S("Mining Laser"), inventory_image = "classic_industry_mining_laser_held.png",
	wield_scale = vector.multiply(compat.tool_wield_scale, vector.new(2, 2, 1)),
	groups = { not_in_creative_inventory = 1, not_in_craft_guide = 1 }, _doc_items_create_entry = false,
})
item_power.register(NAME, balance)

local glass, crystal, alloy = CI .. "reinforced_glass", CI .. "energy_crystal", CI .. "advanced_alloy"
core.register_craft({
	output = item_power.empty_stack(NAME),
	recipe = { { glass, crystal, alloy }, { alloy, CI .. "advanced_circuit", crystal }, { "", alloy, alloy } },
})
