/**
 * Base type for Visual effects
 * 		o Not clickable
 * 		o Not dense
 * 		o Cleans itself up.
 * 
 **/
vfx
	name = "vfx"
	mouse_opacity = 0
	density = 0
	/// Deciseconds until the effect deletes itself. 0 = never (manage it yourself).
	var/lifetime = 0

	New(loc)
		..()
		if(istype(loc, /atom/movable))
			var/atom/movable/host = loc
			src.loc = null
			host.attach_vfx(src)

		if(lifetime > 0)
			spawn(lifetime)
				finish()
	proc
		finish()
			for(var/atom/a in vis_locs)
				a.vis_contents -= src
			animate(src)
			loc = null


atom/movable/proc
	attach_vfx(obj/vfx/V)
		V.appearance_flags |= RESET_TRANSFORM | RESET_COLOR | RESET_ALPHA
		vis_contents += V
		return V


/**
* How to use:

mob/player/verb/spawn_vfx()
	new /vfx/displacement/shockwave/ripple(loc)


*/