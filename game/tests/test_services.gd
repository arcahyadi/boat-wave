extends SceneTree

class FakeProvider extends RefCounted:
	signal verified(id: String,transaction: String)
	signal cancelled
	signal availability_changed
	var enabled := true
	var last := ""
	var completed := 0
	func online() -> bool: return enabled
	func ad_ready() -> bool: return true
	func price(_id: String) -> String: return "TEST"
	func request(id: String) -> void: last = id
	func acknowledge(_transaction_id: String) -> void: completed += 1
	func resolve(id: String,t: String) -> void: verified.emit(id,t)
	func reject() -> void: cancelled.emit()
	func offline() -> void:
		enabled = false
		availability_changed.emit()

class FlakyStore extends SlotStore:
	var fail_profile_writes := 0
	func _atomic(path: String, state: Dictionary, is_slot: bool) -> bool:
		if not is_slot and fail_profile_writes>0:
			fail_profile_writes -= 1
			return false
		return super._atomic(path,state,is_slot)

var storage: FlakyStore
var v := Voyage.new(9452)
var active_voyage := true
var count := 0
var fail := 0
var disk_error := false
var sandbox_seq := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		fail += 1
		printerr("FAIL ",label)

func make_store(tag: String) -> FlakyStore:
	sandbox_seq += 1
	return FlakyStore.new(ProjectSettings.globalize_path("res://../.tools/qa/shop-%s-%d-%d" % [tag,Time.get_ticks_usec(),sandbox_seq]))

func write_raw(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f!=null:
		f.store_string(text)
		f.close()

func remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)

func current() -> Voyage: return v if active_voyage else null
func persist() -> bool: return not disk_error and storage.write(v.slot,v.d)

func _initialize() -> void:
	storage = FlakyStore.new(ProjectSettings.globalize_path("res://../.tools/qa/shop-"+str(Time.get_ticks_usec())))
	if run()!=true:
		check(false,"suite incomplete")
	print("Services sandbox: ", count," checks, ",fail," failures")
	quit(1 if fail else 0)

func run() -> bool:
	var shop := HarborServices.new(storage,current,persist)
	var ad := HarborServices.REWARD
	var part := HarborServices.BOOST
	var skin := HarborServices.PAINT
	check(not shop.available() and not shop.offer(ad) and not shop.offer(part),"inert offline")
	var provider := FakeProvider.new()
	shop.install(provider)
	shop._mobile = false
	check(not shop.offer(ad),"no desktop ad")
	shop._mobile = true
	check(shop.offer(ad) and not shop.offer(part),"one transaction")
	provider.reject()
	check(v.d.cash==18500,"skipped")
	shop.offer(ad)
	provider.resolve(ad,"a1")
	provider.resolve(ad,"a1")
	check(v.d.cash==21000 and not shop.offer(ad),"grant once then cooldown")
	shop.offer(part)
	provider.resolve(part,"p1")
	check(v.d.parts==6 and storage.read(1).parts==6,"parts persisted")
	shop.offer(part)
	provider.resolve(part,"p1")
	check(v.d.parts==6,"duplicate verified callback")
	shop.offer(part)
	disk_error = true
	provider.resolve(part,"p2")
	check(v.d.parts==6 and shop.pending=="","failed local write")
	disk_error = false
	shop.offer(part)
	provider.resolve(part,"p2")
	check(v.d.parts==10,"retry succeeds")
	shop.offer(skin)
	provider.offline()
	provider.resolve(skin,"s1")
	check(not shop.owns_paint() and shop.pending=="","lost network")
	provider.enabled = true
	shop.offer("restore")
	provider.resolve(skin,"s1")
	var offline := HarborServices.new(storage,current,persist)
	check(offline.owns_paint() and not offline.available(),"restored skin offline")
	shop.offer(part)
	v.slot = 2
	provider.resolve(part,"p3")
	check(v.d.parts==10,"slot mismatch")
	provider.reject()
	v.d.creative = true
	check(not shop.offer(ad) and not shop.offer(part),"creative")
	# Reset pending transaction and reject late callbacks.
	v = Voyage.new(9452)
	v.slot = 1
	var before_parts: int = v.d.parts
	var before_ack := provider.completed
	check(shop.offer(part) and shop.pending==part,"offer pending")
	shop.reset()
	check(shop.pending=="" and shop.pending_slot==0 and shop.pending_world==-1,"reset clears pending")
	provider.resolve(part,"late_after_reset")
	check(v.d.parts==before_parts and provider.completed==before_ack,"late callback rejected after reset")
	# Title / inactive voyage rejects offers and late callbacks.
	check(shop.offer(part),"offer before title")
	active_voyage = false
	check(not shop.may_offer_ad(),"no ad without active voyage")
	provider.resolve(part,"late_on_title")
	check(shop.pending=="" and v.d.parts==before_parts and provider.completed==before_ack,"late callback rejected without active voyage")
	check(not shop.offer(part),"cannot start offer without active voyage")
	active_voyage = true
	# Reloaded voyage with same slot and seed still rejects stale callback.
	check(shop.offer(part),"offer before reload")
	v = Voyage.new(9452)
	v.slot = 1
	provider.resolve(part,"late_same_slot_seed")
	check(v.d.parts==2 and shop.pending=="" and provider.completed==before_ack,"late callback rejected on reloaded voyage")
	# Rollback preserves v.d.used and v.d.ad_claims references shared with runtime state.
	var used_ref: Dictionary = v.d.used
	var claims_ref: Array = v.d.ad_claims
	v.d.used["start"] = true
	var claims_before: int = v.d.ad_claims.size()
	disk_error = true
	check(shop.offer(part),"offer before rollback")
	provider.resolve(part,"p_rollback_ref")
	disk_error = false
	v.d.used["after_rollback"] = true
	check(v.d.parts==2 and v.d.ad_claims.size()==claims_before and is_same(used_ref,v.d.used) and is_same(claims_ref,v.d.ad_claims) and used_ref.has("after_rollback"),"rollback preserves used and claims references")
	# Prevent duplicate verified BOOST across slots after profile write failure.
	storage.erase(1)
	storage.erase(2)
	v = Voyage.new(5511)
	v.slot = 1
	storage.fail_profile_writes = 1
	before_ack = provider.completed
	check(shop.offer(part),"offer boost on slot 1")
	provider.resolve(part,"cross_boost_1")
	check(v.d.parts==6 and storage.read(1).parts==6 and provider.completed==before_ack and shop.pending=="","slot 1 persisted before profile failure")
	v = Voyage.new(6622)
	v.slot = 2
	check(shop.offer(part),"offer boost on slot 2")
	provider.resolve(part,"cross_boost_1")
	check(v.d.parts==2 and v.d.ad_claims.is_empty() and provider.completed==before_ack+1,"cross-slot duplicate boost blocked and receipt committed")
	# Profile write failure after REWARD slot grant must still enforce ad cooldown
	# immediately and across restart, while blocking cross-slot replay after cooldown.
	shop.profile.next_ad = 0
	v = Voyage.new(5511)
	v.slot = 1
	var cash1: int = v.d.cash
	storage.fail_profile_writes = 1
	before_ack = provider.completed
	check(shop.offer(ad),"offer ad on slot 1")
	provider.resolve(ad,"cross_ad_1")
	check(v.d.cash==cash1+2500 and storage.read(1).cash==cash1+2500 and shop.profile.next_ad>0 and not shop.may_offer_ad() and not shop.offer(ad) and provider.completed==before_ack,"slot 1 ad persisted and cooldown enforced despite profile failure")
	# Once cooldown elapses, cross-slot replay of cross_ad_1 is still blocked and committed.
	shop.profile.next_ad = 0
	v = Voyage.new(6622)
	v.slot = 2
	var cash2: int = v.d.cash
	check(shop.offer(ad),"offer ad on slot 2 after cooldown")
	provider.resolve(ad,"cross_ad_1")
	check(v.d.cash==cash2 and v.d.ad_claims.is_empty() and shop.profile.next_ad>0 and provider.completed==before_ack+1,"cross-slot duplicate ad blocked and cooldown committed")
	# Same-slot retry after profile write failure remains idempotent.
	storage.erase(1)
	v = Voyage.new(7733)
	v.slot = 1
	storage.fail_profile_writes = 1
	before_ack = provider.completed
	check(shop.offer(part),"offer boost same-slot retry")
	provider.resolve(part,"same_slot_retry_1")
	check(v.d.parts==6 and provider.completed==before_ack,"same-slot granted before profile fail")
	check(shop.offer(part),"retry boost on same slot")
	provider.resolve(part,"same_slot_retry_1")
	check(v.d.parts==6 and provider.completed==before_ack+1,"same-slot retry idempotent and committed")
	test_fresh_restart_reconciles()
	test_slot_deletion_preserves_dedup_and_cooldown()
	test_receipt_profile_protection()
	test_non_slot_atomic_preserves_good_backup()
	test_transactional_edge_cases_and_offline()
	return true

func test_fresh_restart_reconciles() -> void:
	var s := make_store("restart")
	var ctx := {"v":Voyage.new(8101),"err":false}
	var cur := ctx["v"] as Voyage
	cur.slot = 1
	var get_v := func() -> Voyage: return ctx["v"] as Voyage
	var save_v := func() -> bool:
		var active := ctx["v"] as Voyage
		return not bool(ctx["err"]) and s.write(active.slot,active.d)
	var s1 := HarborServices.new(s,get_v,save_v)
	var p1 := FakeProvider.new()
	s1.install(p1)
	s1._mobile = true
	var cash1: int = cur.d.cash
	s.fail_profile_writes = 1
	check(s1.offer(HarborServices.REWARD),"restart repro offer ad")
	p1.resolve(HarborServices.REWARD,"restart_ad_1")
	var rpath := s.folder.path_join(HarborServices.RECEIPTS)
	check(cur.d.cash==cash1+2500 and s1.profile.next_ad>0 and not s1.may_offer_ad() and not s1.offer(HarborServices.REWARD) and p1.completed==0 and not FileAccess.file_exists(rpath),"restart repro blocks immediate ad without profile file")
	# Fresh profile restart while profile writes still fail keeps cooldown enforced from slot claims alone.
	s.fail_profile_writes = 1
	var s_fail := HarborServices.new(s,get_v,save_v)
	var p_fail := FakeProvider.new()
	s_fail.install(p_fail)
	s_fail._mobile = true
	check(s_fail.valid and s_fail.profile.next_ad>0 and not s_fail.may_offer_ad() and not s_fail.offer(HarborServices.REWARD) and not FileAccess.file_exists(rpath),"fresh restart keeps ad cooldown from slot claims while profile write still fails")
	# Fresh profile restart once disk recovers reconciles receipt and cooldown durably to disk.
	var s2 := HarborServices.new(s,get_v,save_v)
	var p2 := FakeProvider.new()
	s2.install(p2)
	s2._mobile = true
	check(s2.valid and s2.profile.next_ad>0 and not s2.may_offer_ad() and not s2.offer(HarborServices.REWARD) and FileAccess.file_exists(rpath),"fresh restart persists reconciled cooldown and receipt")
	check(s.erase(1) and not s.exists(1),"slot 1 erased after restart reconciliation")
	s2.profile.next_ad = 0
	var cur2 := Voyage.new(8102)
	cur2.slot = 2
	ctx["v"] = cur2
	var cash2: int = cur2.d.cash
	check(s2.offer(HarborServices.REWARD),"offer ad on slot 2 after restart cooldown")
	p2.resolve(HarborServices.REWARD,"restart_ad_1")
	check(cur2.d.cash==cash2 and cur2.d.ad_claims.is_empty() and p2.completed==1,"reconciled ad receipt blocks cross-slot replay after slot erase")

func test_slot_deletion_preserves_dedup_and_cooldown() -> void:
	var s := make_store("delete")
	var ctx := {"v":Voyage.new(8201),"err":false}
	var cur1 := ctx["v"] as Voyage
	cur1.slot = 1
	var get_v := func() -> Voyage: return ctx["v"] as Voyage
	var save_v := func() -> bool:
		var active := ctx["v"] as Voyage
		return not bool(ctx["err"]) and s.write(active.slot,active.d)
	var s1 := HarborServices.new(s,get_v,save_v)
	var p1 := FakeProvider.new()
	s1.install(p1)
	s1._mobile = true
	# BOOST: persistent profile write failure blocks erase so dedup is never lost.
	s.fail_profile_writes = 2
	check(s1.offer(HarborServices.BOOST),"delete repro offer boost")
	p1.resolve(HarborServices.BOOST,"del_boost_1")
	check(cur1.d.parts==6 and p1.completed==0,"delete repro boost persisted to slot 1")
	check(not s.erase(1) and s.exists(1),"erase refused while profile write still fails")
	# Once profile write recovers, erase flushes dedup durably before deleting slot 1.
	check(s.erase(1) and not s.exists(1),"erase flushes dedup then removes slot 1")
	var cur2 := Voyage.new(8202)
	cur2.slot = 2
	ctx["v"] = cur2
	check(s1.offer(HarborServices.BOOST),"same session offer boost on slot 2")
	p1.resolve(HarborServices.BOOST,"del_boost_1")
	check(cur2.d.parts==2 and cur2.d.ad_claims.is_empty() and p1.completed==1,"same session blocks boost replay after slot deletion")
	# Fresh restart after slot deletion also preserves BOOST dedup.
	var cur3 := Voyage.new(8203)
	cur3.slot = 1
	ctx["v"] = cur3
	s.fail_profile_writes = 1
	check(s1.offer(HarborServices.BOOST),"offer second boost before erase")
	p1.resolve(HarborServices.BOOST,"del_boost_2")
	check(cur3.d.parts==6 and s.erase(1) and not s.exists(1),"second boost flushed on slot erase")
	var cur4 := Voyage.new(8204)
	cur4.slot = 2
	ctx["v"] = cur4
	var s2 := HarborServices.new(s,get_v,save_v)
	var p2 := FakeProvider.new()
	s2.install(p2)
	s2._mobile = true
	check(s2.offer(HarborServices.BOOST),"fresh restart offer boost after slot erase")
	p2.resolve(HarborServices.BOOST,"del_boost_2")
	check(cur4.d.parts==2 and cur4.d.ad_claims.is_empty() and p2.completed==1,"fresh restart blocks boost replay after slot erase")
	# REWARD: slot deletion after profile failure preserves BOTH cooldown and dedup across restart.
	var cur5 := Voyage.new(8205)
	cur5.slot = 1
	ctx["v"] = cur5
	var cash5: int = cur5.d.cash
	s.fail_profile_writes = 1
	check(s2.offer(HarborServices.REWARD),"offer ad before erase")
	p2.resolve(HarborServices.REWARD,"del_ad_1")
	check(cur5.d.cash==cash5+2500 and not s2.may_offer_ad() and not s2.offer(HarborServices.REWARD),"ad cooldown enforced before erase")
	check(s.erase(1) and not s.exists(1),"erase flushes ad cooldown and receipt")
	var cur6 := Voyage.new(8206)
	cur6.slot = 2
	ctx["v"] = cur6
	var cash6: int = cur6.d.cash
	var s3 := HarborServices.new(s,get_v,save_v)
	var p3 := FakeProvider.new()
	s3.install(p3)
	s3._mobile = true
	check(s3.valid and s3.profile.next_ad>0 and not s3.may_offer_ad() and not s3.offer(HarborServices.REWARD),"fresh restart preserves ad cooldown after slot deletion")
	s3.profile.next_ad = 0
	check(s3.offer(HarborServices.REWARD),"offer ad on slot 2 after erased-slot cooldown")
	p3.resolve(HarborServices.REWARD,"del_ad_1")
	check(cur6.d.cash==cash6 and cur6.d.ad_claims.is_empty() and p3.completed==1,"fresh restart blocks ad replay after slot deletion")

func test_receipt_profile_protection() -> void:
	var s := make_store("profile_guard")
	var ctx := {"v":Voyage.new(8301),"err":false}
	var cur := ctx["v"] as Voyage
	cur.slot = 1
	var get_v := func() -> Voyage: return ctx["v"] as Voyage
	var save_v := func() -> bool:
		var active := ctx["v"] as Voyage
		return not bool(ctx["err"]) and s.write(active.slot,active.d)
	var s1 := HarborServices.new(s,get_v,save_v)
	var p1 := FakeProvider.new()
	s1.install(p1)
	s1._mobile = true
	check(s1.offer(HarborServices.PAINT),"grant paint")
	p1.resolve(HarborServices.PAINT,"guard_paint_1")
	check(s1.offer(HarborServices.BOOST),"grant boost to rotate backup")
	p1.resolve(HarborServices.BOOST,"guard_boost_1")
	var rpath := s.folder.path_join(HarborServices.RECEIPTS)
	var good_primary := FileAccess.get_file_as_string(rpath)
	var good_bak := FileAccess.get_file_as_string(rpath+".bak")
	var newer_json := JSON.stringify({"version":999})
	# Valid primary + newer .bak must block read AND write and keep both intact.
	write_raw(rpath+".bak",newer_json)
	var s_newer_bak := HarborServices.new(s,get_v,save_v)
	var p_nb := FakeProvider.new()
	s_newer_bak.install(p_nb)
	check(not s_newer_bak.valid and not s_newer_bak.available() and not s_newer_bak.offer(HarborServices.BOOST),"newer receipt backup blocks load even with valid primary")
	check(not s._atomic(rpath,{"version":1,"owned":{},"receipts":{},"next_ad":0},false),"atomic write refuses newer receipt backup")
	check(FileAccess.get_file_as_string(rpath)==good_primary and FileAccess.get_file_as_string(rpath+".bak")==newer_json,"newer receipt backup and valid primary preserved")
	# Mid-session newer .bak blocks callback before modifying slot.
	write_raw(rpath+".bak",good_bak)
	var s_mid := HarborServices.new(s,get_v,save_v)
	var p_mid := FakeProvider.new()
	s_mid.install(p_mid)
	var parts_before: int = cur.d.parts
	check(s_mid.offer(HarborServices.BOOST),"offer before mid-session newer backup")
	write_raw(rpath+".bak",newer_json)
	p_mid.resolve(HarborServices.BOOST,"mid_newer_bak")
	check(cur.d.parts==parts_before and not s_mid.valid and not s_mid.available() and p_mid.completed==0 and FileAccess.get_file_as_string(rpath+".bak")==newer_json,"mid-session newer backup aborts before slot grant")
	# Newer primary + valid .bak must block read AND write.
	write_raw(rpath,newer_json)
	write_raw(rpath+".bak",good_bak)
	var s_newer_pri := HarborServices.new(s,get_v,save_v)
	check(not s_newer_pri.valid and not s._atomic(rpath,{"version":1,"owned":{},"receipts":{},"next_ad":0},false),"newer receipt primary blocks load and write")
	check(FileAccess.get_file_as_string(rpath)==newer_json and FileAccess.get_file_as_string(rpath+".bak")==good_bak,"newer receipt primary and backup preserved")
	# Damaged primary without backup must block load AND write without overwriting.
	remove_if_exists(rpath+".bak")
	write_raw(rpath,"{")
	var s_dmg := HarborServices.new(s,get_v,save_v)
	check(not s_dmg.valid and not s._atomic(rpath,{"version":1,"owned":{},"receipts":{},"next_ad":0},false) and FileAccess.get_file_as_string(rpath)=="{","corrupt receipt primary preserved without backup")
	var bad_schema := JSON.stringify({"version":1,"owned":"bad","receipts":{},"next_ad":0})
	write_raw(rpath,bad_schema)
	var s_bad := HarborServices.new(s,get_v,save_v)
	check(not s_bad.valid and not s._atomic(rpath,{"version":1,"owned":{},"receipts":{},"next_ad":0},false) and FileAccess.get_file_as_string(rpath)==bad_schema,"invalid-schema receipt primary preserved without backup")
	# Invalid primary + GOOD .bak recovers from .bak and heals primary WITHOUT clobbering good .bak.
	write_raw(rpath,bad_schema)
	write_raw(rpath+".bak",good_primary)
	var s_heal := HarborServices.new(s,get_v,save_v)
	var p_heal := FakeProvider.new()
	s_heal.install(p_heal)
	check(s_heal.valid and s_heal.owns_paint() and FileAccess.get_file_as_string(rpath)==bad_schema,"recovers paint entitlement from good backup when primary schema invalid")
	check(s_heal.offer(HarborServices.BOOST),"offer boost to heal invalid primary")
	p_heal.resolve(HarborServices.BOOST,"heal_boost_1")
	var healed := s._read(rpath)
	check(p_heal.completed==1 and SlotStore._valid_receipt_profile(healed) and healed.owned.get(HarborServices.PAINT,false)==true,"healed receipt primary preserves entitlement")
	check(FileAccess.get_file_as_string(rpath+".bak")==good_primary,"healing receipt primary does not replace good backup with invalid primary")
	# Startup reconciliation with invalid primary and older good .bak also preserves good .bak.
	write_raw(rpath,bad_schema)
	write_raw(rpath+".bak",good_bak)
	var s_rec := HarborServices.new(s,get_v,save_v)
	check(s_rec.valid and s_rec.owns_paint() and SlotStore._valid_receipt_profile(s._read(rpath)) and FileAccess.get_file_as_string(rpath+".bak")==good_bak,"startup reconciliation heals invalid primary without clobbering older good backup")

func test_non_slot_atomic_preserves_good_backup() -> void:
	var s := make_store("non_slot_atomic")
	var prefs_path := s.folder.path_join("preferences.json")
	var p1 := SlotStore.PREFS.duplicate()
	p1["volume"] = 0.35
	p1["quality"] = 2
	var p2 := SlotStore.PREFS.duplicate()
	p2["volume"] = 0.75
	p2["quality"] = 1
	var p3 := SlotStore.PREFS.duplicate()
	p3["volume"] = 0.90
	p3["quality"] = 0
	check(s.write_settings(p1) and s.write_settings(p2),"write preferences twice for good backup")
	var good_prefs_bak := FileAccess.get_file_as_string(prefs_path+".bak")
	# Structurally invalid primary dict must not overwrite good preferences.json.bak.
	write_raw(prefs_path,JSON.stringify({"garbage":1}))
	check(is_equal_approx(float(s.settings().volume),0.35),"settings falls back to good backup on invalid primary")
	check(s.write_settings(p3),"write_settings heals invalid primary")
	var loaded_prefs := s._read(prefs_path)
	var loaded_bak := s._read(prefs_path+".bak")
	check(is_equal_approx(float(loaded_prefs.get("volume",-1.)),0.90) and is_equal_approx(float(loaded_bak.get("volume",-1.)),0.35) and FileAccess.get_file_as_string(prefs_path+".bak")==good_prefs_bak,"preferences write avoids replacing good backup with invalid primary")
	# Newer preferences .bak blocks overwrite.
	var newer_prefs := JSON.stringify({"version":999,"volume":0.5})
	write_raw(prefs_path+".bak",newer_prefs)
	check(not s.write_settings(p1) and FileAccess.get_file_as_string(prefs_path+".bak")==newer_prefs,"newer preferences backup blocks write")
	# Generic non-slot _atomic avoids replacing good backup with invalid primary.
	var custom_path := s.folder.path_join("custom-state.json")
	check(s._atomic(custom_path,{"version":1,"value":10},false),"generic write 1")
	check(s._atomic(custom_path,{"version":1,"value":20},false),"generic write 2 rotates backup")
	var good_custom_bak := FileAccess.get_file_as_string(custom_path+".bak")
	write_raw(custom_path,JSON.stringify({"bad":true}))
	check(s._atomic(custom_path,{"version":1,"value":30},false),"generic write heals invalid primary")
	var custom_main := s._read(custom_path)
	var custom_bak := s._read(custom_path+".bak")
	check(int(custom_main.get("value",0))==30 and int(custom_bak.get("value",0))==10 and FileAccess.get_file_as_string(custom_path+".bak")==good_custom_bak,"generic non-slot atomic preserves good backup")

func test_transactional_edge_cases_and_offline() -> void:
	var s := make_store("tx_edges")
	var ctx := {"v":Voyage.new(8401),"err":false}
	var cur := ctx["v"] as Voyage
	cur.slot = 1
	var get_v := func() -> Voyage: return ctx["v"] as Voyage
	var save_v := func() -> bool:
		var active := ctx["v"] as Voyage
		return not bool(ctx["err"]) and s.write(active.slot,active.d)
	# Offline play and slot deletion without claims must never create harbor-receipts.json.
	check(s.write(1,cur.d),"offline slot write")
	var offline_shop := HarborServices.new(s,get_v,save_v)
	check(offline_shop.valid and not offline_shop.available(),"offline service inert")
	check(s.erase(1) and not s.exists(1),"offline slot erase succeeds")
	var rpath := s.folder.path_join(HarborServices.RECEIPTS)
	check(not FileAccess.file_exists(rpath) and not FileAccess.file_exists(rpath+".bak"),"offline play creates no receipt files")
	# PAINT profile write failure leaves paint unowned and unacknowledged; retry commits cleanly.
	var p := FakeProvider.new()
	offline_shop.install(p)
	offline_shop._mobile = true
	s.fail_profile_writes = 1
	check(offline_shop.offer(HarborServices.PAINT),"offer paint before profile failure")
	p.resolve(HarborServices.PAINT,"tx_paint_fail_1")
	check(not offline_shop.owns_paint() and p.completed==0 and offline_shop.pending=="","paint profile failure leaves unowned")
	check(offline_shop.offer(HarborServices.PAINT),"retry paint after profile failure")
	p.resolve(HarborServices.PAINT,"tx_paint_fail_1")
	check(offline_shop.owns_paint() and p.completed==1,"paint retry succeeds")
	# REWARD slot write failure rolls back cash, ad_claims reference, and cooldown so retry succeeds.
	var cash0: int = cur.d.cash
	var claims_ref: Array = cur.d.ad_claims
	ctx["err"] = true
	check(offline_shop.offer(HarborServices.REWARD),"offer ad before slot write failure")
	p.resolve(HarborServices.REWARD,"tx_ad_slot_fail_1")
	ctx["err"] = false
	check(cur.d.cash==cash0 and cur.d.ad_claims.is_empty() and is_same(claims_ref,cur.d.ad_claims) and offline_shop.profile.next_ad==0 and offline_shop.may_offer_ad() and p.completed==1,"ad slot write failure rolls back reward and cooldown")
	check(offline_shop.offer(HarborServices.REWARD),"retry ad after slot write failure")
	p.resolve(HarborServices.REWARD,"tx_ad_slot_fail_1")
	check(cur.d.cash==cash0+2500 and offline_shop.profile.next_ad>0 and not offline_shop.may_offer_ad() and p.completed==2,"ad retry succeeds and commits cooldown")
