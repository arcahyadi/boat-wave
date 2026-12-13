class_name HarborServices
extends RefCounted

## A single boundary for optional platform services. The release default has
## no provider. Callbacks are accepted only from an installed, trusted adapter.
## The adapter validates receipts and finishes/acknowledges purchases *after*
## the entitlement is safely on disk.
signal notice(text: String)
signal changed

const AD_COOLDOWN := 3600
const REWARD := "salvage_bonus"
const BOOST := "deck_parts"
const PAINT := "paint_dawn"
const CATALOG := [BOOST,PAINT]
const DAWN := 5
const RECEIPTS := "harbor-receipts.json"
var store: SlotStore
var adapter: RefCounted
var profile := {"version":1,"owned":{},"receipts":{},"next_ad":0}
var valid := false
var pending := ""
var pending_slot := 0
var pending_world := -1
var _save: Callable
var _active: Callable
var _mobile := false

func _init(storage: SlotStore, current: Callable, persist: Callable) -> void:
	store = storage
	_active = current
	_save = persist
	_mobile = OS.has_feature("mobile")
	valid = read_profile()

func read_profile() -> bool:
	var path := store.folder.path_join(RECEIPTS)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
		return true
	for ending in ["",".bak"]:
		var info := store._read(path+ending)
		if store._newer(info):
			return false
		if info.get("version")==1 and info.get("owned") is Dictionary and info.get("receipts") is Dictionary and SlotStore._number(info.get("next_ad")):
			profile = info
			return true
	return false

func install(provider: RefCounted) -> void:
	if adapter!=null:
		return
	adapter = provider
	adapter.connect("verified",_verified)
	adapter.connect("cancelled",_cancel)
	adapter.connect("availability_changed",_availability_changed)
	changed.emit()

func _availability_changed() -> void:
	if not available():
		_cancel()
	else:
		changed.emit()

func available() -> bool:
	return valid and adapter!=null and adapter.call("online")

func may_offer_ad() -> bool:
	var v: Voyage = _active.call()
	return available() and _mobile and not v.d.creative and int(Time.get_unix_time_from_system())>=profile.next_ad and adapter.call("ad_ready")

func owns_paint() -> bool:
	return profile.owned.get(PAINT,false)==true

func price(id: String) -> String:
	return adapter.call("price",id) if available() and id in CATALOG else ""

func offer(id: String) -> bool:
	if not available() or pending!="":
		return false
	var v: Voyage = _active.call()
	if id==REWARD:
		if not may_offer_ad():
			return false
	elif id=="restore":
		pass
	elif id not in CATALOG or price(id)=="" or (id==PAINT and owns_paint()) or (id==BOOST and v.d.creative):
		return false
	pending = id
	pending_slot = v.slot
	pending_world = v.d.seed
	adapter.call("request",id)
	return true

func _cancel() -> void:
	pending = ""
	pending_slot = 0
	pending_world = -1
	changed.emit()

func _verified(id: String, transaction_id: String) -> void:
	if not available() or transaction_id.is_empty():
		return
	var v: Voyage = _active.call()
	if pending!=id and not (pending=="restore" and id==PAINT):
		return
	if v.slot!=pending_slot or v.d.seed!=pending_world:
		_cancel()
		return
	var token := (id+"|"+transaction_id).sha256_text()
	if profile.receipts.has(token):
		adapter.call("acknowledge",transaction_id)
		_cancel()
		return
	var next := profile.duplicate(true)
	match id:
		REWARD,BOOST:
			if v.d.creative or (id==REWARD and not _mobile):
				_cancel()
				return
			# The slot records the receipt in the very same snapshot as the
			# grant. A retry after a crash before profile commit is idempotent.
			if token not in v.d.ad_claims:
				var previous := v.d.duplicate(true)
				v.d.ad_claims.append(token)
				if id==BOOST:
					v.d.parts += 4
				else:
					v.d.cash += 2500
				if not _save.call():
					v.d.clear()
					v.d.merge(previous)
					notice.emit("Hadiah belum tersimpan. Coba lagi.")
					_cancel()
					return
			if id==REWARD:
				next.next_ad = int(Time.get_unix_time_from_system())+AD_COOLDOWN
		PAINT:
			next.owned[PAINT] = true
		_:
			return
	next.receipts[token] = true
	if not store._atomic(store.folder.path_join(RECEIPTS),next,false):
		notice.emit("Perlu mencoba pemulihan lagi.")
		_cancel()
		return
	profile = next
	adapter.call("acknowledge",transaction_id)
	notice.emit({PAINT:"Cat Surya tersedia di armada",BOOST:"+4 part",REWARD:"+$25"}[id])
	_cancel()
