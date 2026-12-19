// A lightning blast that stuns the target in place, leaving a trail of lightning behind it.
spell/beam/hado_63_raikouhou
	icon = 'hado_63_raikouhou.dmi'
	id = "spell_hado_63_raikouhou"
	directional_icon = TRUE // head and "trail" both have 4 directions
	trail_state = "trail"

	on_hit(mob/m)
		if(deal_damage(m))
			m.apply_aura(/aura/debuff/stun)
		Destroy()


mob/castable/verb/Raikoho()
	set category = "Attacks"
	set name = "Hado #63: Raikoho"
	cast_projectile(/spell/beam/hado_63_raikouhou)
