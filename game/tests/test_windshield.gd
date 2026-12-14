extends SceneTree

# Exercise real menu/input paths and on-disk v1 slots. Never use the player's directory.
var game
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func frames(n := 2) -> void:
	for i in n:
		await process_frame

func keypress(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame

func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var folder := ProjectSettings.globalize_path("res://../.tools/qa/glass-"+str(Time.get_ticks_usec()))
	if args.size()>=2 and args[1].is_valid_identifier() and "negative" not in args:
		folder = ProjectSettings.globalize_path("res://../.tools/qa/glass-"+args[1])
	game = load("res://main.tscn").instantiate()
	game.saves = SlotStore.new(folder)
	root.add_child(game)
	await frames()
	var b: Skiff = game.boat
	var store: SlotStore = game.saves
	if "reload" in args:
		for slot in range(1,4):
			game.begin(slot,true)
			check(game.playing,"loaded slot %d"%slot)
			check(b.glass_up==(slot!=1) and b.wipers==(slot==3),"relaunch state %d"%slot)
			check(game.voyage.d.skin==slot and game.voyage.d.cash==12001+slot,"slot isolation")
			game.to_title()
	else:
		game.new_creative = true
		if store.exists(1):
			printerr("Test needs a new QA folder")
			quit(2)
			return
		game.begin(1,false,7142)
		await frames()
		check(game.playing and not b.glass_up and b.glass_lift==0. and not b.wipers,"new game folded")
		var old := store.snapshot(game.voyage,b)
		old.erase("glass")
		var path := store.path_for(2)
		for wipe in [false,true]:
			old.wipers = wipe
			var f := FileAccess.open(path,FileAccess.WRITE)
			f.store_string(JSON.stringify(old))
			f.close()
			var raw := FileAccess.get_file_as_bytes(path)
			var read := store.read(2)
			check(not read.is_empty() and read.glass==wipe,"legacy wiper determines initial position")
			check(FileAccess.get_file_as_bytes(path)==raw,"read does not rewrite old record")
			check(store.write(2,read),"save after legacy read")
		var bad := old.duplicate(true)
		bad.glass = "up"
		check(not store._valid(bad),"reject wrongly typed position")
		bad = old.duplicate(true)
		bad.version = 999
		check(not store._valid(bad) and not bad.has("glass"),"do not migrate future data")
		check(not game.prefs.has("glass"),"not device-wide")
		game.ui.show_page("nav")
		await frames(3)
		for button in game.ui.buttons:
			if button.key=="glass":
				button.grab_focus()
		game.needs_save = false
		game.pressed("glass")
		await frames(3)
		check(game.ui.live_focus()=="glass","refresh preserves button focus")
		check(game.needs_save and b.glass_up and b.glass_lift==0.,"paused glass request")
		game.pressed("glass")
		game.pressed("wipe")
		await frames()
		check(b.glass_up and b.wipers and b.glass_lift==0.,"last paused command wins")
		game.ui.show_page("")
		await frames(5)
		check(b.glass_lift>0. and b.glass_lift<1. and b.sweep_clock==0.,"no wipe until raised")
		var moving := store.snapshot(game.voyage,b)
		check(moving.glass and moving.wipers,"save target while lifting")
		await frames(45)
		check(b.glass_lift==1. and b.sweep_clock>0.,"sweep started")
		await keypress(KEY_V)
		check(b.glass_up and not b.wipers,"V parks wiper only")
		await keypress(KEY_G)
		await frames(40)
		check(b.glass_lift==0. and not b.wipers,"G folds")
		for button in [JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_STICK]:
			for down in [true,false]:
				var pad := InputEventJoypadButton.new()
				pad.button_index = button
				pad.device = 1
				pad.pressed = down
				Input.parse_input_event(pad)
				await process_frame
			check(b.glass_up==(button==JOY_BUTTON_RIGHT_STICK) and b.wipers==b.glass_up,"pad actions")
		game.voyage.d.fleet = [0,1,2,3,4,5]
		game.voyage.d.skins = [0,1,2,3,4,5]
		for tier in [0,1,2,3,4,5,0]:
			game.voyage.d.tier = tier
			game.voyage.fit(b)
			b.reset_glass(false,false)
			game.ui.show_page("nav")
			await frames()
			var shown := false
			for button in game.ui.buttons:
				shown = shown or button.key=="glass"
			check(shown==(tier==0),"fold control visibility")
			game.ui.show_page("")
			game.pressed("glass")
			check(b.glass_up==(tier==0),"fixed panes ignore shortcut")
			game.pressed("wipe")
			b.update_glass(1.)
			game.voyage.d.skin = (tier+1)%6
			game.voyage.fit(b)
			check(b.glass_lift==1. and b.wipers,"repaint preserves pane")
			for comfort in [false,true]:
				var cam: ChaseView = game.camera
				cam.comfortable = comfort
				for zoom in [.18,.61,.84,.62,1.]:
					cam.desired = zoom
					for j in 36:
						cam.follow(b,1./60.)
						var eye := b.to_local(cam.global_position)/b.scale_factor
						check(eye.is_finite() and eye.z>-.6,"no camera behind glass")
						if eye.z<1.1 and absf(eye.x)<.9:
							check(eye.y>1.47 and eye.y<2.27,"clear seat and roof")
				var local := b.to_local(cam.global_position)/b.scale_factor
				check(local.distance_to(Vector3(0,1.828,.155))<.002,"eye remains attached to helm")
			await frames()
			var center := b.glass_pivot.to_global(Vector3(0,.41,0))
			check(center.distance_to(b.glass_pane.global_position)<.001 and b.glass_pane.visible,"glass and frame aligned")
		for slot in range(1,4):
			b.reset_glass(slot>1,slot==3)
			game.voyage.d.skin = slot
			game.voyage.d.cash = 12001+slot
			check(store.write(slot,store.snapshot(game.voyage,b)),"persist pane states")
		if "negative" in args:
			check(false,"negative control")
	game.queue_free()
	await frames()
	print("Windshield: ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
