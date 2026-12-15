// Hardware slots adapted from Celadon Shiptest's modular computers.
/obj/item/computer_hardware
	name = "computer hardware"
	icon = 'icons/obj/shiptest_computer_parts.dmi'
	icon_state = "std_mod"
	w_class = WEIGHT_CLASS_TINY
	var/power_usage = 0
	var/enabled = TRUE
	var/critical = FALSE

/obj/item/computer_hardware/proc/check_functionality()
	return enabled && !QDELETED(src) && get_integrity() > max_integrity * 0.5

/obj/item/computer_hardware/processor_unit
	name = "processor board"
	desc = "A standard board with two slots for background processes."
	icon_state = "cpuboard"
	critical = TRUE
	power_usage = 0.5 WATTS
	var/max_idle_programs = 2
	var/compatible_devices = PROGRAM_ALL

/obj/item/computer_hardware/processor_unit/small
	name = "microprocessor"
	desc = "A small CPU with one slot for background processes."
	icon_state = "cpu"
	power_usage = 0.25 WATTS
	max_idle_programs = 1

/obj/item/computer_hardware/processor_unit/photonic
	name = "photonic processor board"
	desc = "A high-performance board with four slots for background processes."
	icon_state = "cpuboard_super"
	power_usage = 2.5 WATTS
	max_idle_programs = 4
	compatible_devices = PROGRAM_LAPTOP | PROGRAM_CONSOLE

/obj/item/computer_hardware/processor_unit/photonic/small
	name = "photonic microprocessor"
	desc = "A miniaturised photonic CPU with two slots for background processes."
	icon_state = "cpu_super"
	power_usage = 0.75 WATTS
	max_idle_programs = 2
	compatible_devices = PROGRAM_ALL

/obj/item/computer_hardware/hard_drive
	name = "system drive"
	desc = "A fixed drive containing the computer's operating system and files."
	icon_state = "harddisk_mini"
	critical = TRUE
	power_usage = 0.25 WATTS
	var/capacity = 128
	var/used_space = 0
	var/list/datum/computer_file/files = list()

/obj/item/computer_hardware/hard_drive/Destroy()
	QDEL_LIST(files)
	return ..()

/obj/item/computer_hardware/network_card
	name = "wireless network card"
	desc = "A standard NTNet network card."
	icon_state = "radio_mini"
	power_usage = 0.25 WATTS
	var/long_range = FALSE
	var/ethernet = FALSE

/obj/item/computer_hardware/network_card/advanced
	name = "advanced network card"
	desc = "An NTNet network card that can maintain a low signal off-station."
	icon_state = "radio"
	power_usage = 0.75 WATTS
	long_range = TRUE

/obj/item/computer_hardware/network_card/wired
	name = "wired network card"
	desc = "An NTNet adapter for stationary consoles."
	icon_state = "net_wired"
	power_usage = 0.5 WATTS
	ethernet = TRUE

/obj/item/modular_computer/proc/install_standard_hardware()
	var/processor_type = /obj/item/computer_hardware/processor_unit
	if(hardware_flag == PROGRAM_PDA)
		processor_type = /obj/item/computer_hardware/processor_unit/small
	else if(hardware_flag & PROGRAM_CONSOLE)
		processor_type = /obj/item/computer_hardware/processor_unit/photonic
	processor_board = new processor_type(src)
	system_drive = new(src)
	system_drive.capacity = max_capacity
	stored_files = system_drive.files
	var/network_type = /obj/item/computer_hardware/network_card
	if(hardware_flag & PROGRAM_CONSOLE)
		network_type = /obj/item/computer_hardware/network_card/wired
	else if(long_ranged)
		network_type = /obj/item/computer_hardware/network_card/advanced
	network_card = new network_type(src)

/obj/item/modular_computer/proc/computer_hardware_ready()
	return processor_board?.check_functionality() && system_drive?.check_functionality()

/obj/item/modular_computer/proc/background_program_limit()
	return processor_board?.max_idle_programs || 0

/obj/item/modular_computer/screwdriver_act(mob/living/user, obj/item/tool)
	if(istype(src, /obj/item/modular_computer/pda/silicon))
		return ..()
	if(enabled)
		balloon_alert(user, "shut down first!")
		return ITEM_INTERACT_BLOCKING
	service_panel_open = !service_panel_open
	tool.play_tool_sound(src)
	balloon_alert(user, service_panel_open ? "service panel opened" : "service panel closed")
	return ITEM_INTERACT_SUCCESS

/obj/item/modular_computer/proc/replace_computer_hardware(obj/item/computer_hardware/part, mob/living/user)
	if(enabled || !service_panel_open)
		balloon_alert(user, "open the service panel first!")
		return ITEM_INTERACT_BLOCKING
	var/obj/item/computer_hardware/replaced
	if(istype(part, /obj/item/computer_hardware/processor_unit))
		var/obj/item/computer_hardware/processor_unit/new_board = part
		if(!(new_board.compatible_devices & hardware_flag))
			balloon_alert(user, "incompatible processor!")
			return ITEM_INTERACT_BLOCKING
		replaced = processor_board
	else if(istype(part, /obj/item/computer_hardware/network_card))
		var/obj/item/computer_hardware/network_card/new_card = part
		if(new_card.ethernet && !(hardware_flag & PROGRAM_CONSOLE))
			balloon_alert(user, "no wired network port!")
			return ITEM_INTERACT_BLOCKING
		replaced = network_card
	else
		return ITEM_INTERACT_BLOCKING
	if(!user.transferItemToLoc(part, src))
		return ITEM_INTERACT_BLOCKING
	if(istype(part, /obj/item/computer_hardware/processor_unit))
		processor_board = part
	else
		network_card = part
	if(replaced)
		user.put_in_hands(replaced)
	balloon_alert(user, "component installed")
	return ITEM_INTERACT_SUCCESS

/obj/item/modular_computer/crowbar_act(mob/living/user, obj/item/tool)
	if(!service_panel_open || enabled)
		return ..()
	var/list/parts = list(processor_board, network_card) - null
	if(!length(parts))
		balloon_alert(user, "no removable hardware!")
		return ITEM_INTERACT_BLOCKING
	var/obj/item/computer_hardware/part = tgui_input_list(user, "Remove a component", name, parts)
	if(!part || QDELETED(src) || QDELETED(part) || !service_panel_open || enabled || !user.Adjacent(physical))
		return ITEM_INTERACT_BLOCKING
	if(part == processor_board)
		processor_board = null
	else if(part == network_card)
		network_card = null
	else
		return ITEM_INTERACT_BLOCKING
	tool.play_tool_sound(src)
	user.put_in_hands(part)
	return ITEM_INTERACT_SUCCESS
