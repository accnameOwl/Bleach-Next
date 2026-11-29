
#define DAMAGETEXT_WIDTH 64

#define COLOR_REI "#03c2fc"
#define COLOR_REI_CRIT "#b503fc"
#define COLOR_ATK "#fc4503"
#define COLOR_ATK_CRIT "#d2fc03"
#define COLOR_DEF "#839196"
#define COLOR_HEAL "#13ad39"
#define COLOR_HEAL_CRIT "#4fd551ff"

proc/damage_text_color(text, damage_color="")
	return "<font color=[damage_color]>[text]</font>"

obj/damage_text
	var/timeout

	density = 0
	maptext_width = 64

	layer = EFFECTS_LAYER

	New(turf/loc, text, damage_type=0, crit = 0)
		..(loc)
		timeout = world.time + 10

		step_x += rand(-10,10)

		if(damage_type == TYPE_MAGIC)
			text = crit ? damage_text_color(text, COLOR_REI_CRIT) : damage_text_color(text, COLOR_REI)

		if(damage_type == TYPE_PHYSICAL)
			text = crit ? damage_text_color(text, COLOR_ATK_CRIT) : damage_text_color(text, COLOR_ATK)
		
		if(damage_type == TYPE_HEAL)
			text = crit ? damage_text_color(text, COLOR_HEAL_CRIT) : damage_text_color(text, COLOR_HEAL)

		maptext = Bold(text)
		animate(src, maptext_y=32, time=20, easing = SINE_EASING)

proc
	f_damage(turf/location, damage_text, damage_type=0, is_crit=FALSE)
		set waitfor = 0

		if(damage_text >= 1000000)
			damage_text = "[round(damage_text/1000000,0.005)]M"
		else if(damage_text>=1000)
			damage_text = "[round(damage_text/1000,0.005)]K"

		var/obj/damage_text/dt = new(location, damage_text, damage_type, is_crit)

		if(is_crit)
			dt.transform = matrix().Scale(2)

		var/duration = 20
		animate(dt, pixel_y=46, time=duration,easing=CIRCULAR_EASING|EASE_OUT)
		animate(dt, alpha=0,time=duration, easing=CIRCULAR_EASING|EASE_IN)

		var/timeout = world.time+duration
		while(dt && timeout > world.time)
			sleep(10/world.fps)
		dt = initial(dt)