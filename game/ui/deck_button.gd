class_name DeckButton
extends Button

var title := ""
var subtitle := ""
var badge := ""
var glyph := ""
var gold := false
var tint := Ink.MINT
var menu := false
var caution := false
var key := ""

func configure(command: String, label: String, sub := "", ico := "", right := "", main := false) -> void:
	name = "Choice_"+command.validate_node_name()
	key = command
	title = label
	subtitle = sub
	glyph = ico
	badge = right
	gold = main
	accessibility_name = label+" "+sub
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(48,64 if sub!="" else 51)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flat = true
	for style in ["focus","normal","hover","pressed","disabled","hover_pressed"]:
		add_theme_stylebox_override(style,StyleBoxEmpty.new())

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
	var box := Rect2(Vector2.ZERO,size)
	Ink.rect(self,box,fill,8,edge,2 if hot else 1)
	if not disabled and not button_pressed:
		draw_line(Vector2(10,2),Vector2(size.x-10,2),Color(Ink.PAPER,.28 if gold else .075),1.)
	var mid := size.y*.5
	var left := 17.
	if not glyph.is_empty():
		Ink.icon(self,glyph,Vector2(29,mid),24.,primary if gold else hint)
		left = 55.
	var f := 21 if menu else 17
	var right := size.x-16.
	if not badge.is_empty():
		var extent := Ink.font(1).get_string_size(badge,HORIZONTAL_ALIGNMENT_LEFT,-1.,15).x
		Ink.text(self,Vector2(right-extent,mid),badge,15,hint,1)
		right -= extent+10
	elif menu and not disabled:
		Ink.icon(self,"next",Vector2(right-11,mid),19.,primary)
		right -= 25.
	var width := right-left
	while f>12 and Ink.font(1).get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1.,f).x>width:
		f -= 1
	var center := glyph=="" and badge=="" and subtitle==""
	Ink.text(self,Vector2(left,mid-(10 if subtitle!="" else 0)),title,f,primary,1,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width)
	if subtitle!="":
		var small := 14
		while small>11 and Ink.font().get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1.,small).x>width:
			small -= 1
		Ink.text(self,Vector2(left,mid+12),subtitle,small,detail,0,HORIZONTAL_ALIGNMENT_LEFT,width)
