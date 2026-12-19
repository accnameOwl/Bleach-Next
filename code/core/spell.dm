atom
	var
		spell_immune = FALSE

mob
	var
		spell/active_spell = null

	proc
		try_cast(spell/s, atom/target)
			var/error = s.validate(src, target)
			if(error)
				client?.chat("log", error)
				return CLICK_HANDLED

			s.cast(src, target)
			if(!s.keep_armed)
				active_spell = null

			return CLICK_HANDLED

		// Cooldowns are tracked in `spell_cd` (mob.dm), keyed by spell type.
		// returns TRUE while the spell type is still cooling down.
		spell_cooldown(st)
			var/t = spell_cd && spell_cd[st]
			return t && t > world.time

		spell_cooldown_update(st, dur)
			spell_cd[st] = world.time+dur

		/**
		 * Checks cooldown and reishi(mana) for a spell type, and pays for it.
		 * Reads `cost` and `cooldown` from the spell table (spells.json), so no instance is needed.
		 * returns TRUE if the spell may be cast.
		 */
		start_cast(spell_type)
			var/spell/S = spell_type
			var/spell_name = spell_value(spell_type, "name") || initial(S.name)
			if(is_dead)
				return FALSE
			if(spell_cooldown(spell_type))
				client?.chat("log", "[spell_name] is not ready.")
				return FALSE
			var/cost = spell_value(spell_type, "cost")
			if(isnull(cost))
				cost = initial(S.cost)
			if(mana < cost)
				client?.chat("log", "Not enough reishi to cast [spell_name].")
				return FALSE

			var/cooldown = spell_value(spell_type, "cooldown")
			if(isnull(cooldown))
				cooldown = initial(S.cooldown)

			mana -= cost
			client?.dirty_stat("mana")
			spell_cooldown_update(spell_type, cooldown)
			return TRUE

		/**
		 * Where a spell of `spell_type` spawns: centered just in front of the caster's sprite.
		 * Goes by the sprite (one tile, drawn bound_x/bound_y before the bounding box),
		 * not the smaller bounding box, so the spell lines up with what players see.
		 * Assumes the spell's bound_x/bound_y are 0.
		 */
		spell_spawn_pixloc(spell_type, Dir = dir)
			var/spell/S = spell_type
			var/w = initial(S.bound_width)
			var/h = initial(S.bound_height)
			var/half = world.icon_size / 2
			var/vector/v = dir2vec(Dir, 1)
			var/pixloc/sprite_center = pixloc(src, -bound_x + half, -bound_y + half)
			return pixloc(sprite_center, vector(-w/2 + v.x*(half + w/2), -h/2 + v.y*(half + h/2)))

		// Pays for and fires a projectile spell in `Dir`. returns the spell, or null.
		cast_projectile(spell_type, Dir = dir)
			if(!start_cast(spell_type))
				return null
			var/spell/s = new spell_type(spell_spawn_pixloc(spell_type, Dir), Dir, src)
			s.rotate_towards(Dir)
			s.movement_loop()
			return s

		// Closest mob that spells can hit, within `range` pixels of src's bounds.
		closest_spell_target(range)
			var/mob/closest
			var/closest_dist = 1#INF
			var/pixloc/center = bound_pixloc(src, 0)
			for(var/mob/m in obounds(src, range))
				if(!spell_can_target(m))
					continue
				var/vector/delta = bound_pixloc(m, 0) - center
				if(delta.size < closest_dist)
					closest_dist = delta.size
					closest = m
			return closest

		// Whether src may be hit by spells cast by `caster`.
		spell_can_target(mob/m, mob/caster = src)
			if(!m || m == caster)
				return FALSE
			if(istype(m, /spell) || istype(m, /actor))
				return FALSE
			if(m.is_dead || m.spell_immune || IMMUNE_TO_DAMAGE(m))
				return FALSE
			return TRUE

		// Pushes src `dist` pixels in `Dir` (diagonals too). Works on stunned mobs too.
		knockback(Dir, dist)
			if(!Dir || !dist)
				return
			force_step(dir2vec(Dir, dist))

// The value `spell_type` has for `key` in spells.json (by the spell's `id`), or null if it isn't set.
proc/spell_value(spell_type, key)
	var/spell/S = spell_type
	return json_spells.get(initial(S.id), key)

/**
 * The template of spells.json: each entry is keyed by a spell's `id`.
 * Only vars an entry has are set on the spell; the rest keep the spell type's values.
 * A var that only some spells have (e.g. knockback) goes on those spells' entries only.
 *
 * Times are in deciseconds, distances in pixels.
 * damage_type is "physical" or "magic"; damage_multiplier is {"physical": x, "magic": y}.
 */
json/table/spell
	var
		name
		cost
		cooldown
		range
		duration
		damage_type
		damage_multiplier
		step_speed
		pierce
		knockback		// /spell/hado_31_shakkaho and subtypes
		smoke_scale		// /spell/hado_31_shakkaho and subtypes

	// json has no number keys or constants: turn the names into TYPE_* values
	convert(key, value)
		switch(key)
			if("damage_type")
				return damage_type_from_name(value)
			if("damage_multiplier") // a new alist per spell, keyed by TYPE_*
				return alist(
					(TYPE_PHYSICAL) = value["physical"] || 0,
					(TYPE_MAGIC) = value["magic"] || 0,
				)
		return value

	proc/damage_type_from_name(type_name)
		switch(type_name)
			if("physical")	return TYPE_PHYSICAL
			if("magic")		return TYPE_MAGIC
			if("heal")		return TYPE_HEAL
		world.log << "spells.json: unknown damage_type \"[type_name]\""
		return TYPE_PHYSICAL

spell/var/const
	DESTROY_ON_BUMP
	TRAIL = 2
	DETONATE = 4

spell
	parent_type = /mob
	layer = MOB_LAYER
	density = 0 // hits are found with obounds() in check_hits(), so spells never block or get blocked.
	// /mob sets bound_x = 10 (Bleach Next.dm): undone so the bounds match the icon.
	bound_x = 0
	bound_y = 0
	bound_width = 32
	bound_height = 32
	var
		id

		directional_icon = FALSE // the icon has its own N/S/E/W states: faced with `dir`, not turned with `transform`.

		duration = 0
		start_time
		end_time = 0

		// The values below are defaults: each spell's own come from its entry in spells.json (see /json/table/spell).
		cost = 0 // reishi(mana) per cast.
		cooldown = 0
		range = 0
		keep_armed = FALSE // if a spell is kept in hand to be cast.

		pierce = FALSE // passes through mobs and obstacles instead of stopping at the first one.
		obstacle_inset = 8 // pixels trimmed off each side when checking for walls, so grazing one doesn't count.
		collides = TRUE // FALSE: never looks for hits (stationary or scripted spells).
		moves = TRUE // FALSE: stays where it was spawned.

		list/valid_target_types = list(/mob, /obj, /turf)
		list/blocked_target_types = list(/spell, /item, /obj/hud)


		mob/owner
		pixloc/origin // where the spell was spawned.
		tmp/list/hit_mobs // mobs already hit, so piercing spells hit each one once.

		move_flags = 0

		damage_type
		damage

		//default is scaled off of physical damage.
		alist/damage_multiplier = alist((TYPE_PHYSICAL)=1, (TYPE_MAGIC)=0)

	New(pixloc/loc, Dir, mob/caster, time=world.time)
		. = ..()
		json_spells.apply(id, src) // values from spells.json, before they are used below
		src.pixloc = loc
		src.origin = src.pixloc
		src.owner = caster
		src.hit_mobs = list()
		dir = Dir

		end_time = (start_time=time)+duration

		if(caster)
			set_damage(caster.damage_summary())

	Tick()
		if(expired())
			on_expire()
			Destroy()
			return

		if(moves && dir && can_step())
			// a unit vector, so diagonal steps are step_speed long too, not step_speed on each axis
			if(src.Step(dir2vec(dir, 1)))
				on_move()
				if(move_flags & TRAIL)
					trail()
			else
				on_obstacle(null) // blocked, e.g. by the map edge

		if(collides)
			check_hits()

	// A mob walked into the spell.
	on_crossed(atom/movable/obstacle)
		if(collides && ismob(obstacle) && can_hit(obstacle))
			hit_mobs += obstacle
			on_hit(obstacle)

	proc
		type_ok(target_type)
			for(var/t in blocked_target_types)
				if(istype(target_type,t)) return FALSE
			for(var/t in valid_target_types)
				if(istype(target_type, t)) return TRUE
			return FALSE

		validate(mob/caster, atom/target)
			if(!target)
				return "Nothing there."
			if(!type_ok(target.type))
				return "You can't target that with  [name]."
			if(caster.spell_cooldown(type))
				return "[src.name] no ready"
			if(get_dist(caster,target) > range)
				return "Not in range"
			return null

		// TODO: Not sure how to handle this (?)
		cast()
			return

		rotate_towards(Dir = dir)
			if(directional_icon)
				return
			var/vector/spawn_direction = dir2vec(Dir, 1)
			if(spawn_direction.x||spawn_direction.y)
				transform = matrix(atan2(spawn_direction), MATRIX_ROTATE)

		Destroy()
			on_destroy()
			if(src in Tickers)
				Tickers -= src
			owner = null
			hit_mobs = null
			auras = null
			Del()

		expired()
			return (world.time >= end_time)

		time_left()
			return end_time-start_time

		/**
		 * the arguments has to be calculated before passed as arg. Either one could be 0-1#INF, multiplied by damage_multiplier
		 *
		 * @param alist((TYPE_PHYSICAL)=0, (TYPE_MAGIC)=0), as returned by mob.damage_summary()
		 */
		set_damage(alist/dam = null)
			if(isnull(dam))
				world.log << EXCEPTION("Couldn't find content inside dam")
				return
			else
				damage = (dam[TYPE_PHYSICAL] * damage_multiplier[TYPE_PHYSICAL]) + (dam[TYPE_MAGIC] * damage_multiplier[TYPE_MAGIC])

		movement_loop()

			Tickers += src

		// Looks for mobs overlapping the spell, then for obstacles overlapping its core.
		check_hits()
			for(var/mob/m in obounds(src))
				if(can_hit(m))
					hit_mobs += m
					on_hit(m)
			if(pierce)
				return
			var/i = obstacle_inset
			for(var/atom/a in obounds(src, i, i, -2*i, -2*i))
				if(a.density && !ismob(a))
					on_obstacle(a)

		can_hit(mob/m)
			if(m in hit_mobs)
				return FALSE
			return owner ? owner.spell_can_target(m) : (m && !istype(m, /spell))

		/**
		 * Deals the spell's damage to `m`, and logs it to both sides.
		 * returns the damage dealt, 0 if parried.
		 */
		deal_damage(mob/m)
			var/dealt = m.take_damage(owner, damage, damage_type)
			if(!dealt)
				m.client?.chat("log", "You parried [owner?.name]'s [src.name]")
				owner?.client?.chat("log", "[m.name] parried [src.name]")
			else
				m.client?.chat("log", "[owner?.name] hit you for [dealt]")
				owner?.client?.chat("log", "[src] hit [m.name] for [dealt]")
			return dealt

		// hooks
		on_hit(mob/m)
			deal_damage(m)
			if(!pierce)
				Destroy()

		on_obstacle(atom/a)
			if(!pierce)
				Destroy()

		on_expire()
		on_destroy()

		on_move()
		// move_flag calls
		trail()
		detonate()


		calc_pixloc_from_bounds(pixloc/pl)


// Fades `a` out over `time` (after `delay`), then removes it from the map.
// A global proc on purpose: a spawn() inside a deleted spell's proc would be killed with it.
proc/fade_and_remove(atom/movable/a, time = 3, delay = 0)
	set waitfor = FALSE
	if(!a)
		return
	if(delay)
		sleep(delay)
	animate(a, alpha = 0, time = time)
	sleep(time)
	a.loc = null


// ! Wide projectiles
// Needs adjusted bounds, as 3x1 icons has uneven edges.
spell/wide_projectile

	bound_x = 1
	bound_y = 3
	bound_width=96
	bound_height=22

	New(pixloc/where, Dir, mob/caster, time=world.time)
		var/vector/offset = vector(0,0)

		if(Dir & (EAST|WEST))
			offset.y = -32
		if(Dir & (NORTH|SOUTH))
			offset.x = -48

		where = pixloc(where, offset)

		..(where, Dir, caster, time)

	rotate_towards(Dir)

		var/vector/vDir = dir2vec(Dir, 1)
		var/matrix/m = matrix(atan2(vDir), MATRIX_ROTATE)
		if(Dir & (EAST|WEST))
			m.Translate(-32,32)

			// * Make sure bounds are set.
			var/bh = bound_height
			bound_height = bound_width
			bound_width = bh

		else if(Dir & (NORTH|SOUTH))
			m.Translate(0,0)

		transform = m
