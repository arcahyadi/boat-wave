extends SceneTree
## Isolated headless integration tests for Boat Wave multi-language support.
## Covers TranslationServer resources, JSON placeholder parity, locale resolution,
## fallback, Ink font glyph coverage, Catalog/sim localization, save/settings
## compatibility & guards, live UI switching without restart, cross-process
## persistence, and multi-viewport layout/focus/HUD safety across all 8 locales.
## Only test-owned directories under .tools/qa are touched.

const EXPECTED_LOCALES: Array[String] = ["id", "en", "ms", "pt_BR", "es", "ja", "zh_CN", "ko"]
const CJK_LOCALES: Array[String] = ["ja", "zh_CN", "ko"]
const VIEWPORTS: Array[Vector2i] = [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]
const MENU_CASES: Array[String] = ["title", "settings", "language", "pause", "gear", "hold", "nav", "fish", "save_fail"]
const RAW_KEY_PREFIXES: Array[String] = ["lang.", "menu.", "hud.", "sim.", "app."]

var checked: int = 0
var failed: int = 0
var app
var _tables: Dictionary = {}


func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func frames(n: int = 3) -> void:
	for _i: int in n:
		await process_frame


func physics_frames(n: int = 4) -> void:
	for _i: int in n:
		await physics_frame


func write_raw(path: String, text: String) -> bool:
	var dir_err: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if dir_err != OK:
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var wrote: bool = f.store_string(text)
	f.flush()
	var err: Error = f.get_error()
	f.close()
	return wrote and err == OK and FileAccess.get_file_as_string(path) == text


func remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _clean_store_dir(dir_path: String) -> void:
	if not DirAccess.dir_exists_absolute(dir_path):
		return
	for base_name: String in ["preferences.json", SlotStore.RECEIPTS, "voyage-1.json", "voyage-2.json", "voyage-3.json"]:
		for suffix: String in ["", ".bak", ".tmp"]:
			remove_if_exists(dir_path.path_join(base_name + suffix))


func press_key(key: Key, down: bool = true) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = down
	Input.parse_input_event(ev)
	await frames(2)


func tap_key(key: Key) -> void:
	await press_key(key, true)
	await press_key(key, false)


func tap_pad(button: JoyButton, device: int = 0) -> void:
	var down := InputEventJoypadButton.new()
	down.device = device
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	await frames(2)
	var up := InputEventJoypadButton.new()
	up.device = device
	up.button_index = button
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


func find_button(ui: DeckUI, command: String) -> DeckButton:
	for btn: DeckButton in ui.buttons:
		if btn.key == command:
			return btn
	return null


func choose(command: String) -> bool:
	await frames(3)
	var ui: DeckUI = app.ui
	for btn: DeckButton in ui.buttons:
		if btn.key == command and not btn.disabled:
			btn.grab_focus()
			await frames(2)
			await tap_key(KEY_ENTER)
			await frames(2)
			return true
	check(false, "button missing %s from %s" % [command, str(app.page)])
	return false


func _has_raw_key(text: String) -> bool:
	if text.is_empty():
		return false
	if _tables.has("en"):
		var en_tbl: Dictionary = _tables["en"]
		if en_tbl.has(text):
			return true
	for prefix: String in RAW_KEY_PREFIXES:
		if text.begins_with(prefix):
			return true
	return false


func _has_unformatted_placeholder(text: String) -> bool:
	for marker: String in ["%s", "%d", "%i", "%f", "%.", "%0", "%%"]:
		if text.contains(marker):
			return true
	return false


func _is_skippable_space(cp: int) -> bool:
	return cp <= 32 or cp == 0x00A0 or cp == 0x200B or cp == 0x202F or cp == 0x3000 or cp == 0xFEFF


func _parse_placeholders(text: String) -> Dictionary:
	var args: Array[String] = []
	var pct_count: int = 0
	var valid: bool = true
	var n: int = text.length()
	var i: int = 0
	while i < n:
		if text.unicode_at(i) != 37:
			i += 1
			continue
		var start: int = i
		i += 1
		if i >= n:
			valid = false
			break
		if text.unicode_at(i) == 37:
			pct_count += 1
			i += 1
			continue
		while i < n and text.unicode_at(i) in [45, 43, 32, 48]:
			i += 1
		while i < n and text.unicode_at(i) >= 48 and text.unicode_at(i) <= 57:
			i += 1
		if i < n and text.unicode_at(i) == 46:
			i += 1
			var prec_digits: int = 0
			while i < n and text.unicode_at(i) >= 48 and text.unicode_at(i) <= 57:
				prec_digits += 1
				i += 1
			if prec_digits == 0:
				valid = false
				break
		if i >= n:
			valid = false
			break
		var spec: int = text.unicode_at(i)
		if spec not in [115, 100, 105, 111, 120, 88, 102]:
			valid = false
			break
		i += 1
		args.append(text.substr(start, i - start))
	return {"valid": valid, "args": args, "pct": pct_count}


func _sample_args_for(tokens: Array[String]) -> Array:
	var out: Array = []
	for tok: String in tokens:
		var last_cp: int = tok.unicode_at(tok.length() - 1)
		if last_cp == 115:
			out.append("X")
		elif last_cp == 102:
			out.append(1.25)
		else:
			out.append(7)
	return out


func _initialize() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "negative" in args or "--negative" in args:
		check(true, "negative harness ready")
		check(false, "negative control")
		print("Languages: ", checked, " checks, ", failed, " failures")
		quit(1 if failed > 0 else 0)
		return
	var is_reload: bool = "reload" in args
	var folder_key: String = "cycle"
	if args.size() >= 2 and args[1].is_valid_identifier():
		folder_key = args[1]
	elif not ("fresh" in args or is_reload):
		folder_key = str(Time.get_ticks_usec())
	var persist_dir: String = ProjectSettings.globalize_path("res://../.tools/qa/lang-" + folder_key)
	var scratch_dir: String = ProjectSettings.globalize_path("res://../.tools/qa/lang-scratch-" + str(Time.get_ticks_usec()))
	var completed: bool = false
	if is_reload:
		completed = await _run_reload_suite(persist_dir)
	else:
		completed = await _run_fresh_suite(persist_dir, scratch_dir)
	if not completed:
		check(false, "languages test suite did not finish")
	if is_instance_valid(app):
		app.queue_free()
		app = null
	await frames(3)
	print("Languages: ", checked, " checks, ", failed, " failures")
	quit(1 if failed > 0 or checked < 10 else 0)


func _load_json_table(code: String) -> Dictionary:
	var path: String = "res://i18n/%s.json" % code
	if not FileAccess.file_exists(path):
		return {}
	var raw: String = FileAccess.get_file_as_string(path)
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return {}
	var data: Variant = parser.data
	if not (data is Dictionary):
		return {}
	return data as Dictionary


func _run_fresh_suite(persist_dir: String, scratch_dir: String) -> bool:
	if not _test_translation_resources_and_json():
		return false
	if not _test_locale_resolution_and_fallback():
		return false
	if not _test_fonts_and_glyphs():
		return false
	if not _test_catalog_and_sim_localization():
		return false
	if not _test_settings_and_save_compat(scratch_dir):
		return false
	if not await _test_scene_ui_switching_and_layout(persist_dir, scratch_dir):
		return false
	return true


func _test_translation_resources_and_json() -> bool:
	check(L10n.CODES.size() == EXPECTED_LOCALES.size(), "L10n.CODES defines 8 locales")
	for code: String in EXPECTED_LOCALES:
		check(L10n.CODES.has(code), "L10n.CODES includes " + code)
	var choices: Array[String] = L10n.choices()
	check(choices.size() == EXPECTED_LOCALES.size() + 1 and choices[0] == "auto", "L10n.choices starts with auto + 8 locales")
	L10n.apply("id")

	_tables.clear()
	for code: String in EXPECTED_LOCALES:
		var path: String = "res://i18n/%s.json" % code
		var exists: bool = FileAccess.file_exists(path) and ResourceLoader.exists(path)
		check(exists, "locale JSON resource exists: " + code)
		var raw_table: Dictionary = _load_json_table(code)
		check(not raw_table.is_empty(), "locale JSON parses as non-empty flat Dictionary: " + code)
		var flat_ok: bool = not raw_table.is_empty()
		var clean_table: Dictionary = {}
		for raw_key: Variant in raw_table.keys():
			if not (raw_key is String):
				flat_ok = false
				continue
			var k: String = raw_key
			var raw_val: Variant = raw_table[raw_key]
			if k.is_empty() or not (raw_val is String):
				flat_ok = false
				continue
			var v: String = raw_val
			if v.is_empty():
				flat_ok = false
				continue
			clean_table[k] = v
		check(flat_ok, "locale JSON is flat non-empty String->String: " + code)
		_tables[code] = clean_table

		var tr_obj: Translation = TranslationServer.get_translation_object(code)
		check(tr_obj != null and tr_obj.locale == code, "TranslationServer loaded locale resource: " + code)
		if tr_obj != null:
			check(tr_obj.get_message_count() == clean_table.size() and tr_obj.get_message_count() > 0,
				"TranslationServer message count matches JSON for " + code)
			var server_match: bool = true
			var first_mismatch: String = ""
			for k: String in clean_table:
				var expected_v: String = str(clean_table[k])
				var actual_v: String = String(tr_obj.get_message(StringName(k)))
				if actual_v != expected_v:
					server_match = false
					if first_mismatch.is_empty():
						first_mismatch = k
			check(server_match, "TranslationServer entries match JSON for %s%s" % [code, "" if first_mismatch.is_empty() else " (" + first_mismatch + ")"])

		var native_label: String = L10n.native_name(code)
		check(not native_label.is_empty() and native_label != code, "native_name defined for " + code)

	var ref_table: Dictionary = _tables.get("id", {})
	check(not ref_table.is_empty(), "id reference table loaded")
	if ref_table.is_empty():
		return false

	# Key parity and placeholder consistency across all 8 locales.
	var ref_placeholders: Dictionary = {}
	var ref_ph_ok: bool = true
	var ref_ph_bad_key: String = ""
	for k: String in ref_table:
		var parsed: Dictionary = _parse_placeholders(str(ref_table[k]))
		ref_placeholders[k] = parsed
		if not bool(parsed["valid"]):
			ref_ph_ok = false
			if ref_ph_bad_key.is_empty():
				ref_ph_bad_key = k
	check(ref_ph_ok, "reference locale placeholders valid" + ("" if ref_ph_bad_key.is_empty() else " (" + ref_ph_bad_key + ")"))

	for code: String in EXPECTED_LOCALES:
		var tbl: Dictionary = _tables.get(code, {})
		var missing_key: String = ""
		var extra_key: String = ""
		for k: String in ref_table:
			if not tbl.has(k):
				missing_key = k
				break
		for k: String in tbl:
			if not ref_table.has(k):
				extra_key = k
				break
		check(missing_key.is_empty() and extra_key.is_empty() and tbl.size() == ref_table.size(),
			"key parity for %s (missing=%s extra=%s)" % [code, missing_key, extra_key])

		var ph_ok: bool = true
		var ph_detail: String = ""
		var fmt_ok: bool = true
		var fmt_detail: String = ""
		for k: String in ref_table:
			if not tbl.has(k):
				continue
			var text: String = str(tbl[k])
			var parsed: Dictionary = _parse_placeholders(text)
			var ref_p: Dictionary = ref_placeholders[k]
			var parsed_args: Array[String] = parsed["args"]
			var ref_args: Array[String] = ref_p["args"]
			if not bool(parsed["valid"]) or parsed_args != ref_args or int(parsed["pct"]) != int(ref_p["pct"]):
				ph_ok = false
				if ph_detail.is_empty():
					ph_detail = "%s expected=%s/%d got=%s/%d valid=%s" % [
						k, str(ref_args), int(ref_p["pct"]), str(parsed_args), int(parsed["pct"]), str(parsed["valid"])
					]
			elif not parsed_args.is_empty() or int(parsed["pct"]) > 0:
				var sample_args: Array = _sample_args_for(parsed_args)
				var formatted: String = Catalog.safe_format(text, sample_args)
				if _has_unformatted_placeholder(formatted):
					fmt_ok = false
					if fmt_detail.is_empty():
						fmt_detail = "%s -> %s" % [k, formatted]
		check(ph_ok, "placeholder parity for %s%s" % [code, "" if ph_detail.is_empty() else " (" + ph_detail + ")"])
		check(fmt_ok, "safe_format smoke check for %s%s" % [code, "" if fmt_detail.is_empty() else " (" + fmt_detail + ")"])

		L10n.apply(code)
		check(L10n.current == code and TranslationServer.get_locale() == code, "L10n.apply sets active locale: " + code)
		if tbl.has("menu.page.settings") and tbl.has("lang.auto"):
			check(L10n.t("menu.page.settings") == str(tbl["menu.page.settings"]), "L10n.t resolves settings heading for " + code)
			check(L10n.native_name("auto") == str(tbl["lang.auto"]), "L10n.native_name('auto') localized for " + code)

	return true


func _test_locale_resolution_and_fallback() -> bool:
	var cases: Array = [
		["id", "id"], ["id_ID", "id"], ["id-ID", "id"], ["in_ID", "id"], ["in", "id"],
		["en", "en"], ["en_US", "en"], ["en-GB", "en"], ["EN_AU.UTF-8", "en"],
		["ms", "ms"], ["ms_MY", "ms"], ["ms-SG", "ms"], ["ms_BN", "ms"],
		["pt", "pt_BR"], ["pt_BR", "pt_BR"], ["pt-BR", "pt_BR"], ["pt_PT", "pt_BR"], ["pt-br.UTF-8", "pt_BR"],
		["es", "es"], ["es_ES", "es"], ["es-MX", "es"], ["es_419", "es"], ["es_ES@euro", "es"],
		["ja", "ja"], ["ja_JP", "ja"], ["ja-JP.UTF-8", "ja"],
		["zh", "zh_CN"], ["zh_CN", "zh_CN"], ["zh-CN", "zh_CN"], ["zh_Hans_CN", "zh_CN"], ["zh_TW", "zh_CN"],
		["ko", "ko"], ["ko_KR", "ko"], ["ko-KR", "ko"],
		["fr", "en"], ["fr_FR", "en"], ["de-DE", "en"], ["ru_RU", "en"], ["ar_SA", "en"],
		["xx_YY", "en"], ["", "en"], ["   ", "en"],
	]
	for pair_item: Variant in cases:
		var pair: Array = pair_item
		var raw_code: String = str(pair[0])
		var expected: String = str(pair[1])
		check(L10n.resolve(raw_code) == expected, "resolve('%s') == '%s'" % [raw_code, expected])

	var sys_expected: String = L10n.resolve(OS.get_locale())
	check(EXPECTED_LOCALES.has(sys_expected), "system locale resolves to supported code")
	check(L10n.resolve("auto") == sys_expected and L10n.resolve("  AUTO  ") == sys_expected, "resolve('auto') tracks OS.get_locale()")
	L10n.apply("auto")
	check(L10n.current == sys_expected and TranslationServer.get_locale() == sys_expected, "L10n.apply('auto') applies system locale")
	L10n.apply("  fr_FR  ")
	check(L10n.current == "en" and TranslationServer.get_locale() == "en", "unsupported apply falls back to en")

	# Missing key returns raw key across locales.
	var unknown_key: String = "__qa.missing.translation.key__"
	for code: String in ["id", "en", "ja", "pt_BR"]:
		L10n.apply(code)
		check(L10n.t(unknown_key) == unknown_key, "unknown key returns raw key in " + code)

	# Missing key in non-English locale falls back to English, then restores cleanly.
	var en_tbl: Dictionary = _tables.get("en", {})
	var probe_key: String = "menu.page.settings"
	if en_tbl.has(probe_key):
		var en_val: String = str(en_tbl[probe_key])
		for probe_locale: String in ["ja", "id"]:
			var tr_obj: Translation = TranslationServer.get_translation_object(probe_locale)
			var loc_tbl: Dictionary = _tables.get(probe_locale, {})
			if tr_obj != null and loc_tbl.has(probe_key):
				var orig_msg: StringName = tr_obj.get_message(StringName(probe_key))
				tr_obj.erase_message(StringName(probe_key))
				L10n.apply(probe_locale)
				var fallback_val: String = L10n.t(probe_key)
				tr_obj.add_message(StringName(probe_key), orig_msg)
				var restored_val: String = L10n.t(probe_key)
				check(fallback_val == en_val, "missing key in %s falls back to en ('%s')" % [probe_locale, en_val])
				check(restored_val == str(loc_tbl[probe_key]), "restored key in %s works again" % probe_locale)
			else:
				check(false, "translation object ready for fallback probe: " + probe_locale)
	return true


func _check_string_glyphs(font: Font, text: String, seen: Dictionary) -> int:
	for i: int in text.length():
		var cp: int = text.unicode_at(i)
		if _is_skippable_space(cp) or seen.has(cp):
			continue
		seen[cp] = true
		if not font.has_char(cp):
			return cp
	return -1


func _test_fonts_and_glyphs() -> bool:
	for cjk: String in CJK_LOCALES:
		var path: String = Ink.CJK_FONT_PATHS.get(cjk, "")
		check(not path.is_empty() and (ResourceLoader.exists(path) or FileAccess.file_exists(path)), "CJK font asset exists for " + cjk)
		var loaded: Font = Ink._load_cjk_font(cjk)
		check(loaded != null, "Ink loads native CJK font for " + cjk)

	for code: String in EXPECTED_LOCALES:
		L10n.apply(code)
		var body_font: Font = Ink.font(0)
		var bold_font: Font = Ink.font(1)
		var head_font: Font = Ink.font(2)
		check(body_font is FontVariation and bold_font is FontVariation and head_font is FontVariation, "Ink.font returns FontVariation for " + code)
		if not (body_font is FontVariation and bold_font is FontVariation and head_font is FontVariation):
			continue
		var fv0: FontVariation = body_font as FontVariation
		check(fv0.fallbacks.size() >= CJK_LOCALES.size(), "Ink.font attaches CJK fallbacks in " + code)
		if code in CJK_LOCALES and not fv0.fallbacks.is_empty():
			check(fv0.fallbacks[0] == Ink._load_cjk_font(code), "Ink.font prioritizes active CJK fallback for " + code)

		var native_str: String = L10n.native_name(code)
		var measured_w: float = bold_font.get_string_size(native_str, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x
		check(measured_w > 0.0, "Ink.font measures positive width for native name in " + code)

		# Every language picker native name must render under every active locale.
		var missing_native_cp: int = -1
		var missing_native_code: String = ""
		var seen_native: Dictionary = {}
		for other: String in EXPECTED_LOCALES:
			var cp_miss: int = _check_string_glyphs(bold_font, L10n.native_name(other), seen_native)
			if cp_miss >= 0:
				missing_native_cp = cp_miss
				missing_native_code = other
				break
		check(missing_native_cp < 0, "native names glyphs available under %s%s" % [
			code, "" if missing_native_cp < 0 else " (missing U+%04X for %s)" % [missing_native_cp, missing_native_code]
		])

		# Every translated character in locale JSON has glyphs in body/bold fonts; page headings in serif font.
		var tbl: Dictionary = _tables.get(code, {})
		var seen_body: Dictionary = {}
		var seen_bold: Dictionary = {}
		var seen_head: Dictionary = {}
		var miss_body_cp: int = -1
		var miss_body_key: String = ""
		var miss_bold_cp: int = -1
		var miss_bold_key: String = ""
		var miss_head_cp: int = -1
		var miss_head_key: String = ""
		for k: String in tbl:
			var val: String = str(tbl[k])
			if miss_body_cp < 0:
				var cp0: int = _check_string_glyphs(body_font, val, seen_body)
				if cp0 >= 0:
					miss_body_cp = cp0
					miss_body_key = k
			if miss_bold_cp < 0:
				var cp1: int = _check_string_glyphs(bold_font, val, seen_bold)
				if cp1 >= 0:
					miss_bold_cp = cp1
					miss_bold_key = k
			if k.begins_with("menu.page.") and miss_head_cp < 0:
				var cp2: int = _check_string_glyphs(head_font, val, seen_head)
				if cp2 >= 0:
					miss_head_cp = cp2
					miss_head_key = k
		check(miss_body_cp < 0, "Ink.font(0) covers all %s glyphs%s" % [
			code, "" if miss_body_cp < 0 else " (U+%04X in %s)" % [miss_body_cp, miss_body_key]
		])
		check(miss_bold_cp < 0, "Ink.font(1) covers all %s glyphs%s" % [
			code, "" if miss_bold_cp < 0 else " (U+%04X in %s)" % [miss_bold_cp, miss_bold_key]
		])
		check(miss_head_cp < 0, "Ink.font(2) covers all %s page headings%s" % [
			code, "" if miss_head_cp < 0 else " (U+%04X in %s)" % [miss_head_cp, miss_head_key]
		])
	return true


func _test_catalog_and_sim_localization() -> bool:
	var baseline_fish_meta: Array = []
	L10n.apply("id")
	for row_item: Variant in Catalog.FISH:
		var row: Array = row_item
		baseline_fish_meta.append([int(row[1]), int(row[2]), int(row[3]), float(row[4])])

	for code: String in EXPECTED_LOCALES:
		L10n.apply(code)
		var tbl: Dictionary = _tables.get(code, {})
		var tier_ok: bool = Catalog.TIER.size() == 6
		for i: int in Catalog.TIER.size():
			tier_ok = tier_ok and Catalog.TIER[i] == str(tbl.get("sim.tier.%d" % i, ""))
		check(tier_ok, "Catalog.TIER localized for " + code)

		var color_ok: bool = Catalog.COLORS.size() == 6
		for i: int in Catalog.COLORS.size():
			color_ok = color_ok and Catalog.COLORS[i] == str(tbl.get("sim.color.%d" % i, ""))
		check(color_ok, "Catalog.COLORS localized for " + code)

		var up_ok: bool = Catalog.UPGRADES.size() == 14
		for up_key: String in Catalog.UPGRADES:
			var info: Array = Catalog.UPGRADES[up_key]
			up_ok = up_ok and str(info[0]) == str(tbl.get("sim.upgrade.%s.title" % up_key, ""))
			up_ok = up_ok and str(info[1]) == str(tbl.get("sim.upgrade.%s.desc" % up_key, ""))
		check(up_ok, "Catalog.UPGRADES localized for " + code)

		var rarity_ok: bool = Catalog.RARITY.size() == 6
		for i: int in Catalog.RARITY.size():
			rarity_ok = rarity_ok and Catalog.RARITY[i] == str(tbl.get("sim.rarity.%d" % i, ""))
		check(rarity_ok, "Catalog.RARITY localized for " + code)

		var fish_ok: bool = Catalog.FISH.size() == baseline_fish_meta.size()
		for i: int in Catalog.FISH.size():
			var row: Array = Catalog.FISH[i]
			var meta: Array = baseline_fish_meta[i]
			fish_ok = fish_ok and str(row[0]) == str(tbl.get("sim.fish.%d" % i, ""))
			fish_ok = fish_ok and int(row[1]) == int(meta[0]) and int(row[2]) == int(meta[1]) and int(row[3]) == int(meta[2]) and is_equal_approx(float(row[4]), float(meta[3]))
		check(fish_ok, "Catalog.FISH localized with invariant numeric stats for " + code)

		var radio_ok: bool = Catalog.RADIO.size() == 7
		for i: int in Catalog.RADIO.size():
			radio_ok = radio_ok and Catalog.RADIO[i] == str(tbl.get("sim.radio.%d" % i, ""))
		check(radio_ok, "Catalog.RADIO localized for " + code)

		var jobs_ok: bool = Catalog.JOBS.size() == 3
		for i: int in Catalog.JOBS.size():
			jobs_ok = jobs_ok and Catalog.JOBS[i] == str(tbl.get("sim.job.%d" % i, ""))
		check(jobs_ok, "Catalog.JOBS localized for " + code)

		var badges_ok: bool = Catalog.BADGES.size() == 7
		for bid: String in Catalog.BADGES:
			badges_ok = badges_ok and Catalog.BADGES[bid] == str(tbl.get("sim.badge." + bid, ""))
		check(badges_ok, "Catalog.BADGES localized for " + code)

		var biomes_ok: bool = OceanChart.BIOMES.size() == 7
		for i: int in OceanChart.BIOMES.size():
			biomes_ok = biomes_ok and OceanChart.BIOMES[i] == str(tbl.get("sim.biome.%d" % i, ""))
		check(biomes_ok, "OceanChart.BIOMES localized for " + code)

		var items_ok: bool = OceanChart.ITEMS.size() == 16
		for kind: String in OceanChart.ITEMS:
			items_ok = items_ok and OceanChart.ITEMS[kind] == str(tbl.get("sim.item." + kind, ""))
		check(items_ok, "OceanChart.ITEMS localized for " + code)

		var weather_ok: bool = MarineWeather.LABELS.size() == 8 and MarineWeather.MESSAGES.size() == 5
		for i: int in MarineWeather.LABELS.size():
			weather_ok = weather_ok and MarineWeather.LABELS[i] == str(tbl.get("sim.weather.%d" % i, ""))
		for i: int in MarineWeather.MESSAGES.size():
			weather_ok = weather_ok and MarineWeather.MESSAGES[i] == str(tbl.get("sim.signal.%d" % i, ""))
		check(weather_ok, "MarineWeather.LABELS and MESSAGES localized for " + code)

	# Verify dynamic re-localization after switching back (no stale cache) & Voyage structured log.
	var probe_v := Voyage.new(77, false)
	var depart_entry: String = str(probe_v.d.log[0])
	var legacy_entry: String = "H1   16:24    Berangkat dari Laut Tropis."
	L10n.apply("id")
	var id_tier0: String = Catalog.TIER[0]
	var id_log: String = Voyage.journal_text(depart_entry)
	L10n.apply("en")
	var en_tier0: String = Catalog.TIER[0]
	var en_log: String = Voyage.journal_text(depart_entry)
	L10n.apply("ja")
	var ja_tier0: String = Catalog.TIER[0]
	var ja_log: String = Voyage.journal_text(depart_entry)
	check(id_tier0 != en_tier0 and en_tier0 != ja_tier0, "Catalog cache switches cleanly across locales")
	check(id_log != en_log and en_log != ja_log, "structured Voyage log localizes dynamically")
	check(Voyage.journal_text(legacy_entry) == legacy_entry, "legacy plain-text Voyage log preserved verbatim")
	return true


func _test_settings_and_save_compat(base_dir: String) -> bool:
	# 1. Default prefs.language is 'auto' and all choices round-trip.
	var store := SlotStore.new(base_dir.path_join("prefs-roundtrip"))
	var defaults: Dictionary = store.settings()
	check(defaults.get("language") is String and str(defaults.get("language")) == "auto", "default prefs.language is 'auto'")
	for choice: String in L10n.choices():
		var next_p: Dictionary = store.settings()
		next_p["language"] = choice
		check(store.write_settings(next_p) and str(store.settings().get("language")) == choice, "prefs.language round-trip: " + choice)

	# 2. v1 pre-language preferences.json (no 'language' key) preserves old fields and defaults language='auto'.
	var v1_store := SlotStore.new(base_dir.path_join("v1-compat"))
	var v1_prefs_path: String = v1_store.folder.path_join("preferences.json")
	var v1_prefs_raw: String = JSON.stringify({
		"volume": 0.42, "quality": 2, "orientation": 1, "music": 4,
		"comfort": false, "vibration": false, "touch": true
	})
	check(write_raw(v1_prefs_path, v1_prefs_raw), "write v1 pre-language preferences.json")
	var v1_prefs_bytes: PackedByteArray = FileAccess.get_file_as_bytes(v1_prefs_path)
	var loaded_v1: Dictionary = v1_store.settings()
	check(
		str(loaded_v1.get("language")) == "auto"
		and is_equal_approx(float(loaded_v1.get("volume", -1.0)), 0.42)
		and int(loaded_v1.get("quality", -1)) == 2
		and int(loaded_v1.get("orientation", -1)) == 1
		and int(loaded_v1.get("music", -1)) == 4
		and bool(loaded_v1.get("comfort", true)) == false
		and bool(loaded_v1.get("vibration", true)) == false
		and bool(loaded_v1.get("touch", false)) == true,
		"v1 pre-language preferences loads with language='auto' and preserves all settings"
	)
	check(FileAccess.get_file_as_bytes(v1_prefs_path) == v1_prefs_bytes, "reading v1 preferences does not rewrite file")

	# 3. v1 pre-language save slot (no 'language', no 'glass', legacy log) loads cleanly untouched.
	var legacy_voyage := Voyage.new(4123, false)
	var v1_slot: Dictionary = legacy_voyage.d.duplicate(true)
	v1_slot.erase("glass")
	v1_slot["wipers"] = true
	v1_slot["cash"] = 24500
	v1_slot["parts"] = 5
	v1_slot["xp"] = 180
	v1_slot["fish"] = 2
	v1_slot["records"] = {"0": {"n": 2, "kg": 1.8}}
	v1_slot["log"] = ["H1   16:24    Berangkat dari Laut Tropis."]
	var v1_slot_path: String = v1_store.path_for(1)
	check(write_raw(v1_slot_path, JSON.stringify(v1_slot)), "write v1 pre-language voyage slot")
	var v1_slot_bytes: PackedByteArray = FileAccess.get_file_as_bytes(v1_slot_path)
	var read_v1_slot: Dictionary = v1_store.read(1)
	check(
		not read_v1_slot.is_empty()
		and not read_v1_slot.has("language")
		and int(read_v1_slot.get("cash", 0)) == 24500
		and int(read_v1_slot.get("parts", 0)) == 5
		and bool(read_v1_slot.get("glass", false)) == true,
		"v1 pre-language voyage slot loads intact without language field"
	)
	check(FileAccess.get_file_as_bytes(v1_slot_path) == v1_slot_bytes, "reading v1 voyage slot does not rewrite file")

	# 4. Malformed language rejection and recovery.
	var mal_store := SlotStore.new(base_dir.path_join("malformed-lang"))
	var p_bak: Dictionary = SlotStore.PREFS.duplicate()
	p_bak["volume"] = 0.35
	p_bak["quality"] = 1
	p_bak["language"] = "es"
	var p_pri: Dictionary = SlotStore.PREFS.duplicate()
	p_pri["volume"] = 0.55
	p_pri["quality"] = 2
	p_pri["language"] = "ja"
	check(mal_store.write_settings(p_bak) and mal_store.write_settings(p_pri), "seed valid preferences primary and backup")
	for bad_val: Variant in ["fr", "pt-BR", "ID", "", "xx_YY", 42, true, null, [], {}]:
		var bad_prefs: Dictionary = p_pri.duplicate()
		bad_prefs["language"] = bad_val
		check(not mal_store.write_settings(bad_prefs), "write_settings rejects malformed language: " + str(bad_val))
	check(str(mal_store.settings().get("language")) == "ja" and is_equal_approx(float(mal_store.settings().get("volume", 0.0)), 0.55),
		"valid preferences intact after rejected malformed language writes")

	var mal_path: String = mal_store.folder.path_join("preferences.json")
	check(write_raw(mal_path, JSON.stringify({"volume": 0.66, "quality": 0, "language": "xx_YY"})), "write unknown language string with valid sibling keys")
	var partial_loaded: Dictionary = mal_store.settings()
	check(
		str(partial_loaded.get("language")) == "auto"
		and is_equal_approx(float(partial_loaded.get("volume", 0.0)), 0.66)
		and int(partial_loaded.get("quality", -1)) == 0,
		"unknown language string falls back to 'auto' while keeping valid sibling prefs"
	)
	check(write_raw(mal_path, JSON.stringify({"language": "xx_YY"})), "write sole unknown language key")
	check(str(mal_store.settings().get("language")) == "es", "sole invalid language falls back to valid .bak")
	check(write_raw(mal_path, JSON.stringify({"volume": 0.66, "language": 999})), "write wrong-type language")
	check(str(mal_store.settings().get("language")) == "es", "wrong-type language falls back to valid .bak")
	remove_if_exists(mal_path + ".bak")
	check(str(mal_store.settings().get("language")) == "auto", "wrong-type language without .bak falls back to default 'auto'")
	check(write_raw(mal_path, "{"), "write corrupt preferences.json")
	check(str(mal_store.settings().get("language")) == "auto", "corrupt preferences.json without .bak falls back to 'auto'")

	# 5. Newer file guard (preferences primary, preferences .bak, and voyage slot).
	var guard_store := SlotStore.new(base_dir.path_join("newer-guard"))
	var g_prefs_path: String = guard_store.folder.path_join("preferences.json")
	var newer_prefs_raw: String = JSON.stringify({"version": 999, "language": "ja", "volume": 0.5})
	check(write_raw(g_prefs_path, newer_prefs_raw), "write newer preferences.json")
	check(str(guard_store.settings().get("language")) == "auto", "newer preferences.json refused and returns default 'auto'")
	check(not guard_store.write_settings(p_pri), "write_settings refuses to overwrite newer preferences.json")
	check(FileAccess.get_file_as_string(g_prefs_path) == newer_prefs_raw, "newer preferences.json preserved intact")

	var valid_pri_raw: String = JSON.stringify(p_pri)
	check(write_raw(g_prefs_path, valid_pri_raw) and write_raw(g_prefs_path + ".bak", newer_prefs_raw),
		"write valid preferences primary with newer .bak")
	check(str(guard_store.settings().get("language")) == "auto", "newer preferences .bak blocks read")
	check(not guard_store.write_settings(p_bak), "newer preferences .bak blocks write")
	check(FileAccess.get_file_as_string(g_prefs_path) == valid_pri_raw and FileAccess.get_file_as_string(g_prefs_path + ".bak") == newer_prefs_raw,
		"newer preferences .bak and primary preserved intact")

	var newer_slot_path: String = guard_store.path_for(2)
	var newer_slot_raw: String = JSON.stringify({"version": 999})
	check(write_raw(newer_slot_path, newer_slot_raw), "write newer voyage slot")
	for check_loc: String in ["en", "ja"]:
		L10n.apply(check_loc)
		var blocked_read: Dictionary = guard_store.read(2)
		check(blocked_read.is_empty() and guard_store.message == L10n.t("app.save.newer_version"),
			"newer voyage slot refused with localized message in " + check_loc)
	check(not guard_store.write(2, Voyage.new(5).d) and FileAccess.get_file_as_string(newer_slot_path) == newer_slot_raw,
		"newer voyage slot never overwritten")
	return true


func _mount_scene(store_dir: String) -> void:
	if is_instance_valid(app):
		app.queue_free()
		app = null
		await frames(3)
	var scene: PackedScene = load("res://main.tscn") as PackedScene
	app = scene.instantiate()
	app.saves = SlotStore.new(store_dir)
	root.add_child(app)
	await frames(4)


func _find_heading_label(ui: DeckUI) -> Label:
	if not is_instance_valid(ui.holder):
		return null
	for child: Node in ui.holder.get_children():
		if child is Panel:
			for pchild: Node in child.get_children():
				if pchild is Label:
					return pchild as Label
	return null


func _find_panel_shell(ui: DeckUI) -> Panel:
	if not is_instance_valid(ui.holder):
		return null
	for child: Node in ui.holder.get_children():
		if child is Panel:
			return child as Panel
	return null


func _verify_menu_page(code: String, wh: Vector2i, safe_areas: Rect2, page_name: String) -> void:
	var ui: DeckUI = app.ui
	var tag: String = "%s@%dx%d/%s" % [code, wh.x, wh.y, page_name]
	var focus: Control = root.gui_get_focus_owner()
	var focus_ok: bool = focus != null and focus is DeckButton and focus.is_visible_in_tree() and not (focus as DeckButton).disabled
	check(focus_ok, tag + " has valid visible enabled focus")

	if page_name != "title":
		var shell: Panel = _find_panel_shell(ui)
		var heading: Label = _find_heading_label(ui)
		var back_btn: DeckButton = find_button(ui, "back")
		var expected_heading: String = DeckUI._heading(page_name)
		check(heading != null and heading.text == expected_heading and not _has_raw_key(heading.text) and not _has_unformatted_placeholder(heading.text),
			tag + " heading rendered and localized")
		if shell != null and heading != null:
			check(shell.get_global_rect().grow(1.5).encloses(heading.get_global_rect()), tag + " heading inside panel")
		if heading != null and back_btn != null:
			check(not heading.get_global_rect().grow(-0.5).intersects(back_btn.get_global_rect()), tag + " heading clears back button")
	else:
		for tid: String in ["new", "continue", "credit"]:
			var tb: DeckButton = find_button(ui, tid)
			check(tb != null and tb.title == DeckUI._heading(tid), tag + " title button localized: " + tid)

	if page_name == "language":
		check(ui.buttons.size() == EXPECTED_LOCALES.size() + 2, tag + " shows back + auto + 8 locales")
		var active_btn: DeckButton = find_button(ui, "language:" + code)
		check(active_btn != null and active_btn.gold and active_btn.badge == L10n.t("menu.active"), tag + " marks active locale")

	var notes_ok: bool = true
	var bad_note: String = ""
	if is_instance_valid(ui.list):
		for child: Node in ui.list.get_children():
			if child is Label:
				var txt: String = (child as Label).text
				if txt.is_empty() or _has_raw_key(txt) or _has_unformatted_placeholder(txt):
					notes_ok = false
					if bad_note.is_empty():
						bad_note = txt
	check(notes_ok, tag + " labels clean" + ("" if bad_note.is_empty() else " (" + bad_note + ")"))

	var btn_text_ok: bool = true
	var btn_a11y_ok: bool = true
	var btn_focus_mode_ok: bool = true
	var btn_touch_ok: bool = true
	var btn_fit_ok: bool = true
	var btn_bounds_ok: bool = true
	var btn_overlap_ok: bool = true
	var detail: String = ""
	var has_scroll: bool = is_instance_valid(ui.scroll)
	var scroll_rect: Rect2 = ui.scroll.get_global_rect() if has_scroll else Rect2()

	for i: int in ui.buttons.size():
		var b: DeckButton = ui.buttons[i]
		var r: Rect2 = b.get_global_rect()
		if b.accessibility_name.is_empty() or _has_raw_key(b.accessibility_name):
			btn_a11y_ok = false
			if detail.is_empty():
				detail = "a11y:" + b.key
		for part: String in [b.title, b.subtitle, b.badge]:
			if _has_raw_key(part) or _has_unformatted_placeholder(part):
				btn_text_ok = false
				if detail.is_empty():
					detail = "text:%s=%s" % [b.key, part]
		var want_mode: Control.FocusMode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
		if b.focus_mode != want_mode:
			btn_focus_mode_ok = false
		if r.size.x < 44.0 or r.size.y < 44.0:
			btn_touch_ok = false
			if detail.is_empty():
				detail = "small:%s=%s" % [b.key, str(r.size)]
		if b._measured_w > 0.0 and r.size.y + 1.5 < b._needed_h:
			btn_fit_ok = false
			if detail.is_empty():
				detail = "height:%s h=%.1f need=%.1f" % [b.key, r.size.y, b._needed_h]
		if has_scroll and ui.scroll.is_ancestor_of(b):
			if r.position.x < scroll_rect.position.x - 1.0 or r.end.x > scroll_rect.end.x + 1.0:
				btn_bounds_ok = false
				if detail.is_empty():
					detail = "wide:" + b.key
		elif not safe_areas.grow(2.0).encloses(r):
			btn_bounds_ok = false
			if detail.is_empty():
				detail = "outside:%s=%s" % [b.key, str(r)]
		for j: int in range(i + 1, ui.buttons.size()):
			var other: DeckButton = ui.buttons[j]
			if r.grow(-1.0).intersects(other.get_global_rect()):
				btn_overlap_ok = false
				if detail.is_empty():
					detail = "overlap:%s/%s" % [b.key, other.key]
	check(btn_text_ok and btn_a11y_ok and btn_focus_mode_ok, tag + " buttons localized/accessible/focusable" + ("" if detail.is_empty() else " (" + detail + ")"))
	check(btn_touch_ok and btn_fit_ok and btn_bounds_ok and btn_overlap_ok, tag + " buttons touch-safe/fit/bounds/non-overlap" + ("" if detail.is_empty() else " (" + detail + ")"))


func _verify_hud_view(code: String, wh: Vector2i, view: Dictionary) -> void:
	var tag: String = "hud-%s@%dx%d" % [code, wh.x, wh.y]
	var safe_box: Rect2 = view["safe"]
	var outer: Rect2 = safe_box.grow(1.5)
	var items: Array = []
	var buttons: Array = view["buttons"]
	for btn_item: Variant in buttons:
		var btn: Dictionary = btn_item
		items.append({"name": "btn:" + str(btn["id"]), "rect": btn["rect"]})
	var bars: Array = view["bars"]
	for bar_item: Variant in bars:
		var bar: Dictionary = bar_item
		items.append({"name": "bar:" + str(bar["kind"]), "rect": bar["rect"]})
	for key: String in ["cbox", "account", "telemetry", "radar", "stick", "hints", "fish"]:
		var section: Dictionary = view[key]
		if not section.is_empty():
			items.append({"name": key, "rect": section["rect"]})

	var enclosed_ok: bool = true
	var overlap_ok: bool = true
	for i: int in items.size():
		var a: Dictionary = items[i]
		var ra: Rect2 = a["rect"]
		if not outer.encloses(ra):
			enclosed_ok = false
		for j: int in range(i + 1, items.size()):
			var b: Dictionary = items[j]
			var rb: Rect2 = b["rect"]
			if ra.grow(-0.5).intersects(rb):
				overlap_ok = false

	var text_ok: bool = true
	var l10n_ok: bool = true
	for bar_item: Variant in bars:
		var bar: Dictionary = bar_item
		var txt: String = str(bar["text"])
		var br: Rect2 = bar["rect"]
		if txt.is_empty() or _has_raw_key(txt) or _has_unformatted_placeholder(txt):
			l10n_ok = false
		var tw: float = Ink.font(1).get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(bar["fs"])).x
		if tw > br.size.x - 10.0:
			text_ok = false
	var cbox: Dictionary = view["cbox"]
	if not cbox.is_empty():
		var cr: Rect2 = cbox["rect"]
		var htxt: String = str(cbox["heading"])
		var wtxt: String = str(cbox["weather"])
		if _has_raw_key(htxt) or _has_raw_key(wtxt) or _has_unformatted_placeholder(htxt) or _has_unformatted_placeholder(wtxt):
			l10n_ok = false
		var cw: float = Ink.font(0).get_string_size(wtxt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(cbox["weather_fs"])).x
		if cw > cr.size.x - 10.0:
			text_ok = false
	var acc: Dictionary = view["account"]
	if not acc.is_empty():
		var ar: Rect2 = acc["rect"]
		var ttxt: String = str(acc["total"])
		var ltxt: String = str(acc["level"])
		if _has_raw_key(ttxt) or _has_raw_key(ltxt) or _has_unformatted_placeholder(ttxt) or _has_unformatted_placeholder(ltxt):
			l10n_ok = false
		var aw: float = Ink.font(1).get_string_size(ttxt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(acc["total_fs"])).x
		var lw: float = Ink.font(1).get_string_size(ltxt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15).x
		if aw + lw > ar.size.x - 36.0:
			text_ok = false
	var hints: Dictionary = view["hints"]
	if not hints.is_empty():
		var hr: Rect2 = hints["rect"]
		var hstr: String = str(hints["text"])
		if _has_raw_key(hstr) or _has_unformatted_placeholder(hstr):
			l10n_ok = false
		var hw: float = Ink.font(0).get_string_size(hstr, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(hints["fs"])).x
		if hw > hr.size.x - 16.0:
			text_ok = false

	check(enclosed_ok and overlap_ok, tag + " inside safe without overlaps")
	check(text_ok and l10n_ok, tag + " localized texts fit cleanly")


func _test_scene_ui_switching_and_layout(persist_dir: String, scratch_dir: String) -> bool:
	# 1. Boot real scene with v1 pre-language settings and v1 pre-language save.
	var v1_dir: String = scratch_dir.path_join("scene-v1")
	var v1_store := SlotStore.new(v1_dir)
	var v1_prefs_raw: String = JSON.stringify({
		"volume": 0.42, "quality": 2, "orientation": 1, "music": 3,
		"comfort": false, "vibration": false, "touch": false
	})
	check(write_raw(v1_store.folder.path_join("preferences.json"), v1_prefs_raw), "seed scene v1 preferences")
	var v1_v := Voyage.new(4123, false)
	var v1_data: Dictionary = v1_v.d.duplicate(true)
	v1_data.erase("glass")
	v1_data["wipers"] = true
	v1_data["cash"] = 23400
	v1_data["parts"] = 4
	v1_data["log"] = ["H1   16:24    Berangkat dari Laut Tropis."]
	check(write_raw(v1_store.path_for(1), JSON.stringify(v1_data)), "seed scene v1 save")

	await _mount_scene(v1_dir)
	var v1_prefs: Dictionary = app.prefs
	check(str(v1_prefs.get("language")) == "auto" and L10n.current == L10n.resolve("auto"),
		"scene boots v1 preferences with language='auto' and system locale")
	check(is_equal_approx(float(v1_prefs.get("volume", 0.0)), 0.42) and int(v1_prefs.get("quality", -1)) == 2,
		"scene preserves v1 preferences fields")
	await choose("continue")
	await choose("load:1")
	await physics_frames(6)
	var loaded_v: Voyage = app.voyage
	var loaded_b: Skiff = app.boat
	check(app.playing and int(loaded_v.d["cash"]) == 23400 and int(loaded_v.d["parts"]) == 4 and loaded_b.glass_up,
		"scene opens v1 pre-language save with progression and glass migration intact")

	# 2. Boot real scene with newer preferences.json guard.
	var newer_dir: String = scratch_dir.path_join("scene-newer-pref")
	var newer_path: String = newer_dir.path_join("preferences.json")
	var newer_raw: String = JSON.stringify({"version": 999, "language": "ja"})
	check(write_raw(newer_path, newer_raw), "seed scene newer preferences.json")
	await _mount_scene(newer_dir)
	app.pressed("language:es")
	await frames(3)
	check(FileAccess.get_file_as_string(newer_path) == newer_raw, "UI language switch never overwrites newer preferences.json")
	var newer_hud: WheelHUD = app.hud
	check(newer_hud.toast == L10n.t("app.settings.save_failed"), "newer preferences guard surfaces save_failed notice")

	# 3. Real scene UI switching without restart + progression preservation in persist_dir.
	_clean_store_dir(persist_dir)
	await _mount_scene(persist_dir)
	var ui: DeckUI = app.ui
	var saves: SlotStore = app.saves
	check(app.page == "title" and str(app.prefs.get("language")) == "auto" and L10n.current == L10n.resolve("auto"),
		"fresh scene boots title with 'auto'")

	await choose("settings")
	check(app.page == "settings", "open settings from title")
	var lang_entry_btn: DeckButton = find_button(ui, "language")
	check(
		lang_entry_btn != null
		and lang_entry_btn.title == L10n.t("menu.settings.language")
		and lang_entry_btn.badge == L10n.t("lang.auto")
		and lang_entry_btn.subtitle.contains(L10n.native_name(L10n.current)),
		"settings language row shows auto badge and detected native name"
	)

	await choose("language")
	check(app.page == "language", "open language page from settings")
	var auto_btn: DeckButton = find_button(ui, "language:auto")
	check(auto_btn != null and auto_btn.gold and auto_btn.badge == L10n.t("menu.active"), "language:auto initially active")

	await choose("language:en")
	await frames(2)
	check(str(app.prefs.get("language")) == "en" and L10n.current == "en" and TranslationServer.get_locale() == "en",
		"choose('language:en') switches locale immediately")
	check(ui.live_focus() == "language:en", "live language switch preserves focus")
	check(str(saves.settings().get("language")) == "en", "language:en persisted to preferences.json")
	var en_heading: Label = _find_heading_label(ui)
	check(en_heading != null and en_heading.text == str((_tables["en"] as Dictionary)["menu.page.language"]),
		"language heading updates live to English")

	await choose("language:id")
	await frames(2)
	check(str(app.prefs.get("language")) == "id" and L10n.current == "id" and ui.live_focus() == "language:id",
		"choose('language:id') switches live to Indonesian")
	var id_heading: Label = _find_heading_label(ui)
	check(id_heading != null and id_heading.text == str((_tables["id"] as Dictionary)["menu.page.language"]),
		"language heading updates live to Indonesian")

	# Malformed action rejected without mutating state or disk.
	app.pressed("language:fr")
	app.pressed("language:xx_bad")
	await frames(2)
	check(str(app.prefs.get("language")) == "id" and L10n.current == "id" and str(saves.settings().get("language")) == "id",
		"unsupported language:<code> actions ignored")

	# Back navigation reflects new locale live across settings and title.
	await tap_key(KEY_ESCAPE)
	await frames(2)
	check(app.page == "settings", "back from language returns to settings")
	var pickup_btn: DeckButton = find_button(ui, "pref:auto_pickup")
	check(pickup_btn != null and pickup_btn.title == str((_tables["id"] as Dictionary)["menu.settings.auto_pickup"]),
		"settings menu reflects updated locale live")
	await tap_key(KEY_ESCAPE)
	await frames(2)
	check(app.page == "title", "back from settings returns to title")
	var title_new_btn: DeckButton = find_button(ui, "new")
	check(title_new_btn != null and title_new_btn.title == str((_tables["id"] as Dictionary)["menu.page.new"]),
		"title screen reflects updated locale live")

	# Start Survival Slot 1 and build concrete state/progression.
	await choose("new")
	await choose("mode:survival")
	await choose("start:1")
	await physics_frames(8)
	var v: Voyage = app.voyage
	var b: Skiff = app.boat
	check(app.playing and v.slot == 1 and not bool(v.d["creative"]), "survival slot 1 started")
	check(v.salvage({"id": "start", "kind": "crate"}), "salvaged starter crate")
	app.world.remove("start")
	check(v.upgrade("engine", false) and v.rank("engine") == 1, "installed engine upgrade")
	v.d["records"]["0"] = {"n": 1, "kg": 1.75}
	(v.d["catch"] as Array).append(0)
	v.d["fish"] = 1
	v.award("first")

	await tap_key(KEY_ESCAPE)
	await frames(2)
	check(paused and app.page == "pause", "paused via Escape before language switch")
	v.d["metres"] = 420.5
	check(app.save_game(false), "saved slot 1 before live language sweep")

	var snap_json: String = JSON.stringify(v.d, "", true, true)
	var snap_pose: Transform3D = b.transform
	var snap_sky: float = v.sky.time
	var snap_elapsed: float = v.field.elapsed

	await choose("settings")
	await choose("language")
	for code: String in EXPECTED_LOCALES:
		app.pressed("language:" + code)
		await frames(2)
		check(str(app.prefs.get("language")) == code and L10n.current == code and TranslationServer.get_locale() == code,
			"in-voyage app.pressed('language:%s') applies live" % code)
	await choose("language:ja")
	await frames(2)
	check(paused and app.page == "language", "still paused on language page after live switches")
	check(is_same(app.voyage, v) and is_same(app.boat, b) and app.playing and v.slot == 1,
		"in-voyage language switching requires no restart")
	check(JSON.stringify(v.d, "", true, true) == snap_json, "voyage progression dictionary completely unaffected by language switching")
	check(b.transform.is_equal_approx(snap_pose) and is_equal_approx(v.sky.time, snap_sky) and is_equal_approx(v.field.elapsed, snap_elapsed),
		"boat pose, weather clock, and wave phase completely unaffected by language switching")
	var disk_slot1: Dictionary = saves.read(1)
	check(not disk_slot1.is_empty() and not disk_slot1.has("language"), "slot save file stays separate from device language preference")

	# 4. Layout, rendered labels, focus, gamepad navigation, touch-safe & HUD sweep at 3 viewports x 8 locales.
	var saved_d: Dictionary = v.d.duplicate(true)
	var saved_touch: bool = bool(app.prefs.get("touch", false))
	var saved_music: int = int(app.prefs.get("music", 0))
	var saved_engine: bool = b.engine
	var saved_override: int = v.sky.override_state
	var saved_state: int = v.sky.state
	var saved_upcoming: int = v.sky.upcoming
	var saved_region: int = v.sky.region
	var saved_event: String = v.sky.event
	var saved_rogue_time: float = v.field.rogue_time

	ui.picked_upgrade = "engine"
	app.partner = {"kind": "merchant", "id": "qa_merchant"}
	v.d["records"]["27"] = {"n": 2, "kg": 0.21}

	for wh: Vector2i in VIEWPORTS:
		root.size = wh
		await process_frame
		app._fit_view()
		await process_frame
		var safe_areas: Rect2 = app.safe_rect()
		var touch_view: bool = wh.x < 1000
		for code: String in EXPECTED_LOCALES:
			app.prefs["language"] = code
			L10n.apply(code)
			for page_name: String in MENU_CASES:
				if page_name == "save_fail":
					app.save_failed_action = "leave"
					app.save_failed_reason = L10n.t("app.save.corrupt")
				ui.show_page(page_name, false)
				await frames(4)
				_verify_menu_page(code, wh, safe_areas, page_name)
				if page_name == "language":
					var focus_before: Control = root.gui_get_focus_owner()
					await tap_pad(JOY_BUTTON_DPAD_DOWN, 0)
					var focus_after: Control = root.gui_get_focus_owner()
					check(focus_before != null and focus_after != null and focus_after != focus_before and focus_after is DeckButton,
						"gamepad D-pad moves focus on language menu in %s@%dx%d" % [code, wh.x, wh.y])
				if page_name == "save_fail":
					app._clear_save_failure()

			# Active HUD layout check for this locale and viewport.
			ui.show_page("", false)
			app.prefs["touch"] = touch_view
			app.prefs["music"] = 5
			(v.d["gear"] as Dictionary)["radar"] = 1
			v.d["water"] = 42.0
			v.d["food"] = 18.0
			v.d["fuel"] = 50.0
			v.d["motor"] = 100.0
			v.sky.override_state = -1
			v.sky.state = 6
			v.sky.upcoming = 6
			v.sky.region = 6
			v.sky.event = ""
			v.field.trigger_rogue(Vector2(b.position.x, b.position.z), Vector2.DOWN)
			b.engine = false
			v.pilot = false
			v.fishing = ""
			app.world.nearest = {"id": "start", "kind": "crate"}
			app.hud.tell(L10n.t("app.voyage.first_crate"))
			var hud_view: Dictionary = app.hud.compute_layout()
			_verify_hud_view(code, wh, hud_view)
			# Re-pause immediately before any awaited frame so simulation/autosave stays frozen.
			ui.show_page("pause", false)

	# Restore clean Slot 1 state and persist language='ja' for reload process verification.
	root.size = Vector2i(1280, 720)
	await process_frame
	app._fit_view()
	await process_frame
	v.d = saved_d.duplicate(true)
	app.world.used = v.d["used"]
	app.prefs["touch"] = saved_touch
	app.prefs["music"] = saved_music
	b.engine = saved_engine
	v.sky.override_state = saved_override
	v.sky.state = saved_state
	v.sky.upcoming = saved_upcoming
	v.sky.region = saved_region
	v.sky.event = saved_event
	v.field.rogue_time = saved_rogue_time
	app.world.nearest = {}
	app.hud.toast = ""
	app.hud.toast_time = 0.0
	ui.show_page("language", false)
	await frames(3)
	app.pressed("language:ja")
	await frames(2)
	check(app.save_game(false), "save clean slot 1 for reload process")
	check(str(saves.settings().get("language")) == "ja", "persisted language='ja' ready for reload process")
	return true


func _run_reload_suite(persist_dir: String) -> bool:
	# Fresh Godot process verifying persistence of language and voyage state across restart.
	_tables.clear()
	for code: String in EXPECTED_LOCALES:
		_tables[code] = _load_json_table(code)
	var ja_tbl: Dictionary = _tables.get("ja", {})
	var pt_tbl: Dictionary = _tables.get("pt_BR", {})
	check(not ja_tbl.is_empty() and not pt_tbl.is_empty(), "reload process loaded locale tables")
	if ja_tbl.is_empty() or pt_tbl.is_empty():
		return false

	check(FileAccess.file_exists(persist_dir.path_join("preferences.json")), "persisted preferences.json exists on reload")
	await _mount_scene(persist_dir)
	var ui: DeckUI = app.ui
	var saves: SlotStore = app.saves
	check(str(app.prefs.get("language")) == "ja", "reloaded process restored prefs.language='ja'")
	check(L10n.current == "ja" and TranslationServer.get_locale() == "ja", "reloaded process booted directly into Japanese")
	check(app.page == "title", "reloaded process booted title")

	for tid: String in ["new", "continue", "credit"]:
		var btn: DeckButton = find_button(ui, tid)
		check(btn != null and btn.title == str(ja_tbl["menu.page." + tid]), "reloaded title button in Japanese: " + tid)

	await choose("settings")
	await choose("language")
	var ja_btn: DeckButton = find_button(ui, "language:ja")
	check(ja_btn != null and ja_btn.gold and ja_btn.badge == str(ja_tbl["menu.active"]), "reloaded language page marks ja active")
	await tap_key(KEY_ESCAPE)
	await tap_key(KEY_ESCAPE)
	check(app.page == "title", "returned to title on reload")

	await choose("continue")
	await choose("load:1")
	await physics_frames(6)
	var v: Voyage = app.voyage
	check(app.playing and v.slot == 1, "reloaded slot 1 entered")
	check(
		int(v.d["fish"]) == 1
		and v.rank("engine") == 1
		and (v.d["used"] as Dictionary).has("start")
		and (v.d["awards"] as Dictionary).has("first")
		and is_equal_approx(float(v.d["metres"]), 420.5),
		"reloaded slot 1 progression completely intact"
	)
	check(not saves.read(1).has("language"), "reloaded slot 1 file stays language-free")

	# Verify structured log renders in Japanese on reload.
	var log_arr: Array = v.d["log"]
	check(not log_arr.is_empty(), "reloaded slot 1 has log entries")
	if not log_arr.is_empty():
		var ja_entry: String = Voyage.journal_text(str(log_arr[0]))
		check(not ja_entry.is_empty() and not _has_raw_key(ja_entry) and not _has_unformatted_placeholder(ja_entry),
			"reloaded structured log renders cleanly in Japanese")

	# Switch live in new process to pt_BR then back to auto without restart.
	await tap_key(KEY_ESCAPE)
	await choose("settings")
	await choose("language")
	await choose("language:pt_BR")
	await frames(2)
	check(str(app.prefs.get("language")) == "pt_BR" and L10n.current == "pt_BR" and TranslationServer.get_locale() == "pt_BR",
		"reloaded process switches live to pt_BR")
	check(str(saves.settings().get("language")) == "pt_BR", "pt_BR persisted from reloaded process")
	var pt_heading: Label = _find_heading_label(ui)
	check(pt_heading != null and pt_heading.text == str(pt_tbl["menu.page.language"]), "heading updated live to pt_BR")

	await choose("language:auto")
	await frames(2)
	var auto_resolved: String = L10n.resolve("auto")
	check(str(app.prefs.get("language")) == "auto" and L10n.current == auto_resolved and TranslationServer.get_locale() == auto_resolved,
		"reloaded process switches back to 'auto' live")
	check(str(saves.settings().get("language")) == "auto", "'auto' persisted cleanly")
	return true
