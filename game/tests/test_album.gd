extends SceneTree
# Exercise the actual framebuffer and the pause path with a rendering device.
var checks := 0
var issues := 0
var app

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		issues += 1
		printerr("FAIL ",label)

func _initialize() -> void:
	if DisplayServer.get_name()=="headless":
		printerr("test_album requires a renderer")
		quit(2)
		return
	await process_frame
	app = load("res://main.tscn").instantiate()
	var dir := ProjectSettings.globalize_path("res://../.tools/qa/photos-%s"%Time.get_ticks_usec())
	app.saves = SlotStore.new(dir)
	root.add_child(app)
	var done: Variant = await _exercise()
	expect(done==true,"suite finished")
	app.queue_free()
	await process_frame
	print("Photo mode and encyclopedia: ",checks," checks, ",issues," failures")
	quit(1 if issues else 0)

func _exercise() -> bool:
	app.begin(1,false,798)
	for i in 12:
		await process_frame
	app.world.sandbox("whale",Vector2(4,-16))
	var whale: Dictionary = app.world.active.sandboxwhale
	whale.phase = 1.5
	whale.heading = 0.
	for i in 6:
		await process_frame
	app.pressed("photo")
	var v: Voyage = app.voyage
	var start: float = v.sky.time
	var cash: int = v.d.cash
	expect(paused and app.hud.photo,"paused")
	await app.take_photo()
	expect(v.d.photos==1 and app.saves.photos().size()==1,"one saved")
	expect(v.d.cash==cash+8500 and v.d.awards.has("photo"),"whale and badge")
	cash = v.d.cash
	await app.take_photo()
	expect(v.d.photos==2 and app.saves.photos().size()==2,"two unique files")
	expect(v.d.cash==cash,"one whale bonus")
	expect(v.sky.time==start and app.hud.regions.is_empty(),"no HUD and frozen world")
	app.pressed("photo")
	app.pressed("journal")
	app.pressed("photos")
	await process_frame
	expect(app.ui.list.get_child(1) is TextureRect,"album preview")
	app.pressed("album:-1")
	await process_frame
	expect(app.ui.photo_index==1,"wrap")
	expect(app.saves.read(1).photos==2,"photos saved to slot")
	for i in Catalog.FISH.size():
		v.d.records[str(i)] = {"n":1,"kg":Catalog.FISH[i][4]}
		app.ui.picked_fish = i
		app.ui.show_page("species",false)
		await process_frame
		await RenderingServer.frame_post_draw
		var plate = app.ui.list.get_child(0)
		expect(plate is FishPrint and plate.known and plate.species==i,"plate "+str(i))
	return true
