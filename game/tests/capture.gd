extends SceneTree

# Run the playable scene with a real renderer. Store captures in a caller-selected QA folder.
func _initialize() -> void:
	await process_frame
	var game = load("res://main.tscn").instantiate()
	var args := OS.get_cmdline_user_args()
	game.saves = SlotStore.new(args[0].get_base_dir().path_join("capture-"+str(Time.get_ticks_usec())))
	root.add_child(game)
	current_scene = game
	if args.size()>1 and args[1]!="title":
		game.new_creative = "creative" in args
		game.begin(1,false,1087)
		game.hud.toast_time = 0.
		if "touch" in args:
			game.prefs.touch = true
		if "helm" in args:
			game.camera.desired = 1.
		if "rough" in args:
			game.voyage.sky.override_state = 5
			game.voyage.sky.climate = MarineWeather.CLIMATES[5]
			game.voyage.sky.force_day(9.)
			game.voyage.sky.rain = .87
		if "night" in args:
			game.voyage.sky.force_day(23.2)
			game.boat.set_lamps(true)
		if "wipe" in args:
			game.boat.wipers = true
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
		if "wild" in args:
			game.world.sandbox("island",Vector2(21,-72))
			game.world.sandbox("whale",Vector2(-7,-12))
			game.world.sandbox("fisher",Vector2(15,-37))
		if "npc" in args:
			game.world.sandbox("island",Vector2(-20,-89))
			game.world.sandbox("whale",Vector2(9,-21))
		if args[1] in ["species","fish"]:
			for j in Catalog.FISH.size():
				if "seen" in args:
					game.voyage.d.records[str(j)] = {"n":1,"kg":Catalog.FISH[j][4]}
			if args.size()>2:
				game.ui.picked_fish = int(args[2])
		if args[1] in DeckUI.HEADINGS:
			game.ui.show_page(args[1])
	elif "touch" in args:
		game.prefs.touch = true
	for frame in (148 if "ride" in args else 12):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var status := img.save_png(args[0])
	print("CAPTURE ",img.get_size()," ",status)
	quit(0 if status == OK else 1)
