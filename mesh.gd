extends RefCounted
# Batched hard hardware faces and smooth tangents on turned shells.
var verts = PackedVector3Array()
var normals = PackedVector3Array()
var colors = PackedColorArray()
var origin = Vector3.ZERO
var axes = Basis.IDENTITY

func tri(a,b,c,color):
	a = origin+axes*a
	b = origin+axes*b
	c = origin+axes*c
	var n = (c-a).cross(b-a).normalized()
	for v in [a,b,c]:
		verts.push_back(v)
		normals.push_back(n)
		colors.push_back(color)

func quad(a,b,c,d,color):
	tri(a,b,c,color)
	tri(a,c,d,color)

func box(p,size,color):
	var x = Vector3.RIGHT*size.x*0.5
	var y = Vector3.UP*size.y*0.5
	var z = Vector3.BACK*size.z*0.5
	for k in [-1,1]:
		var q = p+x*k
		quad(q-y-z,q+y-z,q+y+z,q-y+z,color)
		q = p+y*k
		quad(q-x-z,q+x-z,q+x+z,q-x+z,color)
		q = p+z*k
		quad(q-x-y,q+x-y,q+x+y,q-x+y,color)

func rod(a,b,r,color):
	var d = (b-a).normalized()
	var u = d.cross(Vector3.UP if absf(d.y)<0.95 else Vector3.RIGHT).normalized()*r
	var v = d.cross(u)
	for k in [-1,1]:
		quad(a+u*k-v,a+u*k+v,b+u*k+v,b+u*k-v,color)
		quad(a+v*k-u,a+v*k+u,b+v*k+u,b+v*k-u,color)

# Cross sections described by [Z, horizontal radius, vertical radius, height].
func loft(rows,palette,n=12):
	for j in rows.size()-1:
		var a = rows[j]
		var b = rows[j+1]
		for i in n:
			var f = (i+0.5)*TAU/n
			var g = f+TAU/n
			var col = palette[j]
			if col is Array:
				col = col[i%col.size()]
			var af = _ring(a,f)
			var ag = _ring(a,g)
			var bg = _ring(b,g)
			var bf = _ring(b,f)
			quad(af,ag,bg,bf,col)
			# Compute the longitudinal derivative separately at each ring
			# angle. Preserve hard seams at intentional lathe steps.
			var mid = a if a[1]>.0001 else b
			var nf = (bf-af).cross(Vector3(-sin(f)*mid[1],cos(f)*mid[2],0)).normalized()
			var ng = (bg-ag).cross(Vector3(-sin(g)*mid[1],cos(g)*mid[2],0)).normalized()
			var at = normals.size()-6
			for normal in [nf,ng,ng,nf,ng,nf]:
				normals[at] = axes*normal
				at += 1

func _ring(a,f):
	return Vector3(cos(f)*a[1],sin(f)*a[2]+a[3],a[0])

func build(parent,unlit=false,metal=0.0):
	var mesh = ArrayMesh.new()
	var arr = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.57
	mat.metallic = metal
	if unlit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ob = MeshInstance3D.new()
	ob.mesh = mesh
	ob.material_override = mat
	ob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ob)
	return ob
