extends SceneTree

func _initialize() -> void:
	await process_frame
	var app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(ProjectSettings.globalize_path("res://../.tools/qa/audio-test"))
	root.add_child(app)
	app.prefs.music = 2
	await create_timer(.42).timeout
	var piano: AudioStreamPlayer = app.audio.loops.piano
	var ocean: AudioStreamPlayer = app.audio.loops.ocean
	var ok: bool = piano.playing and piano.get_playback_position()>.0 and ocean.playing and ocean.stream.loop
	print("Playing piano and ocean on ",AudioServer.get_driver_name(),": ",ok," position ",piano.get_playback_position())
	app.pressed("horn")
	app.prefs.music = 0
	await create_timer(.25).timeout
	ok = ok and app.audio.effects.horn.playing
	for clip in ["sweep","latch"]:
		app.audio.play(clip)
		await create_timer(.05).timeout
		var player: AudioStreamPlayer = app.audio.effects[clip]
		ok = ok and player.playing and not player.stream.loop
	print("Windshield foley loaded and playing once: ",ok)
	app.audio.stop_all()
	await create_timer(.35).timeout
	ok = ok and not piano.playing and not ocean.playing
	app.queue_free()
	await process_frame
	quit(0 if ok else 1)
