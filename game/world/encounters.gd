class_name Encounters
extends Node3D

signal collision(kind: String, speed: float)
var chart: OceanChart
var sea: SeaField
var material := Forge.paint()
var _forms := {}
var _last_cell := Vector2i(99999999,99999999)
var active := {}
var used := {}
var nearest := {}
var sighting := {}
var surf := Vector4.ZERO
var sandbar := Vector4.ZERO
var cooldown := 0.
var _event := ""
var _event_expires := 0.

func start(world: OceanChart, field: SeaField, taken: Dictionary) -> void:
	for child in get_children():
		child.queue_free()
	active.clear()
	nearest = {}
	sighting = {}
	surf = Vector4.ZERO
	sandbar = Vector4.ZERO
	used = taken
	chart = world
	sea = field
	_last_cell = Vector2i(99999999,99999999)
	_event = ""
	cooldown = 0.

func _mesh(kind: String) -> MeshInstance3D:
	if not _forms.has(kind):
		var shape := MarineProps.new().make(kind,material)
		_forms[kind] = shape.mesh
		shape.free()
	var item := MeshInstance3D.new()
	item.mesh = _forms[kind]
	return item

func spawn(entry: Dictionary) -> void:
	if active.has(entry.id) or (entry.kind in OceanChart.SUPPLIES and used.has(entry.id)):
		return
	var node := _mesh(entry.kind)
	entry.node = node
	if entry.kind=="whale":
		entry.spout = MarineMotion.blowhole()
		node.add_child(entry.spout)
	elif entry.kind in ["island","beacon"]:
		entry.beam = MarineMotion.shaft(entry.kind=="beacon")
		node.add_child(entry.beam)
	entry.phase = (str(entry.id).hash()%628)*.01
	entry.heading = chart.draw(floori(entry.x),floori(entry.z),4)*TAU
	add_child(node)
	active[entry.id] = entry

func remove(id: String) -> void:
	if not active.has(id):
		return
	var item: MeshInstance3D = active[id].node
	item.queue_free()
	active.erase(id)
	if nearest.get("id")==id:
		nearest = {}
	if sighting.get("id")==id:
		sighting = {}

func refresh(center: Vector2) -> void:
	var cell := Vector2i(roundi((center.x+sea.offset_x)/OceanChart.CELL),roundi((center.y+sea.offset_z)/OceanChart.CELL))
	if _last_cell == cell:
		return
	_last_cell = cell
	var keep := {}
	for x in range(cell.x-3,cell.x+4):
		for z in range(cell.y-3,cell.y+4):
			for entry in chart.sector(x,z):
				keep[entry.id] = true
				spawn(entry)
	for id: String in active.keys():
		if not keep.has(id) and id!="apparition" and not id.begins_with("sandbox"):
			remove(id)

func sandbox(kind: String, location: Vector2) -> void:
	var id := "sandbox" + kind
	remove(id)
	# Test encounters in Creative may be spawned again without changing real sectors.
	used.erase(id)
	spawn({"id":id,"kind":kind,"x":sea.offset_x+location.x,"z":sea.offset_z+location.y})
	if kind=="whale":
		active[id].phase = 1.2-sea.elapsed*.51
		active[id].heading = PI*.5
		active[id].spawn_time = sea.elapsed

static func range_for(kind: String) -> float:
	if kind=="island":
		return 39.
	if kind in OceanChart.TRADERS:
		return 22.
	if kind=="whale":
		return 42.
	return 10.

func update(boat: Skiff, weather: MarineWeather, dt: float, fuel_full := false) -> void:
	cooldown = maxf(0.,cooldown-dt)
	var pos := Vector2(boat.position.x,boat.position.z)
	refresh(pos)
	var t := sea.elapsed
	material.set_shader_parameter("lights",1. if weather.night else weather.climate.z*.55)
	material.set_shader_parameter("wetness",weather.rain)
	material.set_shader_parameter("ambient_level",.30 if weather.night else 1.)
	if weather.event!=_event:
		_event = weather.event
		remove("apparition")
		if _event in ["ghost","shadow","beacon"]:
			var spot := pos+boat.forward()*(18. if _event=="shadow" else 79.)
			spawn({"id":"apparition","kind":_event,"x":sea.offset_x+spot.x,"z":sea.offset_z+spot.y})
	var surface_distance := 105.
	var shore_distance := 138.
	surf.w = 0.
	sandbar.w = 0.
	var closest := 1e6
	var interact := 1e6
	var drum_interact := 1e6
	var drum_nearest := {}
	nearest = {}
	sighting = {}
	for entry: Dictionary in active.values():
		var node: Node3D = entry.node
		var p := Vector2(entry.x-sea.offset_x,entry.z-sea.offset_z)
		var kind: String = entry.kind
		var a: float = entry.phase
		var erratic := kind in ["whale","shadow"]
		var direction := Vector2.UP.rotated(-entry.heading)
		var turn := t*.068+a
		if erratic:
			if entry.has("spawn_time"):
				turn = (t-entry.spawn_time)*.068
			# An ellipse keeps the whale moving forwards even at the ends of its route.
			p += direction*26.*sin(turn)+direction.orthogonal()*12.*(cos(turn)-1.)
		var dist := p.distance_to(pos)
		entry.delta = p-pos
		entry.dist = dist
		var land := kind in ["island","beacon"]
		node.visible = dist < (460. if land else 246.)
		if not node.visible:
			continue
		var bob := .0
		var roll := sin(t*1.24+a)*.07
		var yaw: float = entry.heading
		if land:
			bob = 0.
			roll = 0.
		elif erratic:
			var tangent := direction*26.*cos(turn)-direction.orthogonal()*12.*sin(turn)
			yaw = atan2(-tangent.x,-tangent.y)
			bob = sea.height(p)-1.05+sin(t*.51+a)*1.24
			if kind=="shadow":
				bob = sea.height(p)-1.12
				node.scale = Vector3(2.,.78,2.)
			roll = sin(t*.5+a)*.11
		else:
			bob = sea.height(p)
			if kind=="wreck":
				bob -= 1.
				roll += .61
			if kind=="ghost":
				bob += .7
		node.position = Vector3(p.x,bob,p.y)
		node.rotation = Vector3(sin(t*.38+a)*.061 if not land else 0.,yaw,roll)
		if kind=="whale":
			MarineMotion.whale(node,entry.spout,t,a)
			if entry.spout.visible:
				entry.spout.material_override.set_shader_parameter("light_level",.29+weather.flash if weather.night else 1.)
		if land:
			entry.beam.visible = weather.night or weather.climate.z>.31
			entry.beam.rotation.y = t*.61+a
			if dist<shore_distance:
				sandbar = Vector4(p.x,p.y,yaw,1.-smoothstep(95.,138.,dist))
				shore_distance = dist
		elif dist<surface_distance and (kind=="whale" or kind in OceanChart.TRADERS):
			var amount := 1.-smoothstep(84.,105.,dist)
			if kind=="whale":
				amount *= smoothstep(-.8,.36,sin(t*.51+a))
			if amount>.01:
				surf = Vector4(p.x,p.y,yaw,amount)
				surface_distance = dist
		if entry.id=="apparition" or kind in ["ghost","beacon","shadow"]:
			continue
		if kind in OceanChart.OBSTACLES or kind in OceanChart.TRADERS:
			var radius := (19.0 if land else (4.6 if kind in OceanChart.TRADERS else 1.75)) + boat.scale_factor*1.66
			if dist<radius:
				_bump(boat,entry,radius)
		if kind in ["ice","log"] or (kind=="whale" and sin(t*.51+a)<.18):
			continue
		if dist<closest:
			closest = dist
			sighting = entry
		if dist<range_for(kind):
			if fuel_full and kind=="drum":
				if dist<drum_interact:
					drum_interact = dist
					drum_nearest = entry
			elif dist<interact:
				interact = dist
				nearest = entry
	if nearest.is_empty():
		nearest = drum_nearest

func _bump(boat: Skiff,entry: Dictionary,radius: float) -> void:
	var away := -Vector2(entry.delta).normalized()
	var n := Vector3(away.x,0.,away.y)
	var closing := -boat.linear_velocity.dot(n)
	var penetration: float = radius-entry.dist
	if entry.kind=="log" and closing>.35:
		entry.x -= away.x*.13
		entry.z -= away.y*.13
	boat.apply_central_force(n*boat.mass*(penetration*6.0 + maxf(closing,0.)*3.1))
	if closing>1.65 and cooldown<=.0:
		cooldown = 2.
		boat.apply_central_impulse(n*boat.mass*closing*.51)
		collision.emit(entry.kind,closing)
