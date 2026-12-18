/*
* A burst of smoke: a few puffs that swell, drift upwards and fade out.
*
*     spawn_smoke(pixloc, scale)
*
* `scale` grows the puffs and how far they spread (1 = about a tile across).
* The art is a placeholder puff in assets/vfx/smoke.dmi.
*/
vfx/smoke
	parent_type = /obj
	name = "smoke"
	icon = 'smoke.dmi'
	icon_state = "smoke"
	layer = MOB_LAYER + 1
	mouse_opacity = 0
	density = 0
	appearance_flags = PIXEL_SCALE

	/// Deciseconds from spawn until the puff has faded out.
	var/lifetime = 10

	New(pixloc/where, scale = 1, lifetime = null)
		..()
		if(!isnull(lifetime))
			src.lifetime = lifetime
		pixloc = where
		puff(scale)

	proc
		puff(scale)
			set waitfor = FALSE
			var/matrix/start = matrix().Scale(0.4 * scale)
			var/matrix/end = matrix().Scale(1.3 * scale)
			end.Turn(rand(-40, 40))

			transform = start
			alpha = 220
			animate(src, transform = end, pixel_y = pixel_y + round(8 * scale), time = lifetime, easing = QUAD_EASING | EASE_OUT)
			animate(src, alpha = 0, time = lifetime, easing = QUAD_EASING | EASE_IN, flags = ANIMATION_PARALLEL)
			sleep(lifetime)
			loc = null

/// `center` is the pixel the smoke centres on.
proc/spawn_smoke(pixloc/center, scale = 1, puffs = 5)
	if(!center)
		return
	var/spread = round(10 * scale)
	for(var/i in 1 to puffs)
		// a puff's pixloc is its bottom-left corner, so shift by half its 32x32 size
		var/vector/offset = vector(rand(-spread, spread) - 16, rand(-spread, spread) - 16)
		new /vfx/smoke(pixloc(center, offset), scale * rand(80, 120) / 100, rand(8, 13))
