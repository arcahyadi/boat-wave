extends SceneTree
## Test the real scene and its controls, including saved data across runs.
## Only test-owned directories under .tools/qa are touched.
var failed := 0
var checked := 0
var app
var test_folder: String

func check(value: bool,label: String) -> void:
	checked += 1
	if not value:
		failed += 1
		printerr("FAIL ",label)

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	test_folder = ProjectSettings.globalize_path("res://../.tools/qa/interactive-"+("cycle" if args.size()>0 else str(Time.get_ticks_usec())))
	app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(test_folder)
	root.add_child(app)
	await frames()
	if "reload" in args:
		if await reload_voyage()!=true:
			check(false,"reload did not finish")
	else:
		if "fresh" in args:
			for n in range(1,4):
				app.saves.erase(n)
		if await run_voyage()!=true:
			check(false,"journey did not finish")
	app.queue_free()
	await frames()
	print("Playthrough: ",checked," checks, ",failed," failures")
	quit(1 if failed else 0)

func press(key: Key,down := true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)
	await frames(2)

func tap(key: Key) -> void:
	await press(key)
	await press(key,false)

func choose(command: String) -> void:
	await frames()
	for btn: DeckButton in app.ui.buttons:
		if btn.key==command and not btn.disabled:
			btn.grab_focus()
			await frames(2)
			await tap(KEY_ENTER)
			return
	check(false,"button missing "+command+" from "+app.page)

func touch(id: int,point: Vector2,down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = point
	ev.index = id
	ev.pressed = down
	app._input(ev)

func run_voyage() -> bool:
	check(app.page=="title","boot title")
	await choose("new")
	check(app.page=="new","new via UI")
	await choose("mode:survival")
	await choose("start:1")
	await frames(8)
	var v: Voyage = app.voyage
	check(app.playing and app.page=="" and not v.d.creative, "survival entered")
	check(app.saves.exists(1),"slot exists after launch")
	await press(KEY_W)
	for i in 450:
		if app.boat.position.z< -27.:
			break
		await process_frame
	await press(KEY_W,false)
	print("First leg ",app.boat.position," speed ",app.boat.speed," nearest ",app.world.nearest.get("kind","none"))
	check(app.boat.position.z< -15. and app.boat.speed>4., "held throttle")
	check(app.world.nearest.get("id")=="start","approach starter supplies")
	await tap(KEY_E)
	check(v.d.used.has("start") and not app.world.active.has("start"),"collect through E")
	await tap(KEY_ESCAPE)
	check(paused and app.page=="pause","pause")
	check(not app.ui.buttons.any(func(btn: DeckButton) -> bool: return btn.key=="shop"),"shop hidden offline")
	var pose: Transform3D = app.boat.transform
	var moment := v.sky.time
	await frames(15)
	check(app.boat.transform.is_equal_approx(pose) and v.sky.time==moment,"pause freezes sea and body")
	await choose("gear")
	await choose("pick:rod")
	await choose("install:part")
	check(v.rank("rod")==1 and v.d.parts==1,"part installation")
	await choose("pick:engine")
	await choose("install:cash")
	check(v.rank("engine")==1,"cash upgrade")
	await tap(KEY_ESCAPE)
	await choose("resume")
	await tap(KEY_C)
	await frames(40)
	check(app.camera.zoom>.999,"helm transition")
	await tap(KEY_C)
	await tap(KEY_X)
	await frames(360)
	await tap(KEY_F)
	check(v.fishing=="wait" and app.line.visible,"cast and rig")
	await frames(40)
	var bob: Vector3 = app.line.float_body.position
	check(absf(bob.y-v.field.height(Vector2(bob.x,bob.z)))<.15,"bobber follows sea height")
	for i in 500:
		if v.fishing=="bite" and absf(v.needle()-v.target)<.1:
			break
		await process_frame
	await tap(KEY_F)
	check(v.d.fish==1 and v.d.records.size()==1,"bite, pull, encyclopedia")
	await tap(KEY_J)
	await choose("fish")
	await choose("entry:"+str(v.catch_id))
	check(app.ui.picked_fish==v.catch_id and app.page=="species","fish collection opens")
	await choose("pagefish:1")
	check(app.ui.picked_fish==(v.catch_id+1)%Catalog.FISH.size(),"turn page")
	for i in 3:
		await tap(KEY_ESCAPE)
	await tap(KEY_F5)
	await tap(KEY_ESCAPE)
	await choose("leave")
	check(app.page=="title","return to title")
	await choose("continue")
	await choose("load:1")
	await frames(6)
	check(app.playing and app.voyage.d.fish==1 and app.voyage.d.used.has("start"),"continue")
	check(not app.world.active.has("start"),"supply stays gone")
	await tap(KEY_ESCAPE)
	await choose("leave")
	await choose("new")
	await choose("mode:creative")
	await choose("start:2")
	await frames(5)
	check(app.voyage.d.creative,"creative")
	await tap(KEY_ESCAPE)
	await choose("sandbox")
	await choose("weather:6")
	await frames(280)
	check(app.voyage.sky.state==6 and app.voyage.field.strength>1.95,"force extreme weather")
	await tap(KEY_1)
	check(app.voyage.field.rogue_time>=.0,"keyboard rogue")
	app.prefs.touch = true
	root.size = Vector2i(412,915)
	await frames(5)
	app.hud.stick_center = Vector2(180,730)
	app.hud.touch = true
	touch(7,Vector2(180,682),true)
	check(app.controls.virtual.y<-.75 and app.controls.move().y>.75,"touch forward")
	await frames(22)
	check(app.boat.throttle>.3,"touch advances propeller")
	var cam: ChaseView = app.camera
	var before := cam.desired
	touch(8,Vector2(160,340),true)
	touch(9,Vector2(240,340),true)
	app.hud.drag(9,Vector2(355,340),Vector2(115,0))
	check(cam.desired>before+.35 and app.controls.move().y>.75,"pinch while steering")
	root.size = Vector2i(920,430)
	await frames(6)
	check(app.controls.virtual.is_zero_approx() and app.hud.stick_id==-42 and app.hud.view_touches.is_empty(),"resize releases stick and pinch")
	check(app.voyage.slot==2,"resize retains slot")
	await tap(KEY_ESCAPE)
	await choose("leave")
	return true

func reload_voyage() -> bool:
	await choose("continue")
	await choose("load:1")
	await frames(12)
	check(app.voyage.slot==1 and app.voyage.d.fish==1 and app.voyage.rank("engine")==1, "first slot state")
	check(app.voyage.d.used.has("start") and not app.world.active.has("start"),"no duplicate drops")
	await tap(KEY_ESCAPE)
	await choose("leave")
	await choose("continue")
	await choose("load:2")
	await frames(6)
	check(app.voyage.d.creative and app.voyage.sky.state==6 and app.voyage.field.rogue_time>.0,"second slot state")
	return true
