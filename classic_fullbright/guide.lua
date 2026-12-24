-- What the Classic Guide says about this mod, if the pack's library is there.
local S = core.get_translator("classic_fullbright")

classic_lib.guide.register("classic_fullbright", {
	title = S("Classic Fullbright"), icon = "classic_fullbright_on.png", order = 6,
	pages = {
		{
			title = S("Fullbright"),
			text = {
				S("Makes everything fully bright, *for you only*."),
				"- " .. S("Type */fullbright* or */fb* in the chat."),
				"- " .. S("Or press its button in the survival inventory, or use the options behind the "
					.. "*blue gear* there."),
				S("Real light does not change, so *monsters still appear in the dark*, and you will not see where. Keep placing "
					.. "torches."),
				S("It is always off when you join. It needs Luanti 5.18."),
			},
		},
	},
})
