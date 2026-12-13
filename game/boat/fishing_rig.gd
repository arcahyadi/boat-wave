class_name FishingRig
extends Node3D

# Rig coordinates in metres, relative to the unscaled vessel.
const SOCKET := Vector3(1.06,.88,-1.56)
const TIP := Vector3(1.38,1.19,-1.82)
var pole: MeshInstance3D
var float_body: MeshInstance3D
var cord := ImmediateMesh.new()
var cord_paint := StandardMaterial3D.new()
var line_node := MeshInstance3D.new()

func _ready() -> void:
	visible = false
	var f := Forge.new()
	var brass := Color("f0b958")
	var spruce := Color("52332b")
	var black := Color("142a35")
	f.rod(Vector3.ZERO,TIP*.22,.052,spruce,7,.038)
	f.rod(TIP*.22,TIP,.031,black,6,.013)
	for t: float in [.20,.42,.62,.81,.96]:
		f.rod(TIP*t,TIP*(t+.025),.041-.022*t,brass,7)
	f.rod(TIP*.135-Vector3(.095,0,0),TIP*.135+Vector3(.015,0,0),.099,black,10)
	f.rod(TIP*.135-Vector3(.102,0,0),TIP*.135-Vector3(.093,0,0),.066,brass,10)
	pole = f.finish(Forge.paint())
	add_child(pole)
	f = Forge.new()
	f.oval(Vector3.ZERO,Vector3(.14,.195,.14),Color("fff4db"))
	f.oval(Vector3(0,.105,0),Vector3(.149,.15,.149),Color("ee441e"))
	f.rod(Vector3(0,.2,0),Vector3(0,.47,0),.019,black)
	f.rod(Vector3(0,.39,0),Vector3(0,.54,0),.046,Color("ff9528",0.))
	var mat := Forge.paint()
	mat.set_shader_parameter("lights",1.)
	float_body = f.finish(mat)
	add_child(float_body)
	cord_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cord_paint.albedo_color = Color("ffedbc")
	line_node.mesh = cord
	line_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line_node)

func update(v: Voyage, b: Skiff) -> void:
	visible = v.fishing in ["wait","bite"]
	if not visible:
		return
	var t := v.field.elapsed
	var bite := v.fishing=="bite"
	var age := v.fish_total-v.fish_time
	var u := 1. if bite else clampf(age/.58,0.,1.)
	var pull := (sin(t*17.)*.5+.5) if bite else .0
	var l := b.scale_factor
	var base := b.to_global(SOCKET*l)
	pole.transform = Transform3D(b.basis*Basis(Vector3.RIGHT,(1.-u)*.74-pull*.1),base)
	pole.scale = Vector3.ONE*l
	var tip := pole.to_global(TIP)
	var forward := b.forward()
	var side := Vector2(-forward.y,forward.x)
	var xz := Vector2(b.position.x,b.position.z)+l*(forward*(8.2+.27*sin(t))+side*(4.15+.36*cos(t*.8)))
	var wave := v.field.height(xz)
	var point := Vector3(xz.x,wave+.045-pull*.245,xz.y)
	var bob := tip.lerp(point,u)+Vector3.UP*(6.6*u*(1.-u))
	float_body.position = bob
	float_body.rotation = Vector3(sin(t*2.8)*.13,0.,cos(t*3.)*.14+pull*.48)
	draw_line_to(tip,bob+Vector3.UP*.32,.42*(1.-pull))

func draw_line_to(a: Vector3,b: Vector3,sag: float) -> void:
	cord.clear_surfaces()
	cord.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,cord_paint)
	for i in 11:
		var u := i*.1
		cord.surface_add_vertex(a.lerp(b,u)+Vector3.DOWN*(u*(1.-u)*sag*4.))
	cord.surface_end()
