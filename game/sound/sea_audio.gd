class_name SeaAudio
extends Node

const DIAL := ["","lofi","piano","guitar","score","signal","signal"]
var loops := {}
var effects := {}
var last_fish := ""
var whale_time := 0.
var paused_for_exit := false
var _last_lift := -1.
var _sweep_side := -1

func _ready() -> void:
	# A dummy driver does not consume the final queued mix on immediate exit.
	# The dedicated sound test starts and drains that queue explicitly.
	paused_for_exit = AudioServer.get_driver_name()=="Dummy" and not "--check-audio" in OS.get_cmdline_user_args()
	for clip in ["ocean","motor","wind","rain","lofi","piano","guitar","score","signal","click","bite","horn","thunder","whale","slam","sweep","latch"]:
		var player := AudioStreamPlayer.new()
		player.name = clip
		player.bus = &"Master"
		var stream := load("res://sound/"+clip+".ogg") as AudioStreamOggVorbis
		if stream==null:
			continue
		player.stream = stream
		player.volume_db = -65.
		add_child(player)
		if clip in ["click","bite","horn","thunder","whale","slam","sweep","latch"]:
			player.max_polyphony = 2
			effects[clip] = player
		else:
			stream.loop = true
			loops[clip] = player

func stop_all() -> void:
	paused_for_exit = true
	for player: AudioStreamPlayer in get_children():
		player.stop()
		player.stream = null

func _exit_tree() -> void:
	stop_all()

func play(id: String, gain := .36) -> void:
	if not paused_for_exit and effects.has(id):
		var p: AudioStreamPlayer = effects[id]
		if p.playing and id in ["horn","whale"]:
			return
		p.volume_linear = gain
		p.play()

func _level(id: String, target: float, speed: float, pitch := 1.) -> void:
	var p: AudioStreamPlayer = loops[id]
	if not p.playing and target<.001:
		return
	if not p.playing:
		p.play()
	p.volume_linear = lerpf(p.volume_linear,target,speed)
	p.pitch_scale = lerpf(p.pitch_scale,pitch,speed)
	if target<=0. and p.volume_linear<.001:
		p.stop()

func mix_voyage(dt: float, game) -> void:
	if paused_for_exit:
		return
	var v: Voyage = game.voyage
	var b: Skiff = game.boat
	var active: bool = game.playing and game.page=="" and not game.hud.photo
	var moving := clampf(b.speed/8.,0.,1.)
	var gas := absf(b.throttle)
	var s := 1.-exp(-dt*4.)
	var covered := smoothstep(.78,1.,game.camera.zoom)*b.glass_lift
	var cabin := 1.-covered*(.17 if b.model_id==0 else .30)
	var wash := (.22+moving*.23+v.sky.climate.y*.17)*cabin
	_level("ocean",wash if active else .16,s)
	_level("wind",(.023+v.sky.climate.y*.28)*cabin if active else .0,s)
	_level("motor",(.1+.18*gas)*cabin if active and b.engine else .0,s,.75+gas*.9+moving*.23)
	_level("rain",v.sky.rain*(.48+.11*covered) if active else .0,s,1.-.08*covered)
	# Follow the movement of the blade, including park and pause. A stationary
	# windshield on loading a slot must not trigger a latch sound.
	if active:
		if _last_lift>0. and _last_lift<1. and b.glass_lift in [0.,1.]:
			play("latch",.063+.17*game.camera.zoom)
		var side := int(b.sweep_clock/PI)%2 if b.wipers and b.glass_lift>=1. else -1
		if side>=0 and side!=_sweep_side:
			play("sweep",.042+.113*covered)
		_sweep_side = side
		_last_lift = b.glass_lift
	elif not game.playing:
		_last_lift = -1.
		_sweep_side = -1
	var station: String = DIAL[game.prefs.music]
	for id in ["lofi","piano","guitar","score","signal"]:
		var gain := .0
		if id==station:
			gain = .19 if station=="signal" else .36
		if id=="signal" and v.sky.event=="signal" and station!="":
			gain = .22
		var pitch := 1.+v.sky.climate.y*.076 if id=="score" else 1.
		if id=="signal":
			pitch = 1.27 if game.prefs.music==5 and v.sky.event!="signal" else .65
			if v.sky.broadcast(game.prefs.music)=="":
				gain *= .29
		_level(id,gain,1.-exp(-dt*2.),pitch)
	if active:
		if last_fish!=v.fishing and v.fishing=="bite":
			play("bite")
		last_fish = v.fishing
		if v.sky.thunder:
			v.sky.thunder = false
			play("thunder",.54)
		whale_time -= dt
		if whale_time<0. and game.world.sighting.get("kind")=="whale":
			play("whale",.21)
			whale_time = 23.
