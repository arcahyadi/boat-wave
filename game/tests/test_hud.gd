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
		check(app.page == "nav", "tapping compass opens nav")
		app.ui.show_page("", false)
		app.hud.compute_layout()
		var nav_bottom: Rect2 = app.hud.regions["nav"][1]
		app.hud.tap(2, nav_bottom.get_center(), true)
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
		check(v.fishing == "", "tapping fish panel dispatches cast")
		v.fishing = "wait"
		app.hud.compute_layout()
		var cast_btn: Rect2 = app.hud.regions["cast"][0]
		app.hud.tap(3, cast_btn.get_center(), true)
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
	app.prefs.touch = true
	await _apply_view(Vector2i(540, 960), 0., 120., 0., 117.)
	v.fishing = "bite"
	var sp_fish: Dictionary = app.hud.compute_layout()
	_verify_view("short-port-510/fish-bite", sp_fish)
	check(not sp_fish.radar.is_empty() and not sp_fish.fish.is_empty(), "short portrait keeps both radar and fish visible")
	v.fishing = "wait"
	v.fish_total = 4.0
	v.fish_time = 2.0
	app.hud.compute_layout()
	var sp_cast: Array = app.hud.regions.get("cast", [])
	check(sp_cast.size() == 2, "short portrait registers cast button and fish panel")
	if sp_cast.size() == 2:
		var sp_panel: Rect2 = sp_cast[1]
		app.hud.tap(19, sp_panel.get_center(), true)
		check(v.fishing == "", "short portrait fish panel touch dispatches cast")
	v.fishing = "result"
	_verify_view("short-port-510/fish-result", app.hud.compute_layout())
	v.fishing = ""
	b.engine = false
	app.world.nearest = {"id": "start", "kind": "crate"}
	_verify_view("short-port-510/crisis", app.hud.compute_layout())
	await _apply_view(Vector2i(540, 960), 0., 155., 0., 152.)
	v.fishing = "bite"
	_verify_view("short-port-440/fish-bite", app.hud.compute_layout())
	v.fishing = ""
	_verify_view("short-port-440/crisis", app.hud.compute_layout())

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
		check(app.page == "nav", "narrow landscape compass tap opens nav")
		app.ui.show_page("", false)
	app.hud.compute_layout()
	if nl_journal.size() == 1:
		var nl_acc: Rect2 = app.hud.regions["journal"][0]
		app.hud.tap(21, nl_acc.get_center(), true)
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
	app.hud.release()
	return true
