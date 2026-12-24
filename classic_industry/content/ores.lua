local S = core.get_translator("classic_industry")
local compat, balance = classic_lib.compat, classic_industry.balance

local function ore(id, level, smelts_to, texts)
	local raw = "classic_industry:raw_" .. id
	core.register_craftitem(raw, {
		description = texts.raw,
		_doc_items_longdesc = texts.raw_help,
		inventory_image = "classic_industry_raw_" .. id .. ".png",
		groups = { craftitem = 1, blast_furnace_smeltable = smelts_to and 1 or nil },
		_mcl_cooking_output = smelts_to,
	})
	local names = {}
	for rock, prefix in pairs({ stone = "", deepslate = "deepslate_" }) do
		names[rock] = "classic_industry:" .. prefix .. id .. "_ore"
		local def = compat.ore_fields(rock, "classic_industry_ore_" .. id .. ".png", level, raw, smelts_to)
		def.description = texts[rock]
		def._doc_items_longdesc = texts.help
		core.register_node(names[rock], def)
	end
	local where = balance.ores[id]
	compat.register_ore({
		name = "classic_industry:" .. id .. "_ore", stone = names.stone, deepslate = names.deepslate,
		y_min = where.y_min, y_max = where.y_max, veins_per_chunk = where.veins, vein_size = where.vein_size,
	})
end

ore("tin", 3, "classic_industry:tin_ingot", {
	raw = S("Raw Tin"), raw_help = S("Tin as it comes out of the rock. Smelt it into an ingot."),
	stone = S("Tin Ore"), deepslate = S("Deepslate Tin Ore"),
	help = S("A common ore, found near the surface and below it. It needs a stone pickaxe."),
})
ore("uranium", 4, nil, {
	raw = S("Raw Uranium"), raw_help = S("Faintly glowing rock. It is of no use before a Compressor."),
	stone = S("Uranium Ore"), deepslate = S("Deepslate Uranium Ore"),
	help = S("A rare ore from the lowest layers of the world. It needs an iron pickaxe."),
})
