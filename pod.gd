extends Node3D
const M = preload("res://mesh.gd")
const T = preload("res://setup.gd")
const ink = Color("101929")
const steel = Color("546478")
const light = Color("e8f0f4")
const paint = Color("ffbb16")
const gold = Color("ffa323")
const ice = Color("63ffff")
const blue = Color("0484fb")
var cockpit = Node3D.new()
var engines = []
var lines = []
var isolators = []
var irises = []
var vents = []
var shadows = []
var arcs = []
var jets = []
var brakes = []
var vanes = []
var sparks = []
var t = 0.0
var thrusters = []

func _glow(parent,p,diameter,color):
	var q = QuadMesh.new()
	q.size = Vector2.ONE*diameter
	var ob = MeshInstance3D.new()
	ob.mesh = q
	ob.position = p
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://glow.gdshader")
	mat.set_shader_parameter("tint",color)
	ob.material_override = mat
	parent.add_child(ob)
	return ob

func _bar(r,col):
	var m = M.new()
	m.box(Vector3.ZERO,Vector3(r,r,1),col)
	return m.build(self,true)

func _join(ob,a,b):
	ob.position = (a+b)*0.5
	ob.basis = Basis.looking_at((a-b).normalized(),Vector3.UP)
	ob.scale.z = a.distance_to(b)

func _ready():
	add_child(cockpit)
	for side in [-1,1]:
		var eng = Node3D.new()
		add_child(eng)
		engines.append(eng)
		_engine(eng,side)
		_tow()
	_shadow(1.8,3.25)
	_shadow(1.8,3.25)
	_shadow(1.7,2.72)
	_shell()
	for j in 2:
		for i in 16:
			arcs.append(_bar(0.121 if j==0 else 0.052,Color("18ceff") if j==0 else Color.WHITE))
	for j in 10:
		sparks.append(_bar(0.045,gold if j%2 else light))

# One braided conduit per side. Only the sleeve stretches. The piston
# and five-turn spring swivel together around the cockpit hardpoint.
func _tow():
	var sleeve = M.new()
	sleeve.loft([[-.5,.109,.109,0],[.5,.109,.109,0]],[steel],20)
	var line = _finish(sleeve,self)
	var fabric = ShaderMaterial.new()
	fabric.shader = preload("res://braid.gdshader")
	line.material_override = fabric
	lines.append(line)
	var m = M.new()
	m.loft([[-.53,0,0,0],[-.52,.21,.21,0],[-.42,.24,.24,0],[-.37,.23,.23,0],[-.35,.14,.14,0],[.28,.14,.14,0],[.29,.24,.24,0],[.36,.24,.24,0],[.39,.27,.27,0],[.5,.27,.27,0],[.56,0,0,0]],[ink,steel,paint,ink,steel,ink,light,ink,steel,ink],24)
	for i in 100:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,i*PI/10)*.188+Vector3.BACK*(-.35+i*.0064)
		var b = Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*PI/10)*.188+Vector3.BACK*(-.35+(i+1)*.0064)
		m.rod(a,b,.023,gold)
	isolators.append(_finish(m,self,.55,.26))

func _shadow(w,h):
	var ob = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(w*2.2,h*2.2)
	ob.mesh = q
	ob.rotation.x = -PI/2
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://shadow.gdshader")
	ob.material_override = mat
	add_child(ob)
	shadows.append(ob)

func _finish(m,parent,metal=.48,rough=.26):
	var body = m.build(parent,false,metal)
	body.material_override.roughness = rough
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	return body

func _lighting(m,parent,strength):
	var ob = m.build(parent,true)
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://neon.gdshader")
	mat.set_shader_parameter("strength",strength)
	ob.material_override = mat

func _shell():
	var shell = M.new()
	var chassis = M.new()
	var glass = M.new()
	var lamps = M.new()
	var red = Color("ff2714")
	# Deep keel, tinted single-seat bubble and split rear diffuser.
	chassis.loft([[-2.47,0,0,0],[-1.26,.8,.36,0],[.34,1.08,.55,-.03],[1.3,.87,.41,-.09],[1.68,.71,.22,-.18],[1.68,0,0,-.18]],[steel,ink,ink,steel,ink],32)
	glass.loft([[-1.92,0,0,.2],[-1.17,.46,.35,.37],[-.42,.65,.54,.49],[.01,.64,.51,.51],[.55,.55,.35,.48],[.78,.41,.19,.46],[.85,0,0,.41]],[Color("134465"),ink,Color("244663"),Color("16354e"),ink,ink],48)
	shell.loft([[.04,.65,.52,.51],[.13,.65,.52,.50],[.16,.63,.51,.49]],[paint,steel],40)
	shell.loft([[.39,.32,.2,.60],[.66,.49,.26,.53],[1.6,.37,.18,.30],[1.83,.31,.13,.17],[1.84,0,0,.17]],[ink,paint,paint,ink],32)
	for j in 6:
		var z = .72+j*.12
		chassis.box(Vector3(0,.794-j*.038,z),Vector3(.55-.038*j,.036,.063),ink)
	for k in [-1,1]:
		# Sculpted shoulders and exposed spars at the tow points.
		shell.origin = Vector3(k*.81,0,0)
		shell.loft([[-1.93,.02,.03,.11],[-1.2,.22,.18,.12],[-.61,.37,.30,.16],[.54,.48,.32,.13],[.84,.48,.29,.11],[.93,.46,.29,.1],[1.52,.32,.2,.03],[1.71,.26,.12,.05],[1.72,0,0,.05]],[steel,paint,paint,ink,light,paint,ink,ink],32)
		shell.origin = Vector3.ZERO
		chassis.rod(Vector3(k*.56,.21,-1.12),Vector3(k*.68,.32,1.42),.078,ink)
		chassis.rod(Vector3(k*.96,.16,-1.24),Vector3(k*1.19,.33,.8),.047,steel)
		lamps.rod(Vector3(k*.37,.06,1.68),Vector3(k*1.08,.09,1.75),.034,red)
		lamps.rod(Vector3(k*1.08,.09,1.75),Vector3(k*1.22,.16,1.31),.033,red)
		for j in 4:
			chassis.rod(Vector3(k*(.23+j*.13),-.34,1.19),Vector3(k*(.22+j*.14),-.32,1.92),.045,ink)
		var flap = M.new()
		flap.quad(Vector3(0,0,-.53),Vector3(k*.72,.03,.25),Vector3(k*.79,.08,.83),Vector3(0,0,.54),paint)
		flap.rod(Vector3(k*.76,.07,.83),Vector3(0,0,.54),.036,steel)
		flap.tri(Vector3(k*.78,.06,.83),Vector3(k*.71,.03,.22),Vector3(k*.75,.37,.91),ink)
		var vane = _finish(flap,cockpit)
		vane.position = Vector3(k*1.0,.17,.62)
		vanes.append(vane)
		brakes.append(_glow(cockpit,Vector3(k*.73,.13,1.88),1.9,Color(1,.095,.017,1)))
	for j in 3:
		lamps.box(Vector3(0,-.17+j*.076,1.71),Vector3(.25,.042,.038),red)
	_finish(chassis,cockpit,.72,.36)
	_finish(shell,cockpit,.23,.22)
	_finish(glass,cockpit,.72,.13)
	_lighting(lamps,cockpit,3.3)

func _engine(eng,k):
	var m = M.new()
	var skin = M.new()
	var lit = M.new()
	var hot = M.new()
	# Offset dorsal intake and polished compression rings.
	m.loft([[-4.08,0,0,.11],[-4.1,.76,.65,.11],[-3.95,.93,.82,.1],[-2.67,1.03,.96,.08],[-1.24,.71,.68,.01],[.86,.70,.66,0],[1.51,.9,.85,0],[2.24,.87,.83,0],[2.49,.76,.71,0],[2.50,.64,.59,0],[2.15,.46,.41,0],[2.11,0,0,0]],[ink,steel,ink,steel,ink,steel,ink,steel,ink,ink,ink],48)
	skin.loft([[-4,.92,.83,.1],[-3.77,1.06,.94,.11],[-3.36,1.12,1.01,.10],[-3.17,1.13,1.02,.1],[-2.98,1.13,1.02,.1],[-1.77,1,.91,.095],[-1.45,.78,.73,.02]],[paint,paint,ink,light,paint,ink],40)
	for i in 8:
		var z = -1.42+i*.24
		m.loft([[z,.74,.70,0],[z+.047,.78,.74,0],[z+.12,.78,.74,0]],[ink,steel],36)
		if i%2==0:
			lit.loft([[z+.12,.739,.68,0],[z+.17,.739,.68,0]],[blue],32)
	skin.loft([[.41,.74,.71,0],[.66,.95,.86,.02],[1.36,1.05,.96,.04],[1.53,1.03,.94,.03],[1.62,1.02,.93,.03],[1.91,.98,.9,.02],[2.02,.9,.84,0]],[steel,paint,light,ink,paint,ink],48)
	# Swept outboard stabilisers, service spines and heat exchangers.
	skin.origin = Vector3(k*.81,.17,0)
	skin.loft([[-3.79,.01,.01,.12],[-2.7,.31,.29,.13],[.81,.44,.24,.12],[1.53,.45,.19,.14],[2.58,.29,.106,.33],[2.68,0,0,.36]],[light,ink,light,paint,steel],24)
	skin.origin = Vector3.ZERO
	for j in 2:
		var u = Vector3(k*(1.10+j*.08),.23,.17)
		var v = Vector3(k*(1.18+j*.08),.45,2.57)
		var w = Vector3(k*(1.45+j*.08),1.04,2.83)
		skin.tri(u,v,w,paint)
		m.rod(v,w,.047,ink)
		lit.rod(v+Vector3.BACK*.05,w+Vector3.BACK*.05,.021,ice)
	for side in [-1,1]:
		m.rod(Vector3(side*.39,.74,-1.98),Vector3(side*.44,.76,.82),.08,steel)
		m.rod(Vector3(side*.31,.78,-1.98),Vector3(side*.36,.8,.82),.04,ink)
	for j in 6:
		m.box(Vector3(0,.977-j*.034,-2.78+.165*j),Vector3(.59,.17,.074),ink)
	skin.loft([[-1.36,.24,.1,.74],[.92,.31,.20,.81],[1.92,.12,.06,.93]],[paint,ink],24)
	# Individual iris blades with separate hot and cool rings.
	for j in 24:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/24)
		var b = Vector3.RIGHT.rotated(Vector3.BACK,TAU*(j+.81)/24)
		m.quad(a*.938+Vector3.BACK*1.98,b*.938+Vector3.BACK*1.98,b*.791+Vector3.BACK*2.59,a*.791+Vector3.BACK*2.59,steel if j%3 else ink)
		m.quad(a*.79+Vector3.BACK*2.59,b*.79+Vector3.BACK*2.59,b*.678+Vector3.BACK*2.57,a*.678+Vector3.BACK*2.57,ink)
		lit.rod(a*.745+Vector3.BACK*2.61,b*.745+Vector3.BACK*2.61,.018,ice if j%6 else blue)
	m.box(Vector3(-k*.91,0,0),Vector3(.6,.46,.74),steel)
	lit.box(Vector3(-k*1.22,0,0),Vector3(.076,.36,.48),ice)
	lit.loft([[2.54,.64,.64,0],[2.54,.52,.52,0],[2.55,.45,.45,0],[2.57,.29,.29,0]],[Color("144fe3"),ice,Color("1e4dd8")],48)
	hot.loft([[2.57,.29,.29,0],[2.57,0,0,0]],[ice],48)
	_finish(m,eng,.61,.32)
	_finish(skin,eng,.19,.24)
	_lighting(lit,eng,1.76)
	_lighting(hot,eng,6.0)
	_glow(eng,Vector3(-k*1.22,0,.28),2.38,Color(.06,.47,1,.97))
	_glow(eng,Vector3(0,0,2.66),3.4,Color(.02,.44,1,.52))
	var iris = M.new()
	for j in 16:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/16)
		var b = Vector3.RIGHT.rotated(Vector3.BACK,(j+.92)*TAU/16)
		iris.quad(a*.68,b*.68,b*.5+Vector3.BACK*.19,a*.5+Vector3.BACK*.19,steel if j%2 else ink)
	var nozzle = _finish(iris,eng)
	nozzle.position.z = 2.61
	irises.append(nozzle)
	var vapor = _glow(eng,Vector3(k*1.11,.66,1.9),2.5,Color(.6,.92,1,.72))
	vents.append(vapor)
	var torch = OmniLight3D.new()
	torch.light_color = Color("29aaff")
	torch.position = Vector3(0,-.42,2.94)
	torch.omni_range = 4.4
	eng.add_child(torch)
	thrusters.append(torch)
	var plume = M.new()
	plume.loft([[0,.43,.43,0],[.46,.32,.32,0],[1,0,0,0]],[ice,blue],32)
	var jet = plume.build(eng,true)
	var plasma = ShaderMaterial.new()
	plasma.shader = preload("res://plume.gdshader")
	jet.material_override = plasma
	jet.position.z = 2.58
	jets.append(jet)

func animate(p,dt):
	t += dt
	var flex = T.PROFILES[p.mode].flex
	var yaw = p.nose-p.drift
	var cant = p.steer*minf(1,p.speed/52.0)
	var flap = maxf(p.brake,p.air)
	cockpit.position = Vector3(-p.swing,1.36+0.075*sin(t*3.5)+flap*0.11,5.60+0.22*p.gas-0.42*flap)
	cockpit.rotation = Vector3(0.04*p.gas-0.1*flap,-0.18*p.swing,-p.body_bank+.027*p.swing)
	var ends = []
	for i in 2:
		var k = i*2-1
		var e = engines[i]
		e.position = Vector3(k*(2.9+0.14*flex*absf(cant)+p.air*0.26)*cos(p.bank),2.04+0.075*sin(t*4+i*2)-k*2.78*sin(p.bank)+1.5*absf(p.bank), k*(yaw*1.15+cant*0.20*flex)+0.065*sin(t*3+i))
		e.rotation = Vector3(-0.09*flap+0.035*p.gas+0.019*sin(t*4+i),-yaw*T.ENGINE_YAW-cant*0.06*flex+k*0.12*p.air,-p.bank*1.06)
		ends.append(e.position+e.basis*Vector3(-k*1.19,0,0))
		var a = e.position+e.basis*Vector3(-k*.76,.22,1.48)
		var b = cockpit.position+cockpit.basis*Vector3(k*1.04,.26,-.55)
		var strut = b+(a-b).normalized()*minf(1.0,a.distance_to(b)*.48)
		_join(isolators[i],strut,b)
		_join(lines[i],a,strut)
		var aperture = lerpf(.70,1.08,p.vane/4.0)
		irises[i].scale = Vector3(aperture,aperture,1.)
		vents[i].visible = p.vent
		vents[i].scale = Vector3.ONE*(.86+.13*sin(t*52+i))
		thrusters[i].light_energy = .68+.97*p.gas*(1-flap)
		jets[i].scale.x = lerpf(.58,1.40,p.vane/4.0)
		jets[i].scale.y = jets[i].scale.x
		jets[i].scale.z = 0.38+(1.5 if p.boost else 0.0)+(2.15+0.29*sin(t*55+i))*p.gas*(1-flap)*(0.22 if p.cut>0 else 1.0)
		brakes[i].visible = flap>0.08 or (p.damage>1 and sin(t*14)>0)
		vanes[i].rotation.x = -p.air*1.17-p.brake*0.32
	for i in 3:
		var body = engines[i] if i<2 else cockpit
		shadows[i].position = Vector3(body.position.x+0.25,0.135,body.position.z+0.31)
		shadows[i].rotation.y = body.rotation.y
	for j in 2:
		var a = ends[0]
		for i in range(1,17):
			var f = i/16.0
			var b = ends[0].lerp(ends[1],f)
			b.y += sin(f*PI)*sin(f*22+t*18+j*3.1)*(0.08+0.09*flex)
			b.z += j*0.09
			_join(arcs[j*16+i-1],a,b)
			a = b
	for i in sparks.size():
		var ob = sparks[i]
		ob.visible = p.contact>0
		if ob.visible:
			var f = fmod(t*4+i*0.37,1.0)
			var a = Vector3(p.side*(3.52-f*1.1),1.2+sin(i*16)*f,0.8+f*5)
			_join(ob,a,a+Vector3(0,0.04,0.47))
