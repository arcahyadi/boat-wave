class_name Skiff
extends RigidBody3D

signal slam(strength: float)

const LENGTH_SCALE := [1.,1.14,1.29,1.45,1.60,1.80]
const DRAFT := .37
const PROBES := [
	Vector3(-.63,-DRAFT,-2.12),Vector3(.63,-DRAFT,-2.12),
	Vector3(-1.0,-DRAFT,-.74),Vector3(1.,-DRAFT,-.74),
	Vector3(-.98,-DRAFT,.74),Vector3(.98,-DRAFT,.74),
	Vector3(-.87,-DRAFT,2.12),Vector3(.87,-DRAFT,2.12)]
var field: SeaField
var model: Node3D
var paint := Forge.paint()
var lantern := OmniLight3D.new()
var beam := SpotLight3D.new()
var needles: Array[Node3D] = []
var compass: Node3D
var scale_factor := 1.0
var throttle := 0.0
var rudder := 0.0
var command := Vector2.ZERO
var engine := true
var lamp_on := false
var wipers := false
var glass_up := false
var glass_lift := 0.0
var sweep_clock := 0.0
var glass_pivot: Node3D
var glass_pane := MeshInstance3D.new()
var blade: Node3D
const SWING_TIME := .58
const PARK := 1.48
var speed := 0.0
var top_speed := 8.1
var thrust_ratio := 1.0
var rudder_gain := 1.0
var stability := 1.0
var wind := Vector2.ZERO
var burden := 0.0
var wet := 0
# Visual contact weights from the existing buoyancy samples, bow then stern.
var waterline := Vector2.ZERO
var impact := 0.0
var model_id := 0
var skin_id := 0
var _cooldown := .0
var _pending := false
var _placement := Transform3D.IDENTITY
var _velocity := Vector3.ZERO
var _angular := Vector3.ZERO

func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.484,.82)
	glass_pane.mesh = sheet
	glass_pane.position = Vector3(0,.41,0)
	glass_pane.visible = false
	glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lantern)
	add_child(beam)
	lantern.light_color = Color("ffb34e")
	lantern.light_energy = 1.5
	lantern.omni_range = 3.1
	beam.light_color = Color("fff2ca")
	beam.light_energy = 6.0
	beam.spot_range = 38.
	beam.spot_angle = 30.
	beam.rotation.x = -.15
	set_boat(0,0)
	set_lamps(false)

func set_lamps(on: bool) -> void:
	lamp_on = on
	if model:
		model.get_node("Dials").material_override.set_shader_parameter("backlight",float(on))
	paint.set_shader_parameter("lights",1.0 if on else 0.0)
	beam.visible = on
	lantern.visible = on

func set_boat(tier: int, skin: int) -> void:
	if model_id!=tier:
		wipers = false
		sweep_clock = 0.
		glass_lift = 1. if tier!=0 or glass_up else 0.
	if model:
		model.queue_free()
	model_id = tier
	skin_id = skin
	scale_factor = LENGTH_SCALE[tier]
	model = Shipyard.new().ship(tier,skin,paint)
	model.scale = Vector3.ONE*scale_factor
	add_child(model)
	glass_pivot = model.get_node("Windshield")
	if glass_pane.get_parent():
		glass_pane.get_parent().remove_child(glass_pane)
	glass_pivot.add_child(glass_pane)
	blade = glass_pivot.get_node("Wiper")
	update_glass(0.)
	set_lamps(lamp_on)
	needles.clear()
	for i in 5:
		needles.append(model.get_node("Dial%d"%i))
	compass = model.get_node("Compass")
	lantern.position = Vector3(-.51,1.97,.84)*scale_factor
	beam.position = Vector3(0,2.50,-1.65)*scale_factor
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.17,1.12,5.57)*scale_factor
	$Hull.shape = shape
	mass = 900.*pow(scale_factor,3.)
	inertia = Vector3(2750.,3010.,755.)*pow(scale_factor,5.)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.,-.08,0.)*scale_factor

func reset_glass(raised: bool, wipe: bool) -> void:
	glass_up = raised or (wipe and model_id==0)
	glass_lift = 1. if model_id!=0 or glass_up else 0.
	wipers = wipe
	sweep_clock = 0.
	update_glass(0.)

func toggle_glass() -> void:
	if model_id!=0:
		return
	glass_up = not glass_up
	if not glass_up:
		wipers = false
		sweep_clock = 0.

func toggle_wipers() -> void:
	wipers = not wipers
	if wipers and model_id==0:
		glass_up = true
	sweep_clock = 0.

func update_glass(dt: float) -> void:
	var target := 1. if glass_up or model_id!=0 else 0.
	glass_lift = move_toward(glass_lift,target,dt/SWING_TIME)
	glass_pivot.rotation.x = -PI*.5*(1.-smoothstep(0.,1.,glass_lift))
	if wipers and glass_lift>=1.:
		sweep_clock += dt*5.25
		if sweep_clock>=TAU*2.:
			sweep_clock -= TAU
		blade.rotation.z = .75+.73*cos(sweep_clock)
	else:
		blade.rotation.z = PARK

func forward() -> Vector2:
	return Vector2(-basis.z.x,-basis.z.z).normalized()

func place(pose: Transform3D, velocity := Vector3.ZERO, angular := Vector3.ZERO) -> void:
	_pending = true
	_placement = pose
	_velocity = velocity
	_angular = angular
	_cooldown = 1.2
	impact = 0.0
	waterline = Vector2.ZERO

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not field:
		return
	if _pending:
		_pending = false
		state.transform = _placement
		state.linear_velocity = _velocity
		state.angular_velocity = _angular
	var dt := state.step
	var hull := state.transform
	var b := hull.basis
	var fwd := Vector3(-b.z.x,0.,-b.z.z).normalized()
	var right := fwd.cross(Vector3.UP)
	var relative := state.linear_velocity - Vector3(field.flow.x,0.,field.flow.y)
	var head := relative.dot(fwd)
	var lateral := relative.dot(right)
	speed = Vector2(state.linear_velocity.x,state.linear_velocity.z).length()
	var gas := clampf(command.y,-.43,1.0) if engine else 0.
	throttle = move_toward(throttle,gas,dt*1.36)
	rudder = move_toward(rudder,command.x,dt*3.0)
	var heaviest := 0.0
	var wetted := 0
	var contacts := Vector2.ZERO
	var draft := DRAFT*scale_factor
	var g := state.total_gravity.length()
	var weight := mass*g
	for point: Vector3 in PROBES:
		var lever := b*(point*scale_factor)
		var wp := hull.origin+lever
		var sampled := field.sample(Vector2(wp.x,wp.z))
		var immersion := sampled.x-wp.y
		if immersion<=0.0:
			continue
		wetted += 1
		var vertical := relative.y+state.angular_velocity.cross(lever-b*center_of_mass).y
		var strike := sampled.y-vertical
		heaviest = maxf(heaviest,strike)
		# V = probe area x submerged depth. Eight volumes together displace the
		# resting boat mass at design draft. Damping tends to zero on emergence.
		var ratio := immersion/draft
		if point.z<0.:
			contacts.x += minf(1.,ratio)
		else:
			contacts.y += minf(1.,ratio)
		var lift := ratio + strike*.59*minf(1.,ratio*1.8)
		state.apply_force(Vector3.UP*weight/PROBES.size()*clampf(lift,0.,3.45),lever)
	wet = wetted
	waterline = (contacts*.35).clamp(Vector2.ZERO,Vector2.ONE)
	var water_contact := minf(1.,wetted*.22)
	var prop := throttle * thrust_ratio * 2.58 * maxf(0.,b.y.y)
	var drag := head*(.075 + absf(head)*(2.58-.075*top_speed)/(top_speed*top_speed))
	var side_drag := lateral*(1.65+absf(lateral)*.29)
	var rudder_lift := -rudder * clampf(head*.21+throttle*.31,-.64,1.)*rudder_gain
	var current_force := fwd*(prop-drag)-right*side_drag
	state.apply_central_force(mass*(current_force*water_contact+Vector3(wind.x,-burden*g,wind.y)))
	var omega := b.inverse()*state.angular_velocity
	var torque := Vector3(-omega.x*.72, rudder_lift*1.12-omega.y*1.71, -omega.z*1.65*stability+rudder_lift*.26)
	state.apply_torque(b*(torque*inertia)*water_contact)
	state.apply_central_force(Vector3.DOWN*maxf(relative.y,0.)*mass*.26)
	_cooldown -= dt
	impact = move_toward(impact,0.,dt*1.7)
	if heaviest>3.25 and _cooldown<=0.0:
		impact = clampf((heaviest-3.)/5.,.08,1.)
		_cooldown = .72
		slam.emit(impact)

func animate(fuel := 1., hull := 1.) -> void:
	var values := [fuel,clampf(speed/top_speed,0.,1.),.5+rudder*.5,
		.11+.89*absf(throttle) if engine else 0.,hull]
	for i in 5:
		needles[i].rotation.z = lerpf(2.24,-2.24,values[i])
	compass.rotation.y = forward().angle()+PI*.5
	model.get_node("Helm").rotation.z = -rudder*2.2
