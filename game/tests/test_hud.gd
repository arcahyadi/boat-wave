extends SceneTree
## Headless regression tests for WheelHUD layout, safe areas, overlaps and multi-region commands.

var failed := 0
var checked := 0
var app

func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)

func frames(n := 2) -> void:
	for _i in n:
		await process_frame

func _initialize() -> void:
	await process_frame
	app = load("res://main.tscn").instantiate()
	app.saves = SlotStore.new(ProjectSettings.globalize_path("res://../.tools/qa/hud-%s" % Time.get_ticks_usec()))
	root.add_child(app)
	await frames(3)
	if await _run_suite() != true:
		check(false, "hud test suite did not finish")
	app.queue_free()
	await frames(2)
	print("HUD layout: ", checked, " checks, ", failed, " failures")
	quit(1 if failed > 0 or checked < 80 else 0)

func _apply_view(wh: Vector2i, inset_l := 0., inset_t := 0., inset_r := 0., inset_b := 0.) -> void:
	root.size = wh
	await process_frame
	app._fit_view()
	await process_frame
	if inset_l > 0. or inset_t > 0. or inset_r > 0. or inset_b > 0.:
		var base: Rect2 = app.safe_rect()
		app.latest_safe = Rect2(
			base.position + Vector2(inset_l, inset_t),
			base.size - Vector2(inset_l + inset_r, inset_t + inset_b)
		)

func _collect_items(view: Dictionary) -> Array:
	var items: Array = []
	for btn: Dictionary in view.buttons:
		items.append({"name": "btn:" + str(btn.id), "rect": btn.rect})
	if not view.cbox.is_empty():
		items.append({"name": "cbox", "rect": view.cbox.rect})
	if not view.account.is_empty():
		items.append({"name": "account", "rect": view.account.rect})
	if not view.telemetry.is_empty():
		items.append({"name": "telemetry", "rect": view.telemetry.rect})
	if not view.radar.is_empty():
		items.append({"name": "radar", "rect": view.radar.rect})
	if not view.stick.is_empty():
		items.append({"name": "stick", "rect": view.stick.rect})
	if not view.radio.is_empty():
		items.append({"name": "radio", "rect": view.radio.rect})
	if not view.hints.is_empty():
		items.append({"name": "hints", "rect": view.hints.rect})
	if not view.fish.is_empty():
		items.append({"name": "fish", "rect": view.fish.rect})
	if not view.sighting.is_empty():
		items.append({"name": "sighting", "rect": view.sighting.bounds})
	var vitals: Dictionary = view.get("vitals", {})
	if not vitals.is_empty():
		items.append({"name": "vitals", "rect": vitals.rect})
	for bar: Dictionary in view.bars:
		items.append({"name": "bar:" + str(bar.kind), "rect": bar.rect})
	return items

func _find_item(items: Array, target_name: String) -> Dictionary:
	for entry: Dictionary in items:
		if str(entry.name) == target_name:
			return entry
	return {}

func _verify_view(tag: String, view: Dictionary) -> Array:
	var safe_box: Rect2 = view.safe
	var items := _collect_items(view)
	var enclosed_ok := true
	var overlap_ok := true
	var text_ok := true
	var outer := safe_box.grow(1.5)
	for i in items.size():
		var a: Dictionary = items[i]
		var ra: Rect2 = a.rect
		if not outer.encloses(ra):
			enclosed_ok = false
			printerr("FAIL ", tag, " outside safe ", a.name, " ", ra, " safe=", safe_box)
		for j in range(i + 1, items.size()):
			var b: Dictionary = items[j]
			var rb: Rect2 = b.rect
			if ra.grow(-.5).intersects(rb):
				overlap_ok = false
				printerr("FAIL ", tag, " overlap ", a.name, " ", ra, " vs ", b.name, " ", rb)
	for bar: Dictionary in view.bars:
		var br: Rect2 = bar.rect
		var tw := Ink.font(1).get_string_size(str(bar.text), HORIZONTAL_ALIGNMENT_LEFT, -1., int(bar.fs)).x
		if tw > br.size.x - 10.:
			text_ok = false
			printerr("FAIL ", tag, " bar text overflow ", bar.kind, " w=", tw, " rect=", br.size.x)
	if not view.cbox.is_empty():
		var cr: Rect2 = view.cbox.rect
		var cw := Ink.font(0).get_string_size(str(view.cbox.weather), HORIZONTAL_ALIGNMENT_LEFT, -1., int(view.cbox.weather_fs)).x
		if cw > cr.size.x - 10.:
			text_ok = false
			printerr("FAIL ", tag, " cbox weather overflow w=", cw, " rect=", cr.size.x)
	if not view.account.is_empty():
		var ar: Rect2 = view.account.rect
		var aw := Ink.font(1).get_string_size(str(view.account.total), HORIZONTAL_ALIGNMENT_LEFT, -1., int(view.account.total_fs)).x
		var lw := Ink.font(1).get_string_size(str(view.account.level), HORIZONTAL_ALIGNMENT_LEFT, -1., 15).x
		if aw + lw > ar.size.x - 36.:
			text_ok = false
			printerr("FAIL ", tag, " account text overflow total=", aw, " level=", lw, " rect=", ar.size.x)
	if not view.fish.is_empty():
		var fr: Rect2 = view.fish.rect
		var ftw := Ink.font(1).get_string_size(str(view.fish.title), HORIZONTAL_ALIGNMENT_LEFT, -1., int(view.fish.title_fs)).x
		var fdw := Ink.font(0).get_string_size(str(view.fish.detail), HORIZONTAL_ALIGNMENT_LEFT, -1., int(view.fish.detail_fs)).x
		if ftw > fr.size.x - 12. or fdw > fr.size.x - 12.:
			text_ok = false
			printerr("FAIL ", tag, " fish text overflow title=", ftw, " detail=", fdw, " rect=", fr.size.x)
	if not view.hints.is_empty():
		var hr: Rect2 = view.hints.rect
		var hw := Ink.font(0).get_string_size(str(view.hints.text), HORIZONTAL_ALIGNMENT_LEFT, -1., int(view.hints.fs)).x
		if hw > hr.size.x - 16.:
			text_ok = false
			printerr("FAIL ", tag, " hints overflow w=", hw, " rect=", hr.size.x)
	if not view.radio.is_empty():
		var rr: Rect2 = view.radio.rect
		var rw: float = Ink.font(1).get_string_size(str(view.radio.text), HORIZONTAL_ALIGNMENT_LEFT, -1., int(view.radio.fs)).x
		var rmax: float = float(view.radio.text_w)
		if rw > rmax + .5 or rmax > rr.size.x - 10. or str(view.radio.text).is_empty():
			text_ok = false
			printerr("FAIL ", tag, " radio text overflow w=", rw, " max=", rmax, " rect=", rr.size.x)
		if rr.size.x < 44. or rr.size.y < 44. or str(view.radio.get("label", "")).is_empty():
			text_ok = false
			printerr("FAIL ", tag, " radio accessibility rect=", rr, " label=", view.radio.get("label", ""))
	check(enclosed_ok, tag + " inside safe")
	check(overlap_ok, tag + " no overlaps")
	check(text_ok, tag + " text fits")
	return items

func _run_suite() -> bool:
	app.new_creative = false
	app.prefs.touch = true
	await _apply_view(Vector2i(540, 960))
	app.begin(1, false, 101)
	await frames(4)
	# 1. Exact regression from docs/media/android-survival.png (540x960 portrait starter toast).
	var starter_view: Dictionary = app.hud.compute_layout()
	check(starter_view.portrait and starter_view.mode == "play", "540x960 portrait play mode")
	var starter_items := _verify_view("starter-540x960", starter_view)
	var toast_item := _find_item(starter_items, "bar:toast")
	var hold_btn := _find_item(starter_items, "btn:hold")
	var cam_btn := _find_item(starter_items, "btn:camera")
	check(not toast_item.is_empty() and not hold_btn.is_empty() and not cam_btn.is_empty(), "starter toast and top action buttons present")
	if not toast_item.is_empty() and not hold_btn.is_empty() and not cam_btn.is_empty():
		var tr: Rect2 = toast_item.rect
		var hr: Rect2 = hold_btn.rect
		var cr: Rect2 = cam_btn.rect
		check(tr.position.y >= hr.end.y + 4. and tr.position.y >= cr.end.y + 4., "starter toast sits cleanly below hold and camera buttons")
		check(not tr.intersects(hr) and not tr.intersects(cr), "starter toast does not occlude hold or camera")

	# 2. Sweep portrait, tall, tablet, landscape, ultrawide, square & safe-area cutouts across notice states.
	var configs: Array = [
		{"name": "port-320x568", "wh": Vector2i(320, 568), "touch": true, "insets": [0., 0., 0., 0.]},
		{"name": "port-320w-safe", "wh": Vector2i(320, 568), "touch": true, "insets": [50., 28., 50., 20.]},
		{"name": "port-540x960", "wh": Vector2i(540, 960), "touch": true, "insets": [0., 0., 0., 0.]},
		{"name": "port-540x960-safe", "wh": Vector2i(540, 960), "touch": true, "insets": [0., 32., 0., 24.]},
		{"name": "port-540x960-tight", "wh": Vector2i(540, 960), "touch": true, "insets": [0., 70., 0., 56.]},
		{"name": "tall-1080x2340-safe", "wh": Vector2i(1080, 2340), "touch": true, "insets": [0., 46., 0., 28.]},
		{"name": "tablet-768x1024-safe", "wh": Vector2i(768, 1024), "touch": true, "insets": [0., 24., 0., 20.]},
		{"name": "land-1280x720", "wh": Vector2i(1280, 720), "touch": false, "insets": [0., 0., 0., 0.]},
		{"name": "land-920x430-safe", "wh": Vector2i(920, 430), "touch": true, "insets": [56., 10., 56., 24.]},
		{"name": "wide-2560x1080", "wh": Vector2i(2560, 1080), "touch": false, "insets": [0., 0., 0., 0.]},
		{"name": "square-600x600-touch", "wh": Vector2i(600, 600), "touch": true, "insets": [0., 0., 0., 0.]},
		{"name": "square-600x600-desk", "wh": Vector2i(600, 600), "touch": false, "insets": [0., 0., 0., 0.]},
		{"name": "narrow-land-620x700-safe", "wh": Vector2i(620, 700), "touch": true, "insets": [0., 44., 0., 36.]},
		{"name": "narrow-land-650x700-safe", "wh": Vector2i(650, 700), "touch": true, "insets": [0., 32., 0., 24.]},
		{"name": "narrow-land-630x630-cutout", "wh": Vector2i(630, 630), "touch": false, "insets": [85., 85., 85., 85.]},
		{"name": "narrow-land-800x675-cutout", "wh": Vector2i(800, 675), "touch": true, "insets": [42., 16., 42., 24.]},
		{"name": "narrow-short-680x420", "wh": Vector2i(800, 675), "touch": true, "insets": [60., 125., 60., 130.]},
	]
	var v: Voyage = app.voyage
	var b: Skiff = app.boat
	for cfg: Dictionary in configs:
		var cname: String = cfg.name
		var ins: Array = cfg.insets
		app.prefs.touch = bool(cfg.touch)
		await _apply_view(cfg.wh, float(ins[0]), float(ins[1]), float(ins[2]), float(ins[3]))
		# State A: rogue wave + survival warning + toast + radio forecast + radar + engine off + nearby loot.
		v.d.creative = false
		v.d.gear["radar"] = 1
		v.d.water = 42.
		v.d.food = 18.
		v.d.fuel = 50.
		v.d.motor = 100.
		v.sky.override_state = -1
		v.sky.state = 6
		v.sky.upcoming = 6
		v.sky.region = 6
		v.sky.event = ""
		v.field.trigger_rogue(Vector2(b.position.x, b.position.z), Vector2.DOWN)
		app.prefs.music = 5
		b.engine = false
		v.pilot = false
		v.fishing = ""
		app.world.nearest = {"id": "start", "kind": "crate"}
		app.hud.tell("Peti pertama menunggu di depan haluan")
		var view_a: Dictionary = app.hud.compute_layout()
		var items_a := _verify_view(cname + "/crisis", view_a)
		check(not _find_item(items_a, "bar:wave").is_empty(), cname + " wave warning visible")
		check(not _find_item(items_a, "bar:survival").is_empty(), cname + " survival warning visible")
		check(not _find_item(items_a, "bar:toast").is_empty(), cname + " toast visible")
		check(not _find_item(items_a, "bar:active").is_empty(), cname + " engine off visible")
		check(not _find_item(items_a, "bar:collect").is_empty(), cname + " nearby loot visible")
		check(not _find_item(items_a, "radar").is_empty(), cname + " radar visible")

		# State B: fishing bite/result + all top notices + radar.
		v.fishing = "bite"
		v.fish_total = 6.4
		v.fish_time = 3.2
		v.target = .5
		app.hud.tell("Level 2   ·   +1 part")
		_verify_view(cname + "/fish-bite", app.hud.compute_layout())
		v.fishing = "result"
		v.catch_id = 27
		v.reward = "251.00 kg   ·   $610   ·   Baru!   +1 part"
		v.d.water = 0.
		v.d.fuel = 0.
		_verify_view(cname + "/fish-result", app.hud.compute_layout())

		# State C: distant sighting + engine off + mystery radio + survival food warning + radar (no toast).
		v.fishing = ""
		v.d.fuel = 50.
		v.d.water = 0.
		v.d.food = 12.
		v.sky.event = "signal"
		app.prefs.music = 6
		app.hud.toast_time = 0.
		app.hud.toast = ""
		app.world.nearest = {}
		app.world.update(b, v.sky, .02)
		app.camera.orbit = 0.
		app.camera.pitch = 0.
		app.camera.follow(b, .02)
		var view_c: Dictionary = app.hud.compute_layout()
		_verify_view(cname + "/sighting", view_c)
		check(not view_c.sighting.is_empty(), cname + " sighting tag visible")

		# State D: photo mode + toast.
		app.hud.photo = true
		app.hud.tell("Foto paus tersimpan   ·   +$25")
		_verify_view(cname + "/photo", app.hud.compute_layout())
		app.hud.photo = false

	# 3. Verify regions dictionary format and multiple regions per command dispatch properly.
	app.prefs.touch = true
	await _apply_view(Vector2i(540, 960), 0., 32., 0., 24.)
	v.d.creative = false
	v.d.water = 48.
	v.d.gear["radar"] = 1
	v.fishing = ""
	app.world.nearest = {}
	app.hud.toast_time = 0.
	app.hud.compute_layout()
	var format_ok := true
	for cmd: String in app.hud.regions:
		var targets: Variant = app.hud.regions[cmd]
		if not (targets is Array) or (targets as Array).is_empty():
			format_ok = false
		else:
			for box: Variant in targets:
				if not (box is Rect2):
					format_ok = false
	check(format_ok, "regions keeps Dictionary[String -> Array[Rect2]] format")
	var hold_regions: Array = app.hud.regions.get("hold", [])
	check(hold_regions.size() == 2, "hold has two regions (icon + survival banner)")
	if hold_regions.size() == 2:
		var r0: Rect2 = hold_regions[0]
		var r1: Rect2 = hold_regions[1]
		check(not r0.intersects(r1), "hold regions do not overlap")
		app.hud.tap(1, r0.get_center(), true)
		check(app.page == "hold", "tapping hold icon opens hold")
		app.ui.show_page("", false)
		app.hud.compute_layout()
		var hold_banner: Rect2 = app.hud.regions["hold"][1]
		app.hud.tap(1, hold_banner.get_center(), true)
		check(app.page == "hold", "tapping survival warning opens hold")
		app.ui.show_page("", false)
	app.hud.compute_layout()
	var nav_regions: Array = app.hud.regions.get("nav", [])
	check(nav_regions.size() == 2, "nav has two regions (compass + telemetry)")
	if nav_regions.size() == 2:
		var nav_top: Rect2 = nav_regions[0]
		app.hud.tap(2, nav_top.get_center(), true)
		check(app.page == "", "compass waits for release")
		app.hud.tap(2, nav_top.get_center(), false)
		check(app.page == "nav", "tapping compass opens nav")
		app.ui.show_page("", false)
		app.hud.compute_layout()
		var nav_bottom: Rect2 = app.hud.regions["nav"][1]
		app.hud.tap(2, nav_bottom.get_center(), true)
		app.hud.tap(2, nav_bottom.get_center(), false)
		check(app.page == "nav", "tapping telemetry opens nav")
		app.ui.show_page("", false)
	v.fishing = "wait"
	v.fish_total = 4.0
	v.fish_time = 2.0
	app.hud.compute_layout()
	var cast_regions: Array = app.hud.regions.get("cast", [])
	check(cast_regions.size() == 2, "cast has two regions (button + fish panel)")
	if cast_regions.size() == 2:
		var cast_panel: Rect2 = cast_regions[1]
		app.hud.tap(3, cast_panel.get_center(), true)
		check(v.fishing == "wait", "touching the waiting panel keeps the line out")
		app.hud.tap(3, cast_panel.get_center(), false)
		check(v.fishing == "", "tapping fish panel dispatches cast")
		v.fishing = "wait"
		app.hud.compute_layout()
		var cast_btn: Rect2 = app.hud.regions["cast"][0]
		app.hud.tap(3, cast_btn.get_center(), true)
		app.hud.tap(3, cast_btn.get_center(), false)
		check(v.fishing == "", "tapping cast button dispatches cast")
	app.prefs.touch = false
	app.prefs.music = 5
	v.sky.override_state = -1
	v.sky.event = ""
	await _apply_view(Vector2i(1280, 720))
	app.hud.compute_layout()
	var radio_regions: Array = app.hud.regions.get("radio", [])
	check(radio_regions.size() == 2, "radio has two regions in desktop mode")
	if radio_regions.size() == 2:
		var radio_btn: Rect2 = radio_regions[0]
		app.hud.tap(4, radio_btn.get_center(), true)
		check(app.page == "radio", "tapping radio button opens radio")
		app.ui.show_page("", false)
		app.hud.compute_layout()
		var radio_bar: Rect2 = app.hud.regions["radio"][1]
		app.hud.tap(4, radio_bar.get_center(), true)
		check(app.page == "radio", "tapping radio banner opens radio")
		app.ui.show_page("", false)

	# 4. Menu toast, capturing mode, and touch steering/pinch gestures remain intact.
	app.ui.show_page("pause", false)
	app.hud.tell("Perjalanan tersimpan")
	var menu_view: Dictionary = app.hud.compute_layout()
	check(menu_view.mode == "menu" and app.hud.regions.is_empty(), "menu toast keeps HUD regions empty")
	_verify_view("menu-toast", menu_view)
	app.ui.show_page("", false)
	app.capturing = true
	app.hud.compute_layout()
	check(app.hud.regions.is_empty(), "capturing clears regions")
	app.capturing = false
	v.d.water = 0.
	v.d.food = 100.
	v.d.fuel = 100.
	v.d.motor = 100.
	v.field.rogue_time = -1.
	v.fishing = ""
	b.engine = true
	app.prefs.music = 0
	app.hud.toast_time = 0.
	app.hud.toast = ""
	app.world.nearest = {}
	app.prefs.touch = true
	await _apply_view(Vector2i(540, 960))
	app.hud.compute_layout()
	var sc: Vector2 = app.hud.stick_center
	app.hud.tap(10, sc + Vector2(0., -42.), true)
	check(app.hud.stick_id == 10 and app.controls.virtual.y < -.7, "touch stick still steers")
	app.hud.tap(10, sc, false)
	check(app.hud.stick_id == -42 and app.controls.virtual.is_zero_approx(), "touch stick release works")
	var cam_before: float = app.camera.desired
	var mid_sea := Vector2(app.hud.safe.get_center().x, app.hud.safe.position.y + app.hud.safe.size.y * .52)
	app.hud.tap(11, mid_sea + Vector2(-40., 0.), true)
	app.hud.tap(12, mid_sea + Vector2(40., 0.), true)
	app.hud.drag(12, mid_sea + Vector2(140., 0.), Vector2(100., 0.))
	check(app.camera.desired > cam_before + .3, "two-finger pinch zoom preserved")
	app.hud.release()

	# 5. Narrow-landscape (620..724) biome/compass clearance & narrow/short-screen overlap regressions.
	v.d.creative = false
	v.d.gear["radar"] = 1
	v.d.water = 42.
	v.d.food = 18.
	v.d.fuel = 50.
	v.d.motor = 100.
	v.d.metres = 123456.
	v.sky.override_state = -1
	v.sky.state = 6
	v.sky.upcoming = 6
	v.sky.region = 6
	v.sky.event = ""
	v.field.trigger_rogue(Vector2(b.position.x, b.position.z), Vector2.DOWN)
	app.prefs.music = 5
	b.engine = false
	v.pilot = false
	v.fishing = ""
	app.world.nearest = {"id": "start", "kind": "crate"}
	app.hud.tell("Peti pertama menunggu di depan haluan")
	var narrow_cases: Array = [
		{"name": "bound-620x630", "wh": Vector2i(800, 675), "touch": true, "insets": [90., 20., 90., 25.]},
		{"name": "real-620x700", "wh": Vector2i(620, 700), "touch": true, "insets": [0., 44., 0., 36.]},
		{"name": "cutout-630x630", "wh": Vector2i(630, 630), "touch": true, "insets": [85., 85., 85., 85.]},
		{"name": "real-650x700", "wh": Vector2i(650, 700), "touch": false, "insets": [0., 32., 0., 24.]},
		{"name": "bound-724x635", "wh": Vector2i(800, 675), "touch": true, "insets": [38., 16., 38., 24.]},
	]
	for ncfg: Dictionary in narrow_cases:
		var nname: String = ncfg.name
		var nins: Array = ncfg.insets
		app.prefs.touch = bool(ncfg.touch)
		await _apply_view(ncfg.wh, float(nins[0]), float(nins[1]), float(nins[2]), float(nins[3]))
		var nview: Dictionary = app.hud.compute_layout()
		var nsafe: Rect2 = nview.safe
		check(not nview.portrait and nsafe.size.x >= 620. and nsafe.size.x <= 724.5, nname + " reaches narrow landscape band")
		var nitems := _verify_view(nname, nview)
		var b_item := _find_item(nitems, "bar:biome")
		var c_item := _find_item(nitems, "cbox")
		check(not b_item.is_empty() and not c_item.is_empty(), nname + " shows biome and compass")
		if not b_item.is_empty() and not c_item.is_empty():
			var br: Rect2 = b_item.rect
			var cr: Rect2 = c_item.rect
			check(br.end.x <= cr.position.x - 8. and not br.intersects(cr), nname + " biome strip clears compass")
	app.prefs.touch = true
	await _apply_view(Vector2i(800, 675), 90., 20., 90., 25.)
	for reg in OceanChart.BIOMES.size():
		v.sky.region = reg
		var rview: Dictionary = app.hud.compute_layout()
		var ritems := _verify_view("biome-620-r%d" % reg, rview)
		var rb := _find_item(ritems, "bar:biome")
		var rc := _find_item(ritems, "cbox")
		if not rb.is_empty() and not rc.is_empty():
			var rbr: Rect2 = rb.rect
			var rcr: Rect2 = rc.rect
			check(rbr.end.x <= rcr.position.x - 8. and not rbr.intersects(rcr), "biome-620-r%d clears compass" % reg)
	v.sky.region = 6
	await _apply_view(Vector2i(800, 675), 91., 20., 91., 25.)
	var below_view: Dictionary = app.hud.compute_layout()
	check(below_view.portrait, "618px safe width falls back to portrait")
	_verify_view("bound-618x630", below_view)

	# Short narrow landscape (630x380): radar shrinks above stick; stacked notices clear stick/engine; fish & crisis stay clear.
	for use_touch: bool in [true, false]:
		var stag := "short-land-630x380-" + ("touch" if use_touch else "desk")
		app.prefs.touch = use_touch
		await _apply_view(Vector2i(800, 675), 85., 145., 85., 150.)
		v.d.water = 42.
		v.field.trigger_rogue(Vector2(b.position.x, b.position.z), Vector2.DOWN)
		b.engine = true
		v.pilot = false
		v.fishing = ""
		app.world.nearest = {}
		app.hud.tell("Peti pertama menunggu di depan haluan")
		var sail_view: Dictionary = app.hud.compute_layout()
		var sail_items := _verify_view(stag + "/all-notices", sail_view)
		check(not _find_item(sail_items, "radar").is_empty(), stag + " radar visible without overlapping controls")
		check(not _find_item(sail_items, "bar:radio").is_empty(), stag + " bottom notice fits clear of touch controls")
		b.engine = false
		app.world.nearest = {"id": "start", "kind": "crate"}
		_verify_view(stag + "/crisis", app.hud.compute_layout())
		v.fishing = "bite"
		_verify_view(stag + "/fish-bite", app.hud.compute_layout())
		v.fishing = "result"
		v.catch_id = 27
		v.reward = "251.00 kg   ·   $610   ·   Baru!   +1 part"
		_verify_view(stag + "/fish-result", app.hud.compute_layout())

	# Short portrait with touch + radar: fish panel and collect/active bars clear radar and top buttons.
	var sp_saved_d: Dictionary = v.d.duplicate(true)
	var sp_saved_rogue: float = v.field.rogue_time
	var sp_saved_engine: bool = b.engine
	var sp_saved_nearest: Dictionary = app.world.nearest.duplicate()
	var sp_saved_toast: String = app.hud.toast
	var sp_saved_toast_t: float = app.hud.toast_time
	app.prefs.touch = true
	await _apply_view(Vector2i(540, 960), 0., 120., 0., 117.)
	v.d.creative = false
	v.d.food = 39.
	v.d.drink = 81.
	v.d.energy = 82.
	v.d.temp = 36.8
	v.d.fuel = 50.
	v.d.water = 42.
	v.d.motor = 100.
	v.d.gear["radar"] = 1
	b.engine = false
	v.pilot = false
	app.hud.toast_time = 0.
	app.hud.toast = ""
	app.world.nearest = {"id": "start", "kind": "crate"}
	v.field.trigger_rogue(Vector2(b.position.x, b.position.z), Vector2.DOWN)
	v.fishing = "bite"
	var sp_fish: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-510/fish-bite", sp_fish)
	check(not sp_fish.radar.is_empty() and not sp_fish.fish.is_empty(), "short portrait keeps both radar and fish visible")
	check(not _find_bar(sp_fish, "wave").is_empty(), "short-port-510/fish-bite keeps wave warning")
	v.field.rogue_time = -1.
	var sp_fish_surv: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-510/fish-bite-survival", sp_fish_surv)
	check(not _find_bar(sp_fish_surv, "survival").is_empty(), "short-port-510/fish-bite keeps survival warning")
	v.fishing = "wait"
	v.fish_total = 4.0
	v.fish_time = 2.0
	app.hud.compute_layout()
	var sp_cast: Array = app.hud.regions.get("cast", [])
	check(sp_cast.size() == 2, "short portrait registers cast button and fish panel")
	if sp_cast.size() == 2:
		var sp_panel: Rect2 = sp_cast[1]
		app.hud.tap(19, sp_panel.get_center(), true)
		app.hud.tap(19, sp_panel.get_center(), false)
		check(v.fishing == "", "short portrait fish panel touch dispatches cast")
	v.fishing = "result"
	_verify_view("short-port-510/fish-result", app.hud.compute_layout())
	v.fishing = ""
	b.engine = false
	app.world.nearest = {"id": "start", "kind": "crate"}
	v.field.trigger_rogue(Vector2(b.position.x, b.position.z), Vector2.DOWN)
	var sp_crisis: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-510/crisis", sp_crisis)
	check(not _find_bar(sp_crisis, "wave").is_empty(), "short-port-510/crisis keeps wave warning")
	check(not _find_bar(sp_crisis, "collect").is_empty(), "short-port-510/crisis keeps collect bar")
	v.field.rogue_time = -1.
	var sp_crisis_surv: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-510/crisis-survival", sp_crisis_surv)
	check(not _find_bar(sp_crisis_surv, "survival").is_empty(), "short-port-510/crisis keeps survival warning")
	check(not _find_bar(sp_crisis_surv, "collect").is_empty(), "short-port-510/crisis-survival keeps collect bar")
	await _apply_view(Vector2i(540, 960), 0., 155., 0., 152.)
	v.fishing = "bite"
	_verify_view("short-port-440/fish-bite", app.hud.compute_layout())
	v.fishing = ""
	_verify_view("short-port-440/crisis", app.hud.compute_layout())
	await _apply_view(Vector2i(540, 960), 0., 175., 0., 172.)
	v.d.food = 39.
	v.d.water = 42.
	v.d.gear["radar"] = 1
	b.engine = false
	v.pilot = false
	v.field.rogue_time = -1.
	app.world.nearest = {"id": "start", "kind": "crate"}
	v.fishing = "bite"
	var sp400_fish: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-400/fish-bite", sp400_fish)
	check(not sp400_fish.fish.is_empty(), "short-port-400 keeps fish panel visible")
	if not sp400_fish.fish.is_empty():
		var sp400_frect: Rect2 = sp400_fish.fish.rect
		check(sp400_frect.size.y >= 44., "short-port-400 keeps fish panel height >= 44")
	v.fishing = ""
	var sp400_crisis: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-400/crisis", sp400_crisis)
	check(not _find_bar(sp400_crisis, "collect").is_empty(), "short-port-400 keeps collect bar visible")
	v.d = sp_saved_d
	v.field.rogue_time = sp_saved_rogue
	b.engine = sp_saved_engine
	v.fishing = ""
	app.world.nearest = sp_saved_nearest
	app.hud.toast = sp_saved_toast
	app.hud.toast_time = sp_saved_toast_t

	# Touch hit testing preserved on narrow reachable landscape (620x700 -> ~629x630).
	app.prefs.touch = true
	await _apply_view(Vector2i(620, 700), 0., 44., 0., 36.)
	v.d.water = 48.
	v.fishing = ""
	b.engine = true
	app.world.nearest = {}
	app.hud.toast_time = 0.
	app.hud.toast = ""
	app.hud.compute_layout()
	var nl_nav: Array = app.hud.regions.get("nav", [])
	var nl_journal: Array = app.hud.regions.get("journal", [])
	var nl_hold: Array = app.hud.regions.get("hold", [])
	var nl_engine: Array = app.hud.regions.get("engine", [])
	check(nl_nav.size() == 2 and nl_journal.size() == 1 and nl_hold.size() == 2 and nl_engine.size() == 1, "narrow landscape touch regions registered")
	if nl_nav.size() == 2:
		var nl_cbox: Rect2 = nl_nav[0]
		app.hud.tap(20, nl_cbox.get_center(), true)
		app.hud.tap(20, nl_cbox.get_center(), false)
		check(app.page == "nav", "narrow landscape compass tap opens nav")
		app.ui.show_page("", false)
	app.hud.compute_layout()
	if nl_journal.size() == 1:
		var nl_acc: Rect2 = app.hud.regions["journal"][0]
		app.hud.tap(21, nl_acc.get_center(), true)
		app.hud.tap(21, nl_acc.get_center(), false)
		check(app.page == "journal", "narrow landscape account tap opens journal")
		app.ui.show_page("", false)
	app.hud.compute_layout()
	if nl_hold.size() == 2:
		var nl_surv: Rect2 = app.hud.regions["hold"][1]
		app.hud.tap(22, nl_surv.get_center(), true)
		check(app.page == "hold", "narrow landscape survival tap opens hold")
		app.ui.show_page("", false)
	app.hud.compute_layout()
	if nl_engine.size() == 1:
		var nl_eng: Rect2 = app.hud.regions["engine"][0]
		app.hud.tap(23, nl_eng.get_center(), true)
		check(not b.engine, "narrow landscape engine tap toggles engine")
	app.hud.compute_layout()
	var nl_sc: Vector2 = app.hud.stick_center
	app.hud.tap(24, nl_sc + Vector2(0., -40.), true)
	check(app.hud.stick_id == 24 and app.controls.virtual.y < -.6, "narrow landscape touch stick steers")
	app.hud.tap(24, nl_sc, false)
	check(app.hud.stick_id == -42 and app.controls.virtual.is_zero_approx(), "narrow landscape touch stick releases")
	v.d.metres = 0.
	app.hud.release()

	# 6. Touch radio control: actions, notices, modes, narrow 320px phones, all 8 locales, accessibility & hull_percent.
	var saved_locale: String = L10n.current
	v.d.water = 0.
	v.d.food = 100.
	v.d.drink = 100.
	v.d.energy = 100.
	v.d.fuel = 100.
	v.d.motor = 100.
	v.field.rogue_time = -1.
	v.fishing = ""
	b.engine = true
	v.pilot = false
	app.world.nearest = {}
	app.hud.toast_time = 0.
	app.hud.toast = ""
	v.sky.override_state = -1
	v.sky.state = 6
	v.sky.upcoming = 6
	v.sky.event = ""

	# Touch radio off & forecast/mystery action dispatch across portrait, narrow 320px and landscape.
	var radio_views: Array = [
		{"name": "touch-radio-port-420", "wh": Vector2i(540, 960), "insets": [0., 28., 0., 20.]},
		{"name": "touch-radio-port-320", "wh": Vector2i(320, 568), "insets": [50., 28., 50., 20.]},
		{"name": "touch-radio-port-320x480", "wh": Vector2i(320, 568), "insets": [50., 130., 50., 135.]},
		{"name": "touch-radio-land-620", "wh": Vector2i(800, 675), "insets": [90., 20., 90., 25.]},
		{"name": "touch-radio-land-wide", "wh": Vector2i(920, 430), "insets": [56., 10., 56., 24.]},
	]
	app.prefs.touch = true
	for rcfg: Dictionary in radio_views:
		var rname: String = rcfg.name
		var rwh: Vector2i = rcfg.wh
		var rins: Array = rcfg.insets
		await _apply_view(rwh, float(rins[0]), float(rins[1]), float(rins[2]), float(rins[3]))
		app.prefs.music = 0
		v.sky.event = ""
		var off_view: Dictionary = app.hud.compute_layout()
		_verify_view(rname + "/off", off_view)
		check(not off_view.radio.is_empty(), rname + " shows touch radio when off")
		if not off_view.radio.is_empty():
			var off_rect: Rect2 = off_view.radio.rect
			var stick_rbox: Rect2 = off_view.stick.rect
			check(not bool(off_view.radio.active) and str(off_view.radio.station) == Catalog.RADIO[0], rname + " displays localized radio off")
			check(off_rect.position.x >= stick_rbox.end.x + 7. and off_rect.size.x >= 44. and off_rect.size.y >= 44., rname + " radio sits next to stick with accessible target")
			var r_regs: Array = app.hud.regions.get("radio", [])
			check(r_regs.size() == 1, rname + " registers single radio hit region when off")
			if r_regs.size() == 1:
				var r0: Rect2 = r_regs[0]
				check(r0 == off_rect, rname + " radio hit region matches layout rect")
			app.hud.tap(31, off_rect.get_center(), true)
			check(app.page == "radio", rname + " tapping radio control opens radio page")
			app.ui.show_page("", false)
			app.hud.compute_layout()
			var r_sc: Vector2 = app.hud.stick_center
			app.hud.tap(32, r_sc + Vector2(0., -36.), true)
			check(app.hud.stick_id == 32 and app.page == "", rname + " stick steering stays clear of radio hit area")
			app.hud.tap(32, r_sc, false)
		app.prefs.music = 5
		v.sky.event = ""
		var fc_view: Dictionary = app.hud.compute_layout()
		_verify_view(rname + "/forecast", fc_view)
		var fc_regs: Array = app.hud.regions.get("radio", [])
		check(not fc_view.radio.is_empty() and bool(fc_view.radio.active) and fc_regs.size() == 2, rname + " preserves forecast notice alongside touch radio")
		if fc_regs.size() == 2:
			var fc_ctl: Rect2 = fc_regs[0]
			var fc_bar: Rect2 = fc_regs[1]
			check(not fc_ctl.intersects(fc_bar), rname + " touch radio and forecast bar do not overlap")
			app.hud.tap(33, fc_ctl.get_center(), true)
			check(app.page == "radio", rname + " touch radio opens radio during forecast")
			app.ui.show_page("", false)
			app.hud.compute_layout()
			app.hud.tap(33, fc_bar.get_center(), true)
			check(app.page == "radio", rname + " forecast banner still opens radio")
			app.ui.show_page("", false)
		app.prefs.music = 6
		v.sky.event = "signal"
		var mys_view: Dictionary = app.hud.compute_layout()
		_verify_view(rname + "/mystery", mys_view)
		var mys_regs: Array = app.hud.regions.get("radio", [])
		check(not mys_view.radio.is_empty() and mys_regs.size() == 2, rname + " preserves mystery notice alongside touch radio")

	# Clean, photo, menu and desktop modes respect touch radio visibility.
	await _apply_view(Vector2i(540, 960))
	app.prefs.touch = true
	app.prefs.music = 2
	v.sky.event = ""
	app.hud.clean_mode = true
	var clean_v: Dictionary = app.hud.compute_layout()
	check(clean_v.mode == "clean" and clean_v.radio.is_empty() and not app.hud.regions.has("radio"), "clean mode hides touch radio")
	app.hud.clean_mode = false
	app.hud.photo = true
	var photo_v: Dictionary = app.hud.compute_layout()
	check(photo_v.mode == "photo" and photo_v.radio.is_empty() and not app.hud.regions.has("radio"), "photo mode hides touch radio")
	app.hud.photo = false
	app.ui.show_page("pause", false)
	var pause_v: Dictionary = app.hud.compute_layout()
	check(pause_v.mode == "menu" and pause_v.radio.is_empty() and not app.hud.regions.has("radio"), "menu mode hides touch radio")
	app.ui.show_page("", false)
	app.prefs.touch = false
	await _apply_view(Vector2i(1280, 720))
	var desk_v: Dictionary = app.hud.compute_layout()
	var desk_items := _verify_view("desk-radio-preserved", desk_v)
	check(desk_v.radio.is_empty() and not _find_item(desk_items, "btn:radio").is_empty(), "desktop keeps standard radio button and hides touch radio strip")

	# All 8 locales x all 7 stations fit cleanly on 320px portrait, 420px portrait, 620px landscape and wide landscape.
	app.prefs.touch = true
	var locale_views: Array = [
		{"name": "p320", "wh": Vector2i(320, 568), "insets": [50., 28., 50., 20.]},
		{"name": "p420", "wh": Vector2i(540, 960), "insets": [0., 28., 0., 20.]},
		{"name": "l620", "wh": Vector2i(800, 675), "insets": [90., 20., 90., 25.]},
		{"name": "l920", "wh": Vector2i(920, 430), "insets": [56., 10., 56., 24.]},
	]
	for code: String in L10n.CODES:
		L10n.apply(code)
		var stations: Array[String] = Catalog.RADIO
		var loc_ok := true
		for lv: Dictionary in locale_views:
			var lwh: Vector2i = lv.wh
			var lins: Array = lv.insets
			await _apply_view(lwh, float(lins[0]), float(lins[1]), float(lins[2]), float(lins[3]))
			for st: int in stations.size():
				app.prefs.music = st
				v.sky.event = "signal" if st == 6 else ""
				var lview: Dictionary = app.hud.compute_layout()
				if lview.radio.is_empty():
					loc_ok = false
					printerr("FAIL locale ", code, " ", lv.name, " st=", st, " missing radio")
					continue
				var lrr: Rect2 = lview.radio.rect
				var ltext: String = str(lview.radio.text)
				var llabel: String = str(lview.radio.get("label", ""))
				var ltw: float = Ink.font(1).get_string_size(ltext, HORIZONTAL_ALIGNMENT_LEFT, -1., int(lview.radio.fs)).x
				var lmax: float = float(lview.radio.text_w)
				var lsafe: Rect2 = lview.safe
				var litems := _collect_items(lview)
				if not lsafe.grow(1.5).encloses(lrr) or lrr.size.x < 44. or lrr.size.y < 44.:
					loc_ok = false
					printerr("FAIL locale ", code, " ", lv.name, " st=", st, " bad radio rect=", lrr, " safe=", lsafe)
				if ltext.is_empty() or ltw > lmax + .5 or lmax > lrr.size.x - 10. or str(lview.radio.station) != stations[st]:
					loc_ok = false
					printerr("FAIL locale ", code, " ", lv.name, " st=", st, " text=", ltext, " w=", ltw, " max=", lmax)
				if not llabel.contains(L10n.t("hud.btn.radio")) or not llabel.contains(stations[st]):
					loc_ok = false
					printerr("FAIL locale ", code, " ", lv.name, " st=", st, " a11y label=", llabel)
				for idx_a: int in litems.size():
					var item_a: Dictionary = litems[idx_a]
					var ra_l: Rect2 = item_a.rect
					for idx_b: int in range(idx_a + 1, litems.size()):
						var item_b: Dictionary = litems[idx_b]
						var rb_l: Rect2 = item_b.rect
						if ra_l.grow(-.5).intersects(rb_l):
							loc_ok = false
							printerr("FAIL locale ", code, " ", lv.name, " st=", st, " overlap ", item_a.name, " vs ", item_b.name)
		check(loc_ok, "locale " + code + " all 7 stations fit cleanly across 320px portrait & landscape")
	L10n.apply(saved_locale)
	v.sky.event = ""

	# Hull display percentage uses Voyage.hull_percent while strip keeps raw continuous ratio.
	var hull_samples: Array[float] = [100.0, 99.6, 99.4, 50.5, 22.0, 0.4, 0.0]
	var hull_ok := true
	for h_val: float in hull_samples:
		v.d.hull = h_val
		var hview: Dictionary = app.hud.compute_layout()
		var htel: Dictionary = hview.telemetry
		var got_pct: int = int(htel.get("hull_pct", -1))
		var exp_pct: int = Voyage.hull_percent(h_val)
		var got_ratio: float = float(htel.get("hull", -1.))
		var exp_ratio: float = clampf(h_val * .01, 0., 1.)
		if got_pct != exp_pct or not is_equal_approx(got_ratio, exp_ratio):
			hull_ok = false
			printerr("FAIL hull_percent raw=", h_val, " got_pct=", got_pct, " exp_pct=", exp_pct, " ratio=", got_ratio)
	check(hull_ok, "telemetry hull_pct matches Voyage.hull_percent while hull keeps continuous ratio")
	v.d.hull = 100.
	_test_survival_warnings()
	await _test_survival_bar_layout()
	await _test_survival_banner_tap()
	await _test_bail_button()
	await _test_vitals_and_header()
	await _test_touch_intent()
	app.hud.release()
	return true

func _touch(id: int, point: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	event.canceled = canceled
	app._input(event)

func _drag(id: int, point: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = id
	event.position = point
	event.relative = delta
	app._input(event)

func _test_touch_intent() -> void:
	app.prefs.touch = true
	var hud: WheelHUD = app.hud
	var v: Voyage = app.voyage
	for size: Vector2i in [Vector2i(540, 960), Vector2i(960, 540)]:
		await _apply_view(size)
		v.fishing = "wait"
		v.fish_time = 4.
		v.fish_total = 4.
		var view := hud.compute_layout()
		for box: Rect2 in [view.cbox.rect, view.telemetry.rect, view.account.rect, view.fish.rect]:
			var p := box.get_center()
			app.camera.orbit = 0.
			_touch(1, p, true)
			_drag(1, p + Vector2(4, 0), Vector2(4, 0))
			check(app.page == "" and app.camera.orbit == 0., "panel ignores finger jitter")
			_drag(1, p + Vector2(18, 0), Vector2(14, 0))
			check(app.camera.orbit < 0., "panel drag rotates camera")
			_drag(1, p, Vector2(-18, 0))
			_touch(1, p, false)
			check(app.page == "" and v.fishing == "wait", "returning drag never taps panel")
		var speed: Vector2 = view.telemetry.rect.get_center()
		_touch(1, speed, true)
		_touch(1, speed, false, true)
		check(app.page == "", "canceled tap does not open instruments")
		app.camera.desired = .3
		_touch(1, speed, true)
		_touch(2, speed + Vector2(30, 0), true)
		_drag(2, speed + Vector2(85, 0), Vector2(55, 0))
		_touch(2, speed + Vector2(85, 0), false)
		_touch(1, speed, false)
		check(app.page == "" and app.camera.desired > .5, "pinch on telemetry cancels tap")
		_touch(1, speed, true)
		app._resize()
		_touch(1, speed, false)
		check(app.page == "" and hud.view_touches.is_empty(), "resize cancels a pending tap")
		hud.compute_layout()
		_touch(1, speed, true)
		_touch(1, speed + Vector2(3, 2), false)
		check(app.page == "nav", "small release drift still counts as a tap")
		app.ui.show_page("", false)

	var panel: Vector2 = hud.compute_layout().fish.rect.get_center()
	_touch(1, panel, true)
	v.fish_step(v.fish_time)
	_touch(1, panel, false)
	check(v.fishing == "bite", "releasing an earlier touch never strikes a new bite")
	v.target = 1.
	_touch(1, panel, true)
	check(v.fishing == "", "a mistimed strike resolves immediately on press")
	_touch(1, panel, false)

	var sc := hud.stick_center
	app.boat.engine = true
	v.fishing = ""
	v.pilot = true
	_touch(3, sc + Vector2(4, 0), true)
	app._physics_process(1. / 60.)
	check(v.pilot and app.controls.move() == Vector2.ZERO, "small stick drift keeps pilot")
	_drag(3, sc + Vector2(6, -8), Vector2(2, -8))
	v.pilot = false
	v.fishing = "wait"
	v.fish_time = 4.
	app._physics_process(1. / 60.)
	check(v.fishing == "wait" and app.boat.command == Vector2.ZERO, "radial deadzone keeps fishing")
	_drag(3, sc + Vector2(0, -32.5), Vector2(-6, -24.5))
	app._physics_process(1. / 60.)
	check(v.fishing == "" and is_equal_approx(app.boat.command.y, .5), "half stick cancels fishing")
	v.pilot = true
	_drag(3, sc + Vector2(60, -80), Vector2(60, -47.5))
	app._physics_process(1. / 60.)
	check(not v.pilot and app.boat.command.is_equal_approx(Vector2(.6, .8)), "full diagonal takes over pilot")
	_touch(3, sc, false, true)
	check(app.controls.virtual == Vector2.ZERO and hud.stick_id == -42, "cancel releases steering")

	app.prefs.touch = false
	await _apply_view(Vector2i(1280, 720))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = hud.compute_layout().telemetry.rect.get_center()
	click.pressed = true
	app._input(click)
	check(app.page == "", "left mouse press waits for release")
	click.pressed = false
	app._input(click)
	check(app.page == "nav", "left mouse click opens instruments")
	app.ui.show_page("", false)

func _warn_voyage(overrides: Dictionary = {}, region := 0) -> Voyage:
	var voyage := Voyage.new(1, false)
	voyage.sky.region = region
	for k: String in overrides:
		voyage.d[k] = overrides[k]
	return voyage

func _test_survival_warnings() -> void:
	var hud: WheelHUD = app.hud
	var keys: Array[String] = [
		"hud.warn.fuel", "hud.warn.engine", "hud.warn.cold", "hud.warn.freezing",
		"hud.warn.hunger", "hud.warn.thirst", "hud.warn.tired", "hud.warn.water"
	]
	for key: String in keys:
		check(L10n.t(key) != key, "warning l10n key resolves: " + key)

	var w_fuel: String = L10n.t("hud.warn.fuel")
	var w_engine: String = L10n.t("hud.warn.engine")
	var w_cold: String = L10n.t("hud.warn.cold")
	var w_freezing: String = L10n.t("hud.warn.freezing")
	var w_hunger: String = L10n.t("hud.warn.hunger")
	var w_thirst: String = L10n.t("hud.warn.thirst")
	var w_tired: String = L10n.t("hud.warn.tired")

	check(hud._survival_warning(_warn_voyage()) == "", "healthy state has no survival warning")
	check(
		hud._survival_warning(_warn_voyage({
			"creative": true, "fuel": 0.0, "motor": 0.0, "water": 60.0,
			"food": 0.0, "drink": 0.0, "energy": 0.0, "temp": 33.0
		}, 2)) == "",
		"creative suppresses all survival warnings"
	)

	check(hud._survival_warning(_warn_voyage({"temp": 35.0}, 2)) == "", "temp 35.0 is safe")
	check(hud._survival_warning(_warn_voyage({"temp": 36.8}, 2)) == "", "temp 36.8 is safe")
	check(hud._survival_warning(_warn_voyage({"temp": 34.9}, 2)) == w_cold, "temp 34.9 shows early cold warning")
	check(hud._survival_warning(_warn_voyage({"temp": 34.0}, 2)) == w_cold, "temp 34.0 shows early cold warning")
	check(hud._survival_warning(_warn_voyage({"temp": 33.9}, 2)) == w_freezing, "temp 33.9 shows freezing damage warning")
	check(hud._survival_warning(_warn_voyage({"temp": 33.0}, 2)) == w_freezing, "temp 33.0 shows freezing damage warning")

	var heated: Voyage = _warn_voyage({"temp": 34.5}, 2)
	check(heated.is_cold_exposed(), "polar sea without heater is cold exposed")
	check(heated.upgrade("heater", false), "installing heater upgrade succeeds")
	check(not heated.is_cold_exposed(), "heater removes cold exposure in polar sea")
	check(hud._survival_warning(heated) == "", "temp 34.5 hides early cold warning after installing heater")
	heated.d["temp"] = 33.5
	check(hud._survival_warning(heated) == w_freezing, "temp < 34 keeps freezing damage warning while warming with heater")

	var left_polar: Voyage = _warn_voyage({"temp": 34.5}, 2)
	check(hud._survival_warning(left_polar) == w_cold, "temp 34.5 warns in polar sea before leaving")
	left_polar.sky.region = 0
	check(not left_polar.is_cold_exposed(), "leaving polar sea removes cold exposure")
	check(hud._survival_warning(left_polar) == "", "temp 34.5 hides early cold warning after leaving polar sea")
	left_polar.d["temp"] = 33.5
	check(hud._survival_warning(left_polar) == w_freezing, "temp < 34 keeps freezing damage warning while warming outside polar sea")
	left_polar.d["temp"] = 34.5
	left_polar.d["food"] = 18.0
	check(hud._survival_warning(left_polar) == w_hunger, "non-exposed 34.5 does not mask hunger warning")

	check(hud._survival_warning(_warn_voyage({"fuel": 0.0})) == w_fuel, "fuel 0 shows fuel warning")
	check(hud._survival_warning(_warn_voyage({"motor": 0.0})) == w_engine, "motor 0 shows engine damage warning")
	check(hud._survival_warning(_warn_voyage({"water": 25.0})) == "", "water 25.0 is below warning threshold")
	check(hud._survival_warning(_warn_voyage({"water": 42.0})) == Catalog.safe_format(L10n.t("hud.warn.water"), [42]), "standalone water warning formats percentage")
	var fuel_and_water: String = hud._survival_warning(_warn_voyage({"fuel": 0.0, "water": 42.0}))
	check(fuel_and_water.contains(w_fuel), "fuel 0 stays visible when water > 25")
	var motor_and_water: String = hud._survival_warning(_warn_voyage({"motor": 0.0, "water": 42.0}))
	check(motor_and_water.contains(w_engine), "motor 0 stays visible when water > 25")

	check(hud._survival_warning(_warn_voyage({"food": 24.0, "drink": 24.0})) == "", "food and drink at 24.0 are safe")
	check(hud._survival_warning(_warn_voyage({"food": 23.5})) == w_hunger, "food < 24 shows hunger warning")
	check(hud._survival_warning(_warn_voyage({"drink": 23.5})) == w_thirst, "drink < 24 shows thirst warning")
	check(hud._survival_warning(_warn_voyage({"food": 10.0, "drink": 18.0})) == w_hunger, "lower food wins over higher drink when both < 24")
	check(hud._survival_warning(_warn_voyage({"food": 18.0, "drink": 10.0})) == w_thirst, "lower drink wins over higher food when both < 24")
	check(hud._survival_warning(_warn_voyage({"energy": 15.0})) == "", "energy 15.0 is safe")
	check(hud._survival_warning(_warn_voyage({"energy": 14.5})) == w_tired, "energy < 15 shows tired warning")

func _find_bar(view: Dictionary, kind: String) -> Dictionary:
	for bar: Dictionary in view.bars:
		if str(bar.get("kind", "")) == kind:
			return bar
	return {}

func _test_survival_bar_layout() -> void:
	var v: Voyage = app.voyage
	var b: Skiff = app.boat
	var saved_locale: String = L10n.current
	var saved_touch: bool = bool(app.prefs.touch)
	var saved_radar: int = int(v.d.gear.get("radar", 0))
	L10n.apply("id")
	v.d.creative = false
	v.d.gear["radar"] = 1
	v.d.food = 100.
	v.d.drink = 100.
	v.d.energy = 100.
	v.d.temp = 36.8
	v.d.hull = 100.
	v.d.water = 42.
	v.field.rogue_time = -1.
	v.fishing = ""
	b.engine = false
	v.pilot = false
	app.world.nearest = {}
	app.prefs.music = 0
	app.hud.toast_time = 0.
	app.hud.toast = ""
	app.ui.show_page("", false)
	var water_warn: String = Catalog.safe_format(L10n.t("hud.warn.water"), [42])
	var cases: Array = [
		{"name": "fuel", "fuel": 0.0, "motor": 100.0, "expected": L10n.t("hud.warn.fuel")},
		{"name": "motor", "fuel": 100.0, "motor": 0.0, "expected": L10n.t("hud.warn.engine")},
	]
	for item: Dictionary in cases:
		var cname: String = str(item.name)
		var expected: String = str(item.expected)
		v.d.fuel = float(item.fuel)
		v.d.motor = float(item.motor)

		app.prefs.touch = false
		await _apply_view(Vector2i(1280, 720))
		var wide_view: Dictionary = app.hud.compute_layout()
		_verify_view("survival-wide-" + cname, wide_view)
		var wide_bar: Dictionary = _find_bar(wide_view, "survival")
		var wide_text: String = str(wide_bar.get("text", ""))
		var wide_hold: Array = app.hud.regions.get("hold", [])
		check(not wide_bar.is_empty() and str(wide_bar.get("cmd", "")) == "hold" and wide_bar.get("rect") in wide_hold, "wide survival bar keeps hold command for " + cname)
		check(wide_text.contains(expected) and wide_text.contains(water_warn), "wide survival bar keeps full " + cname + " and water warning")

		app.prefs.touch = true
		await _apply_view(Vector2i(320, 568), 50., 28., 50., 20.)
		var narrow_view: Dictionary = app.hud.compute_layout()
		_verify_view("survival-narrow-" + cname, narrow_view)
		var narrow_bar: Dictionary = _find_bar(narrow_view, "survival")
		var narrow_text: String = str(narrow_bar.get("text", ""))
		var narrow_hold: Array = app.hud.regions.get("hold", [])
		check(not narrow_bar.is_empty() and str(narrow_bar.get("cmd", "")) == "hold" and narrow_bar.get("rect") in narrow_hold, "narrow survival bar keeps hold command for " + cname)
		check(narrow_text == expected, "narrow survival bar prioritizes full " + cname + " warning over water")

	v.d.fuel = 100.
	v.d.motor = 100.
	v.d.water = 0.
	v.d.gear["radar"] = saved_radar
	b.engine = true
	app.prefs.touch = saved_touch
	L10n.apply(saved_locale)

func _test_survival_banner_tap() -> void:
	var v: Voyage = app.voyage
	var b: Skiff = app.boat
	var saved_touch: bool = bool(app.prefs.touch)
	var saved_region: int = int(v.sky.region)
	var had_heater: bool = v.d.gear.has("heater")
	var saved_heater: int = int(v.d.gear.get("heater", 0))
	app.prefs.touch = true
	await _apply_view(Vector2i(540, 960))
	v.d.creative = false
	v.d.food = 100.
	v.d.drink = 100.
	v.d.energy = 100.
	v.d.hull = 100.
	v.field.rogue_time = -1.
	v.fishing = ""
	b.engine = true
	v.pilot = false
	app.world.nearest = {}
	app.prefs.music = 0
	app.hud.toast_time = 0.
	app.hud.toast = ""
	app.ui.show_page("", false)

	var cases: Array = [
		{"name": "cold-early", "region": 2, "heater": 0, "temp": 34.5, "water": 0.0, "fuel": 100.0, "motor": 100.0, "cmd": "gear"},
		{"name": "freezing-exposed", "region": 2, "heater": 0, "temp": 33.5, "water": 0.0, "fuel": 100.0, "motor": 100.0, "cmd": "gear"},
		{"name": "freezing-heated", "region": 2, "heater": 1, "temp": 33.5, "water": 0.0, "fuel": 100.0, "motor": 100.0, "cmd": "hold"},
		{"name": "freezing-left-polar", "region": 0, "heater": 0, "temp": 33.5, "water": 0.0, "fuel": 100.0, "motor": 100.0, "cmd": "hold"},
		{"name": "water-over-cold", "region": 2, "heater": 0, "temp": 33.5, "water": 42.0, "fuel": 100.0, "motor": 100.0, "cmd": "hold"},
		{"name": "fuel-over-cold", "region": 2, "heater": 0, "temp": 33.5, "water": 0.0, "fuel": 0.0, "motor": 100.0, "cmd": "hold"},
		{"name": "motor-over-cold", "region": 2, "heater": 0, "temp": 33.5, "water": 0.0, "fuel": 100.0, "motor": 0.0, "cmd": "hold"},
	]
	for idx: int in cases.size():
		var c: Dictionary = cases[idx]
		var cname: String = str(c.name)
		var expected_cmd: String = str(c.cmd)
		v.sky.region = int(c.region)
		v.d.gear["heater"] = int(c.heater)
		v.d.temp = float(c.temp)
		v.d.water = float(c.water)
		v.d.fuel = float(c.fuel)
		v.d.motor = float(c.motor)
		var view: Dictionary = app.hud.compute_layout()
		var bar: Dictionary = _find_bar(view, "survival")
		var regs: Array = app.hud.regions.get(expected_cmd, [])
		check(not bar.is_empty() and str(bar.get("cmd", "")) == expected_cmd and bar.get("rect") in regs, cname + " survival bar uses " + expected_cmd)
		if not bar.is_empty():
			var bar_rect: Rect2 = bar.rect
			app.hud.tap(40 + idx, bar_rect.get_center(), true)
			check(app.page == expected_cmd, cname + " tapping survival bar opens " + expected_cmd)
			app.ui.show_page("", false)

	v.sky.region = saved_region
	if had_heater:
		v.d.gear["heater"] = saved_heater
	else:
		v.d.gear.erase("heater")
	v.d.temp = 36.8
	v.d.water = 0.
	v.d.fuel = 100.
	v.d.motor = 100.
	app.prefs.touch = saved_touch
	app.ui.show_page("", false)

func _find_deck_button(command: String) -> DeckButton:
	for btn: DeckButton in app.ui.buttons:
		if btn.key == command:
			return btn
	return null

func _test_bail_button() -> void:
	var v: Voyage = app.voyage
	v.d.creative = false
	v.d.water = 0.0
	v.d.energy = 80.0
	app.ui.show_page("hold", false)
	await frames(2)
	var bail_btn: DeckButton = _find_deck_button("item:bail")
	check(bail_btn != null and bail_btn.disabled, "hold bail button disabled when dry")
	v.d.water = 20.0
	app.ui.refresh()
	await frames(2)
	bail_btn = _find_deck_button("item:bail")
	check(bail_btn != null and not bail_btn.disabled, "hold bail button enabled when wet")
	app.pressed("item:bail")
	await frames(2)
	bail_btn = _find_deck_button("item:bail")
	check(float(v.d.water) == 0.0 and is_equal_approx(float(v.d.energy), 72.0), "pressing hold bail drains water and spends 8 energy")
	check(bail_btn != null and bail_btn.disabled, "hold bail button disables after bailing dry")
	v.d.creative = true
	v.d.water = 40.0
	v.d.energy = 80.0
	app.ui.refresh()
	await frames(2)
	bail_btn = _find_deck_button("item:bail")
	check(bail_btn != null and not bail_btn.disabled, "creative hold bail button enabled when wet")
	app.pressed("item:bail")
	await frames(2)
	check(is_equal_approx(float(v.d.water), 5.0) and is_equal_approx(float(v.d.energy), 80.0), "creative hold bail drains water with zero energy cost")
	v.d.creative = false
	v.d.water = 0.0
	v.d.energy = 100.0
	app.ui.show_page("", false)
	await frames(1)

func _test_vitals_and_header() -> void:
	var v: Voyage = app.voyage
	var b: Skiff = app.boat
	var saved_d: Dictionary = v.d.duplicate(true)
	var saved_touch: bool = bool(app.prefs.touch)
	var saved_music: int = int(app.prefs.music)
	var saved_region: int = int(v.sky.region)
	var saved_rogue: float = float(v.field.rogue_time)
	var saved_guard: float = float(v.guard)
	var saved_sinking: bool = bool(v.sinking)
	var saved_engine: bool = bool(b.engine)

	app.prefs.touch = true
	app.ui.show_page("", false)
	await _apply_view(Vector2i(540, 960), 0., 32., 0., 24.)

	# Assign exact thresholds after await so physics frames cannot drain needs before compute_layout.
	v.d.creative = false
	v.d.cash = 18500
	v.d.xp = 240
	v.d.food = 40.
	v.d.drink = 40.
	v.d.energy = 24.
	v.d.temp = 35.
	v.d.hull = 100.
	v.d.water = 0.
	v.d.fuel = 100.
	v.d.motor = 100.
	v.d.gear["radar"] = 1
	v.d.gear.erase("heater")
	v.sky.region = 0
	v.field.rogue_time = -1.
	v.guard = 0.
	v.sinking = false
	v.fishing = ""
	v.pilot = false
	b.engine = true
	app.world.nearest = {}
	app.prefs.music = 0
	app.hud.toast = ""
	app.hud.toast_time = 0.

	var base: Dictionary = app.hud.compute_layout()
	var base_items := _verify_view("b-portrait-safe", base)
	var base_vitals: Dictionary = base.get("vitals", {})
	check(base.has("vitals") and base_vitals.is_empty(), "vitals empty at 40/40/24/35 thresholds")
	var gear_ico := ""
	for btn: Dictionary in base.buttons:
		if str(btn.id) == "gear":
			gear_ico = str(btn.ico)
	check(gear_ico == "wrench", "gear button keeps id gear with wrench icon")
	var lvl: String = L10n.t("hud.level") % 3
	var jregs: Array = app.hud.regions.get("journal", [])
	check(not _find_item(base_items, "account").is_empty(), "portrait account item present")
	check(str(base.account.get("total", "")) == Catalog.usd(18500), "portrait account shows cash")
	check(str(base.account.get("level", "")) == lvl, "portrait account shows level")
	check(jregs.size() == 1, "portrait registers journal tap region")
	if jregs.size() == 1:
		var jrect: Rect2 = jregs[0]
		app.hud.tap(60, jrect.get_center(), true)
		app.hud.tap(60, jrect.get_center(), false)
		check(app.page == "journal", "portrait account tap opens journal")
		app.ui.show_page("", false)

	var cases: Array = [
		["food", 39.99, 0, "39%", false],
		["food", 39.0, 0, "39%", false],
		["food", 0.1, 0, "1%", false],
		["food", 0.0, 0, "0%", true],
		["drink", 39.0, 0, "39%", false],
		["drink", 0.0, 0, "0%", true],
		["energy", 23.99, 0, "23%", false],
		["energy", 23.0, 0, "23%", false],
		["energy", 0.0, 0, "0%", false],
		["temp", 34.99, 0, "34.9°C", false],
		["temp", 34.9, 0, "34.9°C", false],
		["temp", Voyage.COLD_DAMAGE_TEMP, 0, "34.0°C", false],
		["temp", 33.96, 0, "33.9°C", true],
		["temp", 36.8, 2, "36.8°C", false],
	]
	for c: Array in cases:
		v.d.food = 100.
		v.d.drink = 100.
		v.d.energy = 100.
		v.d.temp = 36.8
		v.sky.region = int(c[2])
		v.d[str(c[0])] = float(c[1])
		var cv: Dictionary = app.hud.compute_layout()
		var cv_vitals: Dictionary = cv.get("vitals", {})
		var cv_items: Array = cv_vitals.get("items", [])
		var label: String = "vital %s=%s" % [c[0], c[1]]
		check(cv_items.size() == 1, label + " shows single item")
		if cv_items.size() == 1:
			var it: Dictionary = cv_items[0]
			check(str(it.get("id", "")) == str(c[0]), label + " id")
			check(str(it.get("text", "")) == str(c[3]), label + " text " + str(c[3]))
			check(it.get("damage", null) is bool and bool(it.get("damage", false)) == bool(c[4]), label + " damage")

	v.d.food = 0.
	v.d.drink = 18.
	v.d.energy = 0.
	v.d.temp = 33.5
	v.sky.region = 2
	v.d.hull = 50.
	b.engine = false
	var v4: Dictionary = app.hud.compute_layout()
	var it4 := _verify_view("b-vitals-4", v4)
	var v4_vitals: Dictionary = v4.get("vitals", {})
	var v4_items: Array = v4_vitals.get("items", [])
	var dmg_ids: Array[String] = []
	for it: Dictionary in v4_items:
		if it.get("damage", null) is bool and bool(it.damage):
			dmg_ids.append(str(it.get("id", "")))
	check(not _find_item(it4, "vitals").is_empty(), "vitals rect present when 4 needs active")
	check(v4_items.size() == 4, "4 vitals appear simultaneously")
	check(dmg_ids.size() == 2 and "food" in dmg_ids and "temp" in dmg_ids, "mixed damage marks only food and temp")

	var shields: Array = [
		["guard", 2.0, false, 50.0],
		["sinking", 0.0, true, 50.0],
		["hull-zero", 0.0, false, 0.0],
	]
	for sh: Array in shields:
		v.guard = sh[1]
		v.sinking = sh[2]
		v.d.hull = sh[3]
		var vg: Dictionary = app.hud.compute_layout()
		var vg_vitals: Dictionary = vg.get("vitals", {})
		var vg_items: Array = vg_vitals.get("items", [])
		var shielded_ok := vg_items.size() == 4
		for it: Dictionary in vg_items:
			if not (it.get("damage", null) is bool) or bool(it.damage):
				shielded_ok = false
		check(shielded_ok, "%s shields damage on all 4 vitals" % sh[0])

	v.guard = 0.
	v.sinking = false
	v.d.hull = 50.
	v.d.creative = true
	var vc: Dictionary = app.hud.compute_layout()
	_verify_view("b-portrait-creative", vc)
	var vc_vitals: Dictionary = vc.get("vitals", {})
	check(vc.has("vitals") and vc_vitals.is_empty(), "creative hides vitals")
	check(str(vc.account.get("total", "")) == L10n.t("hud.mode.creative"), "portrait creative account shows Creative")
	check(str(vc.account.get("level", "")) == lvl, "portrait creative account shows level")

	v.d.creative = false
	v.d.food = 100.
	v.d.drink = 100.
	v.d.energy = 100.
	v.d.temp = 36.8
	v.sky.region = 2
	v.d.gear["heater"] = 1
	var vh: Dictionary = app.hud.compute_layout()
	var vh_vitals: Dictionary = vh.get("vitals", {})
	check(vh.has("vitals") and vh_vitals.is_empty(), "polar sea with heater and normal temp hides temp vital")

	v.d = saved_d
	v.sky.region = saved_region
	v.field.rogue_time = saved_rogue
	v.guard = saved_guard
	v.sinking = saved_sinking
	b.engine = saved_engine
	app.prefs.touch = saved_touch
	app.prefs.music = saved_music
	app.ui.show_page("", false)
	app.hud.release()
