vfx/displacement/shockwave
	name = "shockwave"
	icon = 'assets/vfx/shockwave_large.dmi'
	
	var
		map_size = 256		// pixel size of the icon
		strength = 1		// 0..1, how hard to push
		radius = 8			// radius of outer edge when finished, in tiles.
		duration = 8		// deciseconds
		start_scale = 0.05	// scale at spawn. Small, but not zero.

	New(loc, strength, radius, duration)
		if(!isnull(strength)) src.strength = strength
		if(!isnull(radius)) src.radius = radius
		if(!isnull(duration)) src.duration = duration
		lifetime = src.duration
		..(loc)
		expand()

	proc
		expand()
			var
				ring_radius_px = map_size / 2 * SHOCKWAVE_RING_OUTER
				end_scale = (radius*world.icon_size) / ring_radius_px

				matrix/start = matrix().Scale(start_scale)
				matrix/end = matrix().Scale(end_scale)

			transform = start
			color = strength_matrix(strength)

			animate(src, transform = end, time = duration, easing = CUBIC_EASING | EASE_OUT)
			animate(src, color=strength_matrix(0), time=duration, easing = QUAD_EASING|EASE_IN, flags= ANIMATION_PARALLEL)

					
vfx/displacement/shockwave/soft
	name = "soft shockwave"
	icon = 'assets/vfx/shockwave_soft.dmi'
	map_size = 128
	radius = 4
	duration = 6


/// A pressure front: a crisp, hard-hitting outer edge with a long, smooth
/// falloff towards the centre. The edge reads as a clear ring while the
/// inside bends the world gently instead of showing a second line.
/obj/vfx/displacement/shockwave/front
	name = "shockwave front"
	icon = 'assets/vfx/shockwave_front.dmi'
	map_size = 256
	radius = 9
	duration = 9

/// A thin, crisp crest (sharp on both sides) with a decaying wave trailing
/// behind it towards the centre. The crest gives a distinct edge, and the trail
/// pulls and pushes the world in turn, so it ripples after the crest has passed.
/obj/vfx/displacement/shockwave/ripple
	name = "shockwave ripple"
	icon = 'assets/vfx/shockwave_ripple.dmi'
	map_size = 256
	radius = 10
	duration = 12
