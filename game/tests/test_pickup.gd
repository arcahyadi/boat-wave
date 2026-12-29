extends SceneTree
## Isolated headless integration tests for the 'Ambil otomatis' pickup setting.
## Only test-owned directories under .tools/qa are touched.
var failed := 0
var checked := 0
var app

func check(value: bool, label: String) -> void:
	checked += 1
	if not value:
		failed += 1
		printerr("FAIL ", label)

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func physics_frames(n := 6) -> void:
	for i in n:
		await physics_frame

func press(key: Key, down := true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)
	await frames(2)

func tap(key: Key) -> void:
	await press(key)
	await press(key, false)

func find_button(command: String) -> DeckButton:
	for btn: DeckButton in app.ui.buttons:
		if btn.key == command:
			return btn
	return null

func has_note_text(expected: String) -> bool:
	if not is_instance_valid(app.ui.list):
		return false
	for child: Node in app.ui.list.get_children():
		if child is Label and (child as Label).text == expected:
			return true
	return false

func choose(command: String) -> void:
	await frames(3)
	for btn: DeckButton in app.ui.buttons:
		if btn.key == command and not btn.disabled:
			btn.grab_focus()
			await frames(2)
			await tap(KEY_ENTER)
			await frames(2)
			return
	check(false, "button missing " + command + " from " + str(app.page))

func move_boat(xz: Vector2) -> void:
	var y: float = app.voyage.field.height(xz)
	var pose := Transform3D(Basis.IDENTITY, Vector3(xz.x, y, xz.y))
	app.boat.place(pose, Vector3.ZERO, Vector3.ZERO)
	app.boat.transform = pose
	app.boat.linear_velocity = Vector3.ZERO
	app.boat.angular_velocity = Vector3.ZERO

func _initialize() -> void:
	await process_frame
	var base_dir := ProjectSettings.globalize_path("res://../.tools/qa/pickup-" + str(Time.get_ticks_usec()))
	if test_prefs(base_dir) != true:
		check(false, "prefs suite did not finish")
	if await test_gameplay(base_dir) != true:
		check(false, "gameplay suite did not finish")
	if is_instance_valid(app):
		app.queue_free()
	await frames(3)
	print("Pickup: ", checked, " checks, ", failed, " failures")
	quit(1 if failed else 0)

func test_prefs(base_dir: String) -> bool:
	var store := SlotStore.new(base_dir.path_join("prefs"))
	check(store._mobile == OS.has_feature("mobile"), "mobile flag matches runtime")
	store._mobile = false
	var desktop_defaults: Dictionary = store.settings()
	check(desktop_defaults.auto_pickup == false, "desktop default OFF")
	store._mobile = true
	var mobile_defaults: Dictionary = store.settings()
	check(mobile_defaults.auto_pickup == true, "mobile default ON")

	var v1 := {
		"volume": 0.45,
		"quality": 2,
		"orientation": 1,
		"music": 3,
		"comfort": false,
		"vibration": false,
		"touch": true,
	}
	check(store.write_settings(v1), "write v1 prefs")
	store._mobile = false
	var from_v1_desktop: Dictionary = store.settings()
	check(
		is_equal_approx(float(from_v1_desktop.volume), 0.45)
		and int(from_v1_desktop.quality) == 2
		and int(from_v1_desktop.orientation) == 1
		and int(from_v1_desktop.music) == 3
		and from_v1_desktop.comfort == false
		and from_v1_desktop.vibration == false
		and from_v1_desktop.touch == true,
		"v1 prefs preserved on desktop"
	)
	check(from_v1_desktop.auto_pickup == false, "v1 desktop stays OFF even when touch is ON")

	store._mobile = true
	var from_v1_mobile: Dictionary = store.settings()
	check(from_v1_mobile.auto_pickup == true and from_v1_mobile.touch == true, "v1 mobile defaults auto_pickup ON")

	from_v1_mobile["auto_pickup"] = false
	check(store.write_settings(from_v1_mobile), "save mobile toggle OFF")
	check(store.settings().auto_pickup == false, "mobile toggle OFF persists")

	store._mobile = false
	from_v1_desktop["auto_pickup"] = true
	check(store.write_settings(from_v1_desktop), "save desktop toggle ON")
	check(store.settings().auto_pickup == true, "desktop toggle ON persists")

	var invalid := v1.duplicate()
	invalid["auto_pickup"] = "bad"
	check(not store.write_settings(invalid), "reject invalid auto_pickup write")
	store._mobile = false
	var intact: Dictionary = store.settings()
	check(
		intact.auto_pickup == true
		and is_equal_approx(float(intact.volume), 0.45)
		and int(intact.quality) == 2
		and int(intact.orientation) == 1
		and int(intact.music) == 3
		and intact.comfort == false
		and intact.vibration == false
		and intact.touch == true,
		"valid prefs remain intact after rejected write"
	)

	var legacy_store := SlotStore.new(base_dir.path_join("prefs-legacy"))
	var legacy_dir_ok := DirAccess.make_dir_recursive_absolute(legacy_store.folder) == OK
	check(legacy_dir_ok, "create malformed prefs fixture dir")
	if not legacy_dir_ok:
		return false
	var legacy_path := legacy_store.folder.path_join("preferences.json")
	var raw_invalid := JSON.stringify(invalid)
	var file := FileAccess.open(legacy_path, FileAccess.WRITE)
	check(file != null, "open malformed preferences.json")
	if file == null:
		return false
	var wrote_invalid: bool = file.store_string(raw_invalid)
	file.flush()
	var write_err := file.get_error()
	file.close()
	var write_ok := wrote_invalid and write_err == OK and FileAccess.get_file_as_string(legacy_path) == raw_invalid
	check(write_ok, "write malformed preferences.json")
	if not write_ok:
		return false
	legacy_store._mobile = false
	check(legacy_store.settings().auto_pickup == false, "invalid auto_pickup desktop fallback OFF")
	legacy_store._mobile = true
	check(legacy_store.settings().auto_pickup == true, "invalid auto_pickup mobile fallback ON")
	return true

func test_gameplay(base_dir: String) -> bool:
	app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(base_dir.path_join("game"))
	root.add_child(app)
	await frames(4)
	check(app.page == "title", "boot title")
	check(app.prefs.auto_pickup == OS.has_feature("mobile"), "initial app pref matches platform")

	# Settings UI shows 'Ambil otomatis' with UX explanation and toggles for all platforms.
	await choose("settings")
	check(app.page == "settings", "open settings from title")
	var toggle_btn := find_button("pref:auto_pickup")
	check(toggle_btn != null and not toggle_btn.disabled, "auto_pickup toggle present")
	if toggle_btn != null:
		var expected_title: String = L10n.t("menu.settings.auto_pickup")
		var expected_badge: String = L10n.t("menu.on") if app.prefs.auto_pickup else L10n.t("menu.off")
		check(toggle_btn.title == expected_title and expected_title != "menu.settings.auto_pickup", "setting label matches")
		check(not toggle_btn.subtitle.is_empty(), "setting has short UX explanation")
		check(toggle_btn.badge == expected_badge and expected_badge != "menu.on" and expected_badge != "menu.off", "badge matches pref")
	var toggled_state: bool = not bool(app.prefs.auto_pickup)
	await choose("pref:auto_pickup")
	check(app.prefs.auto_pickup == toggled_state, "title toggle updates pref")
	check(app.saves.settings().auto_pickup == toggled_state, "title toggle persists")
	if app.prefs.auto_pickup:
		await choose("pref:auto_pickup")
	check(not app.prefs.auto_pickup, "auto_pickup OFF for manual test")
	await tap(KEY_ESCAPE)
	await frames(2)
	check(app.page == "title", "back to title")

	# Survival Slot 1: OFF does not auto-pickup within 5m; manual E works unchanged.
	await choose("new")
	await choose("mode:survival")
	await choose("start:1")
	await physics_frames(8)
	var v1: Voyage = app.voyage
	check(app.playing and app.page == "" and not v1.d.creative and v1.slot == 1, "survival slot 1 entered")
	app.boat.engine = false
	move_boat(Vector2(0.0, -30.5))
	await physics_frames(10)
	check(app.world.active.has("start") and not v1.d.used.has("start"), "OFF does not auto-pickup crate at 2.5m")
	check(app.world.nearest.get("id") == "start", "manual prompt still active when OFF")
	var cash_before: int = v1.d.cash
	var parts_before: int = v1.d.parts
	await tap(KEY_E)
	await physics_frames(4)
	check(v1.d.used.has("start") and not app.world.active.has("start"), "manual E collects crate unchanged")
	check(v1.d.crates == 1 and v1.d.parts == parts_before + 1 and v1.d.cash == cash_before + 2700, "manual crate reward intact")

	# Turn ON from Pause -> Settings in Survival.
	await tap(KEY_ESCAPE)
	await frames(2)
	check(paused and app.page == "pause", "pause opened")
	await choose("settings")
	await choose("pref:auto_pickup")
	check(app.prefs.auto_pickup == true, "in-game settings enables auto_pickup")
	await tap(KEY_ESCAPE)
	await frames(2)
	await choose("resume")
	await physics_frames(4)

	# Stable world part "start-part" at (-6, -155): >5m stays uncollected, <=5m auto-picks once and saves.
	move_boat(Vector2(-6.0, -148.5))
	await physics_frames(10)
	check(app.world.active.has("start-part") and not v1.d.used.has("start-part"), "no auto-pickup at 6.5m")
	check(app.world.nearest.get("id") == "start-part", "manual range still works outside 5m")

	parts_before = v1.d.parts
	cash_before = v1.d.cash
	move_boat(Vector2(-6.0, -152.0))
	await physics_frames(10)
	check(v1.d.used.has("start-part") and not app.world.active.has("start-part"), "auto-pickup grants loose part at 3m")
	check(v1.d.parts == parts_before + 1 and v1.d.cash == cash_before, "auto-pickup part grants +1 part and spends no cash")
	var slot1_saved: Dictionary = app.saves.read(1)
	check(slot1_saved.used.has("start-part") and int(slot1_saved.parts) == v1.d.parts, "auto-pickup saved to slot 1")
	await physics_frames(10)
	check(not v1.salvage({"id": "start-part", "kind": "part"}), "claimed world ID cannot be granted twice")
	check(v1.d.parts == parts_before + 1, "staying near position does not duplicate grant")
	var slot1_parts: int = v1.d.parts

	# Leave Slot 1, disable auto_pickup, start Creative Slot 2 to verify pause/photo guards & Creative mode.
	await tap(KEY_ESCAPE)
	await frames(2)
	await choose("leave")
	check(app.page == "title", "left slot 1 to title")
	await choose("settings")
	await choose("pref:auto_pickup")
	check(not app.prefs.auto_pickup, "disabled auto_pickup before creative pause/photo check")
	await tap(KEY_ESCAPE)
	await frames(2)

	await choose("new")
	await choose("mode:creative")
	await choose("start:2")
	await physics_frames(8)
	var v2: Voyage = app.voyage
	check(app.playing and v2.d.creative and v2.slot == 2, "creative slot 2 entered")
	app.boat.engine = false
	move_boat(Vector2(0.0, -30.5))
	await physics_frames(8)
	check(app.world.active.has("start") and float(app.world.active["start"].dist) <= 5.0, "creative boat within 5m of crate")
	check(not v2.d.used.has("start"), "crate uncollected while OFF")

	# Enable while paused in Settings: neither Settings, Pause, nor Photo mode may auto-pickup.
	await tap(KEY_ESCAPE)
	await frames(2)
	await choose("settings")
	await choose("pref:auto_pickup")
	check(app.prefs.auto_pickup == true and paused and app.page == "settings", "enabled while paused in settings")
	await physics_frames(8)
	check(app.world.active.has("start") and not v2.d.used.has("start"), "settings screen blocks auto-pickup")
	await tap(KEY_ESCAPE)
	await frames(2)
	check(paused and app.page == "pause", "returned to pause")
	await physics_frames(8)
	check(app.world.active.has("start") and not v2.d.used.has("start"), "pause blocks auto-pickup")

	app.pressed("photo")
	await physics_frames(8)
	check(app.hud.photo and app.page == "" and paused, "photo mode active")
	check(app.world.active.has("start") and not v2.d.used.has("start"), "photo mode blocks auto-pickup")

	app.pressed("photo")
	await physics_frames(10)
	check(not app.hud.photo and not paused, "photo mode closed")
	check(v2.d.used.has("start") and not app.world.active.has("start") and v2.d.crates == 1, "creative auto-picks crate once active")
	var slot2_saved: Dictionary = app.saves.read(2)
	check(slot2_saved.used.has("start") and slot2_saved.creative == true, "creative auto-pickup persisted to slot 2")

	# Non-eligible objects (fuel drum, wreck, whale, trader, island) must NEVER auto-pickup or trigger.
	move_boat(Vector2(0.0, -60.0))
	await physics_frames(6)
	var origin := Vector2(app.boat.position.x, app.boat.position.z)
	v2.d.fuel = 40.0
	app.world.sandbox("drum", origin + Vector2(0.0, -2.0))
	app.world.sandbox("wreck", origin + Vector2(2.0, 0.0))
	app.world.sandbox("whale", origin + Vector2(-2.0, 0.0))
	var c2_cash: int = v2.d.cash
	var c2_parts: int = v2.d.parts
	var c2_crates: int = v2.d.crates
	await physics_frames(10)
	check(app.world.active.has("sandboxdrum") and not v2.d.used.has("sandboxdrum") and is_equal_approx(float(v2.d.fuel), 40.0), "fuel drum excluded from auto-pickup")
	check(app.world.active.has("sandboxwreck") and not v2.d.used.has("sandboxwreck"), "wreck excluded from auto-pickup")
	check(app.world.active.has("sandboxwhale") and not app.hud.photo, "whale excluded from auto-pickup")
	check(v2.d.cash == c2_cash and v2.d.parts == c2_parts and v2.d.crates == c2_crates, "no unintended grant or buying")

	# Eligible crate within 5m still auto-picks when a closer fuel drum is nearest.
	app.world.sandbox("crate", origin + Vector2(0.0, -3.5))
	await physics_frames(10)
	check(v2.d.used.has("sandboxcrate") and not app.world.active.has("sandboxcrate") and v2.d.crates == c2_crates + 1, "crate auto-picks despite closer drum")
	check(app.world.active.has("sandboxdrum") and not v2.d.used.has("sandboxdrum"), "closer drum stays uncollected")

	# Manual pickup still collects drum.
	app.world.remove("sandboxwreck")
	app.world.remove("sandboxwhale")
	await physics_frames(4)
	check(app.world.nearest.get("id") == "sandboxdrum", "drum stays manual target")
	await tap(KEY_E)
	await physics_frames(4)
	check(v2.d.used.has("sandboxdrum") and float(v2.d.fuel) > 40.0, "manual E still collects fuel drum")

	# Trader and island do not auto-open or auto-grant; manual E still opens them.
	origin = Vector2(app.boat.position.x, app.boat.position.z)
	c2_cash = v2.d.cash
	app.world.sandbox("merchant", origin + Vector2(0.0, -4.5))
	await physics_frames(8)
	check(app.page == "" and v2.d.cash == c2_cash and app.world.active.has("sandboxmerchant"), "trader excluded from auto-pickup")
	await tap(KEY_E)
	await frames(3)
	check(app.page == "trade", "manual E still opens trade")
	await tap(KEY_ESCAPE)
	await physics_frames(3)
	app.world.remove("sandboxmerchant")

	move_boat(Vector2(0.0, -60.0))
	await physics_frames(4)
	origin = Vector2(app.boat.position.x, app.boat.position.z)
	app.world.sandbox("island", origin + Vector2(0.0, -22.0))
	await physics_frames(8)
	check(app.page == "" and not v2.d.used.has("sandboxisland"), "island excluded from auto-pickup")
	await tap(KEY_E)
	await frames(3)
	check(app.page == "island", "manual E still opens island")
	await tap(KEY_ESCAPE)
	await physics_frames(3)
	app.world.remove("sandboxisland")

	# Slot isolation and reload: Slot 1 retains its Survival progress and claimed IDs stay gone.
	await tap(KEY_ESCAPE)
	await frames(2)
	await choose("leave")
	check(app.page == "title", "left slot 2 to title")
	check(not app.saves.read(1).creative and app.saves.read(1).used.has("start-part"), "slot 1 preserved independently")
	check(app.saves.read(2).creative and not app.saves.read(2).used.has("start-part"), "slot 2 preserved independently")

	await choose("continue")
	await choose("load:1")
	await physics_frames(10)
	var reloaded: Voyage = app.voyage
	check(app.playing and reloaded.slot == 1 and not reloaded.d.creative, "reloaded slot 1 survival")
	check(reloaded.d.used.has("start") and reloaded.d.used.has("start-part"), "slot 1 retains claimed IDs")
	check(not app.world.active.has("start") and not app.world.active.has("start-part"), "claimed crate and part do not respawn")
	check(reloaded.d.parts == slot1_parts and reloaded.d.crates == 1, "reloaded slot 1 counts intact")
	await _test_full_drum_and_nearby_target()
	await _test_engine_pilot_pressed()
	await _test_hold_water_menu()
	await _test_nav_engine_stall_and_recovery()
	return true

func _test_full_drum_and_nearby_target() -> void:
	var v: Voyage = app.voyage
	app.prefs.auto_pickup = false
	app.boat.engine = false
	v.pilot = false
	app.controls.release()
	app.world.remove("sandboxdrum")
	app.world.remove("sandboxcrate")
	move_boat(Vector2(0.0, -60.0))
	await physics_frames(6)
	var origin := Vector2(app.boat.position.x, app.boat.position.z)
	var tank_full_msg: String = L10n.t("sim.notice.tank_full")
	check(tank_full_msg != "sim.notice.tank_full", "pickup: tank_full l10n key resolves")

	app.world.sandbox("drum", origin + Vector2(0.0, -2.0))
	v.d.fuel = float(v.max_fuel())
	await physics_frames(4)
	var xp_before: int = int(v.d.xp)
	var log_before: int = v.d.log.size()
	app.hud.toast = ""
	app.hud.toast_time = 0.0
	await tap(KEY_E)
	await physics_frames(3)
	check(app.world.active.has("sandboxdrum") and not v.d.used.has("sandboxdrum"), "full tank keeps drum in world")
	check(int(v.d.xp) == xp_before and v.d.log.size() == log_before and app.hud.toast == tank_full_msg, "full tank manual collect grants no reward and shows tank_full")

	v.d.fuel = 99.9
	app.hud.toast = ""
	app.hud.toast_time = 0.0
	await physics_frames(2)
	await tap(KEY_E)
	await physics_frames(3)
	check(app.world.active.has("sandboxdrum") and not v.d.used.has("sandboxdrum") and is_equal_approx(float(v.d.fuel), 99.9), "99.9 fuel keeps drum in world")
	check(int(v.d.xp) == xp_before and v.d.log.size() == log_before and app.hud.toast == tank_full_msg, "99.9 fuel manual collect grants no reward and shows tank_full")

	check(v.upgrade("tank", false) and v.max_fuel() == 145, "pickup: tank upgrade raises max_fuel")
	v.d.fuel = float(v.max_fuel())
	xp_before = int(v.d.xp)
	log_before = v.d.log.size()
	app.hud.toast = ""
	app.hud.toast_time = 0.0
	await physics_frames(3)
	await tap(KEY_E)
	await physics_frames(3)
	check(app.world.active.has("sandboxdrum") and not v.d.used.has("sandboxdrum"), "upgraded full tank keeps drum available")
	check(int(v.d.xp) == xp_before and v.d.log.size() == log_before and app.hud.toast == tank_full_msg, "upgraded full tank grants no reward and shows tank_full")

	move_boat(origin)
	app.world.sandbox("crate", origin + Vector2(0.0, -5.0))
	await physics_frames(6)
	check(
		app.world.active.has("sandboxdrum")
		and app.world.active.has("sandboxcrate")
		and float(app.world.active["sandboxdrum"].dist) < float(app.world.active["sandboxcrate"].dist),
		"full drum is closer than nearby crate"
	)
	var crates_before: int = int(v.d.crates)
	await tap(KEY_E)
	await physics_frames(4)
	check(v.d.used.has("sandboxcrate") and not app.world.active.has("sandboxcrate") and int(v.d.crates) == crates_before + 1, "nearby crate collected despite closer full drum")
	check(app.world.active.has("sandboxdrum") and not v.d.used.has("sandboxdrum"), "full drum remains available after taking nearby crate")

	move_boat(origin)
	v.d.fuel = 80.0
	xp_before = int(v.d.xp)
	await physics_frames(6)
	await tap(KEY_E)
	await physics_frames(4)
	check(v.d.used.has("sandboxdrum") and not app.world.active.has("sandboxdrum"), "drum collected once tank has room")
	check(is_equal_approx(float(v.d.fuel), 142.0) and int(v.d.xp) == xp_before + 15, "collected drum refills fuel and grants XP")

func _test_engine_pilot_pressed() -> void:
	var v: Voyage = app.voyage
	app.controls.release()
	v.d.creative = false
	v.d.gear["pilot"] = 1
	v.d.hull = 100.0
	v.d.water = 0.0
	v.d.food = 100.0
	v.d.drink = 100.0
	v.d.energy = 100.0
	v.d.temp = 36.8

	v.d.fuel = 0.0
	v.d.motor = 100.0
	app.boat.engine = true
	v.pilot = true
	await physics_frames(4)
	check(not app.boat.engine and not v.pilot, "fuel zero shuts down active pilot with engine")
	app.pressed("engine")
	check(not app.boat.engine and not v.pilot, "pressed engine blocked while fuel zero")
	app.pressed("pilot")
	check(not v.pilot and not app.boat.engine, "pressed pilot blocked while fuel zero")
	v.d.fuel = 50.0
	app.pressed("engine")
	check(app.boat.engine and not v.pilot, "pressed engine works after fuel restored")
	app.pressed("pilot")
	check(v.pilot and app.boat.engine, "pressed pilot works after fuel restored")

	v.d.fuel = 50.0
	v.d.motor = 0.0
	app.boat.engine = true
	v.pilot = true
	await physics_frames(4)
	check(not app.boat.engine and not v.pilot, "motor zero shuts down active pilot with engine")
	app.pressed("engine")
	check(not app.boat.engine and not v.pilot, "pressed engine blocked while motor zero")
	app.pressed("pilot")
	check(not v.pilot and not app.boat.engine, "pressed pilot blocked while motor zero")
	v.d.motor = 60.0
	app.pressed("engine")
	check(app.boat.engine and not v.pilot, "pressed engine works after motor restored")
	app.boat.engine = false
	app.pressed("pilot")
	check(v.pilot and app.boat.engine, "pressed pilot restarts engine and pilot after motor restored")

	v.d.creative = true
	v.d.fuel = 0.0
	v.d.motor = 0.0
	app.boat.engine = true
	v.pilot = true
	await physics_frames(4)
	check(app.boat.engine and v.pilot, "creative keeps engine and pilot active at zero fuel and motor")
	app.pressed("engine")
	check(not app.boat.engine and not v.pilot, "creative pressed engine toggles off")
	app.pressed("engine")
	check(app.boat.engine, "creative pressed engine turns on with zero fuel and motor")
	app.boat.engine = false
	v.pilot = false
	app.pressed("pilot")
	check(v.pilot and app.boat.engine, "creative pressed pilot turns on with zero fuel and motor")

func _test_hold_water_menu() -> void:
	var v: Voyage = app.voyage
	if app.page != "":
		app.ui.show_page("", false)
		await frames(2)
	v.d.creative = false
	v.d.hull = 100.0
	v.d.motor = 100.0
	v.d.energy = 80.0
	v.d.water = 0.2
	app.ui.show_page("hold")
	await frames(2)
	var state_1: String = L10n.t("menu.hold.boat_state") % [100, 100, 1]
	var state_0: String = L10n.t("menu.hold.boat_state") % [100, 100, 0]
	var bail_btn: DeckButton = find_button("item:bail")
	check(has_note_text(state_1) and bail_btn != null and not bail_btn.disabled, "hold menu shows 1% and enables bail at 0.2 water")
	app.pressed("item:bail")
	await frames(2)
	bail_btn = find_button("item:bail")
	check(float(v.d.water) == 0.0 and is_equal_approx(float(v.d.energy), 72.0), "bail from 0.2 dries hull and spends 8 energy")
	check(has_note_text(state_0) and bail_btn != null and bail_btn.disabled, "hold menu shows 0% and disables bail when dry")

	v.d.water = 25.6
	app.ui.refresh()
	await frames(2)
	check(has_note_text(L10n.t("menu.hold.boat_state") % [100, 100, 26]), "hold menu water uses HUD roundi parity")

	v.d.creative = true
	v.d.energy = 80.0
	v.d.water = 0.2
	app.ui.refresh()
	await frames(2)
	bail_btn = find_button("item:bail")
	check(has_note_text(state_1) and bail_btn != null and not bail_btn.disabled, "creative hold menu shows 1% and enables bail at 0.2 water")
	app.pressed("item:bail")
	await frames(2)
	bail_btn = find_button("item:bail")
	check(float(v.d.water) == 0.0 and is_equal_approx(float(v.d.energy), 80.0), "creative bail from 0.2 dries hull without energy cost")
	check(has_note_text(state_0) and bail_btn != null and bail_btn.disabled, "creative hold menu shows 0% and disables bail when dry")
	app.ui.show_page("", false)
	await frames(2)

func _test_nav_engine_stall_and_recovery() -> void:
	var v: Voyage = app.voyage
	app.controls.release()
	v.d.creative = false
	v.d.gear["pilot"] = 1
	v.d.hull = 100.0
	v.d.water = 0.0
	v.d.food = 100.0
	v.d.drink = 100.0
	v.d.energy = 100.0
	v.d.temp = 36.8
	v.guard = 0.0
	v.sinking = false

	v.d.fuel = 0.0
	v.d.motor = 100.0
	app.boat.engine = true
	v.pilot = true
	app.pressed("nav")
	await frames(2)
	var engine_btn: DeckButton = find_button("engine")
	var pilot_btn: DeckButton = find_button("pilot")
	check(app.page == "nav" and not app.boat.engine and not v.pilot, "entering nav with zero fuel syncs engine and pilot off")
	check(engine_btn != null and engine_btn.disabled and engine_btn.focus_mode == Control.FOCUS_NONE and engine_btn.badge == L10n.t("menu.off"), "nav disables engine button at zero fuel")
	check(pilot_btn != null and pilot_btn.disabled and pilot_btn.focus_mode == Control.FOCUS_NONE and pilot_btn.badge == L10n.t("menu.off"), "nav disables pilot button at zero fuel")

	app.boat.engine = true
	app.ui.refresh()
	await frames(2)
	engine_btn = find_button("engine")
	check(app.boat.engine and engine_btn != null and engine_btn.disabled, "nav render uses pure can_run_engine without mutating state")
	app.pressed("engine")
	app.pressed("pilot")
	await frames(2)
	engine_btn = find_button("engine")
	check(not app.boat.engine and not v.pilot and engine_btn != null and engine_btn.disabled and engine_btn.badge == L10n.t("menu.off"), "nav commands stay blocked and keep engine off at zero fuel")

	v.d.fuel = 50.0
	app.ui.refresh()
	await frames(2)
	engine_btn = find_button("engine")
	pilot_btn = find_button("pilot")
	check(engine_btn != null and not engine_btn.disabled and pilot_btn != null and not pilot_btn.disabled, "nav buttons re-enable after fuel restored")
	await choose("engine")
	engine_btn = find_button("engine")
	check(app.boat.engine and not v.pilot and engine_btn != null and engine_btn.badge == L10n.t("menu.on"), "nav engine button restarts engine after fuel restored")
	await choose("pilot")
	check(app.page == "" and v.pilot and app.boat.engine, "nav pilot button engages autopilot after fuel restored")

	v.d.fuel = 50.0
	v.d.motor = 0.0
	app.boat.engine = true
	v.pilot = true
	app.pressed("nav")
	await frames(2)
	engine_btn = find_button("engine")
	pilot_btn = find_button("pilot")
	check(app.page == "nav" and not app.boat.engine and not v.pilot, "entering nav with zero motor syncs engine and pilot off")
	check(engine_btn != null and engine_btn.disabled and pilot_btn != null and pilot_btn.disabled, "nav disables engine and pilot buttons at zero motor")
	v.d.motor = 60.0
	app.ui.refresh()
	await frames(2)
	engine_btn = find_button("engine")
	pilot_btn = find_button("pilot")
	check(engine_btn != null and not engine_btn.disabled and pilot_btn != null and not pilot_btn.disabled, "nav buttons re-enable after motor restored")

	v.d.creative = true
	v.d.fuel = 0.0
	v.d.motor = 0.0
	app.ui.refresh()
	await frames(2)
	engine_btn = find_button("engine")
	pilot_btn = find_button("pilot")
	check(engine_btn != null and not engine_btn.disabled and pilot_btn != null and not pilot_btn.disabled, "creative nav keeps engine and pilot enabled at zero fuel and motor")

	v.d.creative = false
	v.d.fuel = 50.0
	v.d.motor = 60.0
	app.boat.engine = false
	v.pilot = false
	app.ui.show_page("pause")
	await frames(2)
	app.pressed("engine")
	app.pressed("pilot")
	check(not app.boat.engine and not v.pilot, "pause menu blocks engine and pilot commands")
	app.ui.show_page("", false)
	await frames(2)

	v.d.hull = 100.0
	v.d.motor = 5.0
	v.guard = 0.0
	v.sinking = false
	app.boat.engine = true
	v.pilot = true
	var col_before: int = Voyage.hull_percent(float(v.d.hull))
	app.hud.toast = ""
	app._collision("log", 10.0)
	var col_loss: int = col_before - Voyage.hull_percent(float(v.d.hull))
	check(float(v.d.motor) == 0.0 and not app.boat.engine and not v.pilot, "collision immediately shuts down engine and pilot")
	check(col_loss > 0 and app.hud.toast == Catalog.safe_format(L10n.t("sim.notice.impact"), [col_loss]), "collision shows object impact toast")

	v.d.hull = 100.0
	v.d.motor = 2.0
	v.guard = 0.0
	v.sinking = false
	app.boat.engine = true
	v.pilot = true
	var land_before: int = Voyage.hull_percent(float(v.d.hull))
	app.hud.toast = ""
	app._land(1.0)
	var land_loss: int = land_before - Voyage.hull_percent(float(v.d.hull))
	check(float(v.d.motor) == 0.0 and not app.boat.engine and not v.pilot, "land slam immediately shuts down engine and pilot")
	check(land_loss > 0 and app.hud.toast == Catalog.safe_format(L10n.t("sim.notice.wave_impact"), [land_loss]), "land slam shows wave impact toast")
