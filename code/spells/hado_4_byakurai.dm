// A fast bolt of white lightning that pierces everything in its path.
spell/beam/hado_4_byakurai
	icon = 'hado_4_byakurai_white.dmi'
	id = "spell_hado_4_byakurai"


mob/castable/verb/Byakurai()
	set category = "Attacks"
	set name = "Hado #4: Byakurai"
	cast_projectile(/spell/beam/hado_4_byakurai)
