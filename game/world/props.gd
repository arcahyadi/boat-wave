class_name MarineProps
extends Forge

const ROPE := Color("ebbb76")
const DARK := Color("263746")
const BARK := Color("875031",.61)
const METAL := Color("a0b1b1",.35)
const WINDOW := Color("ffbf65",0.)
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
			var c := Color("253945",.86) if kind=="whale" else Color("172930")
			oval(Vector3(0,0,-1.55),Vector3(1.86,1.68,5.8),c,32,18,Basis.IDENTITY,true)
			oval(Vector3(0,-.69,-2.),Vector3(1.71,1.29,5.42),Color("859ca4"),24,12,Basis.IDENTITY,true)
			rod(Vector3(0,-.1,1.),Vector3(0,.42,5.57),1.26,c,20,.36)
			for s: float in [-1.,1.]:
				oval(Vector3(2.*s,-.45,-1.),Vector3(.7,.24,2.8),c,16,7,Basis(Vector3.UP,s*.61),true)
				oval(Vector3(s*1.1,.48,5.89),Vector3(1.42,.24,.59),c,14,6,Basis(Vector3.UP,-.29*s),true)
				oval(Vector3(1.71*s,.12,-3.74),Vector3(.105,.118,.13),Color("0c1e2a"))
				for i in 6:
					var z := -6.79+i*.54
					var radius := sqrt(1.-pow((z+1.55)/5.8,2.))
					var p := Vector3(s*1.29*radius,1.17*radius,z)
					oval(p,Vector3(.119,.094,.138),Color("657583"),6,3)
				rod(Vector3(1.62*s,-.31,-4.71),Vector3(.45*s,-.3,-7.11),.051,Color("182433"),5)
			oval(Vector3(0,1.596,-3.19),Vector3(.17,.046,.22),Color("182433"))
			for s: float in [-1.,1.]:
				var edge := Vector3(.14*s,1.63,1.31)
				var tip := Vector3(0.,1.91,1.98)
				var trailing := Vector3(.07*s,1.48,1.83)
				tri(Vector3(.17*s,1.33,.26),edge,Vector3(.14*s,.9,2.34),c)
				tri(edge,tip,trailing,c)
				tri(edge,trailing,Vector3(.14*s,.9,2.34),c)
				# Irregular skin marks clustered about the blowhole.
				for k in 19:
					var z := -5.12+sin(k*1.3)*1.27
					var x := s*(.53+.32*sin(k*5.31))
					var y := 1.68*sqrt(maxf(.001,1.-pow(x/1.86,2.)-pow((z+1.55)/5.8,2.)))
					oval(Vector3(x,y,z),Vector3(.025,.022,.06),Color("687982"),5,3)
				for j in 7:
					var x := s*(.2+.135*j)
					rod(Vector3(x,-1.02+x*x*.22,-5.9),Vector3(x*1.26,-1.84+x*x*.49,-2.1),.024,Color("a8b9bb"))
		"island","beacon":
			land(kind=="beacon")
		_:
			npc(kind)
	return finish(mat)

func land(phantom: bool) -> void:
	# Keep the chart's generator untouched. Only local scenery uses this seed.
	var rng := RandomNumberGenerator.new()
	rng.seed = 73204
	oval(Vector3(0,-2.,0.),Vector3(20.,4.1,16.),Color("bc9869"),23,9)
	oval(Vector3(-1.,.5,-1.),Vector3(14.,3.6,13.),Color("536b46"),18,9)
	for i in 58:
		var a := i*TAU/58.
		var pt := Vector3(cos(a)*15.,.28,sin(a)*13.)
		if pt.z>7. and absf(pt.x)<3.:
			continue
		var s := rng.randf_range(.64,1.46)
		var tilt := Basis(Vector3.UP,a)*Basis(Vector3.FORWARD,rng.randf_range(-.38,.39))
		oval(pt,Vector3(2.19,1.14+absf(sin(a*2.))*1.8,2.21)*s,Color("414347").lightened(rng.randf_range(.0,.22)),7,4,tilt)
		oval(pt*1.19,Vector3(1.84,.97,1.73)*s,Color("323b43"),6,4,tilt)
	for i in 26:
		var a := i*2.41
		var r := rng.randf_range(6.7,11.)
		var pt := Vector3(cos(a)*r,3.85-r*.16,sin(a)*r)
		if pt.z>0. and pt.x>-2. and pt.x<7.:
			continue
		var h := rng.randf_range(2.4,7.2)
		rod(pt,pt+Vector3.UP*h,.18,BARK,7,.048)
		for j in 5:
			var foot := pt+Vector3.UP*h*(.26+j*.124)
			var crown := foot+Vector3.UP*h*.29
			var leaf := Color("11372f").lightened(rng.randf_range(.0,.058)+j*.012)
			var width := h*(.28-.037*j)
			for k in 9:
				var yaw := (k+j*.39)*TAU/9.
				var edge := Vector3(cos(yaw),0.,sin(yaw))*width*rng.randf_range(.78,1.23)
				var side := Vector3(-edge.z,0.,edge.x)*.55
				var tip := foot+edge-Vector3.UP*rng.randf_range(.0,.34)
				tri(foot+side,crown,tip,leaf)
				tri(tip,crown,foot-side,leaf.lightened(.019))
	var base := Vector3(-1.,3.,0.)
	for j in 5:
		rod(base+Vector3.UP*j*2.4,base+Vector3.UP*(j+1)*2.4,2.6-j*.2,WHITE if j%2==0 else RED,24,2.4-j*.2)
		for x in [-1.,1.]:
			var center := base+Vector3(0.,j*2.4+1.,x*(2.51-j*.2))
			box(center,Vector3(.51,.96,.17),DARK)
			box(center+Vector3.BACK*x*.096,Vector3(.33,.74,.044),WINDOW)
	rod(Vector3(-1.,15.,0.),Vector3(-1.,15.6,0.),2.15,DARK,12)
	rod(Vector3(-1.,15.6,0.),Vector3(-1.,17.8,0.),1.4,Color("85efff" if phantom else "ffce69",0.),16)
	for i in 16:
		var dir := Vector3(cos(i*TAU/16.),0.,sin(i*TAU/16.))
		var bottom := base+Vector3.UP*12.56+dir*2.1
		rod(bottom,bottom+Vector3.UP*.90,.043,DARK)
		if i%2==0:
			var strut := base+Vector3.UP*12.6+dir*1.39
			rod(strut,strut+Vector3.UP*2.2,.065,DARK)
	for y: float in [15.97,16.46]:
		ring(Vector3(-1.,y,0.),Vector3.RIGHT*2.1,Vector3.BACK*2.1,.045,DARK)
	rod(Vector3(-1.,17.8,0.),Vector3(-1.,19.65,0.),2.04,RED,10,.21)
	rod(Vector3(-1.,19.,0.),Vector3(-1.,22.,0.),.08,DARK)
	box(Vector3(4.,4.,3.),Vector3(4.,3.,3.4),WHITE)
	for s: float in [-1.,1.]:
		box(Vector3(4.+s*1.1,6.,3.),Vector3(2.75,.25,4.),RED,Basis(Vector3.BACK,-s*.51))
		box(Vector3(4.+s*.86,4.17,4.71),Vector3(.91,1.22,.12),DARK)
		box(Vector3(4.+s*.86,4.17,4.81),Vector3(.68,.94,.10),WINDOW)
		box(Vector3(s*.95,1.52,16.),Vector3(.22,.43,10.),BARK)
		for k in 5:
			var pier := Vector3(s*1.24,0,11.+2.43*k)
			rod(pier-Vector3.UP*2.,pier+Vector3.UP*2.48,.144,BARK,10)
			rod(pier+Vector3.UP*2.4,pier+Vector3.UP*2.53,.16,ROPE)
			if k==4:
				rod(pier+Vector3.UP*2.53,pier+Vector3.UP*2.94,.12,WINDOW)
	for j in 24:
		box(Vector3(0,1.8,11.2+.416*j),Vector3(2.6,.18,.398),Color("916043",.68).lightened(.03*(j%3)))

func npc(kind: String) -> void:
	var color: Color = {"tanker":RED,"service":GOLD,"merchant":TEAL,"research":Color("416388"),
		"fisher":Color("287449"),"wreck":BARK,"ghost":Color("4d6168"),"yacht":WHITE}.get(kind,DARK)
	oval(Vector3(0,.64,0),Vector3(2.2,1.45,5.9),color,18,10,Basis.IDENTITY,true)
	mould(Vector3(0,1.48,.04),Vector3(3.74,.49,9.38),1.56,color)
	mould(Vector3(0,1.73,.04),Vector3(3.91,.15,9.56),1.59,WHITE)
	mould(Vector3(0,2.2,1.41),Vector3(3.,1.46,3.4),.35,color)
	mould(Vector3(0,3.11,1.41),Vector3(2.79,.84,3.34),.24,DARK)
	mould(Vector3(0,3.59,1.41),Vector3(3.22,.19,3.72),.37,WHITE)
	for s: float in [-1.,1.]:
		for j in 4:
			var p := Vector3(s*1.398,3.18,.36+j*.705)
			box(p,Vector3(.036,.41,.50),WINDOW if j!=2 else METAL)
			var foot := Vector3(s*1.83,1.77,-2.7+j*1.87)
			rod(foot,foot+Vector3.UP*.6,.027,METAL)
			if j>0:
				rod(foot+Vector3.UP*.6,foot+Vector3(0,.6,-1.87),.034,METAL)
		for j in 3:
			box(Vector3(-.81+j*.81,3.18,1.41+1.68*s),Vector3(.64,.39,.022),WINDOW)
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
