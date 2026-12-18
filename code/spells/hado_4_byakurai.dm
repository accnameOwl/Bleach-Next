// A fast bolt of white lightning that pierces everything in its path.
spell/beam/hado_4_byakurai
	name = "Hado #4: Byakurai"
	icon = 'hado_4_byakurai_white.dmi'
	id = "spell_hado_4_byakurai"

	cost = SPELL_MANA_HADO_4_BYAKURAI
	cooldown = SPELL_CD_HADO_4_BYAKURAI

	duration = SECOND(1)
	damage_multiplier = alist((TYPE_PHYSICAL)=0, (TYPE_MAGIC)=1)
	damage_type = TYPE_MAGIC

	step_speed = 32
	pierce = TRUE		// hits each mob once, and passes through obstacles


mob/castable/verb/Byakurai()
	set category = "Attacks"
	set name = "Hado #4: Byakurai"
	cast_projectile(/spell/beam/hado_4_byakurai)
