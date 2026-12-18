// A black coffin that closes around the closest target: sure to hit.
// The target can't move while it closes, and takes more damage for a while after.
spell/hado_90_kurohitsugi
	name = "Hado #90: Kurohitsugi"
	icon = 'hado_90_kurohitsugi_48x64.dmi'
	id = "spell_hado_90_kurohitsugi"
	layer = MOB_LAYER + 1 // over the target it encloses

	bound_width = 48
	bound_height = 64

	cost = SPELL_MANA_HADO_90_KUROHITSUGI
	cooldown = SPELL_CD_HADO_90_KUROHITSUGI
	range = SPELL_RANGE_HADO_90_KUROHITSUGI

	duration = SPELL_ANIM_HADO_90_KUROHITSUGI // lives as long as its animation
	damage_multiplier = alist((TYPE_PHYSICAL)=0, (TYPE_MAGIC)=3)
	damage_type = TYPE_MAGIC

	moves = FALSE
	collides = FALSE // only ever hits `target`

	// Closes around `victim`: pins it in place and marks it to take more damage.
	New(pixloc/loc, Dir, mob/caster, time=world.time, mob/victim)
		..(loc, Dir, caster, time)
		target = victim
		if(target)
			target.apply_aura(/aura/debuff/stun, SPELL_ANIM_HADO_90_KUROHITSUGI)
			target.apply_aura(/aura/debuff/hado_90_kurohitsugi)

	// The coffin has closed: deal the damage.
	on_expire()
		if(target && !target.is_dead)
			deal_damage(target)

	on_destroy()
		..()
		target = null


// +20 damage taken from every hit.
aura/debuff/hado_90_kurohitsugi
	name = "Kurohitsugi: Gravity"
	is_debuff = TRUE
	duration = AURA_DURATION_HADO_90_KUROHITSUGI

	on_before_damage(mob/m, dmg, type)
		return 20


mob/castable/verb/Kurohitsugi()
	set category = "Attacks"
	set name = "Hado #90: Kurohitsugi"

	var/mob/victim = closest_spell_target(SPELL_RANGE_HADO_90_KUROHITSUGI)
	if(!victim)
		client?.chat("log", "No target within range.")
		return
	if(!start_cast(/spell/hado_90_kurohitsugi))
		return

	// center the 48x64 coffin on the victim
	var/pixloc/center = bound_pixloc(victim, 0)
	var/spell/s = new /spell/hado_90_kurohitsugi(pixloc(center, vector(-24, -32)), SOUTH, src, world.time, victim)
	s.movement_loop()
