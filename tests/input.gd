extends SceneTree
const T = preload("res://setup.gd")
var errors = 0
var g
func check(ok,label):
	if not ok:
		errors += 1
		print("FAILED ",label)

func motion(axis,value):
	var event = InputEventJoypadMotion.new()
	event.device = 7
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func button(id,pressed):
	var event = InputEventJoypadButton.new()
	event.device = 7
	event.button_index = id
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func key(id,pressed):
	var event = InputEventKey.new()
	event.keycode = id
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tick(count):
	for i in count:
		g._physics_process(1.0/120)

func _initialize():
	call_deferred("run")

func run():
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	key(KEY_W,true)
	key(KEY_D,true)
	tick(36)
	check(g.p.speed>5 and g.p.steer>0.99,"keyboard W+D")
	key(KEY_D,false)
	key(KEY_W,false)
	key(KEY_SPACE,true)
	tick(20)
	check(g.p.air==1.0,"space")
	key(KEY_SPACE,false)
	key(KEY_1,true)
	key(KEY_1,false)
	check(g.p.mode==0,"beam 1")
	g.pad = 7
	motion(JOY_AXIS_TRIGGER_RIGHT,0.5)
	motion(JOY_AXIS_TRIGGER_LEFT,0.25)
	motion(JOY_AXIS_LEFT_X,-0.8)
	tick(40)
	print("Synthetic RT / LT / stick ",g.p.gas," / ",g.p.brake," / ",g.p.steer)
	check(absf(g.p.gas-0.48)<0.02 and absf(g.p.brake-0.113)<0.01 and g.p.steer< -0.65,"axis mapping")
	motion(JOY_AXIS_TRIGGER_RIGHT,1.0)
	motion(JOY_AXIS_TRIGGER_LEFT,0.0)
	motion(JOY_AXIS_LEFT_X,0.075)
	tick(40)
	check(g.p.gas==1 and g.p.brake==0 and g.p.steer==0,"triggers and dead zone")
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	check(g.p.mode==0 and g.p.vane_target==3,"RB")
	button(JOY_BUTTON_LEFT_SHOULDER,true)
	button(JOY_BUTTON_LEFT_SHOULDER,false)
	check(g.p.vane_target==2,"LB")
	button(JOY_BUTTON_DPAD_RIGHT,true)
	button(JOY_BUTTON_DPAD_RIGHT,false)
	check(g.p.mode==1,"beam right")
	button(JOY_BUTTON_DPAD_LEFT,true)
	button(JOY_BUTTON_DPAD_LEFT,false)
	check(g.p.mode==0,"beam left")
	button(JOY_BUTTON_DPAD_UP,true)
	button(JOY_BUTTON_DPAD_UP,false)
	check(not g.pod.heavy and not g.p.in_pit,"no active pit binding")
	g.p.pressure = .6
	button(JOY_BUTTON_A,true)
	tick(4)
	check(g.p.boost and g.p.pressure<.6,"A")
	button(JOY_BUTTON_X,true)
	tick(4)
	check(g.p.vent and not g.p.boost,"X")
	button(JOY_BUTTON_X,false)
	button(JOY_BUTTON_A,false)
	key(KEY_Q,true)
	key(KEY_Q,false)
	check(g.p.vane_target==1,"Q")
	key(KEY_E,true)
	key(KEY_E,false)
	check(g.p.vane_target==2,"E")
	key(KEY_SHIFT,true)
	tick(3)
	check(g.p.boost,"Shift")
	key(KEY_SHIFT,false)
	key(KEY_CTRL,true)
	tick(3)
	check(g.p.vent,"Ctrl")
	key(KEY_CTRL,false)
	motion(JOY_AXIS_TRIGGER_LEFT,1)
	tick(30)
	check(g.p.brake==1,"full LT")
	motion(JOY_AXIS_TRIGGER_LEFT,0)
	button(JOY_BUTTON_B,true)
	tick(20)
	check(g.p.air==1,"B")
	button(JOY_BUTTON_B,false)
	button(JOY_BUTTON_START,true)
	button(JOY_BUTTON_START,false)
	check(g.paused,"Start")
	button(JOY_BUTTON_Y,true)
	button(JOY_BUTTON_Y,false)
	check(g.p.speed==0 and g.p.x==0,"Y")
	# Sample the visible pod envelope at rest and during hard reversals.
	for variant in 2:
		if variant==1:
			button(JOY_BUTTON_DPAD_UP,true)
			button(JOY_BUTTON_DPAD_UP,false)
		check(g.pod.heavy==(variant==1),"pause model")
		geometry()
	key(KEY_TAB,true)
	key(KEY_TAB,false)
	check(not g.pod.heavy,"keyboard model")
	g.paused = false
	test_fork()
	print("Input failures ",errors)
	g.queue_free()
	await create_timer(.25).timeout
	quit(errors)

func geometry():
	var model = g.pod
	g.p.speed = 100
	var mesh_points = []
	for child in model.engines[0].get_children():
		if child is MeshInstance3D and child.mesh is ArrayMesh and child.position==Vector3.ZERO:
			mesh_points.append_array(child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var floor_y = 10.
	for j in range(-8,9):
		var v = j/8.
		g.p.bank = T.EXTENDED_BANK*v
		g.p.air = absf(v)
		g.p.body_bank = g.p.bank*.54
		g.p.swing = v*1.65
		g.p.vane = 2+v*2
		model.animate(g.p,.18)
		for i in 2:
			var cable = model.lines[i]
			var eng = model.engines[i]
			var coil = model.isolators[i]
			var anchor = g.pod.cockpit.transform*Vector3((i*2-1)*1.04,.26,-.55)
			check((coil.transform*(Vector3.BACK*.5)).distance_to(anchor)<.001,"coil anchor")
			check((cable.transform*(Vector3.BACK*.5)).distance_to(coil.transform*(Vector3.FORWARD*.5))<.001,"cable joint")
			check(is_equal_approx(model.jets[i].scale.x,lerpf(.58,1.4,g.p.vane/4.)),"cone")
			for point in mesh_points:
				var pos = eng.transform*Vector3(point.x*(1-i*2),point.y,point.z)
				floor_y = minf(floor_y,pos.y)
				if j==0 and (absf(pos.x)>T.GRID_WIDTH/2 or absf(pos.z-1.7)>T.GRID_LENGTH/2):
					check(false,"engine outside box")
	print("Lowest sampled engine point ",floor_y)
	check(floor_y>.05,"bank clearance")

func test_fork():
	# Send real Godot motion events to the input layer. Set up at the
	# approach, then use the same stick and triggers available to a pilot.
	var p = g.p
	p.s = g.road.pit_in-148
	p.reset()
	p.mode = 1
	p.speed = 62.
	p.x = 13.
	var hits = 0
	var split = false
	var entered = false
	for i in 6400:
		var u = 0.
		var pedal = 0.
		var throttle = 1.
		if not entered:
			var target = lerpf(13.,g.road.PIT_OFFSET,smoothstep(g.road.pit_in-128,g.road.pit_in-32.,p.s+24))
			u = (target-p.x)*.049-p.drift*2.7-(p.nose-p.drift)*2.1
			throttle = .57
			pedal = .61 if p.speed>61 else 0.
		elif p.in_pit:
			var d = p.pit_distance
			var rate = -g.road.pit_dir(d+7).signed_angle_to(g.road.pit_dir(d+11),Vector3.UP)*10.
			u = (rate-p.drift*2.55-p.x*.075-(p.nose-p.drift-rate*.15)*1.6)/T.YAW_LIMIT
		else:
			break
		var raw = (sqrt(.62*.62+1.52*minf(1,absf(u)))-.62)/.76
		motion(JOY_AXIS_LEFT_X,signf(u)*lerpf(T.STICK_DEADZONE,1.,raw))
		motion(JOY_AXIS_TRIGGER_RIGHT,throttle)
		motion(JOY_AXIS_TRIGGER_LEFT,pedal)
		tick(1)
		if p.contact>0: hits += 1
		if p.in_pit: entered = true
		if p.pit_crossed: split = true
		if not entered and p.s>g.road.pit_in: break
	print("Synthetic controller pit transit ",entered," line ",split," contacts ",hits," exit ",p.s)
	check(entered and split and not p.in_pit and hits==0 and absf(p.s-g.road.pit_out)<1,"drive through using axes")
