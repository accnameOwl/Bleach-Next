

config
	server
		var
			status = ""
			build_version=0
		New()
	reboot
		var
			enabled = FALSE
			interval = HOUR(3)
			warning_time = MINUTE(5)
			save_before_reboot = TRUE
			reconnect_players = TRUE
		New()

	logging
		var
			enabled = TRUE
			chat = TRUE
			admins = TRUE
			combat = FALSE
			debug = FALSE
		New()

	admin
		var
			allow_admin_dm = TRUE
			announce_admin_login = TRUE
			developer_mode = FALSE
		New()

	discord
		var
			enabled = FALSE
			webhook = ""
			announce_restarts = TRUE
		New()

	events
		var
			random_events = TRUE
			event_interval = MINUTE(30)
			holiday_events = FALSE
		New()

	var
		config/server/server
		config/reboot/reboot
		config/logging/logging
		config/admin/admin
		config/discord/discord
		config/events/events

	New()
		server = new
		reboot = new
		logging = new
		admin 	= new
		discord = new
		events = new


	proc

		// Sets each section of config.json (json_config) on the sub-config of the same name.
		// returns TRUE if config.json had any sections.
		load()
			for(var/section in json_config.allocator)
				var/config/sub = (section in vars) && vars[section]
				if(!istype(sub, /config))
					world.log << "config.json: no sub-config for section \"[section]\""
					continue
				json_config.apply(section, sub)
			return length(json_config.allocator) > 0

		save()
			//TODO: Inversive load functionality to json file.
			// Overwrite prev. file.

		server() return server
		reboot() return reboot
		logging() return logging
		admin() return admin
		discord() return discord
		events() return events

var/config/config = new