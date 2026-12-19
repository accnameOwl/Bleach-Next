client

	var/controller/keyboard/keyboard = new

	verb
		KeyStatus(key as text, state as num)
			set hidden = 1

			if(state)
				keyboard.pressed(src, key)
			else
				keyboard.released(src, key)

controller/keyboard

	var
		static/list/invalid_keys = list(
			"F1",
			"F2",
			"Home",
			"End",
			"Return",
			"Backspace"
		)

		alist/keybinds = alist(
			"movement" = alist(
				"W"=NORTH,
				"A"=WEST,
				"S"=SOUTH,
				"D"=EAST,
				"North"=NORTH,
				"West"=WEST,
				"East"=EAST,
				"South"=SOUTH
			),
			"actionbar" = alist(
				"1" = "Byakurai",
				"2" = "Shakkaho",
				"3" = "Sokatsui",
				"4" = "Raikoho",
				"5" = "Kurohitsugi",
				"q" = "",
				"e" = "",
				"r" = "",
			),
			"interaction" = alist(
				"F" = "Interact",
			),
			"client"=alist(
				"L" = "ShowLeaderboardWindow",
			),
			"communication"=alist(),
			"combat"=alist(),
		)

	proc

		find_local_keybinds(client/c)
			return fexists("config/keybinds/[c.ckey]_keybinds.json")
		
		save(client/c)
			text2file(json_encode(keybinds, JSON_PRETTY_PRINT), "config/[c.key]/keybinds.json") // <- This doesn't support 
		
		load(client/c)
			var/alist/loaded_binds = json_decode(file2text("config/[c.key]/keybinds.json"))
			if(length(loaded_binds))
				keybinds = loaded_binds
			
		// returns a callback-value as string, specified on [key]
		key_callback(key)
			var/callback = ""
			var/alist/available_categories = (keybinds - invalid_keys)
			for(var/category in (keybinds))
				callback = keybinds[category][key]
				if(callback)
					return callback
		
		set_keybind(category, key, callback)
			if(!category || !key || !callback)
				return
			
			if(!keybinds[category])
				keybinds[category] = alist()

			keybinds += alist(category=alist(key=callback))
		
		is_movement_key(key)
			return (key in keybinds["movement"])

		is_invalid_key(key)
			return (key in invalid_keys)

		call_keyboard_input(client/c, key)
			var/callback = key_callback(key)
			call(c.mob, callback)()

	
	var

		list/active_keys = list()		// actively held keys are in this list
										// added on press, removed on release

	proc
		// params:
		//		key: Key pressed
		//		state: 1 pressed, 0 released
		pressed(client/c, key="")
			if(is_invalid_key(key))
				return
				
			if(is_movement_key(key)) 
			
				var/input_dir = keybinds["movement"][key]
				if(input_dir)
					c.move_dir |= input_dir
					c.move_vector = dir2vec(c.move_dir, 1)
			else
				active_keys += key
				call_keyboard_input(c, key)
		
		released(client/c, key="")
			if(is_movement_key(key)) 
				var/input_dir = keybinds["movement"][key]
				if(input_dir)
					c.move_dir &= ~input_dir
					c.move_vector = dir2vec(c.move_dir, 1)
			else
				active_keys -= key