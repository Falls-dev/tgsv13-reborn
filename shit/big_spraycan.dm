/obj/item/toy/crayon/spraycan/big
	name = "spray can"
	desc = "Veryg Big spray can with MANY SPRAY"

	icon = 'shit/big_spraycan.dmi'
	icon_state = "spraycan_big"
	icon_capped = "spraycan_cap_big"
	icon_uncapped = "spraycan_big"

	charges = 120
	charges_left = 120

/obj/item/toy/crayon/spraycan/big/update_overlays()
	. = ..()
	if(overlay_paint_colour)
		var/mutable_appearance/spray_overlay = mutable_appearance('shit/big_spraycan.dmi', "[is_capped ? "spraycan_cap_colors_big" : "spraycan_colors_big"]")
		spray_overlay.color = paint_color
		. += spray_overlay
