class_name FishPrint
extends Control

# A field-guide plate drawn from the same species index as the live catch.
const PIGMENTS := ["407885","98bca8","355b76","567b85","285765","459458","5b91a2","254455",
	"ba6639","ae4c42","795544","c84b37","448783","325765","504e6c","798392","798e85",
	"b35651","a4c3bd","417d84","39669a","70558b","477f88","617666","6f7e76","139b86",
	"bd8337","d47234","b15b3e","905679","c57846"]
var species := 0
var known := false
var main: Color
var trim: Color
var shade: Color
var light: Color

func _init(idx := 0, discovered := false) -> void:
	species = idx
	known = discovered
	custom_minimum_size.y = 185
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_accessibility()

func _sync_accessibility() -> void:
	if known and species >= 0 and species < Catalog.FISH.size():
		var item: Array = Catalog.FISH[species]
		accessibility_name = str(item[0])
	else:
		accessibility_name = L10n.t("hud.fish.silhouette")

func _draw() -> void:
	_sync_accessibility()
	var paper := Color("eedfba")
	Ink.rect(self,Rect2(Vector2.ZERO,size),paper,10)
	for i in range(1,12):
		var p := Vector2(size.x*.5,14.*i+4)
		draw_line(p-Vector2(size.x*.5-15,0),p+Vector2(size.x*.5-15,0),Color("7957321c"),.8,true)
	for s in range(30):
		var x := size.x*.5+(s-15)*9.
		draw_line(Vector2(x,161),Vector2(x,155 if s%5==0 else 158),Color("5a553270"),1.)
	var mark := "%02d    /    %02d" % [species+1,Catalog.FISH.size()]
	Ink.text(self,Vector2(17,21),mark,12,Color("766141"),1)
	var zoom := minf(size.x/334.,1.35)
	var scale_xy := Vector2(zoom,minf(zoom,1.09))
	draw_set_transform(size*.5-Vector2(0,6),0.,scale_xy)
	main = Color(PIGMENTS[species]) if known else Color("355564")
	shade = main.darkened(.31) if known else main
	trim = Color("e5a449") if species%3!=0 else Color("e88859")
	if not known:
		trim = main
	light = main.lerp(Color("fff3cb"),.76) if known else main
	match species:
		12,29: _ray()
		27: _seahorse()
		3,15,28: _ribbon()
		_: _fusiform()
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func patch(coords: Array, c: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,c)

func eye(at: Vector2,r := 5.) -> void:
	if not known:
		return
	draw_circle(at,r+1.,trim,true,-1.,true)
	draw_circle(at,r*.85,Color("152a31"),true,-1.,true)
	draw_circle(at-Vector2(r*.28,r*.32),r*.23,Color("ffefc2"),true,-1.,true)

func _ray() -> void:
	Ink.stroke(self,[50,0,94,-3,120,-11,136,-23],shade,3.)
	patch([-105,-6,-69,-22,19,-65,12,-34,69,-7,77,6,11,28,-1,63,-73,17,-105,6],main)
	patch([-89,4,-59,4,14,16,77,6,11,28,-1,63,-73,17,-105,6],shade)
	patch([-105,-6,-69,-22,19,-65,-51,-16],light)
	if known:
		for i in 7:
			draw_circle(Vector2(i*9-60,-14-i*4),2.6,trim)
		eye(Vector2(-79,-6),4.)

func _seahorse() -> void:
	patch([-20,-38,-26,-63,-8,-57,2,-66,8,-51,24,-39,25,1,38,10,16,18,-3,12,-16,-5,-2,-21,-19,-25,-48,-29,-48,-36],main)
	patch([14,-21,43,-34,42,-7,16,0],trim)
	var curl := PackedVector2Array([Vector2(16,8),Vector2(25,28)])
	for j in 28:
		var a := -1.12+float(j)*.235
		curl.append(Vector2(-1,44)+Vector2.from_angle(a)*(21-j*.61))
	draw_polyline(curl,main,6.,true)
	if known:
		for i in 6:
			Ink.stroke(self,[-3,-16+i*5,8,-12+i*5,18,-14+i*5],light,1.65)
		eye(Vector2(-13,-41),5.5)

func _ribbon() -> void:
	var points := PackedVector2Array()
	for i in 48:
		var u := i/47.
		points.append(Vector2(-124.+u*254.,sin(u*TAU-1.25)*19.))
	for i in 47:
		var r := 15.7-i*.32
		draw_line(points[i]-Vector2(0,r),points[i+1]-Vector2(0,r),trim,6.,true)
		draw_line(points[i],points[i+1],main,2.*r,true)
		draw_line(points[i]+Vector2(0,r*.6),points[i+1]+Vector2(0,r*.6),light,r*.5,true)
	patch([-143,-14,-124,-35,-98,-25,-109,-3,-134,-4],main)
	if species==15:
		Ink.stroke(self,[-117,-34,-101,-54,-78,-62,-34,-61],trim,3.)
		Ink.stroke(self,[-110,-31,-83,-49,-59,-45],trim,2.)
	eye(Vector2(-124,-21))

func _fusiform() -> void:
	var deep := species in [10,11,21,24,26]
	var round_body := species in [24,26]
	var bill := species in [7,20]
	var thin := species in [1,6,7,20,22]
	var h := 49. if round_body else (36. if deep else (18. if thin else 27.))
	var w := 62. if round_body else (89. if deep or bill else 107.)
	var end := w*.85
	var r := 30. if round_body else 46.
	patch([end-14,-4,end+r,-h*.94,end+r*.65,0,end+r,h*.94,end-14,6],shade)
	patch([end-7,-2,end+r,-h*.94,end+r*.57,-6,end-2,2],trim)
	var fin := 66. if species in [7,9,24] else minf(h*1.65,62.)
	patch([-w*.58,-.48*h,-w*.08,-fin,w*.42,-.65*h,w*.79,-.44*h,w*.45,-h*.12],main)
	patch([-w*.58,-.48*h,-w*.08,-fin,-w*.19,-h*.85],trim)
	patch([w*.17,h*.5,w*.57,fin*.91,w*.64,h*.3],shade)
	if bill:
		patch([-146,-4,-72,-12,-77,1],shade)
	var body := PackedVector2Array()
	var top := PackedVector2Array()
	var belly := PackedVector2Array()
	for j in 31:
		var t := j/30.
		var x := lerpf(-w,end,t)
		var arch := h*pow(sin(t*PI) if t<1. else 0.,.63)*(1.21-t*.7)+t*5.
		var a := Vector2(x,-arch)
		var b := Vector2(x,arch*.89)
		body.append(a)
		body.insert(0,b)
		if j>0 and j<30:
			top.append(a)
			top.insert(0,Vector2(x,-arch*.59))
			belly.append(b)
			belly.insert(0,Vector2(x,arch*.38))
	body.remove_at(30)
	draw_colored_polygon(body,main)
	if not known:
		return
	draw_colored_polygon(top,shade)
	draw_colored_polygon(belly,light)
	for j in range(1,9):
		var x := w*(-.52+j*.123)
		var y := sin(j*.8)*h*.12
		match species%4:
			0: Ink.stroke(self,[x,-h*.52,x+7.,y,x+6.,y+6.],shade,3.)
			1: draw_circle(Vector2(x,y),2.3,trim,true,-1.,true)
			2: draw_line(Vector2(x,y-h*.24),Vector2(x+9.,y-h*.24),light,1.8,true)
			3: draw_circle(Vector2(x,y-3.),3.5,shade,true,-1.,true)
	patch([-.44*w,h*.11,-.02*w,h*.16,w*.17,h*(2.42 if species==6 else .82),-w*.31,h*.5],trim)
	draw_arc(Vector2(-w*.71,-.04*h),h*.62,-.72,1.12,12,shade,2.,true)
	draw_line(Vector2(-w+3.,3.),Vector2(-w*.81,4.),shade,1.7,true)
	eye(Vector2(-.795*w,-h*.18),5.4)
