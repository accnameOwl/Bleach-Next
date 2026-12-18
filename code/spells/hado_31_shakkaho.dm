// A ball of fire that explodes on impact, knocking the target back.
spell/hado_31_shakkaho
	name = "Hado #31: Shakkaho"
	icon = 'hado_31_shakkaho.dmi'
	id = "spell_hado_31_shakkaho"

	cost = SPELL_MANA_HADO_31_SHAKKAHO
	cooldown = SPELL_CD_HADO_31_SHAKKAHO

	duration = SECOND(2)
	damage_multiplier = alist((TYPE_PHYSICAL)=0, (TYPE_MAGIC)=1.3)
	damage_type = TYPE_MAGIC

	step_speed = 20

	var
		smoke_scale = 1
		knockback = SPELL_KNOCKBACK_HADO_31_SHAKKAHO

	on_hit(mob/m)
		explode(m)

	on_obstacle(atom/a)
		explode()

	proc
		// Damages and knocks back `target` (if any), then leaves a ripple and smoke.
		explode(mob/target)
			var/pixloc/center = bound_pixloc(src, 0)

			if(target)
				if(deal_damage(target))
					target.knockback(dir, knockback)

			// The displacement vfx isn't part of the build yet: looked up at runtime so it's skipped until it is.
			var/ripple_type = text2path("/vfx/displacement/shockwave/ripple")
			if(ripple_type)
				var/atom/movable/ripple = new ripple_type(loc, 0.6, 2 * smoke_scale, 8)
				ripple.pixloc = pixloc(center, vector(-world.icon_size/2, -world.icon_size/2))
			spawn_smoke(center, smoke_scale)

			Destroy()


mob/castable/verb/Shakkaho()
	set category = "Attacks"
	set name = "Hado #31: Shakkaho"
	cast_projectile(/spell/hado_31_shakkaho)
