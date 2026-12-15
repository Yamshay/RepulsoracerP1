extends SceneTree
# Sample the swept route against scene triangles that straddle the pod.
# Thin gate stripes and road paint lie below this envelope.
const SIDE = 17.6
var cells = {}
var blocked = {}
func cell(p):
	return Vector2i(floori(p.x/40),floori(p.z/40))
func _initialize():
	var road = preload("res://circuit.gd").new()
	var world = preload("res://world.gd").new()
	world.create(road)
	for s in range(0,int(road.length),4):
		var p = road.pos(s)
		var key = cell(p)
		for x in range(-1,2):
			for z in range(-1,2):
				var n = key+Vector2i(x,z)
				if not cells.has(n): cells[n] = []
				cells[n].append([s,p])
	for ob in world.get_children():
		if not ob is MeshInstance3D: continue
		var vs = ob.mesh.get_faces()
		for j in range(0,vs.size(),3):
			var a = vs[j]
			var b = vs[j+1]
			var c = vs[j+2]
			if maxf(a.y,maxf(b.y,c.y))<.35 or minf(a.y,minf(b.y,c.y))>5.8: continue
			for e in [[a,b],[b,c],[c,a]]:
				var u = e[0]
				var v = e[1]
				if u.y>v.y:
					u = e[1]
					v = e[0]
				if v.y<.35 or u.y>5.8: continue
				var t = maxf(v.y-u.y,.00001)
				var start = u.lerp(v,clampf((.35-u.y)/t,0,1))
				var end = u.lerp(v,clampf((5.8-u.y)/t,0,1))
				var count = maxi(1,ceili(start.distance_to(end)*.25))
				for k in count+1:
					var p = start.lerp(end,float(k)/count)
					p.y = 0
					for item in cells.get(cell(p),[]):
						if p.distance_squared_to(item[1])<SIDE*SIDE:
							blocked[item[0]] = ob.get_index()
	print("Obstructed sample points ",blocked.size()," ",str(blocked).left(250))
	world.free()
	quit(0 if blocked.is_empty() else 1)
