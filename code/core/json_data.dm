/**
 * Static data tables, decoded from ./dependencies/json/.
 *
 * Each file is one json object: {"<json_id>": {<var>: <value>, ...}, ...}
 *
 * Every file has one singleton /json/table. Its type is the template: the vars it declares
 * are the keys an entry may set. Its `allocator` (/json.alloc()) holds the decoded entries
 * as they are, keyed by json_id, so no datum is made per entry.
 *
 * The singletons load as global vars, which BYOND sets up before the map's mobs are made:
 * world/New() would be too late for them. world/New() logs how each table loaded.
 */
var/global/json/table
	spell/json_spells = new /json/table/spell("dependencies/json/spells.json")
	monster/json_monsters = new /json/table/monster("dependencies/json/monsters.json")
	npc/json_npcs = new /json/table/npc("dependencies/json/npc.json")
	player/json_players = new /json/table/player("dependencies/json/player.json")
	config/json_config = new /json/table/config("dependencies/json/config.json")
	auction_config/json_auction_config = new /json/table/auction_config("dependencies/json/auctioneer.json")


json/table
	var/tmp/source // path of the json file

	New(source)
		src.source = source
		load()

	proc
		// (Re)decodes `source` into the allocator. returns the number of entries, 0 on failure.
		load()
			allocator = alist()
			if(!fexists(source))
				world.log << "[type]: could not locate file [source]"
				return 0
			alloc(file(source))

			// warn once about keys the template doesn't declare: apply() skips them
			for(var/json_id, entry in allocator)
				for(var/k in entry)
					if(!is_template_key(k))
						world.log << "[source]: \"[json_id]\" has a key that [type] doesn't declare: \"[k]\""
			return length(allocator)

		// Whether `key` is one of the template's vars (and not one of /json's own).
		is_template_key(key)
			return (key in vars) && issaved(vars[key]) && !skipped_keys[key]

		/**
		 * Sets the values of entry `json_id` on `D`.
		 * Only keys the entry has are set, so anything it leaves out keeps the value D's type gives it.
		 * returns D, or null if there is no such entry.
		 */
		apply(json_id, datum/D)
			var/alist/entry = json_id && allocator[json_id]
			if(!entry)
				return null
			for(var/k, v in entry)
				if(!is_template_key(k))
					continue
				if(!(k in D.vars))
					world.log << "[source]: \"[json_id]\" sets \"[k]\", but [D.type] has no such var"
					continue
				D.vars[k] = convert(k, v)
			return D

		// One value of entry `json_id`, for when there is no datum to apply it to. null if it isn't set.
		get(json_id, key)
			var/alist/entry = json_id && allocator[json_id]
			if(!entry || isnull(entry[key]))
				return null
			return convert(key, entry[key])

		/**
		 * Turns a decoded value into the value set on a datum. Override for values json can't hold.
		 * Lists in the allocator are shared by every datum they are applied to: copy them here
		 * if a datum may change its own.
		 */
		convert(key, value)
			return value


json/table/monster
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

json/table/npc
	var
		name
		level

json/table/player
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

/**
 * config.json: one entry per section ("server", "reboot", ...), set on the /config sub-datum
 * of the same name by /config/proc/load().
 * The sections differ, so this template declares no keys: apply() checks each key against
 * the sub-config's own vars instead.
 */
json/table/config
	is_template_key(key)
		return !skipped_keys[key]


atom
	var
		json_id = ""
