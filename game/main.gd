extends Node3D

var ocean := OceanView.new()
var camera := ChaseView.new()
var boat: Skiff = preload("res://boat/skiff.tscn").instantiate()
var controls := HelmInput.new()
var title := false

func _ready() -> void:
	add_child(ocean)
	add_child(camera)
	boat.field = ocean.field
	boat.position.y = ocean.field.height(Vector2.ZERO)
	add_child(boat)
	var args := OS.get_cmdline_user_args()
	if "title" in args:
		title = true
		boat.rotation.y = 1.05
	if "helm" in args:
		camera.desired = 1.0
	if "rough" in args:
		ocean.field.set_sea(1.75)
		ocean.illuminate(9.,.65,.0,1)
	if "ride" in args:
		boat.linear_velocity = Vector3(0.,0.,-7.)

func _physics_process(delta: float) -> void:
	ocean.field.tick(delta)
	boat.command = controls.move()

func _process(delta: float) -> void:
	ocean.sync(boat.position,boat.forward(),boat.speed,boat.scale_factor)
	boat.animate()
	if title:
		camera.panorama(boat,ocean.field.elapsed)
	else:
		camera.follow(boat,delta)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera"):
		camera.toggle()
	if event.is_action_pressed("wave") or event.is_action_pressed("cross_wave"):
		var incoming := -boat.forward()
		if event.is_action_pressed("cross_wave"):
			incoming = incoming.rotated(PI*.5)
		ocean.field.trigger_rogue(Vector2(boat.position.x,boat.position.z),incoming)
	if event.is_action_pressed("engine"):
		boat.engine = not boat.engine
	if event.is_action_pressed("markers"):
		ocean.toggle_markers()
	if event.is_action_pressed("rescue"):
		boat.place(Transform3D(Basis.IDENTITY,Vector3(boat.position.x,ocean.field.height(Vector2(boat.position.x,boat.position.z)),boat.position.z)))
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			camera.desired = minf(camera.desired+.17,1.)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			camera.desired = maxf(camera.desired-.17,.0)
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		camera.look(event.relative)
