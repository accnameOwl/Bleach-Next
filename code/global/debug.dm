var/debugger/debug = new

debugger
	var/const
		ERR_NULL = null
		ERR_FALSE = FALSE
		// ? maybe elaborate more error types
		// 	o I don't think it requires datums for errorhandling though.
		//    runtime errors are sufficient enough, except code readability.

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
		#define NL "<br>"
		info(msg="")
			messages["info"] += Bold(Cyan("INFO: ") + White(msg)) + NL

		warn(msg="")
			messages["warn"] += Bold(Yellow("WARN: ") + White(msg)) + NL

		error(msg="")
			messages["error"] += Bold(Red("ERROR: ") + White(msg)) + NL

		critical(msg="")
			messages["critical"] += Bold(Red("CRITICAL: ") + Yellow(msg)) + NL

		exception(exception/e)
			messages["exception"] += Bold(Red("EXCEPTION: ") + Cyan("[e.name] : [e.file].[e.line]<br><t>Desc: <br><t>[e.desc]")) + NL
		
		Log()
			if(!targets.len)	
				return
			var/out_msg = ""

			for(var/k,v in messages)
				if(!length(v))
					continue

				out_msg += v

			targets << output(url_encode(out_msg), "main.chat:addMessages")
		
		wError(msg)
			world.log << "<b>ERROR:</b> <font color=Red>[msg]</font>"

		wException(exception/e)
			world.Error(e)
		#else
		add_target(client/c)
		info(msg="") 
		warn(msg="") 
		error(msg="") 
		critical(msg="") 
		Log()
		wError(msg)

		#endif
