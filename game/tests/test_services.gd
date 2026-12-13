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

var storage: SlotStore
var v := Voyage.new(9452)
var count := 0
var fail := 0
var disk_error := false

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		fail += 1
		printerr("FAIL ",label)

func current() -> Voyage: return v
func persist() -> bool: return not disk_error and storage.write(v.slot,v.d)

func _initialize() -> void:
	storage = SlotStore.new(ProjectSettings.globalize_path("res://../.tools/qa/shop-"+str(Time.get_ticks_usec())))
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
	return true
