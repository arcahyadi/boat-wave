class_name SlotStore
extends RefCounted

const VERSION := 1
const SLOTS := 3
const PREFS := {"volume":.62,"quality":1,"orientation":0,"music":0,"comfort":true,"vibration":true,"touch":false,"auto_pickup":false}
var folder := "user://"
var message := ""
var recovered := false
var _mobile := false
var _schema := Voyage.new().d

func _init(path := "user://") -> void:
	folder = ProjectSettings.globalize_path(path)
	_mobile = OS.has_feature("mobile")

func path_for(slot: int) -> String:
	return folder.path_join("voyage-%d.json" % slot)

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if f==null:
		return {}
	var raw := f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(raw)!=OK or not json.data is Dictionary:
		return {}
	return json.data

func _valid(v: Dictionary) -> bool:
	for key in _schema:
		if not v.has(key):
			return false
		var kind := typeof(_schema[key])
		if kind in [TYPE_INT,TYPE_FLOAT]:
			if typeof(v[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v[key]):
				return false
			if kind==TYPE_INT:
				v[key] = int(v[key])
		elif typeof(v[key])!=kind:
			return false
	if v.version!=VERSION or v.tier not in range(6) or v.skin not in range(6) or v.job not in range(-1,3):
		return false
	if v.override not in range(-1,8) or v.cash<0 or v.parts<0 or v.xp<0 or v.hours<0.:
		return false
	for key: String in ["gear","records","used","awards","known"]:
		for k in v[key]:
			if not k is String:
				return false
	for key in v.gear:
		if not Catalog.UPGRADES.has(key) or not _number(v.gear[key]):
			return false
		v.gear[key] = int(v.gear[key])
		if v.gear[key]<0 or v.gear[key]>Catalog.UPGRADES[key][3]:
			return false
	for key in v.records:
		var record: Variant = v.records[key]
		if not record is Dictionary or not _number(record.get("kg")) or not _number(record.get("n")):
			return false
	for key in ["fleet","skins","catch"]:
		var maximum := Catalog.FISH.size() if key=="catch" else 6
		for i in v[key].size():
			if not _number(v[key][i]) or v[key][i]<0 or v[key][i]>=maximum:
				return false
			v[key][i] = int(v[key][i])
	if v.tier not in v.fleet or v.skin not in v.skins:
		return false
	for key in ["pose","offset","weather","rogue"]:
		if v[key].size()!=int(_schema[key].size()):
			return false
		for n in v[key]:
			if not _number(n):
				return false
	for entry in v.log:
		if not entry is String:
			return false
	return true

static func _number(n: Variant) -> bool:
	return typeof(n) in [TYPE_INT,TYPE_FLOAT] and is_finite(n)

func _newer(data: Dictionary) -> bool:
	return _number(data.get("version")) and data.version>VERSION

func exists(slot: int) -> bool:
	return FileAccess.file_exists(path_for(slot)) or FileAccess.file_exists(path_for(slot)+".bak")

func read(slot: int) -> Dictionary:
	message = ""
	recovered = false
	var path := path_for(slot)
	for suffix: String in ["",".bak"]:
		var data := _read(path+suffix)
		if _newer(data):
			message = "Slot ini perlu versi Boat Wave yang lebih baru."
			return {}
		if _valid(data):
			recovered = suffix!=""
			if recovered:
				message = "Perjalanan dipulihkan dari cadangan."
			return data
	if exists(slot):
		message = "Data slot rusak. Berkas asli tetap disimpan."
	return {}

func _atomic(path: String, state: Dictionary, is_slot: bool) -> bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		return false
	var tmp := path+".tmp"
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:
		return false
	var output := JSON.stringify(state,"",true,true)
	file.store_string(output)
	file.flush()
	var err := file.get_error()
	file.close()
	if err!=OK or FileAccess.get_file_as_string(tmp)!=output:
		return false
	var checked := _read(tmp)
	if checked.is_empty() or (is_slot and not _valid(checked)):
		return false
	var previous := _read(path)
	if is_slot and _newer(previous):
		return false
	if not previous.is_empty() and (not is_slot or _valid(previous)):
		if DirAccess.rename_absolute(path,path+".bak")!=OK:
			return false
	return DirAccess.rename_absolute(tmp,path)==OK

func write(slot: int, data: Dictionary) -> bool:
	message = ""
	if slot<1 or slot>SLOTS:
		message = "Nomor slot tidak valid"
		return false
	if exists(slot) and read(slot).is_empty():
		return false
	if not _atomic(path_for(slot),data,true):
		message = "Gagal menyimpan. Periksa ruang perangkat."
		return false
	message = "Tersimpan   ·   Slot %d" % slot
	return true

func erase(slot: int) -> bool:
	if slot not in range(1,SLOTS+1):
		return false
	for suffix: String in [".tmp",".bak",""]:
		var file := path_for(slot)+suffix
		if FileAccess.file_exists(file) and DirAccess.remove_absolute(file)!=OK:
			return false
	return true

func snapshot(v: Voyage,b: Skiff) -> Dictionary:
	var d := v.d
	var s := v.sky
	var f := v.field
	var p := b.position
	var rot := b.rotation
	var a := b.angular_velocity
	var l := b.linear_velocity
	if b._pending:
		p = b._placement.origin
		rot = b._placement.basis.get_euler()
		l = b._velocity
		a = b._angular
	d.pose = [p.x,p.y,p.z,rot.x,rot.y,rot.z,l.x,l.y,l.z,a.x,a.y,a.z]
	d.offset = [f.offset_x,f.offset_z]
	d.hours = s.time
	d.start = s.start_hour
	d.override = s.override_state
	d.weather = [s.climate.x,s.climate.y,s.climate.z,s.climate.w]
	d.event = s.event
	d.event_id = s.event_id
	d.day = s.day
	d.guard = v.guard
	d.rogue = [f.rogue_dir.x,f.rogue_dir.y,f.rogue_line,f.rogue_time]
	d.engine = b.engine
	d.lamps = b.lamp_on
	d.wipers = b.wipers
	return d.duplicate(true)

func restore(data: Dictionary, slot: int, b: Skiff) -> Voyage:
	var v := Voyage.new(int(data.seed),data.creative)
	v.slot = slot
	v.d = data.duplicate(true)
	var s := v.sky
	var f := v.field
	s.time = data.hours
	s.start_hour = data.start
	s.event = data.event
	s.event_id = data.event_id
	s.override_state = data.override
	s.climate = Vector4(data.weather[0],data.weather[1],data.weather[2],data.weather[3])
	f.elapsed = s.time
	f.offset_x = data.offset[0]
	f.offset_z = data.offset[1]
	f.rogue_dir = Vector2(data.rogue[0],data.rogue[1])
	f.rogue_line = data.rogue[2]
	f.rogue_time = data.rogue[3]
	v.guard = data.guard
	var p: Array = data.pose
	b.field = f
	b.engine = data.engine
	b.set_lamps(data.lamps)
	b.wipers = data.wipers
	v.fit(b)
	s.step(.0,f,v.chart,Vector2(p[0],p[2]))
	var transform := Transform3D(Basis.from_euler(Vector3(p[3],p[4],p[5])),Vector3(p[0],p[1],p[2]))
	b.place(transform,Vector3(p[6],p[7],p[8]),Vector3(p[9],p[10],p[11]))
	return v

func photos() -> PackedStringArray:
	var folder_path := folder.path_join("photos")
	var files := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder_path):
		return files
	for item in DirAccess.get_files_at(folder_path):
		if item.begins_with("BoatWave-") and item.get_extension()=="png":
			files.append(folder_path.path_join(item))
	files.sort()
	files.reverse()
	return files

func write_photo(pic: Image) -> bool:
	var folder_path := folder.path_join("photos")
	if pic==null or pic.is_empty() or DirAccess.make_dir_recursive_absolute(folder_path)!=OK:
		return false
	var seconds := Time.get_unix_time_from_system()
	var stem := "BoatWave-%d-%03d"%[floori(seconds),floori(fmod(seconds,1.)*1000.)]
	var path := folder_path.path_join(stem+".png")
	var i := 0
	while FileAccess.file_exists(path):
		i += 1
		path = folder_path.path_join(stem+"-%d.png"%i)
	var tmp := path+".tmp"
	if pic.save_png(tmp)!=OK:
		return false
	return DirAccess.rename_absolute(tmp,path)==OK

func settings() -> Dictionary:
	var prefs := PREFS.duplicate()
	prefs["auto_pickup"] = _mobile
	var source := _read(folder.path_join("preferences.json"))
	if source.is_empty():
		source = _read(folder.path_join("preferences.json.bak"))
	for key: String in prefs:
		if not source.has(key):
			continue
		if typeof(prefs[key])==TYPE_BOOL and source[key] is bool:
			prefs[key] = source[key]
		elif _number(source[key]) and typeof(prefs[key])!=TYPE_BOOL:
			if key=="volume":
				prefs[key] = clampf(source[key],0.,1.)
			else:
				prefs[key] = clampi(int(source[key]),0,Catalog.RADIO.size()-1 if key=="music" else 2)
	return prefs

func write_settings(data: Dictionary) -> bool:
	return _atomic(folder.path_join("preferences.json"),data,false)
