// Hardware Configuration Tool from Celadon Shiptest.
/datum/computer_file/program/computerconfig
	filename = "compconfig"
	filedesc = "Hardware Configuration Tool"
	extended_desc = "Displays the installed components and controls the network adapter."
	program_open_overlay = "generic"
	program_flags = PROGRAM_HEADER
	program_icon = "cog"
	undeletable = TRUE
	size = 1
	tgui_id = "NtosConfiguration"

/datum/computer_file/program/computerconfig/ui_data(mob/user)
	var/list/components = list()
	for(var/obj/item/computer_hardware/part in list(computer.processor_board, computer.system_drive, computer.network_card))
		components += list(list(
			"name" = part.name,
			"desc" = part.desc,
			"enabled" = part.check_functionality(),
			"critical" = part.critical,
			"powerusage" = part.power_usage,
			"ref" = REF(part),
		))
	return list(
		"disk_size" = computer.system_drive.capacity,
		"disk_used" = computer.system_drive.used_space,
		"battery_exists" = !!computer.internal_cell,
		"battery_percent" = computer.internal_cell?.percent(),
		"battery_rating" = computer.internal_cell?.maxcharge,
		"power_usage" = computer.last_power_usage,
		"hardware" = components,
	)

/datum/computer_file/program/computerconfig/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if((action != "PC_enable_component" && action != "PC_disable_component") || !computer.network_card || params["ref"] != REF(computer.network_card))
		return FALSE
	computer.network_card.enabled = action == "PC_enable_component"
	return TRUE
