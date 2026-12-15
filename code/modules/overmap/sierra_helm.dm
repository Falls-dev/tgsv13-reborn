/obj/machinery/computer/overmap_helm
	name = "Sierra helm"
	desc = "The navigation and propulsion console for the NSV Sierra."
	icon_screen = "generic"
	req_one_access = list(ACCESS_COMMAND, ACCESS_ENGINE_EQUIP)
	var/ship_id = "sierra"

/obj/machinery/computer/overmap_helm/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SierraHelm", name)
		ui.open()

/obj/machinery/computer/overmap_helm/ui_data(mob/user)
	var/datum/overmap/ship/ship = SSovermap.ships[ship_id]
	if(!ship)
		return list("connected" = FALSE)
	var/datum/overmap_star_system/system = ship.current_overmap
	var/list/contacts = list()
	for(var/datum/overmap/contact as anything in system.contacts)
		contacts += list(list(
			"name" = contact.name,
			"x" = round(contact.x, 0.01),
			"y" = round(contact.y, 0.01),
			"own_ship" = contact == ship,
		))
	var/propellant = 0
	var/engine_count = 0
	for(var/obj/machinery/atmospherics/components/unary/sierra_thruster/engine as anything in SSovermap.thrusters)
		if(engine.ship_id == ship_id)
			var/datum/gas_mixture/mixture = engine.airs[1]
			propellant += mixture.total_moles()
			engine_count++
	return list(
		"connected" = TRUE,
		"system" = system.name,
		"size" = system.size,
		"contacts" = contacts,
		"x" = round(ship.x, 0.01),
		"y" = round(ship.y, 0.01),
		"speed" = round(ship.get_speed(), 0.01),
		"thrust" = round(ship.last_burn_thrust, 0.1),
		"propellant" = round(propellant, 1),
		"engines" = engine_count,
		"direction" = ship.burn_direction,
		"braking" = ship.braking,
	)

/obj/machinery/computer/overmap_helm/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!allowed(usr))
		return FALSE
	var/datum/overmap/ship/ship = SSovermap.ships[ship_id]
	if(!ship)
		return FALSE
	switch(action)
		if("burn")
			var/direction = text2num("[params["direction"]]")
			if(!(direction in GLOB.alldirs))
				return FALSE
			ship.braking = FALSE
			ship.burn_direction = direction
			return TRUE
		if("coast")
			ship.braking = FALSE
			ship.burn_direction = 0
			return TRUE
		if("brake")
			ship.braking = ship.get_speed() > 0
			ship.burn_direction = 0
			return TRUE
