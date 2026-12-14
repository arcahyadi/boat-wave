class_name MarineMotion
extends RefCounted

# Instanced features follow the parent mesh. The ocean clock freezes in photo mode.
static func blowhole() -> MeshInstance3D:
	var plume := SurfaceTool.new()
	plume.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mist := ShaderMaterial.new()
	mist.shader = preload("res://world/breath.gdshader")
	mist.set_shader_parameter("noise_map",preload("res://art/fields.png"))
	for i in 85:
		var a := i*2.39996
		var direction := Vector3(cos(a),float(i%23)/22.,sin(a))
		for point in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			plume.set_uv(point)
			plume.add_vertex(direction)
	var obj := MeshInstance3D.new()
	obj.mesh = plume.commit()
	obj.material_override = mist
	obj.extra_cull_margin = 6.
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
	var t := (breath-.96)*.74
	spout.visible = t>0. and t<1.
	if spout.visible:
		spout.material_override.set_shader_parameter("age",t)
	whale_mesh.rotation.x = cos(breath)*.21
