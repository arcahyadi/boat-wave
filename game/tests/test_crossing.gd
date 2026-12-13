extends SceneTree

var app
var failed := 0
var worst := 0.
var peak := 0
var sector_crossings := 0
var weather_seen := {}
var visited := {}

func check(ok: bool,label: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL ",label)

func _initialize() -> void:
	await process_frame
	app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(ProjectSettings.globalize_path("res://../.tools/qa/crossing-"+str(Time.get_ticks_usec())))
	root.add_child(app)
	app.new_creative = true
	app.begin(1,false,5819)
	var v: Voyage = app.voyage
	var boat: Skiff = app.boat
	var world: Encounters = app.world
	var f := v.field
	var direction := Vector2.UP
	Input.action_press("ahead")
	var last := Vector2.ZERO
	var last_base := Vector2.ZERO
	var steps := 0
	var total := 144000 if "--long" in OS.get_cmdline_user_args() else 18000
	var before := 0.
	for i in total:
		await physics_frame
		if i==180:
			before = OS.get_static_memory_usage()/1048576.
		steps += 1
		weather_seen[v.sky.state] = true
		visited[v.sky.region] = true
		var base := Vector2(f.offset_x,f.offset_z)
		var global := Vector2(boat.position.x,boat.position.z)+base
		worst = maxf(worst,last.distance_to(global))
		if base!=last_base:
			sector_crossings += 1
		last = global
		last_base = base
		peak = maxi(peak,world.active.size())
		if not boat.transform.is_finite() or not app.camera.transform.is_finite():
			check(false,"vessel/camera transform became invalid")
			break
		if absf(boat.position.y)>20.:
			check(false,"lost contact with the sea")
			break
		# Avoid piling up on a log during a straight-line stress run.
		if i>420 and i%180==0 and boat.speed<1.5:
			Input.action_press("starboard")
		elif i%180==120:
			Input.action_release("starboard")
		if i%1800==0 and i>0:
			app.camera.toggle()
	var after := OS.get_static_memory_usage()/1048576.
	print("CROSSING %d ticks %.1f m zones=%s weather=%s shifts=%d worst jump=%.3fm peak sites=%d memory %.1f -> %.1f MiB" % [steps,v.d.metres,visited.keys(),weather_seen.keys(),sector_crossings,worst,peak,before,after])
	check(steps==total and v.d.metres>1000.,"sustained sailing")
	check(sector_crossings>0 and worst<1.,"floating origin continuity")
	check(peak<=51,"bounded live sectors")
	check(after<before+20.,"static memory plateau")
	check(app.save_game(false),"end of route save")
	var data: Dictionary = app.saves.read(1)
	check(data.offset[0]==f.offset_x and data.offset[1]==f.offset_z,"origin persisted")
	var cash: int = v.d.cash
	app.to_title()
	app.begin(1,true)
	await physics_frame
	await physics_frame
	check(app.voyage.d.cash==cash,"resume retains progress")
	check(Vector2(app.boat.position.x,app.boat.position.z).distance_to(last-last_base)<1.,"resume at last coordinates")
	print("Crossing failures: ",failed)
	app.queue_free()
	await process_frame
	quit(0 if not failed else 1)
