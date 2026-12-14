class_name ChaseView
extends Camera3D

var zoom := .2
var desired := .2
var orbit := 0.
var pitch := 0.0
var follow_yaw := 0.0
var smooth_y := 0.
var clearance := 0.
var comfortable := true
var _fresh := true

func _ready() -> void:
	current = true
	near = .036
	far = 2600.

func reset() -> void:
	_fresh = true
	orbit = 0.
	pitch = 0.

func toggle() -> void:
	desired = .18 if desired>.8 else 1.
	orbit = 0.
	pitch = 0.

func look(delta: Vector2) -> void:
	orbit -= delta.x*.004
	pitch = clampf(pitch+delta.y*.003,-.24,.64)
	if zoom > .8:
		orbit = clampf(orbit,-1.16,1.16)

func follow(boat: Skiff, dt: float) -> void:
	var ratio := get_viewport().get_visible_rect().size.aspect()
	var slim := clampf((1.15-ratio)*1.7,0.,1.)
	var heading := boat.forward()
	var yaw := atan2(-heading.x,-heading.y)
	if _fresh:
		clearance = 0.
		smooth_y = boat.position.y
		follow_yaw = yaw
		zoom = desired
		_fresh = false
	zoom = move_toward(zoom,desired,dt*2.25)
	var inside := smoothstep(.74,1.,zoom)
	var travel := smoothstep(.23,.96,zoom)
	var length := boat.scale_factor
	smooth_y = lerpf(smooth_y,boat.position.y,1.-exp(-dt*5.))
	follow_yaw = lerp_angle(follow_yaw,yaw,1.-exp(-dt*10.))
	var heading_basis := Basis(Vector3.UP,follow_yaw+orbit)
	var stern_range := (12.1-zoom*6.65+slim*2.9)*length
	var altitude := (.287+slim*.062+pitch)
	var focus := boat.position
	focus.y = smooth_y
	var back := heading_basis.z*stern_range*cos(altitude)
	var chase := focus + back + Vector3.UP*(1.05*length+stern_range*sin(altitude))
	var helm := boat.to_global(Vector3(0,1.828,.155)*length)
	var tunnel := boat.to_global(Vector3(0,1.79,3.75)*length)
	var path := chase.lerp(tunnel,smoothstep(.37,.74,zoom)).lerp(helm,inside)
	# Lift the line of sight over a crest between the stern and the lens.
	# Aim down by the same angle to keep the vessel inside the lower third.
	var target := boat.position+Vector3.UP*length*1.32
	var lift := .0
	var probes := 1 if zoom>.83 else 4
	for i in range(1,probes+1):
		var u := float(i)/probes
		var point := target.lerp(path,u)
		var crest := boat.field.height(Vector2(point.x,point.z))
		lift = maxf(lift,(crest+.57-point.y)/u)
	clearance = maxf(lift,lerpf(clearance,lift,1.-exp(-dt*3.25)))
	# At the helm, the eye belongs to the cabin. Wave clearance is useful
	# outside the stern, but should never lift the eye through the roof.
	path.y += clearance*(1.-smoothstep(.48,.74,zoom))
	var aim := -heading_basis.z + Vector3.DOWN*(lerpf(.175+slim*.009,.078,travel)+pitch+clearance/maxf(stern_range,1.))
	var look_basis := Basis.looking_at(aim.normalized(),Vector3.UP)
	var tilt := Basis(Vector3.RIGHT,-.132-pitch)
	var helm_view := boat.basis*Basis(Vector3.UP,orbit)*tilt
	var level_view := Basis(Vector3.UP,yaw+orbit)*tilt
	var soft := level_view.slerp(helm_view.orthonormalized(),.45 if comfortable else .86)
	global_transform = Transform3D(look_basis.slerp(soft,inside),path)
	fov = lerpf(51.+slim*17.,72.+slim*18.,travel)

func panorama(boat: Skiff, t: float) -> void:
	var ratio := get_viewport().get_visible_rect().size.aspect()
	var slim := 1.-smoothstep(.62,1.16,ratio)
	var target := boat.position
	target.y *= .65
	var anchor := Vector3(-.47+sin(t*.08)*.34, 2.74+sin(t*.37)*.13, 11.5+slim*1.7)
	var bias := Vector3(-3.13*(1.-slim), 1.56+slim*.5, 0.)
	look_at_from_position(target+anchor,target+bias)
	fov = 42.+slim*17.
