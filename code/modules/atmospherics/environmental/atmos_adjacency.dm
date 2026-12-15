/atom
	///Check if atmos can pass in this atom (ATMOS_PASS_YES, ATMOS_PASS_NO, ATMOS_PASS_DENSITY, ATMOS_PASS_PROC)
	var/can_atmos_pass = ATMOS_PASS_YES

/atom/proc/can_atmos_pass(turf/target_turf, vertical = FALSE)
	switch (can_atmos_pass)
		if (ATMOS_PASS_PROC)
			return ATMOS_PASS_YES
		if (ATMOS_PASS_DENSITY)
			return !density
		else
			return can_atmos_pass

/turf
	can_atmos_pass = ATMOS_PASS_NO

/turf/open
	can_atmos_pass = ATMOS_PASS_PROC

///Do NOT use this to see if 2 turfs are connected, it mutates state, and we cache that info anyhow.
///Use TURFS_CAN_SHARE or TURF_SHARES depending on your usecase
/turf/open/can_atmos_pass(turf/target_turf, vertical = FALSE)
	var/can_pass = TRUE
	var/direction = vertical ? get_dir_multiz(src, target_turf) : get_dir(src, target_turf)
	if(vertical && !(zAirOut(direction, target_turf) && target_turf.zAirIn(direction, src)))
		can_pass = FALSE
	if(blocks_air || target_turf.blocks_air)
		can_pass = FALSE
	//This path is a bit weird, if we're just checking with ourselves no sense asking objects on the turf
	if (target_turf == src)
		return can_pass


	for(var/obj/checked_object in contents + target_turf.contents)
		var/turf/other = checked_object.loc == src ? target_turf : src
		if(!CANATMOSPASS(checked_object, other, vertical))
			return FALSE
	return can_pass

/atom/movable/proc/block_superconductivity() // objects that block air and don't let superconductivity act
	return FALSE

/// This proc is a more deeply optimized version of immediate_calculate_adjacent_turfs
/// It contains dumbshit, and also stuff I just can't do at runtime
/// If you're not editing behavior, just read that proc. It's less bad
/turf/proc/immediate_calculate_adjacent_turfs()
	LAZYINITLIST(atmos_adjacent_turfs)
	var/canpass = (flags_1 & INITIALIZED_1) && !blocks_air && isopenturf(src)
	var/has_firedoor = locate(/obj/machinery/door/firedoor) in src
	for(var/direction in GLOB.cardinals_multiz)
		var/turf/open/neighbour = get_step_multiz(src, direction)
		if(!isopenturf(neighbour))
			continue
		var/vertical = (direction & (UP | DOWN))
		if(canpass && neighbour.air && CANATMOSPASS(src, neighbour, vertical) && CANATMOSPASS(neighbour, src, vertical))
			if(isspaceturf(neighbour))
				neighbour.update_air_ref(AIR_REF_SPACE_TURF)
			var/firelock_flags = (has_firedoor ? 1 : 0) | ((locate(/obj/machinery/door/firedoor) in neighbour) ? 2 : 0)
			atmos_adjacent_turfs[neighbour] = firelock_flags
			LAZYSET(neighbour.atmos_adjacent_turfs, src, ((firelock_flags & 1) << 1) | ((firelock_flags & 2) >> 1))
		else
			atmos_adjacent_turfs -= neighbour
			LAZYREMOVE(neighbour.atmos_adjacent_turfs, src)
		neighbour.__update_auxtools_turf_adjacency_info()
		SEND_SIGNAL(neighbour, COMSIG_TURF_CALCULATED_ADJACENT_ATMOS)
	UNSETEMPTY(atmos_adjacent_turfs)
	__update_auxtools_turf_adjacency_info()
	SEND_SIGNAL(src, COMSIG_TURF_CALCULATED_ADJACENT_ATMOS)

/**
 * returns a list of adjacent turfs that can share air with this one.
 * alldir includes adjacent diagonal tiles that can share
 * air with both of the related adjacent cardinal tiles
**/
/turf/proc/get_atmos_adjacent_turfs(alldir = 0)
	var/adjacent_turfs
	if (atmos_adjacent_turfs)
		adjacent_turfs = atmos_adjacent_turfs.Copy()
	else
		adjacent_turfs = list()

	if (!alldir)
		return adjacent_turfs

	var/turf/current_location = src

	for (var/direction in GLOB.diagonals_multiz)
		var/matching_directions = 0
		var/turf/checked_turf = get_step_multiz(current_location, direction)
		if(!checked_turf)
			continue

		for (var/check_direction in GLOB.cardinals_multiz)
			var/turf/secondary_turf = get_step(checked_turf, check_direction)
			if(!(secondary_turf in checked_turf.atmos_adjacent_turfs))
				continue

			if (secondary_turf in adjacent_turfs)
				matching_directions++

			if (matching_directions >= 2)
				adjacent_turfs += checked_turf
				break

	return adjacent_turfs

/atom/proc/air_update_turf(update = FALSE, remove = FALSE)
	if(!SSair.initialized) // I'm sorry for polutting user code, I'll do 10 hail giacom's
		return
	var/turf/local_turf = get_turf(loc)
	if(!local_turf)
		return
	local_turf.air_update_turf(update, remove)

/**
 * A helper proc for dealing with atmos changes
 *
 * Ok so this thing is pretty much used as a catch all for all the situations someone might wanna change something
 * About a turfs atmos. It's real clunky, and someone needs to clean it up, but not today.
 * Arguments:
 * * update - Has the state of the structures in the world changed? If so, update our adjacent atmos turf list, if not, don't.
 * * remove - Are you removing an active turf (Read wall), or adding one
*/
/turf/air_update_turf(update = FALSE, remove = FALSE)
	if(update && SSair.initialized)
		immediate_calculate_adjacent_turfs()

/atom/movable/proc/move_update_air(turf/target_turf)
	if(isturf(target_turf))
		target_turf.air_update_turf(TRUE, FALSE) //You're empty now
	air_update_turf(TRUE, TRUE) //You aren't

/atom/proc/atmos_spawn_air(text) //because a lot of people loves to copy paste awful code lets just make an easy proc to spawn your plasma fires
	var/turf/open/local_turf = get_turf(src)
	if(!istype(local_turf))
		return
	local_turf.atmos_spawn_air(text)

/turf/open/atmos_spawn_air(text)
	if(!text || !air)
		return

	var/datum/gas_mixture/turf_mixture = SSair.parse_gas_string(text, /datum/gas_mixture/turf)

	air.merge(turf_mixture)
