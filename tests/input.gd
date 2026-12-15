extends SceneTree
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
	check(absf(g.p.gas-0.48)<0.02 and absf(g.p.brake-0.22)<0.02 and g.p.steer< -0.65,"axis mapping")
	motion(JOY_AXIS_TRIGGER_RIGHT,1.0)
	motion(JOY_AXIS_TRIGGER_LEFT,0.0)
	motion(JOY_AXIS_LEFT_X,0.075)
	tick(40)
	check(g.p.gas==1 and g.p.brake==0 and g.p.steer==0,"triggers and dead zone")
	button(JOY_BUTTON_RIGHT_SHOULDER,true)
	button(JOY_BUTTON_RIGHT_SHOULDER,false)
	check(g.p.mode==1,"RB")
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
	print("Input failures ",errors)
	g.queue_free()
	await create_timer(0.25).timeout
	quit(errors)
