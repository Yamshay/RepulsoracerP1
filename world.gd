extends Node3D
const M = preload("res://mesh.gd")
const T = preload("res://setup.gd")
const ink = Color("192235")
const slate = Color("43556f")
const shell = Color("b8cada")
const amber = Color("ff842b")
const cyan = Color("39ddff")
var track
var rng = RandomNumberGenerator.new()
var env
var sun
var road_mat = ShaderMaterial.new()
var neon_mat = ShaderMaterial.new()
var typeface = SystemFont.new()
var traffic = []
var gates = []

func quality(eco):
	env.ssao_enabled = not eco
	env.glow_enabled = not eco
	sun.directional_shadow_max_distance = 105 if eco else 235
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if eco else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS

func create(road):
	track = road
	rng.seed = 1257
	typeface.font_names = ["Bahnschrift","Arial"]
	typeface.font_weight = 800
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sk = ShaderMaterial.new()
	sk.shader = preload("res://sky.gdshader")
	env.sky.sky_material = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.12
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color("818bbd")
	env.fog_light_energy = 0.51
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.012
	env.fog_density = 0.00132
	env.glow_intensity = 0.50
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.2
	env.ssao_radius = 1.55
	env.ssao_intensity = 1.65
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22,108,0)
	sun.light_color = Color("ffcfac")
	sun.light_energy = 1.95
	sun.shadow_enabled = true
	sun.shadow_bias = 0.036
	sun.shadow_normal_bias = 1.1
	add_child(sun)
	quality(false)
	neon_mat.shader = preload("res://neon.gdshader")
	road_mat.shader = preload("res://road.gdshader")
	var g = Image.create(256,256,false,Image.FORMAT_L8)
	for i in 256:
		for j in 256:
			g.set_pixel(i,j,Color(rng.randf(),0,0))
	g.generate_mipmaps()
	road_mat.set_shader_parameter("grain",ImageTexture.create_from_image(g))
	for i in range(0,int(road.length),240):
		_deck(i,minf(road.length,i+240))
	_ground()
	_pits()
	_towers()
	_facilities()
	_airways()
	_landmarks()

func _ground():
	var floor_mesh = M.new()
	floor_mesh.box(Vector3(375,-6.08,580),Vector3(4400,12,4400),Color("2d394c"))
	floor_mesh.build(self,false,.08).material_override.roughness = .94

func _frame(m,s):
	m.origin = track.pos(s)
	m.axes = Basis(track.right(s),Vector3.UP,-track.forward(s))

func _light(m):
	m.build(self).material_override = neon_mat

func _solid(m):
	m.build(self,false,.46).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func _strip(m,a,b,l,r,h,y,col):
	m.quad(track.pos(a,l,h),track.pos(a,r,y),track.pos(b,r,y),track.pos(b,l,h),col)

func _deck(begin,end):
	var road = SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	road.set_material(road_mat)
	var m = M.new()
	var lit = M.new()
	for a in range(begin,ceili(end),4):
		var b = minf(end,a+4)
		for pt in [Vector2(-T.HALF_WIDTH,a),Vector2(T.HALF_WIDTH,a),Vector2(T.HALF_WIDTH,b),Vector2(-T.HALF_WIDTH,a),Vector2(T.HALF_WIDTH,b),Vector2(-T.HALF_WIDTH,b)]:
			road.set_uv(pt)
			road.set_normal(Vector3.UP)
			road.add_vertex(track.pos(pt.y,pt.x))
		for k in [-1,1]:
			var edge = T.HALF_WIDTH
			var outer = edge+T.RUNOFF_WIDTH
			_strip(m,a,b,(edge-T.CURB_WIDTH)*k,edge*k,.024,.024,Color("395671") if a%16<8 else Color("71839a"))
			_strip(lit,a,b,(edge-.24)*k,edge*k,.04,.04,track.COLORS[track.sector(a)])
			_strip(m,a,b,edge*k,outer*k,.001,.001,Color("2d3b54") if a%16 else Color("303f58"))
			if a%12==0:
				_strip(m,a,b,(edge+1)*k,(edge+1.6)*k,.03,.03,amber)
			_strip(lit,a,b,(outer-.38)*k,outer*k,.012,.012,amber if a%16 else ink)
			if track.barrier(a,k):
				_strip(m,a,b,outer*k,(outer+.42)*k,0,1.13,ink)
				_strip(m,a,b,(outer+.42)*k,(outer+.3)*k,1.13,1.58,slate)
				_strip(m,a,b,(outer+.3)*k,(outer+1.6)*k,1.58,1.48,shell)
				_strip(m,a,b,(outer+1.6)*k,(outer+1.8)*k,1.48,-.2,ink)
				_strip(lit,a,b,(outer+.1)*k,(outer+.14)*k,.34,.52,cyan)
				_strip(lit,a,b,(outer+.25)*k,(outer+.29)*k,1.51,1.62,track.COLORS[track.sector(a)])
	var deck = MeshInstance3D.new()
	deck.mesh = road.commit()
	add_child(deck)
	m.build(self,false,.21).material_override.roughness = .86
	_light(lit)

func _label(s,x,h,txt,size,color):
	var lab = Label3D.new()
	lab.font = typeface
	lab.font_size = 96
	lab.pixel_size = size/96.0
	lab.outline_size = 0
	lab.modulate = color
	lab.text = txt
	lab.position = track.pos(s,x,h)
	lab.basis = Basis(track.right(s),Vector3.UP,-track.forward(s))
	lab.visibility_range_end = 380
	add_child(lab)

func _facilities():
	var m = M.new()
	var lit = M.new()
	for c in track.corners:
		var prior = track.corners[c.id-2]
		for dist in [250,150,100,50]:
			var s = c.start-dist
			if c.id!=1 and s<prior.end+8: continue
			_frame(m,s)
			_frame(lit,s)
			var x = (-1 if c.id==2 else -c.dir)*37.6
			m.rod(Vector3(x,1.95,0),Vector3(x*.92,.3,0),.132,slate)
			m.box(Vector3(x,3.42,0),Vector3(4.7,3,.32),ink)
			lit.box(Vector3(x,4.96,0),Vector3(4.7,.18,.36),amber)
			_label(s-.22,x,3.4,str(dist),1.95,Color.WHITE)
		for s in range(int(c.start),int(c.end),20):
			_frame(m,s)
			_frame(lit,s)
			var x = -c.dir*37.15
			m.box(Vector3(x,3.24,0),Vector3(3.92,3.58,.25),ink)
			for k in [-1,1]:
				for j in [-1,1]:
					lit.rod(Vector3(x+k*.85-c.dir*.68,3.2+j*1.26,.25),Vector3(x+k*.85+c.dir*.58,3.2,.25),.21,amber)
	# Split gates with luminous inner frames. Other arches mark the fast runs.
	gates = track.splits.duplicate()
	gates.append_array([325.0,2700.0,3750.0,4990.0,5850.0,6240.0])
	for s in gates:
		_frame(m,s)
		_frame(lit,s)
		var sector = track.sector(s)
		var col = track.COLORS[sector]
		for side in [-1,1]:
			for i in 14:
				var f = i*PI/28
				var u = (i+1)*PI/28
				var a = Vector3(40.0*side*cos(f),15*sin(f),0)
				var b = Vector3(40.0*side*cos(u),15*sin(u),0)
				m.rod(a,b,1.02,slate)
				m.rod(a+Vector3.BACK*3,b+Vector3.BACK*3,.39,shell)
				if i%2==0: m.rod(a,b+Vector3.BACK*3,.24,ink)
				lit.rod(a*.944+Vector3.BACK*1.08,b*.944+Vector3.BACK*1.08,.13,col)
			for j in 4:
				var x = side*(9.6+1.22*j)
				lit.rod(Vector3(x,10.5,3.91),Vector3(x+side*1.07,12.67,3.91),.31,col)
		m.box(Vector3(0,11.68,2.65),Vector3(29,3.17,2.3),ink)
		lit.box(Vector3(0,10.03,3.4),Vector3(28,.12,1),col)
		_label(s-3.94,0,11.72,"REPULSORACER   P1" if s==0 else "0%d    /    %s"%[sector+1,track.NAMES[sector]],1.78,Color.WHITE)
	# Twenty staggered, full-footprint boxes. Centre each around the
	# entire assembly, whose rear extends farther than the noses.
	for i in 20:
		var slot = track.grid_slot(i)
		_frame(lit,slot.x-1.7)
		for k in [-1,1]:
			var w = T.GRID_WIDTH*.5
			var z = T.GRID_LENGTH*.5
			lit.box(Vector3(slot.y+k*w,.037,0),Vector3(.15,.02,2*z),shell)
			for j in [-1,1]:
				lit.box(Vector3(slot.y+k*(w-1.2),.037,z*j),Vector3(2.4,.02,.24),cyan)
	_grandstand(m,lit)
	_frame(lit,0)
	for i in range(-18,18):
		lit.box(Vector3(i+.5,.022,i%2),Vector3(.98,.014,.9),Color("8ba8ae"))
	_solid(m)
	_light(lit)

func _grandstand(m,lit):
	for i in range(-12,13):
		for mesh in [m,lit]: _frame(mesh,i*24)
		# Raked tiers, three seating colours and a swept canopy.
		m.box(Vector3(-52,1,0),Vector3(26,2.4,24),ink)
		for j in 13:
			var x = -40-j*1.65
			var y = 2.1+j*.93
			m.box(Vector3(x,y*.5,0),Vector3(1.66,y,24),slate)
			for block in 3:
				m.box(Vector3(x,y+.29,block*7.4-7.4),Vector3(.96,.58,6.5),[Color("296fa5"),Color("bacadc"),Color("e46937")][(i+block+j/4+15)%3])
		m.rod(Vector3(-64,0,0),Vector3(-59,20,0),.75,slate)
		m.rod(Vector3(-62,12,0),Vector3(-35,22,0),.46,shell)
		m.quad(Vector3(-65,18,-12),Vector3(-35,22,-12),Vector3(-35,22,12),Vector3(-65,18,12),slate)
		lit.box(Vector3(-35,22,0),Vector3(.24,.28,24),cyan)
		lit.box(Vector3(-38.8,1.9,0),Vector3(.15,.28,22),cyan if i%3 else amber)

func _pits():
	var m = M.new()
	var lit = M.new()
	var w = T.PIT_WIDTH*.5
	var length = track.pit_length
	for a in range(0,ceili(length),3):
		var b = minf(a+3,length)
		var apron = a>120 and a<length-95
		m.quad(track.pit_pos(a,-w,.055),track.pit_pos(a,w,.055),track.pit_pos(b,w,.055),track.pit_pos(b,-w,.055),Color("294258") if apron else Color("36485b"))
		for side in [-1,1]:
			var u = w*side
			lit.quad(track.pit_pos(a,u,.075),track.pit_pos(a,u-side*.26,.075),track.pit_pos(b,u-side*.26,.075),track.pit_pos(b,u,.075),amber)
			if a%24==0:
				lit.rod(track.pit_pos(a,side*2,.09),track.pit_pos(b,0,.09),.103,cyan)
			if a>248 and a<length-252 and side<0:
				m.quad(track.pit_pos(a,u,0),track.pit_pos(b,u,0),track.pit_pos(b,u,1.28),track.pit_pos(a,u,1.28),ink)
				lit.rod(track.pit_pos(a,u,1.28),track.pit_pos(b,u,1.28),.09,cyan)
	for d in [0.,track.pit_line,length]:
		lit.rod(track.pit_pos(d,-w,.075),track.pit_pos(d,w,.075),.11,cyan if d==length else amber)
	# Pit gate signs stay outside the driving envelope.
	for s in [track.pit_in,track.pit_out]:
		for mesh in [m,lit]: _frame(mesh,s)
		m.box(Vector3(41,4,0),Vector3(14,5,.5),ink)
		m.box(Vector3(41,.75,0),Vector3(1,2,1),slate)
		lit.box(Vector3(41,6.5,0),Vector3(14,.2,.55),amber)
		_label(s-.35,41,4,"PIT   %d"%T.PIT_KMH if s==track.pit_in else "PIT   END",2.1,Color.WHITE)
	# A continuous service apron, ten twin bays and glazed operations suites.
	for i in range(-5,5):
		var s = i*48+24
		for mesh in [m,lit]: _frame(mesh,s)
		m.box(Vector3(72,0,0),Vector3(14,.1,48),slate)
		m.box(Vector3(91,6,0),Vector3(24,12,48),ink)
		m.box(Vector3(91,16,0),Vector3(32,8,48),Color("224368"))
		for j in [-1,1]:
			var z = j*12
			m.box(Vector3(78.8,5,z),Vector3(.5,9,21),slate)
			for k in 7:
				m.box(Vector3(78.43,1+k*1.14,z),Vector3(.3,.05,21),ink)
			m.box(Vector3(77.6,6,z+11),Vector3(3,12,1.9),shell)
			lit.box(Vector3(78,9.8,z),Vector3(.51,.3,21),cyan if i%2 else amber)
			lit.box(Vector3(72,.09,z+10),Vector3(12,.03,.16),shell)
		for y in [12,19.8]:
			m.box(Vector3(89,y,0),Vector3(35,1,48),shell)
			lit.box(Vector3(71.43,y,0),Vector3(.22,.22,47),cyan)
		for j in range(-22,24,4):
			m.rod(Vector3(74.7,12,j),Vector3(74.7,20,j+1),.16,slate)
		m.rod(Vector3(96,20,0),Vector3(65,24,0),.74,shell)
		m.quad(Vector3(101,20,-24),Vector3(65,24,-24),Vector3(65,24,24),Vector3(101,20,24),slate)
		lit.box(Vector3(65,24,0),Vector3(.3,.34,48),amber)
	_solid(m)
	_light(lit)

func _towers():
	var towers = M.new()
	var lamps = M.new()
	var samples = []
	for i in range(0,int(track.pit_length),18):
		var q = track.pit_pos(i)
		samples.append(Vector2(q.x,q.z))
	for i in range(0,int(track.length),22): samples.append(track.point(i))
	# A jittered street grid keeps adjacent buildings apart.
	for i in range(-23,21):
		for j in range(-16,28):
			var p = Vector2(i,j)*93+Vector2(rng.randf_range(-17,17),rng.randf_range(-17,17))
			var radius = rng.randf_range(18,41)
			var dst = 5000.0
			for q in samples:
				dst = minf(dst,q.distance_to(p))
			if p.distance_to(Vector2(331,811))<104: continue
			if absf(p.x)<350 and absf(p.y)<155: continue
			if dst>1320 or dst<radius+53: continue
			var h = rng.randf_range(-124,150)+minf(160,dst*.29)
			if rng.randf()<.10: h += rng.randf_range(70,280)
			if absf(p.y)<150 and p.x>-460 and p.x<740: h *= .28
			var col = Color("23334f").lerp(Color("8191a9"),rng.randf_range(.05,.72))
			var n = [6,8,12,16][rng.randi()%4]
			var base = Vector3(p.x,0,p.y)
			var top = rng.randf_range(.54,.94)
			var phase = rng.randf()*TAU
			var rows = [[-365,1.0],[h-65,.96],[h-53,top],[h-17,top],[h-12,top+.04],[h-8,top+.04],[h-7,top*.86],[h,top*.84],[h+3,0.0]]
			for k in n:
				var a = Vector3.RIGHT.rotated(Vector3.UP,phase+k*TAU/n)*radius
				var b = Vector3.RIGHT.rotated(Vector3.UP,phase+(k+1)*TAU/n)*radius
				for ix in rows.size()-1:
					var r = rows[ix]
					var t = rows[ix+1]
					var start = base+Vector3.UP*r[0]
					var finish = base+Vector3.UP*t[0]
					towers.quad(start+a*r[1],start+b*r[1],finish+b*t[1],finish+a*t[1],col if ix in [0,2,6] else ink)
				if h>0:
					var mid = base+Vector3.UP*(h-9)
					lamps.quad(mid+a*(top+.046),mid+b*(top+.046),mid+b*(top+.046)+Vector3.UP*.75,mid+a*(top+.046)+Vector3.UP*.75,Color("ff6e49") if i%4==0 else Color("62b2db"))
			if h>70:
				var tip = base+Vector3.UP*(h+rng.randf_range(22,85))
				towers.rod(base+Vector3.UP*h,tip,1.0,slate)
				lamps.box(tip,Vector3(2.1,2,2.1),Color("ff271a"))
			if h>30 and dst<540:
				for z in range(0,n,3):
					var edge = base+Vector3.RIGHT.rotated(Vector3.UP,phase+z*TAU/n)*radius
					lamps.rod(edge+Vector3.UP*(-55),edge+Vector3.UP*(h-68),.58,Color("4395ee") if j%3 else Color("ff6837"))
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://facade.gdshader")
	towers.build(self).material_override = mat
	_light(lamps)

func _airways():
	var m = M.new()
	for i in 42:
		var y = rng.randf_range(54,222)
		var z = rng.randf_range(-520,1770)
		for j in 11:
			var x = rng.randf_range(-1300,1300)
			var a = Vector3(x,y,z)
			m.box(a,Vector3(6,1.02,2.3),ink)
			m.box(a+Vector3.RIGHT*5,Vector3(5,.34,.66),cyan if i%2 else amber)
		if i%7==6:
			traffic.append(m.build(self,true))
			m = M.new()

# Annular observation decks in the infield, and the high transit crossings.
func _landmarks():
	var m = M.new()
	var lit = M.new()
	var center = Vector3(331,0,811)
	m.rod(center-Vector3.UP*220,center+Vector3.UP*125,15,ink)
	for deck in range(6):
		var r = [74,64,55,48,35,22][deck]
		var height = [-22,6,29,43,87,121][deck]
		var base = center+Vector3.UP*height
		for j in 72:
			var a = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/72)
			var b = Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/72)
			var x = base+a*r
			var y = base+b*r
			m.quad(x,y,y+Vector3.UP*6,x+Vector3.UP*6,ink)
			m.quad(x,y,base+b*18-Vector3.UP*11,base+a*18-Vector3.UP*11,slate)
			m.tri(x+Vector3.UP*6,y+Vector3.UP*6,base+Vector3.UP*7,shell)
			m.rod(x,y,.53,shell)
			lit.rod(x+Vector3.UP,y+Vector3.UP,.32,amber if deck%2 else cyan)
			lit.rod(x+Vector3.UP*5.86,y+Vector3.UP*5.86,.16,cyan)
			m.rod(x+Vector3.UP*1.5,x+Vector3.UP*5.8,.29,slate)
			if j%6==0:
				m.rod(x,center+a*21-Vector3.UP*65,1.36,slate)
	for s in [5780,2110,3810,4560]:
		for mesh in [m,lit]: _frame(mesh,s)
		for k in [-1,1]:
			m.rod(Vector3(k*85,-70,0),Vector3(k*52,33,0),2.3,slate)
			m.rod(Vector3(k*52,33,0),Vector3(k*83,130,0),1.6,ink)
			for j in 5:
				m.rod(Vector3(k*(8+8*j),32,0),Vector3(k*(80-j*4),119-j*12,0),.29,shell)
		m.box(Vector3(0,29,0),Vector3(255,4,13),ink)
		for k in [-1,1]:
			m.box(Vector3(0,31,6*k),Vector3(255,1.1,2),shell)
			lit.box(Vector3(0,27,6*k),Vector3(255,.58,.68),amber)
	_solid(m)
	_light(lit)

func advance(dt):
	for i in traffic.size():
		traffic[i].position.x = wrapf(traffic[i].position.x+dt*(24+i*6)*(-1 if i%2 else 1),-650,650)
