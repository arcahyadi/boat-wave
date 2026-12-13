extends SceneTree

func _initialize() -> void:
	var f := SeaField.new()
	var err := 0.0
	var peak := 0.0
	var samples := 0
	for size: float in [0.0,0.4,3.0,0.65,1.45,2.35]:
		f.set_sea(size,.72,samples<3000)
		f.trigger_rogue(Vector2.ZERO,Vector2.DOWN)
		for i in 1000:
			f.tick(.02)
			var p := Vector2(float(i%71)-35.,float(i%53)-26.)
			var xyz := f.displaced(p)
			var h := f.height(Vector2(xyz.x,xyz.z))
			err = maxf(err, absf(h-xyz.y))
			peak = maxf(peak,absf(h))
			samples += 1
	var point := Vector2(-40.,35.)
	var before := f.height(point)
	f.rebase(Vector2(1024.,-1024.))
	var after := f.height(point-Vector2(1024.,-1024.))
	var ok := err < .1 and absf(before-after) < .002 and peak > 4.0 and samples == 6000
	print("CPU inverse, ",samples," probes. Max vertical error ",err,"m. Peak ",peak,"m. Rebase error ",absf(before-after),"m.")
	quit(0 if ok else 1)
