extends SceneTree

func _initialize() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless":
		printerr("GPU test requires a display")
		quit(2)
		return
	var scene := Node3D.new()
	root.add_child(scene)
	var ocean := OceanView.new()
	scene.add_child(ocean)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tests/water_probe.gdshader")
	ocean.surface.material_override = mat
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12.0
	scene.add_child(camera)
	camera.look_at_from_position(Vector3(0,24,0),Vector3.ZERO,Vector3.FORWARD)
	root.msaa_3d = Viewport.MSAA_DISABLED
	var failed := false
	# Repeat the same resolutions and quality changes for a distant chart
	# origin. The geometry remains near zero while the wave phases rebase.
	for stage in 6:
		var q := stage%3
		if stage==3:
			ocean.field.rebase(Vector2(8192.,-5120.))
			print("Post-rebase samples")
		ocean.set_quality(q)
		for mode in 4:
			var f := ocean.field
			f.set_sea([.4,3.,1.5,2.35][mode],.73,mode<2)
			f.rogue_time = -1.0
			if mode == 3:
				f.trigger_rogue(Vector2.ZERO,Vector2(.7,.3))
			f.tick(11.8)
			f.update_material(mat)
			await process_frame
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			# The camera receives viewport coordinates. The readback uses physical
			# pixels, which can differ when mobile canvas scaling is enabled.
			var mapped := root.get_visible_rect()
			var pixel_to_view := mapped.size/Vector2(image.get_size())
			if q==0 and mode==0:
				print("Framebuffer ",image.get_size()," logical ",mapped.size)
			var worst := 0.0
			var count := 0
			for x in range(3,image.get_width()-3,7):
				for y in range(3,image.get_height()-3,7):
					var screen := mapped.position+Vector2(x+.5,y+.5)*pixel_to_view
					var wp := camera.project_position(screen,24.0)
					var cpu := f.height(Vector2(wp.x,wp.z))
					var rgb := image.get_pixel(x,y).srgb_to_linear()
					var gpu := roundf((rgb.r-.1)*37.5) + (rgb.g-.1)*1.25 - 15.
					worst = maxf(worst,absf(cpu-gpu))
					count += 1
			print("Grid ",q," sea ",mode," points ",count," max mesh height delta ",snappedf(worst,.0001)," m")
			if worst > .10 or count < 200:
				failed = true
	quit(1 if failed else 0)
