extends SceneTree
# Sample the swept route against scene triangles that straddle the pod.
# Thin gate stripes and road paint lie below this envelope.
const T = preload("res://setup.gd")
const SIDE = T.HALF_WIDTH+T.RUNOFF_WIDTH-.2
var cells = {}
var blocked = {}
func cell(p):
	return Vector2i(floori(p.x/40),floori(p.z/40))
func _initialize():
	var road = preload("res://circuit.gd").new()
	var world = preload("res://world.gd").new()
	world.create(road)
	for s in range(-ceili(road.pit_length),int(road.length),3):
		var p = road.pit_pos(-s) if s<0 else road.pos(s)
		var radius = T.RAIL if s>=0 else T.PIT_WIDTH*.5
		var fwd = road.route_forward(absf(s),s<0)
		if s>=0 and absf(s-road.pit_in)>1.6 and absf(s-road.pit_out)>1.6:
			# At the divider tip the main and pit envelopes are separate.
			# Expand the sampled envelope through both junctions.
			var extra = road.apron(s)*T.PIT_WIDTH*.5
			p += road.right(s)*extra
			radius += extra
			
		var key = cell(p)
		for x in range(-2,3):
			for z in range(-2,3):
				var n = key+Vector2i(x,z)
				if not cells.has(n): cells[n] = []
				cells[n].append([s,p,radius-1.2,fwd])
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
						var rel = p-item[1]
						if absf(rel.dot(item[3]))<1.55 and absf(rel.dot(item[3].cross(Vector3.UP)))<item[2]:
							blocked[item[0]] = [ob.get_index(),p]
	print("Obstructed sample points ",blocked.size()," ",str(blocked).left(1000))
	world.free()
	quit(0 if blocked.is_empty() else 1)
