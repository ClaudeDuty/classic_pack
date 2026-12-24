-- Tools that run on EU, and the BatPack that feeds them.
local S = core.get_translator("classic_industry")
local lib, item_power, balance = classic_lib, classic_industry.item_power, classic_industry.balance
local compat, names, CI = lib.compat, lib.compat.names, "classic_industry:"
local tools = balance.electric_tools

local function merge(base, more)
	for key, value in pairs(more or {}) do base[key] = value end
	return base
end

local function definition(id, description, tooltip, help)
	return {
		description = description,
		_tt_help = tooltip .. "\n" .. item_power.tooltip(tools[id]),
		_doc_items_longdesc = help,
		_doc_items_usagehelp = S("Charge it in a Generator or a BatBox, or wear a BatPack."),
		inventory_image = "classic_industry_" .. id .. ".png",
		wield_image = "classic_industry_" .. id .. ".png",
		wield_scale = compat.tool_wield_scale,
		_mcl_toollike_wield = true,
		groups = { tool = 1, disable_repair = 1 },
		_on_repair = function(stack) item_power.set(stack, 0) end,
	}
end

-- digs: see compat.digging_fields.
local function digger(id, digs, description, tooltip, help, more)
	local power, name = tools[id], CI .. id
	local def = definition(id, description, tooltip, help)
	merge(def, compat.digging_fields(digs, power.speed))
	def.groups["classic_" .. id] = 1
	def.after_use = function(stack, player, _, params)
		if params.time > 0 then item_power.use(player, stack, power.use) end
		return stack
	end
	core.register_tool(name, merge(def, more))

	local empty = definition(id, description, tooltip, help)
	empty._tt_help = core.colorize("#ff7070", S("Empty")) .. "\n" .. empty._tt_help
	empty.groups["classic_" .. id], empty.groups.not_in_creative_inventory = 1, 1
	empty.inventory_image = empty.inventory_image .. "^[multiply:#9a9a9a"
	empty.wield_image = empty.inventory_image
	empty.after_use = function(stack) return stack end
	core.register_tool(name .. "_empty", empty)
	item_power.register(name, power, { least = power.use })
end

digger("mining_drill", { pickaxe = tools.mining_drill.level, shovel = 1 }, S("Mining Drill"),
	S("Digs stone and earth"),
	S("Digs what an iron pickaxe and a shovel dig, only faster. It stops when it is empty, but it never breaks."))
digger("diamond_drill", { pickaxe = tools.diamond_drill.level, shovel = 1 }, S("Diamond Drill"),
	S("Digs stone and earth, even obsidian"),
	S("The Mining Drill with a diamond bit. It digs what a diamond pickaxe digs, faster than any other tool."))

local saw = tools.chainsaw
digger("chainsaw", { axe = saw.level, sword = 1 }, S("Chainsaw"),
	S("Cuts wood and leaves, and whatever attacks you"),
	S("Goes through wood and leaves in no time, and strips logs like an axe. As a weapon it is as good as an iron "
		.. "sword."), {
	tool_capabilities = {
		full_punch_interval = saw.interval, damage_groups = { fleshy = saw.damage },
	},
	on_place = function(stack, player, pointed)
		if not player or pointed.type ~= "node" then return stack end
		local clicked = compat.call_on_rightclick(stack, player, pointed)
		if clicked then return clicked end
		if compat.use_axe(player, pointed) then item_power.use(player, stack, saw.use) end
		return stack
	end,
})
compat.on_hit(function(player)
	local stack = player:get_wielded_item()
	if stack:get_name() ~= CI .. "chainsaw" then return end
	-- The last hit takes what is left.
	if not item_power.use(player, stack, saw.hit) then item_power.set(stack, 0) end
	player:set_wielded_item(stack)
end)

-- Tools that act on what they are used on. use(stack, player, pointed, paid)
local function helper(id, use, description, tooltip, help)
	local power = tools[id]
	local def = definition(id, description, tooltip, help)
	local function paid(stack, player) item_power.use(player, stack, power.use) end
	def.on_place = function(stack, player, pointed)
		if player and not item_power.can_use(player, stack, power.use) then
			return compat.call_on_rightclick(stack, player, pointed) or stack
		end
		return use(stack, player, pointed, paid)
	end
	core.register_tool(CI .. id, def)
	item_power.register(CI .. id, power)
end

helper("electric_treetap", classic_industry.use_treetap, S("Electric Treetap"),
	S("Use on a wet spot of a Rubber Tree"), S("A Treetap that never wears out."))
helper("electric_wrench", lib.use_wrench, S("Electric Wrench"),
	S("Use: turn a machine") .. "\n" .. S("Sneak and use: take the whole machine"), S("A Wrench that never wears out."))

compat.register_armor_piece(CI .. "batpack", {
	description = S("BatPack"), element = "torso", groups = { classic_feeder = 1 },
	tooltip = S("Feeds the electric tool in your hand") .. "\n" .. item_power.tooltip(balance.batpack),
	longdesc = S("Six batteries to carry on your back. They pay for what the tool in your hand does, and fill it up "
		.. "while you do not dig. Machines take energy from it too."),
	image = "classic_industry_inv_batpack.png", texture = "classic_industry_batpack.png",
})
item_power.register(CI .. "batpack", balance.batpack, { gives = true })

local iron, circuit, battery, diamond = CI .. "refined_iron_ingot", CI .. "electronic_circuit", CI .. "re_battery",
	names.diamond
for id, recipe in pairs({
	mining_drill = { { "", iron, "" }, { iron, circuit, iron }, { iron, battery, iron } },
	diamond_drill = { { "", diamond, "" }, { diamond, "group:classic_mining_drill", diamond } },
	chainsaw = { { "", iron, iron }, { iron, circuit, iron }, { battery, iron, "" } },
	batpack = { { battery, circuit, battery }, { battery, CI .. "tin_ingot", battery }, { battery, "", battery } },
}) do
	core.register_craft({ output = item_power.empty_stack(CI .. id), recipe = recipe })
end
for id, plain in pairs({ electric_treetap = CI .. "treetap", electric_wrench = "classic_lib:wrench" }) do
	core.register_craft({ type = "shapeless", output = item_power.empty_stack(CI .. id),
		recipe = { plain, circuit, battery } })
end
