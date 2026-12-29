class_name Voyage
extends RefCounted

signal notice(text: String)
signal updated
signal wrecked
signal snapshot_needed

const _LOG_PREFIX := "@bw1:"
const COLD_DAMAGE_TEMP := 34.0

var d := {}
var chart: OceanChart
var sky := MarineWeather.new()
var field := SeaField.new()
var slot := 1
var pilot := false
var course := 0.
var fishing := ""
var fish_time := 0.
var fish_total := 0.
var catch_id := -1
var target := .5
var _reward_override: String = ""
var _reward_dynamic: bool = false
var _reward_weight: float = 0.0
var _reward_price: int = 0
var _reward_first: bool = false
var _reward_part: bool = false
var reward: String:
	get:
		if not _reward_dynamic:
			return _reward_override
		var text: String = Catalog.safe_format(L10n.t("sim.fish.reward"),[_reward_weight,_reward_price])
		if _reward_first:
			text = Catalog.safe_format(L10n.t("sim.fish.reward_new"),[text])
		if _reward_part:
			text = Catalog.safe_format(L10n.t("sim.fish.reward_part"),[text])
		return text
	set(value):
		_reward_dynamic = false
		_reward_override = value
var guard := .0
var fatigue := .0
var distance_credit := .0
var last_distance := 0.
var storm_seconds := 0.
var sinking := false
var auto_save := 0.

func _init(seed_value := 1, creative := false) -> void:
	chart = OceanChart.new(seed_value)
	d = {"seed":seed_value,"creative":creative,"cash":18500,"parts":2,
		"xp":0,"hull":100.,"motor":100.,"fuel":100.,"water":0.,
		"food":100.,"drink":100.,"energy":100.,"temp":36.8,"rations":3,"bottles":4,"kits":2,
		"tier":0,"skin":0,"fleet":[0],"skins":[0],"gear":{},"catch":[],"records":{},
		"used":{},"awards":{},"known":{},"job":-1,"job_base":0.,"last_job":-1,
		"log":[],"metres":0.,"sunk":0,"rolls":0,"fish":0,"crates":0,"peak":0.,
		"pose":[0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.],"offset":[0.,0.],
		"hours":0.,"start":16.4,"override":-1,"weather":[.64,0.,0.,.39],
		"event":"","event_id":-1,"rogue":[0.,1.,0.,-1.],"day":1,"engine":true,"lamps":false,
		"wipers":false,"glass":false,"guard":0.,"version":1,"photos":0,"supply":0.,"ad_claims":[]}
	_log("sim.log.depart",[0])

func level() -> int:
	return 1+floori(sqrt(d.xp/60.))

func rank(key: String) -> int:
	return int(d.gear.get(key,0))

func capacity() -> int:
	return 10+rank("hold")*8+int(d.tier)*3

func max_fuel() -> int:
	return 100+rank("tank")*45+int(d.tier)*14

func is_fuel_full() -> bool:
	var fuel: float = float(d.fuel)
	if is_nan(fuel):
		return false
	return roundi(clampf(fuel/float(max_fuel()),0.,1.)*100.)>=100

func can_run_engine() -> bool:
	return bool(d.creative) or (float(d.fuel)>0. and float(d.motor)>0.)

func is_cold_exposed() -> bool:
	return sky.region==2 and rank("heater")==0

func sync_engine(boat: Skiff) -> bool:
	if can_run_engine():
		return true
	boat.engine = false
	pilot = false
	return false

func _push_log(entry: String) -> void:
	d.log.push_front(entry)
	while d.log.size()>40:
		d.log.pop_back()

func _log(key: String, args: Array = []) -> void:
	_push_log(_LOG_PREFIX + JSON.stringify([sky.day,sky.clock_text(),key,args]))

func note(line: String) -> void:
	_push_log(Catalog.safe_format(L10n.t("sim.log.stamp"),[sky.day,sky.clock_text(),line]))

static func _is_int_in_range(val: Variant, lo: int, hi: int) -> bool:
	if val is int:
		var n: int = val
		return n >= lo and n <= hi
	if val is float:
		var f: float = val
		return is_finite(f) and f == floorf(f) and f >= float(lo) and f <= float(hi)
	return false

static func journal_text(entry: String) -> String:
	if not entry.begins_with(_LOG_PREFIX):
		return entry
	var parser := JSON.new()
	if parser.parse(entry.substr(_LOG_PREFIX.length())) != OK:
		return L10n.t("sim.log.corrupt")
	var payload: Variant = parser.data
	if not (payload is Array):
		return L10n.t("sim.log.corrupt")
	var items: Array = payload
	if items.size() != 4 or not _is_int_in_range(items[0],1,1000000):
		return L10n.t("sim.log.corrupt")
	if not (items[1] is String) or not (items[2] is String) or not (items[3] is Array):
		return L10n.t("sim.log.corrupt")
	var day: int = int(items[0])
	var clock: String = items[1]
	var key: String = items[2]
	var args: Array = items[3]
	if clock.is_empty() or clock.length() > 16 or clock.contains("\n") or clock.contains("\r"):
		return L10n.t("sim.log.corrupt")
	var body: String = _render_log_body(key,args)
	if body.is_empty():
		return L10n.t("sim.log.corrupt")
	return Catalog.safe_format(L10n.t("sim.log.stamp"),[day,clock,body])

static func _render_log_body(key: String, args: Array) -> String:
	match key:
		"sim.log.depart","sim.log.biome":
			var biomes: Array[String] = OceanChart.BIOMES
			if args.size() != 1 or not _is_int_in_range(args[0],0,biomes.size()-1):
				return ""
			return Catalog.safe_format(L10n.t(key),[biomes[int(args[0])]])
		"sim.log.level_up":
			if args.size() != 1 or not _is_int_in_range(args[0],1,1000000):
				return ""
			return Catalog.safe_format(L10n.t(key),[int(args[0])])
		"sim.log.badge":
			var badges: Dictionary[String, String] = Catalog.BADGES
			if args.size() != 1 or not (args[0] is String):
				return ""
			var badge_id: String = args[0]
			if not badges.has(badge_id):
				return ""
			return Catalog.safe_format(L10n.t(key),[badges[badge_id]])
		"sim.log.upgrade":
			var upgrades: Dictionary = Catalog.UPGRADES
			if args.size() != 2 or not (args[0] is String) or not _is_int_in_range(args[1],1,100):
				return ""
			var up_key: String = args[0]
			if not upgrades.has(up_key):
				return ""
			var info: Array = upgrades[up_key]
			return Catalog.safe_format(L10n.t(key),[str(info[0]),int(args[1])])
		"sim.log.new_species":
			var fish_list: Array = Catalog.FISH
			if args.size() != 1 or not _is_int_in_range(args[0],0,fish_list.size()-1):
				return ""
			var fish_info: Array = fish_list[int(args[0])]
			return Catalog.safe_format(L10n.t(key),[str(fish_info[0])])
		"sim.log.salvage_island","sim.log.salvage_part","sim.log.salvage_drum","sim.log.salvage_crate","sim.log.recover_creative":
			if not args.is_empty():
				return ""
			return L10n.t(key)
		"sim.log.mission":
			var jobs: Array[String] = Catalog.JOBS
			if args.size() != 1 or not _is_int_in_range(args[0],0,jobs.size()-1):
				return ""
			return Catalog.safe_format(L10n.t(key),[jobs[int(args[0])]])
		"sim.log.recover":
			if args.size() != 2 or not _is_int_in_range(args[0],0,1000000000) or not _is_int_in_range(args[1],0,1000000):
				return ""
			return Catalog.safe_format(L10n.t(key),[Catalog.usd(int(args[0])),int(args[1])])
		_:
			return ""

func gain(cents: int, xp: int) -> void:
	var previous := level()
	d.cash += cents
	d.xp += xp
	if level()>previous:
		d.parts += 1
		var lvl: int = level()
		_log("sim.log.level_up",[lvl])
		notice.emit(Catalog.safe_format(L10n.t("sim.notice.level_up"),[lvl]))

func award(id: String) -> void:
	if d.awards.has(id):
		return
	d.awards[id] = true
	gain(6000,35)
	var badges: Dictionary[String, String] = Catalog.BADGES
	var badge_name: String = badges[id] if badges.has(id) else id
	if badges.has(id):
		_log("sim.log.badge",[id])
	else:
		note(Catalog.safe_format(L10n.t("sim.log.badge"),[badge_name]))
	notice.emit(Catalog.safe_format(L10n.t("sim.notice.badge"),[badge_name]))

func fit(boat: Skiff) -> void:
	if boat.model_id!=d.tier or boat.skin_id!=d.skin:
		boat.set_boat(int(d.tier),int(d.skin))
	boat.top_speed = 8.1+d.tier*.71+rank("engine")*.99
	boat.rudder_gain = 1.+rank("rudder")*.15
	boat.stability = 1.+rank("stabilizer")*.55
	boat.beam.spot_range = 38.+rank("light")*26.

func _bill(cost: int) -> bool:
	if not d.creative:
		if d.cash<cost*100:
			notice.emit(L10n.t("sim.notice.no_cash"))
			return false
		d.cash -= cost*100
	return true

func upgrade(key: String, by_parts: bool) -> bool:
	if not Catalog.UPGRADES.has(key):
		return false
	var info: Array = Catalog.UPGRADES[key]
	var n := rank(key)+1
	if n>int(info[3]):
		return false
	if by_parts and not d.creative:
		if d.parts<n+1:
			notice.emit(Catalog.safe_format(L10n.t("sim.notice.need_parts"),[n+1]))
			return false
		d.parts -= n+1
	elif not _bill(int(info[2])*n):
		return false
	d.gear[key] = n
	_log("sim.log.upgrade",[key,n])
	notice.emit(_render_log_body("sim.log.upgrade",[key,n]))
	updated.emit()
	return true

func select(index: int, paint: bool) -> void:
	if index<0 or index>=Catalog.TIER.size():
		return
	var owned: Array = d.skins if paint else d.fleet
	if index not in owned:
		if not _bill(80 if paint else Catalog.PRICES[index]):
			return
		owned.append(index)
	if paint:
		d.skin = index
	else:
		d.tier = index
		d.fuel = minf(d.fuel,max_fuel())
	updated.emit()

func fish_action(speed: float) -> void:
	if fishing=="result":
		fishing = ""
		return
	if fishing=="wait":
		fishing = ""
		notice.emit(L10n.t("sim.notice.line_reeled"))
		return
	if fishing=="bite":
		var cursor := needle()
		if absf(cursor-target)>window():
			fishing = ""
			notice.emit(L10n.t("sim.notice.fish_missed"))
			return
		_land()
		return
	if speed>2.5:
		notice.emit(L10n.t("sim.notice.slow_down_fish"))
		return
	if d["catch"].size()>=capacity():
		notice.emit(L10n.t("sim.notice.hold_full"))
		return
	d.rolls += 1
	pilot = false
	fishing = "wait"
	fish_time = 2.1+chart.draw(d.rolls,0,21)*3.1
	fish_total = fish_time
	target = .27+.46*chart.draw(d.rolls,0,22)
	var bonus := .20*rank("rod") + (.18 if sky.night else 0.)+sky.rain*.17
	catch_id = Catalog.choose_fish(chart.draw(d.rolls,0,23),chart.number(d.rolls,0,24),sky.region,bonus)

func needle() -> float:
	return .5-.5*cos((fish_total-fish_time)*2.92)

func window() -> float:
	return .183+.026*rank("rod")

func _land() -> void:
	var info: Array = Catalog.FISH[catch_id]
	var weight := float(info[4])*(.55+chart.draw(d.rolls,0,25)*.98)
	var id := str(catch_id)
	var first: bool = not d.records.has(id)
	d.records[id] = {"kg":maxf(weight,d.records.get(id,{}).get("kg",0.)),"n":int(d.records.get(id,{}).get("n",0))+1}
	d["catch"].append(catch_id)
	d.fish += 1
	var bonus_part: bool = chart.draw(d.rolls,0,26)<.13
	_reward_weight = weight
	_reward_price = int(info[3])
	_reward_first = first
	_reward_part = bonus_part
	_reward_dynamic = true
	_reward_override = ""
	if first:
		_log("sim.log.new_species",[catch_id])
	if bonus_part:
		d.parts += 1
	gain(1200 if first else 0,12+int(info[1])*6)
	award("first")
	if int(info[1])>=4:
		award("legend")
	fishing = "result"
	fish_time = 4.
	snapshot_needed.emit()

func fish_step(dt: float) -> void:
	if fishing=="":
		return
	fish_time -= dt
	if fish_time<=0.:
		if fishing=="wait":
			fishing = "bite"
			fish_time = 6.4
			fish_total = fish_time
		else:
			if fishing=="bite":
				notice.emit(L10n.t("sim.notice.fish_escaped"))
			fishing = ""

func inventory(action: String) -> void:
	match action:
		"eat":
			if d.food>=100. or (d["catch"].is_empty() and d.rations<1):
				notice.emit(L10n.t("sim.notice.no_food"))
				return
			if d["catch"].is_empty():
				d.rations -= 1
			else:
				var cheapest: int = d["catch"][0]
				for idx in d["catch"]:
					if Catalog.FISH[idx][3]<Catalog.FISH[cheapest][3]:
						cheapest = idx
				d["catch"].erase(cheapest)
			d.food = minf(d.food+42.,100.)
			d.energy = minf(d.energy+15.,100.)
		"drink":
			if d.drink>=100. or d.bottles<1:
				notice.emit(L10n.t("sim.notice.no_water"))
				return
			d.bottles -= 1
			d.drink = minf(100.,d.drink+54.)
		"repair":
			if d.kits<1 or (hull_percent(float(d.hull))>=100 and float(d.motor)>=100.):
				notice.emit(L10n.t("sim.notice.no_repair"))
				return
			d.kits -= 1
			d.hull = minf(100.,d.hull+53.)
			d.motor = minf(100.,d.motor+47.)
			d.water = maxf(d.water-50.,0.)
		"bail":
			if float(d.water)<=0.:
				return
			d.water = maxf(.0,d.water-35.)
			if not d.creative:
				d.energy = maxf(d.energy-8.,0.)
		"sell","trade":
			if d["catch"].is_empty():
				notice.emit(L10n.t("sim.notice.hold_empty"))
				return
			var total := 0
			for id: int in d["catch"]:
				total += int(Catalog.FISH[id][3])*(125 if action=="trade" else 100)
			gain(total,d["catch"].size()*4)
			d["catch"].clear()
			notice.emit(Catalog.safe_format(L10n.t("sim.notice.fish_sold"),[Catalog.usd(total)]))
		"fuel":
			if d.fuel<max_fuel() and _bill(32):
				d.fuel = minf(d.fuel+50.,max_fuel())
		"buy_kit":
			if _bill(35):
				d.kits += 1
		"bottle":
			if _bill(9):
				d.bottles += 1
		"buy_part":
			if _bill(55):
				d.parts += 1
		"ration":
			if _bill(8):
				d.rations += 1
	updated.emit()

func salvage(entry: Dictionary) -> bool:
	var id: String = entry.id
	var kind: String = entry.kind
	if d.used.has(id) or (kind not in OceanChart.SUPPLIES and kind!="island"):
		return false
	if kind=="drum" and is_fuel_full():
		notice.emit(L10n.t("sim.notice.tank_full"))
		return false
	d.used[id] = true
	var log_key := ""
	match kind:
		"island":
			d.parts += 4
			d.kits += 1
			d.bottles += 2
			log_key = "sim.log.salvage_island"
			award("island")
		"part":
			d.parts += 1
			log_key = "sim.log.salvage_part"
		"drum":
			d.fuel = minf(d.fuel+62.,max_fuel())
			log_key = "sim.log.salvage_drum"
		"crate","wreck":
			d.parts += 1
			d.crates += 1
			d.bottles += 1
			d.rations += 1
			gain(2700,10)
			log_key = "sim.log.salvage_crate"
	gain(0,15)
	_log(log_key)
	notice.emit(L10n.t(log_key))
	snapshot_needed.emit()
	return true

func job_progress() -> float:
	if d.job<0:
		return 0.
	return float([d.fish,d.metres,d.crates][int(d.job)])-d.job_base

func job_goal() -> int:
	return [3,1000,2][int(d.job)] if d.job>=0 else 0

func mission() -> void:
	if d.job>=0:
		if job_progress()<job_goal():
			notice.emit(L10n.t("sim.notice.mission_active"))
			return
		gain(12500,90)
		d.parts += 2
		d.last_job = d.job
		d.job = -1
		notice.emit(L10n.t("sim.notice.mission_done"))
	else:
		d.job = (int(d.last_job)+1)%3
		d.job_base = 0.
		d.job_base = job_progress()
		_log("sim.log.mission",[int(d.job)])
	updated.emit()

static func hull_percent(value: float) -> int:
	if is_nan(value):
		return 0
	return roundi(clampf(value,0.,100.))

func hit(amount: float, wave: bool = false) -> void:
	if d.creative or guard>0. or sinking:
		return
	var before: int = hull_percent(float(d.hull))
	var harm: float = amount/(1.+rank("hull")*.48+d.tier*.12)
	d.hull = maxf(.0,d.hull-harm)
	d.motor = maxf(.0,d.motor-harm*.54)
	d.water = minf(100.,d.water+harm*.64)
	var shown_loss: int = before-hull_percent(float(d.hull))
	if harm>3. and shown_loss>0:
		var notice_key: String = "sim.notice.wave_impact" if wave else "sim.notice.impact"
		notice.emit(Catalog.safe_format(L10n.t(notice_key),[shown_loss]))

func recover(boat: Skiff) -> void:
	if guard>0.:
		return
	sinking = true
	var cost := 0 if d.creative else floori(d.cash*.03)
	var lost := 0 if d.creative else mini(1,int(d.parts))
	d.cash -= cost
	d.parts -= lost
	if not d.creative:
		d.sunk += 1
	d.hull = 100.
	d.motor = 100.
	d.water = 0.
	d.fuel = maxf(23.,d.fuel)
	for key in ["food","drink","energy"]:
		d[key] = maxf(42.,d[key])
	d.temp = 36.8
	boat.engine = true
	guard = 10.
	pilot = false
	fishing = ""
	var p := boat.position
	p.y = field.height(Vector2(p.x,p.z))+.28
	var f := boat.forward()
	boat.place(Transform3D(Basis(Vector3.UP,atan2(-f.x,-f.y)),p))
	var txt: String
	if d.creative:
		_log("sim.log.recover_creative")
		txt = L10n.t("sim.log.recover_creative")
	else:
		_log("sim.log.recover",[cost,lost])
		txt = Catalog.safe_format(L10n.t("sim.log.recover"),[Catalog.usd(cost),lost])
	notice.emit(txt)
	wrecked.emit()

func step(dt: float, boat: Skiff) -> void:
	guard = maxf(0.,guard-dt)
	if sinking and guard<9.92:
		sinking = false
		snapshot_needed.emit()
	fish_step(dt)
	var pos := Vector2(boat.position.x,boat.position.z)
	if field.rogue_time>=0. and field.rogue_time<32.:
		if field.rogue_time+dt>=32. and boat.basis.y.y>.1 and guard<=.0:
			award("wave")
	sky.step(dt,field,chart,pos)
	boat.wind = Vector2(1.,.44)*sky.climate.y*.25
	if not d.known.has(str(sky.region)):
		d.known[str(sky.region)] = true
		if d.known.size()>1:
			_log("sim.log.biome",[sky.region])
			gain(9200,65)
			notice.emit(journal_text(str(d.log[0])))
	var previous := floori(d.metres/100.)
	d.metres += boat.speed*dt
	if floori(d.metres/100.)>previous:
		gain(400,3)
	if d.metres>=10000.:
		award("traveler")
	if sky.state in [5,6]:
		storm_seconds += dt
	elif storm_seconds>.0:
		if storm_seconds>54.:
			award("storm")
		storm_seconds = .0
	d.peak = maxf(d.peak,boat.position.y)
	if d.creative:
		boat.burden = .0
		boat.thrust_ratio = 1.
		return
	d.fuel = maxf(0.,d.fuel-dt*(absf(boat.throttle)*.061+.0018*float(boat.engine))/(1.+rank("prop")*.18))
	sync_engine(boat)
	d.food = maxf(0.,d.food-dt*.072)
	d.drink = clampf(d.drink+dt*(rank("water")*.12+sky.rain*.14-.092),0.,100.)
	var spent := .082 if absf(boat.throttle)>.1 or fishing!="" else -.54
	d.energy = clampf(d.energy-dt*spent,0.,100.)
	var target_temp := 33. if is_cold_exposed() else 36.8
	d.temp = lerpf(d.temp,target_temp,1.-exp(-dt*.014))
	var unhealthy: bool = d.food<=0. or d.drink<=0. or d.temp<COLD_DAMAGE_TEMP
	if unhealthy:
		hit(.22*dt)
	boat.thrust_ratio = (.44+.0056*d.motor)*(.72+.28*smoothstep(0.,24.,d.energy))
	var flooded := boat.basis.y.y<.18
	var ingress := maxf(0.,(59.-d.hull)*.028)+sky.rain*.038
	if d.hull<=.0:
		ingress += 6.
	if flooded:
		ingress += 9.
	d.water = clampf(d.water+dt*(ingress-rank("pump")*.51),0.,100.)
	boat.burden = d.water*.006+float(d["catch"].size())*.002
	if d.water>=100. and not sinking:
		recover(boat)
	sync_engine(boat)
