extends SceneTree

# The field owns simulation time. No camera activity should advance a wake.
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func _initialize() -> void:
	await process_frame
	var ocean := OceanView.new()
	root.add_child(ocean)
	var f := ocean.field
	var p := Vector3.ZERO
	for i in 11:
		f.tick(.42)
		p.z -= 2.
		ocean.sync(p,Vector2.UP,6.)
	var track: PackedVector4Array = ocean.water.get_shader_parameter("track")
	check(track.size()==OceanView.TRAIL_COUNT,"GPU receives full track")
	check(track[0].z==1. and track[1].z==1.,"immersed stern generates foam")
	var old := track[2]
	f.tick(.42)
	p.x += 1.
	ocean.sync(p,Vector2.RIGHT,6.)
	check(ocean._track[3]==old,"past track does not rotate with hull")
	var frozen := ocean._track.duplicate()
	for j in 20:
		ocean.sync(p,Vector2.RIGHT,6.)
	check(ocean._track==frozen,"photo pause")
	var shift := Vector2(1024.,-1536.)
	f.rebase(shift)
	p -= Vector3(shift.x,0.,shift.y)
	ocean.sync(p,Vector2.RIGHT,6.)
	for j in range(1,track.size()):
		var moved := ocean._track[j]+Vector4(shift.x,shift.y,0.,0.)
		check(moved.distance_to(frozen[j])<.0002,"sector shift preserves foam")
	f.tick(.42)
	ocean.sync(p,Vector2.RIGHT,6.,1.,Vector2(1.,0.))
	check(ocean._track[0].z==0. and ocean._track[1].z>0.,"dry propeller stops fresh foam")
	for i in OceanView.TRAIL_COUNT:
		f.tick(.42)
		ocean.sync(p,Vector2.RIGHT,6.,1.,Vector2.ZERO)
	for sample in ocean._track:
		check(sample.z==0.,"airborne wake dissipates")
	f.tick(.48)
	ocean.sync(p,Vector2.RIGHT,4.)
	f.tick(.48)
	ocean.sync(p+Vector3.RIGHT,Vector2.RIGHT,5.)
	ocean.sync(p+Vector3.RIGHT*100.,Vector2.RIGHT,0.)
	check(ocean._track[1].z==0.,"teleport never draws a connecting line")
	ocean.sync(p,Vector2.RIGHT,5.)
	f.tick(.42)
	ocean.sync(p,Vector2.RIGHT,5.)
	ocean.sync(p,Vector2.RIGHT,5.,1.45)
	check(ocean._track[1].z==0.,"resized boat starts its own trail")
	ocean.field = SeaField.new()
	ocean.sync(Vector3.ZERO,Vector2.UP,0.)
	check(ocean._track[0].z==0. and ocean._track[-1].z==0.,"new slot has no prior wake")
	var b: Skiff = load("res://boat/skiff.tscn").instantiate()
	b.field = ocean.field
	b.field.set_sea(.0)
	root.add_child(b)
	b.place(Transform3D(Basis.IDENTITY,Vector3.UP*8.),Vector3.FORWARD*6.)
	for i in 5:
		await physics_frame
	check(b.speed>4. and b.waterline==Vector2.ZERO,"flying at speed with no contact")
	b.place(Transform3D(Basis.IDENTITY,Vector3.ZERO))
	for i in 8:
		await physics_frame
	check(b.waterline.x>.25 and b.waterline.y>.25,"bow and stern wet at rest")
	b.queue_free()
	ocean.queue_free()
	await process_frame
	if "negative" in OS.get_cmdline_user_args():
		check(false,"negative control")
	print("Wake: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
