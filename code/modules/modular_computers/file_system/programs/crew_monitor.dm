// SierraBay12's modular Crew Monitor uses the same suit-sensor feed as local medical consoles.
/datum/computer_file/program/crew_monitor
	filename = "crewmonitor"
	filedesc = "Crew Monitor"
	extended_desc = "Displays suit sensor readings for crew in local NTNet coverage."
	downloader_category = PROGRAM_CATEGORY_EQUIPMENT
	program_icon = "heartbeat"
	program_flags = PROGRAM_ON_NTNET_STORE | PROGRAM_REQUIRES_NTNET
	run_access = list(ACCESS_MEDICAL, ACCESS_COMMAND)
	size = 6
	tgui_id = "NtosCrewMonitor"

/datum/computer_file/program/crew_monitor/ui_data(mob/user)
	var/list/crew = list()
	var/turf/location = get_turf(computer)
	if(location && can_run(user) && computer.get_ntnet_status())
		for(var/list/reading as anything in GLOB.crewmonitor.update_data(location.z))
			crew += list(list(
				"ref" = reading["ref"],
				"name" = reading["name"],
				"assignment" = reading["assignment"],
				"area" = reading["area"],
				"alert" = reading["life_status"] != STABLE || (isnum(reading["health"]) && reading["health"] <= 0),
				"deceased" = reading["life_status"] == DEAD,
				"oxydam" = reading["oxydam"],
				"toxdam" = reading["toxdam"],
				"burndam" = reading["burndam"],
				"brutedam" = reading["brutedam"],
			))
	return list("crewmembers" = crew)
