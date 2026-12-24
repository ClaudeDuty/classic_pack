local S = core.get_translator("classic_industry")
local bronze = classic_industry.balance.bronze

classic_lib.compat.register_iron_like_gear({
	id = "bronze",
	material = "classic_industry:bronze_ingot",
	tool_uses = bronze.tool_uses,
	armor_durability = bronze.armor_durability,
	descriptions = {
		pick = S("Bronze Pickaxe"), axe = S("Bronze Axe"), shovel = S("Bronze Shovel"),
		sword = S("Bronze Sword"), hoe = S("Bronze Hoe"),
		helmet = S("Bronze Helmet"), chestplate = S("Bronze Chestplate"),
		leggings = S("Bronze Leggings"), boots = S("Bronze Boots"),
	},
})
