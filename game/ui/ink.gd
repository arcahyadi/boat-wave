class_name Ink
extends RefCounted

const PAPER := Color("fff3da")
const NAVY := Color("081d29")
const SEA := Color("133a45")
const GOLD := Color("ffc37c")
const MINT := Color("96e0d1")
const DUST := Color("b4c9ce")
const RED := Color("fd8662")
const FONT = preload("res://art/fonts/outfit.ttf")
const SERIF = preload("res://art/fonts/fraunces.ttf")

static var faces := {}

static func font(which := 0) -> Font:
	if not faces.has(which):
		var f := FontVariation.new()
		f.base_font = SERIF if which>=2 else FONT
		f.variation_opentype = {0x77676874:[460,650,710,915][which],0x6f70737a:96,0x534f4654:36}
		faces[which] = f
	return faces[which]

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
