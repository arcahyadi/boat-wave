class_name L10n
extends RefCounted

const CODES: Array[String] = ["id", "en", "ms", "pt_BR", "es", "ja", "zh_CN", "ko"]
const _I18N_DIR := "res://i18n"

static var current: String = "id"
static var _loaded: bool = false
static var _applied: bool = false
static var _en_fallback: Dictionary[String, String] = {}


static func choices() -> Array[String]:
	var out: Array[String] = ["auto"]
	out.append_array(CODES)
	return out


static func resolve(code: String) -> String:
	var cleaned: String = code.strip_edges().to_lower()
	if cleaned == "auto":
		return _resolve_locale(OS.get_locale())
	return _resolve_locale(code)


static func apply(choice: String) -> void:
	_ensure_loaded()
	current = resolve(choice)
	_applied = true
	TranslationServer.set_locale(current)


static func t(key: String) -> String:
	_ensure_loaded()
	if not _applied:
		_applied = true
		TranslationServer.set_locale(current)
	var msg := StringName(key)
	var translated := String(TranslationServer.translate(msg))
	if translated != key:
		return translated
	if current != "en" and _en_fallback.has(key):
		var active_translation: Translation = TranslationServer.get_translation_object(current)
		if active_translation == null or active_translation.get_message(msg) == &"":
			return _en_fallback[key]
	return key


static func native_name(code: String) -> String:
	match code:
		"auto":
			var label: String = t("lang.auto")
			return "Auto" if label.is_empty() or label == "lang.auto" else label
		"id":
			return "Bahasa Indonesia"
		"en":
			return "English"
		"ms":
			return "Bahasa Melayu"
		"pt_BR":
			return "Português (Brasil)"
		"es":
			return "Español"
		"ja":
			return "日本語"
		"zh_CN":
			return "简体中文"
		"ko":
			return "한국어"
		_:
			return code


static func _resolve_locale(raw: String) -> String:
	var cleaned: String = raw.strip_edges()
	if cleaned.is_empty():
		return "en"
	var dot_idx: int = cleaned.find(".")
	if dot_idx >= 0:
		cleaned = cleaned.substr(0, dot_idx)
	var at_idx: int = cleaned.find("@")
	if at_idx >= 0:
		cleaned = cleaned.substr(0, at_idx)
	var parts: PackedStringArray = cleaned.replace("-", "_").to_lower().split("_", false)
	if parts.is_empty():
		return "en"
	match parts[0]:
		"id", "in":
			return "id"
		"en":
			return "en"
		"ms":
			return "ms"
		"pt":
			return "pt_BR"
		"es":
			return "es"
		"ja":
			return "ja"
		"zh":
			return "zh_CN"
		"ko":
			return "ko"
		_:
			return "en"


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for code: String in CODES:
		var translation: Translation = _load_translation(code)
		if translation != null:
			TranslationServer.add_translation(translation)


static func _load_translation(code: String) -> Translation:
	var path: String = "%s/%s.json" % [_I18N_DIR, code]
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	var json_res: JSON = res as JSON
	if json_res == null:
		return null
	var data: Variant = json_res.data
	if not (data is Dictionary):
		return null
	var table: Dictionary = data
	var translation := Translation.new()
	translation.locale = code
	for raw_key: Variant in table.keys():
		if not (raw_key is String):
			continue
		var raw_val: Variant = table[raw_key]
		if not (raw_val is String):
			continue
		var k: String = raw_key
		var v: String = raw_val
		if k.is_empty() or v.is_empty():
			continue
		translation.add_message(StringName(k), StringName(v))
		if code == "en":
			_en_fallback[k] = v
	if translation.get_message_count() == 0:
		return null
	return translation
