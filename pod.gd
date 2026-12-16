extends Node3D
const M = preload("res://mesh.gd")
const T = preload("res://setup.gd")
const ink = Color("101929")
const steel = Color("546478")
const light = Color("e8f0f4")
var heavy = false
var paint = Color("e6f2fb")
var trim = Color("09bce5")
var binder = MeshInstance3D.new()
var energy = ShaderMaterial.new()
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
var surge = 0.0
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
	if heavy:
		paint = Color("097158")
		trim = Color("ddad61")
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
	binder.mesh = QuadMesh.new()
	energy.shader = preload("res://binder.gdshader")
	energy.set_shader_parameter("hue",Vector3(.55,.12,1.) if heavy else Vector3(.04,.49,1.))
	binder.material_override = energy
	binder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(binder)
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
	if heavy:
		# Low windscreen and helmet inside an open, wide cockpit.
		glass.loft([[-1.81,0,0,.24],[-1.21,.67,.34,.42],[-.62,.78,.47,.46],[-.54,.76,.43,.46]],[ink,Color("477a93"),steel],40)
		chassis.loft([[-.65,.40,.38,.52],[.33,.57,.47,.49],[.69,.5,.4,.46],[.7,0,0,.46]],[ink,steel,ink],32)
		shell.loft([[-.51,0,0,1.03],[-.39,.31,.30,1.03],[-.11,.355,.36,1.03],[.14,.29,.30,1.03],[.24,0,0,1.03]],[ink,Color("122131"),trim,steel],36)
		for k in [-1,1]:
			shell.tri(Vector3(k*.77,.19,.32),Vector3(k*1.17,1.09,1.28),Vector3(k*.87,.22,1.55),paint)
			chassis.rod(Vector3(k*1.17,1.09,1.28),Vector3(k*.87,.22,1.55),.034,trim)
	else:
		# Single teardrop canopy, dorsal scoop and a swept tail fairing.
		glass.loft([[-2.13,0,0,.19],[-1.2,.48,.4,.36],[-.34,.67,.54,.47],[.32,.62,.5,.49],[1.05,.46,.28,.4],[1.46,0,0,.33]],[ink,Color("20445c"),Color("0a2036"),Color("102d42"),ink],48)
		shell.loft([[-.25,.68,.55,.47],[-.18,.68,.55,.47],[-.15,.65,.54,.47]],[trim,light],44)
		shell.loft([[.16,0,0,.99],[.17,.34,.22,.99],[.25,.37,.23,.98],[.65,.43,.33,.72],[1.55,.39,.2,.32],[1.95,0,0,.22]],[ink,trim,paint,paint,trim],36)
		chassis.rod(Vector3(0,1.21,.23),Vector3(0,.51,1.54),.046,ink)
	for j in 6:
		var z = .72+j*.12
		chassis.box(Vector3(0,.794-j*.038,z),Vector3(.55-.038*j,.036,.063),ink)
	for k in [-1,1]:
		# Sculpted shoulders and exposed spars at the tow points.
		shell.origin = Vector3(k*.81,0,0)
		shell.loft([[-1.93,.02,.03,.11],[-1.2,.22,.18,.12],[-.61,.37,.30,.16],[.54,.48,.32,.13],[.84,.48,.29,.11],[.93,.46,.29,.1],[1.52,.32,.2,.03],[1.71,.26,.12,.05],[1.72,0,0,.05]],[steel,paint,paint,ink,trim,paint,ink,ink],32)
		shell.origin = Vector3.ZERO
		chassis.rod(Vector3(k*.56,.21,-1.12),Vector3(k*.68,.32,1.42),.078,ink)
		chassis.rod(Vector3(k*.96,.16,-1.24),Vector3(k*1.19,.33,.8),.047,steel)
		lamps.rod(Vector3(k*.37,.06,1.68),Vector3(k*1.08,.09,1.75),.034,red)
		lamps.rod(Vector3(k*1.08,.09,1.75),Vector3(k*1.22,.16,1.31),.033,red)
		for j in 4:
			chassis.rod(Vector3(k*(.23+j*.13),-.34,1.19),Vector3(k*(.22+j*.14),-.32,1.92),.045,ink)
		var wing = M.new()
		var span = 2.05 if heavy else 1.48
		wing.quad(Vector3(k*.9,.14,-1.),Vector3(k*span,.19,.29),Vector3(k*(span-.09),.25,.81),Vector3(k*.8,.14,.64),paint)
		wing.rod(Vector3(k*span,.19,.29),Vector3(k*(span-.09),.25,.81),.044,trim)
		_finish(wing,cockpit)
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
	# Both nacelles expose a real fan behind a bevelled intake.
	var front = -3.35 if heavy else -4.64
	var r = 1.29 if heavy else 1.03
	m.loft([[front,.87*r,.87*r,0],[front+.47,.78*r,.78*r,0],[front+.48,0,0,0],[front+.49,.76,.76,0],[1.84,.79,.79,0],[2.38,.87,.87,0],[2.53,.66,.66,0],[2.16,0,0,0]],[ink,ink,steel,ink,steel,ink,ink],56)
	for i in 24:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/24.)
		var b = Vector3.RIGHT.rotated(Vector3.BACK,(i+.85)*TAU/24.)
		m.quad(a*.14+Vector3.BACK*(front+.19),b*.16+Vector3.BACK*(front+.28),b*r*.82+Vector3.BACK*(front+.4),a*r*.82+Vector3.BACK*(front+.15),steel)
	m.loft([[front-.08,0,0,0],[front+.28,.23,.23,0]],[steel],24)
	if heavy:
		skin.loft([[front,.87*r,.87*r,0],[front,1.22,1.22,0],[front+.19,r,r,0],[-2.8,r,r,0],[-2.69,r,r,0],[-1.04,1.22,1.22,0],[-.93,1.24,1.24,0],[-.78,.97,.97,0]],[steel,light,paint,trim,paint,steel,ink],56)
		for j in 13:
			var h = (j-6)*.16
			var l = sqrt(1.16-h*h)
			m.rod(Vector3(h,-l,front+.03),Vector3(h,l,front+.03),.013,steel)
			m.rod(Vector3(-l,h,front+.03),Vector3(l,h,front+.03),.013,steel)
		for j in range(0,16,2):
			var radial = Vector3.RIGHT.rotated(Vector3.BACK,TAU*(j+.6)/16.)
			m.rod(radial*1.08+Vector3.FORWARD*.93,radial*1.08+Vector3.BACK*1.71,.068,light if j%4 else trim)
			m.rod(radial*1.08+Vector3.BACK*1.71,radial*.88+Vector3.BACK*2.04,.075,steel)
		skin.quad(Vector3(k*.9,0,-2.68),Vector3(k*1.76,.04,-1.7),Vector3(k*1.81,.07,-.51),Vector3(k*.9,0,-.84),paint)
		m.rod(Vector3(k*1.76,.04,-1.7),Vector3(k*1.81,.07,-.51),.039,trim)
		skin.loft([[-.9,1.1,1.1,0],[-.74,1.11,1.11,0],[.43,1.,1.,0],[.59,.84,.84,0]],[steel,Color("243c43"),trim],48)
	else:
		var stripe = []
		for j in 64:
			stripe.append(paint if j>=6 and j<26 else (trim if j in [5,26] else ink))
		skin.loft([[front,.87,.87,0],[front,.96,.96,0],[-4.39,1.04,1.04,0],[-3.7,1.09,1.09,0],[-3.65,1.09,1.09,0],[-1.41,1.075,1.075,0],[.62,.98,.98,0],[.78,.97,.97,0],[.86,.84,.84,0]],[steel,paint,paint,trim,stripe,stripe,steel,ink],64)
		for side in [-1,1]:
			m.rod(Vector3(side*.82,.72,-3.04),Vector3(side*.76,.61,.74),.036,trim)
			lit.rod(Vector3(side*1.075,.03,-2.78),Vector3(side*1.01,.04,-.71),.027,ice)
		for i in 7:
			m.box(Vector3(0,1.07-.009*i,-1.45+i*.19),Vector3(.39,.048,.09),ink)
	# Exhaust stages, cable ferrule and external ribs.
	for j in 5:
		var z = .86+j*.205
		m.loft([[z,.85,.85,0],[z+.038,.955,.955,0],[z+.108,.95,.95,0],[z+.14,.82,.82,0]],[ink,steel if j%2 else light,ink],48)
		if j in [0,3]: lit.loft([[z+.14,.86,.86,0],[z+.18,.86,.86,0]],[ice],40)
	for j in 12:
		var radial = Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/12)
		m.rod(radial*.97+Vector3.BACK*.67,radial*.95+Vector3.BACK*1.99,.055,ink)
	skin.loft([[1.72,.9,.9,0],[1.78,1.,1.,0],[1.95,1.,1.,0],[2.04,.93,.93,0]],[trim,paint,steel],48)
	m.rod(Vector3(-k*.58,.2,1.34),Vector3(-k*.85,.36,1.66),.155,steel)
	# Individual iris blades with separate hot and cool rings.
	for j in 24:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/24)
		var b = Vector3.RIGHT.rotated(Vector3.BACK,TAU*(j+.81)/24)
		m.quad(a*.938+Vector3.BACK*1.98,b*.938+Vector3.BACK*1.98,b*.791+Vector3.BACK*2.59,a*.791+Vector3.BACK*2.59,steel if j%3 else ink)
		m.quad(a*.79+Vector3.BACK*2.59,b*.79+Vector3.BACK*2.59,b*.678+Vector3.BACK*2.57,a*.678+Vector3.BACK*2.57,ink)
		lit.rod(a*.745+Vector3.BACK*2.61,b*.745+Vector3.BACK*2.61,.018,ice if j%6 else blue)
	# Livery continues around the aft cowl in the chase view.
	for j in 16:
		var a = Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/16)
		var b = Vector3.RIGHT.rotated(Vector3.BACK,TAU*(j+.93)/16)
		var lip = 1.055 if heavy else .978
		skin.quad(a*lip+Vector3.BACK*1.88,b*lip+Vector3.BACK*1.88,b*.87+Vector3.BACK*2.49,a*.87+Vector3.BACK*2.49,paint if j%4!=0 else trim)
		skin.quad(a*.87+Vector3.BACK*2.49,b*.87+Vector3.BACK*2.49,b*.817+Vector3.BACK*2.575,a*.817+Vector3.BACK*2.575,trim)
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
	var yaw = angle_difference(p.drift,p.nose)
	surge = move_toward(surge,1. if p.boost else 0.,dt*6.)
	var shifting = absf(p.vane-p.vane_target)>.001
	var cant = p.steer*minf(1,p.speed/52.0)
	var flap = maxf(p.brake,p.air)
	cockpit.position = Vector3(-p.swing,1.36+0.075*sin(t*3.5)+flap*0.11,5.60+0.22*p.gas-0.42*flap)
	cockpit.rotation = Vector3(0.04*p.gas-0.1*flap,-0.18*p.swing,-p.body_bank+.027*p.swing)
	var ends = []
	for i in 2:
		var k = i*2-1
		var e = engines[i]
		e.position = Vector3(k*(2.9+0.14*flex*absf(cant)+p.air*0.26)*cos(p.bank),2.18+0.075*sin(t*4+i*2)-k*2.78*sin(p.bank)+1.88*absf(p.bank), k*(yaw*1.15+cant*0.20*flex)+0.065*sin(t*3+i))
		e.rotation = Vector3(-0.09*flap+0.035*p.gas+0.019*sin(t*4+i),-yaw*T.ENGINE_YAW-cant*0.06*flex+k*0.12*p.air,-p.bank*1.06)
		ends.append(e.position+e.basis*Vector3(-k*1.19,0,0))
		var a = e.position+e.basis*Vector3(-k*.76,.22,1.48)
		var b = cockpit.position+cockpit.basis*Vector3(k*1.04,.26,-.55)
		var strut = b+(a-b).normalized()*minf(1.0,a.distance_to(b)*.48)
		_join(isolators[i],strut,b)
		_join(lines[i],a,strut)
		var aperture = lerpf(.61,1.13,p.vane/4.0)
		irises[i].scale = Vector3(aperture,aperture,1.+.55*(4.-p.vane))
		irises[i].rotation.z = p.vane*.69
		vents[i].visible = p.vent
		vents[i].scale = Vector3.ONE*(.86+.13*sin(t*52+i))
		thrusters[i].light_energy = .48+1.2*p.gas*(1-flap)+3.*surge+(1.9 if shifting else 0.)
		jets[i].material_override.set_shader_parameter("flare",surge)
		jets[i].material_override.set_shader_parameter("shift",1. if shifting else 0.)
		jets[i].scale.x = lerpf(.58,1.40,p.vane/4.0)
		jets[i].scale.y = jets[i].scale.x
		jets[i].scale.z = 0.64+2.4*surge+(2.15+0.29*sin(t*55+i))*p.gas*(1-flap)*(0.22 if p.cut>0 else 1.0)
		brakes[i].visible = flap>0.08 or (p.damage>1 and sin(t*14)>0)
		vanes[i].rotation.x = -p.air*1.17-p.brake*0.32
	for i in 3:
		var body = engines[i] if i<2 else cockpit
		shadows[i].position = Vector3(body.position.x+0.25,0.135,body.position.z+0.31)
		shadows[i].rotation.y = body.rotation.y
	var along = (ends[1]-ends[0]).normalized()
	var upright = Vector3.BACK.cross(along).normalized()
	binder.position = (ends[0]+ends[1])*.5
	binder.basis = Basis(along*ends[0].distance_to(ends[1]),upright*1.28,along.cross(upright))
	energy.set_shader_parameter("pulse",surge)
	energy.set_shader_parameter("flex",flex)
	for i in sparks.size():
		var ob = sparks[i]
		ob.visible = p.contact>0
		if ob.visible:
			var f = fmod(t*4+i*0.37,1.0)
			var a = Vector3(p.side*(3.52-f*1.1),1.2+sin(i*16)*f,0.8+f*5)
			_join(ob,a,a+Vector3(0,0.04,0.47))
