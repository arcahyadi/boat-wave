extends SceneTree

# Run the playable scene with a real renderer. Store captures in a caller-selected QA folder.
func _initialize() -> void:
	await process_frame
	var game = load("res://main.tscn").instantiate()
	var raw_args: PackedStringArray = OS.get_cmdline_user_args()
	if raw_args.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Capture needs a path and a real renderer")
		quit(2)
		return
	var out_path: String = raw_args[0]
	var args: Array[String] = [out_path]
	var lang_override: String = ""
	for idx: int in range(1, raw_args.size()):
		var token: String = raw_args[idx]
		if token.begins_with("lang="):
			lang_override = token.trim_prefix("lang=").strip_edges()
		else:
			args.append(token)
	var store := SlotStore.new(out_path.get_base_dir().path_join("capture-" + str(Time.get_ticks_usec())))
	if not lang_override.is_empty():
		var init_prefs: Dictionary = store.settings()
		var lang_choice: String = lang_override if L10n.choices().has(lang_override) else L10n.resolve(lang_override)
		init_prefs["language"] = lang_choice
		store.write_settings(init_prefs)
	game.saves = store
	root.add_child(game)
	current_scene = game
	if args.size()>1 and args[1]!="title":
		game.new_creative = "creative" in args
		game.begin(1,false,1087)
		game.hud.toast_time = 0.
		if "touch" in args:
			game.prefs.touch = true
		for level in 3:
			if "q%d"%level in args:
				game.prefs.quality = level
				game._apply_preferences()
		if "dawn" in args:
			game.voyage.sky.force_day(7.1)
			game.boat.engine = false
		if "sunset" in args:
			game.voyage.sky.force_day(17.48)
		if "cross" in args:
			game.voyage.field.set_sea(MarineWeather.CLIMATES[0].x,1.25)
		if "beam" in args:
			game.camera.orbit = 1.18
		if "heave" in args:
			game.voyage.field.trigger_rogue(Vector2(0,40),Vector2.DOWN)
		if "helm" in args:
			game.camera.desired = 1.
		if "quarter" in args:
			game.camera.orbit = -.68
			game.camera.desired = .38
		if "rough" in args:
			game.voyage.sky.override_state = 5
			game.voyage.sky.climate = MarineWeather.CLIMATES[5]
			game.voyage.sky.force_day(9.)
			game.voyage.sky.rain = .87
		if "night" in args:
			game.voyage.sky.force_day(23.2)
			game.boat.set_lamps(true)
		if "wipe" in args:
			game.pressed("wipe")
		elif "glass" in args:
			game.pressed("glass")
		for tier in 6:
			if "tier%d"%tier in args:
				game.voyage.d.tier = tier
				game.voyage.fit(game.boat)
		if "extreme" in args:
			game.voyage.sky.override_state = 6
			game.voyage.sky.climate = MarineWeather.CLIMATES[6]
			game.voyage.field.trigger_rogue(Vector2(0,-64),Vector2.DOWN)
			game.voyage.field.tick(12.)
			game.voyage.field.set_sea(2.27)
			var h: float = game.voyage.field.height(Vector2.ZERO)
			game.boat.place(Transform3D(Basis.IDENTITY,Vector3(0,h,0)))
			game.boat.position.y = h
		if "ride" in args:
			Input.action_press("ahead")
		if "cast" in args:
			game.pressed("cast")
			game.voyage.fish_step(6.)
		if "debug" in args:
			game.ocean.toggle_markers()
		if "nohud" in args:
			game.hud.clean_mode = true
		if "noon" in args:
			game.voyage.sky.force_day(12.7)
		if "twilight" in args:
			game.voyage.sky.force_day(18.42)
			game.boat.set_lamps(true)
		if "wild" in args:
			game.world.sandbox("island",Vector2(21,-72))
			game.world.sandbox("whale",Vector2(-7,-12))
			game.world.sandbox("fisher",Vector2(15,-37))
		if "inlet" in args:
			game.world.sandbox("island",Vector2(24,-99))
			game.world.sandbox("fisher",Vector2(-18,-59))
			game.world.sandbox("whale",Vector2(-11,-22))
			game.voyage.sky.force_day(17.83)
			game.boat.set_lamps(true)
		if "npc" in args:
			game.world.sandbox("island",Vector2(-20,-89))
			game.world.sandbox("whale",Vector2(9,-21))
		if args[1] in ["species","fish"]:
			for j in Catalog.FISH.size():
				if "seen" in args:
					game.voyage.d.records[str(j)] = {"n":1,"kg":Catalog.FISH[j][4]}
			if args.size()>2 and args[2].is_valid_int():
				game.ui.picked_fish = int(args[2])
		if args[1] in DeckUI.HEADINGS:
			game.ui.show_page(args[1])
	elif "touch" in args:
		game.prefs.touch = true
	var frames := 148 if "ride" in args else 12
	for value in args:
		if value.begins_with("frames="):
			frames = clampi(int(value.trim_prefix("frames=")),1,3600)
	for frame in frames:
		# No camera cuts or pose overrides. Reproduce inputs against the live game.
		if "demonstrate" in args:
			match frame:
				54,545: game.pressed("camera")
				152,443: game.pressed("glass")
				241,389: game.pressed("wipe")
		if "inlet" in args:
			match frame:
				80: Input.action_press("starboard",.40)
				112: Input.action_release("starboard")
				145: Input.action_press("port",.36)
				192: Input.action_release("port")
				238: game.pressed("camera")
				348: game.pressed("horn")
				464: game.pressed("camera")
				545: Input.action_release("ahead")
		await process_frame
	# Art direction probe only. Keep the simulation's position, spawns and
	# regional weather intact and sample just the requested lighting palette.
	for i in OceanChart.BIOMES.size():
		if "biome%d"%i in args:
			game.voyage.sky.region = i
	await RenderingServer.frame_post_draw
	if game.playing:
		print("VIEW seed=1087 time=%.3f hour=%.2f weather=%d q%d pos=%s heading=%s speed=%.3f" % [
			game.voyage.field.elapsed,game.voyage.sky.hour,game.voyage.sky.state,
			game.ocean.quality,game.boat.position,game.boat.forward(),game.boat.speed])
	var img := root.get_texture().get_image()
	var status := img.save_png(args[0])
	print("CAPTURE ",img.get_size()," ",status)
	if "--check-audio" in args:
		game.audio.stop_all()
	quit(0 if status == OK else 1)
