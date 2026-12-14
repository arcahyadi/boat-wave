class_name Forge
extends RefCounted

## A mesh assembled once per design. All finishes share a draw call.
var verts := PackedVector3Array()
var norms := PackedVector3Array()
var tints := PackedColorArray()

static func paint() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/paint.gdshader")
	mat.set_shader_parameter("grain",preload("res://art/fields.png"))
	return mat

func finish(material: Material) -> MeshInstance3D:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = verts
	data[Mesh.ARRAY_NORMAL] = norms
	data[Mesh.ARRAY_COLOR] = tints
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,material)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	return instance

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var cross := (b-a).cross(c-a)
	if cross.length_squared() < 0.00000000000001:
		return
	var n := cross.normalized()
	verts.append(a)
	verts.append(c)
	verts.append(b)
	for i in 3:
		norms.append(n)
		tints.append(color)

func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color) -> void:
	tri(a,b,c,col)
	tri(c,d,a,col)

func box(at: Vector3, dims: Vector3, col: Color, rot := Basis.IDENTITY) -> void:
	var x := rot.x*dims.x*.5
	var y := rot.y*dims.y*.5
	var z := rot.z*dims.z*.5
	for s: float in [-1.0,1.0]:
		face(at+x*s-y-z*s,at+x*s+y-z*s,at+x*s+y+z*s,at+x*s-y+z*s,col)
		face(at-x*s+y*s-z,at-x*s+y*s+z,at+x*s+y*s+z,at+x*s+y*s-z,col)
		face(at-x*s-y+z*s,at+x*s-y+z*s,at+x*s+y+z*s,at-x*s+y+z*s,col)

func rod(a: Vector3,b: Vector3,r: float,col: Color,ends := 7,tip := -1.0) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(Vector3.UP if absf(axis.y)<.85 else Vector3.RIGHT).normalized()
	var y := axis.cross(x)
	var old := x
	if tip < 0.0:
		tip = r
	for i in range(1,ends+1):
		var t := TAU*i/ends
		var v := x*cos(t)+y*sin(t)
		var start := norms.size()
		face(a+old*r,a+v*r,b+v*tip,b+old*tip,col)
		if ends>=8 and norms.size()==start+6:
			var taper := axis*(r-tip)/maxf(a.distance_to(b),.001)
			var u := (old+taper).normalized()
			var w := (v+taper).normalized()
			norms[start] = u
			norms[start+1] = w
			norms[start+2] = w
			norms[start+3] = w
			norms[start+4] = u
			norms[start+5] = u
		tri(a,a+v*r,a+old*r,col)
		tri(b,b+old*tip,b+v*tip,col)
		old = v

## Rounded horizontal corners with a chamfer top and bottom. Used for cast
## housings, padded seats and hatch lids where a hard cube catches no glints.
func mould(at: Vector3, size: Vector3, radius: float, col: Color) -> void:
	var r := minf(radius,minf(size.x,size.z)*.48)
	var h := size.y*.5
	var bevel := minf(r*.45,h*.75)
	var last := PackedVector3Array()
	for j in 4:
		var row := PackedVector3Array()
		var y: float = [-h,-h+bevel,h-bevel,h][j]
		var ring_radius := r-bevel if j==0 or j==3 else r
		for corner in 4:
			var xz := Vector3(1. if corner==0 or corner==3 else -1.,0.,1. if corner<2 else -1.)
			var center := at + xz*Vector3(size.x*.5-r,0.,size.z*.5-r) + Vector3.UP*y
			for i in 4:
				var a := (corner+float(i)/3.)*PI*.5
				row.append(center+Vector3(cos(a),0.,sin(a))*ring_radius)
		for i in row.size():
			var prev := (i+row.size()-1)%row.size()
			if j>0:
				face(last[prev],row[prev],row[i],last[i],col)
			if j==0:
				tri(at+Vector3.UP*y,row[prev],row[i],col)
			elif j==3:
				tri(at+Vector3.UP*y,row[i],row[prev],col)
		last = row

func ring(at: Vector3, x: Vector3,y: Vector3, r: float, col: Color, stripe := Color.TRANSPARENT, sides := 16) -> void:
	var prev := at+x
	for i in range(1,sides+1):
		var a := TAU*i/sides
		var next := at+x*cos(a)+y*sin(a)
		rod(prev,next,r,stripe if stripe.a>0.0 and i%4==0 else col,6)
		prev = next

func oval(at: Vector3, radii: Vector3, col: Color, sides := 9, bands := 5, rotation := Basis.IDENTITY, smooth := false) -> void:
	var start := verts.size()
	var lower := PackedVector3Array()
	for j in range(bands+1):
		var lat := PI*j/bands-PI*.5
		var row := PackedVector3Array()
		for i in range(sides+1):
			var a := TAU*i/sides
			var unit := Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat))
			row.append(at+rotation*(unit*radii))
			if j>0 and i>0:
				face(lower[i-1],row[i-1],row[i],lower[i],col)
		lower = row
	if smooth:
		# The gradient of a scaled ellipsoid is not its radial direction.
		var inv := rotation.transposed()
		var square := radii*radii
		for index in range(start,verts.size()):
			norms[index] = rotation*((inv*(verts[index]-at))/square).normalized()
