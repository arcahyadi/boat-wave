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
	_test_hull_damage()
	_test_repair_threshold()
	_test_bail_water()
	_test_full_drum_salvage()
	_test_pilot_engine_shutdown(b)
	_test_restore_stalled_slot(save,b)
	b.queue_free()
	objects.queue_free()
	await process_frame
	print("SAVE_ROUNDTRIP ","ok" if failures==0 else "failed")
	return true

func _test_hull_damage() -> void:
	check(Voyage.hull_percent(100.0) == 100 and Voyage.hull_percent(105.4) == 100,"hull_percent clamp high")
	check(Voyage.hull_percent(83.8) == 84 and Voyage.hull_percent(69.6) == 70,"hull_percent rounding")
	check(Voyage.hull_percent(0.5) == 1 and Voyage.hull_percent(0.49) == 0,"hull_percent half boundary")
	check(Voyage.hull_percent(0.0) == 0 and Voyage.hull_percent(-5.0) == 0 and Voyage.hull_percent(NAN) == 0,"hull_percent clamp low and nan")

	var seq := Voyage.new(77,false)
	var seq_notices: Array[String] = []
	seq.notice.connect(func(text: String) -> void: seq_notices.append(text))
	seq.hit(16.2)
	check(absf(float(seq.d.hull) - 83.8) < 0.0001 and Voyage.hull_percent(float(seq.d.hull)) == 84,"hit 16.2 leaves 83.8 shown 84")
	check(absf(float(seq.d.motor) - 91.252) < 0.0001 and absf(float(seq.d.water) - 10.368) < 0.0001,"hit 16.2 motor and water precision")
	check(seq_notices.size() == 1 and seq_notices[0] == Catalog.safe_format(L10n.t("sim.notice.impact"),[16]),"hit 16.2 notice -16")
	seq.hit(14.2)
	check(absf(float(seq.d.hull) - 69.6) < 0.0001 and Voyage.hull_percent(float(seq.d.hull)) == 70,"hit 14.2 leaves 69.6 shown 70")
	check(seq_notices.size() == 2 and seq_notices[1] == Catalog.safe_format(L10n.t("sim.notice.impact"),[14]),"hit 14.2 notice -14")

	var frac := Voyage.new(78,false)
	var frac_notices: Array[String] = []
	frac.notice.connect(func(text: String) -> void: frac_notices.append(text))
	frac.hit(3.0)
	check(absf(float(frac.d.hull) - 97.0) < 0.0001 and frac_notices.is_empty(),"hit threshold 3.0 silent")
	frac.hit(0.4)
	check(absf(float(frac.d.hull) - 96.6) < 0.0001 and Voyage.hull_percent(float(frac.d.hull)) == 97 and frac_notices.is_empty(),"fractional sub-threshold silent")
	frac.hit(3.4)
	check(absf(float(frac.d.hull) - 93.2) < 0.0001 and Voyage.hull_percent(float(frac.d.hull)) == 93,"fractional 96.6 to 93.2")
	check(frac_notices.size() == 1 and frac_notices[0] == Catalog.safe_format(L10n.t("sim.notice.impact"),[4]),"fractional 97 to 93 notice -4")
	frac.hit(3.4)
	check(absf(float(frac.d.hull) - 89.8) < 0.0001 and Voyage.hull_percent(float(frac.d.hull)) == 90,"fractional 93.2 to 89.8")
	check(frac_notices.size() == 2 and frac_notices[1] == Catalog.safe_format(L10n.t("sim.notice.impact"),[3]),"fractional 93 to 90 notice -3")

	var low := Voyage.new(79,false)
	var low_notices: Array[String] = []
	low.notice.connect(func(text: String) -> void: low_notices.append(text))
	low.d.hull = 12.4
	low.hit(45.0)
	check(float(low.d.hull) == 0.0 and Voyage.hull_percent(float(low.d.hull)) == 0,"overkill floors hull at 0")
	check(low_notices.size() == 1 and low_notices[0] == Catalog.safe_format(L10n.t("sim.notice.impact"),[12]),"overkill caps notice at remaining 12")
	low.hit(20.0)
	check(float(low.d.hull) == 0.0 and low_notices.size() == 1,"zero hull hit emits no -0 notice")
	low.d.hull = 0.4
	low.d.motor = 50.0
	low.d.water = 10.0
	low.hit(6.0)
	check(float(low.d.hull) == 0.0 and absf(float(low.d.motor) - 46.76) < 0.0001 and absf(float(low.d.water) - 13.84) < 0.0001,"near-0 hull updates simulation")
	check(low_notices.size() == 1,"near-0 shown 0 emits no -0 notice")
	low.d.hull = 0.6
	low.hit(6.0)
	check(float(low.d.hull) == 0.0 and low_notices.size() == 2 and low_notices[1] == Catalog.safe_format(L10n.t("sim.notice.impact"),[1]),"near-0 shown 1 to 0 notice -1")

	var up := Voyage.new(80,false)
	var up_notices: Array[String] = []
	up.notice.connect(func(text: String) -> void: up_notices.append(text))
	up.d.gear["hull"] = 2
	up.d.tier = 1
	var divisor: float = 1.0 + 2.0 * 0.48 + 1.0 * 0.12
	up.hit(6.0)
	check(absf(float(up.d.hull) - (100.0 - 6.0 / divisor)) < 0.0001 and up_notices.is_empty(),"upgrade reduces harm below threshold")
	up.d.hull = 100.0
	up.hit(20.0)
	check(absf(float(up.d.hull) - (100.0 - 20.0 / divisor)) < 0.0001 and Voyage.hull_percent(float(up.d.hull)) == 90,"upgrade hit 1 leaves shown 90")
	check(up_notices.size() == 1 and up_notices[0] == Catalog.safe_format(L10n.t("sim.notice.impact"),[10]),"upgrade hit 1 notice -10")
	up.hit(20.0)
	check(absf(float(up.d.hull) - (100.0 - 40.0 / divisor)) < 0.0001 and Voyage.hull_percent(float(up.d.hull)) == 81,"upgrade hit 2 leaves shown 81")
	check(up_notices.size() == 2 and up_notices[1] == Catalog.safe_format(L10n.t("sim.notice.impact"),[9]),"upgrade hit 2 notice -9")

	var cre := Voyage.new(81,true)
	var cre_notices: Array[String] = []
	cre.notice.connect(func(text: String) -> void: cre_notices.append(text))
	cre.hit(50.0)
	check(float(cre.d.hull) == 100.0 and float(cre.d.motor) == 100.0 and float(cre.d.water) == 0.0 and cre_notices.is_empty(),"creative hit ignored")

	var prot := Voyage.new(82,false)
	var prot_notices: Array[String] = []
	prot.notice.connect(func(text: String) -> void: prot_notices.append(text))
	prot.guard = 5.0
	prot.hit(50.0)
	check(float(prot.d.hull) == 100.0 and float(prot.d.motor) == 100.0 and float(prot.d.water) == 0.0 and prot_notices.is_empty(),"guard hit ignored")
	prot.guard = 0.0
	prot.sinking = true
	prot.hit(50.0)
	check(float(prot.d.hull) == 100.0 and float(prot.d.motor) == 100.0 and float(prot.d.water) == 0.0 and prot_notices.is_empty(),"sinking hit ignored")

	var prev_locale: String = L10n.current
	for code: String in L10n.CODES:
		L10n.apply(code)
		var loc_v := Voyage.new(83,false)
		var loc_notices: Array[String] = []
		loc_v.notice.connect(func(text: String) -> void: loc_notices.append(text))
		loc_v.hit(16.2)
		var expected_notice: String = Catalog.safe_format(L10n.t("sim.notice.impact"),[16])
		var hold_state: String = L10n.t("menu.hold.boat_state") % [Voyage.hull_percent(float(loc_v.d.hull)),int(loc_v.d.motor),int(loc_v.d.water)]
		check(loc_notices.size() == 1 and loc_notices[0] == expected_notice and loc_notices[0].contains("16%") and hold_state.contains("84%"),"i18n hull consistency " + code)
		loc_v.hit(14.2,true)
		var expected_wave: String = Catalog.safe_format(L10n.t("sim.notice.wave_impact"),[14])
		var obj_14: String = Catalog.safe_format(L10n.t("sim.notice.impact"),[14])
		check(loc_notices.size() == 2 and loc_notices[1] == expected_wave and expected_wave != obj_14 and loc_notices[1].contains("14%") and Voyage.hull_percent(float(loc_v.d.hull)) == 70,"i18n wave_impact consistency " + code)
		check(loc_v.upgrade("rod",true) and loc_v.rank("rod") == 1,"i18n rod part upgrade " + code)
		var rod_info: Array = Catalog.UPGRADES["rod"]
		var expected_up: String = Catalog.safe_format(L10n.t("sim.log.upgrade"),[str(rod_info[0]),1])
		var expected_log: String = Catalog.safe_format(L10n.t("sim.log.stamp"),[loc_v.sky.day,loc_v.sky.clock_text(),expected_up])
		check(loc_notices.size() == 3 and loc_notices[2] == expected_up and not loc_notices[2].contains(loc_v.sky.clock_text()),"i18n upgrade notice without stamp " + code)
		check(Voyage.journal_text(str(loc_v.d.log[0])) == expected_log and expected_log != expected_up,"i18n upgrade log keeps stamp " + code)
	L10n.apply(prev_locale)

func _test_repair_threshold() -> void:
	var rep := Voyage.new(84,false)
	var rep_notices: Array[String] = []
	rep.notice.connect(func(text: String) -> void: rep_notices.append(text))
	rep.hit(53.3)
	check(absf(float(rep.d.hull) - 46.7) < 0.0001 and Voyage.hull_percent(float(rep.d.hull)) == 47,"hit 53.3 leaves 46.7 shown 47")
	check(absf(float(rep.d.motor) - 71.218) < 0.0001 and int(rep.d.motor) == 71,"hit 53.3 motor precision")
	check(absf(float(rep.d.water) - 34.112) < 0.0001 and int(rep.d.kits) == 2,"hit 53.3 water and starting kits")
	rep_notices.clear()
	rep.inventory("repair")
	check(int(rep.d.kits) == 1 and absf(float(rep.d.hull) - 99.7) < 0.0001 and Voyage.hull_percent(float(rep.d.hull)) == 100,"first repair leaves 99.7 shown 100")
	check(float(rep.d.motor) == 100.0 and int(rep.d.motor) == 100 and float(rep.d.water) == 0.0,"first repair restores motor 100 and bails water")
	check(rep_notices.is_empty(),"first repair emits no refusal")
	rep.inventory("repair")
	check(int(rep.d.kits) == 1 and absf(float(rep.d.hull) - 99.7) < 0.0001 and float(rep.d.motor) == 100.0,"second repair keeps kit when hull 99.7 shown 100 and motor 100")
	check(rep_notices.size() == 1 and rep_notices[0] == L10n.t("sim.notice.no_repair"),"second repair emits no_repair")

	var mot := Voyage.new(85,false)
	var mot_notices: Array[String] = []
	mot.notice.connect(func(text: String) -> void: mot_notices.append(text))
	mot.d.hull = 99.7
	mot.d.motor = 99.7
	check(Voyage.hull_percent(float(mot.d.hull)) == 100 and int(mot.d.motor) == 99,"motor 99.7 shows 99 while hull 99.7 shows 100")
	mot.inventory("repair")
	check(int(mot.d.kits) == 1 and float(mot.d.hull) == 100.0 and float(mot.d.motor) == 100.0 and mot_notices.is_empty(),"repair works when motor < 100 even if hull shows 100")
	mot.d.motor = 85.0
	mot.inventory("repair")
	check(int(mot.d.kits) == 0 and float(mot.d.motor) == 100.0 and mot_notices.is_empty(),"repair works when hull 100 and motor < 100")
	mot.d.motor = 85.0
	mot.inventory("repair")
	check(int(mot.d.kits) == 0 and float(mot.d.motor) == 85.0 and mot_notices.size() == 1 and mot_notices[0] == L10n.t("sim.notice.no_repair"),"repair refused when out of kits")

	var hull99 := Voyage.new(86,false)
	var hull99_notices: Array[String] = []
	hull99.notice.connect(func(text: String) -> void: hull99_notices.append(text))
	hull99.d.hull = 99.5
	hull99.d.motor = 100.0
	check(Voyage.hull_percent(float(hull99.d.hull)) == 100,"hull 99.5 shows 100")
	hull99.inventory("repair")
	check(int(hull99.d.kits) == 2 and absf(float(hull99.d.hull) - 99.5) < 0.0001 and hull99_notices.size() == 1 and hull99_notices[0] == L10n.t("sim.notice.no_repair"),"hull 99.5 shown 100 refuses repair")
	hull99_notices.clear()
	hull99.d.hull = 99.4
	check(Voyage.hull_percent(float(hull99.d.hull)) == 99,"hull 99.4 shows 99")
	hull99.inventory("repair")
	check(int(hull99.d.kits) == 1 and float(hull99.d.hull) == 100.0 and float(hull99.d.motor) == 100.0 and hull99_notices.is_empty(),"repair works when hull shows 99 and motor 100")

func _test_bail_water() -> void:
	var v := Voyage.new(87,false)
	v.d.water = 0.0
	v.d.energy = 80.0
	v.inventory("bail")
	check(float(v.d.water) == 0.0 and is_equal_approx(float(v.d.energy),80.0),"dry bail does not spend energy")

	v.d.water = 40.0
	v.d.energy = 80.0
	v.inventory("bail")
	check(is_equal_approx(float(v.d.water),5.0) and is_equal_approx(float(v.d.energy),72.0),"wet bail drains 35 water and costs 8 energy")
	v.inventory("bail")
	check(float(v.d.water) == 0.0 and is_equal_approx(float(v.d.energy),64.0),"second wet bail dries hull and costs 8 energy")
	v.inventory("bail")
	check(float(v.d.water) == 0.0 and is_equal_approx(float(v.d.energy),64.0),"bail after drying spends no energy")

	var c := Voyage.new(88,true)
	c.d.water = 40.0
	c.d.energy = 80.0
	c.inventory("bail")
	check(is_equal_approx(float(c.d.water),5.0) and is_equal_approx(float(c.d.energy),80.0),"creative wet bail is free")
	c.d.water = 0.0
	c.inventory("bail")
	check(float(c.d.water) == 0.0 and is_equal_approx(float(c.d.energy),80.0),"creative dry bail leaves energy intact")

func _test_full_drum_salvage() -> void:
	var v := Voyage.new(89,false)
	var notices: Array[String] = []
	v.notice.connect(func(text: String) -> void: notices.append(text))
	var tank_full_msg: String = L10n.t("sim.notice.tank_full")
	check(tank_full_msg != "sim.notice.tank_full","tank_full l10n key resolves")

	var drum := {"id":"qa-drum-1","kind":"drum"}
	v.d.fuel = 100.0
	var xp0: int = int(v.d.xp)
	var log0: int = v.d.log.size()
	check(not v.salvage(drum),"full tank refuses drum at 100")
	check(not v.d.used.has(drum.id) and is_equal_approx(float(v.d.fuel),100.0) and int(v.d.xp) == xp0 and v.d.log.size() == log0,"full tank drum not consumed and grants no reward")
	check(notices.size() == 1 and notices[0] == tank_full_msg,"full tank emits tank_full notice")

	notices.clear()
	v.d.fuel = 99.9
	check(not v.salvage(drum),"99.9 fuel shown as 100% refuses drum")
	check(not v.d.used.has(drum.id) and is_equal_approx(float(v.d.fuel),99.9) and int(v.d.xp) == xp0 and v.d.log.size() == log0,"99.9 fuel drum stays available with no reward")
	check(notices.size() == 1 and notices[0] == tank_full_msg,"99.9 fuel emits tank_full notice")

	check(v.upgrade("tank",false) and v.max_fuel() == 145,"tank upgrade raises max_fuel to 145")
	notices.clear()
	xp0 = int(v.d.xp)
	log0 = v.d.log.size()
	v.d.fuel = float(v.max_fuel())
	check(not v.salvage(drum) and not v.d.used.has(drum.id) and int(v.d.xp) == xp0 and v.d.log.size() == log0,"upgraded full tank refuses drum without reward")
	check(notices.size() == 1 and notices[0] == tank_full_msg,"upgraded full tank emits tank_full notice")

	notices.clear()
	v.d.fuel = float(v.max_fuel()) - 0.1
	check(not v.salvage(drum) and not v.d.used.has(drum.id) and int(v.d.xp) == xp0 and v.d.log.size() == log0,"upgraded tank near-full rounded 100% refuses drum")
	check(notices.size() == 1 and notices[0] == tank_full_msg,"upgraded tank near-full emits tank_full notice")

	notices.clear()
	v.d.fuel = 99.9
	check(v.salvage(drum),"same drum can be salvaged once upgraded tank has room")
	check(v.d.used.has(drum.id) and is_equal_approx(float(v.d.fuel),145.0) and int(v.d.xp) == xp0 + 15,"salvaged drum refills fuel, marks used, and grants XP")
	check(notices.size() == 1 and notices[0] == L10n.t("sim.log.salvage_drum"),"salvaged drum emits drum notice")

	var v2 := Voyage.new(90,false)
	var drum2 := {"id":"qa-drum-2","kind":"drum"}
	v2.d.fuel = 40.0
	check(v2.salvage(drum2) and v2.d.used.has(drum2.id) and is_equal_approx(float(v2.d.fuel),100.0),"base tank with room salvages drum")

func _test_pilot_engine_shutdown(b: Skiff) -> void:
	var v := Voyage.new(91,false)
	b.field = v.field
	v.d.gear["pilot"] = 1
	v.d.fuel = 0.0
	v.d.motor = 100.0
	b.engine = true
	b.throttle = 0.0
	v.pilot = true
	v.step(0.1,b)
	check(not b.engine and not v.pilot,"step turns off engine and pilot when fuel is zero")

	v.d.fuel = 0.001
	v.d.motor = 100.0
	b.engine = true
	b.throttle = 1.0
	v.pilot = true
	v.step(0.1,b)
	check(float(v.d.fuel) <= 0.0 and not b.engine and not v.pilot,"step turns off engine and pilot when fuel runs dry")

	v.d.fuel = 80.0
	v.d.motor = 0.0
	b.engine = true
	b.throttle = 0.0
	v.pilot = true
	v.step(0.1,b)
	check(not b.engine and not v.pilot,"step turns off engine and pilot when motor is zero")

	var c := Voyage.new(92,true)
	b.field = c.field
	c.d.gear["pilot"] = 1
	c.d.fuel = 0.0
	c.d.motor = 0.0
	b.engine = true
	b.throttle = 0.0
	c.pilot = true
	c.step(0.1,b)
	check(b.engine and c.pilot,"creative step keeps engine and pilot active at zero fuel and motor")

func _test_restore_stalled_slot(save: SlotStore, b: Skiff) -> void:
	var copy_store := SlotStore.new(save.folder.path_join("restore-stalled"))
	var src := Voyage.new(93,false)
	b.field = src.field
	b.engine = true
	var base: Dictionary = copy_store.snapshot(src,b)

	var fuel_copy: Dictionary = base.duplicate(true)
	fuel_copy["engine"] = true
	fuel_copy["fuel"] = 0.0
	fuel_copy["motor"] = 100.0
	fuel_copy["creative"] = false
	check(copy_store.write(1,fuel_copy),"write legacy zero-fuel slot copy")
	var loaded_fuel: Dictionary = copy_store.read(1)
	check(not loaded_fuel.is_empty() and int(loaded_fuel.version) == SlotStore.VERSION and bool(loaded_fuel.engine),"zero-fuel slot copy keeps v1 format and raw engine flag")
	b.engine = true
	var restored_fuel: Voyage = copy_store.restore(loaded_fuel,1,b)
	check(not b.engine and not restored_fuel.pilot,"restore turns off engine and pilot on zero-fuel legacy slot")
	check(bool(loaded_fuel.engine) and bool(copy_store.read(1).engine),"restore does not mutate source data or file on zero-fuel slot")

	var motor_copy: Dictionary = base.duplicate(true)
	motor_copy["engine"] = true
	motor_copy["fuel"] = 80.0
	motor_copy["motor"] = 0.0
	motor_copy["creative"] = false
	check(copy_store.write(2,motor_copy),"write legacy zero-motor slot copy")
	var loaded_motor: Dictionary = copy_store.read(2)
	b.engine = true
	var restored_motor: Voyage = copy_store.restore(loaded_motor,2,b)
	check(not b.engine and not restored_motor.pilot,"restore turns off engine and pilot on zero-motor legacy slot")
	check(bool(loaded_motor.engine) and bool(copy_store.read(2).engine),"restore does not mutate source data or file on zero-motor slot")

	var healthy_copy: Dictionary = base.duplicate(true)
	healthy_copy["engine"] = true
	healthy_copy["fuel"] = 80.0
	healthy_copy["motor"] = 80.0
	healthy_copy["creative"] = false
	b.engine = false
	var restored_ok: Voyage = copy_store.restore(healthy_copy,1,b)
	check(b.engine and not restored_ok.pilot,"restore keeps engine on when fuel and motor are positive")

	var off_copy: Dictionary = healthy_copy.duplicate(true)
	off_copy["engine"] = false
	b.engine = true
	var restored_off: Voyage = copy_store.restore(off_copy,1,b)
	check(not b.engine and not restored_off.pilot,"restore respects saved engine off state")

	var creative_copy: Dictionary = base.duplicate(true)
	creative_copy["engine"] = true
	creative_copy["fuel"] = 0.0
	creative_copy["motor"] = 0.0
	creative_copy["creative"] = true
	check(copy_store.write(3,creative_copy),"write creative zero-fuel slot copy")
	var loaded_creative: Dictionary = copy_store.read(3)
	b.engine = false
	var restored_creative: Voyage = copy_store.restore(loaded_creative,3,b)
	check(b.engine and not restored_creative.pilot,"restore keeps creative engine on at zero fuel and motor")
