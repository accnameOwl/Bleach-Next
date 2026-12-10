/**
* How to use:

mob/player/verb/spawn_vfx()
	new /vfx/displacement/shockwave/ripple(loc)

*/

#define DISPLACEMENT_PLANE 50
#define	DISPLACEMENT_RENDER_TARGET "*displacement_plane"
#define DISPLACEMENT_RENDER_TARGET_DEBUG "*displacement_plane_debug"

// max pixel offset of the game plane's displace filter (a map value of 0 or 255)
// Each shockwave scales its own strength below this with its color matrix.
#define DISPLACEMENT_FILTER_SIZE 24

// ---- Shockwave ----
#define SHOCKWAVE_MAP_SIZE 256
#define SOCKWAVE_RING_OUTER 0.95
#define DISPLACEMENT_NEUTRAL 0.502


vfx/displacement
	parent_type = /obj

	name = "displacement"
	plane = DISPLACEMENT_PLANE

	var/map_size = 0

	New(loc)
		if(map_size)
			pixel_x = -(map_size-world.icon_size)/2
			pixel_y = -(map_size-world.icon_size)/2
		..(loc)

	proc
		strength_matrix(str)
			var/offset = DISPLACEMENT_NEUTRAL * (1 - str)
			return list(
				str, 0, 0,
				0, str, 0,
				0, 0, 1,
				offset, offset, 0
			)

