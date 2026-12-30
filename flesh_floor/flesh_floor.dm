/turf/open/floor/flesh
	icon = 'flesh_floor/flesh.dmi'
	icon_state = "maint_above"

/turf/open/floor/flesh/Initialize(mapload)
	. = ..()
    var/list/states = list("flesh0", "flesh1", "flesh2", "flesh3")
    icon_state = pick(states)
