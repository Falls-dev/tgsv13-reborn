// Initial overmap port from Celadon Shiptest's overmap datum and ship movement.
// Coordinates wrap around a star system. Ship velocity is kept independently of its physical map.
SUBSYSTEM_DEF(overmap)
	name = "Overmap"
	dependencies = list(/datum/controller/subsystem/mapping, /datum/controller/subsystem/atoms)
	wait = 0.5 SECONDS
	runlevels = RUNLEVEL_GAME
	var/datum/overmap_star_system/default_system = new
	var/list/ships = list()
	var/list/thrusters = list()

/datum/controller/subsystem/overmap/Initialize()
	if(length(ships))
		log_world("Overmap: registered [length(ships)] ship(s) and [length(thrusters)] thruster(s).")
	return SS_INIT_SUCCESS

/datum/controller/subsystem/overmap/fire(resumed)
	for(var/ship_id in ships)
		var/datum/overmap/ship/ship = ships[ship_id]
		ship.tick_move(wait / (1 SECONDS), thrusters)

/datum/controller/subsystem/overmap/Recover()
	default_system = SSovermap.default_system
	ships = SSovermap.ships
	thrusters = SSovermap.thrusters

/datum/overmap_star_system
	var/name = "Local system"
	var/size = 40
	var/list/contacts = list()

/datum/overmap_star_system/New()
	. = ..()
	contacts += new /datum/overmap/beacon(src, 29, 27)

/datum/overmap
	var/name
	var/x
	var/y
	var/datum/overmap_star_system/current_overmap

/datum/overmap/New(datum/overmap_star_system/system, start_x, start_y)
	. = ..()
	current_overmap = system
	overmap_move(start_x, start_y)

/datum/overmap/proc/overmap_move(new_x, new_y)
	var/size = current_overmap.size
	x = new_x - FLOOR(new_x, size)
	y = new_y - FLOOR(new_y, size)

/datum/overmap/beacon
	name = "Survey beacon"

/datum/overmap/ship
	name = "NSV Sierra"
	var/ship_id = "sierra"
	var/vessel_mass = 63000
	var/speed_x = 0
	var/speed_y = 0
	var/max_speed = 1.5
	var/burn_direction = 0
	var/braking = FALSE
	var/last_burn_thrust = 0
	var/propulsion_enabled = TRUE
	var/propulsion_limit = 1

/datum/overmap/ship/proc/get_speed()
	return sqrt(speed_x ** 2 + speed_y ** 2)

/datum/overmap/ship/proc/tick_move(seconds_per_tick, list/engine_list)
	last_burn_thrust = 0
	var/commanded_burn = propulsion_enabled && (burn_direction || (braking && get_speed() > 0))
	for(var/obj/machinery/atmospherics/components/unary/sierra_thruster/engine as anything in engine_list)
		if(engine.ship_id != ship_id)
			continue
		if(commanded_burn)
			last_burn_thrust += engine.burn_propellant(seconds_per_tick, propulsion_limit)
		else
			engine.last_thrust = 0
	if(commanded_burn)
		apply_burn(last_burn_thrust * 45 / vessel_mass)
	overmap_move(x + speed_x * seconds_per_tick, y + speed_y * seconds_per_tick)

/datum/overmap/ship/proc/apply_burn(acceleration)
	var/current_speed = get_speed()
	if(braking)
		if(current_speed <= acceleration)
			speed_x = 0
			speed_y = 0
			braking = FALSE
			return
		var/remaining_speed = (current_speed - acceleration) / current_speed
		speed_x *= remaining_speed
		speed_y *= remaining_speed
		return

	// Celadon's thrust vector normalizes diagonal orders to the same acceleration as cardinal orders.
	if(ISDIAGONALDIR(burn_direction))
		acceleration /= sqrt(2)
	speed_x += (burn_direction & EAST ? acceleration : 0) - (burn_direction & WEST ? acceleration : 0)
	speed_y += (burn_direction & NORTH ? acceleration : 0) - (burn_direction & SOUTH ? acceleration : 0)
	current_speed = get_speed()
	if(current_speed > max_speed)
		speed_x *= max_speed / current_speed
		speed_y *= max_speed / current_speed

/obj/effect/landmark/overmap_sierra
	name = "Sierra overmap registration"
	var/datum/overmap/ship/vessel

/obj/effect/landmark/overmap_sierra/Initialize(mapload)
	. = ..()
	vessel = new(SSovermap.default_system, 20, 20)
	SSovermap.ships[vessel.ship_id] = vessel
	SSovermap.default_system.contacts += vessel

/obj/effect/landmark/overmap_sierra/Destroy()
	if(vessel)
		SSovermap.ships -= vessel.ship_id
		SSovermap.default_system.contacts -= vessel
		QDEL_NULL(vessel)
	return ..()
