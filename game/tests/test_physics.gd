extends SceneTree
var failed := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failed += 1
		printerr("FAIL: ",description)

func _initialize() -> void:
	await process_frame
	var boats: Array[Skiff] = []
	var fields: Array[SeaField] = []
	for i in 5:
		var b: Skiff = preload("res://boat/skiff.tscn").instantiate()
		var field := SeaField.new()
		field.set_sea(3. if i>1 else 0.,(i-2)*PI/4.,true)
		fields.append(field)
		b.field = field
		b.position.y = field.height(Vector2.ZERO)
		root.add_child(b)
		boats.append(b)
	var pitch := Vector3.ZERO
	var roll := Vector3.ZERO
	var helm := boats[1]
	helm.command.y = 1.0
	for frame in 740:
		await physics_frame
		for f in fields:
			f.tick(1./60.)
		if frame==385:
			print("Engine on: ",helm.speed,"m/s")
			check(helm.speed>5.8 and helm.speed<9.3,"motor reaches design speed")
			helm.command.x = 1.
		if frame==530:
			print("Turn: ",helm.forward())
			check(helm.forward().x>.55,"starboard input turns toward +X")
			helm.command = Vector2.ZERO
			helm.engine = false
		if frame>120:
			for i in 3:
				pitch[i] = maxf(pitch[i],absf(boats[i+2].basis.z.y))
				roll[i] = maxf(roll[i],absf(boats[i+2].basis.x.y))
	print("Rest Y=",boats[0].position.y," coast=",helm.speed," pitch=",pitch," roll=",roll)
	check(absf(boats[0].position.y)<.035 and absf(boats[0].linear_velocity.y)<.03,"boat at rest")
	check(helm.speed<4.5 and helm.speed>0.0,"drag and coasting")
	check(pitch.x>.06 and roll.x<.03,"head waves cause pitch")
	check(roll.z>.06 and pitch.z<.03,"beam waves cause roll")
	check(pitch.y>.035 and roll.y>.035,"quartering waves rock both axes")
	for b in boats:
		check(b.basis.y.y>.9 and absf(b.position.y)<2.5,"stable boat")
		b.queue_free()
	print("Physics failures ",failed)
	await process_frame
	quit(1 if failed else 0)
