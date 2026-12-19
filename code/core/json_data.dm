/**
 * Static data tables, decoded from ./dependencies/json/.
 *
 * Each file is one json object: {"<id>": {<var>: <value>, ...}, ...}
 * Every entry is decoded into a /json/template subtype, which declares the vars an entry may set.
 *
 * Tables load the first time they are used: mobs placed on the map are created
 * before world/New(), and need their data already. world/New() logs whether each table loaded.
 */
var/global/json_table
	spell_table = new("dependencies/json/spells.json", /json/template/spell)
	monster_table = new("dependencies/json/monsters.json", /json/template/monster)
	npc_table = new("dependencies/json/npc.json", /json/template/npc)
	player_table = new("dependencies/json/player.json", /json/template/player)


json_table
	var
		path
		entry_type					// the /json/template type each entry decodes into
		alist/entries = null		// id -> /json/template. null until loaded.

	New(path, entry_type)
		src.path = path
		src.entry_type = entry_type

	proc
		// (Re)decodes the file. returns the number of entries, 0 on failure.
		load()
			entries = alist()
			if(!fexists(path))
				world.log << "json_table: could not locate file [path]"
				return 0
			var/alist/data = json_decode(file2text(path))
			for(var/id, value in data)
				var/json/template/entry = new entry_type
				entry.decode(json_encode(value))
				entries[id] = entry
			return length(entries)

		// returns the number of entries, loading the file if it isn't yet.
		loaded()
			if(isnull(entries))
				load()
			return length(entries)

		// returns the /json/template for `id`, or null.
		get(id)
			if(isnull(entries))
				load()
			return id && entries[id]

		// Sets the vars of entry `id` on `D`. returns D, or null if there is no such entry.
		apply(id, datum/D)
			var/json/template/entry = get(id)
			return entry?.apply(D)


/**
 * An entry of a /json_table.
 * Unlike /json.push(), apply() only sets the vars the json entry had,
 * so anything an entry leaves out keeps the value the datum's type gives it.
 */
json/template
	proc
		// returns: D after apply
		apply(datum/D)
			for(var/k, v in deviants() - READ_ONLY - EXCLUDE_VARS)
				if(k in D.vars)
					D.vars[k] = v
				else
					world.log << "[type]: [D.type] has no var \"[k]\""
			return D


json/template/monster
	var
		name
		level
		hp
		max_hp
		mana
		max_mana
		stat_attack
		stat_defense
		stat_reiatsu
		reward_experience
		reward_attack
		reward_stat_reiatsu
		reward_defense
		reward_health
		reward_reiatsu

json/template/npc
	var
		name
		level

json/template/player
	var
		level
		race
		hp
		max_hp
		mana
		max_mana
		stat_attack
		stat_defense
		stat_reiatsu
		stat_cooldown_reduction
		stat_versatility
		stat_crit_chance
		stat_parry_chance
		stat_block_chance


atom
	var
		json_id = ""
