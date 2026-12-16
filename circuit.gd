extends RefCounted
# Analytic tangent arcs. Distance along the ribbon is shared by the renderer,
# motion solver, turn indicators and timing. Vector2.y maps to world Z.
const T = preload("res://setup.gd")
var pit = Curve3D.new()
var pit_in
var pit_out
var pit_line
var pit_length
var segments = []
var corners = []
var length = 0.0
const GRID = [[1300,195,92],
	[1030,448,88],
	[1320,448,126],
	[1210,780,107],
	[1058,600,157],
	[906,634,147],
	[890,779,135],
	[1090,853,81],
	[940,920,152],
	[738,920,121],
	[670,979,100],
	[422,979,180],
	[280,803,184],
	[486,665,201],
	[507,496,196],
	[769,449,130],
	[664,299,130],
	[190,299,78],
	[190,195,78]]
var cursor = Vector2.ZERO
var direction = Vector2.RIGHT
var splits = [0.0]
const NAMES = ["SPINE","ORBIT","ESSES","HAIRPIN"]
const COLORS = [Color("54e8ff"),Color("ffae52"),Color("bffa82"),Color("ceabff")]

func _init():
	# Survey coordinates follow the approved clockwise map, at 1.5 m/unit.
	# The third column sets the tangent arc radius in metres.
	var v = []
	for a in GRID:
		v.append((Vector2(a[0],a[1])-Vector2(800,195))*1.5)
	for i in v.size():
		var incoming = (v[i]-v[i-1]).normalized()
		var outgoing = (v[(i+1)%v.size()]-v[i]).normalized()
		var angle = incoming.angle_to(outgoing)
		var radius = float(GRID[i][2])
		var entry = v[i]-incoming*radius*tan(absf(angle)*0.5)
		direction = incoming
		var span = (entry-cursor).dot(direction)
		assert(span > -0.002)
		if span>0.001:
			_add(span,0.0)
		if i not in [5,6,8,16,18]:
			corners.append({"start":length,"dir":signf(angle),"radius":radius,"id":corners.size()+1})
		_add(absf(angle)*radius,signf(angle)/radius)
		corners.back().end = length
		corners.back().radius = minf(radius,corners.back().radius)
		if i in [2,10,16]:
			splits.append(length)
	_add(cursor.length(),0.0)
	_build_pit()

func sector(s):
	if s<0: return 0
	for i in range(3,0,-1):
		if s>=splits[i]: return i
	return 0

func _add(distance,k):
	assert(distance>0.0)
	segments.append({"s":length,"p":cursor,"d":direction,"k":k})
	length += distance
	cursor = _at(segments.back(),distance)
	direction = direction.rotated(k*distance)

func _at(seg,t):
	if seg.k == 0.0:
		return seg.p+seg.d*t
	var radial = seg.d.rotated(-PI/2)/seg.k
	return seg.p + radial.rotated(t*seg.k)-radial

func segment(s):
	s = fposmod(s,length)
	for i in range(segments.size()-1,-1,-1):
		if segments[i].s <= s:
			return segments[i]
	return segments[0]

func tangent(s):
	var seg = segment(s)
	return seg.d.rotated((fposmod(s,length)-seg.s)*seg.k)

func point(s,offset=0.0):
	var seg = segment(s)
	var t = fposmod(s,length)-seg.s
	return _at(seg,t)+seg.d.rotated(t*seg.k+PI/2)*offset

func pos(s,x=0.0,h=0.0):
	var p = point(s,x)
	return Vector3(p.x,h,p.y)

func right(s):
	var d = tangent(s)
	return Vector3(-d.y,0,d.x)

func forward(s):
	var d = tangent(s)
	return Vector3(d.x,0,d.y)

func upcoming(s):
	s = fposmod(s,length)
	for c in corners:
		if s < c.end:
			return c
	return corners[0]

func distance_to_turn(s,c):
	var t = fposmod(s,length)
	if t >= c.start and t < c.end:
		return 0.0
	return fposmod(c.start-t,length)

# Both ends run parallel to the road, with the fork and merge on the right.
const PIT_OFFSET = T.RAIL+T.PIT_WIDTH*.5
func _build_pit():
	pit_in = corners.back().start-362.0
	pit_out = corners[0].end+55.0
	pit.bake_interval = .6
	var start = pos(pit_in,PIT_OFFSET)
	var finish = pos(pit_out,PIT_OFFSET)
	var dir = forward(pit_out)
	var elbow = start.x-96
	var lane = 56.0
	var radius = (start.z-lane)*.5
	var handle = radius*.552285
	pit.add_point(start,Vector3.ZERO,Vector3.LEFT*32)
	pit.add_point(Vector3(elbow,0,lane+2*radius),Vector3.RIGHT*32,Vector3.LEFT*handle)
	pit.add_point(Vector3(elbow-radius,0,lane+radius),Vector3.BACK*handle,Vector3.FORWARD*handle)
	pit.add_point(Vector3(elbow,0,lane),Vector3.LEFT*handle,Vector3.RIGHT*150)
	pit.add_point(Vector3(0,0,lane),Vector3.LEFT*150,Vector3.RIGHT*160)
	# A right-hand arc leaves the garage apron inside the opening bend.
	var join_point = finish-dir*48
	var radius_out = (join_point.z-lane)/(1.0-dir.x)
	var apex = Vector3(join_point.x-radius_out*dir.z,0,lane)
	var h = radius_out*4.0/3.0*tan(acos(dir.x)/4.0)
	pit.add_point(apex,Vector3.LEFT*140,Vector3.RIGHT*h)
	pit.add_point(join_point,-dir*h,dir*16)
	pit.add_point(finish,-dir*16)
	pit_length = pit.get_baked_length()
	pit_line = pit.get_closest_offset(Vector3(0,0,lane))

func pit_dir(d):
	return (pit.sample_baked(d+.5)-pit.sample_baked(maxf(0,d-.5))).normalized()

func pit_pos(d,x=0.0,y=0.0):
	return pit.sample_baked(d)+pit_dir(d).cross(Vector3.UP)*x+Vector3.UP*y

# Distance to the right rail. The same function builds the deck and
# determines contacts. There is no divider across the approach or exit.
func apron(s):
	if s<=pit_in and s>pit_in-T.MERGE:
		return smoothstep(pit_in-T.MERGE,pit_in,s)
	if s>=pit_out and s<pit_out+T.MERGE:
		return 1.0-smoothstep(pit_out,pit_out+T.MERGE,s)
	return 0.0

func route_point(d,lane):
	return pit.sample_baked(clampf(d,0,pit_length)) if lane else pos(d)

func route_forward(d,lane):
	return pit_dir(clampf(d,0,pit_length)) if lane else forward(d)

func grid_slot(i):
	return Vector2(-18.0-floori(i/2.0)*T.GRID_PITCH-(i%2)*9, -8.0 if i%2==0 else 8.0)
