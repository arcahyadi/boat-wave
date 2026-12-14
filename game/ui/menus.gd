class_name DeckUI
extends Control

const HEADINGS := {"new":"New","continue":"Continue","credit":"Credit","settings":"Pengaturan",
	"pause":"Menu pelayaran","slots":"Pilih slot","erase":"Hapus perjalanan?","save_fail":"Gagal menyimpan",
	"gear":"Bengkel kapal",
	"fleet":"Armada","skin":"Cat lambung","hold":"Persediaan","journal":"Buku pelaut",
	"fish":"Koleksi ikan","job":"Misi opsional","nav":"Instrumen","radio":"Radio kabin",
	"sandbox":"Atur lautan","trade":"Bertukar bekal","island":"Pulau karang","manual":"Cara bermain",
	"buy":"Pilih peningkatan","log":"Catatan kapten","badges":"Pencapaian","photos":"Foto pelayaran",
	"creatures":"Tambah objek","shop":"Kantor dermaga","species":"Lembar spesies"}
var app
var v: Voyage
var list: VBoxContainer
var scroll: ScrollContainer
var holder: Control
var safe := Rect2()
var portrait := false
var buttons: Array[DeckButton] = []
var active_page := ""
var masthead: Masthead
var stack: Array[Dictionary] = []
var default_button := ""
var focus_key := ""
var scroll_value := 0
var picked_upgrade := ""
var picked_fish := 0
var photo_index := 0
var erase_slot := 0
var just_touched := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Theme.new()
	t.default_font = Ink.font()
	t.default_font_size = 17
	t.set_stylebox("scroll","VScrollBar",Ink.card(Color("11343b"),4))
	t.set_stylebox("grabber","VScrollBar",Ink.card(Ink.MINT,4))
	theme = t

func put(node: Control,parent: Node,box: Rect2) -> void:
	parent.add_child(node)
	node.position = box.position
	node.size = box.size

func caption(value: String, fs := 16, color := Ink.DUST, face := 0) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_override("font",Ink.font(face))
	label.add_theme_font_size_override("font_size",fs)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func note(value: String, color := Ink.DUST, fs := 16) -> void:
	var l := caption(value,fs,color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.y = 26
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	list.add_child(l)

func subheading(value: String) -> void:
	var l := caption(value.to_upper(),14,Ink.GOLD,1)
	l.custom_minimum_size.y = 29
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	list.add_child(l)

func add_choice(parent: Node,id: String,title: String,sub := "",glyph := "",price := "",primary := false,off := false) -> DeckButton:
	var btn := DeckButton.new()
	btn.configure(id,title,sub,glyph,price,primary)
	btn.disabled = off
	if off:
		btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(_choose.bind(id,holder,btn))
	buttons.append(btn)
	parent.add_child(btn)
	return btn

func row(id: String,title: String,sub := "",glyph := "",price := "",primary := false,off := false) -> DeckButton:
	return add_choice(list,id,title,sub,glyph,price,primary,off)

func pair(id1: String,name1: String,id2: String,name2: String) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",9)
	list.add_child(line)
	add_choice(line,id1,name1)
	add_choice(line,id2,name2)

func live_focus() -> String:
	var owner_node := get_viewport().gui_get_focus_owner() as DeckButton
	return owner_node.key if owner_node else ""

func save_view() -> Dictionary:
	return {"page":active_page,"key":live_focus(),"scroll":scroll.scroll_vertical if is_instance_valid(scroll) else 0}

func show_page(page: String,remember := true) -> void:
	if app==null or app.quitting:
		return
	if page in ["title","","pause"]:
		stack.clear()
	elif active_page!="" and remember:
		stack.append(save_view())
	app.set_pause(page)
	active_page = page
	build()

func back() -> void:
	if app==null or app.quitting:
		return
	if stack.is_empty():
		show_page("" if app.playing else "title",false)
	else:
		var state: Dictionary = stack.pop_back()
		active_page = state.page
		app.set_pause(active_page)
		build(state.key,state.scroll)

func refresh() -> void:
	if app==null or app.quitting:
		return
	build(live_focus(),scroll.scroll_vertical if is_instance_valid(scroll) else 0)

func build(key := "",y := 0) -> void:
	if app==null or app.quitting:
		return
	v = app.voyage
	if is_instance_valid(holder):
		remove_child(holder)
		holder.queue_free()
		holder = null
	scroll = null
	buttons.clear()
	visible = active_page!=""
	if not visible:
		return
	holder = Control.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	safe = app.safe_rect()
	portrait = safe.size.aspect()<.95
	if active_page=="title":
		title_screen()
	else:
		panel_screen()
		rows()
	_restore.call_deferred(key,y,holder)

func _restore(key: String,y: int, owner_panel: Control) -> void:
	if app==null or app.quitting or holder!=owner_panel or not is_instance_valid(owner_panel):
		return
	var first: DeckButton
	for btn in buttons:
		if not btn.disabled and btn.key!="back" and (not first or btn.key==key):
			first = btn
	if not first and not buttons.is_empty():
		first = buttons[0]
	if first:
		first.grab_focus()
	if is_instance_valid(scroll):
		scroll.set_deferred("scroll_vertical",y)

func title_screen() -> void:
	var shadow := ColorRect.new()
	shadow.material = ShaderMaterial.new()
	shadow.material.shader = preload("res://ui/shade.gdshader")
	shadow.material.set_shader_parameter("portrait",float(portrait))
	put(shadow,holder,Rect2(Vector2.ZERO,size))
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := safe.size.x
	var h := safe.size.y
	var margin := safe.position
	var x := w*.5 if portrait else clampf(w*.229,194.,w*.292)
	var factor := minf(1.1,minf(h/680.,w/930.)) if not portrait else minf(.88,w/486.)
	masthead = Masthead.new()
	masthead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	masthead.center = margin+Vector2(x,h*.193 if portrait else h*.327)
	masthead.mark = factor
	masthead.portrait = portrait
	put(masthead,holder,Rect2(Vector2.ZERO,size))
	var width := minf(306.,w*.73 if portrait else w*.31)
	var top := h-214. if portrait else minf(h*.56,h-216.)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation",9)
	put(list,holder,Rect2(margin.x+x-width*.5,margin.y+top,width,177.))
	for id: String in ["new","continue","credit"]:
		var b := row(id,HEADINGS[id],"",id,"",id=="new")
		b.menu = true
		b.custom_minimum_size.y = 54.
	var b := add_choice(holder,"settings","","","gear")
	b.accessibility_name = "Pengaturan"
	b.size = Vector2(58,52)
	b.position = margin+Vector2(w-74.,16.)

func panel_screen() -> void:
	var overlay := ColorRect.new()
	overlay.color = Color("04182096")
	put(overlay,holder,Rect2(Vector2.ZERO,size))
	var dim := Vector2(minf(safe.size.x-24.,574.),minf(safe.size.y-28.,650.))
	if active_page in ["new","erase","save_fail","credit","slots","buy","island"]:
		dim.y = minf(dim.y,485.)
	var shell := Panel.new()
	shell.add_theme_stylebox_override("panel",Ink.card(Color("0a2832f8"),18,Color("547177"),1))
	put(shell,holder,Rect2(safe.get_center()-dim*.5,dim))
	var edge := 17. if dim.x<440 else 24.
	var back_btn := add_choice(shell,"back","","","back")
	back_btn.accessibility_name = "Kembali"
	back_btn.size = Vector2(56,51)
	back_btn.position = Vector2(edge,17)
	var label := caption(HEADINGS.get(active_page,"Boat Wave"),23 if dim.x<440 else 28,Ink.PAPER,2)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	put(label,shell,Rect2(edge+69.,14.,dim.x-edge*2-69.,57.))
	var rule := ColorRect.new()
	rule.color = Color("37606a")
	put(rule,shell,Rect2(edge,82,dim.x-edge*2,1))
	scroll = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	put(scroll,shell,Rect2(edge,96,dim.x-edge*2,dim.y-96-edge))
	list = VBoxContainer.new()
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",9)

func _unhandled_input(event: InputEvent) -> void:
	if app==null or not app.initialized or app.quitting or not visible or not is_instance_valid(scroll):
		return
	var step := int(event.is_action_pressed("ui_page_down",true))-int(event.is_action_pressed("ui_page_up",true))
	if step==0 and live_focus()=="back":
		step = int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true))
	if step!=0:
		scroll.scroll_vertical += step*roundi(scroll.size.y*.7)
		get_viewport().set_input_as_handled()

func _choose(key: String, owner_panel: Control, btn: DeckButton) -> void:
	if app==null or not app.initialized or app.quitting:
		return
	if owner_panel!=holder or not is_instance_valid(owner_panel) or not is_instance_valid(btn) or btn.disabled:
		return
	app.pressed(key)

func rows() -> void:
	var d := v.d
	match active_page:
		"new":
			note("Pilih cara berlayar. Setiap perjalanan punya lautan dan catatan sendiri.")
			row("mode:survival","Survival","Pancing ikan, kelola bekal dan bangun armada.","new","",true)
			row("mode:creative","Creative","Semua kapal dan cuaca bebas dipilih.","compass")
			note("Keduanya bisa dimainkan tanpa koneksi internet.",Ink.MINT,14)
			row("manual","Cara bermain","","book")
		"continue","slots":
			note("Pilih perjalanan untuk dilanjutkan." if active_page=="continue" else "Pilih slot kosong untuk "+("Creative." if app.new_creative else "Survival."))
			var any := false
			for i in range(1,SlotStore.SLOTS+1):
				if app.saves.exists(i):
					any = true
					var data: Dictionary = app.saves.read(i)
					var sub: String = app.saves.message
					var head := "Slot %d" % i
					if not data.is_empty():
						head += "    "+("Creative" if data.creative else "Survival")+"   ·   Hari %d" % data.day
						sub = "%s   ·   %.2f km   ·   %s" % [Catalog.TIER[data.tier],data.metres*.001,Catalog.usd(data.cash)]
					row("load:%d"%i,head,sub,"anchor","",false,data.is_empty() or active_page=="slots")
					row("delete:%d"%i,"Hapus slot %d"%i).caution = true
				else:
					row("start:%d"%i,"Slot %d   ·   Kosong"%i,"Mulai perjalanan" if active_page=="slots" else "Belum ada data","new","",false,active_page=="continue")
			if not any and active_page=="continue":
				row("new","Mulai perjalanan baru","","new","",true)
		"erase":
			note("Hapus semua data perjalanan dan cadangan slot %d? Tindakan ini tidak bisa dibatalkan."%erase_slot,Ink.PAPER)
			row("cancel","Batalkan","","back","",true)
			row("confirm_delete","Hapus slot %d"%erase_slot).caution = true
		"save_fail":
			var detail: String = app.save_failed_reason if app.save_failed_reason!="" else (app.saves.message if app.saves.message!="" else "Gagal menyimpan. Periksa ruang perangkat.")
			var destructive: bool = app.save_failed_action in ["leave","quit"]
			note(detail,Ink.PAPER)
			if destructive:
				note("Berkas lama yang rusak atau lebih baru tidak ditimpa. Pilih coba lagi, batalkan, atau lanjut keluar tanpa menyimpan.",Ink.DUST,14)
			else:
				note("Berkas lama yang rusak atau lebih baru tidak ditimpa. Pilih coba lagi atau batalkan untuk tetap berlayar.",Ink.DUST,14)
			row("retry_save","Coba simpan lagi","","save","",true)
			row("cancel","Batalkan","","back")
			if app.save_failed_action=="quit":
				row("discard_exit","Keluar tanpa menyimpan","Tutup game. Progres yang belum tersimpan akan hilang.","exit").caution = true
			elif app.save_failed_action=="leave":
				row("discard_exit","Kembali ke judul tanpa menyimpan","Progres yang belum tersimpan akan hilang.","exit").caution = true
		"credit":
			subheading("BOAT WAVE     /     0.1")
			note("Sebuah perjalanan tanpa ujung. Dibuat oleh arcahyadi bersama Codex.",Ink.PAPER,19)
			note("Dibangun dengan Godot Engine 4.8. Model, shader, ilustrasi dan musik dibuat untuk Boat Wave.")
			note("Tipografi Fraunces dan Outfit, SIL Open Font License. Rincian lisensi disertakan dalam paket game.")
			note("Referensi visual  ·  DREDGE dan Godot Ocean Waves oleh AntzGames.",Ink.MINT,15)
			row("manual","Cara bermain","","book")
		"pause":
			status()
			row("resume","Lanjut berlayar","","new","",true)
			pair("hold","Persediaan","gear","Upgrade kapal")
			pair("journal","Buku pelaut","nav","Instrumen")
			if d.creative:
				row("sandbox","Atur lautan","","compass")
			pair("radio","Radio kabin","settings","Settings")
			row("save","Save","Slot %d   ·   Disimpan di perangkat ini"%v.slot,"save")
			row("manual","Cara bermain","","book")
			if app.harbor.available():
				row("shop","Kantor dermaga","Kosmetik dan bantuan opsional","anchor")
			row("leave","Simpan & kembali ke judul")
		"photos":
			photo_rows()
		"shop":
			shop_rows(d)
		"settings":
			var p: Dictionary = app.prefs
			subheading("Audio   ·   %d%%"%roundi(p.volume*100))
			pair("volume:-1","−  Volume","volume:1","+  Volume")
			row("pref:quality","Kualitas laut","Ubah detail air dan bayangan.","gear",["Rendah","Sedang","Tinggi"][p.quality])
			if OS.has_feature("mobile"):
				row("pref:orientation","Orientasi layar","","camera",["Portrait","Landscape","Otomatis"][p.orientation])
			row("pref:comfort","Stabilisasi kamera","","camera",onoff(p.comfort))
			row("pref:vibration","Getaran","","",onoff(p.vibration))
			if not OS.has_feature("mobile"):
				row("pref:touch","Kontrol sentuh","","",onoff(p.touch))
			row("pref:auto_pickup","Ambil otomatis","Peti & suku cadang dalam 5 m.","collect",onoff(bool(p.get("auto_pickup",false))))
			note("Hanya peti dan suku cadang saat lewat dekat. Interaksi manual dan objek lain tetap seperti biasa.",Ink.DUST,14)
			row("radio","Stasiun radio",Catalog.RADIO[p.music],"radio")
			row("manual","Cara bermain","","book")
		"manual":
			note("Ambil peti pertama di depan haluan, lalu buka Bengkel untuk memasang peningkatan. Hindari batang kayu dengan memperhatikan lereng ombak.",Ink.PAPER)
			subheading("Kemudi")
			note("W/S atau panah mengatur gas. A/D membelokkan. X menyalakan atau mematikan mesin. Geser tombol kemudi di layar sentuh.")
			note("C berpindah kamera. Gulir untuk zoom, tahan klik kanan dan geser untuk menengok. Sentuh ikon kamera, geser area laut atau cubit dengan dua jari untuk zoom.")
			subheading("Aktivitas")
			note("E mengambil barang atau berinteraksi. F melempar kail saat kapal pelan. Tekan F lagi ketika jarum masuk ke area emas. Makan atau jual hasilnya lewat Persediaan.")
			note("U membuka Bengkel, J buku pelaut, R radio, P mode foto, Tab menyembunyikan HUD. L lampu, G kaca lipat, V wiper, H klakson, T autopilot. F5 menyimpan. Esc membuka menu atau kembali.")
			subheading("Controller")
			note("Stik kiri untuk berlayar, stik kanan untuk melihat, RB kamera, A interaksi, X pancing, Y bengkel, B mesin, Start menu. Gunakan D-pad untuk memilih dan A untuk konfirmasi.")
			note("Jarum kemudi dari kiri ke kanan menunjukkan BBM, kecepatan, belokan, gas dan lambung. Jarum merah pada kompas menunjuk utara.")
			note("Buka Instrumen untuk kontrol tambahan. Di Creative kamu juga bisa mengubah waktu dan cuaca atau memunculkan objek.")
		"gear","buy","fleet","skin","hold","trade","island":
			economy_rows(d)
		"journal","fish","species","log","job","badges":
			log_rows(d)
		"nav","sandbox","creatures","radio":
			bridge_rows(d)

func photo_rows() -> void:
	var files: PackedStringArray = app.saves.photos()
	if files.is_empty():
		note("Belum ada foto. Pilih Mode foto untuk menghentikan waktu dan mengatur sudut pengambilan gambar.",Ink.PAPER)
		note("Paus yang terlihat di dekat kapal bisa memberi hadiah untuk foto pertamanya.")
	else:
		photo_index = posmod(photo_index,files.size())
		var file := files[photo_index]
		var stamp := file.get_file().trim_prefix("BoatWave-").get_basename().split("-")[0]
		var date := Time.get_datetime_string_from_unix_time(int(stamp),true)
		note("%d / %d    ·    %s UTC"%[photo_index+1,files.size(),date],Ink.MINT)
		var img := Image.load_from_file(file)
		if img!=null and not img.is_empty():
			var frame := TextureRect.new()
			frame.texture = ImageTexture.create_from_image(img)
			frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			frame.custom_minimum_size.y = 316.
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			list.add_child(frame)
		else:
			note("Berkas ini tidak dapat dibuka.")
		if files.size()>1:
			pair("album:-1","Lebih baru","album:1","Lebih lama")
	row("photo","Mode foto","","camera","",true)

func shop_rows(d: Dictionary) -> void:
	var service: HarborServices = app.harbor
	if not service.available():
		note("Kantor belum tersambung. Semua kapal, part dan cat tetap tersedia lewat permainan.",Ink.MINT)
		return
	note("Semua pilihan di sini opsional. Harga toko menggunakan uang asli. Saldo kapal hanya digunakan di dalam game.")
	var busy := service.pending!=""
	if busy:
		note("Menunggu konfirmasi…",Ink.GOLD)
	if service.may_offer_ad():
		row("offer:"+HarborServices.REWARD,"Tonton iklan","Hadiah sekali per jam di Survival.","collect","+$25",false,busy)
	var paint_price := service.price(HarborServices.PAINT)
	if not service.owns_paint() and HarborServices.DAWN not in d.skins and not d.creative and paint_price!="":
		row("offer:"+HarborServices.PAINT,"Cat Surya","Bisa juga dibuka dengan saldo kapal.","vessel",paint_price,false,busy)
	var boost_price := service.price(HarborServices.BOOST)
	if not d.creative and boost_price!="":
		row("offer:"+HarborServices.BOOST,"4 part","Untuk slot aktif ini saja.","gear",boost_price,false,busy)
	row("offer:restore","Pulihkan cat yang dibeli","","anchor","",false,busy)

func status() -> void:
	var d := v.d
	note(("Creative" if d.creative else Catalog.usd(d.cash))+"    /    %d part    /    Lv. %d    /    %.2f km" % [d.parts,v.level(),d.metres*.001],Ink.MINT)

func onoff(flag: bool) -> String:
	return "Aktif" if flag else "Mati"

func economy_rows(d: Dictionary) -> void:
	status()
	match active_page:
		"gear":
			pair("fleet","Armada","skin","Cat kapal")
			subheading(Catalog.TIER[d.tier])
			for id: String in Catalog.UPGRADES:
				var info: Array = Catalog.UPGRADES[id]
				var level := v.rank(id)
				row("pick:"+id,info[0],info[1],"","%d / %d"%[level,info[3]],false,level>=info[3])
		"buy":
			var info: Array = Catalog.UPGRADES[picked_upgrade]
			var n := v.rank(picked_upgrade)+1
			subheading(info[0]+"    /    Lv. %d"%n)
			note(info[1],Ink.PAPER)
			if d.creative:
				row("install:free","Pasang gratis","","gear","",true)
			else:
				row("install:part","Pasang dengan part","","gear","%d part"%(n+1),true)
				row("install:cash","Beli dengan saldo","","gear","$%d"%(info[2]*n))
		"fleet","skin":
			var paint := active_page=="skin"
			for i in Catalog.TIER.size():
				var owned: bool = i in (d.skins if paint else d.fleet)
				var current: bool = i==(d.skin if paint else d.tier)
				var price := "Dipakai" if current else ("Pilih" if owned or d.creative else "$%d"%(80 if paint else Catalog.PRICES[i]))
				var sub := "" if paint else "%.1f m   ·   Tangki %d L"%[6.*Skiff.LENGTH_SCALE[i],100+i*14+45*v.rank("tank")]
				row("select:%d"%i,Catalog.COLORS[i] if paint else Catalog.TIER[i],sub,"vessel",price,false,current)
		"hold":
			note("Lambung %d%%   ·   Mesin %d%%   ·   Air masuk %d%%"%[d.hull,d.motor,d.water],Ink.PAPER)
			note("Kenyang %d%%   ·   Cairan %d%%   ·   Energi %d%%   ·   %.1f °C"%[d.food,d.drink,d.energy,d.temp])
			row("item:eat","Makan","Ikan termurah, lalu ransum jika palka kosong.","fish","%d"%int(d["catch"].size()+d.rations))
			row("item:drink","Minum","","","%d botol"%d.bottles)
			row("item:repair","Perbaiki kapal","","gear","%d kit"%d.kits)
			row("item:bail","Kuras air","Menggunakan stamina.")
			var value := 0
			for id in d["catch"]:
				value += Catalog.FISH[id][3]
			row("item:sell","Jual semua ikan","Palka  %d / %d"%[d["catch"].size(),v.capacity()],"fish","$%d"%value,false,value==0)
			note("Koleksi tetap tercatat setelah ikan dijual atau dimakan.")
			if d.fuel<=.0 or d.motor<=.0:
				row("assist","Panggil bantuan","Pulihkan kapal di sini dengan penalti Survival.","anchor")
		"trade","island":
			if active_page=="island":
				var spent: bool = d.used.has(app.partner.id)
				row("take","Persediaan pulau","Sudah diambil" if spent else "Satu kali untuk pulau ini","collect","",true,spent)
			else:
				note(OceanChart.ITEMS[app.partner.kind],Ink.PAPER,20)
				row("item:trade","Jual semua ikan","Bonus 25% dari mitra laut","fish","",true)
				row("item:buy_part","Beli satu part","","gear","$55")
				row("job","Misi opsional","","book")
			row("item:fuel","Isi hingga 50 L","","fuel","$32")
			row("item:buy_kit","Kit perbaikan","","","$35")
			pair("item:ration","Ransum  $8","item:bottle","Air  $9")

func log_rows(d: Dictionary) -> void:
	match active_page:
		"journal":
			status()
			row("fish","Koleksi ikan","Spesies yang pernah ditangkap","fish","%d / %d"%[d.records.size(),Catalog.FISH.size()])
			row("photos","Foto pelayaran","Album lokal perangkat ini","camera")
			row("job","Misi opsional","","compass")
			row("log","Catatan kapten","","book")
			row("badges","Pencapaian","","anchor","%d / %d"%[d.awards.size(),Catalog.BADGES.size()])
			subheading("Statistik")
			note("Hari %d   ·   %d XP   ·   Seed %d"%[v.sky.day,d.xp,d.seed])
			note("%d ikan   ·   %d peti   ·   %d foto   ·   %d tenggelam"%[d.fish,d.crates,d.photos,d.sunk])
			note("%d / 7 wilayah ditemukan"%d.known.size())
		"fish":
			note("%d dari %d spesies ditemukan"%[d.records.size(),Catalog.FISH.size()],Ink.MINT)
			for i in Catalog.FISH.size():
				var info: Array = Catalog.FISH[i]
				var seen: bool = d.records.has(str(i))
				var title: String = info[0] if seen else "Belum ditemukan"
				var details: String = OceanChart.BIOMES[info[2]] if info[2]>=0 else "Semua laut"
				if seen:
					var record: Dictionary = d.records[str(i)]
					details = "%d kali   ·   Rekor %.2f kg   ·   $%d"%[record.n,record.kg,info[3]]
				var btn := row("entry:%d"%i,title,details,"fish",Catalog.RARITY[info[1]])
				btn.tint = Color(Catalog.INKS[info[1]])
				btn.tooltip_text = Catalog.RARITY[info[1]]
		"species":
			var info: Array = Catalog.FISH[picked_fish]
			var seen: bool = d.records.has(str(picked_fish))
			var place: String = OceanChart.BIOMES[info[2]] if info[2]>=0 else "Semua laut"
			list.add_child(FishPrint.new(picked_fish,seen))
			note(info[0] if seen else "Belum ditemukan",Ink.PAPER,24)
			note(Catalog.RARITY[info[1]]+"    /    "+place,Color(Catalog.INKS[info[1]]),18)
			if seen:
				var record: Dictionary = d.records[str(picked_fish)]
				note("Ditangkap %d kali    ·    Rekor %.2f kg"%[record.n,record.kg])
				note("Nilai jual $%d    ·    Pedagang %s"%[info[3],Catalog.usd(info[3]*125)])
			else:
				note("Cobalah memancing di habitat ini saat hujan atau malam hari untuk memperbesar peluang mendapat ikan langka.")
			pair("pagefish:-1","Sebelumnya","pagefish:1","Berikutnya")
		"log":
			for entry in d.log:
				note(entry,Ink.PAPER)
		"badges":
			for id in Catalog.BADGES:
				note(("✓   " if d.awards.has(id) else "·   ")+Catalog.BADGES[id],Ink.GOLD if d.awards.has(id) else Ink.DUST,18)
		"job":
			var idx: int = d.job if d.job>=0 else (d.last_job+1)%3
			subheading("Misi laut")
			note(Catalog.JOBS[idx],Ink.PAPER,22)
			note("Hadiah   $125    /    90 XP    /    2 part",Ink.GOLD)
			if d.job<0:
				row("mission","Terima misi","","compass","",true)
			else:
				note("Progres   %d / %d"%[mini(int(v.job_progress()),v.job_goal()),v.job_goal()])
				row("mission","Ambil hadiah","","collect","",true,v.job_progress()<v.job_goal())

func bridge_rows(d: Dictionary) -> void:
	match active_page:
		"nav":
			row("engine","Mesin","","engine",onoff(app.boat.engine))
			row("pilot","Autopilot","Kemudi manual membatalkan pilot.","pilot",onoff(v.pilot) if v.rank("pilot") else "Terkunci",false,v.rank("pilot")==0)
			pair("lamps","Lampu  ·  "+onoff(app.boat.lamp_on),"wipe","Wiper  ·  "+onoff(app.boat.wipers))
			if app.boat.model_id==0:
				row("glass","Lipat kaca depan" if app.boat.glass_up else "Naikkan kaca depan",
					"Melipat kaca mematikan wiper." if app.boat.glass_up else "Wiper bisa menaikkan kaca.","gear")
			pair("horn","Klakson","photo","Mode foto")
			row("camera","Pindah kamera","","camera")
			if d.creative:
				row("assist","Tegakkan kapal","","anchor")
		"radio":
			note("Sekarang    /    "+Catalog.RADIO[app.prefs.music],Ink.MINT)
			for i in Catalog.RADIO.size():
				row("station:%d"%i,Catalog.RADIO[i],"","radio","On" if i==app.prefs.music else "",i==app.prefs.music)
			if v.sky.override_state>=0:
				note("Cuaca ditetapkan di menu Atur lautan.")
			else:
				note(v.sky.broadcast(5),Ink.GOLD)
		"sandbox":
			note("Waktu   %s     /     %s"%[v.sky.clock_text(),MarineWeather.LABELS[v.sky.state]],Ink.MINT)
			pair("time:6.5","Pagi","time:12","Siang")
			pair("time:17.2","Senja","time:23","Malam")
			pair("wave","Ombak depan","cross_wave","Ombak samping")
			row("creatures","Munculkan objek","","collect")
			row("region","Pindah wilayah","Tujuan berikutnya","compass",OceanChart.BIOMES[(v.sky.region+1)%7])
			row("weather:-1","Cuaca otomatis")
			for i in MarineWeather.LABELS.size():
				row("weather:%d"%i,MarineWeather.LABELS[i],"","","" if i!=v.sky.override_state else "Aktif")
		"creatures":
			for kind in ["whale","crate","part","drum","log","ice","merchant","island","ghost","wreck"]:
				row("spawn:"+kind,OceanChart.ITEMS[kind],"","compass")
