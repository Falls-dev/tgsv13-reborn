# Atmospherics

Auxmos handles gas mixtures, turf diffusion, pressure equalization, planetary air, and reactions. Dream Maker supplies the turf adjacency graph, manages devices and pipe networks, and handles effects such as gas overlays, pressure movement, and hotspots.

On Windows the runtime loads the repository's `auxmos.dll` from Celadon Shiptest. On Linux it looks for `libauxmos.so`. The donor pins Auxmos v2.5.5.3 with the `citadel_reactions` and `katmos` features.

## Gas mixtures

- Use `get_moles`, `set_gas`, and `adjust_gas` to read and change individual gases. These accept a gas type path or its string ID.
- Use `get_gas_amounts()` for an associative snapshot keyed by gas type path. Read a fresh snapshot after mutating a mixture.
- Read temperature, volume, and pressure with `return_temperature()`, `return_volume()`, and `return_pressure()`. Use `set_temperature` and `set_volume` to update them.
- Use `equalize_all_gases_in_list` to distribute gas across a network in proportion to each mixture's volume.
- Define gases under `/datum/gas`. Their ID is the native registry key. Maps and fixtures can use gas strings such as `o2=22;n2=82;TEMP=293.15`. Existing strings that use `hydrogen` are accepted alongside `h2`.

## Turfs and machinery

Open turfs register a gas mixture with Auxmos. Space uses an immutable vacuum. Changing a turf or an obstacle updates the affected adjacency graph before the next simulation pass. Preserve a turf's mixture handle when changing its contents so its native graph entry stays valid.

Portable canisters and piped equipment use the same native gas mixtures. Canister types declare their initial gas with `gas_type`, or override `create_gas()` for a blend.
