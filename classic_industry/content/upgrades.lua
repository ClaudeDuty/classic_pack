-- Items for the two upgrade slots of a machine.
local S = core.get_translator("classic_industry")
local compat = classic_lib.compat
local values = classic_industry.balance.upgrades
local CI = "classic_industry:"

-- item name -> key of balance.upgrades
classic_industry.upgrades = { [CI .. "overclocker_upgrade"] = "overclocker",
	[CI .. "energy_storage_upgrade"] = "energy_storage", [CI .. "transformer_upgrade"] = "transformer" }

local function fits(id) return S("Up to @1 in a slot", values[id].stack) end

core.register_craftitem(CI .. "overclocker_upgrade", {
	description = S("Overclocker Upgrade"),
	_tt_help = S("Time x@1, energy use x@2", values.overclocker.time, values.overclocker.power)
		.. "\n" .. fits("overclocker"),
	_doc_items_longdesc = S("Makes a machine faster and hungrier. Two of them double its speed, "
		.. "four make it four times as fast."),
	inventory_image = "classic_industry_overclocker_upgrade.png",
	groups = { craftitem = 1 },
})
core.register_craftitem(CI .. "energy_storage_upgrade", {
	description = S("Energy Storage Upgrade"),
	_tt_help = S("Holds @1 EU more", values.energy_storage.capacity) .. "\n" .. fits("energy_storage"),
	_doc_items_longdesc = S("Gives a machine a bigger buffer, so that it goes on for a while without power."),
	inventory_image = "classic_industry_energy_storage_upgrade.png",
	groups = { craftitem = 1 },
})

core.register_craftitem(CI .. "transformer_upgrade", {
	description = S("Transformer Upgrade"),
	_tt_help = S("Takes packets @1 times as strong", values.transformer.voltage) .. "\n" .. fits("transformer"),
	_doc_items_longdesc = S("Lets a machine live on a higher voltage: 128 EU with one of them, 512 EU with two."),
	inventory_image = "classic_industry_transformer_upgrade.png",
	groups = { craftitem = 1 },
})

local coolant, cable, circuit = CI .. "coolant_cell", CI .. "insulated_copper_cable", CI .. "electronic_circuit"
local planks = compat.groups.planks
core.register_craft({
	output = CI .. "overclocker_upgrade",
	recipe = { { coolant, coolant, coolant }, { cable, circuit, cable } },
})
core.register_craft({
	output = CI .. "energy_storage_upgrade",
	recipe = { { planks, planks, planks }, { cable, CI .. "re_battery", cable }, { "", circuit, "" } },
})
local glass, gold = compat.names.glass, CI .. "insulated_gold_cable"
core.register_craft({
	output = CI .. "transformer_upgrade",
	recipe = { { glass, glass, glass }, { gold, CI .. "lv_transformer", gold }, { "", circuit, "" } },
})
