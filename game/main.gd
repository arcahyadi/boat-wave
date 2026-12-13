extends Node3D

const AUTO_PICKUP_RANGE := 5.0
const AUTO_PICKUP_KINDS := ["crate","part"]

var ocean := OceanView.new()
var camera := ChaseView.new()
var boat: Skiff = preload("res://boat/skiff.tscn").instantiate()
var controls := HelmInput.new()
var audio := SeaAudio.new()
var world := Encounters.new()
var atmosphere := WeatherFX.new()
var line := FishingRig.new()
var voyage := Voyage.new()
var saves := SlotStore.new()
var harbor: HarborServices
var prefs: Dictionary
var ui := DeckUI.new()
var hud := WheelHUD.new()
var page := "title"
var playing := false
var new_creative := false
var partner := {}
var capturing := false
var title_time := 0.
var auto_elapsed := 0.
var lock_ticks := 0
var needs_save := false
var latest_safe := Rect2()
var controller_delay := 0.
var initialized := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	boat.process_mode = Node.PROCESS_MODE_PAUSABLE
	prefs = saves.settings()
	get_tree().auto_accept_quit = false
	ocean.quality = prefs.quality
	add_child(ocean)
	add_child(audio)
	add_child(world)
	add_child(atmosphere)
	add_child(line)
	add_child(camera)
	boat.field = ocean.field
	add_child(boat)
	boat.slam.connect(_land)
	world.collision.connect(_collision)
	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)
	ui.app = self
	hud.app = self
	ui_layer.add_child(ui)
	ui_layer.add_child(hud)
	harbor = HarborServices.new(saves,_active_voyage,save_game.bind(false))
	harbor.notice.connect(hud.tell)
	harbor.changed.connect(_shop_changed)
	_apply_preferences()
	_fit_view()
	get_viewport().size_changed.connect(_resize)
	initialized = true
	to_title()

func _fit_view() -> void:
	var window := get_window()
	var real_size := window.size
	if real_size.x<1 or real_size.y<1:
		return
	var aspect := float(real_size.x)/real_size.y
	var design := Vector2i(420,710) if aspect<.95 else Vector2i(1040,675)
	if aspect>=.95 and aspect<1.32:
		design = Vector2i(800,675)
	if window.content_scale_size!=design:
		window.content_scale_size = design
	latest_safe = Rect2(Vector2.ZERO,get_viewport().get_visible_rect().size)
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var ratio := latest_safe.size/Vector2(real_size)
		if safe.has_area():
			latest_safe = latest_safe.intersection(Rect2(safe.position*ratio,safe.size*ratio))

func safe_rect() -> Rect2:
	return latest_safe if latest_safe.has_area() else get_viewport().get_visible_rect()

func _resize() -> void:
	_fit_view()
	hud.release()
	if ui.visible:
		ui.refresh.call_deferred()

func _apply_preferences() -> void:
	camera.comfortable = prefs.comfort
	AudioServer.set_bus_mute(0,prefs.volume<=0.)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,prefs.volume)))
	if ocean.quality!=prefs.quality:
		ocean.set_quality(prefs.quality)
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation([DisplayServer.SCREEN_PORTRAIT,DisplayServer.SCREEN_LANDSCAPE,DisplayServer.SCREEN_SENSOR][prefs.orientation])

func set_pause(screen: String) -> void:
	page = screen
	hud.release()
	get_tree().paused = page!="" or hud.photo
	if not playing:
		get_tree().paused = true
	if page!="":
		hud.clean_mode = false

func to_title() -> void:
	playing = false
	line.visible = false
	needs_save = false
	partner = {}
	hud.photo = false
	hud.clean_mode = false
	hud.toast_time = 0.
	lock_ticks = 0
	voyage = Voyage.new()
	title_time = 0.
	ocean.field = voyage.field
	ocean.water.set_shader_parameter("surf",Vector4.ZERO)
	ocean.water.set_shader_parameter("coast",Vector4.ZERO)
	ocean.field.set_sea(.59)
	ocean.field.tick(2.4)
	ocean.sun_heading = .755
	ocean.illuminate(17.47,0.,.0,0)
	boat.field = ocean.field
	boat.freeze = true
	boat.set_boat(0,0)
	boat.set_lamps(true)
	world.start(voyage.chart,ocean.field,{})
	ui.show_page("title",false)
	_title_view(.0)

func _title_view(dt: float) -> void:
	title_time += dt
	ocean.field.tick(dt)
	var h := ocean.field.height(Vector2.ZERO)
	boat.position = Vector3(0,h,0)
	boat.rotation = Vector3(.036*sin(title_time*.84),.94+.075*sin(title_time*.18),.067*cos(title_time*.77))
	camera.panorama(boat,title_time)
	ocean.sync(boat.position,boat.forward(),0.)
	atmosphere.update(ocean,boat,voyage.sky,camera,false)

func begin(slot: int, from_save: bool, seed_value := 0) -> void:
	var game: Voyage
	if from_save:
		var data := saves.read(slot)
		if data.is_empty():
			hud.tell(saves.message)
			return
		game = saves.restore(data,slot,boat)
		if saves.recovered:
			hud.tell(saves.message)
	else:
		if saves.exists(slot):
			hud.tell("Slot sudah terisi")
			return
		game = Voyage.new(seed_value if seed_value!=0 else randi_range(1,2147483646),new_creative)
		game.slot = slot
		boat.field = game.field
		game.sky.step(0.,game.field,game.chart,Vector2.ZERO)
		boat.place(Transform3D(Basis.IDENTITY,Vector3(0,game.field.height(Vector2.ZERO),0)))
		boat.engine = true
		boat.set_lamps(false)
		boat.wipers = false
		game.fit(boat)
	voyage = game
	_apply_owned_paint()
	voyage.notice.connect(hud.tell)
	voyage.updated.connect(_refresh_boat)
	voyage.snapshot_needed.connect(_mark_save)
	voyage.wrecked.connect(_wreck)
	ocean.field = voyage.field
	ocean.sun_heading = 0.
	world.start(game.chart,game.field,game.d.used)
	boat.freeze = false
	boat.throttle = 0.
	boat.rudder = 0.
	boat.command = Vector2.ZERO
	boat.transform = boat._placement
	boat.linear_velocity = boat._velocity
	boat.angular_velocity = boat._angular
	lock_ticks = 2
	camera.reset()
	camera.desired = .18
	voyage.sky.draw_sky(ocean)
	playing = true
	auto_elapsed = 0.
	hud.photo = false
	hud.clean_mode = false
	ui.show_page("",false)
	_mark_save()
	if not from_save:
		hud.tell("Peti pertama menunggu di depan haluan")
		save_game(false)

func _active_voyage() -> Voyage:
	return voyage

func _apply_owned_paint() -> void:
	if harbor.owns_paint() and HarborServices.DAWN not in voyage.d.skins:
		voyage.d.skins.append(HarborServices.DAWN)
		_mark_save()

func _shop_changed() -> void:
	if playing:
		_apply_owned_paint()
	if page in ["shop","pause","skin"]:
		ui.refresh()

func _refresh_boat() -> void:
	voyage.fit(boat)
	needs_save = true

func _mark_save() -> void:
	needs_save = true

func _wreck() -> void:
	lock_ticks = 2
	camera.reset()
	save_game(false)

func save_game(show := true) -> bool:
	if not playing:
		return true
	var ok := saves.write(voyage.slot,saves.snapshot(voyage,boat))
	if show or not ok:
		hud.tell(saves.message)
	auto_elapsed = 0.
	needs_save = false
	return ok

func _notification(what: int) -> void:
	if not initialized:
		return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if save_game(false):
			initialized = false
			audio.stop_all()
			await get_tree().create_timer(.16,true,false,true).timeout
			get_tree().quit()
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if playing:
			hud.release()
			save_game(false)
			if OS.has_feature("mobile") and page=="":
				ui.show_page("pause")
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()

func _land(force: float) -> void:
	if playing and page=="":
		if force>.41:
			voyage.hit(force*9.)
		audio.play("slam",force*.72)
		_buzz(force)

func _collision(_kind: String, speed: float) -> void:
	audio.play("slam",.61)
	voyage.hit(speed*2.35)
	_buzz(clampf(speed/8.,.1,1.))

func _buzz(level: float) -> void:
	if not prefs.vibration:
		return
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(int(25.+level*65.))
	if controls.pad:
		for device in Input.get_connected_joypads():
			Input.start_joy_vibration(device,level*.25,level*.54,.11)

func _physics_process(delta: float) -> void:
	if not playing or page!="" or hud.photo:
		return
	if lock_ticks>0:
		lock_ticks -= 1
		return
	var request := controls.move()
	if request.length()>.055:
		voyage.pilot = false
		if voyage.fishing!="":
			voyage.fishing = ""
	if voyage.pilot and boat.engine:
		var error := angle_difference(boat.forward().angle(),voyage.course)
		request = Vector2(clampf(error*2.8,-1.,1.),.81)
	boat.command = request
	voyage.step(delta,boat)
	recenter()
	world.update(boat,voyage.sky,delta)
	_auto_pickup()
	auto_elapsed += delta
	if auto_elapsed>=60. or needs_save:
		save_game(false)

func _auto_pickup() -> void:
	if not playing or page!="" or hud.photo or get_tree().paused or not bool(prefs.get("auto_pickup",false)):
		return
	var ready: Array[Dictionary] = []
	for entry: Dictionary in world.active.values():
		if entry.get("kind","") in AUTO_PICKUP_KINDS and entry.has("dist") and float(entry.dist)<=AUTO_PICKUP_RANGE:
			ready.append(entry)
	if ready.size()>1:
		ready.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.dist)<float(b.dist))
	for entry in ready:
		if voyage.salvage(entry):
			world.remove(entry.id)
			audio.play("click",.18)

func recenter() -> void:
	if boat._pending:
		return
	var pos := boat.position
	if absf(pos.x)<768. and absf(pos.z)<768.:
		return
	var shift := Vector3(roundf(pos.x/1024.)*1024.,0.,roundf(pos.z/1024.)*1024.)
	var pose := boat.transform
	pose.origin -= shift
	boat.place(pose,boat.linear_velocity,boat.angular_velocity)
	boat.transform = pose
	ocean.field.rebase(Vector2(shift.x,shift.z))
	camera.position -= shift

func _process(delta: float) -> void:
	audio.mix_voyage(delta,self)
	if not playing:
		_title_view(delta)
		return
	if page=="":
		if not hud.photo:
			voyage.sky.draw_sky(ocean)
		var aim := Input.get_vector("look_l","look_r","look_u","look_d",.21)
		if aim.length()>.01:
			camera.look(aim*delta*340.)
		camera.follow(boat,delta)
		ocean.water.set_shader_parameter("surf",world.surf)
		ocean.water.set_shader_parameter("coast",world.sandbar)
		ocean.sync(boat.position,boat.forward(),boat.speed,boat.scale_factor)
		boat.animate(voyage.d.fuel/voyage.max_fuel(),voyage.d.hull*.01)
		line.update(voyage,boat)
		atmosphere.update(ocean,boat,voyage.sky,camera,true)

func _back() -> void:
	if page=="title":
		return
	if page!="":
		ui.back()
	elif hud.photo:
		pressed("photo")
	elif hud.clean_mode:
		hud.clean_mode = false
	else:
		ui.show_page("pause")

func _input(event: InputEvent) -> void:
	if not initialized:
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		controls.pad = true
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		controls.pad = false
	if event.is_action_pressed("menu") or (page!="" and event.is_action_pressed("ui_cancel")):
		_back()
		get_viewport().set_input_as_handled()
		return
	if page!="" or not playing:
		return
	if event is InputEventScreenTouch:
		hud.tap(event.index,event.position,event.pressed)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		hud.drag(event.index,event.position,event.relative)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT:
			hud.tap(-1,event.position,event.pressed)
			get_viewport().set_input_as_handled()
		elif event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:
				camera.desired = minf(camera.desired+.17,1.)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
				camera.desired = maxf(camera.desired-.17,.0)
		return
	if event is InputEventMouseMotion:
		if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			camera.look(event.relative)
		elif event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			hud.drag(-1,event.position,event.relative)
		return
	if hud.photo:
		if event.is_action_pressed("collect") or event.is_action_pressed("ui_accept"):
			pressed("shutter")
		if event.is_action_pressed("photo"):
			pressed("photo")
		return
	for action in ["camera","engine","horn","lamps","wipe","cast","collect","journal","upgrade","radio","photo","pilot","save","hide_ui"]:
		if event.is_action_pressed(action):
			pressed(action)
			get_viewport().set_input_as_handled()
			return
	if voyage.d.creative:
		for action in ["wave","cross_wave","rescue","markers","weather"]:
			if event.is_action_pressed(action):
				pressed(action)

func pressed(cmd: String) -> void:
	audio.play("click",.18)
	var v := voyage
	var d := v.d
	var pair := cmd.split(":",true,1)
	var arg := pair[1] if pair.size()>1 else ""
	var n := int(arg)
	var pos := Vector2(boat.position.x,boat.position.z)
	match pair[0]:
		"menu":
			_back()
		"back","cancel":
			ui.back()
		"resume":
			ui.show_page("")
		"mode":
			new_creative = arg=="creative"
			ui.show_page("slots")
		"start","load":
			begin(n,cmd.begins_with("load"))
		"leave":
			if save_game(false):
				to_title()
		"delete":
			ui.erase_slot = n
			ui.show_page("erase")
		"confirm_delete":
			if not saves.erase(ui.erase_slot):
				hud.tell("Tidak bisa menghapus slot")
			ui.back()
		"offer":
			if playing and page=="shop":
				if not harbor.offer(arg):
					hud.tell("Penawaran belum tersedia.")
				ui.refresh()
		"pagefish":
			ui.picked_fish = posmod(ui.picked_fish+n,Catalog.FISH.size())
			ui.refresh()
		"entry":
			if n in range(Catalog.FISH.size()):
				ui.picked_fish = n
				ui.show_page("species")
		"upgrade":
			ui.show_page("gear")
		"pick":
			ui.picked_upgrade = arg
			ui.show_page("buy")
		"install":
			if v.upgrade(ui.picked_upgrade,arg=="part"):
				ui.back()
		"select":
			v.select(n,page=="skin")
			ui.refresh()
		"item":
			v.inventory(arg)
			ui.refresh()
		"mission":
			v.mission()
			ui.refresh()
		"save":
			save_game()
		"volume","pref","station":
			if pair[0]=="volume":
				prefs.volume = clampf(prefs.volume+n*.1,0.,1.)
			elif pair[0]=="station":
				prefs.music = n
			elif arg in ["quality","orientation"]:
				prefs[arg] = (prefs[arg]+1)%3
			else:
				prefs[arg] = not prefs[arg]
			_apply_preferences()
			if not saves.write_settings(prefs):
				hud.tell("Tidak bisa menyimpan pengaturan")
			ui.refresh()
		"camera":
			if page!="":
				ui.show_page("")
			camera.toggle()
		"hide_ui":
			hud.clean_mode = not hud.clean_mode
		"album":
			ui.photo_index += n
			ui.refresh()
		"photos":
			ui.photo_index = 0
			ui.show_page("photos")
		"photo":
			hud.photo = not hud.photo
			hud.clean_mode = false
			ui.show_page("")
		"shutter":
			take_photo()
		"pilot":
			if v.rank("pilot")==0:
				hud.tell("Pasang autopilot di Bengkel")
				return
			v.pilot = not v.pilot
			v.course = boat.forward().angle()
			boat.engine = true
			if page!="":
				ui.show_page("")
		"engine","lamps","wipe","horn":
			if cmd=="engine":
				boat.engine = not boat.engine
				v.pilot = false
			elif cmd=="lamps":
				boat.set_lamps(not boat.lamp_on)
			elif cmd=="wipe":
				boat.wipers = not boat.wipers
			elif cmd=="horn":
				audio.play("horn",.45)
			if page!="":
				ui.refresh()
		"cast":
			v.fish_action(boat.speed)
		"collect":
			partner = world.nearest
			if partner.is_empty():
				hud.tell("Dekati objek untuk berinteraksi")
			elif partner.kind in OceanChart.SUPPLIES:
				if v.salvage(partner):
					world.remove(partner.id)
			elif partner.kind in OceanChart.TRADERS:
				ui.show_page("trade")
			elif partner.kind=="island":
				ui.show_page("island")
			elif partner.kind=="whale":
				pressed("photo")
		"take":
			v.salvage(partner)
			ui.refresh()
		"assist","rescue":
			v.recover(boat)
			ui.show_page("")
		"wave","cross_wave","time","weather","spawn","region","markers":
			if not d.creative:
				return
			match pair[0]:
				"wave","cross_wave":
					var dir := -boat.forward()
					v.field.trigger_rogue(pos,dir if cmd=="wave" else dir.rotated(PI*.5))
					hud.tell("Ombak raksasa mendekat")
				"time":
					v.sky.force_day(float(arg))
				"weather":
					v.sky.override_state = n if arg!="" else (v.sky.state+1)%8
				"spawn":
					var offset := 33. if arg=="island" else 16.
					world.sandbox(arg,pos+boat.forward()*offset)
				"region":
					_jump_to((v.sky.region+1)%7)
				"markers":
					ocean.toggle_markers()
			ui.show_page("")
		_:
			if DeckUI.HEADINGS.has(cmd):
				ui.show_page(cmd)

func _jump_to(target: int) -> void:
	for i in 500:
		if voyage.chart.region(0.,-i*2200.)==target:
			var field := ocean.field
			field.rebase(Vector2(-field.offset_x,-i*2200.-field.offset_z))
			var t := Transform3D(Basis.IDENTITY,Vector3(0,field.height(Vector2.ZERO),0))
			boat.place(t)
			boat.transform = t
			world.start(voyage.chart,field,voyage.d.used)
			camera.reset()
			hud.tell(OceanChart.BIOMES[target])
			return

func take_photo() -> void:
	if capturing or not hud.photo or DisplayServer.get_name()=="headless":
		return
	capturing = true
	hud.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not playing or page!="" or not hud.photo:
		capturing = false
		return
	var success := saves.write_photo(get_viewport().get_texture().get_image())
	capturing = false
	if success:
		voyage.d.photos += 1
		var bonus := false
		for mark in world.active.values():
			if mark.kind!="whale" or not mark.has("dist") or mark.dist>65. or not mark.node.visible:
				continue
			var p: Vector3 = mark.node.position
			if p.y+.8<voyage.field.height(Vector2(p.x,p.z)) or not camera.is_position_in_frustum(p):
				continue
			var stamp := "photo/"+str(mark.id)
			if not voyage.d.used.has(stamp):
				voyage.d.used[stamp] = true
				voyage.award("photo")
				voyage.gain(2500,5)
				bonus = true
				break
		if save_game(false):
			hud.tell("Foto paus tersimpan   ·   +$25" if bonus else "Foto tersimpan di Buku pelaut")
	else:
		hud.tell("Gagal menyimpan foto")
