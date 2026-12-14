class_name Voyage
extends RefCounted

signal notice(text: String)
signal updated
signal wrecked
signal snapshot_needed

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
var reward := ""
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
	note("Berangkat dari Laut Tropis.")

func level() -> int:
	return 1+floori(sqrt(d.xp/60.))

func rank(key: String) -> int:
	return int(d.gear.get(key,0))

func capacity() -> int:
	return 10+rank("hold")*8+int(d.tier)*3

func max_fuel() -> int:
	return 100+rank("tank")*45+int(d.tier)*14

func note(line: String) -> void:
	d.log.push_front("H%d   %s    %s" % [sky.day,sky.clock_text(),line])
	if d.log.size()>40:
		d.log.pop_back()

func gain(cents: int, xp: int) -> void:
	var previous := level()
	d.cash += cents
	d.xp += xp
	if level()>previous:
		d.parts += 1
		note("Level %d. Hadiah satu part." % level())
		notice.emit("Level %d   ·   +1 part" % level())

func award(id: String) -> void:
	if d.awards.has(id):
		return
	d.awards[id] = true
	gain(6000,35)
	note(Catalog.BADGES[id]+"   +$60")
	notice.emit(Catalog.BADGES[id]+"   ·   +$60")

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
			notice.emit("Saldo belum cukup")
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
			notice.emit("Perlu %d part" % (n+1))
			return false
		d.parts -= n+1
	elif not _bill(int(info[2])*n):
		return false
	d.gear[key] = n
	note("%s tingkat %d terpasang" % [info[0],n])
	notice.emit(d.log[0])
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
		notice.emit("Kail ditarik kembali")
		return
	if fishing=="bite":
		var cursor := needle()
		if absf(cursor-target)>window():
			fishing = ""
			notice.emit("Ikan lolos. Coba lagi.")
			return
		_land()
		return
	if speed>2.5:
		notice.emit("Kurangi laju hingga di bawah 5 knot")
		return
	if d["catch"].size()>=capacity():
		notice.emit("Palka penuh. Jual atau makan ikan.")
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
	reward = "%.2f kg   ·   $%d" % [weight,info[3]]
	if first:
		reward += "   ·   Baru!"
		note("Spesies baru  /  "+info[0])
	if chart.draw(d.rolls,0,26)<.13:
		d.parts += 1
		reward += "   +1 part"
	gain(1200 if first else 0,12+int(info[1])*6)
	award("first")
	if info[1]>=4:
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
				notice.emit("Ikan lolos")
			fishing = ""

func inventory(action: String) -> void:
	match action:
		"eat":
			if d.food>=100. or (d["catch"].is_empty() and d.rations<1):
				notice.emit("Sudah kenyang atau persediaan habis")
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
				notice.emit("Tidak perlu minum atau botol kosong")
				return
			d.bottles -= 1
			d.drink = minf(100.,d.drink+54.)
		"repair":
			if d.kits<1 or (d.hull>=100. and d.motor>=100.):
				notice.emit("Tidak ada kit atau kapal sudah prima")
				return
			d.kits -= 1
			d.hull = minf(100.,d.hull+53.)
			d.motor = minf(100.,d.motor+47.)
			d.water = maxf(d.water-50.,0.)
		"bail":
			d.water = maxf(.0,d.water-35.)
			if not d.creative:
				d.energy = maxf(d.energy-8.,0.)
		"sell","trade":
			if d["catch"].is_empty():
				notice.emit("Palka kosong")
				return
			var total := 0
			for id: int in d["catch"]:
				total += int(Catalog.FISH[id][3])*(125 if action=="trade" else 100)
			gain(total,d["catch"].size()*4)
			d["catch"].clear()
			notice.emit("Penjualan ikan   +"+Catalog.usd(total))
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
	d.used[id] = true
	var label := ""
	match kind:
		"island":
			d.parts += 4
			d.kits += 1
			d.bottles += 2
			label = "Pulau   +4 part, kit & air"
			award("island")
		"part":
			d.parts += 1
			label = "Suku cadang   +1 part"
		"drum":
			d.fuel = minf(d.fuel+62.,max_fuel())
			label = "Bahan bakar diisi"
		"crate","wreck":
			d.parts += 1
			d.crates += 1
			d.bottles += 1
			d.rations += 1
			gain(2700,10)
			label = "+$27   ·   +1 part, ransum & air"
	gain(0,15)
	note(label)
	notice.emit(label)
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
			notice.emit("Misi masih berjalan")
			return
		gain(12500,90)
		d.parts += 2
		d.last_job = d.job
		d.job = -1
		notice.emit("Misi selesai   +$125  ·  +2 part")
	else:
		d.job = (int(d.last_job)+1)%3
		d.job_base = 0.
		d.job_base = job_progress()
		note("Misi   "+Catalog.JOBS[d.job])
	updated.emit()

func hit(amount: float) -> void:
	if d.creative or guard>0. or sinking:
		return
	var harm: float = amount/(1.+rank("hull")*.48+d.tier*.12)
	d.hull = maxf(.0,d.hull-harm)
	d.motor = maxf(.0,d.motor-harm*.54)
	d.water = minf(100.,d.water+harm*.64)
	if harm>3.:
		notice.emit("Benturan   −%d%% lambung" % ceili(harm))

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
	var txt := "Kapal dipulihkan" if d.creative else "Kembali mengapung   −%s  ·  −%d part" % [Catalog.usd(cost),lost]
	note(txt)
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
			note("Ditemukan   "+OceanChart.BIOMES[sky.region])
			gain(9200,65)
			notice.emit(d.log[0])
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
	if d.fuel<=.0 or d.motor<=.0:
		boat.engine = false
	d.food = maxf(0.,d.food-dt*.072)
	d.drink = clampf(d.drink+dt*(rank("water")*.12+sky.rain*.14-.092),0.,100.)
	var spent := .082 if absf(boat.throttle)>.1 or fishing!="" else -.54
	d.energy = clampf(d.energy-dt*spent,0.,100.)
	var target_temp := 33. if sky.region==2 and rank("heater")==0 else 36.8
	d.temp = lerpf(d.temp,target_temp,1.-exp(-dt*.014))
	var unhealthy: bool = d.food<=0. or d.drink<=0. or d.temp<34.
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
