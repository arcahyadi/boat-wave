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
const RECEIPTS := SlotStore.RECEIPTS
var store: SlotStore
var adapter: RefCounted
var profile := {"version":1,"owned":{},"receipts":{},"next_ad":0}
var valid := false
var pending := ""
var pending_slot := 0
var pending_world := -1
var _pending_voyage: Voyage
var _unpersisted_claims := {}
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
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"):
		for ending: String in ["",".bak"]:
			if store._newer(store._read(path+ending)):
				valid = false
				return false
		var loaded := false
		for ending: String in ["",".bak"]:
			var info := store._read(path+ending)
			if SlotStore._valid_receipt_profile(info):
				profile = info
				loaded = true
				break
		if not loaded:
			valid = false
			return false
	_reconcile_slots()
	valid = true
	return true

func _reconcile_slots() -> void:
	var found_tokens := {}
	var max_until := int(profile.next_ad)
	for slot in range(1,SlotStore.SLOTS+1):
		var path := store.path_for(slot)
		for suffix: String in ["",".bak"]:
			var data := store._read(path+suffix)
			var claims: Variant = data.get("ad_claims")
			if not claims is Array:
				continue
			for entry in claims:
				if not entry is String:
					continue
				var text: String = entry
				if text.is_empty():
					continue
				if text.begins_with(SlotStore.AD_UNTIL_PREFIX):
					max_until = maxi(max_until,SlotStore._parse_ad_until(text))
				elif not profile.receipts.has(text):
					found_tokens[text] = slot
	if found_tokens.is_empty() and max_until<=int(profile.next_ad):
		return
	var next := profile.duplicate(true)
	for token: String in found_tokens:
		next.receipts[token] = true
	next.next_ad = maxi(int(next.next_ad),max_until)
	if store._atomic(store.folder.path_join(RECEIPTS),next,false):
		profile = next
		for token: String in found_tokens:
			_unpersisted_claims.erase(token)
	else:
		# Keep cooldown active and remember granted tokens until disk recovers.
		profile.next_ad = maxi(int(profile.next_ad),max_until)
		for token: String in found_tokens:
			_unpersisted_claims[token] = found_tokens[token]

func _sync_profile_from_disk() -> bool:
	var path := store.folder.path_join(RECEIPTS)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
		return true
	for ending: String in ["",".bak"]:
		if store._newer(store._read(path+ending)):
			valid = false
			return false
	var disk := {}
	for ending: String in ["",".bak"]:
		var info := store._read(path+ending)
		if SlotStore._valid_receipt_profile(info):
			disk = info
			break
	if disk.is_empty():
		valid = false
		return false
	var disk_owned: Dictionary = disk["owned"]
	for key: String in disk_owned:
		if disk_owned[key]==true:
			profile.owned[key] = true
	var disk_receipts: Dictionary = disk["receipts"]
	for key: String in disk_receipts:
		if disk_receipts[key]==true:
			profile.receipts[key] = true
			_unpersisted_claims.erase(key)
	return true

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
	return available() and _mobile and v!=null and not v.d.creative and int(Time.get_unix_time_from_system())>=int(profile.next_ad) and adapter.call("ad_ready")

func owns_paint() -> bool:
	return profile.owned.get(PAINT,false)==true

func price(id: String) -> String:
	return adapter.call("price",id) if available() and id in CATALOG else ""

func offer(id: String) -> bool:
	if not available() or pending!="":
		return false
	var v: Voyage = _active.call()
	if v==null:
		return false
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
	_pending_voyage = v
	adapter.call("request",id)
	return true

func reset() -> void:
	if pending=="" and pending_slot==0 and pending_world==-1 and _pending_voyage==null:
		return
	_cancel()

func _cancel() -> void:
	pending = ""
	pending_slot = 0
	pending_world = -1
	_pending_voyage = null
	changed.emit()

func _claimed_slot(token: String, active: Voyage) -> int:
	if token in active.d.ad_claims:
		return active.slot
	for slot in range(1,SlotStore.SLOTS+1):
		var path := store.path_for(slot)
		for suffix: String in ["",".bak"]:
			var data := store._read(path+suffix)
			var claims: Variant = data.get("ad_claims")
			if claims is Array and token in claims:
				return slot
	if _unpersisted_claims.has(token):
		return int(_unpersisted_claims[token])
	return 0

func _slot_ad_until(active: Voyage) -> int:
	var best := 0
	for entry in active.d.ad_claims:
		if entry is String:
			var text: String = entry
			best = maxi(best,SlotStore._parse_ad_until(text))
	for slot in range(1,SlotStore.SLOTS+1):
		var path := store.path_for(slot)
		for suffix: String in ["",".bak"]:
			var data := store._read(path+suffix)
			var claims: Variant = data.get("ad_claims")
			if not claims is Array:
				continue
			for entry in claims:
				if entry is String:
					var text: String = entry
					best = maxi(best,SlotStore._parse_ad_until(text))
	return best

func _record_ad_until(claims: Array, until: int) -> void:
	for i in range(claims.size()-1,-1,-1):
		var entry: Variant = claims[i]
		if entry is String:
			var text: String = entry
			if text.begins_with(SlotStore.AD_UNTIL_PREFIX):
				until = maxi(until,SlotStore._parse_ad_until(text))
				claims.remove_at(i)
	claims.append(SlotStore.AD_UNTIL_PREFIX+str(until))

func _verified(id: String, transaction_id: String) -> void:
	if not available() or pending.is_empty() or transaction_id.is_empty():
		return
	var v: Voyage = _active.call()
	if v==null:
		_cancel()
		return
	if pending!=id and not (pending=="restore" and id==PAINT):
		return
	if v!=_pending_voyage or v.slot!=pending_slot or v.d.seed!=pending_world:
		_cancel()
		return
	if not _sync_profile_from_disk():
		notice.emit(L10n.t("app.service.restore_retry"))
		_cancel()
		return
	var token := (id+"|"+transaction_id).sha256_text()
	if profile.receipts.has(token):
		adapter.call("acknowledge",transaction_id)
		_cancel()
		return
	var next := profile.duplicate(true)
	for unpersisted: String in _unpersisted_claims:
		next.receipts[unpersisted] = true
	var claimed_slot := 0
	var reward_until := 0
	match id:
		REWARD,BOOST:
			if v.d.creative or (id==REWARD and not _mobile):
				_cancel()
				return
			# Slot snapshot stores the receipt (and ad cooldown); SlotStore.erase
			# and startup reconcile persist them before dedup or cooldown can be lost.
			claimed_slot = _claimed_slot(token,v)
			if id==REWARD:
				var now_until := int(Time.get_unix_time_from_system())+AD_COOLDOWN
				if claimed_slot==0:
					reward_until = now_until
				else:
					var slot_until := _slot_ad_until(v)
					reward_until = slot_until if slot_until>0 else now_until
			if claimed_slot==0:
				var prev_cash: int = v.d.cash
				var prev_parts: int = v.d.parts
				var prev_claims: Array = v.d.ad_claims.duplicate()
				v.d.ad_claims.append(token)
				if id==BOOST:
					v.d.parts += 4
				else:
					_record_ad_until(v.d.ad_claims,reward_until)
					v.d.cash += 2500
				if not _save.call():
					v.d.cash = prev_cash
					v.d.parts = prev_parts
					v.d.ad_claims.assign(prev_claims)
					notice.emit(L10n.t("app.service.reward_unsaved"))
					_cancel()
					return
			if id==REWARD:
				next.next_ad = maxi(int(next.next_ad),reward_until)
		PAINT:
			next.owned[PAINT] = true
		_:
			return
	next.receipts[token] = true
	if not store._atomic(store.folder.path_join(RECEIPTS),next,false):
		if id==REWARD:
			profile.next_ad = maxi(int(profile.next_ad),reward_until)
		if id in [REWARD,BOOST]:
			_unpersisted_claims[token] = claimed_slot if claimed_slot!=0 else v.slot
		notice.emit(L10n.t("app.service.restore_retry"))
		_cancel()
		return
	profile = next
	_unpersisted_claims.clear()
	adapter.call("acknowledge",transaction_id)
	if claimed_slot!=0 and claimed_slot!=v.slot:
		notice.emit(L10n.t("app.service.reward_already_claimed") % claimed_slot)
	else:
		match id:
			PAINT:
				notice.emit(L10n.t("app.service.paint_ready") % String(Catalog.COLORS[DAWN]))
			BOOST:
				notice.emit(L10n.t("app.service.parts_added") % 4)
			REWARD:
				notice.emit(L10n.t("app.service.cash_added") % 25)
	_cancel()
