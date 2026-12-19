/**
 * A beam is 2 objects: the "head" (this spell), which moves and hits,
 * and the "trail", which stays at the origin and is stretched to reach the head.
 *
 * The trail uses the same south-facing art as other spells: it is scaled along
 * its length, shifted so it starts at the origin, then turned towards the head.
 */
spell/beam
	name = "Beam"
	layer = MOB_LAYER + 0.1 // head draws over its own trail

	var
		obj/spell_trail/trail_obj

		trail_icon = null		// null: use the head's icon
		trail_state = ""
		trail_width = 1			// sideways scale of the trail
		trail_fade = 3			// deciseconds for the trail to fade once the head is gone

	movement_loop()
		..()
		trail_obj = new
		trail_obj.icon = trail_icon || icon
		trail_obj.icon_state = trail_state
		trail_obj.dir = dir
		trail_obj.layer = layer - 0.05
		trail_obj.pixloc = origin
		trail_obj.alpha = 0 // nothing to show until the head has moved

	on_move()
		..()
		update_trail()

	on_destroy()
		..()
		fade_and_remove(trail_obj, trail_fade)
		trail_obj = null

	proc
		// Stretches the trail from the origin to the head's current position.
		update_trail()
			if(!trail_obj)
				return
			var/vector/delta = vector(pixloc.x - origin.x, pixloc.y - origin.y)
			var/length = delta.size
			if(!length)
				return

			var/angle = atan2(delta)
			var/matrix/m = matrix()
			if(directional_icon)
				m.Turn(-angle)	// art already faces the travel direction: turn it south first, as the steps below expect
			m.Scale(trail_width, length / world.icon_size)	// stretch along the beam (the art's y axis)
			m.Translate(0, -length / 2)						// start at the origin instead of centered on it
			m.Turn(angle)									// south-facing art -> travel direction

			// the head glides over step_delay, so the trail follows at the same pace
			animate(trail_obj, transform = m, alpha = 255, time = step_delay)

obj/spell_trail
	name = "trail"
	mouse_opacity = 0
	density = 0
	appearance_flags = PIXEL_SCALE | LONG_GLIDE
