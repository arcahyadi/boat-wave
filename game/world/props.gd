class_name MarineProps
extends Forge

const ROPE := Color("ebbb76")
const DARK := Color("263746")
const BARK := Color("875031")
const WHITE := Color("fff1ca")
const RED := Color("d4542e")
const TEAL := Color("187881")
const GOLD := Color("ffbe48")
const ICE := Color("b7eeec")

func make(kind: String, mat: Material) -> MeshInstance3D:
	match kind:
		"log":
			rod(Vector3(-2.,.05,0),Vector3(2.1,.18,0),.32,BARK,9,.24)
			rod(Vector3(-2.02,.05,0),Vector3(-1.97,.05,0),.26,ROPE,9)
			rod(Vector3(.74,.05,0),Vector3(1.2,.73,.12),.15,BARK,6,.08)
			rod(Vector3(-1.,.03,0),Vector3(-1.3,.39,-.48),.127,BARK,6,.064)
		"ice":
			oval(Vector3(0,.14,0),Vector3(2.3,1.8,1.65),ICE)
			oval(Vector3(1.4,.14,0),Vector3(1.,.83,1.1),Color("daf5ff"))
		"crate","part":
			var c := BARK if kind=="crate" else TEAL
			box(Vector3(0,.25,0),Vector3(1.25,.9,1.25),c)
			for i in [-1.,1.]:
				box(Vector3(0,.25+.36*i,0),Vector3(1.32,.11,1.32),ROPE)
				box(Vector3(.43*i,.25,0),Vector3(.12,.96,1.34),GOLD if kind=="crate" else ICE)
				box(Vector3(0,.25,.63*i),Vector3(1.10,.1,.08),ROPE,Basis(Vector3.BACK,.6))
			box(Vector3(0,.74,0),Vector3(.42,.07,.42),DARK)
			rod(Vector3(0,.74,0),Vector3(0,1.6,0),.034,DARK)
			tri(Vector3(0,1.6,0),Vector3(0,1.21,0),Vector3(.84,1.37,0),Color("ffa12b",.0))
		"drum":
			rod(Vector3(0,-.37,0),Vector3(0,1.,0),.51,RED,12)
			for y: float in [.23,.76]:
				rod(Vector3(0,y,0),Vector3(0,y+.121,0),.54,WHITE,12)
			rod(Vector3(0,1,0),Vector3(0,1.13,0),.12,DARK)
		"whale","shadow":
			var c := Color("253945") if kind=="whale" else Color("172930")
			oval(Vector3(0,0,-1.55),Vector3(1.86,1.68,5.8),c,14,9)
			oval(Vector3(0,-.69,-2.),Vector3(1.71,1.29,5.42),Color("859ca4"))
			rod(Vector3(0,-.1,1.),Vector3(0,.42,5.57),1.26,c,11,.36)
			for s: float in [-1.,1.]:
				oval(Vector3(2.*s,-.45,-1.),Vector3(.7,.24,2.8),c,8,5,Basis(Vector3.UP,s*.61))
				oval(Vector3(s*1.1,.48,5.89),Vector3(1.42,.24,.59),c,8,5,Basis(Vector3.UP,-.29*s))
				oval(Vector3(1.71*s,.12,-3.74),Vector3(.105,.118,.13),Color("0c1e2a"))
				for i in 6:
					var z := -6.79+i*.54
					var radius := sqrt(1.-pow((z+1.55)/5.8,2.))
					var p := Vector3(s*1.29*radius,1.17*radius,z)
					oval(p,Vector3(.119,.094,.138),Color("657583"),6,3)
				rod(Vector3(1.62*s,-.31,-4.71),Vector3(.45*s,-.3,-7.11),.051,Color("182433"),5)
			oval(Vector3(0,1.596,-3.19),Vector3(.17,.046,.22),Color("182433"))
			tri(Vector3(0,1.2,.03),Vector3(0,1.94,1.6),Vector3(0,.9,2.6),c)
		"island","beacon":
			land(kind=="beacon")
		_:
			npc(kind)
	return finish(mat)

func land(phantom: bool) -> void:
	oval(Vector3(0,-2.,0.),Vector3(20.,4.1,16.),Color("cfac78"),12,6)
	oval(Vector3(-1.,.5,-1.),Vector3(14.,3.6,13.),Color("437561"))
	for i in 24:
		var a := i*TAU/24.
		var pt := Vector3(cos(a)*15.,.18,sin(a)*13.)
		var s := 1.3+sin(i*4.8)*.38
		oval(pt,Vector3(1.9,1.7,2.21)*s,Color("565765").lightened(i%4*.04),6,4)
	for i in 12:
		var a := i*2.41
		var pt := Vector3(cos(a)*8.,2.65,sin(a)*8.)
		var h := 4.+i%4
		rod(pt,pt+Vector3.UP*h,.26,BARK)
		for j in 3:
			var foot := pt+Vector3.UP*(1.+j*1.25)
			rod(foot,foot+Vector3.UP*3.4,2.-j*.36,Color("205047").lightened(j*.055),7,.0)
	var base := Vector3(-1.,3.,0.)
	for j in 5:
		rod(base+Vector3.UP*j*2.4,base+Vector3.UP*(j+1)*2.4,2.6-j*.2,WHITE if j%2==0 else RED,10,2.4-j*.2)
	rod(Vector3(-1.,15.,0.),Vector3(-1.,15.6,0.),2.15,DARK,12)
	rod(Vector3(-1.,15.6,0.),Vector3(-1.,17.8,0.),1.4,Color("85efff" if phantom else "ffce69",0.),10)
	rod(Vector3(-1.,17.8,0.),Vector3(-1.,19.65,0.),2.04,RED,10,.21)
	rod(Vector3(-1.,19.,0.),Vector3(-1.,22.,0.),.08,DARK)
	box(Vector3(4.,4.,3.),Vector3(4.,3.,3.4),WHITE)
	for s: float in [-1.,1.]:
		box(Vector3(4.+s*1.1,6.,3.),Vector3(2.75,.25,4.),RED,Basis(Vector3.BACK,-s*.51))
		box(Vector3(s*1.25,.42,16.),Vector3(.21,3.9,10.),BARK)
	box(Vector3(0,1.8,16.),Vector3(2.6,.21,10.),ROPE)

func npc(kind: String) -> void:
	var color: Color = {"tanker":RED,"service":GOLD,"merchant":TEAL,"research":Color("416388"),
		"fisher":Color("287449"),"wreck":BARK,"ghost":Color("4d6168"),"yacht":WHITE}.get(kind,DARK)
	oval(Vector3(0,.63,0),Vector3(2.2,1.45,5.9),color,10,6)
	box(Vector3(0,1.66,.61),Vector3(3.83,.24,7.7),WHITE)
	box(Vector3(0,2.2,1.41),Vector3(3.,1.46,3.4),color)
	box(Vector3(0,3.11,1.41),Vector3(2.79,.84,3.34),DARK)
	box(Vector3(0,3.59,1.41),Vector3(3.22,.19,3.72),WHITE)
	rod(Vector3(0,3.6,1.91),Vector3(0,6.65,1.91),.087,DARK)
	rod(Vector3(0,6.65,1.91),Vector3(0,6.87,1.91),.13,Color("ffbe59",.0))
	if kind=="tanker":
		rod(Vector3(-.35,2.33,-3.13),Vector3(-.35,2.33,-.25),.93,RED,12)
	elif kind in ["merchant","cargo","service","wreck"]:
		for j in 3:
			box(Vector3(-1.1+j*1.12,2.38,-1.83),Vector3(1.08,1.2,2.57),[RED,TEAL,ROPE][j])
	else:
		rod(Vector3(0,1.8,-2.),Vector3(0,6.2,-2.),.065,WHITE)
		tri(Vector3(0,6.1,-2.),Vector3(0,5.32,-2.),Vector3(0,5.56,-.4),RED)
