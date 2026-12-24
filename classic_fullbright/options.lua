-- The switch in the window of the pack's library, if that is there.
local S = core.get_translator("classic_fullbright")

classic_lib.options.register("classic_fullbright", {
	title = S("Classic Fullbright"), icon = "classic_fullbright_on.png", order = 6,
	pages = { {
		title = S("Fullbright"),
		text = {
			S("Makes everything fully bright, for you only. Monsters still appear in the dark."),
			S("It is always off when you join."),
		},
		options = { {
			kind = "toggle", id = "on", label = S("Fullbright"), icon = "classic_fullbright_on.png",
			get = function(player) return classic_fullbright.is_active(player:get_player_name()) end,
			set = function(player, on)
				classic_fullbright.set(player, on)
				if classic_fullbright.refresh_button then classic_fullbright.refresh_button(player) end
			end,
			available = function(player) return (classic_fullbright.is_available(player:get_player_name())) end,
		} },
	} },
})
