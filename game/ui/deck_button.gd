class_name DeckButton
extends Button

const BRK_FLAGS: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE

var title := ""
var subtitle := ""
var badge := ""
var glyph := ""
var gold := false
var tint := Ink.MINT
var menu := false
var caution := false
var key := ""

var _measured_w := -1.0
var _measured_menu := false
var _left := 17.0
var _text_w := 40.0
var _title_fs := 17
var _title_multi := false
var _title_h := 0.0
var _sub_fs := 14
var _sub_multi := false
var _sub_h := 0.0
var _badge_fs := 15
var _badge_multi := false
var _badge_w := 0.0
var _badge_h := 0.0
var _content_h := 0.0
var _needed_h := 51.0

func configure(command: String, label: String, sub := "", ico := "", right := "", main := false) -> void:
	name = "Choice_" + command.validate_node_name()
	key = command
	title = label
	subtitle = sub
	glyph = ico
	badge = right
	gold = main
	var parts: PackedStringArray = PackedStringArray()
	for part: String in [label, sub, right]:
		if not part.is_empty():
			parts.append(part)
	accessibility_name = " ".join(parts)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(48.0, 64.0 if sub != "" else 51.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flat = true
	_measured_w = -1.0
	for style: String in ["focus", "normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_sync_height()

func _base_height() -> float:
	if menu:
		return 54.0
	return 64.0 if not subtitle.is_empty() else 51.0

func _sync_height() -> void:
	if title.is_empty() and subtitle.is_empty() and badge.is_empty():
		return
	if size.x < 40.0:
		return
	if absf(size.x - _measured_w) < 0.5 and _measured_menu == menu:
		return
	_measure(size.x)
	if absf(custom_minimum_size.y - _needed_h) >= 1.0:
		custom_minimum_size.y = _needed_h
	queue_redraw()

func _measure(avail_w: float) -> void:
	_measured_w = avail_w
	_measured_menu = menu
	_left = 55.0 if not glyph.is_empty() else 17.0
	var right: float = avail_w - 16.0
	var font_bold: Font = Ink.font(1)
	var font_body: Font = Ink.font(0)
	_badge_fs = 15
	_badge_multi = false
	_badge_w = 0.0
	_badge_h = 0.0
	if not badge.is_empty():
		var badge_max_w: float = maxf(56.0, (right - _left) * 0.44)
		var raw_bw: float = font_bold.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _badge_fs).x
		while _badge_fs > 11 and raw_bw > badge_max_w:
			_badge_fs -= 1
			raw_bw = font_bold.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _badge_fs).x
		if raw_bw <= badge_max_w:
			_badge_w = raw_bw
			_badge_h = font_bold.get_height(_badge_fs)
		else:
			_badge_multi = true
			_badge_w = badge_max_w
			var b_sz: Vector2 = font_bold.get_multiline_string_size(badge, HORIZONTAL_ALIGNMENT_RIGHT, _badge_w, _badge_fs, 2, BRK_FLAGS)
			_badge_h = maxf(font_bold.get_height(_badge_fs), b_sz.y)
		right -= _badge_w + 10.0
	elif menu and not disabled:
		right -= 25.0
	_text_w = maxf(40.0, right - _left)
	var center: bool = glyph.is_empty() and badge.is_empty() and subtitle.is_empty()
	var title_align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	_title_fs = 21 if menu else 17
	_title_multi = false
	_title_h = 0.0
	if not title.is_empty():
		var min_single: int = 12 if menu else 13
		var raw_tw: float = font_bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _title_fs).x
		while _title_fs > min_single and raw_tw > _text_w:
			_title_fs -= 1
			raw_tw = font_bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _title_fs).x
		if raw_tw <= _text_w:
			_title_h = font_bold.get_height(_title_fs)
		else:
			_title_multi = true
			_title_fs = 15 if menu else 14
			var t_sz: Vector2 = font_bold.get_multiline_string_size(title, title_align, _text_w, _title_fs, 3, BRK_FLAGS)
			_title_h = maxf(font_bold.get_height(_title_fs), t_sz.y)
	_sub_fs = 14
	_sub_multi = false
	_sub_h = 0.0
	if not subtitle.is_empty():
		var raw_sw: float = font_body.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _sub_fs).x
		if raw_sw > _text_w:
			_sub_fs = 13
			raw_sw = font_body.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _sub_fs).x
		if raw_sw <= _text_w:
			_sub_h = font_body.get_height(_sub_fs)
		else:
			_sub_multi = true
			var s_sz: Vector2 = font_body.get_multiline_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, _text_w, _sub_fs, 4, BRK_FLAGS)
			_sub_h = maxf(font_body.get_height(_sub_fs), s_sz.y)
	var gap: float = 4.0 if (not title.is_empty() and not subtitle.is_empty()) else 0.0
	_content_h = _title_h + gap + _sub_h
	_needed_h = maxf(_base_height(), ceilf(maxf(_content_h, _badge_h) + 18.0))

func _draw() -> void:
	var hot := (is_hovered() or has_focus()) and not disabled
	var fill := Color("123443") if not menu else Color("071e2cdd")
	if hot:
		fill = Color("255464")
	if gold:
		fill = Ink.GOLD.lightened(.12 if hot else .0)
	if button_pressed:
		fill = fill.darkened(.15)
	var edge := Color("ffffff27") if not hot else (Ink.PAPER if gold else Ink.GOLD)
	var primary := Ink.NAVY if gold else (Ink.RED if caution else Ink.PAPER)
	var hint := Ink.NAVY if gold else tint
	var detail := Ink.NAVY.lightened(.09) if gold else Ink.DUST
	if disabled:
		primary = Ink.DUST
		hint = primary
		fill = Color("122e3bca")
	var box := Rect2(Vector2.ZERO, size)
	Ink.rect(self, box, fill, 8, edge, 2 if hot else 1)
	if not disabled and not button_pressed:
		draw_line(Vector2(10.0, 2.0), Vector2(size.x - 10.0, 2.0), Color(Ink.PAPER, .28 if gold else .075), 1.0)
	var mid := size.y * 0.5
	if not glyph.is_empty():
		Ink.icon(self, glyph, Vector2(29.0, mid), 24.0, primary if gold else hint)
	if title.is_empty() and subtitle.is_empty() and badge.is_empty():
		return
	if absf(size.x - _measured_w) >= 0.5 or _measured_menu != menu:
		_measure(size.x)
	var font_bold: Font = Ink.font(1)
	var font_body: Font = Ink.font(0)
	var right_edge: float = size.x - 16.0
	if not badge.is_empty():
		if _badge_multi:
			var by: float = (size.y - _badge_h) * 0.5 + font_bold.get_ascent(_badge_fs)
			draw_multiline_string(font_bold, Vector2(right_edge - _badge_w, by), badge, HORIZONTAL_ALIGNMENT_RIGHT, _badge_w, _badge_fs, 2, hint, BRK_FLAGS)
		else:
			Ink.text(self, Vector2(right_edge - _badge_w, mid), badge, _badge_fs, hint, 1)
	elif menu and not disabled:
		Ink.icon(self, "next", Vector2(right_edge - 11.0, mid), 19.0, primary)
	var center: bool = glyph.is_empty() and badge.is_empty() and subtitle.is_empty()
	var title_align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	var top_y: float = (size.y - _content_h) * 0.5
	if not title.is_empty():
		var ty: float = top_y + font_bold.get_ascent(_title_fs)
		if _title_multi:
			draw_multiline_string(font_bold, Vector2(_left, ty), title, title_align, _text_w, _title_fs, 3, primary, BRK_FLAGS)
		else:
			draw_string(font_bold, Vector2(_left, ty), title, title_align, _text_w, _title_fs, primary)
	if not subtitle.is_empty():
		var gap: float = 4.0 if not title.is_empty() else 0.0
		var sy: float = top_y + _title_h + gap + font_body.get_ascent(_sub_fs)
		if _sub_multi:
			draw_multiline_string(font_body, Vector2(_left, sy), subtitle, HORIZONTAL_ALIGNMENT_LEFT, _text_w, _sub_fs, 4, detail, BRK_FLAGS)
		else:
			draw_string(font_body, Vector2(_left, sy), subtitle, HORIZONTAL_ALIGNMENT_LEFT, _text_w, _sub_fs, detail)
