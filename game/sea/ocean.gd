class_name OceanView
extends Node3D

const Grain = preload("res://art/fields.png")
const WeatherMap = preload("res://art/weather.png")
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
const TRAIL_INTERVAL := .38
const TRAIL_COUNT := 12
var _track := PackedVector4Array()
var _track_time := -1.0
var _track_field: SeaField
var _track_offset := Vector2.ZERO

func _ready() -> void:
	water.shader = preload("res://sea/surface.gdshader")
	dome.shader = preload("res://sea/sky.gdshader")
	water.set_shader_parameter("grain", Grain)
	water.set_shader_parameter("weather_map", WeatherMap)
	dome.set_shader_parameter("weather_map", WeatherMap)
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
	var count: int = [80,112,152][quality]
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
	dome.set_shader_parameter("detail",float(level))

func illuminate(hour: float, storm: float, mist: float, biome: int, day := 1, flash := 0.0, cover := 0.42) -> void:
	var a := (hour - 6.0) * TAU / 24.0
	var y := sin(a)
	dark = 1.0-smoothstep(-.19,.10,y)
	var warm := 1.0-smoothstep(.02,.53,absf(y))
	var ray := Vector3(-.58*cos(a), y, -.86 + .21*sin(a)).normalized()
	sun = Vector3(ray.x,absf(ray.y),ray.z).rotated(Vector3.UP,sun_heading)
	var light := lerpf(1.03,.19,dark)*(1.-.38*storm)+flash
	var horizon := Color("c9e6ec").lerp(Color("ffb173"),warm).lerp(Color("53759b"),dark)
	horizon = horizon.lerp(Color("8da7ac").lerp(Color("496787"),dark),clampf(storm*.90+mist*.53,0.,1.))
	var top := Color("246d9e").lerp(Color("495f88"),warm).lerp(Color("08132b"),dark)
	top = top.lerp(Color("273950").lerp(Color("0a1427"),dark), storm)
	var tint := Color("fff4d9").lerp(Color("ffbc77"),warm).lerp(Color("b4dfff"),dark)
	var haze := .0024 + mist*lerpf(.022,.007,storm) + storm*.0017
	# Keep the weather and solar clock shared. Only atmospheric colour and
	# optical depth distinguish the regions here, never the wave function.
	var day_mix := (1.-dark)*(1.-warm*.71)
	match biome:
		1:
			top = top.lerp(Color("183971"),.37*day_mix)
		2:
			horizon = horizon.lerp(Color("cbf6ff"),.51*day_mix)
			tint = tint.lerp(Color("c9ecff"),.46*day_mix)
		3:
			top = top.darkened(.22)
			haze *= 1.21
		4:
			haze += .0047
			horizon = horizon.lerp(Color("a8cabe"),.34*day_mix)
		5:
			horizon = horizon.lerp(Color("147a89"),.32*dark)
		6:
			top = top.lerp(Color("402855"),.44*dark+.21*day_mix)
			horizon = horizon.lerp(Color("835881"),.31*dark+.16*day_mix)
	var shallow: Color = [Color("16b9ae"),Color("19749d"),Color("64c6d1"),Color("249998"),Color("418a8d"),Color("198d99"),Color("7664a4")][biome]
	var depth: Color = [Color("063648"),Color("061731"),Color("113f54"),Color("071d2d"),Color("0b2b38"),Color("05213b"),Color("10122c")][biome]
	horizon = horizon.lightened(flash*.46)
	top = top.lightened(flash*.29)
	if flash>.01:
		var strike := floorf((field.elapsed+.01)/9.)
		dome.set_shader_parameter("discharge",Vector2.UP.rotated(strike*2.4-2.08))
	for mat: ShaderMaterial in [water,dome]:
		mat.set_shader_parameter("horizon",horizon)
		mat.set_shader_parameter("sky_top",top)
		mat.set_shader_parameter("sun_tint",tint.lightened(flash))
		mat.set_shader_parameter("sun_vector",sun)
		mat.set_shader_parameter("storm",storm)
		mat.set_shader_parameter("warmth",warm)
		mat.set_shader_parameter("night",dark)
		mat.set_shader_parameter("flash",flash)
	water.set_shader_parameter("light_level",light)
	water.set_shader_parameter("teal",shallow)
	water.set_shader_parameter("deep",depth)
	water.set_shader_parameter("haze",haze)
	water.set_shader_parameter("glow",dark if biome == 5 else 0.0)
	dome.set_shader_parameter("cloud_cover",maxf(cover,storm))
	dome.set_shader_parameter("moon_phase",TAU*(day%28)/28.+1.35)
	sunlight.look_at_from_position(sun*20.,Vector3.ZERO, Vector3.UP)
	sunlight.light_color = tint
	sunlight.light_energy = light*(1.75-storm*.94)+flash
	env.ambient_light_color = Color("bddef3").lerp(Color("709ac9"),dark)
	env.ambient_light_energy = .57 - .34*dark + .20*flash
	env.fog_light_color = horizon
	env.fog_density = haze

func sync(center: Vector3, forward: Vector2, speed: float, size := 1.0, contacts := Vector2.ONE) -> void:
	surface.position = Vector3(center.x,0.,center.z)
	field.update_material(water)
	dome.set_shader_parameter("cloud_time", fposmod(field.elapsed, 2048.))
	water.set_shader_parameter("vessel",Vector4(center.x,center.z,forward.x,forward.y))
	water.set_shader_parameter("hull_scale",size)
	water.set_shader_parameter("propulsion",Vector4(clampf(speed/7.,0.,1.),contacts.x,contacts.y,0.))
	_update_trail(Vector2(center.x,center.z),forward,speed*contacts.y,size)
	if debug_points.size() > 0:
		for i in debug_points.size():
			var p := Vector2(center.x,center.z)+forward*(i/2-4)*1.2+Vector2(forward.y,-forward.x)*(1.45 if i%2==0 else -1.45)
			debug_points[i].position = Vector3(p.x,field.height(p),p.y)

# Store stern samples in the local floating frame. A turn leaves the old
# foam in the water. Sampling the simulation clock freezes the trail on pause.
func _update_trail(center: Vector2, forward: Vector2, speed: float, size: float) -> void:
	var offset := Vector2(field.offset_x,field.offset_z)
	var t := field.elapsed
	var stern := center-forward*size*2.12
	var reset := field!=_track_field or t<_track_time or t-_track_time>TRAIL_INTERVAL*TRAIL_COUNT
	if not reset:
		var previous := Vector2(_track[0].x,_track[0].y)+(_track_offset-offset)
		reset = previous.distance_squared_to(stern)>144. or not is_equal_approx(_track[0].w,size)
	if reset:
		_track_field = field
		_track.resize(TRAIL_COUNT)
		_track.fill(Vector4(stern.x,stern.y,0.,size))
		_track_time = t
		_track_offset = offset
	elif _track_offset!=offset:
		var shift := _track_offset-offset
		for j in TRAIL_COUNT:
			_track[j] += Vector4(shift.x,shift.y,0.,0.)
		_track_offset = offset
	while t-_track_time>=TRAIL_INTERVAL:
		for j in range(TRAIL_COUNT-1,0,-1):
			_track[j] = _track[j-1]
		_track_time += TRAIL_INTERVAL
	_track[0] = Vector4(stern.x,stern.y,clampf(speed/6.,0.,1.),size)
	water.set_shader_parameter("track",_track)
	water.set_shader_parameter("trail_age",clampf((t-_track_time)/TRAIL_INTERVAL,0.,1.))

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
