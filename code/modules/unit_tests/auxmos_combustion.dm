/datum/unit_test/auxmos_combustion/Run()
	var/turf/open/floor = run_loc_floor_bottom_left
	var/datum/gas_mixture/air = floor.return_air()
	var/datum/gas_mixture/original_air = allocate(/datum/gas_mixture)
	original_air.copy_from(air)
	var/datum/gas_mixture/fuel_mix = allocate(/datum/gas_mixture)
	fuel_mix.set_gas(/datum/gas/oxygen, 40)
	fuel_mix.set_gas(/datum/gas/plasma, 10)
	air.copy_from(fuel_mix)
	var/cold_result = air.react(floor)
	var/cold_plasma = air.get_moles(/datum/gas/plasma)

	air.set_temperature(1000)
	var/hot_result = air.react(floor)
	var/hot_plasma = air.get_moles(/datum/gas/plasma)
	var/created_hotspot = !!floor.active_hotspot
	qdel(floor.active_hotspot)
	air.copy_from(original_air)

	TEST_ASSERT(!cold_result && cold_plasma == 10, "Plasma mixed with air must remain unburned until heated.")
	TEST_ASSERT(hot_result && hot_plasma < cold_plasma, "Native plasma combustion must consume fuel.")
	TEST_ASSERT(created_hotspot, "Native plasma combustion must start a hotspot on the turf.")

	// This exercises both native callbacks with a holder that must not ignite a turf.
	fuel_mix.set_gas(/datum/gas/plasma, 0)
	fuel_mix.set_gas(/datum/gas/tritium, 10)
	fuel_mix.set_temperature(1000)
	var/datum/pipeline/pipe = allocate(/datum/pipeline)
	TEST_ASSERT(fuel_mix.react(pipe), "Native tritium combustion in a pipe must complete without a turf holder.")
	TEST_ASSERT(fuel_mix.get_moles(/datum/gas/tritium) < 10, "Native tritium combustion must consume fuel.")
