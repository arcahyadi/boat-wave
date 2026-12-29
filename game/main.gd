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
var save_retry_delay := 0.
var save_fail_count := 0
var save_failed_action := ""
var save_failed_reason := ""
var quitting := false
var _quit_callback := Callable()
var latest_safe := Rect2()
var controller_delay := 0.
var initialized := false
var _mobile := false

func _ready() -> void:
	_mobile = OS.has_feature("mobile")
	process_mode = Node.PROCESS_MODE_ALWAYS
	boat.process_mode = Node.PROCESS_MODE_PAUSABLE
	prefs = saves.settings()
	L10n.apply(String(prefs.get("language","auto")))
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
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
	harbor.notice.connect(_tell)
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
	if quitting:
		return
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
	# Render the 3D world at a lower cost on entry-level hardware. Keep the
	# HUD, touch geometry and photo canvas at native viewport resolution.
	get_viewport().scaling_3d_scale = [.76,.90,1.0][prefs.quality]
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if prefs.quality==0 else Viewport.MSAA_2X
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation([DisplayServer.SCREEN_PORTRAIT,DisplayServer.SCREEN_LANDSCAPE,DisplayServer.SCREEN_SENSOR][prefs.orientation])

func set_pause(screen: String) -> void:
	if quitting:
		return
	page = screen
	if page!="save_fail":
		_clear_save_failure()
	hud.release()
	get_tree().paused = page!="" or hud.photo
	if not playing:
		get_tree().paused = true
	if get_tree().paused:
		boat.command = Vector2.ZERO
	if playing:
		voyage.sync_engine(boat)
	if page!="":
		hud.clean_mode = false

func to_title() -> void:
	if quitting:
		return
	playing = false
	line.visible = false
	needs_save = false
	save_retry_delay = 0.
	save_fail_count = 0
	_clear_save_failure()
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
	boat.reset_glass(false,false)
	boat.set_lamps(true)
	world.start(voyage.chart,ocean.field,{})
	ui.show_page("title",false)
	if harbor!=null:
		harbor.reset()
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
	if quitting:
		return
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
			hud.tell(L10n.t("app.slot.occupied"))
			return
		game = Voyage.new(seed_value if seed_value!=0 else randi_range(1,2147483646),new_creative)
		game.slot = slot
		boat.field = game.field
		game.sky.step(0.,game.field,game.chart,Vector2.ZERO)
		boat.place(Transform3D(Basis.IDENTITY,Vector3(0,game.field.height(Vector2.ZERO),0)))
		boat.engine = true
		boat.set_lamps(false)
		game.fit(boat)
		boat.reset_glass(false,false)
	voyage = game
	if harbor!=null:
		harbor.reset()
	_apply_owned_paint()
	voyage.notice.connect(_tell)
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
	save_retry_delay = 0.
	save_fail_count = 0
	_clear_save_failure()
	hud.photo = false
	hud.clean_mode = false
	ui.show_page("",false)
	_mark_save()
	if not from_save:
		hud.tell(L10n.t("app.voyage.first_crate"))
		save_game(false)

func _active_voyage() -> Voyage:
	return voyage if playing and not quitting else null

func _tell(text: String) -> void:
	if not quitting:
		hud.tell(text)

func _clear_save_failure() -> void:
	save_failed_action = ""
	save_failed_reason = ""

func _apply_owned_paint() -> void:
	if harbor.owns_paint() and HarborServices.DAWN not in voyage.d.skins:
		voyage.d.skins.append(HarborServices.DAWN)
		_mark_save()

func _shop_changed() -> void:
	if quitting:
		return
	if playing:
		_apply_owned_paint()
	if page in ["shop","pause","skin"]:
		ui.refresh()

func _refresh_boat() -> void:
	if quitting:
		return
	voyage.fit(boat)
	needs_save = true

func _mark_save() -> void:
	if quitting:
		return
	needs_save = true

func _wreck() -> void:
	if quitting:
		return
	lock_ticks = 2
	camera.reset()
	save_game(false)

func save_game(show := true) -> bool:
	if quitting:
		return false
	if not playing:
		return true
	var ok := saves.write(voyage.slot,saves.snapshot(voyage,boat))
	if ok:
		auto_elapsed = 0.
		needs_save = false
		save_fail_count = 0
		save_retry_delay = 0.
		if show:
			hud.tell(saves.message)
		return true
	needs_save = true
	save_fail_count += 1
	save_retry_delay = minf(60.,2.*pow(2.,float(mini(save_fail_count-1,5))))
	hud.tell(saves.message)
	return false

func _prompt_save_failure(action: String) -> void:
	if quitting:
		return
	save_failed_action = action
	save_failed_reason = saves.message if saves.message!="" else L10n.t("app.save.write_failed")
	if page=="save_fail":
		ui.refresh()
	else:
		ui.show_page("save_fail")

func _quit_now() -> void:
	if quitting:
		return
	quitting = true
	initialized = false
	_clear_save_failure()
	hud.release()
	boat.command = Vector2.ZERO
	get_tree().paused = true
	hud.set_process(false)
	ui.set_process_unhandled_input(false)
	if harbor!=null:
		harbor.reset()
	audio.stop_all()
	await get_tree().create_timer(.16,true,false,true).timeout
	if is_inside_tree():
		if _quit_callback.is_valid():
			_quit_callback.call()
		else:
			get_tree().quit()

func _notification(what: int) -> void:
	if not initialized or quitting:
		return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if save_game(false):
			_quit_now()
		else:
			_prompt_save_failure("quit")
	elif what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if playing:
			hud.release()
			if page!="save_fail":
				save_game(false)
			if _mobile and page=="":
				hud.photo = false
				ui.show_page("pause")
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()

func _land(force: float) -> void:
	if quitting:
		return
	if playing and page=="":
		if force>.41:
			voyage.hit(force*9.,true)
			voyage.sync_engine(boat)
		audio.play("slam",force*.72)
		_buzz(force)

func _collision(_kind: String, speed: float) -> void:
	if quitting or not playing or page!="":
		return
	audio.play("slam",.61)
	voyage.hit(speed*2.35)
	voyage.sync_engine(boat)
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
	if quitting or not playing or page!="" or hud.photo:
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
	world.update(boat,voyage.sky,delta,voyage.is_fuel_full())
	_auto_pickup()
	auto_elapsed += delta
	if save_retry_delay>0.:
		save_retry_delay = maxf(0.,save_retry_delay-delta)
		if save_retry_delay<=0. and needs_save:
			save_game(false)
	elif auto_elapsed>=60. or needs_save:
		save_game(false)

func _auto_pickup() -> void:
	if quitting or not playing or page!="" or hud.photo or get_tree().paused or not bool(prefs.get("auto_pickup",false)):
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
	if quitting or boat._pending:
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
	if quitting:
		return
	if not playing:
		_title_view(delta)
		return
	if page=="":
		if not hud.photo:
			boat.update_glass(delta)
			voyage.sky.draw_sky(ocean)
		var aim := Input.get_vector("look_l","look_r","look_u","look_d",.21)
		if aim.length()>.01:
			camera.look(aim*delta*340.)
		camera.follow(boat,delta)
		ocean.water.set_shader_parameter("surf",world.surf)
		ocean.water.set_shader_parameter("coast",world.sandbar)
		ocean.sync(boat.position,boat.forward(),boat.speed,boat.scale_factor,boat.waterline)
		boat.animate(voyage.d.fuel/voyage.max_fuel(),voyage.d.hull*.01)
		line.update(voyage,boat)
		atmosphere.update(ocean,boat,voyage.sky,camera,true)

func _back() -> void:
	if not initialized or quitting or page=="title":
		return
	if page=="save_fail":
		_clear_save_failure()
	if page!="":
		ui.back()
	elif hud.photo:
		pressed("photo")
	elif playing:
		ui.show_page("pause")

func _input(event: InputEvent) -> void:
	if quitting:
		get_viewport().set_input_as_handled()
		return
	if not initialized:
		return
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		controls.pad = true
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		controls.pad = false
	if event.is_action_pressed("menu") or ((page!="" or hud.photo) and event.is_action_pressed("ui_cancel")):
		_back()
		get_viewport().set_input_as_handled()
		return
	if page!="" or not playing:
		return
	if event is InputEventScreenTouch:
		hud.tap(event.index,event.position,event.pressed,event.canceled)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		hud.drag(event.index,event.position,event.relative)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index==MOUSE_BUTTON_LEFT:
			hud.tap(-1,event.position,event.pressed,event.canceled)
			get_viewport().set_input_as_handled()
		elif event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP:
				camera.desired = minf(camera.desired+.17,1.)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
				camera.desired = maxf(camera.desired-.17,.0)
		return
	if event is InputEventMouseMotion:
		if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			camera.look(event.screen_relative)
		elif event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			hud.drag(-1,event.position,event.relative)
		return
	if hud.photo:
		if event.is_action_pressed("collect") or event.is_action_pressed("ui_accept"):
			pressed("shutter")
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("photo"):
			pressed("photo")
			get_viewport().set_input_as_handled()
		return
	for action in ["camera","engine","horn","lamps","wipe","glass","cast","collect","journal","upgrade","radio","photo","pilot","save","hide_ui"]:
		if event.is_action_pressed(action):
			pressed(action)
			get_viewport().set_input_as_handled()
			return
	if voyage.d.creative:
		for action in ["wave","cross_wave","rescue","markers","weather"]:
			if event.is_action_pressed(action):
				pressed(action)

func pressed(cmd: String) -> void:
	if not initialized or quitting:
		return
	var pair := cmd.split(":",true,1)
	var op := pair[0]
	var arg := pair[1] if pair.size()>1 else ""
	var n := int(arg)
	if page=="save_fail" and op not in ["menu","back","cancel","retry_save","discard_exit"]:
		return
	if op=="retry_save" and (page!="save_fail" or not playing or save_failed_action not in ["save","leave","quit"]):
		return
	if op=="discard_exit" and (page!="save_fail" or not playing or save_failed_action not in ["leave","quit"]):
		return
	if op in ["leave","resume"] and (not playing or page!="pause"):
		return
	if op=="save" and (not playing or page not in ["","pause"]):
		return
	if op in ["engine","pilot"] and (not playing or hud.photo or (page!="nav" and (page!="" or get_tree().paused))):
		return
	audio.play("click",.18)
	var v := voyage
	var d := v.d
	var pos := Vector2(boat.position.x,boat.position.z)
	match op:
		"menu":
			_back()
		"back","cancel":
			if page=="save_fail":
				_clear_save_failure()
			ui.back()
		"resume":
			hud.photo = false
			ui.show_page("")
		"mode":
			new_creative = arg=="creative"
			ui.show_page("slots")
		"start","load":
			begin(n,cmd.begins_with("load"))
		"leave":
			if save_game(false):
				to_title()
			else:
				_prompt_save_failure("leave")
		"retry_save":
			var action := save_failed_action
			if save_game(action=="save"):
				_clear_save_failure()
				if action=="leave":
					to_title()
				elif action=="quit":
					_quit_now()
				else:
					ui.back()
			else:
				save_failed_reason = saves.message if saves.message!="" else L10n.t("app.save.write_failed")
				ui.refresh()
		"discard_exit":
			var action := save_failed_action
			_clear_save_failure()
			if action=="quit":
				_quit_now()
			elif action=="leave":
				to_title()
		"delete":
			ui.erase_slot = n
			ui.show_page("erase")
		"confirm_delete":
			if not saves.erase(ui.erase_slot):
				hud.tell(L10n.t("app.slot.delete_failed"))
			ui.back()
		"offer":
			if playing and page=="shop":
				if not harbor.offer(arg):
					hud.tell(L10n.t("app.service.offer_unavailable"))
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
			if not save_game():
				_prompt_save_failure("save")
		"language":
			if cmd=="language":
				ui.show_page("language")
			elif L10n.choices().has(arg):
				prefs["language"] = arg
				L10n.apply(arg)
				hud.toast = ""
				hud.toast_time = 0.
				hud.queue_redraw()
				if not saves.write_settings(prefs):
					hud.tell(L10n.t("app.settings.save_failed"))
				ui.refresh()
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
				hud.tell(L10n.t("app.settings.save_failed"))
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
				hud.tell(L10n.t("app.controls.autopilot_missing"))
				return
			if not v.sync_engine(boat):
				if page!="":
					ui.refresh()
				return
			v.pilot = not v.pilot
			if v.pilot:
				v.course = boat.forward().angle()
				boat.engine = true
			if page!="":
				ui.show_page("")
		"engine","lamps","wipe","glass","horn":
			if cmd=="engine":
				if not v.sync_engine(boat):
					if page!="":
						ui.refresh()
					return
				boat.engine = not boat.engine
				v.pilot = false
			elif cmd=="lamps":
				boat.set_lamps(not boat.lamp_on)
			elif cmd=="wipe":
				boat.toggle_wipers()
				_mark_save()
			elif cmd=="glass" and boat.model_id==0:
				boat.toggle_glass()
				_mark_save()
			elif cmd=="horn":
				audio.play("horn",.45)
			if page!="":
				ui.refresh()
		"cast":
			v.fish_action(boat.speed)
		"collect":
			partner = world.nearest
			if partner.is_empty():
				hud.tell(L10n.t("app.controls.move_closer"))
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
			if v.guard>0.:
				hud.tell(L10n.t("app.controls.recovery_cooldown") % ceili(v.guard))
				return
			v.recover(boat)
			ui.show_page("")
		"wave","cross_wave","time","weather","spawn","region","markers":
			if not d.creative:
				return
			match pair[0]:
				"wave","cross_wave":
					var dir := -boat.forward()
					v.field.trigger_rogue(pos,dir if cmd=="wave" else dir.rotated(PI*.5))
					hud.tell(L10n.t("app.sandbox.rogue_wave"))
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
	if quitting or capturing or not hud.photo or DisplayServer.get_name()=="headless":
		return
	capturing = true
	hud.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if quitting or not playing or page!="" or not hud.photo:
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
			hud.tell((L10n.t("app.photo.whale_saved") % 25) if bonus else L10n.t("app.photo.saved"))
	else:
		hud.tell(L10n.t("app.photo.save_failed"))
