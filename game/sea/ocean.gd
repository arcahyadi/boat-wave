class_name OceanView
extends Node3D

const Grain = preload("res://art/fields.png")
var field := SeaField.new()
var surface := MeshInstance3D.new()
var water := ShaderMaterial.new()
var dome := ShaderMaterial.new()
var env := Environment.new()
var sunlight := DirectionalLight3D.new()
var sun := Vector3.ZERO
var sun_heading := 0.
var dark := 0.0
var quality := 1
var debug_points: Array[MeshInstance3D] = []

func _ready() -> void:
	water.shader = preload("res://sea/surface.gdshader")
	dome.shader = preload("res://sea/sky.gdshader")
	water.set_shader_parameter("grain", Grain)
	dome.set_shader_parameter("grain", Grain)
	surface.material_override = water
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	var ambient := WorldEnvironment.new()
	# The water already simulates its own sky reflection. Draw the sky once
	# behind opaque geometry and avoid rebuilding an unused radiance cube.
	var sky := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2,2)
	sky.mesh = quad
	sky.material_override = dome
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.extra_cull_margin = 4096.
	sky.ignore_occlusion_culling = true
	add_child(sky)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_light_energy = 1.0
	ambient.environment = env
	add_child(ambient)
	add_child(sunlight)
	sunlight.directional_shadow_max_distance = 48
	sunlight.shadow_bias = 0.026
	set_quality(quality)
	illuminate(17.25, 0.0, 0.0, 0)
	sync(Vector3.ZERO,Vector2.UP,0.)

func set_quality(level: int) -> void:
	quality = level
	# Stretched grid. Nearest vertices remain dense at the hull on all settings.
	var count: int = [104,144,192][quality]
	var spacing: float = [0.42,0.32,0.24][quality]
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * (count*2)
	mesh.subdivide_width = count*2 - 1
	mesh.subdivide_depth = count*2 - 1
	var arrays := mesh.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var v := points[i]
		v.x = v.x * spacing + signf(v.x) * 1750.0 * pow(absf(v.x)/count, 6.0)
		v.z = v.z * spacing + signf(v.z) * 1750.0 * pow(absf(v.z)/count, 6.0)
		points[i] = v
	arrays[Mesh.ARRAY_VERTEX] = points
	var grid := ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	surface.mesh = grid
	surface.extra_cull_margin = 24
	water.set_shader_parameter("weather_detail", [0.4,0.78,1.0][level])
	sunlight.shadow_enabled = level > 0

func illuminate(hour: float, storm: float, mist: float, biome: int, day := 1, flash := 0.0, cover := 0.42) -> void:
	var a := (hour - 6.0) * TAU / 24.0
	var y := sin(a)
	dark = 1.0-smoothstep(-.19,.10,y)
	var warm := 1.0-smoothstep(.02,.53,absf(y))
	var ray := Vector3(-.58*cos(a), y, -.86 + .21*sin(a)).normalized()
	sun = Vector3(ray.x,absf(ray.y),ray.z).rotated(Vector3.UP,sun_heading)
	var light := lerpf(1.05,.16,dark)*(1.-.55*storm)+flash
	var horizon := Color("ffe2ac").lerp(Color("ff975c"),warm).lerp(Color("5b7296"),dark)
	horizon = horizon.lerp(Color("99a9ad").lerp(Color("394964"),dark),clampf(storm*.96+mist*.63,0.,1.))
	var top := Color("4089ac").lerp(Color("465579"),warm).lerp(Color("101b38"),dark)
	top = top.lerp(Color("354559").lerp(Color("131f31"),dark), storm*.87)
	var tint := Color("fff2c7").lerp(Color("ffc47a"),warm).lerp(Color("abd8ff"),dark)
	var haze := .0038 + mist*.021 + storm*.004
	var shallow: Color = [Color("148c90"),Color("146084"),Color("4c94a3"),Color("216575"),Color("408087"),Color("167b8e"), Color("405678")][biome]
	var depth: Color = [Color("07394b"),Color("081d38"),Color("133d58"),Color("092333"),Color("103342"),Color("052741"),Color("10172f")][biome]
	horizon = horizon.lightened(flash*.8)
	top = top.lightened(flash*.55)
	for mat: ShaderMaterial in [water,dome]:
		mat.set_shader_parameter("horizon",horizon)
		mat.set_shader_parameter("sky_top",top)
		mat.set_shader_parameter("sun_tint",tint.lightened(flash))
		mat.set_shader_parameter("sun_vector",sun)
		mat.set_shader_parameter("storm",storm)
	water.set_shader_parameter("light_level",light)
	water.set_shader_parameter("teal",shallow)
	water.set_shader_parameter("deep",depth)
	water.set_shader_parameter("haze",haze)
	water.set_shader_parameter("glow",dark if biome == 5 else 0.0)
	dome.set_shader_parameter("night",dark)
	dome.set_shader_parameter("cloud_cover",maxf(cover,storm))
	dome.set_shader_parameter("moon_phase",TAU*(day%28)/28.+1.35)
	sunlight.look_at_from_position(sun*20.,Vector3.ZERO, Vector3.UP)
	sunlight.light_color = tint
	sunlight.light_energy = light*(1.38-storm)+flash
	env.ambient_light_color = Color("c5d6df").lerp(Color("8198c7"),dark)
	env.ambient_light_energy = .77 - .35*dark + .25*flash
	env.fog_light_color = horizon
	env.fog_density = haze

func sync(center: Vector3, forward: Vector2, speed: float, size := 1.0) -> void:
	surface.position = Vector3(center.x,0.,center.z)
	field.update_material(water)
	dome.set_shader_parameter("cloud_time", fposmod(field.elapsed, 2048.))
	water.set_shader_parameter("vessel",Vector4(center.x,center.z,forward.x,forward.y))
	water.set_shader_parameter("hull_scale",size)
	water.set_shader_parameter("propulsion",Vector4(clampf(speed/7.,0.,1.),0,0,0))
	if debug_points.size() > 0:
		for i in debug_points.size():
			var p := Vector2(center.x,center.z)+forward*(i/2-4)*1.2+Vector2(forward.y,-forward.x)*(1.45 if i%2==0 else -1.45)
			debug_points[i].position = Vector3(p.x,field.height(p),p.y)

func toggle_markers() -> void:
	if not debug_points.is_empty():
		for dot in debug_points:
			dot.queue_free()
		debug_points.clear()
		return
	var sphere := SphereMesh.new()
	sphere.radius = .1
	sphere.height = .2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ff4760")
	sphere.material = mat
	for i in 18:
		var dot := MeshInstance3D.new()
		dot.mesh = sphere
		add_child(dot)
		debug_points.append(dot)
