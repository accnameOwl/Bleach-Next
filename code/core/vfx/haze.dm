/*
* A slow, looping shimmer, like heat rising off hot ground.
*
* There is only ever one of these. It loops forever and is shown on any number of
* turfs through their vis_contents, so every patch of haze pulses in sync. A shared
* animation is the right fit here (unlike shockwaves, which each need their own).
*
*     add_haze(turf)
*     remove_haze(turf)
*/
vfx/displacement/haze
	name = "heat haze"
	icon = 'icons/vfx/shockwave_soft.dmi'
	icon_state = "shockwave_soft"
	map_size = 128

	/// How much the map is scaled at the low and high points of a pulse.
	var/min_scale = 0.7
	var/max_scale = 1
	/// How hard it pushes at the low and high points of a pulse.
	var/min_strength = 0.15
	var/max_strength = 0.4
	/// Deciseconds for one half of a pulse (low to high).
	var/half_period = 12

	New(loc)
		..()
		pulse()

	proc
		pulse()
			var/matrix/low = matrix()
			low.Scale(min_scale)
			var/matrix/high = matrix()
			high.Scale(max_scale)

			transform = low
			color = strength_matrix(min_strength)
			animate(src, transform = high, color = strength_matrix(max_strength), time = half_period, loop = -1, easing = SINE_EASING)
			animate(transform = low, color = strength_matrix(min_strength), time = half_period, easing = SINE_EASING)

var/global/obj/vfx/displacement/haze/shared_haze

proc
	get_shared_haze()
		if(!shared_haze)
			shared_haze = new /obj/vfx/displacement/haze // nullspace: only seen through turfs' vis_contents
		return shared_haze

	add_haze(turf/T)
		var/obj/vfx/displacement/haze/H = get_shared_haze()
		if(!(H in T.vis_contents))
			T.vis_contents += H

	remove_haze(turf/T)
		T.vis_contents -= get_shared_haze()

	has_haze(turf/T)
		return shared_haze && (shared_haze in T.vis_contents)
