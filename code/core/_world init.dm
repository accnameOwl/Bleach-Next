

world
	New()
		..()
		// name -> whether it loaded, logged at the end in this order
		var/list/loaded = list()

		/////////////////////////////////////
		////// JSON TABLES             //////
		/////////////////////////////////////
		// Decoded as global vars, before the map (code/core/json_data.dm).
		// Here they are only checked, or set on the globals they configure.
		loaded["spells"]			= length(json_spells.allocator)
		loaded["monsters"]			= length(json_monsters.allocator)
		loaded["npcs"]				= length(json_npcs.allocator)
		loaded["player defaults"]	= length(json_players.allocator)
		loaded["world config"]		= config.load()
		loaded["auction config"]	= auctioneer.load_config()

		/////////////////////////////////////
		////// SAVEFILES               //////
		/////////////////////////////////////
		loaded["squads"]			= load_squads_list()
		if(!loaded["squads"])
			// no savefile yet: one empty entry per squad, numbered 1-12
			for(var/i = 1, i < 13, i++)
				var/datum/squad_db_type/new_db_type = new/datum/squad_db_type
				new_db_type.squad = i
				squads_list.Add(new_db_type)
		loaded["bans"]				= load_banlist_from_sav()
		loaded["leaderboard"]		= load_leaderboard_from_sav()
		loaded["admins"]			= load_admins_from_sav()

		/////////////////////////////////////
		////// DATABASE                //////
		/////////////////////////////////////
		loaded["auction house"]		= auctioneer.load() // FALSE until the database lines in auctionhouse.dm are enabled
		Tickers += auctioneer

		/////////////////////////////////////
		////// HTML TEMPLATES          //////
		/////////////////////////////////////
		leaderboard_template = file2text("dependencies/html/templates/leaderboard.html")
		keybinds_template = file2text("dependencies/html/templates/keybinds.html")
		loaded["leaderboard template"]	= length(leaderboard_template)
		loaded["keybinds template"]		= length(keybinds_template)

		var/log_message = ""
		for(var/name in loaded)
			log_message += "Loaded [name]: [loaded[name] ? "OK" : "Error"]<br>"
		world.log << log_message

	Del()
		save_leaderboard_to_sav()
		save_admins_to_sav()
		save_banlist_to_sav()
		save_squads_list()
		auctioneer.save_and_close()

		#ifdef DEBUG
		text2file(log_level_exp_req, "log/level requirements.txt")
		#endif

		..()