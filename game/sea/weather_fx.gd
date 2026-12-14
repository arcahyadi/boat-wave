class_name WeatherFX
extends Node3D

var showers := MeshInstance3D.new()
var spray := MeshInstance3D.new()
var spindrift := MeshInstance3D.new()
var drift_mat := ShaderMaterial.new()
var rain_mat := ShaderMaterial.new()
var glass_mat := ShaderMaterial.new()
var spray_mat := ShaderMaterial.new()
var gusts := RandomNumberGenerator.new()
var last_level := -1

func _ready() -> void:
	gusts.seed = 1888
	rain_mat.shader = preload("res://sea/rain.gdshader")
	spray_mat.shader = preload("res://sea/spray.gdshader")
	drift_mat.shader = preload("res://sea/spindrift.gdshader")
	drift_mat.set_shader_parameter("grain",preload("res://art/fields.png"))
	glass_mat.shader = preload("res://sea/glass.gdshader")
	glass_mat.set_shader_parameter("grain",preload("res://art/fields.png"))
	for item in [showers,spray,spindrift]:
		add_child(item)
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.ignore_occlusion_culling = true
	showers.material_override = rain_mat
	spray.material_override = spray_mat
	spindrift.material_override = drift_mat
	spindrift.extra_cull_margin = 110.
	showers.extra_cull_margin = 128.
	spray.extra_cull_margin = 12.

func cloud(n: int) -> ArrayMesh:
	var positions := PackedVector3Array()
	var colors := PackedColorArray()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for j in n:
		var p := Vector3(gusts.randf()*44.,gusts.randf()*25.,gusts.randf()*44.)
		var tint := Color(gusts.randf(),gusts.randf(),gusts.randf())
		for i in 4:
			positions.append(p)
			colors.append(tint)
			coords.append(Vector2(i%2,i/2))
		var base := j*4
		indices.append_array([base,base+1,base+2,base+1,base+3,base+2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func update(ocean: OceanView, boat: Skiff, sky: MarineWeather, camera: ChaseView, sailing: bool) -> void:
	var level := ocean.quality
	if level!=last_level:
		last_level = level
		gusts.seed = 1888
		showers.mesh = cloud([1450,3100,5500][level])
		spray.mesh = cloud([80,180,320][level])
		spindrift.mesh = cloud([480,1250,2350][level])
	var t := fposmod(ocean.field.elapsed,4096.)
	var light := lerpf(1.,.34,ocean.dark)+sky.flash
	var wind := smoothstep(.86,1.88,ocean.field.strength)
	spindrift.visible = sailing and wind>.01
	if spindrift.visible:
		spindrift.position = camera.position
		ocean.field.update_material(drift_mat)
		drift_mat.set_shader_parameter("origin_offset",Vector2(fposmod(ocean.field.offset_x,110.),fposmod(ocean.field.offset_z,110.)))
		drift_mat.set_shader_parameter("wind",wind)
		drift_mat.set_shader_parameter("tint",Color("bce2ed").lerp(Color("8fb4d7"),ocean.dark).lightened(sky.flash))
	var rain := sky.rain if sailing else .0
	boat.paint.set_shader_parameter("wetness",minf(1.,rain+boat.impact*.56))
	boat.paint.set_shader_parameter("ambient_level",minf(1.,light))
	showers.visible = rain>.02
	if showers.visible:
		showers.position = camera.position
		rain_mat.set_shader_parameter("elapsed",t)
		rain_mat.set_shader_parameter("density",clampf(rain*1.33,.0,1.))
		rain_mat.set_shader_parameter("translation",Vector3(fposmod(ocean.field.offset_x,44.),0.,fposmod(ocean.field.offset_z,44.)))
		rain_mat.set_shader_parameter("brightness",light)
		rain_mat.set_shader_parameter("cabin",smoothstep(.8,1.,camera.zoom)*boat.glass_lift)
	ocean.water.set_shader_parameter("lamps",Vector2(float(boat.lamp_on),boat.beam.spot_range/boat.scale_factor))
	var s := boat.scale_factor
	if boat.glass_pane.material_override!=glass_mat:
		boat.glass_pane.material_override = glass_mat
		boat.glass_pane.visible = true
	glass_mat.set_shader_parameter("rain",rain)
	glass_mat.set_shader_parameter("elapsed",t)
	glass_mat.set_shader_parameter("wiper",float(boat.wipers and boat.glass_lift>=1.))
	glass_mat.set_shader_parameter("blade_angle",boat.blade.rotation.z)
	glass_mat.set_shader_parameter("sweep_phase",boat.sweep_clock)
	glass_mat.set_shader_parameter("lift",boat.glass_lift)
	glass_mat.set_shader_parameter("light_level",light)
	glass_mat.set_shader_parameter("visibility",1.0 if sailing else .8)
	var speed := clampf(boat.speed/8.,0.,1.1)
	speed *= boat.waterline.x
	spray.visible = sailing and (speed>.15 or boat.impact>.1) and boat.wet>1
	if spray.visible:
		spray.transform = boat.transform
		spray_mat.set_shader_parameter("heavy",boat.impact)
		spray_mat.set_shader_parameter("elapsed",t)
		spray_mat.set_shader_parameter("light_level",light)
		spray_mat.set_shader_parameter("speed",speed)
		spray_mat.set_shader_parameter("deck_scale",s)
