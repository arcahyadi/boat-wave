class_name WheelHUD
extends Control

const PLATE := Color("061d29d7")
const EDGE := Color("b7d8cb60")
const DIR_KEYS: Array[String] = [
	"hud.compass.n", "hud.compass.ne", "hud.compass.e", "hud.compass.se",
	"hud.compass.s", "hud.compass.sw", "hud.compass.w", "hud.compass.nw"
]
var app
var regions := {}
var stick_center := Vector2.ZERO
var stick_id := -42
var view_touches := {}
var clean_mode := false
var photo := false
var clock := .0
var touch := false
var safe := Rect2()
var toast := ""
var toast_time := .0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = L10n.t("hud.a11y.root")

func release() -> void:
	stick_id = -42
	view_touches.clear()
	app.controls.release()

func tell(value: String) -> void:
	toast = value
	toast_time = 3.35
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	if toast_time>0.:
		toast_time = maxf(.0,toast_time-delta)
	if app.playing or toast_time>0. or toast!="":
		queue_redraw()
		if toast_time<=0.:
			toast = ""

func act_region(key: String, box: Rect2) -> void:
	if not regions.has(key):
		regions[key] = []
	regions[key].append(box)

func _compass_dir(bearing: int) -> String:
	return L10n.t(DIR_KEYS[roundi(bearing / 45.) % 8])

func _button_label(id: String) -> String:
	match id:
		"menu":
			return L10n.t("hud.btn.menu")
		"gear":
			return L10n.t("hud.btn.gear")
		"hold":
			return L10n.t("hud.btn.hold")
		"camera":
			return L10n.t("hud.btn.camera")
		"photo":
			return L10n.t("hud.btn.photo_exit")
		"shutter":
			return L10n.t("hud.btn.shutter")
		"cast":
			return L10n.t("hud.btn.cast")
		"engine":
			return L10n.t("hud.btn.engine")
		"radio":
			return L10n.t("hud.btn.radio")
		_:
			return ""

func _add_button(buttons: Array, id: String, center_pos: Vector2, ico: String, highlight := false) -> Rect2:
	var r := Rect2(center_pos - Vector2(24., 24.), Vector2(48., 48.))
	act_region(id, r)
	buttons.append({"id": id, "center": center_pos, "rect": r, "ico": ico, "highlight": highlight, "label": _button_label(id)})
	return r

func _radio_station() -> String:
	var stations: Array[String] = Catalog.RADIO
	if stations.is_empty():
		return ""
	var idx: int = clampi(int(app.prefs.get("music", 0)), 0, stations.size() - 1)
	return stations[idx]

func _make_touch_radio(stick_rect: Rect2, max_end_x: float, base_y: float, portrait: bool) -> Dictionary:
	var span: float = max_end_x - stick_rect.end.x
	var gap_l: float = 18. if span >= 165. else (12. if span >= 130. else 8.)
	var gap_r: float = 10. if portrait and span >= 130. else 8.
	var lane_l: float = stick_rect.end.x + gap_l
	var lane_r: float = max_end_x - gap_r
	var max_w: float = minf(212., lane_r - lane_l)
	if max_w < 48.:
		return {}
	var station: String = _radio_station()
	var stations_n: int = Catalog.RADIO.size()
	var music_idx: int = clampi(int(app.prefs.get("music", 0)), 0, maxi(0, stations_n - 1))
	var active: bool = music_idx > 0
	var compact: bool = max_w < 126.
	var r: Rect2
	var icon_pos: Vector2
	var icon_size: float
	var text_pos: Vector2
	var text_w: float
	var divider_x: float = -1.
	var fit: Dictionary
	if compact:
		var h: float = 54.
		var pad: float = 12.
		fit = _fit_text(station, max_w - pad, 12, 10, 1)
		var w: float = clampf(float(fit.width) + 14., minf(72., max_w), max_w)
		var rx: float = (lane_l + lane_r - w) * .5 if portrait else lane_l
		var ry: float = base_y - h * .5 if portrait else base_y - h
		r = Rect2(rx, ry, w, h)
		icon_pos = Vector2(r.get_center().x, r.position.y + 17.)
		icon_size = 18.
		text_w = w - pad
		text_pos = Vector2(r.position.x + pad * .5, r.position.y + 40.)
	else:
		var h: float = 48.
		var lead: float = 37.
		var tail: float = 10.
		fit = _fit_text(station, max_w - lead - tail, 13, 10, 1)
		var w: float = clampf(float(fit.width) + lead + tail, minf(96., max_w), max_w)
		var ry: float = base_y - h * .5 if portrait else base_y - h
		r = Rect2(lane_l, ry, w, h)
		icon_pos = Vector2(r.position.x + 18., r.get_center().y + 1.)
		icon_size = 19.
		divider_x = r.position.x + 31.
		text_w = w - lead - tail
		text_pos = Vector2(r.position.x + lead, r.get_center().y)
	act_region("radio", r)
	var a11y: String = _button_label("radio")
	if not station.is_empty():
		a11y = a11y + ": " + station
	return {
		"id": "radio", "rect": r, "icon": icon_pos, "icon_size": icon_size,
		"text_pos": text_pos, "text_w": text_w,
		"compact": compact, "divider_x": divider_x,
		"text": str(fit.text), "station": station, "fs": int(fit.fs),
		"active": active, "label": a11y
	}

func strip(p: Vector2, w: float, value: float, color: Color) -> void:
	draw_rect(Rect2(p, Vector2(w, 4.)), Color("54737b"))
	draw_rect(Rect2(p, Vector2(w * clampf(value, 0., 1.), 4.)), color)

func _fit_text(label: String, max_text_w: float, start_fs := 16, min_fs := 11, face := 1) -> Dictionary:
	var font := Ink.font(face)
	var text := label
	var limit := maxf(24., max_text_w)
	var fs := start_fs
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1., fs).x
	if width > limit and text.contains("  "):
		while text.contains("  "):
			text = text.replace("  ", " ")
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1., fs).x
	while fs > min_fs and width > limit:
		fs -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1., fs).x
	if width > limit:
		var ell := "…"
		var lo := 0
		var hi := text.length()
		while lo < hi:
			var mid := (lo + hi + 1) >> 1
			var candidate := text.substr(0, mid).strip_edges(false, true) + ell
			if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1., fs).x <= limit:
				lo = mid
			else:
				hi = mid - 1
		text = text.substr(0, lo).strip_edges(false, true) + ell if lo > 0 else ell
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1., fs).x
	return {"text": text, "fs": fs, "width": width}

func _make_bar(kind: String, label: String, top_y: float, lane_left: float, lane_right: float, prefer_x: float, height := 42., min_w := 0., start_fs := 16, pad_x := 28., gold := false, cmd := "") -> Dictionary:
	var avail_w := maxf(48., lane_right - lane_left)
	var fit := _fit_text(label, avail_w - pad_x, start_fs, 11, 1)
	var w := minf(avail_w, maxf(min_w, float(fit.width) + pad_x))
	var x := clampf(prefer_x - w * .5, lane_left, maxf(lane_left, lane_right - w))
	var r := Rect2(x, top_y, w, height)
	var fill := Ink.GOLD if gold else PLATE
	var edge := EDGE
	var ink := Ink.NAVY if gold else Ink.PAPER
	var radius := 19
	if kind == "toast":
		fill = Ink.NAVY
		edge = Ink.MINT
		ink = Ink.PAPER
		radius = 16
	if cmd != "":
		act_region(cmd, r)
	return {"kind": kind, "cmd": cmd, "rect": r, "text": fit.text, "fs": fit.fs, "fill": fill, "edge": edge, "ink": ink, "radius": radius}

func _survival_warning(d: Dictionary) -> String:
	if d.creative:
		return ""
	var warning: String = ""
	if d.food < 24. or d.drink < 24. or d.energy < 15.:
		warning = L10n.t("hud.warn.supplies")
	if d.fuel <= 0. or d.motor <= 0.:
		warning = L10n.t("hud.warn.engine")
	if d.water > 25.:
		warning = L10n.t("hud.warn.water") % roundi(float(d.water))
	return warning

func _band_lane(base_left: float, base_right: float, band_top: float, band_bottom: float, portrait: bool, header_bottom: float, biome_rect: Rect2, radar_rect: Rect2, stick_rect: Rect2, engine_rect: Rect2) -> Vector2:
	var lo := base_left
	var hi := base_right
	if portrait and band_top < header_bottom + 6.:
		lo = maxf(lo, base_left + 58.)
		hi = minf(hi, base_right - 58.)
	if biome_rect.has_area() and band_top < biome_rect.end.y + 6. and band_bottom > biome_rect.position.y - 6.:
		lo = maxf(lo, biome_rect.end.x + 10.)
	if radar_rect.has_area() and band_top < radar_rect.end.y + 6. and band_bottom > radar_rect.position.y - 6.:
		lo = maxf(lo, radar_rect.end.x + 10.)
	if touch and stick_rect.has_area() and band_bottom > stick_rect.position.y - 6.:
		lo = maxf(lo, stick_rect.end.x + 10.)
	if touch and engine_rect.has_area() and band_bottom > engine_rect.position.y - 6.:
		hi = minf(hi, engine_rect.position.x - 10.)
	return Vector2(lo, hi)

func compute_layout() -> Dictionary:
	regions.clear()
	safe = app.safe_rect()
	var center := safe.get_center()
	var left := safe.position.x + 15.
	var top := safe.position.y + 14.
	var bottom := safe.end.y - 16.
	var right := safe.end.x - 15.
	var portrait := safe.size.aspect() < .95 or safe.size.x < 620.
	touch = OS.has_feature("mobile") or app.prefs.touch
	var buttons: Array = []
	var bars: Array = []
	var view := {
		"safe": safe, "portrait": portrait, "mode": "hidden",
		"buttons": buttons, "bars": bars,
		"cbox": {}, "account": {}, "telemetry": {}, "radar": {},
		"stick": {}, "radio": {}, "hints": {}, "fish": {}, "sighting": {}
	}
	if app.capturing or not safe.has_area():
		return view
	if app.page != "" or not app.playing:
		view.mode = "menu"
		if toast_time > 0.:
			bars.append(_make_bar("toast", toast, bottom - 42., left, right, center.x, 42., 0., 16, 32.))
		return view
	if photo:
		view.mode = "photo"
		accessibility_name = L10n.t("hud.photo.title")
		_add_button(buttons, "photo", Vector2(left + 24., top + 24.), "exit")
		_add_button(buttons, "shutter", Vector2(center.x, bottom - 32.), "camera", true)
		bars.append(_make_bar("photo_title", L10n.t("hud.photo.title"), top + 3., left + 58., right - 58., center.x, 42.))
		if toast_time > 0.:
			bars.append(_make_bar("toast", toast, top + 58., left, right, center.x, 42., 0., 16, 32.))
		return view
	if clean_mode:
		view.mode = "clean"
		if toast_time > 0.:
			bars.append(_make_bar("toast", toast, top + 12., left, right, center.x, 42., 0., 16, 32.))
		return view
	view.mode = "play"
	accessibility_name = L10n.t("hud.a11y.root")
	var v: Voyage = app.voyage
	var b: Skiff = app.boat
	var d: Dictionary = v.d
	var bearing := posmod(roundi(rad_to_deg(b.forward().angle()) + 90.), 360)
	var compass: String = _compass_dir(bearing)
	var active: String = L10n.t("hud.status.pilot") if v.pilot else (L10n.t("hud.status.engine_off") if not b.engine else "")
	var weather: String = MarineWeather.LABELS[v.sky.state]
	var weather_sep := " / " if portrait else "  /  "
	var weather_txt := v.sky.clock_text() + weather_sep + weather
	_add_button(buttons, "menu", Vector2(left + 24., top + 24.), "menu")
	_add_button(buttons, "gear", Vector2(right - 24., top + 24.), "gear")
	var hud_w := minf(166., maxf(136., right - left - 116.)) if portrait else minf(194., maxf(160., (right - left) * .28))
	var cbox := Rect2(center.x - hud_w * .5, top, hud_w, 59.)
	act_region("nav", cbox)
	var heading_txt: String = "%03d°  %s" % [bearing, compass]
	var heading_fit := _fit_text(heading_txt, hud_w - 14., 18, 12, 1)
	var weather_fit := _fit_text(weather_txt, hud_w - 14., 12 if portrait else 14, 10, 0)
	view.cbox = {
		"rect": cbox, "heading": heading_fit.text, "heading_fs": heading_fit.fs, "heading_w": heading_fit.width,
		"bearing": bearing, "weather": weather_fit.text, "weather_fs": weather_fit.fs
	}
	var header_bottom := top + 59.
	var biome_rect := Rect2()
	if portrait:
		_add_button(buttons, "hold", Vector2(left + 24., top + 82.), "collect")
		_add_button(buttons, "camera", Vector2(right - 24., top + 82.), "camera")
		header_bottom = top + 106.
	else:
		_add_button(buttons, "camera", Vector2(right - 80., top + 24.), "camera")
		_add_button(buttons, "hold", Vector2(right - 136., top + 24.), "collect")
		var account_w := minf(193., maxf(136., cbox.position.x - (left + 57.) - 10.))
		var account := Rect2(left + 57., top, account_w, 48.)
		act_region("journal", account)
		var total: String = L10n.t("hud.mode.creative") if d.creative else Catalog.usd(int(d.cash))
		var level_txt: String = L10n.t("hud.level") % v.level()
		var level_w: float = Ink.font(1).get_string_size(level_txt, HORIZONTAL_ALIGNMENT_LEFT, -1., 15).x
		var total_fit := _fit_text(total, account_w - maxf(88., level_w + 42.), 18, 11, 1)
		view.account = {"rect": account, "total": total_fit.text, "total_fs": total_fit.fs, "level": level_txt, "level_w": level_w}
		var local: String = OceanChart.BIOMES[v.sky.region]
		var biome_max_r := minf(left + 250., cbox.position.x - 10.)
		var biome_bar := _make_bar("biome", L10n.t("hud.biome.distance") % [local, float(d.metres) * .001], top + 57., left, biome_max_r, left, 42., minf(201., biome_max_r - left))
		biome_rect = biome_bar.rect
		bars.append(biome_bar)
	var y := bottom - 31. if not portrait else bottom - (174. if touch else 105.)
	var box_w := minf(266., right - left)
	var box_x := center.x - box_w * .5
	var stick_rect := Rect2()
	var engine_rect := Rect2()
	var hints_rect := Rect2()
	if touch:
		var stick_r := 66.
		var pad_x := clampf((right - left - 330.) * .14, 0., 22.) if portrait else clampf((right - left - 600.) * .15, 0., 12.)
		stick_center = Vector2(left + stick_r + pad_x, bottom - 67.)
		stick_rect = Rect2(stick_center - Vector2(stick_r, stick_r), Vector2(stick_r * 2., stick_r * 2.))
		view.stick = {"center": stick_center, "radius": stick_r, "rect": stick_rect}
		_add_button(buttons, "cast", Vector2(right - 33., bottom - 47.), "fish", true)
		engine_rect = _add_button(buttons, "engine", Vector2(right - 33., bottom - 108.), "engine", b.engine)
		var radio_limit: float = right - 57. if portrait else right - 65. - box_w
		var radio_base_y: float = bottom - 47. if portrait else bottom - 4.
		var radio_view: Dictionary = _make_touch_radio(stick_rect, radio_limit, radio_base_y, portrait)
		if not radio_view.is_empty():
			view.radio = radio_view
			if not portrait:
				var radio_rect: Rect2 = radio_view.rect
				box_x = maxf(box_x, radio_rect.end.x + 8.)
	var box := Rect2(box_x, y - 27., box_w, 54.)
	act_region("nav", box)
	var speed_txt: String = L10n.t("hud.speed.knots") % (b.speed * 1.94384)
	var speed_fit := _fit_text(speed_txt, 90., 19, 12, 1)
	var hull_raw: float = float(d.hull)
	view.telemetry = {
		"rect": box, "y": y, "speed": speed_fit.text, "speed_fs": speed_fit.fs,
		"fuel": clampf(float(d.fuel) / float(v.max_fuel()), 0., 1.),
		"hull": clampf(hull_raw * .01, 0., 1.),
		"hull_pct": Voyage.hull_percent(hull_raw)
	}
	if not touch:
		_add_button(buttons, "cast", Vector2(right - 24., bottom - 24.), "fish")
		_add_button(buttons, "radio", Vector2(right - 80., bottom - 24.), "radio", app.prefs.music > 0)
		var hints: String = L10n.t("hud.hints.gamepad") if app.controls.pad else L10n.t("hud.hints.keyboard")
		if not portrait and safe.size.x > 1016.:
			var max_hints_w: float = maxf(317., box.position.x - left - 12.)
			var natural_hints_w: float = Ink.font(0).get_string_size(hints, HORIZONTAL_ALIGNMENT_LEFT, -1., 14).x + 24.
			var hints_w: float = clampf(natural_hints_w, 317., max_hints_w)
			hints_rect = Rect2(left, bottom - 43., hints_w, 42.)
			var hints_fit := _fit_text(hints, hints_rect.size.x - 24., 14, 10, 0)
			view.hints = {"rect": hints_rect, "text": hints_fit.text, "fs": hints_fit.fs}
	var radar_rect := Rect2()
	if v.rank("radar") > 0:
		var radar_r := minf(44., (right - left) * .115) if portrait else 54.
		var radar_top := header_bottom + 8. if portrait else maxf(biome_rect.end.y + 12., top + 114.)
		var radar_limit := box.position.y - 8. if portrait else (stick_rect.position.y - 8. if touch else (hints_rect.position.y - 8. if hints_rect.has_area() else bottom))
		radar_r = minf(radar_r, (radar_limit - radar_top) * .5)
		if radar_r >= 24.:
			var radar_pos := Vector2(left + radar_r, radar_top + radar_r)
			radar_rect = Rect2(radar_pos - Vector2(radar_r, radar_r), Vector2(radar_r * 2., radar_r * 2.))
			view.radar = {"center": radar_pos, "radius": radar_r, "rect": radar_rect}
	var cursor_bottom := box.position.y - 8.
	if v.fishing != "":
		var panel_h := 102.
		var fish_top := cursor_bottom - panel_h
		var fish_lane := _band_lane(left, right, fish_top, cursor_bottom, portrait, header_bottom, biome_rect, radar_rect, stick_rect, engine_rect)
		var panel_w := minf(322., maxf(64., fish_lane.y - fish_lane.x))
		var fish_x := clampf(center.x - panel_w * .5, fish_lane.x, maxf(fish_lane.x, fish_lane.y - panel_w))
		var fish_box := Rect2(fish_x, fish_top, panel_w, panel_h)
		act_region("cast", fish_box)
		var title: String = L10n.t("hud.fish.wait.title")
		var detail: String = L10n.t("hud.fish.wait.touch") if touch else (L10n.t("hud.fish.wait.pad") if app.controls.pad else L10n.t("hud.fish.wait.key"))
		var col := Ink.PAPER
		if v.fishing == "result" and v.catch_id >= 0 and v.catch_id < Catalog.FISH.size():
			var item: Array = Catalog.FISH[v.catch_id]
			col = Color(Catalog.INKS[int(item[1])])
			title = str(item[0]) + "   /   " + str(Catalog.RARITY[int(item[1])])
			detail = v.reward
		elif v.fishing == "bite":
			title = L10n.t("hud.fish.bite.title")
			detail = L10n.t("hud.fish.bite.touch") if touch else (L10n.t("hud.fish.bite.pad") if app.controls.pad else L10n.t("hud.fish.bite.key"))
		var title_fit := _fit_text(title, panel_w - 16., 17, 11, 1)
		var detail_fit := _fit_text(detail, panel_w - 16., 14, 11, 0)
		view.fish = {
			"rect": fish_box, "col": col,
			"title": title_fit.text, "title_fs": title_fit.fs,
			"detail": detail_fit.text, "detail_fs": detail_fit.fs
		}
		cursor_bottom = fish_box.position.y - 8.
	else:
		if active != "":
			var active_top := cursor_bottom - 38.
			var active_lane := _band_lane(left, right, active_top, cursor_bottom, portrait, header_bottom, biome_rect, radar_rect, stick_rect, engine_rect)
			var active_bar := _make_bar("active", active, active_top, active_lane.x, active_lane.y, center.x, 38., 0., 15)
			bars.append(active_bar)
			cursor_bottom = active_bar.rect.position.y - 8.
		var found: Dictionary = app.world.nearest
		if not found.is_empty():
			var hint := "" if touch else ("A · " if app.controls.pad else "E · ")
			var take: String = L10n.t("hud.collect.whale") if found.kind == "whale" else str(OceanChart.ITEMS.get(found.kind, found.kind))
			var collect_top := cursor_bottom - 44.
			var collect_lane := _band_lane(left, right, collect_top, cursor_bottom, portrait, header_bottom, biome_rect, radar_rect, stick_rect, engine_rect)
			var collect_bar := _make_bar("collect", hint + take, collect_top, collect_lane.x, collect_lane.y, center.x, 44., 0., 16, 28., true, "collect")
			bars.append(collect_bar)
			cursor_bottom = collect_bar.rect.position.y - 8.
	var notices: Array = []
	var warning_wave := incoming_wave(v, b)
	if warning_wave != "":
		notices.append({"kind": "wave", "text": warning_wave, "gold": true, "cmd": "", "h": 40., "pad": 28.})
	var warning := _survival_warning(d)
	if warning != "":
		notices.append({"kind": "survival", "text": warning, "gold": true, "cmd": "hold", "h": 44., "pad": 28.})
	if toast_time > 0.:
		notices.append({"kind": "toast", "text": toast, "gold": false, "cmd": "", "h": 42., "pad": 32.})
	var signal_text := v.sky.broadcast(app.prefs.music)
	if signal_text != "":
		notices.append({"kind": "radio", "text": signal_text, "gold": false, "cmd": "radio", "h": 44., "pad": 28.})
	var cursor_top := header_bottom + 8.
	for item: Dictionary in notices:
		var bar_h: float = item.h
		var band_bottom := cursor_top + bar_h
		if band_bottom > cursor_bottom:
			continue
		var lane := _band_lane(left, right, cursor_top, band_bottom, portrait, header_bottom, biome_rect, radar_rect, stick_rect, engine_rect)
		if lane.y - lane.x < 64.:
			continue
		var prefer_x := (lane.x + lane.y) * .5 if portrait and lane.x > left else center.x
		var bar := _make_bar(item.kind, item.text, cursor_top, lane.x, lane.y, prefer_x, bar_h, 0., 16, float(item.pad), bool(item.gold), str(item.cmd))
		bars.append(bar)
		cursor_top = band_bottom + 6.
	if v.fishing == "" and app.world.nearest.is_empty():
		var near: Dictionary = app.world.sighting
		if not near.is_empty() and near.dist < 150. and toast_time <= 0. and is_instance_valid(near.get("node")):
			var node: Node3D = near.node
			var p: Vector3 = node.position
			if not app.camera.is_position_behind(p):
				var sight_min_y := cursor_top + 15.
				if portrait and radar_rect.has_area():
					sight_min_y = maxf(sight_min_y, radar_rect.end.y + 21.)
				var sight_max_y := cursor_bottom - 24.
				if sight_min_y <= sight_max_y:
					var pos: Vector2 = app.camera.unproject_position(p + Vector3.UP * 2.5)
					# A swell may hide a faraway object. Leave the cabin silhouette clear.
					if absf(pos.x - center.x) < 111. and pos.y > safe.position.y + safe.size.y * .375:
						pos.y = maxf(sight_min_y, safe.position.y + safe.size.y * .327)
					pos.y = clampf(pos.y, sight_min_y, sight_max_y)
					var sight_left := left
					var sight_right := right
					if biome_rect.has_area() and pos.y - 15. < biome_rect.end.y + 6. and pos.y + 23. > biome_rect.position.y - 6.:
						sight_left = maxf(sight_left, biome_rect.end.x + 8.)
					if radar_rect.has_area() and pos.y - 15. < radar_rect.end.y + 6. and pos.y + 23. > radar_rect.position.y - 6.:
						sight_left = maxf(sight_left, radar_rect.end.x + 8.)
					if touch and stick_rect.has_area() and pos.y + 23. > stick_rect.position.y - 6.:
						sight_left = maxf(sight_left, stick_rect.end.x + 8.)
					if touch and engine_rect.has_area() and pos.y + 23. > engine_rect.position.y - 6.:
						sight_right = minf(sight_right, engine_rect.position.x - 8.)
					if sight_right - sight_left >= 64.:
						var label_name: String = str(OceanChart.ITEMS.get(near.kind, near.kind))
						var tag: String = L10n.t("hud.sighting.distance") % [label_name, roundi(float(near.dist))]
						var tag_fit := _fit_text(tag, sight_right - sight_left - 26., 13, 10, 1)
						var width := minf(sight_right - sight_left, float(tag_fit.width) + 26.)
						var half_w := width * .5
						pos.x = clampf(pos.x, sight_left + half_w, sight_right - half_w)
						var pill := Rect2(pos.x - half_w, pos.y - 15., width, 30.)
						var dot := pos + Vector2(0., 20.)
						var bounds := Rect2(pill.position, Vector2(pill.size.x, 38.))
						view.sighting = {"rect": pill, "dot": dot, "bounds": bounds, "text": tag_fit.text, "fs": tag_fit.fs}
	return view

func _draw_bar(bar: Dictionary) -> void:
	var r: Rect2 = bar.rect
	Ink.rect(self, r, bar.fill, int(bar.radius), bar.edge, 1)
	Ink.text(self, Vector2(r.position.x + 6., r.get_center().y), bar.text, int(bar.fs), bar.ink, 1, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12.)

func _draw() -> void:
	var view := compute_layout()
	if view.mode == "hidden":
		return
	if not view.cbox.is_empty():
		var c: Dictionary = view.cbox
		var cbox: Rect2 = c.rect
		Ink.rect(self, cbox, PLATE, 10, EDGE, 1)
		# Moving five-degree ticks flank the fixed central bearing.
		var clear_half: float = maxf(42., float(c.get("heading_w", 72.)) * .5 + 6.)
		for index in range(-11,12):
			var dx := (index*5-int(c.bearing)%5)*1.56
			if absf(dx)<clear_half or absf(dx)>cbox.size.x*.5-9.:
				continue
			var x := cbox.get_center().x+dx
			var major := (int(c.bearing)/5+index)%3==0
			var top := cbox.position.y+(11. if major else 15.)
			draw_line(Vector2(x,top),Vector2(x,cbox.position.y+21.),Ink.GOLD if major else Ink.DUST,1.)
		Ink.text(self, Vector2(cbox.position.x + 7., cbox.position.y + 17.), c.heading, int(c.get("heading_fs", 18)), Ink.PAPER, 1, HORIZONTAL_ALIGNMENT_CENTER, cbox.size.x - 14.)
		Ink.text(self, Vector2(cbox.position.x + 7., cbox.position.y + 40.), c.weather, int(c.weather_fs), Ink.MINT, 0, HORIZONTAL_ALIGNMENT_CENTER, cbox.size.x - 14.)
	if not view.account.is_empty():
		var acc: Dictionary = view.account
		var ar: Rect2 = acc.rect
		Ink.rect(self, ar, PLATE, 14, EDGE, 1)
		Ink.text(self, Vector2(ar.position.x + 17., ar.get_center().y), acc.total, int(acc.total_fs), Ink.PAPER, 1)
		var level_box_w: float = maxf(74., float(acc.get("level_w", 74.)) + 8.)
		Ink.text(self, Vector2(ar.end.x - level_box_w - 15., ar.get_center().y), acc.level, 15, Ink.MINT, 1, HORIZONTAL_ALIGNMENT_RIGHT, level_box_w)
	if not view.telemetry.is_empty():
		var t: Dictionary = view.telemetry
		var box: Rect2 = t.rect
		var cx := box.get_center().x
		var ty: float = t.y
		Ink.rect(self, box, PLATE, 12, EDGE, 1)
		for s: float in [-1.,1.]:
			draw_line(Vector2(cx+48.*s,ty-10.),Vector2(cx+48.*s,ty+10.),EDGE,1.)
		Ink.text(self, Vector2(cx - 46., ty), t.speed, int(t.get("speed_fs", 19)), Ink.PAPER, 1, HORIZONTAL_ALIGNMENT_CENTER, 92.)
		for j in 2:
			var x := cx - 119. if j == 0 else cx + 58.
			var value: float = t.fuel if j == 0 else t.hull
			var pct: int = roundi(value * 100.) if j == 0 else int(t.get("hull_pct", roundi(value * 100.)))
			var color := Ink.RED if value < .22 else (Ink.GOLD if j == 0 else Ink.MINT)
			Ink.icon(self, "fuel" if j == 0 else "hull", Vector2(x + 9., ty - 5.), 17., color)
			Ink.text(self, Vector2(x + 22., ty - 5.), "%d%%" % pct, 13, Ink.PAPER, 1)
			strip(Vector2(x, ty + 9.), 61., value, color)
	if not view.hints.is_empty():
		var h: Dictionary = view.hints
		var hr: Rect2 = h.rect
		Ink.rect(self, hr, PLATE, 12, EDGE, 1)
		Ink.text(self, Vector2(hr.position.x + 12., hr.get_center().y), h.text, int(h.fs), Ink.PAPER, 0)
	if not view.stick.is_empty():
		var s: Dictionary = view.stick
		var sc: Vector2 = s.center
		var sr: float = s.radius
		draw_circle(sc, sr, Color("061b28ad"))
		draw_arc(sc, sr, 0., TAU, 60, EDGE, 2., true)
		for mark in 24:
			if mark%6==0:
				continue
			var spoke := Vector2.UP.rotated(mark*TAU/24.)
			draw_line(sc+spoke*(sr-8.),sc+spoke*(sr-4.),Color(Ink.PAPER,.46),1.,true)
		for j in 4:
			var u := Vector2.UP.rotated(j * PI / 2.)
			draw_line(sc + u * 46., sc + u * 58., Ink.PAPER, 2., true)
		draw_circle(sc + app.controls.virtual * 39., 24., Ink.MINT)
		Ink.icon(self, "anchor", sc + app.controls.virtual * 39., 25., Ink.NAVY)
	if not view.radio.is_empty():
		var rdio: Dictionary = view.radio
		var rr: Rect2 = rdio.rect
		var active_radio: bool = bool(rdio.active)
		var icon_pos: Vector2 = rdio.icon
		var text_pos: Vector2 = rdio.text_pos
		var text_align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if bool(rdio.compact) else HORIZONTAL_ALIGNMENT_LEFT
		Ink.rect(self, rr, PLATE, 12, Color(Ink.GOLD, .65) if active_radio else EDGE, 1)
		Ink.icon(self, "radio", icon_pos, float(rdio.icon_size), Ink.GOLD if active_radio else Ink.DUST)
		var div_x: float = float(rdio.divider_x)
		if div_x >= 0.:
			draw_line(Vector2(div_x, rr.position.y + 11.), Vector2(div_x, rr.end.y - 11.), EDGE, 1.)
		Ink.text(self, text_pos, str(rdio.text), int(rdio.fs), Ink.PAPER if active_radio else Ink.DUST, 1, text_align, float(rdio.text_w))
	for btn: Dictionary in view.buttons:
		var r: Rect2 = btn.rect
		var hi: bool = btn.highlight
		Ink.rect(self, r, Ink.GOLD if hi else PLATE, 15, EDGE, 1)
		Ink.icon(self, btn.ico, btn.center, 24., Ink.NAVY if hi else Ink.PAPER)
	if not view.radar.is_empty():
		var rd: Dictionary = view.radar
		draw_radar(rd.center, app.boat, float(rd.radius))
	if not view.sighting.is_empty():
		var sg: Dictionary = view.sighting
		var sr: Rect2 = sg.rect
		Ink.rect(self, sr, Color("082731cd"), 12)
		Ink.text(self, Vector2(sr.position.x + 6., sr.get_center().y), sg.text, int(sg.fs), Ink.PAPER, 1, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x - 12.)
		draw_circle(sg.dot, 3., Ink.GOLD)
	if not view.fish.is_empty():
		_draw_fish(app.voyage, view.fish)
	for bar: Dictionary in view.bars:
		_draw_bar(bar)

func incoming_wave(v: Voyage, b: Skiff) -> String:
	if v.field.rogue_time < 0.:
		return ""
	var pos := Vector2(b.position.x, b.position.z)
	var dist := pos.dot(v.field.rogue_dir) - v.field.rogue_line
	if dist < -5. or dist > 144.:
		return ""
	var bearing := posmod(roundi(rad_to_deg((-v.field.rogue_dir).angle()) + 90.), 360)
	var source: String = _compass_dir(bearing)
	return L10n.t("hud.warn.wave") % [source, maxi(0, roundi(dist))]

func draw_radar(pos: Vector2, boat: Skiff, radius := 54.) -> void:
	draw_circle(pos, radius, PLATE)
	for r in [radius * .48, radius - 1.]:
		draw_arc(pos, r, 0., TAU, 48, Color(Ink.MINT, .48), 1.2, true)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0., -6.), pos + Vector2(-4., 4.), pos + Vector2(4., 4.)]), Ink.MINT)
	var scale_k := .21 * (radius / 54.)
	for entry in app.world.active.values():
		if entry.has("dist") and entry.dist < 235. and entry.id != "apparition":
			var p := Vector2(entry.delta).rotated(-boat.forward().angle() - PI * .5) * scale_k
			if p.length() > radius - 4.:
				p = p.normalized() * (radius - 4.)
			var color := Ink.RED if entry.kind in OceanChart.OBSTACLES else Ink.GOLD
			draw_circle(pos + p, 2.6, color)

func _draw_fish(v: Voyage, fish: Dictionary) -> void:
	var box: Rect2 = fish.rect
	var pos := box.get_center()
	var bar_w := box.size.x - 48.
	Ink.rect(self, box, PLATE, 14, Ink.MINT, 1)
	if v.fishing == "bite":
		var start := pos - Vector2(bar_w * .5, 5.)
		var win_lo := clampf(v.target - v.window(), 0., 1.)
		var win_hi := clampf(v.target + v.window(), 0., 1.)
		Ink.rect(self, Rect2(start, Vector2(bar_w, 14.)), Ink.SEA, 6)
		Ink.rect(self, Rect2(start + Vector2(bar_w * win_lo, 0.), Vector2(bar_w * (win_hi - win_lo), 14.)), Ink.GOLD, 5)
		var x := start.x + bar_w * clampf(v.needle(), 0., 1.)
		draw_line(Vector2(x, pos.y - 11.), Vector2(x, pos.y + 15.), Color.WHITE, 4., true)
	elif v.fishing != "result":
		var wait_w := box.size.x - 62.
		strip(pos - Vector2(wait_w * .5, 2.), wait_w, 1. - v.fish_time / maxf(.001, v.fish_total), Ink.MINT)
	Ink.text(self, Vector2(box.position.x + 8., pos.y - 26.), fish.title, int(fish.title_fs), fish.col, 1, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 16.)
	Ink.text(self, Vector2(box.position.x + 8., pos.y + 27.), fish.detail, int(fish.detail_fs), Ink.PAPER, 0, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 16.)

func tap(id: int,point: Vector2,down: bool) -> void:
	if not down:
		if id==stick_id:
			stick_id = -42
			app.controls.virtual = Vector2.ZERO
		view_touches.erase(id)
		return
	for cmd: String in regions:
		for target: Rect2 in regions[cmd]:
			if target.has_point(point):
				app.pressed(cmd)
				return
	if touch and stick_id==-42 and point.distance_to(stick_center)<83. and not photo and not clean_mode:
		stick_id = id
		app.controls.virtual = ((point-stick_center)/55.).limit_length()
	else:
		view_touches[id] = point

func drag(id: int,point: Vector2,delta: Vector2) -> void:
	if id==stick_id:
		app.controls.virtual = ((point-stick_center)/55.).limit_length()
	elif view_touches.has(id):
		if view_touches.size()==1:
			app.camera.look(delta)
		elif view_touches.size()==2:
			var other: Vector2 = view_touches.values()[1 if view_touches.keys()[0]==id else 0]
			var start: Vector2 = view_touches[id]
			var spread := point.distance_to(other)-start.distance_to(other)
			app.camera.desired = clampf(app.camera.desired+spread/235.,0.,1.)
		view_touches[id] = point
