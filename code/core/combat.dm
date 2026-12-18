#define DROP_COMBAT_TIME -50
#define PARRY 3
#define BLOCK 2
#define CRITICAL 1

//Cannot deal damage to these types.
//		type1 | type2 | type3 ...
#define IMMUNE_TO_DAMAGE_TYPES /mob/NPC
#define IMMUNE_TO_DAMAGE(x) istype(x, IMMUNE_TO_DAMAGE_TYPES)

#define SYS_COMBAT_DODGE_LIMIT 25
#define SYS_COMBAT_MITIGATION_LIMIT 40
#define SYS_COMBAT_REGENERATION_LIMIT 10


// Damage type
var/global/const
	TYPE_PHYSICAL = 1
	TYPE_MAGIC = 2
	TYPE_HEAL = 3

mob
	var/static/MIN_PARRY_CHANCE = 2
	var/static/MAX_PARRY_CHANCE = 42
	var/static/PARRY_LEVEL_DIFFERENCE = 70

	var/combat_timestamp = -1#INF 				// Used to clock combat time.
	var/static/const/time_to_outofcombat = 50 	// 50 deciseconds
	var/in_combat = FALSE
	var/is_dead = FALSE
	var/can_respawn = TRUE
	var/respawn_time = 50
	var/trigger_regen = FALSE
	var/invinsible = FALSE

mob
	// Primary stats
	var/hp = 100
	var/max_hp = 100
	var/mana = 10
	var/max_mana = 10

	var/stat_attack = 1
	var/stat_reiatsu = 1
	var/stat_defense = 1
	var/stat_versatility = 0

	// Secondary stats
	var/stat_parry_chance = 14
	var/stat_block_chance = 34
	var/stat_crit_chance = 21
	var/stat_cooldown_reduction = 25
	var/stat_hp_regen = 1.0 			// normalized
	var/stat_mana_regen = 1.0 			// normalized

	// Aura buffer
	var/tmp/alist/auras = alist()

// Defenitions
mob/proc
	enter_combat()
		in_combat = TRUE

		////GetEventManager().raise_event("enter_combat", list(src, world.time))


	leave_combat()
		in_combat = FALSE

		////GetEventManager().raise_event("leave_combat", list(src, world.time))

	on_death()

	combat_timestamp(time = world.time)
		combat_timestamp = time

	can_attack(mob/m)
		if(src == m) return 0
		else if(!ismob(m)) return 0
		else if(m.invinsible) return 0
		return 1

	death_check()
		if(is_dead())
			hp = 0
			is_dead = TRUE
			loc = locate(0,0,0)
			leave_combat()
			////GetEventManager().raise_event("died", list(src, world.time))
			spawn(respawn_time) respawn()
			return 1
			// Do something related to death...		Respawn()
		return 0

	respawn()
		if(istype(src, /mob/player))
			var/turf/spawn_loc

			switch(race)
				if("Human")
					spawn_loc = locate(SPAWN_LOC_HUMAN)
				if("Soul")
					spawn_loc = locate(SPAWN_LOC_SOUL)
				if("Hollow")
					spawn_loc = locate(SPAWN_LOC_HOLLOW)
				if("Arrancar")
					spawn_loc = locate(SPAWN_LOC_ARRANCAR)
				if("Shinigami")
					spawn_loc = locate(SPAWN_LOC_SHINIGAMI)
				if("Vaizard")
					spawn_loc = locate(SPAWN_LOC_VAIZARD)
				if("Quincy")
					spawn_loc = locate(SPAWN_LOC_QUINCY)


			if(!respawn_time)
				return
			else
				spawn(respawn_time)
					hp += max_hp
					is_dead = FALSE
					loc = spawn_loc

					////GetEventManager().raise_event("respawn", list(src, world.time))
		else
			if(vars["home_loc"])
				spawn(respawn_time)
					loc = src:home_loc

	take_damage(mob/attacker, damage_amount, damage_type = TYPE_PHYSICAL)
		if(!in_combat)
			enter_combat()
		combat_timestamp()
		// 1. Check Parry

		if(damage_type == TYPE_PHYSICAL && prob(parry_probability(attacker)))
			return 0

		// 2. Check block -> Mitigate
		if(prob(stat_block_chance))
			if(damage_type == TYPE_MAGIC)
				damage_amount *= 0.75 // half the
			else
				damage_amount *= 0.5

		// 3. Aura pre-processor (buffs/debuffs that trigger 'before' damage)
		for(var/aura/a in auras)
			damage_amount += a.on_before_damage(src, damage_amount, damage_type)

		// 4. Finalize with absolute defense
		damage_amount = max(damage_amount - stat_defense, 1)
		damage_amount -= damage_amount * stat_absolute_defense()

		var/is_crit = attacker ? prob(attacker.stat_crit_chance) : FALSE
		world.log << (damage_amount = round(damage_amount))

		// 5. Application
		remove_hp(damage_amount, damage_type, attacker, is_crit)

		f_damage(src.loc, damage_amount, damage_type, is_crit)

		// 6. raise event
		////GetEventManager().raise_event("receive_damage", list(src, attacker, damage_amount, damage_type))

		if(src.death_check())
			if(attacker && istype(src, /mob/monster))
				src:reward(attacker)

		return damage_amount



	// Calculations

	damage_summary() as /alist
		return alist(
			(TYPE_PHYSICAL)=calculate_damage(stat_attack, TYPE_PHYSICAL),
			(TYPE_MAGIC)=calculate_damage(stat_reiatsu, TYPE_MAGIC),
			)

	calculate_damage(damage_amount = 0, damage_type = TYPE_PHYSICAL)
		var/aura_bonus = 0
		// 1. Apply aura bonuses
		for(var/aura/a in auras)
			aura_bonus += a.on_calculate_damage(damage_amount, damage_type)

		damage_amount += aura_bonus

		return damage_amount

	stat_absolute_defense()
		var
			defense_to_mitigation_percent = 0.0006
			_step_size = 9000
			decay_per_step = 0.1
			min_factor = 0.15
			max_factor = 1.0

			total_mitigation = 0.0
			remaining_defense = stat_defense

		for (var/_step = 0; remaining_defense > 0; _step++)

			var/defense_this_step = min(remaining_defense, _step_size)
			var/factor = clamp(max_factor - (_step * decay_per_step), min_factor, max_factor)

			total_mitigation += defense_this_step * defense_to_mitigation_percent * factor
			remaining_defense -= defense_this_step

		return total_mitigation



	parry_probability(mob/attacker)
		var
			level_diff = clamp(src.level-attacker.level, -PARRY_LEVEL_DIFFERENCE, PARRY_LEVEL_DIFFERENCE)
			chance = 5 + (level_diff/PARRY_LEVEL_DIFFERENCE) * MAX_PARRY_CHANCE
		return clamp(chance, MIN_PARRY_CHANCE, MAX_PARRY_CHANCE)





	// auras
	// `duration`: optional override of the aura type's duration, in deciseconds.
	// returns the new aura.
	apply_aura(aura_type, duration = null)
		var/aura/new_aura = new aura_type(src)
		if(!isnull(duration))
			new_aura.duration = duration
		src.auras += new_aura
		new_aura.on_apply(src)
		expire_aura_later(new_aura)
		return new_aura

	remove_aura(aura/aura)
		if(!aura || !(aura in src.auras))
			return
		src.auras -= aura
		aura.on_remove(src)

	// Removes a timed aura once its end_time passes.
	// Auras whose on_apply() didn't set an end_time (e.g. item auras) stay until removed.
	expire_aura_later(aura/a)
		set waitfor = FALSE
		if(!a || a.end_time <= world.time)
			return // untimed: end_time was never set
		while((a in src.auras) && a.end_time > world.time)
			sleep(a.end_time - world.time)
		if(a && (a in src.auras))
			remove_aura(a)

	get_aura_by_type(aura_type, list/aura_list = auras) as /aura
							//	aura_list is intended if you want to fetch very specific buffs.
							//  you can use lists as filters
		for(var/aura/_a in aura_list)
			if(_a.type == aura_type)
				return _a

	buffs()
		var/alist/r = alist()
		for(var/aura/buff/a in auras)
			r += a
		return r

	debuffs()
		var/alist/r = alist()
		for(var/aura/debuff/a in auras)
			r += a
		return r

	remove_hp(damage, damage_type=TYPE_PHYSICAL, mob/source, crit)
		src.hp -= damage


		//GetEventManager().raise_event("TYPE_HEALth_changed", list(src, hp, max_hp))
		//GetEventManager().raise_event("receive_damage", list(src, source, damage, damage_type))

		if(client)
			client?.dirty_stat("hp")

	restore_hp(TYPE_HEAL_amount, mob/source, is_crit=FALSE)
		src.hp += TYPE_HEAL_amount

		//GetEventManager().raise_event("TYPE_HEALth_changed", list(src, TYPE_HEAL_amount, source))
		//GetEventManager().raise_event("receive_TYPE_HEALing", list(src, source, TYPE_HEAL_amount))

		Printlog("mob.restore_hp() : [src]([src.type]): value = [TYPE_HEAL_amount], hp = [hp]")

		if(hp >= max_hp)
			hp = max_hp

		// combat_maptext
		else
			if(TYPE_HEAL_amount >= 1000000)
				TYPE_HEAL_amount = "[round(TYPE_HEAL_amount/1000000,0.005)]M"
			else if(TYPE_HEAL_amount>=1000)
				TYPE_HEAL_amount = "[round(TYPE_HEAL_amount/1000,0.005)]K"
			TYPE_HEAL_amount="<font color=#66F>[TYPE_HEAL_amount]</font>"

		f_damage(src.loc, TYPE_HEAL_amount, TYPE_HEAL, is_crit)

		if(client)
			client?.dirty_stat("hp")


// Get mobs within radius of "R"
atom
	proc
		// if src is within Radius from Source, as center
		// returns: TRUE, FALSE
		in_radius_to(atom/source=null, radius=0)
			// check both null and truthy
			if(isnull(source) || !source)
				return

			var/pixloc/center_pos = bound_pixloc(source, source.dir)
			var/pixloc/src_pos = bound_pixloc(src, dir)

			var/vector/delta = src_pos - center_pos
			if(delta.size <= radius)
				return TRUE
			else
				return FALSE

		// Gather mobs within radius, in pixels
		// Return list of mobs within range of radius
		mobs_in_radius(radius=0, atom/center = src)
			if(!center || radius <= 0)
				return

			var/list/found = list()

			var/pixloc/center_pos = bound_pixloc(src,src.dir)
			var/pixloc/mob_pos

			var/vector/delta
			var/distance = 0

			for(var/mob/m in orange(ceil(radius/32)))				// we have to `ceil(radius/32)` to convert to tile-size, and promise 1 or more.
				if(m.z != src.z)
					continue

				mob_pos = bound_pixloc(m,m.dir)
				if(!mob_pos)
					continue

				delta = mob_pos - center_pos
				if((distance=delta.size))
					found += m
				else
					continue

			return found

