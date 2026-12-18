// A lightning blast that stuns the target in place.
spell/hado_63_raikouhou
	name = "Hado #63: Raikoho"
	icon = 'hado_63_raikouhou.dmi'
	id = "spell_hado_63_raikouhou"

	cost = SPELL_MANA_HADO_63_RAIKOHO
	cooldown = SPELL_CD_HADO_63_RAIKOHO

	duration = SECOND(2)
	damage_multiplier = alist((TYPE_PHYSICAL)=0, (TYPE_MAGIC)=2)
	damage_type = TYPE_MAGIC

	step_speed = 24

	on_hit(mob/m)
		if(deal_damage(m))
			m.apply_aura(/aura/debuff/stun)
		Destroy()


mob/castable/verb/Raikoho()
	set category = "Attacks"
	set name = "Hado #63: Raikoho"
	cast_projectile(/spell/hado_63_raikouhou)
