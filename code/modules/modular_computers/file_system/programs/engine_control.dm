// SierraBay12's engine control program adapted to Sierra's Auxmos thrusters.
/datum/computer_file/program/engine_control
	filename = "engines"
	filedesc = "Engine Control"
	extended_desc = "Monitors propulsion and adjusts individual nozzles or the entire ship."
	downloader_category = PROGRAM_CATEGORY_ENGINEERING
	program_icon = "cogs"
	can_run_on_flags = PROGRAM_CONSOLE | PROGRAM_LAPTOP
	run_access = list(ACCESS_ENGINE_EQUIP, ACCESS_COMMAND)
	size = 6
	tgui_id = "NtosEnginesControl"
	var/detail_view = FALSE

/datum/computer_file/program/engine_control/proc/linked_ship()
	if(istype(get_area(computer), /area/station/sierra))
		return SSovermap.ships["sierra"]
	return null

/datum/computer_file/program/engine_control/ui_data(mob/user)
	var/datum/overmap/ship/ship = linked_ship()
	if(!ship)
		return list("synced" = FALSE)
	var/list/engines = list()
	for(var/obj/machinery/atmospherics/components/unary/sierra_thruster/engine as anything in SSovermap.thrusters)
		if(engine.ship_id != ship.ship_id)
			continue
		var/datum/gas_mixture/propellant = engine.airs[1]
		var/moles = propellant.total_moles()
		var/list/status = list(list("text" = "[round(moles, 0.1)] mol propellant"))
		if(!engine.has_clear_exhaust())
			status += list(list("text" = "Exhaust obstructed", "warning" = TRUE))
		if(engine.machine_stat & BROKEN)
			status += list(list("text" = "Nozzle damaged", "warning" = TRUE))
		engines += list(list(
			"eng_type" = engine.name,
			"eng_on" = engine.propulsion_enabled && !(engine.machine_stat & BROKEN),
			"eng_thrust" = engine.last_thrust,
			"eng_thrust_limiter" = round(engine.propulsion_limit * 100),
			"eng_status" = status,
			"eng_reference" = REF(engine),
			"can_burn" = !!(moles && engine.has_clear_exhaust()),
		))
	return list(
		"synced" = TRUE,
		"ship_name" = ship.name,
		"state" = detail_view ? "engines" : "status",
		"global_state" = ship.propulsion_enabled,
		"global_limit" = round(ship.propulsion_limit * 100),
		"total_thrust" = ship.last_burn_thrust,
		"engines_info" = engines,
	)

/datum/computer_file/program/engine_control/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/list/pilot_access = computer.stored_id?.GetAccess()
	if(!issilicon(ui.user) && (!pilot_access || !length(pilot_access & run_access)))
		return FALSE
	var/datum/overmap/ship/ship = linked_ship()
	if(!ship)
		return FALSE
	switch(action)
		if("sync")
			return TRUE
		if("state")
			detail_view = params["state"] == "engines"
			return TRUE
		if("global_toggle")
			ship.propulsion_enabled = !ship.propulsion_enabled
			if(!ship.propulsion_enabled)
				ship.burn_direction = 0
				ship.braking = FALSE
			return TRUE
		if("global_limit", "set_global_limit")
			var/limit = requested_limit(action == "global_limit", params, ship.propulsion_limit)
			if(isnull(limit))
				return FALSE
			ship.propulsion_limit = limit
			return TRUE
		if("toggle", "limit", "set_limit")
			var/obj/machinery/atmospherics/components/unary/sierra_thruster/engine = locate(params["engine"]) in SSovermap.thrusters
			if(!istype(engine) || engine.ship_id != ship.ship_id)
				return FALSE
			if(action == "toggle")
				engine.propulsion_enabled = !engine.propulsion_enabled
				return TRUE
			var/limit = requested_limit(action == "limit", params, engine.propulsion_limit)
			if(isnull(limit))
				return FALSE
			engine.propulsion_limit = limit
			return TRUE
	return FALSE

/datum/computer_file/program/engine_control/proc/requested_limit(incremental, list/params, current_limit)
	var/value = params[incremental ? "delta" : "limit"]
	if(!isnum(value))
		return null
	return clamp(incremental ? current_limit + value : value / 100, 0, 1)
