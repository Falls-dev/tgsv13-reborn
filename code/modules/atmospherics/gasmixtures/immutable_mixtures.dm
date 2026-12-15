/datum/gas_mixture/immutable
	var/initial_temperature = TCMB

/datum/gas_mixture/immutable/New(volume)
	. = ..()
	set_temperature(initial_temperature)

/datum/gas_mixture/immutable/space/New()
	. = ..()
	set_min_heat_capacity(HEAT_CAPACITY_VACUUM)
	mark_immutable()

/datum/gas_mixture/immutable/planetary
