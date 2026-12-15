// The gas nozzle is adapted from SierraBay12's gas thruster. Auxmos supplies its mixture and pressure.
/obj/machinery/atmospherics/components/unary/sierra_thruster
	name = "Sierra gas thruster"
	desc = "A hull-mounted nozzle fed by the propulsion gas line."
	icon = 'icons/obj/machines/atmospherics/unary_devices.dmi'
	icon_state = "vent_map"
	dir = WEST
	piping_layer = 5
	use_power = NO_POWER_USE
	density = FALSE
	var/ship_id = "sierra"
	var/moles_per_second = 5
	var/initial_propellant = 250
	var/propulsion_enabled = TRUE
	var/propulsion_limit = 1
	var/last_thrust = 0

/obj/machinery/atmospherics/components/unary/sierra_thruster/Initialize(mapload)
	. = ..()
	SSovermap.thrusters += src
	if(mapload && initial_propellant)
		var/datum/gas_mixture/propellant = airs[1]
		propellant.set_temperature(T20C)
		propellant.set_gas(/datum/gas/carbon_dioxide, initial_propellant)

/obj/machinery/atmospherics/components/unary/sierra_thruster/Destroy()
	SSovermap.thrusters -= src
	return ..()

/obj/machinery/atmospherics/components/unary/sierra_thruster/proc/has_clear_exhaust()
	return isspaceturf(get_step(src, REVERSE_DIR(dir)))

/obj/machinery/atmospherics/components/unary/sierra_thruster/proc/burn_propellant(seconds_per_tick, ship_limit = 1)
	last_thrust = 0
	var/rate = min(propulsion_limit, ship_limit)
	if(!propulsion_enabled || rate <= 0 || (machine_stat & BROKEN) || !has_clear_exhaust())
		return 0
	var/datum/gas_mixture/propellant = airs[1]
	var/pressure = propellant.return_pressure()
	var/datum/gas_mixture/expelled = propellant.remove(moles_per_second * seconds_per_tick * rate)
	if(!expelled)
		return 0
	update_parents()
	last_thrust = sqrt(expelled.return_mass() / 1000 * pressure / 100)
	return last_thrust
