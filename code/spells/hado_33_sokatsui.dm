// Shakkaho's bigger sibling: a blue fire blast with more smoke,
// which also surges the caster's reiatsu.
spell/hado_33_sokatsui
	parent_type = /spell/hado_31_shakkaho

	icon = 'hado_33_sokatsui.dmi'
	id = "spell_hado_33_sokatsui"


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
