// Shakkaho's bigger sibling: a blue fire blast with more smoke,
// which also surges the caster's reiatsu.
spell/hado_33_sokatsui
	parent_type = /spell/hado_31_shakkaho

	name = "Hado #33: Sokatsui"
	icon = 'hado_33_sokatsui.dmi'
	id = "spell_hado_33_sokatsui"

	cost = SPELL_MANA_HADO_33_SOKATSUI
	cooldown = SPELL_CD_HADO_33_SOKATSUI

	damage_multiplier = alist((TYPE_PHYSICAL)=0, (TYPE_MAGIC)=1.6)

	smoke_scale = 1.5

	// This icon has 4 directions of its own, so it faces the right way without turning.
	rotate_towards(Dir)
		return


// +10% reiatsu for the caster.
aura/buff/hado_33_sokatsui
	name = "Sokatsui: Reiatsu surge"
	duration = AURA_DURATION_HADO_33_SOKATSUI

	var/amount = 0

	on_apply(mob/m)
		..(m)
		amount = m.stat_reiatsu * 0.10
		m.stat_reiatsu += amount
		m.client?.dirty_stat("stat_reiatsu")

	on_remove(mob/m)
		m.stat_reiatsu -= amount
		m.client?.dirty_stat("stat_reiatsu")


mob/castable/verb/Sokatsui()
	set category = "Attacks"
	set name = "Hado #33: Sokatsui"
	if(cast_projectile(/spell/hado_33_sokatsui))
		apply_aura(/aura/buff/hado_33_sokatsui)
