class_name Shipyard
extends Forge

const INK := Color("192d39")
const BLACK := Color("101e26")
const WOOD := Color("975134")
const OAK := Color("c98950")
const BONE := Color("fff0c4")
const BRASS := Color("ffb647")
const RUBBER := Color("192126")
const OXIDE := Color("ba4d2d")
const GLASS := Color("265265",0.3)
const STEEL := Color("728888",0.3)
const TRIM := Color("b8b59f")
const LIGHT := Color("ffcf70",0.0)
const COATS := ["dd4d28","307985","ecd6a1","674270","163f66","ef8b25"]
const FRAMES := [
	# z, half beam, sheer rise, keel offset
	Vector4(-3.34,.025,.42,.84), Vector4(-2.78,.64,.28,.5),
	Vector4(-2.08,1.01,.15,.23), Vector4(-1.22,1.17,.06,.06),
	Vector4(-.28,1.24,.0,.0), Vector4(1.55,1.22,.0,.0), Vector4(2.7,1.05,.07,-.06)
]
var coat := Color(COATS[0])

func ship(tier: int, skin: int, mat: Material) -> Node3D:
	coat = Color(COATS[skin])
	var root := Node3D.new()
	hull()
	deck()
	wheelhouse(tier)
	fittings(tier)
	root.add_child(finish(mat))
	var helm := Forge.new()
	helm.ring(Vector3.ZERO,Vector3.RIGHT*.215, Vector3.UP*.215,.022,WOOD)
	for i in 3:
		var a := TAU*i/3.+.52
		helm.rod(Vector3.ZERO,Vector3(cos(a),sin(a),0)*.213,.012,STEEL)
	helm.rod(Vector3(0,0,-.04), Vector3(0,0,.04),.054,BRASS,12)
	var wheel := helm.finish(mat)
	wheel.name = "Helm"
	wheel.position = Vector3(0,1.23,-.74)
	root.add_child(wheel)
	var wipe := Forge.new()
	wipe.rod(Vector3.ZERO,Vector3(.01,.48,0),.009,INK)
	wipe.box(Vector3(.01,.4,0),Vector3(.016,.45,.023),RUBBER)
	var wiper := wipe.finish(mat)
	wiper.name = "Wiper"
	wiper.position = Vector3(.48,1.43,-1.425)
	root.add_child(wiper)
	for idx in 5:
		var part := Forge.new()
		var r := .107 if idx in [1,3] else .081
		part.rod(Vector3(0,-.019,0),Vector3(0,r*.85,0),.007,Color("ff6332",0.),5,.003)
		part.rod(Vector3.ZERO,Vector3.BACK*.012,.014,BRASS,8)
		var needle := part.finish(mat)
		needle.name = "Dial%d"%idx
		needle.position = Vector3((idx-2)*.265,1.29,-.801)
		needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(needle)
	bridge_props(root,mat)
	return root

func bridge_props(root: Node3D,mat: Material) -> void:
	# The chart, compass binnacle and bound log are all on the ledge below the glass.
	var station := Forge.new()
	var paper := Color("e6cf95")
	station.box(Vector3(-.52,1.445,-1.136),Vector3(.44,.013,.29),paper,Basis(Vector3.UP,.08))
	for k in 4:
		station.box(Vector3(-.52,1.453,-1.23+k*.06),Vector3(.355,.002,.002),Color("a59f77"))
	for k in 6:
		station.box(Vector3(-.67+k*.059,1.453,-1.14),Vector3(.002,.002,.22),Color("a59f77"))
	for k in 5:
		station.oval(Vector3(-.64+k*.051,1.455,-1.15+.037*cos(k*1.46)),Vector3(.029,.002,.017),Color("628f76"),7,3)
	station.rod(Vector3(-.42,1.466,-1.07),Vector3(-.198,1.466,-1.14),.008,OXIDE,6)
	station.rod(Vector3(-.198,1.466,-1.14),Vector3(-.182,1.466,-1.145),.008,BONE,6,.001)
	var leather := Color("603523")
	var tilt := Basis(Vector3.UP,-.22)
	var book := Vector3(.524,1.45,-1.13)
	station.box(book,Vector3(.35,.02,.269),leather,tilt)
	station.box(book+Vector3.UP*.021,Vector3(.34,.03,.26),paper,tilt)
	station.box(book+Vector3.UP*.041,Vector3(.35,.01,.269),leather,tilt)
	station.box(book+tilt*Vector3(.115,.024,0),Vector3(.021,.064,.274),BRASS,tilt)
	station.ring(book+tilt*Vector3(-.032,.048,0),Vector3.RIGHT*.056,Vector3.BACK*.056,.003,BRASS)
	station.rod(Vector3(0,1.436,-1.24),Vector3(0,1.469,-1.24),.136,BLACK,12,.107)
	station.rod(Vector3(0,1.469,-1.24),Vector3(0,1.495,-1.24),.106,BRASS,12)
	station.rod(Vector3(0,1.495,-1.24),Vector3(0,1.499,-1.24),.09,INK,16)
	for i in 16:
		var a := TAU*i/16.
		var p := Vector3(cos(a),0.,sin(a))
		var center := Vector3(0,1.502,-1.24)
		station.rod(center+p*(.066 if i%4==0 else .077),center+p*.085,.003,BONE,4)
	root.add_child(station.finish(mat))
	var rotor := Forge.new()
	for sign_y: float in [-1.,1.]:
		rotor.tri(Vector3(-.016,0,0),Vector3(.016,0,0),Vector3(0,0,-sign_y*.072),Color("ff6640",0.) if sign_y>0. else BONE)
	var compass := rotor.finish(mat)
	compass.name = "Compass"
	compass.position = Vector3(0,1.512,-1.24)
	compass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(compass)

func hull() -> void:
	var levels := [
		Vector3(-.63,.23,.0),Vector3(-.26,.77,.18),Vector3(.055,.92,.36),
		Vector3(.12,.94,.38),Vector3(.59,.995,.91),Vector3(.72,1.,1.),
		Vector3(.80,1.02,1.),Vector3(.87,1.0,1.),Vector3(.87,.91,1.),Vector3(.49,.87,.48)]
	var bands := [BLACK,OXIDE,BONE,coat,BONE,INK,OAK,WOOD,coat.darkened(.15)]
	var last: Array[PackedVector3Array] = []
	for frame: Vector4 in FRAMES:
		var side := PackedVector3Array()
		for layer: Vector3 in levels:
			side.append(Vector3(frame.y*layer.y,layer.x+layer.z*frame.z,frame.x+frame.w*(1.-layer.z)))
		if last.size()>0:
			var prev := last[-1]
			for j in range(1,levels.size()):
				var paint_color: Color = bands[j-1]
				face(prev[j-1],prev[j],side[j],side[j-1],paint_color)
				face(mirror(side[j-1]),mirror(side[j]),mirror(prev[j]),mirror(prev[j-1]),paint_color)
			face(mirror(prev[0]),prev[0],side[0],mirror(side[0]),BLACK)
			face(prev[-1],mirror(prev[-1]),mirror(side[-1]),side[-1],WOOD)
			if frame.x < -1.:
				face(prev[8],mirror(prev[8]),mirror(side[8]),side[8],OAK)
		last.append(side)
	for end in [0,last.size()-1]:
		var row := last[end]
		for j in range(1,levels.size()):
			face(mirror(row[j-1]),row[j-1],row[j],mirror(row[j]),bands[j-1])
	for s: float in [-1.,1.]:
		for j in range(1,5):
			var u: Vector4 = FRAMES[j-1]
			var v: Vector4 = FRAMES[j]
			var a := Vector3(u.y*s,.87+u.z,u.x)
			var b := Vector3(v.y*s,.87+v.z,v.x)
			rod(a,a+Vector3.UP*.34,.021,STEEL)
			rod(a+Vector3.UP*.34,b+Vector3.UP*.34,.024,TRIM)
			if j==4:
				rod(b,b+Vector3.UP*.34,.021,STEEL)
		for z: float in [-.42,1.35]:
			var p := Vector3(1.255*s,.55,z)
			rod(p+Vector3.UP*.205,Vector3(1.19*s,.92,z+.05),.024,OAK)
			ring(p,Vector3.UP*.19,Vector3.BACK*.19,.061,RUBBER,Color.TRANSPARENT,12)

static func mirror(p: Vector3) -> Vector3:
	return Vector3(-p.x,p.y,p.z)

func deck() -> void:
	for i in range(-5,6):
		box(Vector3(.17*i,.505,.67),Vector3(.164,.044,3.91),OAK if i%3 else Color("b57745"))
	for z: float in [1.3,2.24]:
		box(Vector3(0,.795,z),Vector3(1.98,.115,.33),WOOD)
		box(Vector3(0,.864,z),Vector3(1.88,.034,.325),OAK)
		for x: float in [-.82,.82]:
			box(Vector3(x,.66,z),Vector3(.085,.3,.28),INK)
			rod(Vector3(x,.871,z),Vector3(x,.891,z),.031,BRASS)
	# A latched ice chest and a coil of hemp line.
	box(Vector3(-.58,.71,1.75),Vector3(.58,.37,.45),Color("267680"))
	box(Vector3(-.58,.925,1.75),Vector3(.62,.08,.49),BONE)
	box(Vector3(-.58,.86,2.),Vector3(.09,.13,.03),BRASS)
	for i in 3:
		ring(Vector3(.69,.9+.034*i,2.25),Vector3.RIGHT*.177,Vector3.BACK*.117,.022,Color("ebc387"),Color.TRANSPARENT,10)
	# Stern-mounted motor.
	box(Vector3(0,.50,2.84),Vector3(.47,.46,.39),INK)
	box(Vector3(0,.77,2.97),Vector3(.58,.52,.48),RUBBER)
	box(Vector3(0,.85,2.97),Vector3(.59,.10,.49),coat)
	box(Vector3(0,1.03,2.97),Vector3(.51,.08,.43),STEEL)
	box(Vector3(0,-.04,2.96),Vector3(.18,.8,.31),INK)
	for s: float in [-1.,1.]:
		rod(Vector3(s*.87,.91,2.48),Vector3(s*.87,1.,2.48),.045,STEEL)
		rod(Vector3(s*.87,1.,2.39),Vector3(s*.87,1.,2.57),.034,STEEL)

func wheelhouse(tier: int) -> void:
	var stern := .38 if tier<2 else .8
	var tall := 2.31
	box(Vector3(0,.978,-1.18),Vector3(1.64,.88,.52),BONE)
	box(Vector3(0,1.394,-1.15),Vector3(1.73,.085,.55),WOOD)
	box(Vector3(0,1.27,-.888),Vector3(1.55,.29,.065),INK)
	for i in range(-2,3):
		var ctr := Vector3(i*.265,1.29,-.84)
		var r := .107 if absi(i)==1 else .081
		rod(ctr,ctr+Vector3.BACK*.026,r,TRIM,16)
		rod(ctr,ctr+Vector3.BACK*.033,r*.84,BLACK,16)
		for mark in 13:
			var a := (float(mark)/12.-.5)*4.48
			var v := Vector3(-sin(a),cos(a),0)
			var tick := Color("ee5336",.0) if (mark<2 and i<0) or (mark>10 and i>0) else Color("ffe4a2",0.)
			rod(ctr+v*r*(.62 if mark%3==0 else .71)+Vector3.BACK*.034,ctr+v*r*.80+Vector3.BACK*.034,.0033,tick,4)
		box(ctr+Vector3(0,-r*.49,.036),Vector3(r*.53,.006,.005),Color("80e6d6",0.))
	for s: float in [-1.,1.]:
		var x := .79*s
		box(Vector3(x,.94,(stern-1.42)/2.),Vector3(.092,.86,stern+1.42),BONE)
		box(Vector3(x,1.28,(stern-1.42)/2.),Vector3(.11,.086,stern+1.42),coat)
		for z: float in [stern,-1.38]:
			box(Vector3(x,1.79,z),Vector3(.092,1.06,.10),OAK)
		box(Vector3(x,1.38,(stern-1.42)/2.),Vector3(.14,.082,stern+1.58),WOOD)
		box(Vector3(x*1.04,1.86,-1.34),Vector3(.041,.86,.13),BONE)
		# The transparent windscreen and droplets are a separate material.
		box(Vector3(x,1.823,-1.18),Vector3(.014,.823,.095),STEEL)
		box(Vector3(x,1.02,stern),Vector3(.14,.46,.14),WOOD)
		rod(Vector3(x,2.405,-.92),Vector3(x,2.53,-.92),.076,Color("fb3721",0.) if s<0 else Color("42fb94",0.))
		rod(Vector3(x,2.53,-.92),Vector3(x,2.57,-.92),.084,INK)
	var mid := (stern-1.4)*.5
	for i in 3:
		box(Vector3(0,tall+i*.065,mid),Vector3(2.01-i*.08,.074,stern+1.86-i*.06),[INK,coat,BONE][i])
	for i in range(-3,4):
		box(Vector3(i*.226,tall+.17,mid),Vector3(.03,.023,stern+1.59),TRIM)
	rod(Vector3(-.55,2.16,stern),Vector3(-.55,2.34,stern),.105,LIGHT,8)
	box(Vector3(-.55,2.245,stern),Vector3(.25,.027,.23),BRASS)
	box(Vector3(0,1.035,.225),Vector3(.63,.16,.47),INK)
	box(Vector3(0,.79,.225),Vector3(.15,.55,.15),STEEL)
	box(Vector3(0,1.22,.48),Vector3(.63,.48,.128),INK)

func fittings(tier: int) -> void:
	ring(Vector3(.59,1.311,.54 if tier<2 else .96),Vector3.RIGHT*.24,Vector3.UP*.24,.063,Color("ff5d26"),BONE)
	var foot := Vector3(-.47,2.49,-.42)
	rod(foot,foot+Vector3.UP*1.11,.043,WOOD,8,.021)
	rod(foot+Vector3.UP*1.09,foot+Vector3.UP*1.20,.053,LIGHT)
	rod(foot+Vector3(-.41,.65,0),foot+Vector3(.38,.65,0),.025,TRIM)
	var pennant := foot+Vector3.UP*1.06
	tri(pennant,pennant+Vector3(0,-.29,0),pennant+Vector3(.12,-.16,.72),coat)
	tri(pennant,pennant+Vector3(0,-.29,0),pennant+Vector3(.038,-.146,.24),BONE)
	rod(Vector3(.6,2.48,.06), Vector3(.6,3.51,.22),.012,STEEL,5)
	rod(Vector3(0,2.50,-1.30),Vector3(0,2.5,-1.59),.12,INK,10,.16)
	rod(Vector3(0,2.50,-1.59),Vector3(0,2.50,-1.61),.14,LIGHT,10)
	if tier in [1,3,4]:
		# A-frame and trawling lines.
		for s: float in [-1.,1.]:
			var foot_a := Vector3(s, .86, 1.91)
			var head := Vector3(.79*s,2.79,1.81)
			rod(foot_a,head,.043,TRIM)
			rod(head,Vector3(s, .89, .52),.016,STEEL)
		rod(Vector3(-1.,2.79,1.81), Vector3(1.,2.79,1.81),.052,BRASS)
	if tier >= 2:
		rod(Vector3(.19,2.48,-.55),Vector3(.19,2.79,-.55),.073,INK)
		rod(Vector3(.19,2.75,-.55),Vector3(.19,2.91,-.55),.24,BONE,14)
	if tier >= 4:
		box(Vector3(0,2.62,.51), Vector3(1.51,.27,.76),coat)
		box(Vector3(0,2.91,.51), Vector3(1.39,.31,.67),GLASS)
		box(Vector3(0,3.12,.51), Vector3(1.62,.13,.87),BONE)
