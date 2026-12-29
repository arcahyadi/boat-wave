class_name DeckUI
extends Control

const HEADINGS: Dictionary = {
	"new": "menu.page.new",
	"continue": "menu.page.continue",
	"credit": "menu.page.credit",
	"settings": "menu.page.settings",
	"language": "menu.page.language",
	"pause": "menu.page.pause",
	"slots": "menu.page.slots",
	"erase": "menu.page.erase",
	"save_fail": "menu.page.save_fail",
	"gear": "menu.page.gear",
	"fleet": "menu.page.fleet",
	"skin": "menu.page.skin",
	"hold": "menu.page.hold",
	"journal": "menu.page.journal",
	"fish": "menu.page.fish",
	"job": "menu.page.job",
	"nav": "menu.page.nav",
	"radio": "menu.page.radio",
	"sandbox": "menu.page.sandbox",
	"trade": "menu.page.trade",
	"island": "menu.page.island",
	"manual": "menu.page.manual",
	"buy": "menu.page.buy",
	"log": "menu.page.log",
	"badges": "menu.page.badges",
	"photos": "menu.page.photos",
	"creatures": "menu.page.creatures",
	"shop": "menu.page.shop",
	"species": "menu.page.species",
}
var app
var v: Voyage
var list: VBoxContainer
var scroll: ScrollContainer
var holder: Control
var safe := Rect2()
var portrait := false
var buttons: Array[DeckButton] = []
var active_page := ""
var masthead: Masthead
var stack: Array[Dictionary] = []
var default_button := ""
var focus_key := ""
var scroll_value := 0
var picked_upgrade := ""
var picked_fish := 0
var photo_index := 0
var erase_slot := 0
var just_touched := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Theme.new()
	t.default_font = Ink.font()
	t.default_font_size = 17
	t.set_stylebox("scroll","VScrollBar",Ink.card(Color("11343b"),4))
	t.set_stylebox("grabber","VScrollBar",Ink.card(Ink.MINT,4))
	theme = t

func put(node: Control,parent: Node,box: Rect2) -> void:
	parent.add_child(node)
	node.position = box.position
	node.size = box.size

func caption(value: String, fs := 16, color := Ink.DUST, face := 0) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font",Ink.font(face))
	label.add_theme_font_size_override("font_size",fs)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func note(value: String, color := Ink.DUST, fs := 16) -> void:
	var l := caption(value,fs,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.y = 26
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	list.add_child(l)

static func _heading(page_id: String) -> String:
	if HEADINGS.has(page_id):
		return L10n.t(String(HEADINGS[page_id]))
	return "Boat Wave"

static func _native_label(code: String) -> String:
	var label: String = L10n.native_name(code)
	return label if not label.is_empty() else code

func subheading(value: String) -> void:
	var l := caption(value.to_upper(), 14, Ink.GOLD, 1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.y = 29
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	list.add_child(l)

func add_choice(parent: Node,id: String,title: String,sub := "",glyph := "",price := "",primary := false,off := false) -> DeckButton:
	var btn := DeckButton.new()
	btn.configure(id,title,sub,glyph,price,primary)
	btn.disabled = off
	if off:
		btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(_choose.bind(id,holder,btn))
	buttons.append(btn)
	parent.add_child(btn)
	return btn

func row(id: String,title: String,sub := "",glyph := "",price := "",primary := false,off := false) -> DeckButton:
	return add_choice(list,id,title,sub,glyph,price,primary,off)

func pair(id1: String,name1: String,id2: String,name2: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",9)
	list.add_child(line)
	add_choice(line,id1,name1)
	add_choice(line,id2,name2)

func live_focus() -> String:
	var owner_node := get_viewport().gui_get_focus_owner() as DeckButton
	return owner_node.key if owner_node else ""

func save_view() -> Dictionary:
	return {"page":active_page,"key":live_focus(),"scroll":scroll.scroll_vertical if is_instance_valid(scroll) else 0}

func show_page(page: String,remember := true) -> void:
	if app==null or app.quitting:
		return
	if page in ["title","","pause"]:
		stack.clear()
	elif active_page!="" and remember:
		stack.append(save_view())
	app.set_pause(page)
	active_page = page
	build()

func back() -> void:
	if app==null or app.quitting:
		return
	if stack.is_empty():
		show_page("" if app.playing else "title",false)
	else:
		var state: Dictionary = stack.pop_back()
		active_page = state.page
		app.set_pause(active_page)
		build(state.key,state.scroll)

func refresh() -> void:
	if app==null or app.quitting:
		return
	build(live_focus(),scroll.scroll_vertical if is_instance_valid(scroll) else 0)

func build(key := "",y := 0) -> void:
	if app==null or app.quitting:
		return
	v = app.voyage
	if is_instance_valid(holder):
		remove_child(holder)
		holder.queue_free()
		holder = null
	scroll = null
	buttons.clear()
	visible = active_page!=""
	if not visible:
		return
	holder = Control.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	safe = app.safe_rect()
	portrait = safe.size.aspect()<.95
	if active_page=="title":
		title_screen()
	else:
		panel_screen()
		rows()
	_restore.call_deferred(key,y,holder)

func _restore(key: String,y: int, owner_panel: Control) -> void:
	if app==null or app.quitting or holder!=owner_panel or not is_instance_valid(owner_panel):
		return
	var first: DeckButton
	for btn in buttons:
		if not btn.disabled and btn.key!="back" and (not first or btn.key==key):
			first = btn
	if not first and not buttons.is_empty():
		first = buttons[0]
	if first:
		first.grab_focus()
	if is_instance_valid(scroll):
		scroll.set_deferred("scroll_vertical",y)

func title_screen() -> void:
	var shadow := ColorRect.new()
	shadow.material = ShaderMaterial.new()
	shadow.material.shader = preload("res://ui/shade.gdshader")
	shadow.material.set_shader_parameter("portrait",float(portrait))
	put(shadow,holder,Rect2(Vector2.ZERO,size))
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := safe.size.x
	var h := safe.size.y
	var margin := safe.position
	var x := w*.5 if portrait else clampf(w*.229,194.,w*.292)
	var factor := minf(1.1,minf(h/680.,w/930.)) if not portrait else minf(.88,w/486.)
	masthead = Masthead.new()
	masthead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masthead.center = margin+Vector2(x,h*.193 if portrait else h*.327)
	masthead.mark = factor
	masthead.portrait = portrait
	put(masthead,holder,Rect2(Vector2.ZERO,size))
	var width := minf(306.,w*.73 if portrait else w*.31)
	var top := h-214. if portrait else minf(h*.56,h-216.)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation",9)
	put(list,holder,Rect2(margin.x+x-width*.5,margin.y+top,width,177.))
	for id: String in ["new", "continue", "credit"]:
		var b := row(id, _heading(id), "", id, "", id == "new")
		b.menu = true
		b.custom_minimum_size.y = 54.
	var b := add_choice(holder, "settings", "", "", "gear")
	b.accessibility_name = _heading("settings")
	b.size = Vector2(58, 52)
	b.position = margin + Vector2(w - 74., 16.)

func panel_screen() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color("04182096")
	put(overlay,holder,Rect2(Vector2.ZERO,size))
	var dim := Vector2(minf(safe.size.x-24.,574.),minf(safe.size.y-28.,650.))
	if active_page in ["new","erase","save_fail","credit","slots","buy","island"]:
		dim.y = minf(dim.y,485.)
	var shell := Panel.new()
	shell.add_theme_stylebox_override("panel",Ink.card(Color("0a2832f8"),18,Color("547177"),1))
	put(shell,holder,Rect2(safe.get_center()-dim*.5,dim))
	var edge := 17. if dim.x<440 else 24.
	var back_btn := add_choice(shell, "back", "", "", "back")
	back_btn.accessibility_name = L10n.t("menu.nav.back")
	back_btn.size = Vector2(56, 51)
	back_btn.position = Vector2(edge, 17)
	var heading_text: String = _heading(active_page)
	var label_w: float = dim.x - edge * 2.0 - 69.0
	var hfs: int = 23 if dim.x < 440.0 else 28
	var heading_font: Font = Ink.font(2)
	while hfs > 15 and heading_font.get_string_size(heading_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, hfs).x > label_w:
		hfs -= 1
	var label := caption(heading_text, hfs, Ink.PAPER, 2)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	put(label, shell, Rect2(edge + 69.0, 14.0, label_w, 57.0))
	var rule := ColorRect.new()
	rule.color = Color("37606a")
	put(rule,shell,Rect2(edge,82,dim.x-edge*2,1))
	scroll = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	put(scroll,shell,Rect2(edge,96,dim.x-edge*2,dim.y-96-edge))
	list = VBoxContainer.new()
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",9)

func _unhandled_input(event: InputEvent) -> void:
	if app==null or not app.initialized or app.quitting or not visible or not is_instance_valid(scroll):
		return
	var step := int(event.is_action_pressed("ui_page_down",true))-int(event.is_action_pressed("ui_page_up",true))
	if step==0 and live_focus()=="back":
		step = int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true))
	if step!=0:
		scroll.scroll_vertical += step*roundi(scroll.size.y*.7)
		get_viewport().set_input_as_handled()

func _choose(key: String, owner_panel: Control, btn: DeckButton) -> void:
	if app==null or not app.initialized or app.quitting:
		return
	if owner_panel!=holder or not is_instance_valid(owner_panel) or not is_instance_valid(btn) or btn.disabled:
		return
	app.pressed(key)

func rows() -> void:
	var d: Dictionary = v.d
	match active_page:
		"new":
			note(L10n.t("menu.new.intro"))
			row("mode:survival", L10n.t("menu.mode.survival"), L10n.t("menu.new.survival_sub"), "new", "", true)
			row("mode:creative", L10n.t("menu.mode.creative"), L10n.t("menu.new.creative_sub"), "compass")
			note(L10n.t("menu.new.offline_note"), Ink.MINT, 14)
			row("manual", _heading("manual"), "", "book")
		"continue", "slots":
			var intro_key: String = "menu.continue.intro" if active_page == "continue" else ("menu.slots.intro_creative" if app.new_creative else "menu.slots.intro_survival")
			note(L10n.t(intro_key))
			var any := false
			for i: int in range(1, SlotStore.SLOTS + 1):
				if app.saves.exists(i):
					any = true
					var data: Dictionary = app.saves.read(i)
					var sub: String = app.saves.message
					var head: String = L10n.t("menu.slot.label") % i
					if not data.is_empty():
						var mode_label: String = L10n.t("menu.mode.creative") if bool(data.creative) else L10n.t("menu.mode.survival")
						head = L10n.t("menu.slot.summary_head") % [i, mode_label, int(data.day)]
						sub = L10n.t("menu.slot.summary_sub") % [Catalog.TIER[int(data.tier)], float(data.metres) * .001, Catalog.usd(int(data.cash))]
					row("load:%d" % i, head, sub, "anchor", "", false, data.is_empty() or active_page == "slots")
					row("delete:%d" % i, L10n.t("menu.slot.delete") % i).caution = true
				else:
					var empty_sub: String = L10n.t("menu.slot.start_sub") if active_page == "slots" else L10n.t("menu.slot.no_data")
					row("start:%d" % i, L10n.t("menu.slot.empty") % i, empty_sub, "new", "", false, active_page == "continue")
			if not any and active_page == "continue":
				row("new", L10n.t("menu.continue.start_new"), "", "new", "", true)
		"erase":
			note(L10n.t("menu.erase.confirm_note") % erase_slot, Ink.PAPER)
			row("cancel", L10n.t("menu.action.cancel"), "", "back", "", true)
			row("confirm_delete", L10n.t("menu.slot.delete") % erase_slot).caution = true
		"save_fail":
			var detail: String = app.save_failed_reason if app.save_failed_reason != "" else (app.saves.message if app.saves.message != "" else L10n.t("menu.save_fail.default_reason"))
			var destructive: bool = app.save_failed_action in ["leave", "quit"]
			note(detail, Ink.PAPER)
			if destructive:
				note(L10n.t("menu.save_fail.note_exit"), Ink.DUST, 14)
			else:
				note(L10n.t("menu.save_fail.note_stay"), Ink.DUST, 14)
			row("retry_save", L10n.t("menu.save_fail.retry"), "", "save", "", true)
			row("cancel", L10n.t("menu.action.cancel"), "", "back")
			if app.save_failed_action == "quit":
				row("discard_exit", L10n.t("menu.save_fail.quit_discard"), L10n.t("menu.save_fail.quit_discard_sub"), "exit").caution = true
			elif app.save_failed_action == "leave":
				row("discard_exit", L10n.t("menu.save_fail.leave_discard"), L10n.t("menu.save_fail.leave_discard_sub"), "exit").caution = true
		"credit":
			var version: String = str(ProjectSettings.get_setting("application/config/version", "")).strip_edges()
			subheading(("BOAT WAVE     /     " + version) if not version.is_empty() else "BOAT WAVE")
			note(L10n.t("menu.credit.tagline"), Ink.PAPER, 19)
			note(L10n.t("menu.credit.engine"))
			note(L10n.t("menu.credit.fonts"))
			note(L10n.t("menu.credit.references"), Ink.MINT, 15)
			row("manual", _heading("manual"), "", "book")
		"pause":
			status()
			row("resume", L10n.t("menu.pause.resume"), "", "new", "", true)
			pair("hold", _heading("hold"), "gear", L10n.t("menu.pause.upgrade_boat"))
			pair("journal", _heading("journal"), "nav", _heading("nav"))
			if bool(d.creative):
				row("sandbox", _heading("sandbox"), "", "compass")
			pair("radio", _heading("radio"), "settings", _heading("settings"))
			row("save", L10n.t("menu.pause.save"), L10n.t("menu.pause.save_sub") % v.slot, "save")
			row("manual", _heading("manual"), "", "book")
			if app.harbor.available():
				row("shop", _heading("shop"), L10n.t("menu.pause.shop_sub"), "anchor")
			row("leave", L10n.t("menu.pause.leave"))
		"photos":
			photo_rows()
		"shop":
			shop_rows(d)
		"settings":
			var p: Dictionary = app.prefs
			var lang_choice: String = str(p.get("language", "auto"))
			var lang_badge: String = L10n.t("lang.auto") if lang_choice == "auto" else _native_label(lang_choice)
			var lang_sub: String = (L10n.t("menu.settings.language_auto_sub") % _native_label(L10n.current)) if lang_choice == "auto" else L10n.t("menu.settings.language_sub")
			row("language", L10n.t("menu.settings.language"), lang_sub, "compass", lang_badge)
			subheading(L10n.t("menu.settings.audio_level") % roundi(float(p.volume) * 100.0))
			pair("volume:-1", L10n.t("menu.settings.volume_down"), "volume:1", L10n.t("menu.settings.volume_up"))
			var qualities: Array[String] = [L10n.t("menu.quality.low"), L10n.t("menu.quality.medium"), L10n.t("menu.quality.high")]
			row("pref:quality", L10n.t("menu.settings.quality"), L10n.t("menu.settings.quality_sub"), "gear", qualities[int(p.quality)])
			if OS.has_feature("mobile"):
				var orientations: Array[String] = [L10n.t("menu.orientation.portrait"), L10n.t("menu.orientation.landscape"), L10n.t("menu.orientation.auto")]
				row("pref:orientation", L10n.t("menu.settings.orientation"), "", "camera", orientations[int(p.orientation)])
			row("pref:comfort", L10n.t("menu.settings.comfort"), "", "camera", onoff(bool(p.comfort)))
			row("pref:vibration", L10n.t("menu.settings.vibration"), "", "", onoff(bool(p.vibration)))
			if not OS.has_feature("mobile"):
				row("pref:touch", L10n.t("menu.settings.touch"), "", "", onoff(bool(p.touch)))
			row("pref:auto_pickup", L10n.t("menu.settings.auto_pickup"), L10n.t("menu.settings.auto_pickup_sub") % 5, "collect", onoff(bool(p.get("auto_pickup", false))))
			note(L10n.t("menu.settings.auto_pickup_note"), Ink.DUST, 14)
			row("radio", L10n.t("menu.settings.radio"), Catalog.RADIO[int(p.music)], "radio")
			row("manual", _heading("manual"), "", "book")
		"language":
			language_rows()
		"manual":
			note(L10n.t("menu.manual.start"), Ink.PAPER)
			subheading(L10n.t("menu.manual.helm_heading"))
			note(L10n.t("menu.manual.helm_move"))
			note(L10n.t("menu.manual.helm_camera"))
			subheading(L10n.t("menu.manual.activity_heading"))
			note(L10n.t("menu.manual.activity_fish"))
			note(L10n.t("menu.manual.activity_keys"))
			subheading(L10n.t("menu.manual.controller_heading"))
			note(L10n.t("menu.manual.controller_keys"))
			note(L10n.t("menu.manual.gauges"))
			note(L10n.t("menu.manual.extra"))
		"gear", "buy", "fleet", "skin", "hold", "trade", "island":
			economy_rows(d)
		"journal", "fish", "species", "log", "job", "badges":
			log_rows(d)
		"nav", "sandbox", "creatures", "radio":
			bridge_rows(d)

func language_rows() -> void:
	var current_choice: String = str(app.prefs.get("language", "auto"))
	list.add_theme_constant_override("separation", 8)
	note(L10n.t("menu.language.auto_note"), Ink.DUST, 14)
	var manual_codes: Array[String] = []
	for code: String in L10n.choices():
		if code != "auto" and not manual_codes.has(code):
			manual_codes.append(code)
	var active_badge: String = L10n.t("menu.active")
	var auto_active: bool = current_choice == "auto"
	var auto_sub: String = L10n.t("menu.language.current_auto") % _native_label(L10n.resolve("auto"))
	var auto_btn: DeckButton = row("language:auto", L10n.t("lang.auto"), auto_sub, "", active_badge if auto_active else "", auto_active)
	auto_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	var manual_btns: Array[DeckButton] = []
	for i: int in range(0, manual_codes.size(), 2):
		var line := HBoxContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_theme_constant_override("separation", 8)
		list.add_child(line)
		for col: int in 2:
			var idx: int = i + col
			if idx >= manual_codes.size():
				var spacer := Control.new()
				spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				line.add_child(spacer)
				break
			var code: String = manual_codes[idx]
			var active: bool = current_choice == code
			var btn: DeckButton = add_choice(line, "language:" + code, _native_label(code), "", "", active_badge if active else "", active)
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			manual_btns.append(btn)
	if not is_inside_tree():
		return
	var back_btn: DeckButton = buttons[0] if not buttons.is_empty() and buttons[0].key == "back" else null
	if back_btn != null:
		back_btn.focus_neighbor_bottom = back_btn.get_path_to(auto_btn)
		auto_btn.focus_neighbor_top = auto_btn.get_path_to(back_btn)
	if not manual_btns.is_empty():
		auto_btn.focus_neighbor_bottom = auto_btn.get_path_to(manual_btns[0])
	for idx: int in manual_btns.size():
		var btn: DeckButton = manual_btns[idx]
		var above: DeckButton = auto_btn if idx < 2 else manual_btns[idx - 2]
		btn.focus_neighbor_top = btn.get_path_to(above)
		if idx + 2 < manual_btns.size():
			btn.focus_neighbor_bottom = btn.get_path_to(manual_btns[idx + 2])
		elif idx % 2 == 1 and idx + 1 < manual_btns.size():
			btn.focus_neighbor_bottom = btn.get_path_to(manual_btns[idx + 1])
		if idx % 2 == 0 and idx + 1 < manual_btns.size():
			btn.focus_neighbor_right = btn.get_path_to(manual_btns[idx + 1])
		elif idx % 2 == 1:
			btn.focus_neighbor_left = btn.get_path_to(manual_btns[idx - 1])

func photo_rows() -> void:
	var files: PackedStringArray = app.saves.photos()
	if files.is_empty():
		note(L10n.t("menu.photos.empty_intro"), Ink.PAPER)
		note(L10n.t("menu.photos.whale_tip"))
	else:
		photo_index = posmod(photo_index, files.size())
		var file := files[photo_index]
		var stamp := file.get_file().trim_prefix("BoatWave-").get_basename().split("-")[0]
		var date := Time.get_datetime_string_from_unix_time(int(stamp), true)
		note(L10n.t("menu.photos.counter") % [photo_index + 1, files.size(), date], Ink.MINT)
		var img := Image.load_from_file(file)
		if img != null and not img.is_empty():
			var frame := TextureRect.new()
			frame.texture = ImageTexture.create_from_image(img)
			frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			frame.custom_minimum_size.y = 316.
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			list.add_child(frame)
		else:
			note(L10n.t("menu.photos.unreadable"))
		if files.size() > 1:
			pair("album:-1", L10n.t("menu.photos.newer"), "album:1", L10n.t("menu.photos.older"))
	row("photo", L10n.t("menu.action.photo_mode"), "", "camera", "", true)

func shop_rows(d: Dictionary) -> void:
	var service: HarborServices = app.harbor
	if not service.available():
		note(L10n.t("menu.shop.offline"), Ink.MINT)
		return
	note(L10n.t("menu.shop.disclaimer"))
	var busy := service.pending != ""
	if busy:
		note(L10n.t("menu.shop.waiting"), Ink.GOLD)
	if service.may_offer_ad():
		row("offer:" + HarborServices.REWARD, L10n.t("menu.shop.watch_ad"), L10n.t("menu.shop.watch_ad_sub"), "collect", "+$25", false, busy)
	var paint_price := service.price(HarborServices.PAINT)
	if not service.owns_paint() and HarborServices.DAWN not in d.skins and not bool(d.creative) and paint_price != "":
		row("offer:" + HarborServices.PAINT, L10n.t("menu.shop.paint_offer") % Catalog.COLORS[HarborServices.DAWN], L10n.t("menu.shop.paint_offer_sub"), "vessel", paint_price, false, busy)
	var boost_price := service.price(HarborServices.BOOST)
	if not bool(d.creative) and boost_price != "":
		row("offer:" + HarborServices.BOOST, L10n.t("menu.shop.parts_pack") % 4, L10n.t("menu.shop.parts_pack_sub"), "gear", boost_price, false, busy)
	row("offer:restore", L10n.t("menu.shop.restore_paint"), "", "anchor", "", false, busy)

func status() -> void:
	var d: Dictionary = v.d
	var cash_or_mode: String = L10n.t("menu.mode.creative") if bool(d.creative) else Catalog.usd(int(d.cash))
	note(L10n.t("menu.status.bar") % [cash_or_mode, int(d.parts), v.level(), float(d.metres) * .001], Ink.MINT)

func onoff(flag: bool) -> String:
	return L10n.t("menu.on") if flag else L10n.t("menu.off")

func economy_rows(d: Dictionary) -> void:
	status()
	match active_page:
		"gear":
			pair("fleet", _heading("fleet"), "skin", L10n.t("menu.gear.boat_paint"))
			subheading(Catalog.TIER[int(d.tier)])
			for id: String in Catalog.UPGRADES:
				var info: Array = Catalog.UPGRADES[id]
				var level: int = v.rank(id)
				var max_level: int = int(info[3])
				row("pick:" + id, str(info[0]), str(info[1]), "", "%d / %d" % [level, max_level], false, level >= max_level)
		"buy":
			var info: Array = Catalog.UPGRADES[picked_upgrade]
			var n: int = v.rank(picked_upgrade) + 1
			subheading(L10n.t("menu.buy.level_heading") % [str(info[0]), n])
			note(str(info[1]), Ink.PAPER)
			if bool(d.creative):
				row("install:free", L10n.t("menu.buy.install_free"), "", "gear", "", true)
			else:
				row("install:part", L10n.t("menu.buy.install_part"), "", "gear", L10n.t("menu.buy.part_cost") % (n + 1), true)
				row("install:cash", L10n.t("menu.buy.buy_cash"), "", "gear", "$%d" % (int(info[2]) * n))
		"fleet", "skin":
			var paint := active_page == "skin"
			for i: int in Catalog.TIER.size():
				var owned: bool = i in (d.skins if paint else d.fleet)
				var current: bool = i == (int(d.skin) if paint else int(d.tier))
				var price: String = L10n.t("menu.fleet.equipped") if current else (L10n.t("menu.fleet.select") if owned or bool(d.creative) else "$%d" % (80 if paint else int(Catalog.PRICES[i])))
				var sub: String = "" if paint else L10n.t("menu.fleet.spec") % [6.0 * Skiff.LENGTH_SCALE[i], 100 + i * 14 + 45 * v.rank("tank")]
				row("select:%d" % i, Catalog.COLORS[i] if paint else Catalog.TIER[i], sub, "vessel", price, false, current)
		"hold":
			var water: float = float(d.water)
			var water_pct: int = maxi(1, roundi(clampf(water, 0., 100.))) if water > 0. else 0
			note(L10n.t("menu.hold.boat_state") % [Voyage.hull_percent(float(d.hull)), int(d.motor), water_pct], Ink.PAPER)
			note(L10n.t("menu.hold.crew_state") % [int(d.food), int(d.drink), int(d.energy), float(d.temp)])
			row("item:eat", L10n.t("menu.hold.eat"), L10n.t("menu.hold.eat_sub"), "fish", "%d" % int(d["catch"].size() + int(d.rations)))
			row("item:drink", L10n.t("menu.hold.drink"), "", "", L10n.t("menu.hold.bottles") % int(d.bottles))
			row("item:repair", L10n.t("menu.hold.repair"), "", "gear", L10n.t("menu.hold.kits") % int(d.kits))
			row("item:bail", L10n.t("menu.hold.bail"), L10n.t("menu.hold.bail_sub"), "", "", false, water <= 0.)
			var value := 0
			for id: Variant in d["catch"]:
				value += int(Catalog.FISH[int(id)][3])
			row("item:sell", L10n.t("menu.hold.sell_all"), L10n.t("menu.hold.catch_count") % [d["catch"].size(), v.capacity()], "fish", "$%d" % value, false, value == 0)
			note(L10n.t("menu.hold.collection_note"))
			if float(d.fuel) <= .0 or float(d.motor) <= .0:
				row("assist", L10n.t("menu.hold.assist"), L10n.t("menu.hold.assist_sub"), "anchor")
		"trade", "island":
			if active_page == "island":
				var spent: bool = d.used.has(app.partner.id)
				row("take", L10n.t("menu.island.supplies"), L10n.t("menu.island.taken") if spent else L10n.t("menu.island.once"), "collect", "", true, spent)
			else:
				note(OceanChart.ITEMS[app.partner.kind], Ink.PAPER, 20)
				row("item:trade", L10n.t("menu.hold.sell_all"), L10n.t("menu.trade.bonus_sub") % 25, "fish", "", true)
				row("item:buy_part", L10n.t("menu.trade.buy_part"), "", "gear", "$55")
				row("job", _heading("job"), "", "book")
			row("item:fuel", L10n.t("menu.trade.refuel"), "", "fuel", "$32")
			row("item:buy_kit", L10n.t("menu.trade.repair_kit"), "", "", "$35")
			pair("item:ration", L10n.t("menu.trade.ration_price") % "$8", "item:bottle", L10n.t("menu.trade.water_price") % "$9")

func log_rows(d: Dictionary) -> void:
	match active_page:
		"journal":
			status()
			row("fish", _heading("fish"), L10n.t("menu.journal.fish_sub"), "fish", "%d / %d" % [d.records.size(), Catalog.FISH.size()])
			row("photos", _heading("photos"), L10n.t("menu.journal.photos_sub"), "camera")
			row("job", _heading("job"), "", "compass")
			row("log", _heading("log"), "", "book")
			row("badges", _heading("badges"), "", "anchor", "%d / %d" % [d.awards.size(), Catalog.BADGES.size()])
			subheading(L10n.t("menu.journal.stats_heading"))
			note(L10n.t("menu.journal.stats_day") % [v.sky.day, int(d.xp), int(d.seed)])
			note(L10n.t("menu.journal.stats_counts") % [int(d.fish), int(d.crates), int(d.photos), int(d.sunk)])
			note(L10n.t("menu.journal.stats_regions") % [d.known.size(), OceanChart.BIOMES.size()])
		"fish":
			note(L10n.t("menu.fish.discovered") % [d.records.size(), Catalog.FISH.size()], Ink.MINT)
			for i: int in Catalog.FISH.size():
				var info: Array = Catalog.FISH[i]
				var seen: bool = d.records.has(str(i))
				var title: String = str(info[0]) if seen else L10n.t("menu.fish.unknown")
				var habitat: int = int(info[2])
				var details: String = OceanChart.BIOMES[habitat] if habitat >= 0 else L10n.t("menu.fish.all_seas")
				if seen:
					var record: Dictionary = d.records[str(i)]
					details = L10n.t("menu.fish.record_row") % [int(record.n), float(record.kg), int(info[3])]
				var rarity_idx: int = int(info[1])
				var rarity: String = Catalog.RARITY[rarity_idx]
				var btn := row("entry:%d" % i, title, details, "fish", rarity)
				btn.tint = Color(Catalog.INKS[rarity_idx])
				btn.tooltip_text = rarity
		"species":
			var info: Array = Catalog.FISH[picked_fish]
			var seen: bool = d.records.has(str(picked_fish))
			var habitat: int = int(info[2])
			var place: String = OceanChart.BIOMES[habitat] if habitat >= 0 else L10n.t("menu.fish.all_seas")
			var rarity_idx: int = int(info[1])
			list.add_child(FishPrint.new(picked_fish, seen))
			note(str(info[0]) if seen else L10n.t("menu.fish.unknown"), Ink.PAPER, 24)
			note(L10n.t("menu.species.rarity_place") % [Catalog.RARITY[rarity_idx], place], Color(Catalog.INKS[rarity_idx]), 18)
			if seen:
				var record: Dictionary = d.records[str(picked_fish)]
				note(L10n.t("menu.species.caught_record") % [int(record.n), float(record.kg)])
				note(L10n.t("menu.species.value_trader") % [int(info[3]), Catalog.usd(int(info[3]) * 125)])
			else:
				note(L10n.t("menu.species.hint"))
			pair("pagefish:-1", L10n.t("menu.nav.prev"), "pagefish:1", L10n.t("menu.nav.next"))
		"log":
			if d.log.is_empty():
				note(L10n.t("menu.log.empty"), Ink.DUST)
			for entry: Variant in d.log:
				note(Voyage.journal_text(str(entry)), Ink.PAPER)
		"badges":
			for id: String in Catalog.BADGES:
				var earned: bool = d.awards.has(id)
				var marker: String = "✓   " if earned else "·   "
				note(marker + str(Catalog.BADGES[id]), Ink.GOLD if earned else Ink.DUST, 18)
		"job":
			var idx: int = int(d.job) if int(d.job) >= 0 else (int(d.last_job) + 1) % 3
			subheading(L10n.t("menu.job.heading"))
			note(Catalog.JOBS[idx], Ink.PAPER, 22)
			note(L10n.t("menu.job.reward") % ["$125", 90, 2], Ink.GOLD)
			if int(d.job) < 0:
				row("mission", L10n.t("menu.job.accept"), "", "compass", "", true)
			else:
				note(L10n.t("menu.job.progress") % [mini(int(v.job_progress()), v.job_goal()), v.job_goal()])
				row("mission", L10n.t("menu.job.claim"), "", "collect", "", true, v.job_progress() < v.job_goal())

func bridge_rows(d: Dictionary) -> void:
	match active_page:
		"nav":
			var engine_ready: bool = v.can_run_engine()
			row("engine", L10n.t("menu.nav.engine"), "", "engine", onoff(app.boat.engine), false, not engine_ready)
			var has_pilot: bool = v.rank("pilot") > 0
			row("pilot", L10n.t("menu.nav.autopilot"), L10n.t("menu.nav.autopilot_sub"), "pilot", onoff(v.pilot) if has_pilot else L10n.t("menu.locked"), false, not has_pilot or not engine_ready)
			pair("lamps", L10n.t("menu.nav.lamps_state") % onoff(app.boat.lamp_on), "wipe", L10n.t("menu.nav.wipers_state") % onoff(app.boat.wipers))
			if app.boat.model_id == 0:
				row("glass", L10n.t("menu.nav.fold_glass") if app.boat.glass_up else L10n.t("menu.nav.raise_glass"),
					L10n.t("menu.nav.fold_glass_sub") if app.boat.glass_up else L10n.t("menu.nav.raise_glass_sub"), "gear")
			pair("horn", L10n.t("menu.nav.horn"), "photo", L10n.t("menu.action.photo_mode"))
			row("camera", L10n.t("menu.nav.switch_camera"), "", "camera")
			if bool(d.creative):
				row("assist", L10n.t("menu.nav.right_boat"), "", "anchor")
		"radio":
			var station_idx: int = int(app.prefs.music)
			note(L10n.t("menu.radio.now_playing") % Catalog.RADIO[station_idx], Ink.MINT)
			for i: int in Catalog.RADIO.size():
				var selected: bool = i == station_idx
				row("station:%d" % i, Catalog.RADIO[i], "", "radio", L10n.t("menu.on") if selected else "", selected)
			if v.sky.override_state >= 0:
				note(L10n.t("menu.radio.weather_locked"))
			else:
				note(v.sky.broadcast(5), Ink.GOLD)
		"sandbox":
			note(L10n.t("menu.sandbox.status") % [v.sky.clock_text(), MarineWeather.LABELS[v.sky.state]], Ink.MINT)
			pair("time:6.5", L10n.t("menu.sandbox.morning"), "time:12", L10n.t("menu.sandbox.noon"))
			pair("time:17.2", L10n.t("menu.sandbox.dusk"), "time:23", L10n.t("menu.sandbox.night"))
			pair("wave", L10n.t("menu.sandbox.head_wave"), "cross_wave", L10n.t("menu.sandbox.cross_wave"))
			row("creatures", L10n.t("menu.sandbox.spawn_object"), "", "collect")
			row("region", L10n.t("menu.sandbox.next_region"), L10n.t("menu.sandbox.next_region_sub"), "compass", OceanChart.BIOMES[(v.sky.region + 1) % OceanChart.BIOMES.size()])
			row("weather:-1", L10n.t("menu.sandbox.weather_auto"), "", "", L10n.t("menu.on") if v.sky.override_state < 0 else "")
			for i: int in MarineWeather.LABELS.size():
				row("weather:%d" % i, MarineWeather.LABELS[i], "", "", "" if i != v.sky.override_state else L10n.t("menu.on"))
		"creatures":
			for kind: String in ["whale", "crate", "part", "drum", "log", "ice", "merchant", "island", "ghost", "wreck"]:
				row("spawn:" + kind, OceanChart.ITEMS[kind], "", "compass")
