class_name Ink
extends RefCounted

const PAPER := Color("fff3da")
const NAVY := Color("081d29")
const SEA := Color("133a45")
const GOLD := Color("ffc37c")
const MINT := Color("96e0d1")
const DUST := Color("b4c9ce")
const RED := Color("fd8662")
const FONT: Font = preload("res://art/fonts/outfit.ttf")
const SERIF: Font = preload("res://art/fonts/fraunces.ttf")
const WEIGHTS: Array[int] = [460, 650, 710, 915]
const CJK_FONT_PATHS: Dictionary[String, String] = {
	"ja": "res://art/fonts/boat-ja.ttf",
	"zh_CN": "res://art/fonts/boat-zh_CN.ttf",
	"ko": "res://art/fonts/boat-ko.ttf",
}
const CJK_DEFAULT_ORDER: Array[String] = ["ja", "zh_CN", "ko"]

static var faces: Dictionary[int, FontVariation] = {}
static var _faces_locale: String = ""
static var _cjk_fonts: Dictionary[String, Font] = {}

static func _cjk_order(locale: String) -> Array[String]:
	var preferred: String = ""
	if locale == "ja" or locale.begins_with("ja_"):
		preferred = "ja"
	elif locale == "zh_CN" or locale.begins_with("zh"):
		preferred = "zh_CN"
	elif locale == "ko" or locale.begins_with("ko_"):
		preferred = "ko"
	var order: Array[String] = []
	if not preferred.is_empty():
		order.append(preferred)
	for code: String in CJK_DEFAULT_ORDER:
		if code != preferred:
			order.append(code)
	return order

static func _load_cjk_font(code: String) -> Font:
	if _cjk_fonts.has(code):
		return _cjk_fonts[code]
	var path: String = CJK_FONT_PATHS.get(code, "")
	if path.is_empty():
		return null
	var font_res: Font = null
	if ResourceLoader.exists(path):
		var loaded: Resource = ResourceLoader.load(path)
		font_res = loaded as Font
	elif FileAccess.file_exists(path):
		var raw := FontFile.new()
		if raw.load_dynamic_font(path) == OK:
			font_res = raw
	if font_res == null or font_res == FONT or font_res == SERIF or font_res is FontVariation:
		return null
	_cjk_fonts[code] = font_res
	return font_res

static func _build_fallbacks(locale: String) -> Array[Font]:
	var out: Array[Font] = []
	for code: String in _cjk_order(locale):
		var fb: Font = _load_cjk_font(code)
		if fb != null and not out.has(fb):
			out.append(fb)
	return out

static func _refresh_faces() -> void:
	var locale: String = L10n.current
	if _faces_locale == locale:
		return
	_faces_locale = locale
	for key: int in faces:
		var fv: FontVariation = faces[key]
		fv.fallbacks = _build_fallbacks(locale)

static func font(which := 0) -> Font:
	_refresh_faces()
	var idx: int = clampi(which, 0, WEIGHTS.size() - 1)
	if not faces.has(idx):
		var f := FontVariation.new()
		f.base_font = SERIF if idx >= 2 else FONT
		f.variation_opentype = {0x77676874: WEIGHTS[idx], 0x6f70737a: 96, 0x534f4654: 36}
		f.fallbacks = _build_fallbacks(_faces_locale)
		faces[idx] = f
	return faces[idx]

static func card(c: Color,r := 10, edge := Color.TRANSPARENT, border := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = edge
	s.set_border_width_all(border)
	return s

static func rect(canvas: CanvasItem,box: Rect2,col: Color,r := 8,edge := Color.TRANSPARENT,border := 0) -> void:
	canvas.draw_style_box(card(col,r,edge,border),box)

static func text(canvas: CanvasItem, at: Vector2, value: String, size: int, col := PAPER, face := 0, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.) -> void:
	var f := font(face)
	var pos := Vector2(at.x,at.y+(f.get_ascent(size)-f.get_descent(size))*.5)
	canvas.draw_string(f,pos,value,align,w,size,col)

static func stroke(c: CanvasItem, points: Array, color: Color, line: float) -> void:
	var p := PackedVector2Array()
	for i in range(0,points.size(),2):
		p.append(Vector2(points[i],points[i+1]))
	c.draw_polyline(p,color,line,true)

static func icon(c: CanvasItem, id: String, at: Vector2, size := 20., col := PAPER) -> void:
	c.draw_set_transform(at,0.,Vector2.ONE*size/24.)
	var w := 1.9
	match id:
		"new","vessel":
			stroke(c,[-10,1,0,-3,10,1,6,7,0,9,-6,7,-10,1],col,w)
			stroke(c,[-6,0,-6,-6,6,-6,6,0],col,w)
			stroke(c,[0,-6,0,-10],col,w)
			stroke(c,[0,-3,0,6],col,w)
		"anchor","save":
			c.draw_arc(Vector2(0,-7),2.5,0,TAU,14,col,w,true)
			stroke(c,[0,-4,0,10],col,w)
			stroke(c,[-6,-2,6,-2],col,w)
			stroke(c,[-10,3,-7,7,0,10,7,7,10,3],col,w)
			stroke(c,[-10,6,-10,2,-6,3],col,w)
			stroke(c,[10,6,10,2,6,3],col,w)
		"continue","timer":
			c.draw_arc(Vector2.ZERO,9,-2.73,2.8,26,col,w,true)
			stroke(c,[-10,-9,-9,-3,-4,-4],col,w)
			stroke(c,[0,-6,0,0,4,3],col,w)
		"credit","book","journal":
			stroke(c,[0,8,-4,6,-10,6,-10,-8,-5,-8,0,-6,5,-8,10,-8,10,6,4,6,0,8,0,-6],col,w)
		"back":
			stroke(c,[3,-7,-4,0,3,7],col,w)
		"next":
			stroke(c,[-3,-6,3,0,-3,6],col,w)
		"exit":
			stroke(c,[-6,-6,6,6],col,w)
			stroke(c,[6,-6,-6,6],col,w)
		"gear","upgrade":
			c.draw_arc(Vector2.ZERO,7.,0.,TAU,16,col,2.3,true)
			c.draw_arc(Vector2.ZERO,2.6,0.,TAU,12,col,w,true)
			for i in 8:
				var n := Vector2.UP.rotated(i*TAU/8.)
				c.draw_line(n*7.0,n*10.5,col,3.,true)
		"wrench":
			c.draw_arc(Vector2(4.2,-4.2),5.2,2.772,5.04,12,col,w,true)
			c.draw_arc(Vector2(4.2,-4.2),5.2,-.327,1.941,12,col,w,true)
			stroke(c,[5.87,-9.12,2.36,-5.61,5.61,-2.36,9.12,-5.87],col,w)
			stroke(c,[-.65,-2.32,-8.69,5.71],col,w)
			stroke(c,[2.32,.65,-5.71,8.69],col,w)
			c.draw_arc(Vector2(-7.2,7.2),2.1,.785,3.927,10,col,w,true)
		"sound","silent":
			stroke(c,[-10,-3,-6,-3,-1,-8,-1,8,-6,3,-10,3,-10,-3],col,w)
			if id=="sound":
				for r: float in [6.,10.]:
					c.draw_arc(Vector2(-1,0),r,-.85,.85,12,col,w,true)
			else:
				stroke(c,[3,-3,9,3],col,w)
				stroke(c,[9,-3,3,3],col,w)
		"compass","pilot":
			c.draw_arc(Vector2.ZERO,10.,0.,TAU,28,col,1.6,true)
			stroke(c,[-5,5,-2,-2,5,-5,2,2,-5,5],col,w)
			stroke(c,[-2,-2,2,2],col,w)
		"fish","cast":
			stroke(c,[-6,0,-3,-4,3,-6,8,-3,11,0,8,3,3,6,-3,4,-6,0,-10,-4,-10,4,-6,0],col,w)
			c.draw_circle(Vector2(6,-1),1.,col)
		"menu":
			for i in [-6,0,6]:
				stroke(c,[-8,i,8,i],col,w)
		"camera","photo":
			stroke(c,[-10,-5,-5,-5,-3,-8,3,-8,5,-5,10,-5,10,8,-10,8,-10,-5],col,w)
			c.draw_arc(Vector2(0,1),4,0,TAU,18,col,w,true)
		"fuel":
			stroke(c,[-10,9,3,9,1,9,1,-9,-8,-9,-8,9],col,w)
			stroke(c,[-8,-2,1,-2,4,1,4,6,8,6,8,-4,5,-7],col,w)
		"hull":
			stroke(c,[0,-10,8,-7,8,1,6,6,0,10,-6,6,-8,1,-8,-7,0,-10],col,w)
		"hull_damage":
			stroke(c,[0,-10,8,-7,8,1,6,6,0,10,-6,6,-8,1,-8,-7,0,-10],col,w)
			stroke(c,[1.5,-9.4,-2.8,-2.5,2.8,.5,-1.2,9.2],col,w)
		"food":
			stroke(c,[-8.5,-10,-8.5,-2.5,-7,-1,-3,-1,-1.5,-2.5,-1.5,-10],col,w)
			stroke(c,[-5,-10,-5,10],col,w)
			stroke(c,[8,10,8,-10,5.5,-8.5,3.5,-4.5,3.5,1.5,8,1.5],col,w)
		"drink":
			c.draw_arc(Vector2(0,3.2),6.6,-.524,3.665,22,col,w,true)
			stroke(c,[-5.72,-.1,0,-10,5.72,-.1],col,w)
			c.draw_arc(Vector2(0,3.2),3.2,1.9,2.9,8,col,1.5,true)
		"energy":
			stroke(c,[1.5,-1,2.5,-10,-7.5,1,-1.5,1,-2.5,10,7.5,-1,1.5,-1],col,w)
		"temp":
			c.draw_arc(Vector2(-2,-7.6),2.4,PI,TAU,10,col,w,true)
			stroke(c,[-4.4,-7.6,-4.4,1.28],col,w)
			stroke(c,[.4,-7.6,.4,1.28],col,w)
			c.draw_arc(Vector2(-2,5.2),4.6,-1.022,4.164,18,col,w,true)
			c.draw_circle(Vector2(-2,5.2),1.8,col)
			stroke(c,[3.8,-7,7.2,-7],col,w)
			stroke(c,[3.8,-3.5,6.4,-3.5],col,w)
			stroke(c,[3.8,0,7.2,0],col,w)
		"radio":
			stroke(c,[-9,-4,9,-4,9,8,-9,8,-9,-4,6,-10],col,w)
			c.draw_arc(Vector2(4,2),2.8,0,TAU,12,col,w,true)
			stroke(c,[-6,1,-2,1],col,w)
			stroke(c,[-6,4,-2,4],col,w)
		"collect":
			stroke(c,[-9,-5,0,-10,9,-5,9,5,0,10,-9,5,-9,-5,0,0,9,-5],col,w)
			stroke(c,[0,0,0,10],col,w)
		"engine":
			c.draw_arc(Vector2.ZERO,9.,-1.,4.14,26,col,w,true)
			stroke(c,[0,-11,0,2],col,w)
		"lamp":
			c.draw_arc(Vector2(0,-3),6.7,2.35,7.08,22,col,w,true)
			stroke(c,[-5,2,-3,6,3,6,5,2],col,w)
			stroke(c,[-3,9,3,9],col,w)
		_:
			c.draw_circle(Vector2.ZERO,3.,col)
	c.draw_set_transform(Vector2.ZERO)
