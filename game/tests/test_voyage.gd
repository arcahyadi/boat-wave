extends SceneTree

var failures := 0
var checks := 0

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", text)

func _initialize() -> void:
	await process_frame
	if "--negative" in OS.get_cmdline_user_args():
		check(false,"negative control")
	elif (await test())!=true:
		check(false,"test did not reach end")
	print("VOYAGE: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func test() -> bool:
	var path := ProjectSettings.globalize_path("res://../.tools/qa/slots-"+str(Time.get_ticks_usec()))
	var save := SlotStore.new(path)
	var b: Skiff = preload("res://boat/skiff.tscn").instantiate()
	root.add_child(b)
	var v := Voyage.new(38147,false)
	b.field = v.field
	var objects := Encounters.new()
	root.add_child(objects)
	objects.start(v.chart,v.field,v.d.used)
	v.sky.step(.5,b.field,v.chart,Vector2.ZERO)
	v.field.trigger_rogue(Vector2.ZERO,Vector2.UP)
	v.sky.step(7.,b.field,v.chart,Vector2.ZERO)
	objects.update(b,v.sky,.02)
	check(objects.active.has("start"),"starter supplies")
	var island := {"id":"home","kind":"island"}
	check(v.salvage(island) and not v.salvage(island),"finite island")
	check(v.upgrade("engine",false) and v.rank("engine")==1,"cash upgrade")
	check(v.upgrade("rod",true) and v.rank("rod")==1,"part upgrade")
	v.d.food = 36.
	v.mission()
	for i in 3:
		v.fish_action(0.)
		v.fish_step(6.)
		while v.fishing=="bite" and absf(v.needle()-v.target)>.04:
			v.fish_step(.01)
		v.fish_action(0.)
		check(v.fishing=="result","land catch")
		v.fish_step(5.)
	check(v.job_progress()>=v.job_goal(),"mission completed")
	v.mission()
	check(v.d.job==-1,"mission reward")
	check(v.d.records.size()>0 and v.d["catch"].size()==3,"recorded")
	v.inventory("eat")
	var balance: int = v.d.cash
	v.inventory("sell")
	check(v.d.food>36 and v.d["catch"].is_empty() and v.d.cash>balance,"consumption and sale")
	check(save.write(1,save.snapshot(v,b)),"slot 1 initial")
	check(save.write(2,save.snapshot(v,b)),"slot 2 initial")
	var stable: Dictionary = save.read(2)
	check(stable.records.size()>0,"save roundtrip")
	var back := save.restore(stable,2,b)
	check(back.d.used.has("home") and not back.salvage(island),"no repeated part")
	check(absf(back.field.height(Vector2.ZERO)-v.field.height(Vector2.ZERO))<.001,"wave phase persists")
	for i in 8:
		await physics_frame
	var pos := b.position
	var old_cash: int = back.d.cash
	var old_parts: int = back.d.parts
	back.recover(b)
	back.recover(b)
	var result := save.snapshot(back,b)
	check(back.d.sunk==1 and back.d.cash==old_cash-floori(old_cash*.03) and back.d.parts==old_parts-1,"one penalty")
	check(result.pose[0]==pos.x and result.pose[2]==pos.z,"same location")
	check(save.write(1,result),"save after recovery")
	var returned := save.restore(save.read(1),1,b)
	check(returned.guard>0. and returned.d.sunk==1 and returned.d.cash==back.d.cash,"no repeated sinking")
	check(save.read(2).cash==old_cash,"independent slots")
	var f := FileAccess.open(save.path_for(1),FileAccess.WRITE)
	f.store_string("{")
	f.close()
	check(save.read(1).cash==old_cash and save.recovered,"recover last backup")
	check(save.write(1,result),"write after recovery")
	f = FileAccess.open(save.path_for(1),FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":999}))
	f.close()
	check(save.read(1).is_empty() and not save.write(1,result),"newer save refused even with backup")
	check(save.erase(1) and not save.exists(1),"erase one slot")
	var free := Voyage.new(2,true)
	free.d.cash = 0
	free.hit(180.)
	free.select(3,false)
	check(free.d.tier==3 and free.d.hull==100. and free.upgrade("radar",false),"creative")
	for kind: String in OceanChart.ITEMS:
		objects.sandbox(kind,Vector2(0,-15))
	objects.update(b,free.sky,.1)
	check(objects.active.has("sandboxwhale"),"generated models")
	b.queue_free()
	objects.queue_free()
	await process_frame
	print("SAVE_ROUNDTRIP ","ok" if failures==0 else "failed")
	return true
