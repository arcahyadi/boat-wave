class_name MarineMotion
extends RefCounted

# Instanced features follow the parent mesh. The ocean clock freezes in photo mode.
static func blowhole() -> MeshInstance3D:
	var drops := Forge.new()
	var water := Color("e1fffa")
	for i in 36:
		var a := i*2.39996
		var u := (i%13+1.)/13.
		var reach := (.31+.79*u)*u
		var p := Vector3(cos(a)*reach,u*4.6-1.4*pow(u,3.),sin(a)*reach)
		drops.rod(p-Vector3.UP*(.32-.21*u),p,.042+.057*u,water,4,.034)
	var obj := drops.finish(Forge.paint())
	obj.position = Vector3(0.,1.6,-3.2)
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

static func shaft(phantom: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = Vector3(-1.,16.7,0.)
	var lens := MeshInstance3D.new()
	var beam := CylinderMesh.new()
	beam.top_radius = 6.4
	beam.bottom_radius = .65
	beam.height = 86.
	beam.radial_segments = 12
	beam.cap_bottom = false
	beam.cap_top = false
	lens.mesh = beam
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.rotation.z = -PI*.5-.062
	lens.position = Vector3(43.,-2.7,0.)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://world/light_shaft.gdshader")
	glass.set_shader_parameter("hue",Color("89f3ff") if phantom else Color("ffe39a"))
	lens.material_override = glass
	pivot.add_child(lens)
	return pivot

static func whale(whale_mesh: Node3D,spout: MeshInstance3D,time: float,phase: float) -> void:
	var breath := fposmod(.51*time+phase,TAU)
	var t := (breath-.96)*1.39
	spout.visible = t>0. and t<1.
	if spout.visible:
		spout.scale = Vector3(.17+t*1.4,maxf(.01,4.*t*(1.-t)),.17+t*1.4)
	whale_mesh.rotation.x = cos(breath)*.21
