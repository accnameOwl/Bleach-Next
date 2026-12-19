/**
 * A beam is a "head" (this spell), which moves and hits, and a trail of segments it leaves behind.
 *
 * Every `segment_length` pixels the head travels, a segment is dropped on the path:
 * segment n sits n segment lengths from the origin, along the beam's direction.
 * Segments are only turned (south-facing art -> travel direction), never scaled,
 * so the art keeps its pixels. Their positions depend on distance, not on steps or turfs,
 * so they tile without gaps or overlap at any step_speed, diagonals included.
 */
spell/beam
	name = "Beam"
	layer = MOB_LAYER + 0.1 // head draws over its own trail

	var
		trail_icon = null			// null: use the head's icon
		trail_state = ""
		segment_length = 32			// pixels between segments: the art's height
		trail_fade = 3				// deciseconds for each segment to fade once the head is gone
		trail_fade_stagger = 1		// deciseconds between segment fades, from the origin towards the head

		tmp/list/trail_segments		// /obj/spell_trail, from the origin to the head
		tmp/vector/segment_offset	// from one segment to the next
		tmp/matrix/segment_turn
		tmp/last_travelled = 0		// travelled() after the previous step

	movement_loop()
		..()
		trail_segments = list()
		var/vector/v = dir2vec(dir, 1)
		segment_offset = v * segment_length
		if(!directional_icon && (v.x || v.y))
			segment_turn = matrix(atan2(v), MATRIX_ROTATE)

	on_move()
		..()
		// The head now glides from `glide_start` to where it is. A segment is dropped as soon as
		// its front is behind the head's front at the start of that glide: it may show under the
		// head, never ahead of it, and the head glides on over it.
		var/glide_start = last_travelled
		last_travelled = travelled()
		while(length(trail_segments) * segment_length <= glide_start + 0.01) // 0.01: diagonal distances come out as 31.999...
			add_segment()

	on_destroy()
		..()
		// fill the path up to where the head stopped
		while(length(trail_segments) * segment_length < travelled())
			add_segment()

		var/delay = 0
		for(var/obj/spell_trail/segment as anything in trail_segments)
			fade_and_remove(segment, trail_fade, delay)
			delay += trail_fade_stagger
		trail_segments = null

	proc
		// Pixels the head has moved from its origin.
		travelled()
			var/vector/delta = vector(pixloc.x - origin.x, pixloc.y - origin.y)
			return delta.size

		add_segment()
			var/obj/spell_trail/segment = new
			segment.icon = trail_icon || icon
			segment.icon_state = trail_state
			segment.dir = dir
			segment.layer = layer - 0.05
			segment.transform = segment_turn
			segment.pixloc = pixloc(origin, segment_offset * length(trail_segments))
			trail_segments += segment

obj/spell_trail
	name = "trail"
	mouse_opacity = 0
	density = 0
	appearance_flags = PIXEL_SCALE
