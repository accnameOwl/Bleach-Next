var/debugger/debug = new

debugger

	var/alist/messages = alist()
	var/list/targets = list()

	proc

		pending_messages()
			var/has_content = FALSE

			for(var/k,v in messages)
				if(length(v))
					has_content = TRUE
					break
					
			return has_content


		#ifdef DEBUG

		add_target(client/c)
			if(c)
				targets+=c

		info(msg="")
			messages["info"] += Bold(Cyan("INFO: ")) + White(msg)

		warn(msg="")
			messages["warn"] += Bold(Yellow("WARN: ")) + White(msg)

		error(msg="")
			messages["error"] += Bold(Red("ERROR: ")) + White(msg)

		critical(msg="")
			messages["critical"] += Bold(Red("CRITICAL: ")) + Yellow(msg)
		
		Log()
			if(!targets.len)	
				return
			var/out_msg = ""

			for(var/k,v in messages)
				if(!length(v))
					continue

				out_msg += v + "<br>"

			targets << output(url_encode(out_msg), "main.chat:addMessages")

		#else
		add_target(client/c)
		info(msg="") 
		warn(msg="") 
		error(msg="") 
		critical(msg="") 
		Log()

		#endif