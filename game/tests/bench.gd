extends SceneTree

const SAMPLES := 240
var app
var last := 0

func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if args.size() else "normal"
	app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(ProjectSettings.globalize_path("res://../.tools/qa/bench-"+str(Time.get_ticks_usec())))
	root.add_child(app)
	app.new_creative = true
	app.begin(1,false,57001)
	app.prefs.quality = int(args[1]) if args.size()>1 else 1
	app._apply_preferences()
	app.voyage.sky.override_state = 5
	app.voyage.sky.climate = MarineWeather.CLIMATES[5]
	app.voyage.sky.force_day(7.)
	app.voyage.sky.rain = .61
	app.world.sandbox("island",Vector2(43,-111))
	app.world.sandbox("whale",Vector2(-9,-31))
	app.world.sandbox("cargo",Vector2(28,-60))
	app.voyage.field.trigger_rogue(Vector2.ZERO,Vector2.DOWN)
	app.boat.linear_velocity = Vector3(0,0,-5.9)
	Input.action_press("ahead")
	match mode:
		"helm":
			app.camera.desired = 1.0
			app.voyage.sky.force_day(23.2)
			app.boat.set_lamps(true)
			app.pressed("wipe")
		"no_sea":
			app.ocean.surface.visible = false
		"no_sky":
			for child in app.ocean.get_children():
				if child is MeshInstance3D and child.material_override==app.ocean.dome:
					child.visible = false
		"half":
			root.scaling_3d_scale = .5
		"no_hud":
			app.hud.visible = false
		"no_msaa":
			root.msaa_3d = Viewport.MSAA_DISABLED
	var samples: Array[float] = []
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	if DisplayServer.get_name()!="headless":
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for i in (SAMPLES+65):
		await process_frame
		var now := Time.get_ticks_usec()
		if i>=65:
			samples.append((now-last)/1000.)
			if DisplayServer.get_name()!="headless":
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
		last = now
	samples.sort()
	var avg: float = samples.reduce(func(a,b):return a+b,0.)/SAMPLES
	print("BENCH %s %s q%d mean=%.2f p95=%.2f cpu_render=%.2f gpu=%.2f draw=%d tris=%d static_MiB=%.1f video_MiB=%.1f" % [
		mode,root.size,app.prefs.quality,avg,samples[floori(.95*SAMPLES)],
		cpu.reduce(func(a,b):return a+b,0.)/SAMPLES, gpu.reduce(func(a,b):return a+b,0.)/SAMPLES,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		OS.get_static_memory_usage()/1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0])
	app.queue_free()
	await process_frame
	quit()
