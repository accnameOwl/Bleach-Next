spell/wide_projectile/nake
	icon = 'nake_96x32.dmi'
	id = "spell_nake"


mob/castable/verb/Nake()
	set category = "Attacks"
	set name = "Sing"
	var/spell/wide_projectile/nake/g = new(bound_pixloc(src,usr.dir), src.dir, src)
	g.rotate_towards(dir)
	g.movement_loop()