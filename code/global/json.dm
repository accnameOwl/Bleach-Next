/******************************************************************************

File Name       : ./code/json.dm
Description     :
	- This folder contains the blueprint of the json prototype.
	- Procs are intended to be kept simple, for users to easily expand through inheritance or add functionality
	  where needed.

Responsibilities:
	Author          : Tor-Arne F. Elstad / Tafe
	Created Date    : <2026-NOV-11>
	Release Date    : <2026-NOV-11>
	Version         : <Major>
	Status          : <Stable>

Dependencies    :
	<N/A>

License         : <MIT>
Copyright       : Copyright (c) 2026 Tafe
Repository      : https://www.byond.com/developer/Tafe/json
Notes           :

******************************************************************************/


json
	var/static/alist/skipped_keys = alist(
		"parent_type" = TRUE,
		"tag"=TRUE,
		"type"=TRUE,
		"vars"=TRUE,
		"address"=TRUE,
		"authenticate"=TRUE,
		"appearance"=TRUE,
		"byond_build"=TRUE,
		"byond_version"=TRUE,
		"computer_id"=TRUE,
		"connection"=TRUE,
		"ckey"=TRUE,
		"client"=TRUE,
		"cpu"=TRUE,
		"group"=TRUE,
		"host"=TRUE,
		"map_cpu"=TRUE,
		"parent_type"=TRUE,
		"reachable"=TRUE,
		"realtime"=TRUE,
		"type"=TRUE,
		"tick_usage"=TRUE,
		"time"=TRUE,
		"timeofday"=TRUE,
		"timezone"=TRUE
	)
	var/tmp/alist/allocator = alist()


	proc
		alloc(raw)
			if(isfile(raw))
				raw = file2text(raw)
			else if(!istext(raw))
				return debug.exception(EXCEPTION("/json::alloc() -> could not establish proper argtype. expecting: file, text"))

			var/alist/decoded = alist()
			try
				decoded = json_decode(raw)
			catch(var/exception/e)
				debug.exception("/json::alloc() -> Could not properly decode json: [e.name]")
				return
			allocator += decoded


		// returns: src
		decode(string)
			// Forces /alist over /list 
			var/alist/L = json_decode(string)
			var/alist/matches = alist(vars.Copy()) & L 

			for(var/k,v in matches)
				if(skipped_keys[k])
					continue
				vars[k] = v
			
			return src
		
		// returns: json string
		encode(pretty=JSON_PRETTY_PRINT)
			return json_encode(vars, pretty)
		
		// returns: src
		pull(datum/D)
			var/alist/L = D.vars.Copy() & vars.Copy()
			for(var/k,v in L)
				if(skipped_keys[k])
					continue
				vars[k] = v
			
			return src
		
		// returns: D after push
		push(datum/D)
			var/alist/L = vars.Copy() 
			for(var/k,v in L)
				if(skipped_keys[k])
					continue
				D.vars[k] = v
			
			return D
		
		// returns: /alist
		deviants()
			var/alist/deviants = alist()
			for(var/k,v in vars.Copy())
				if(skipped_keys[k])
					continue
				if(vars[k] != initial(vars[k]))
					deviants[k] = v
			
			return deviants

		// returns: json string, excluding initial values
		Serialize(pretty=JSON_PRETTY_PRINT)
			return json_encode(deviants(), pretty)
		
		//returns: 1 on success; 0 otherwise.
		// file destination operates on absolute paths
		export(path, pretty=JSON_PRETTY_PRINT)
			if(fexists(path))
				fdel(path)
			return text2file(encode(pretty), path)
		
		// returns: src after import.
		import(path)
			if(!fexists(path))
				world.log << "json.import: could not locate file [path]"
				return
			var/alist/decoded = alist()
			try
				decoded = json_decode(file2text(path))
			catch(var/exception/e)
				debug.exception("/json::import() -> Could not properly decode json [path]: [e.name]")
				return
			for(var/k,v in decoded)
				if(skipped_keys[k])
					continue
				if(!(k in vars))
					debug.warn("/json::import() -> Could not find [k] in [src].vars")
					continue
				vars[k] = v
			
			return src
				
				
	

/**************
 * 
 * 	FILTERS
 * 
 * 		o Used to apply filters to the declared procs as args
 * 		o You can define your own lists as filters as you'd see fit.
 * 
 * !DEPRECATED
 * ! Filters are not included anymore.
 * 		
 */
var/static

	alist/READ_ONLY = alist(
		"address",
		"authenticate",
		"appearance",
		"byond_build",
		"byond_version",
		"computer_id",
		"connection",
		"ckey",
		"client",
		"cpu",
		"group",
		"host",
		"map_cpu",
		"parent_type",
		"reachable",
		"realtime",
		"type",
		"tick_usage",
		"time",
		"timeofday",
		"timezone",
	)
	
	alist/EXCLUDE_VARS = alist(
		"vars",
	)

	alist/DATUM_VARS = alist(
		"parent_type",
		"tag",
		"type",
		"vars"
	)

	alist/ATOM_VARS = list(
		"alpha",
		"appearance",
		"appearance_flags",
		"blend_mode",
		"color",
		"contents",
		"density",
		"desc",
		"dir",
		"filters",
		"gender",
		"icon",
		"icon_state",
		"icon_w",
		"icon_z",
		"infra_luminosity",
		"invisibility",
		"layer",
		"loc",
		"luminosity",
		"maptext",
		"maptext_height",
		"maptext_width",
		"maptext_x",
		"maptext_y",
		"mouse_drag_pointer",
		"mouse_drop_pointer",
		"mouse_drop_zone",
		"mouse_opacity",
		"mouse_over_pointer",
		"name",
		"opacity",
		"overlays",
		"override",
		"pixel_w",
		"pixel_x",
		"pixel_y",
		"pixel_z",
		"pixloc",
		"plane",
		"render_source",
		"render_target",
		"suffix",
		"text",
		"transform",
		"underlays",
		"verbs",
		"vis_contents",
		"vis_flags",
		"vis_locs",
		"x",
		"y",
		"z"
	)

	alist/MOUSE_VARS = list(
		"mouse_drag_pointer",
		"mouse_drop_pointer",
		"mouse_drop_zone",
		"mouse_opacity",
		"mouse_over_pointer"
	)

	alist/MOVABLE_VARS = list(
		"animate_movement",
		"bound_height",
		"bound_width",
		"bound_x",
		"bound_y",
		"glide_size",
		"locs",
		"particles",
		"pixel_step_size",
		"screen_loc",
		"step_size",
		"step_x",
		"step_y"
	)

	alist/MOB_VARS = list(
		"ckey",
		"client",
		"group",
		"key",
		"parent_type",
		"see_in_dark",
		"see_infrared",
		"see_invisible",
		"sight"
	)

	alist/CLIENT_VARS = list(
		"CGI",
		"address",
		"authenticate",
		"bounds",
		"byond_build",
		"byond_version",
		"ckey",
		"color",
		"command_text",
		"computer_id",
		"connection",
		"control_freak",
		"default_verb_category",
		"dir",
		"edge_limit",
		"eye",
		"fps",
		"gender",
		"glide_size",
		"images",
		"inactivity",
		"key",
		"lazy_eye",
		"mob",
		"mouse_pointer_icon",
		"perspective",
		"pixel_step_size",
		"pixel_w",
		"pixel_x",
		"pixel_y",
		"pixel_z",
		"preload_rsc",
		"screen",
		"show_map",
		"show_popup_menus",
		"show_verb_panel",
		"statobj",
		"statpanel",
		"tick_lag",
		"timezone",
		"verbs",
		"view",
		"virtual_eye"
	)

	alist/PIXLOC_VARS = list(
		"loc",
		"step_x",
		"step_y",
		"x",
		"y",
		"z"
	)

	alist/WORLD_VARS = list(
		"address",
		"area",
		"byond_build",
		"byond_version",
		"cache_lifespan",
		"contents",
		"cpu",
		"executor",
		"fps",
		"game_state",
		"host",
		"hub",
		"hub_password",
		"icon_size",
		"internet_address",
		"log",
		"loop_checks",
		"map_cpu",
		"map_format",
		"maxx",
		"maxy",
		"maxz",
		"mob",
		"movement_mode",
		"name",
		"params",
		"port",
		"process",
		"reachable",
		"realtime",
		"sleep_offline",
		"status",
		"system_type",
		"tick_lag",
		"tick_usage",
		"time",
		"timeofday",
		"timezone",
		"turf",
		"url",
		"version",
		"view",
		"visibility"
	)
			

json/client
	var
		address
		authenticate
		bounds
		byond_build
		byond_version
		CGI
		ckey
		color
		command_text
		computer_id
		connection
		control_freak
		default_verb_category
		dir
		edge_limit
		eye
		fps
		gender
		glide_size
		images
		inactivity
		key
		lazy_eye
		mob
		mouse_pointer_icon
		perspective
		pixel_step_size
		pixel_w
		pixel_x
		pixel_y
		pixel_z
		preload_rsc
		screen
		show_map
		show_popup_menus
		show_verb_panel
		statobj
		statpanel
		tick_lag
		timezone
		verbs
		view
		virtual_eye
		
json/atom
	var
		alpha
		appearance
		appearance_flags
		blend_mode
		color
		contents
		density
		desc
		dir
		filters
		gender
		icon
		icon_state
		icon_w
		icon_z
		infra_luminosity
		invisibility
		layer
		turf/loc
		luminosity
		maptext
		maptext_width
		maptext_height
		maptext_x
		maptext_y
		mouse_drag_pointer
		mouse_drop_pointer
		mouse_drop_zone
		mouse_opacity
		mouse_over_pointer
		name
		opacity
		overlays
		override
		pixel_x
		pixel_y
		pixel_w
		pixel_z
		plane
		render_source
		render_target
		suffix
		text
		transform
		underlays
		verbs
		vis_contents
		vis_flags
		vis_turf/locs
		x
		y
		z
	
	movable
		var
			animate_movement
			bound_x
			bound_y
			bound_width
			bound_height
			glide_size
			particles
			screen_loc
			step_size
			step_x
			step_y

json/mob
	parent_type = /json/atom/movable
	var
		ckey
		client
		group
		key
		see_in_dark
		see_infrared
		see_invisible
		sight

json/obj
	parent_type = /json/atom/movable

json/turf
	parent_type = /json/atom

json/appearance
	var
		alpha
		appearance_flags
		blend_mode
		color
		desc
		gender
		icon
		icon_state
		icon_w
		icon_z
		invisibility
		infra_luminosity
		filters
		layer
		luminosity
		maptext
		maptext_width 
		maptext_height 
		maptext_x
		maptext_y
		mouse_over_pointer
		mouse_drag_pointer
		mouse_drop_pointer
		mouse_drop_zone
		mouse_opacity
		name
		opacity
		overlays
		override
		pixel_x
		pixel_y
		pixel_w
		pixel_z
		plane
		render_source
		render_target
		suffix
		text
		transform
		underlays
		vis_flags
