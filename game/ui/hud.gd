class_name WheelHUD
extends Control

const PLATE := Color("082531df")
const EDGE := Color("aed7ca5c")
const DIR := ["U","TL","T","TG","S","BD","B","BL"]
var app
var regions := {}
var stick_center := Vector2.ZERO
var stick_id := -42
var view_touches := {}
var clean_mode := false
var photo := false
var clock := .0
var touch := false
var safe := Rect2()
var toast := ""
var toast_time := .0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func release() -> void:
	stick_id = -42
	view_touches.clear()
	app.controls.release()

func tell(value: String) -> void:
	toast = value
	toast_time = 3.35
	queue_redraw()

func _process(delta: float) -> void:
	clock += delta
	if toast_time>0.:
		toast_time = maxf(.0,toast_time-delta)
	if app.playing or toast_time>0. or toast!="":
		queue_redraw()
		if toast_time<=0.:
			toast = ""

func act_region(key: String, box: Rect2) -> void:
	if not regions.has(key):
		regions[key] = []
	regions[key].append(box)

func action(id: String,p: Vector2,ico: String,highlight := false) -> void:
	var r := Rect2(p-Vector2(24,24),Vector2(48,48))
	act_region(id,r)
	Ink.rect(self,r,Ink.GOLD if highlight else PLATE,15,EDGE,1)
	Ink.icon(self,ico,p,24.,Ink.NAVY if highlight else Ink.PAPER)

func strip(p: Vector2,w: float,value: float,color: Color) -> void:
	draw_rect(Rect2(p,Vector2(w,4)),Color("54737b"))
	draw_rect(Rect2(p,Vector2(w*clampf(value,0.,1.),4)),color)

func label_bar(mid: Vector2, label: String, gold := false, width := 0.) -> Rect2:
	var fs := 16
	while fs>11 and Ink.font(1).get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>safe.size.x-45.:
		fs -= 1
	var w := minf(safe.size.x-24.,maxf(width,Ink.font(1).get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+32))
	var r := Rect2(mid-Vector2(w*.5,21),Vector2(w,42))
	Ink.rect(self,r,Ink.GOLD if gold else PLATE,19,EDGE,1)
	Ink.text(self,Vector2(r.position.x+6,mid.y),label,fs,Ink.NAVY if gold else Ink.PAPER,1,HORIZONTAL_ALIGNMENT_CENTER,w-12)
	return r

func _draw() -> void:
	regions.clear()
	safe = app.safe_rect()
	var center := safe.get_center()
	var left := safe.position.x+15.
	var top := safe.position.y+14.
	var bottom := safe.end.y-16.
	var right := safe.end.x-15.
	var portrait := safe.size.aspect()<.95
	touch = OS.has_feature("mobile") or app.prefs.touch
	if app.page=="" and app.playing and not app.capturing:
		if photo:
			action("photo",Vector2(left+24,top+24),"exit")
			action("shutter",Vector2(center.x,bottom-32),"camera",true)
			label_bar(Vector2(center.x,top+24),"Mode foto")
		elif not clean_mode:
			var v: Voyage = app.voyage
			var b: Skiff = app.boat
			var d := v.d
			var bearing := posmod(roundi(rad_to_deg(b.forward().angle())+90.),360)
			var compass: String = DIR[roundi(bearing/45.)%8]
			var units := "kn"
			var active := "PILOT" if v.pilot else ("MESIN MATI" if not b.engine else "")
			var weather: String = MarineWeather.LABELS[v.sky.state]
			var weather_txt := v.sky.clock_text()+"  /  "+weather
			action("menu",Vector2(left+24,top+24),"menu")
			action("gear",Vector2(right-24,top+24),"gear")
			var hud_w := 150. if portrait else 194.
			var cbox := Rect2(center.x-hud_w*.5,top,hud_w,59.)
			Ink.rect(self,cbox,PLATE,14,EDGE,1)
			Ink.text(self,Vector2(cbox.position.x,top+17),"%03d°  %s"%[bearing,compass],18,Ink.PAPER,1,HORIZONTAL_ALIGNMENT_CENTER,hud_w)
			Ink.text(self,Vector2(cbox.position.x,top+40),weather_txt,12 if portrait else 14,Ink.MINT,0,HORIZONTAL_ALIGNMENT_CENTER,hud_w)
			act_region("nav",cbox)
			var signal_text := v.sky.broadcast(app.prefs.music)
			var warning_wave := incoming_wave(v,b)
			if toast_time<=0.:
				if warning_wave!="":
					label_bar(Vector2(center.x,top+88.),warning_wave,true)
				elif signal_text!="":
					var offset := 137. if portrait else 88.
					act_region("radio",label_bar(Vector2(center.x,top+offset),signal_text))
			var total := "Creative" if d.creative else Catalog.usd(d.cash)
			if portrait:
				action("hold",Vector2(left+24,top+82),"collect")
				action("camera",Vector2(right-24,top+82),"camera")
			else:
				action("camera",Vector2(right-80,top+24),"camera")
				action("hold",Vector2(right-136,top+24),"collect")
				var account := Rect2(left+57,top,193.,48.)
				Ink.rect(self,account,PLATE,14,EDGE,1)
				Ink.text(self,Vector2(left+74,top+24),total,18,Ink.PAPER,1)
				Ink.text(self,Vector2(left+161,top+24),"Lv. %d"%v.level(),15,Ink.MINT,1,HORIZONTAL_ALIGNMENT_RIGHT,74.)
				act_region("journal",account)
				var local := OceanChart.BIOMES[v.sky.region] as String
				label_bar(Vector2(left+105,top+78),"%s   ·   %.1f km"%[local,d.metres*.001],false,201.)
			var speed_label := ("%.1f  "%(b.speed*1.94384))+units
			var y := bottom-31. if not portrait else bottom-(174. if touch else 105.)
			var box := Rect2(center.x-133.,y-27.,266.,54.)
			Ink.rect(self,box,PLATE,17,EDGE,1)
			act_region("nav",box)
			Ink.text(self,Vector2(center.x-50,y),speed_label,19,Ink.PAPER,1,HORIZONTAL_ALIGNMENT_CENTER,100.)
			for j in 2:
				var x := center.x-119. if j==0 else center.x+58.
				var value: float = d.fuel/v.max_fuel() if j==0 else d.hull*.01
				var color := Ink.RED if value<.22 else (Ink.GOLD if j==0 else Ink.MINT)
				Ink.icon(self,"fuel" if j==0 else "hull",Vector2(x+9,y-5),17.,color)
				Ink.text(self,Vector2(x+22,y-5),"%d%%"%roundi(value*100.),13,Ink.PAPER,1)
				strip(Vector2(x,y+9),61.,value,color)
			if active!="" and v.fishing=="":
				label_bar(Vector2(center.x,y-54.),active)
			if touch:
				var control_x := center.x-48. if portrait else left+78.
				stick_center = Vector2(control_x,bottom-67.)
				draw_circle(stick_center,66.,Color("09283395"))
				draw_arc(stick_center,66.,0.,TAU,60,EDGE,2.,true)
				for j in 4:
					var u := Vector2.UP.rotated(j*PI/2.)
					draw_line(stick_center+u*46.,stick_center+u*58.,Ink.PAPER,2.,true)
				draw_circle(stick_center+app.controls.virtual*39.,24.,Ink.MINT)
				Ink.icon(self,"anchor",stick_center+app.controls.virtual*39.,25,Ink.NAVY)
				action("cast",Vector2(right-33,bottom-47),"fish",true)
				action("engine",Vector2(right-33,bottom-108),"engine",b.engine)
			else:
				action("cast",Vector2(right-24,bottom-24),"fish")
				action("radio",Vector2(right-80,bottom-24),"radio",app.prefs.music>0)
				var hints := "WASD   Kemudi     C   Kamera     F   Pancing"
				if app.controls.pad:
					hints = "Stik kiri   Kemudi     RB   Kamera     X   Pancing"
				if not portrait and safe.size.x>1016.:
					Ink.rect(self,Rect2(left,bottom-43,317,42),PLATE,12,EDGE,1)
					Ink.text(self,Vector2(left+14,bottom-22),hints,14,Ink.PAPER,0)
			draw_nearby(v,b,portrait,top,left,right,y)
			if v.rank("radar")>0:
				draw_radar(Vector2(left+58,top+177),b)
			if v.fishing!="":
				fish_panel(v,Vector2(center.x,y-94.))
			if not d.creative:
				var warning := ""
				if d.food<24 or d.drink<24 or d.energy<15.:
					warning = "Bekal menipis   ·   Buka persediaan"
				if d.fuel<=0. or d.motor<=0.:
					warning = "Mesin terhenti   ·   Buka persediaan"
				if d.water>25.:
					warning = "Air masuk %d%%   ·   Kuras"%d.water
				if warning!="":
					var offset := 195. if portrait and signal_text!="" else 153.
					act_region("hold",label_bar(Vector2(center.x,top+offset),warning,true))
	if toast_time>0. and not app.capturing:
		var p := Vector2(center.x,top+103 if app.page=="" else bottom-22.)
		var len_px := Ink.font(1).get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1.,16).x
		var fs := 16 if len_px<safe.size.x-45. else 13
		var w := minf(safe.size.x-24.,len_px+43.)
		Ink.rect(self,Rect2(p.x-w*.5,p.y-23,w,46.),Ink.NAVY,16,Ink.MINT,1)
		Ink.text(self,Vector2(p.x-w*.5+5,p.y),toast,fs,Ink.PAPER,1,HORIZONTAL_ALIGNMENT_CENTER,w-10)

func incoming_wave(v: Voyage,b: Skiff) -> String:
	if v.field.rogue_time<0.:
		return ""
	var pos := Vector2(b.position.x,b.position.z)
	var dist := pos.dot(v.field.rogue_dir)-v.field.rogue_line
	if dist< -5. or dist>144.:
		return ""
	var bearing := posmod(roundi(rad_to_deg((-v.field.rogue_dir).angle())+90.),360)
	var source: String = DIR[roundi(bearing/45.)%8]
	return "Ombak   ·   %s   %d m"%[source,maxi(0,roundi(dist))]

func draw_nearby(v: Voyage,b: Skiff,vertical: bool,top: float,left: float,right: float,y: float) -> void:
	var found: Dictionary = app.world.nearest
	var near: Dictionary = app.world.sighting
	if v.fishing!="":
		return
	if not found.is_empty():
		var hint := "" if touch else ("A  ·  " if app.controls.pad else "E  ·  ")
		var take: String = "Foto paus" if found.kind=="whale" else OceanChart.ITEMS[found.kind]
		var rect := label_bar(Vector2(safe.get_center().x,y-72.),hint+take,true)
		act_region("collect",rect)
	elif not near.is_empty() and near.dist<150. and toast_time<=0.:
		var delta: Vector2 = near.delta
		var p: Vector3 = near.node.position
		if not app.camera.is_position_behind(p):
			var pos: Vector2 = app.camera.unproject_position(p+Vector3.UP*2.5)
			pos.x = clampf(pos.x,left+86.,right-86.)
			pos.y = clampf(pos.y,top+132.,y-87.)
			# A swell may hide a faraway object. Leave the cabin silhouette clear.
			if absf(pos.x-safe.get_center().x)<111. and pos.y>safe.position.y+safe.size.y*.375:
				pos.y = safe.position.y+safe.size.y*.327
			var tag := "%s  %d m"%[OceanChart.ITEMS[near.kind],near.dist]
			var width := Ink.font(1).get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1.,13).x+26.
			Ink.rect(self,Rect2(pos.x-width*.5,pos.y-15,width,30),Color("082731cd"),12)
			Ink.text(self,Vector2(pos.x-width*.5,pos.y),tag,13,Ink.PAPER,1,HORIZONTAL_ALIGNMENT_CENTER,width)
			draw_circle(pos+Vector2(0,20),3.,Ink.GOLD)

func draw_radar(pos: Vector2,boat: Skiff) -> void:
	draw_circle(pos,54.,PLATE)
	for r in [26.,53.]:
		draw_arc(pos,r,0.,TAU,48,Color(Ink.MINT,.48),1.2,true)
	draw_colored_polygon(PackedVector2Array([pos+Vector2(0,-6),pos+Vector2(-4,4),pos+Vector2(4,4)]),Ink.MINT)
	for entry in app.world.active.values():
		if entry.dist<235. and entry.id!="apparition":
			var p := Vector2(entry.delta).rotated(-boat.forward().angle()-PI*.5)*.21
			var color := Ink.RED if entry.kind in OceanChart.OBSTACLES else Ink.GOLD
			draw_circle(pos+p,2.6,color)

func fish_panel(v: Voyage,pos: Vector2) -> void:
	var box := Rect2(pos-Vector2(161.,51.),Vector2(322.,102.))
	Ink.rect(self,box,PLATE,14,Ink.MINT,1)
	act_region("cast",box)
	var title := "Menanti umpan disambar…"
	var detail := "Sentuh untuk menarik kembali" if touch else ("X   ·   Batalkan" if app.controls.pad else "F   ·   Batalkan")
	var col := Ink.PAPER
	if v.fishing=="result":
		var item: Array = Catalog.FISH[v.catch_id]
		col = Color(Catalog.INKS[item[1]])
		title = item[0]+"   /   "+Catalog.RARITY[item[1]]
		detail = v.reward
	elif v.fishing=="bite":
		title = "Tarik saat jarum di warna emas"
		detail = "Ketuk di sini" if touch else ("X  •  Tarik" if app.controls.pad else "F  •  Tarik")
		var start := pos-Vector2(137,5)
		Ink.rect(self,Rect2(start,Vector2(274,14)),Ink.SEA,6)
		Ink.rect(self,Rect2(start+Vector2(274.*(v.target-v.window()),0),Vector2(548.*v.window(),14)),Ink.GOLD,5)
		var x := start.x+274.*v.needle()
		draw_line(Vector2(x,pos.y-11),Vector2(x,pos.y+15),Color.WHITE,4.,true)
	else:
		strip(pos-Vector2(130,2),260.,1.-v.fish_time/v.fish_total,Ink.MINT)
	Ink.text(self,pos-Vector2(155,26),title,17,col,1,HORIZONTAL_ALIGNMENT_CENTER,310)
	Ink.text(self,pos+Vector2(-155,27),detail,14,Ink.PAPER,0,HORIZONTAL_ALIGNMENT_CENTER,310)

func tap(id: int,point: Vector2,down: bool) -> void:
	if not down:
		if id==stick_id:
			stick_id = -42
			app.controls.virtual = Vector2.ZERO
		view_touches.erase(id)
		return
	for cmd: String in regions:
		for target: Rect2 in regions[cmd]:
			if target.has_point(point):
				app.pressed(cmd)
				return
	if touch and stick_id==-42 and point.distance_to(stick_center)<83. and not photo and not clean_mode:
		stick_id = id
		app.controls.virtual = ((point-stick_center)/55.).limit_length()
	else:
		view_touches[id] = point

func drag(id: int,point: Vector2,delta: Vector2) -> void:
	if id==stick_id:
		app.controls.virtual = ((point-stick_center)/55.).limit_length()
	elif view_touches.has(id):
		if view_touches.size()==1:
			app.camera.look(delta)
		elif view_touches.size()==2:
			var other: Vector2 = view_touches.values()[1 if view_touches.keys()[0]==id else 0]
			var start: Vector2 = view_touches[id]
			var spread := point.distance_to(other)-start.distance_to(other)
			app.camera.desired = clampf(app.camera.desired+spread/235.,0.,1.)
		view_touches[id] = point
