spell/bala
	icon = 'bala.dmi'
	id = "spell_bala"

	bound_y = 2
	bound_x = 3


mob/castable/verb/Bala()
	set category = "Attacks"
	set name = "Bala"
	var/spell/bala/bala = new(pixloc(usr), usr.dir, usr)
	bala.rotate_towards(dir)
	bala.movement_loop()