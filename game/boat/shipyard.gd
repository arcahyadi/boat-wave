class_name Shipyard
extends Forge

const INK := Color("192d39")
const BLACK := Color("101e26")
const WOOD := Color("914128",.66)
const OAK := Color("be8150",.55)
const BONE := Color("fff0c4")
const BRASS := Color("e8a957",.35)
const RUBBER := Color("192126")
const OXIDE := Color("ba4d2d")
const GLASS := Color("265265",0.3)
const STEEL := Color("728888",0.3)
const TRIM := Color("b8b59f",.35)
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
	coat.a = .8
	var root := Node3D.new()
	hull(tier)
	deck(tier)
	wheelhouse(tier)
	fittings(tier)
	outfit(tier)
	root.add_child(finish(mat))
	var helm := Forge.new()
	helm.ring(Vector3.ZERO,Vector3.RIGHT*.211, Vector3.UP*.211,.022,WOOD,Color.TRANSPARENT,48)
	helm.ring(Vector3.ZERO,Vector3.RIGHT*.19, Vector3.UP*.19,.004,BRASS,Color.TRANSPARENT,36)
	for i in 5:
		var a := TAU*i/5.+PI*.5
		var radial := Vector3(cos(a),sin(a),0.)
		helm.rod(Vector3.BACK*.036,radial*.215,.016,STEEL,12,.009)
		helm.rod(radial*.165,radial*.193,.015,BRASS,12)
		helm.rod(radial*.211,radial*.237,.025,WOOD,10,.017)
		helm.rod(radial*.232,radial*.238,.017,BRASS,10)
	helm.rod(Vector3(0,0,-.04), Vector3(0,0,.053),.054,BRASS,24)
	helm.rod(Vector3.BACK*.053,Vector3.BACK*.062,.044,INK,24)
	helm.rod(Vector3.BACK*.062,Vector3.BACK*.069,.019,BRASS,16)
	var wheel := helm.finish(mat)
	wheel.name = "Helm"
	wheel.position = Vector3(0,1.23,-.74)
	root.add_child(wheel)
	root.add_child(windshield(mat))
	root.add_child(instruments())
	for idx in 5:
		var part := Forge.new()
		var r := .107 if idx in [1,3] else .081
		part.rod(Vector3(0,-.019,0),Vector3(0,r*.83,0),.005,Color("ff6332",0.),5,.0025)
		part.rod(Vector3.ZERO,Vector3.BACK*.012,.014,BRASS,8)
		var needle := part.finish(mat)
		needle.name = "Dial%d"%idx
		needle.position = Vector3((idx-2)*.265,1.29,-.801)
		needle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(needle)
	bridge_props(root,mat)
	return root

func instruments() -> MeshInstance3D:
	# Five inset faces, one material and one draw. The dial needles are separate.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var r := (.107 if k in [1,3] else .081)*.845
		var center := Vector3((k-2)*.265,1.29,-.806)
		for i in 32:
			for j in [-1,i+1,i]:
				var q := Vector2.ZERO if j<0 else Vector2.from_angle(j*TAU/32.)
				var uv := Vector2(.5+q.x*.5,.5-q.y*.5)
				surface.set_normal(Vector3.BACK)
				surface.set_uv(Vector2((k+uv.x)*.2,uv.y))
				surface.set_uv2(uv)
				surface.add_vertex(center+Vector3(q.x,q.y,0)*r)
	var print_mat := ShaderMaterial.new()
	print_mat.shader = preload("res://art/dials.gdshader")
	print_mat.set_shader_parameter("sheet",preload("res://art/dials.png"))
	var cluster := MeshInstance3D.new()
	cluster.mesh = surface.commit()
	cluster.name = "Dials"
	cluster.material_override = print_mat
	cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cluster

func windshield(mat: Material) -> Node3D:
	var frame := Forge.new()
	for side: float in [-1.,1.]:
		var x := .742*side
		frame.rod(Vector3(x,0,0),Vector3(x,.79,0),.018,STEEL,9)
		frame.rod(Vector3(x,.79,0),Vector3(x*.95,.821,0),.016,STEEL,9)
		frame.rod(Vector3(x-.065,0,0),Vector3(x+.065,0,0),.033,BRASS,10)
	frame.rod(Vector3(-.708,.821,0),Vector3(.708,.821,0),.016,STEEL)
	frame.rod(Vector3(-.748,0,0),Vector3(.748,0,0),.021,RUBBER)
	frame.rod(Vector3(.48,.042,-.038),Vector3(.48,.042,.035),.032,STEEL,12)
	var hinge := frame.finish(mat)
	hinge.name = "Windshield"
	hinge.position = Vector3(0,1.447,-1.43)
	var wipe := Forge.new()
	wipe.rod(Vector3.ZERO,Vector3(0,.418,0),.010,BLACK,7,.006)
	wipe.rod(Vector3(0,.41,0),Vector3(0,.41,.02),.017,STEEL)
	wipe.box(Vector3(0,.418,.011),Vector3(.017,.511,.021),RUBBER)
	wipe.box(Vector3(0,.418,-.002),Vector3(.008,.465,.008),STEEL)
	var wiper := wipe.finish(mat)
	wiper.name = "Wiper"
	wiper.position = Vector3(.48,.042,-.031)
	hinge.add_child(wiper)
	return hinge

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

func hull(tier: int) -> void:
	var levels := [
		Vector3(-.63,.23,.0),Vector3(-.26,.77,.18),Vector3(.055,.92,.36),
		Vector3(.12,.94,.38),Vector3(.59,.995,.91),Vector3(.72,1.,1.),
		Vector3(.80,1.02,1.),Vector3(.87,1.0,1.),Vector3(.87,.91,1.),Vector3(.49,.87,.48)]
	var bands := [BLACK,OXIDE,BONE,coat,BONE,INK,OAK,WOOD,coat.darkened(.15)]
	match tier:
		1:
			bands = [BLACK,INK,BONE,coat,OAK,RUBBER,WOOD,OAK,Color("426469")]
		2:
			bands = [BLACK,INK,coat,BONE,coat,STEEL,BONE,BONE,INK]
		3:
			bands = [BLACK,OXIDE,coat,INK,coat,RUBBER,TRIM,TRIM,INK]
		4:
			bands = [BLACK,OXIDE,OAK,coat,INK,RUBBER,TRIM,TRIM,INK]
		5:
			bands = [INK,coat,TRIM,BONE,GLASS,TRIM,BONE,BONE,BONE]
	var last: Array[PackedVector3Array] = []
	# Interpolate the stations of the hull so the gunwale has a fair curve.
	var stations: Array[Vector4] = []
	for i in FRAMES.size()-1:
		var a: Vector4 = FRAMES[i]
		var b: Vector4 = FRAMES[i+1]
		var tangent_a := (b-Vector4(FRAMES[maxi(0,i-1)]))*.5
		var tangent_b := (Vector4(FRAMES[mini(FRAMES.size()-1,i+2)])-a)*.5
		for n in 4:
			var t := n*.25
			stations.append(a.lerp(b,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*tangent_a-t*tangent_b))
	stations.append(FRAMES[-1])
	for frame: Vector4 in stations:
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
			for s: float in [-1.,1.]:
				var flip := Vector3(s,1.,1.)
				rod(prev[6]*flip,side[6]*flip,.022,INK,7)
				rod(prev[7]*flip,side[7]*flip,.029,bands[7],8)
				var p := prev[4].lerp(prev[3],.15)*flip
				var q := side[4].lerp(side[3],.15)*flip
				rod(p,q,.012,BRASS,6)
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
		if tier in [2,5]:
			for k in 4:
				var port := Vector3(s*1.195,.37,-.33+.45*k)
				rod(port-Vector3.RIGHT*s*.035,port+Vector3.RIGHT*s*.036,.105,STEEL,16)
				rod(port+Vector3.RIGHT*s*.036,port+Vector3.RIGHT*s*.042,.084,GLASS,16)
			continue
		for z: float in [-.42,1.35]:
			var p := Vector3(1.255*s,.55,z)
			rod(p+Vector3.UP*.205,Vector3(1.19*s,.92,z+.05),.024,OAK)
			ring(p,Vector3.UP*.19,Vector3.BACK*.19,.061,RUBBER,Color.TRANSPARENT,12)

static func mirror(p: Vector3) -> Vector3:
	return Vector3(-p.x,p.y,p.z)

func deck(tier: int) -> void:
	for i in range(-5,6):
		box(Vector3(.17*i,.505,.67),Vector3(.164,.044,3.91),OAK if i%3 else Color("b57745"))
	for z: float in [1.3,2.24]:
		box(Vector3(0,.795,z),Vector3(1.98,.115,.33),WOOD)
		box(Vector3(0,.864,z),Vector3(1.88,.034,.325),OAK)
		for x: float in [-.82,.82]:
			box(Vector3(x,.66,z),Vector3(.085,.3,.28),INK)
			rod(Vector3(x,.871,z),Vector3(x,.891,z),.031,BRASS)
	if tier<2:
		_outboard()
	else:
		_inboard(tier)
	for s: float in [-1.,1.]:
		rod(Vector3(s*.87,.91,2.48),Vector3(s*.87,1.,2.48),.045,STEEL)
		rod(Vector3(s*.87,1.,2.39),Vector3(s*.87,1.,2.57),.034,STEEL)
		rod(Vector3(s*.89,.78,2.71),Vector3(s*.89,.78,2.77),.056,BRASS,12)
		rod(Vector3(s*.89,.78,2.77),Vector3(s*.89,.78,2.79),.042,LIGHT,12)

func _outboard() -> void:
	# A latched ice chest and a coil of hemp line.
	mould(Vector3(-.58,.71,1.75),Vector3(.58,.37,.45),.052,Color("267680"))
	mould(Vector3(-.58,.925,1.75),Vector3(.62,.08,.49),.047,BONE)
	box(Vector3(-.58,.86,2.),Vector3(.09,.13,.03),BRASS)
	for i in 3:
		ring(Vector3(.69,.9+.034*i,2.25),Vector3.RIGHT*.177,Vector3.BACK*.117,.022,Color("ebc387"),Color.TRANSPARENT,10)
	# Stern-mounted motor.
	box(Vector3(0,.50,2.84),Vector3(.47,.46,.39),INK)
	mould(Vector3(0,.77,2.97),Vector3(.58,.52,.55),.135,INK)
	mould(Vector3(0,.85,2.97),Vector3(.59,.081,.56),.131,coat)
	mould(Vector3(0,1.,2.97),Vector3(.55,.13,.53),.125,RUBBER)
	for j in 4:
		box(Vector3(0,.63+.033*j,3.247),Vector3(.31,.013,.016),STEEL)
	mould(Vector3(0,-.08,2.96),Vector3(.21,.92,.31),.085,INK)
	for z: float in [1.16,2.32]:
		for s: float in [-1.,1.]:
			rod(Vector3(s*.74,.53,z),Vector3(s*.74,.77,z),.027,STEEL,8)
	# Teak transom, mooring bollards, stern light and drain fittings.
	for k in 4:
		box(Vector3(0,.221+k*.116,2.732),Vector3(1.84,.106,.037),WOOD if k%2 else OAK)
	for s: float in [-1.,1.]:
		for j in 2:
			rod(Vector3(s*.76,.39,2.73),Vector3(s*.76,.39,2.82+j*.008),.092-j*.036,STEEL if j==0 else BLACK,16)
		rod(Vector3(s*.39,.81,2.47),Vector3(s*.39,.95,2.82),.029,BLACK,9)
		rod(Vector3(s*.39,.95,2.82),Vector3(s*.26,.89,2.95),.026,RUBBER,8)

func _inboard(tier: int) -> void:
	var leisure := tier==2 or tier==5
	var trim := BONE if leisure else INK
	mould(Vector3(0,.25,2.82),Vector3(2.08,.14,.58),.18,trim)
	for j in 4:
		box(Vector3(0,.333,2.73+.094*j),Vector3(1.87,.024,.086),OAK if leisure else STEEL)
	for s: float in [-1.,1.]:
		for k in 4:
			box(Vector3(.65*s,.435+k*.062,2.718),Vector3(.43,.032,.061),RUBBER)
		mould(Vector3(.845*s,1.01,1.82),Vector3(.38,.27,1.14),.094,trim)
		rod(Vector3(.64*s,-.08,2.72),Vector3(.64*s,-.08,2.83),.109,STEEL,12)
		rod(Vector3(.64*s,-.08,2.83),Vector3(.64*s,-.08,2.84),.089,RUBBER,12)
		for k in 3:
			var foot := Vector3(s*1.03,.8,1.+k*.71)
			rod(foot,foot+Vector3.UP*.52,.023,STEEL,8)
		rod(Vector3(s*1.03,1.32,1.),Vector3(s*1.03,1.32,2.42),.029,STEEL,9)
	if leisure:
		mould(Vector3(0,1.,2.32),Vector3(1.77,.21,.53),.086,BONE)
		mould(Vector3(0,1.19,2.52),Vector3(1.68,.32,.17),.07,coat)
		for k in range(-4,5):
			box(Vector3(k*.17,1.11,2.28),Vector3(.011,.009,.33),TRIM)
	else:
		mould(Vector3(0,.88,2.08),Vector3(1.2,.24,.64),.04,STEEL)
		for k in 7:
			box(Vector3((k-3)*.14,1.01,2.08),Vector3(.076,.026,.48),INK)

func wheelhouse(tier: int) -> void:
	var stern: float = [.38,.22,.79,1.09,1.15,.70][tier]
	var tall := 2.31
	box(Vector3(0,.978,-1.18),Vector3(1.64,.88,.52),BONE)
	mould(Vector3(0,1.394,-1.15),Vector3(1.73,.085,.55),.051,WOOD)
	mould(Vector3(0,1.27,-.894),Vector3(1.56,.29,.099),.038,INK)
	for y: float in [1.133,1.408]:
		rod(Vector3(-.748,y,-.841),Vector3(.748,y,-.841),.008,BRASS,9)
	for i in range(-3,4):
		var x := i*.215
		box(Vector3(x,1.007,-.898),Vector3(.211,.214,.06),WOOD)
		rod(Vector3(x,1.018,-.875),Vector3(x,1.018,-.842),.028,STEEL,12)
		rod(Vector3(x,1.018,-.842),Vector3(x,1.048,-.818),.012,RUBBER,8)
	for side: float in [-1.,1.]:
		for y: float in [1.178,1.363]:
			rod(Vector3(side*.713,y,-.862),Vector3(side*.713,y,-.838),.013,BRASS,8)
		rod(Vector3(side*.679,1.29,-.85),Vector3(side*.679,1.29,-.812),.019,LIGHT,10)
	for i in range(-2,3):
		var ctr := Vector3(i*.265,1.29,-.84)
		var r := .107 if absi(i)==1 else .081
		rod(ctr+Vector3.FORWARD*.023,ctr+Vector3.BACK*.018,r,BLACK,28)
		rod(ctr+Vector3.BACK*.018,ctr+Vector3.BACK*.032,r,BRASS,32,r*.92)
		ring(ctr+Vector3.BACK*.033,Vector3.RIGHT*r*.88,Vector3.UP*r*.88,.0037,STEEL,Color.TRANSPARENT,24)
	for s: float in [-1.,1.]:
		var x := .79*s
		box(Vector3(x,.94,(stern-1.42)/2.),Vector3(.092,.86,stern+1.42),BONE)
		box(Vector3(x,1.28,(stern-1.42)/2.),Vector3(.11,.086,stern+1.42),coat)
		for z: float in [stern,-1.38]:
			var top := Vector3(x*.96,2.32,z+.12)
			rod(Vector3(x,1.29,z),top,.036,STEEL,10,.031)
			rod(Vector3(x,1.29,z),Vector3(x,1.51,z+.025),.048,BRASS,10)
			rod(top+Vector3(0,-.23,-.027),top+Vector3(0,0.,-.23 if z>0 else .23),.016,STEEL,8)
			if tier!=0:
				box(Vector3(x,1.79,z),Vector3(.089,1.06,.10),OAK)
		box(Vector3(x,1.38,(stern-1.42)/2.),Vector3(.14,.082,stern+1.58),WOOD)
		if tier!=0:
			box(Vector3(x*1.04,1.86,-1.34),Vector3(.041,.86,.13),BONE)
		box(Vector3(x,1.02,stern),Vector3(.14,.46,.14),WOOD)
		rod(Vector3(x,2.405,-.92),Vector3(x,2.53,-.92),.076,Color("fb3721",0.) if s<0 else Color("42fb94",0.))
		rod(Vector3(x,2.53,-.92),Vector3(x,2.57,-.92),.084,INK)
	var mid := (stern-1.4)*.5
	for i in 3:
		var canvas: Color = [Color("205262",.78),OAK,BONE,INK,TRIM,BONE][tier]
		var curve := .36 if tier in [2,5] else .14
		mould(Vector3(0,tall+i*.065,mid),Vector3(2.01-i*.08,.074,stern+1.86-i*.06),curve,[INK,coat,canvas][i])
	for i in range(-3,4):
		box(Vector3(i*.226,tall+.17,mid),Vector3(.009,.010,stern+1.59),INK if tier==0 else TRIM)
	for s: float in [-1.,1.]:
		rod(Vector3(s*.87,2.5,mid-.74),Vector3(s*.87,2.5,mid+.74),.019,STEEL,10)
		for z: float in [mid-.74,mid+.74]:
			rod(Vector3(s*.87,2.42,z),Vector3(s*.87,2.5,z),.021,STEEL,8)
	var lamp := Vector3(-.56,1.98,stern)
	rod(lamp+Vector3.UP*.18,lamp+Vector3.UP*.32,.014,BRASS,10)
	rod(lamp,lamp+Vector3.UP*.185,.075,LIGHT,14)
	for h: float in [0.,.185]:
		rod(lamp+Vector3.UP*(h-.018),lamp+Vector3.UP*(h+.014),.105,BRASS,16,.087)
	for i in 5:
		var p := lamp+Vector3(cos(i*TAU/5.),0.,sin(i*TAU/5.))*.079
		rod(p,p+Vector3.UP*.185,.006,INK)
	mould(Vector3(0,1.035,.225),Vector3(.63,.16,.47),.061,INK)
	box(Vector3(0,.79,.225),Vector3(.15,.55,.15),STEEL)
	mould(Vector3(0,1.22,.48),Vector3(.63,.48,.128),.055,INK)
	for y: float in [1.12,1.21,1.30,1.39]:
		box(Vector3(0,y,.542),Vector3(.52,.015,.011),BLACK)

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
	if tier==1:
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
	if tier==4:
		box(Vector3(0,2.62,.51), Vector3(1.51,.27,.76),coat)
		box(Vector3(0,2.91,.51), Vector3(1.39,.31,.67),GLASS)
		box(Vector3(0,3.12,.51), Vector3(1.62,.13,.87),BONE)

# Details stay outside the central sightline and the seat-to-stern zoom path.
func outfit(tier: int) -> void:
	match tier:
		0:
			# Handrails, two rod sockets and an open aft deck.
			for s: float in [-1.,1.]:
				rod(Vector3(s*.91,.74,1.7),Vector3(s*1.07,1.03,1.86),.044,STEEL,10)
				rod(Vector3(s*1.07,1.03,1.86),Vector3(s*1.08,1.05,1.87),.035,BLACK,10)
				rod(Vector3(s*.85,.98,.36),Vector3(s*1.08,.96,1.52),.018,BRASS,8)
		1:
			# Fishing winch, block and net buoys on the working boat.
			for s: float in [-1.,1.]:
				var boom := Vector3(s*1.41,3.34,1.27)
				rod(Vector3(s*.93,1.,1.87),boom,.035,WOOD,9,.023)
				rod(boom,Vector3(s*.79,2.79,1.81),.013,OAK)
				rod(boom,Vector3(s*1.21,1.09,.94),.011,OAK)
				rod(Vector3(s*.77,2.72,1.81),Vector3(s*.83,2.72,1.81),.09,BRASS,12)
			for j in 4:
				mould(Vector3(.64,.88+j*.09,1.74),Vector3(.56,.085,.77),.041,Color("286661"))
			rod(Vector3(-1.,1.3,1.94),Vector3(-.62,1.3,1.94),.182,STEEL,16)
			for j in 7:
				rod(Vector3(-.97+j*.05,1.3,1.94),Vector3(-.94+j*.05,1.3,1.94),.205,OAK,12)
				var p := Vector3(1.18,.89,.59+j*.23)
				oval(p,Vector3(.10,.13,.10),BONE if j%2 else OXIDE)
			rod(Vector3(-.8,1.36,1.92),Vector3(-.79,2.78,1.81),.018,OAK)
		2:
			# Enclosed cruiser side windows and a low curved foredeck hatch.
			mould(Vector3(0,1.09,-2.06),Vector3(1.29,.16,.78),.22,BONE)
			mould(Vector3(0,1.19,-2.),Vector3(.87,.058,.48),.13,GLASS)
			for s: float in [-1.,1.]:
				mould(Vector3(.811*s,1.85,-.30),Vector3(.064,.81,1.92),.03,GLASS)
				rod(Vector3(s*.85,1.38,.19),Vector3(s*.85,2.34,.0),.04,BONE,10)
		3:
			# Expedition roof rack with rolled tarpaulins and survey aerials.
			for s: float in [-1.,1.]:
				mould(Vector3(.80*s,1.84,.35),Vector3(.10,.94,1.38),.045,INK)
				for j in 2:
					mould(Vector3(.86*s,1.85,.03+j*.61),Vector3(.051,.51,.53),.022,GLASS)
				mould(Vector3(.533*s,1.90,1.1),Vector3(.54,.84,.078),.033,TRIM)
				mould(Vector3(.533*s,1.92,1.16),Vector3(.413,.52,.07),.028,GLASS)
			rod(Vector3(0,2.52,-.42),Vector3(0,3.18,-.42),.081,INK,10)
			oval(Vector3(0,3.26,-.42),Vector3(.34,.34,.34),BONE,16,10)
			for j in 3:
				rod(Vector3(-.63,2.62,.07+j*.24),Vector3(.63,2.62,.07+j*.24),.113,OXIDE if j==1 else OAK,12)
			for s: float in [-1.,1.]:
				rod(Vector3(s*.53,2.7,0),Vector3(s*.53,2.7,.69),.031,INK,9)
				rod(Vector3(s*.93,2.4,.8),Vector3(s*1.09,3.42,.9),.019,STEEL)
				mould(Vector3(.82*s,1.01,1.06),Vector3(.34,.30,.7),.06,Color("9f601b"))
		4:
			# Upper wheelhouse, external ladder and radar bar.
			for s: float in [-1.,1.]:
				for j in 3:
					box(Vector3(.705*s,2.97,.28+.23*j),Vector3(.035,.32,.034),BONE)
				rod(Vector3(.87*s,2.42,-.9),Vector3(.87*s,2.42,.97),.035,STEEL)
			for x: float in [-.92,-.61]:
				rod(Vector3(x,1.,1.3),Vector3(x,2.50,1.3),.024,STEEL)
			for j in 7:
				rod(Vector3(-.92,1.13+j*.203,1.3),Vector3(-.61,1.13+j*.203,1.3),.017,TRIM)
			rod(Vector3(0,3.15,.4),Vector3(0,3.46,.4),.069,STEEL)
			mould(Vector3(0,3.46,.4),Vector3(1.4,.11,.17),.07,BONE)
		5:
			# Swept arch and upholstered sun pad leave a clear central aisle.
			for i in 4:
				mould(Vector3(0,2.5+i*.044,.11+.066*i),Vector3(1.68-.20*i,.057,1.27-.19*i),.27,BONE)
			for s: float in [-1.,1.]:
				rod(Vector3(s*.81,1.36,-1.54),Vector3(s*.81,2.36,-.87),.071,BONE,12)
				mould(Vector3(s*.88,1.35,-.12),Vector3(.19,.25,2.52),.085,BONE)
				mould(Vector3(s*.79,1.817,.225),Vector3(.075,.84,.69),.034,GLASS)
				rod(Vector3(s*.88,1.32,1.64),Vector3(s*.84,2.71,.59),.099,BONE,12,.071)
				rod(Vector3(s*.84,2.71,.59),Vector3(s*.64,2.85,.59),.073,BONE,12)
				mould(Vector3(s*.62,1.,1.53),Vector3(.58,.16,.90),.12,BONE)
				mould(Vector3(s*.62,1.12,1.24),Vector3(.57,.17,.24),.08,coat)
				rod(Vector3(s*1.01,1.,.74),Vector3(s*1.02,1.,2.46),.036,STEEL,10)
			mould(Vector3(0,2.85,.59),Vector3(1.44,.14,.36),.16,BONE)
			mould(Vector3(0,1.11,-2.),Vector3(1.24,.21,.78),.27,BONE)
