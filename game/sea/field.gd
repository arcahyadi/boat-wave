class_name SeaField
extends RefCounted

## Coordinates use +X east and -Z north. Wave height and velocity are sampled
## at the same displaced world position used by the mesh, in metres and m/s.
const COUNT := 6
const LENGTHS := [72.0, 39.0, 25.0, 15.0, 8.5, 4.8]
const HEIGHTS := [1.12, 0.54, 0.34, 0.20, 0.10, 0.052]
const ANGLES := [0.0, 0.64, -0.49, 1.31, -0.22, -1.25]
const SEEDS := [0.0, 2.9, 1.3, 0.4, 3.2, 4.62]
var waves := PackedVector4Array()
var phase := PackedFloat32Array()
var frequency := PackedFloat32Array()
var lag_rotation := PackedVector4Array()
var steepness := 0.54
var strength := 0.65
var angle := 0.27
var elapsed := 0.0
var offset_x := 0.0
var offset_z := 0.0
var single := false
var rogue_dir := Vector2.DOWN
var rogue_line := 0.0
var rogue_time := -1.0
var rogue := Vector4.ZERO
var flow := Vector2.ZERO

func _init() -> void:
	waves.resize(COUNT)
	phase.resize(COUNT)
	frequency.resize(COUNT)
	lag_rotation.resize(COUNT)
	set_sea(strength)

func set_sea(size: float, direction := 0.27, solo := false) -> void:
	strength = clampf(size, 0.0, 2.35)
	angle = direction
	single = solo
	for i in COUNT:
		var k: float = TAU / LENGTHS[i]
		var theta: float = angle + ANGLES[i]
		var amp: float = HEIGHTS[i] * strength
		if solo:
			k = TAU / (39.0 if size < 1.0 else 99.92)
			amp = size * 0.5 if i == 0 else 0.0
		var choppiness := 0.0 if solo else steepness
		waves[i] = Vector4(sin(theta) * k, cos(theta) * k, amp, amp * choppiness)
		frequency[i] = TAU / (5.0 if size < 1.0 else 8.0) if solo else sqrt(9.81 * k)
		# Reconstruct two previous crest positions without extra per-vertex trig.
		var first := frequency[i]*.43
		var second := frequency[i]*1.12
		lag_rotation[i] = Vector4(cos(first),sin(first),cos(second),sin(second))*amp*choppiness*k
	_update_phases()

func rebase(shift: Vector2) -> void:
	offset_x += shift.x
	offset_z += shift.y
	rogue_line -= shift.dot(rogue_dir)
	_update_phases()

func trigger_rogue(at: Vector2, direction: Vector2) -> void:
	rogue_time = 0.0
	rogue_dir = direction.normalized()
	rogue_line = at.dot(rogue_dir) - 132.0
	_update_phases()

func tick(dt: float) -> void:
	elapsed += dt
	if rogue_time >= 0.0:
		rogue_time += dt
		rogue_line += 11.0 * dt
		if rogue_time >= 32.0:
			rogue_time = -1.0
	_update_phases()

func _update_phases() -> void:
	for i in COUNT:
		var w := waves[i]
		phase[i] = fposmod(SEEDS[i] + w.x * offset_x + w.y * offset_z - frequency[i] * elapsed, TAU)
	var gain := smoothstep(0.0, 2.5, rogue_time) * (1.0 - smoothstep(28.0, 32.0, rogue_time))
	rogue = Vector4(rogue_dir.x, rogue_dir.y, rogue_line, gain)

func _pulse(d: float) -> float:
	# A crest and a travelling trough. Shared with the water vertex shader.
	return rogue.w * (6.0 * exp(-d*d/85.0) - 2.0 * exp(-(d+23.0)*(d+23.0)/96.0))

func displaced(p: Vector2) -> Vector3:
	var v := Vector3(p.x, 0.0, p.y)
	for i in COUNT:
		var w := waves[i]
		var a := w.x*p.x + w.y*p.y + phase[i]
		var q := w.w * cos(a) / sqrt(w.x*w.x + w.y*w.y)
		v += Vector3(w.x*q, w.z*sin(a), w.y*q)
	if rogue.w > 0.0:
		v.y += _pulse(Vector2(v.x, v.z).dot(rogue_dir) - rogue_line)
	return v

func sample(p: Vector2) -> Vector2:
	# Invert the horizontal Gerstner offset before sampling. Return (height,
	# vertical water velocity) for the damper on each submerged hull probe.
	var uv := p
	if not single:
		for step in 5:
			var next := p
			for i in COUNT:
				var w := waves[i]
				var a := w.x*uv.x + w.y*uv.y + phase[i]
				next -= Vector2(w.x,w.y) * (w.w * cos(a) / sqrt(w.x*w.x + w.y*w.y))
			if next.distance_squared_to(uv) < 0.000001:
				uv = next
				break
			uv = next
	var result := Vector2.ZERO
	for i in COUNT:
		var w := waves[i]
		var a := w.x*uv.x + w.y*uv.y + phase[i]
		result += Vector2(w.z*sin(a), -w.z*frequency[i]*cos(a))
	if rogue.w > 0.0:
		var d := p.dot(rogue_dir) - rogue_line
		result += Vector2(_pulse(d), 55.0*(_pulse(d-0.1)-_pulse(d+0.1)))
	return result

func height(p: Vector2) -> float:
	return sample(p).x

func update_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("waves", waves)
	mat.set_shader_parameter("phase", phase)
	mat.set_shader_parameter("lag_rotation", lag_rotation)
	mat.set_shader_parameter("rogue", rogue)
	mat.set_shader_parameter("sea_time", fposmod(elapsed, 4096.0))
	mat.set_shader_parameter("chart_offset", Vector2(fposmod(offset_x, 2048.0), fposmod(offset_z, 2048.0)))
