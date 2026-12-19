spell/wide_projectile/getsuga_tensho
	icon = 'getsugatensho_96x32.dmi'
	id = "spell_getsuga"


// TODO: COmbine both bankai and shikai abilities within same verb, with a "in_bankai" switch.
mob/castable/verb/GetsugaTensho()
	set category = "Attacks"
	set name = "Getsuga Tensho"	

	var/spell/wide_projectile/getsuga_tensho/g
	if(spell_cooldown(/spell/wide_projectile/getsuga_tensho))
		return
	else
		g = new(bound_pixloc(usr,usr.dir), usr.dir, usr)
		g.rotate_towards(dir)
		g.movement_loop()
		spell_cooldown_update(g.type, g.cooldown)

spell/wide_projectile/getsuga_tensho_black
	icon = 'getsugatensho_black_96x32.dmi'
	id = "spell_getsuga_black"


mob/castable/verb/GetsugaTenshoBlack()
	set category = "Attacks"
	set name = "Getsuga Tensho Black"
	var/spell/wide_projectile/getsuga_tensho_black/g
	if(spell_cooldown(/spell/wide_projectile/getsuga_tensho_black))
		return
	else
		g = new(bound_pixloc(usr,usr.dir), usr.dir, usr)
		g.rotate_towards(dir)
		g.movement_loop()
		spell_cooldown_update(g.type, g.cooldown)