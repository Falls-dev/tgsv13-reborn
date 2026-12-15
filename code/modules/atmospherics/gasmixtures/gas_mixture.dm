GLOBAL_LIST_INIT(meta_gas_info, meta_gas_list())

/datum/gas_mixture
	var/initial_volume = CELL_VOLUME
	var/list/reaction_results = list()
	/// Auxmos uses this index to access the native gas mixture.
	var/_extools_pointer_gasmixture
	var/static/list/gas_meta

/datum/gas_mixture/New(volume)
	if(!isnull(volume))
		initial_volume = volume
	SSair.initialize_auxmos()
	__gasmixture_register()

/datum/gas_mixture/Del()
	__gasmixture_unregister()
	return ..()

/datum/gas_mixture/vv_edit_var(var_name, var_value)
	if(var_name == NAMEOF(src, _extools_pointer_gasmixture))
		return FALSE
	return ..()

/datum/gas_mixture/turf/New(volume)
	. = ..()
	set_min_heat_capacity(HEAT_CAPACITY_VACUUM)

/datum/gas_mixture/proc/get_moles(gas)
	if(ispath(gas, /datum/gas))
		var/datum/gas/gas_path = gas
		gas = initial(gas_path.id)
	return native_get_moles(gas)

/datum/gas_mixture/proc/set_gas(gas, amount)
	if(ispath(gas, /datum/gas))
		var/datum/gas/gas_path = gas
		gas = initial(gas_path.id)
	return native_set_moles(gas, max(0, amount))

/datum/gas_mixture/proc/adjust_gas(gas, amount)
	if(ispath(gas, /datum/gas))
		var/datum/gas/gas_path = gas
		gas = initial(gas_path.id)
	return native_adjust_moles(gas, amount)

/datum/gas_mixture/proc/get_gas_amounts()
	var/list/gas_amounts = list()
	for(var/gas_id in native_get_gases())
		var/gas_type = GLOB.gas_data.typepaths[gas_id]
		if(gas_type)
			gas_amounts[gas_type] = native_get_moles(gas_id)
	return gas_amounts

/datum/gas_mixture/proc/has_gas(gas, amount = 0)
	return get_moles(gas) > amount

/datum/gas_mixture/proc/adjust_multiple_gases(list/gases_moles)
	for(var/gas_id, amount in gases_moles)
		adjust_gas(gas_id, amount)

/datum/gas_mixture/proc/convert_gas(reactant, product, conversion_amount)
	adjust_gas(reactant, -conversion_amount)
	adjust_gas(product, conversion_amount)

/datum/gas_mixture/proc/remove(amount)
	if(amount <= 0 || !total_moles())
		return null
	var/datum/gas_mixture/removed = new(return_volume())
	__remove(removed, amount)
	return removed

/datum/gas_mixture/proc/remove_ratio(ratio)
	if(ratio <= 0 || !total_moles())
		return null
	var/datum/gas_mixture/removed = new(return_volume())
	__remove_ratio(removed, ratio)
	return removed

/datum/gas_mixture/proc/remove_specific(gas, amount)
	var/removed_moles = min(get_moles(gas), amount)
	if(removed_moles <= 0)
		return null
	var/datum/gas_mixture/removed = new(return_volume())
	removed.set_temperature(return_temperature())
	removed.set_gas(gas, removed_moles)
	adjust_gas(gas, -removed_moles)
	return removed

/datum/gas_mixture/proc/remove_specific_ratio(gas, ratio)
	return remove_specific(gas, get_moles(gas) * ratio)

/datum/gas_mixture/proc/equalize(datum/gas_mixture/other)
	equalize_all_gases_in_list(list(src, other))

/datum/gas_mixture/proc/copy()
	var/datum/gas_mixture/copied_mix = new(return_volume())
	copied_mix.copy_from(src)
	return copied_mix

/datum/gas_mixture/proc/copy_from(datum/gas_mixture/sample)
	if(sample)
		return native_copy_from(sample)

/datum/gas_mixture/proc/copy_from_ratio(datum/gas_mixture/sample, partial = 1)
	if(!sample)
		return
	native_copy_from(sample)
	multiply(partial)

/datum/gas_mixture/proc/merge(datum/gas_mixture/giver)
	if(!giver)
		return FALSE
	native_merge(giver)
	SEND_SIGNAL(src, COMSIG_GASMIX_MERGED)
	return TRUE

/datum/gas_mixture/proc/compare(datum/gas_mixture/sample)
	return native_compare(sample)

/datum/gas_mixture/proc/react(datum/holder)
	reaction_results.Cut()
	. = native_react(holder)
	if(.)
		SEND_SIGNAL(src, COMSIG_GASMIX_REACTED)

/datum/gas_mixture/proc/return_mass()
	var/total_mass = 0
	for(var/gas_id in native_get_gases())
		var/datum/gas/gas = GLOB.gas_data.datums[gas_id]
		total_mass += native_get_moles(gas_id) * gas.molar_mass
	return total_mass

/datum/gas_mixture/proc/return_visuals(turf/z_context)
	var/list/output
	GAS_OVERLAYS(get_gas_amounts(), output, z_context)
	return output

/datum/gas_mixture/proc/get_breath_partial_pressure(gas_mole_count)
	return (gas_mole_count * R_IDEAL_GAS_EQUATION * return_temperature()) / BREATH_VOLUME

/datum/gas_mixture/proc/gas_pressure_minimum_transfer(datum/gas_mixture/output_air)
	var/resulting_energy = output_air.thermal_energy() + (MOLAR_ACCURACY / total_moles() * thermal_energy())
	var/resulting_capacity = output_air.heat_capacity() + (MOLAR_ACCURACY / total_moles() * heat_capacity())
	return (output_air.total_moles() + MOLAR_ACCURACY) * R_IDEAL_GAS_EQUATION * (resulting_energy / resulting_capacity) / output_air.return_volume()

/datum/gas_mixture/proc/gas_pressure_calculate(datum/gas_mixture/output_air, target_pressure, ignore_temperature = FALSE)
	// So we don't need to iterate the gaslist multiple times.
	var/our_moles = total_moles()
	var/output_moles = output_air.total_moles()
	var/output_pressure = output_air.return_pressure()

	if(our_moles <= 0 || return_temperature() <= 0)
		return FALSE

	var/pressure_delta = 0
	if(output_air.return_temperature() <= 0 || output_moles <= 0)
		ignore_temperature = TRUE
		pressure_delta = target_pressure
	else
		pressure_delta = target_pressure - output_pressure

	if(pressure_delta < 0.01 || gas_pressure_minimum_transfer(output_air) > target_pressure)
		return FALSE

	if(ignore_temperature)
		return (pressure_delta*output_air.return_volume())/(return_temperature() * R_IDEAL_GAS_EQUATION)

	// Lower and upper bound for the moles we must transfer to reach the pressure. The answer is bound to be here somewhere.
	var/pv = target_pressure * output_air.return_volume()
	/// The PV/R part in the equation we will use later. Counted early because pv/(r*t) might not be equal to pv/r/t, messing our lower and upper limit.
	var/pvr = pv / R_IDEAL_GAS_EQUATION
	// These works by assuming our gas has extremely high heat capacity
	// and the resultant gasmix will hit either the highest or lowest temperature possible.

	/// This is the true lower limit, but numbers still can get lower than this due to floats.
	var/lower_limit = max((pvr / max(return_temperature(), output_air.return_temperature())) - output_moles, 0)
	var/upper_limit = (pvr / min(return_temperature(), output_air.return_temperature())) - output_moles // In theory this should never go below zero, the pressure_delta check above should account for this.

	lower_limit = max(lower_limit - ATMOS_PRESSURE_ERROR_TOLERANCE, 0)
	upper_limit += ATMOS_PRESSURE_ERROR_TOLERANCE

	/*
	 * We have PV=nRT as a nice formula, we can rearrange it into nT = PV/R
	 * But now both n and T can change, since any incoming moles also change our temperature.
	 * So we need to unify both our n and T, somehow.
	 *
	 * We can rewrite T as (our old thermal energy + incoming thermal energy) divided by (our old heat capacity + incoming heat capacity)
	 * T = (W1 + n/N2 * W2) / (C1 + n/N2 * C2). C being heat capacity, W being work, N being total moles.
	 *
	 * In total we now have our equation be: (N1 + n) * (W1 + n/N2 * W2) / (C1 + n/N2 * C2) = PV/R
	 * Now you can rearrange this and find out that it's a quadratic equation and pretty much solvable with the formula. Will be a bit messy though.
	 *
	 * W2/N2n^2 +
	 * (N1*W2/N2)n + W1n - ((PV/R)*C2/N2)n +
	 * (-(PV/R)*C1) + N1W1 = 0
	 *
	 * We will represent each of these terms with A, B, and C. A for the n^2 part, B for the n^1 part, and C for the n^0 part.
	 * We then put this into the famous (-b +/- sqrt(b^2-4ac)) / 2a formula.
	 *
	 * Oh, and one more thing. By "our" we mean the gasmix in the argument. We are the incoming one here. We are number 2, target is number 1.
	 * If all this counting fucks up, we revert first to Newton's approximation, then the old simple formula.
	 */

	// Our thermal energy and moles
	var/w2 = thermal_energy()
	var/n2 = our_moles
	var/c2 = heat_capacity()

	// Target thermal energy and moles
	var/w1 = output_air.thermal_energy()
	var/n1 = output_moles
	var/c1 = output_air.heat_capacity()

	/// x^2 in the quadratic
	var/a_value = w2/n2
	/// x^1 in the quadratic
	var/b_value = ((n1*w2)/n2) + w1 - (pvr*c2/n2)
	/// x^0 in the quadratic
	var/c_value = (-1*pvr*c1) + n1 * w1

	. = gas_pressure_quadratic(a_value, b_value, c_value, lower_limit, upper_limit)
	if(.)
		return
	. = gas_pressure_approximate(a_value, b_value, c_value, lower_limit, upper_limit)
	if(.)
		return
	// Inaccurate and will probably explode but whatever.
	return (pressure_delta*output_air.return_volume())/(return_temperature() * R_IDEAL_GAS_EQUATION)

/datum/gas_mixture/proc/gas_pressure_quadratic(a, b, c, lower_limit, upper_limit)
	var/solution
	if(IS_FINITE(a) && IS_FINITE(b) && IS_FINITE(c))
		solution = max(SolveQuadratic(a, b, c))
		if(solution > lower_limit && solution < upper_limit) //SolveQuadratic can return empty lists so be careful here
			return solution
	stack_trace("Failed to solve pressure quadratic equation. A: [a]. B: [b]. C:[c]. Current value = [solution]. Expected lower limit: [lower_limit]. Expected upper limit: [upper_limit].")
	return FALSE

/datum/gas_mixture/proc/gas_pressure_approximate(a, b, c, lower_limit, upper_limit)
	var/solution
	if(IS_FINITE(a) && IS_FINITE(b) && IS_FINITE(c))
		// We start at the extrema of the equation, added by a number.
		// This way we will hopefully always converge on the positive root, while starting at a reasonable number.
		solution = (-b / (2 * a)) + 200
		for (var/iteration in 1 to ATMOS_PRESSURE_APPROXIMATION_ITERATIONS)
			var/diff = (a*solution**2 + b*solution + c) / (2*a*solution + b) // f(sol) / f'(sol)
			solution -= diff // xn+1 = xn - f(sol) / f'(sol)
			if(abs(diff) < MOLAR_ACCURACY && (solution > lower_limit) && (solution < upper_limit))
				return solution
	stack_trace("Newton's Approximation for pressure failed after [ATMOS_PRESSURE_APPROXIMATION_ITERATIONS] iterations. A: [a]. B: [b]. C:[c]. Current value: [solution]. Expected lower limit: [lower_limit]. Expected upper limit: [upper_limit].")
	return FALSE

/datum/gas_mixture/proc/pump_gas_to(datum/gas_mixture/output_air, target_pressure, specific_gas = null, datum/gas_mixture/output_pipenet_air = null)
	var/datum/gas_mixture/input_air = specific_gas ? remove_specific_ratio(specific_gas, 1) : src
	var/temperature_delta = abs(input_air.return_temperature() - output_air.return_temperature())
	var/datum/gas_mixture/removed

	var/transfer_moles_output = input_air.gas_pressure_calculate(output_air, target_pressure, temperature_delta <= 5)
	var/transfer_moles_pipenet = output_pipenet_air?.return_volume() ? input_air.gas_pressure_calculate(output_pipenet_air, target_pressure, temperature_delta <= 5) : 0
	var/transfer_moles = max(transfer_moles_output, transfer_moles_pipenet)

	if(specific_gas)
		removed = input_air.remove_specific(specific_gas, transfer_moles)
		merge(input_air) // Merge the remaining gas back to the input node
	else
		removed = input_air.remove(transfer_moles)

	if(!removed)
		return FALSE

	output_air.merge(removed)
	return removed

/datum/gas_mixture/proc/release_gas_to(datum/gas_mixture/output_air, target_pressure, rate=1, datum/gas_mixture/output_pipenet_air = null)
	var/output_starting_pressure = output_air.return_pressure()
	var/input_starting_pressure = return_pressure()

	//Need at least 10 KPa difference to overcome friction in the mechanism
	if(output_starting_pressure >= min(target_pressure, input_starting_pressure-10))
		return FALSE
	//Can not have a pressure delta that would cause output_pressure > input_pressure
	target_pressure = output_starting_pressure + min(target_pressure - output_starting_pressure, (input_starting_pressure - output_starting_pressure)/2)
	var/temperature_delta = abs(return_temperature() - output_air.return_temperature())

	var/transfer_moles_output = gas_pressure_calculate(output_air, target_pressure, temperature_delta <= 5)
	var/transfer_moles_pipenet = output_pipenet_air?.return_volume() ? gas_pressure_calculate(output_pipenet_air, target_pressure, temperature_delta <= 5) : 0
	var/transfer_moles = max(transfer_moles_output, transfer_moles_pipenet)

	//Actually transfer the gas
	var/datum/gas_mixture/removed = remove(transfer_moles * rate)

	if(!removed)
		return FALSE

	output_air.merge(removed)
	return TRUE

/datum/gas_mixture/proc/add_gas_up_to_pressure(gas_type, mol_count, max_pressure = ONE_ATMOSPHERE)
	adjust_gas(gas_type, mol_count)
	return remove_moles_beyond_excess_pressure(max_pressure)

/datum/gas_mixture/proc/add_gases_up_to_pressure(gas_list, max_pressure = ONE_ATMOSPHERE)
	adjust_multiple_gases(gas_list)
	return remove_moles_beyond_excess_pressure(max_pressure)

/datum/gas_mixture/proc/remove_moles_beyond_excess_pressure(max_pressure = ONE_ATMOSPHERE)
	if(return_pressure() <= max_pressure)
		return null

	var/expected_mols = (max_pressure * return_volume()) / (R_IDEAL_GAS_EQUATION  * return_temperature())
	var/datum/gas_mixture/excess_air = remove(total_moles() - expected_mols)
	return excess_air

/datum/gas_mixture/proc/electrolyze(working_power = 0, electrolyzer_args = list())
	for(var/reaction in GLOB.electrolyzer_reactions)
		var/datum/gas_reaction/electrolyzer/current_reaction = GLOB.electrolyzer_reactions[reaction]

		if(!current_reaction.reaction_check(air_mixture = src, electrolyzer_args = electrolyzer_args))
			continue

		current_reaction.react(air_mixture = src, working_power = working_power, electrolyzer_args = electrolyzer_args)

/datum/gas_mixture/proc/to_string()
	var/list/cached_moles = get_gas_amounts()
	var/rounded_temp = round(return_temperature(), 0.01)

	var/list/atmos_contents = list()
	var/temperature_str = "TEMP=[num2text(rounded_temp)]"

	if(!length(cached_moles) || total_moles() < 0.01)
		return temperature_str

	var/list/cached_gas_id = GAS_META[META_GAS_ID]
	for(var/gas_id, gas_moles in cached_moles)
		gas_moles = round(gas_moles, 0.01)
		if(gas_moles >= 0.01)
			atmos_contents += "[cached_gas_id[gas_id]]=[num2text(gas_moles)]"

	atmos_contents += temperature_str
	return atmos_contents.Join(";")

/datum/gas_mixture/proc/check_gases(list/acceptable_gas_bounds, extraneous_gas_limit = 0.1)
	SHOULD_BE_PURE(TRUE)

	var/list/gases_to_check = acceptable_gas_bounds.Copy() // thank you spaceman
	var/list/cached_moles = get_gas_amounts()
	for(var/id, gas_moles in cached_moles)
		if(!(id in gases_to_check))
			if(gas_moles > extraneous_gas_limit)
				return FALSE
			continue
		var/list/boundaries = gases_to_check[id]
		if(boundaries && !ISINRANGE(gas_moles, boundaries[1], boundaries[2]))
			return FALSE
		gases_to_check -= id
	///Check that gases absent from the turf have a lower boundary of zero or none at all, otherwise return FALSE
	for(var/id in gases_to_check)
		var/list/boundaries = gases_to_check[id]
		if(boundaries && boundaries[1] > 0)
			return FALSE
	return TRUE
