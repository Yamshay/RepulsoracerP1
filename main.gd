extends Node3D
const T = preload("res://setup.gd")
var road = preload("res://circuit.gd").new()
var p = preload("res://flight.gd").new(road)
var world = preload("res://world.gd").new()
var pod = preload("res://pod.gd").new()
var hud = preload("res://hud.gd").new()
var audio = preload("res://sound.gd").new()
var cam = Camera3D.new()
var paused = false
var show_fps = false
var pad = -1
var elapsed = 0.0
var kick = false
var cam_heading = 0.0
var snap = true
var previous = Vector3.ZERO
var interpolate = false
var low = false

func _ready():
	get_tree().auto_accept_quit = false
	add_child(world)
	world.create(road)
	add_child(pod)
	cam.near = 0.15
	cam.far = 1900
	add_child(cam)
	add_child(audio)
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.init(self)
	Input.joy_connection_changed.connect(_devices)
	_devices(0,true)
	_view(0.0)
	print("Repulsoracer P1 ready | ",DisplayServer.get_name()," | controllers ",Input.get_connected_joypads())

func _devices(_device,_connected):
	var ids = Input.get_connected_joypads()
	pad = ids[0] if not ids.is_empty() else -1
	if pad>=0:
		print("Active pad: ",Input.get_joy_name(pad))

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and p.speed>1:
		paused = true

func _input(e):
	if not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey:
		match e.keycode:
			KEY_1,KEY_2,KEY_3: p.mode = e.keycode-KEY_1
			KEY_R: _reset()
			KEY_E:
				if not paused: p.select_vane(1)
			KEY_TAB: _swap()
			KEY_Q:
				if not paused: p.select_vane(-1)
			KEY_END:
				if paused: _quit()
			KEY_ESCAPE,KEY_P,KEY_F1: paused = not paused
			KEY_F3: show_fps = not show_fps
			KEY_F11:
				var full = DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_F4:
				low = not low
				world.quality(low)
				get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
				get_viewport().scaling_3d_scale = 0.75 if low else 1.0
			KEY_M: audio.mute = not audio.mute
	elif e is InputEventJoypadButton:
		pad = e.device
		match e.button_index:
			JOY_BUTTON_Y: _reset()
			JOY_BUTTON_LEFT_SHOULDER:
				if not paused: p.select_vane(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				if not paused: p.select_vane(1)
			JOY_BUTTON_DPAD_LEFT: p.mode = maxi(0,p.mode-1)
			JOY_BUTTON_DPAD_RIGHT: p.mode = mini(2,p.mode+1)
			JOY_BUTTON_DPAD_UP: _swap()
			JOY_BUTTON_START: paused = not paused

func _swap():
	if not paused: return
	var next = preload("res://pod.gd").new()
	next.heavy = not pod.heavy
	next.transform = pod.transform
	remove_child(pod)
	pod.queue_free()
	pod = next
	add_child(pod)
	pod.animate(p,0.)

var quitting = false
func _quit():
	if quitting:
		return
	quitting = true
	paused = true
	set_process(false)
	set_physics_process(false)
	audio.queue_free()
	await get_tree().create_timer(0.18).timeout
	get_tree().quit()

func _reset():
	p.reset()
	interpolate = false
	snap = true

func _down(a,b):
	return Input.is_key_pressed(a) or Input.is_key_pressed(b)

func _trigger(axis):
	if pad<0:
		return 0.0
	return clampf(inverse_lerp(T.TRIGGER_DEADZONE,1,Input.get_joy_axis(pad,axis)),0,1)

func _physics_process(dt):
	if paused:
		return
	var steer = 0.0
	var gas = _trigger(JOY_AXIS_TRIGGER_RIGHT)
	var brake = _trigger(JOY_AXIS_TRIGGER_LEFT)
	var air = Input.is_key_pressed(KEY_SPACE)
	var turbo = Input.is_key_pressed(KEY_SHIFT)
	var vent = Input.is_key_pressed(KEY_CTRL)
	if pad>=0:
		var axis = Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		var u = clampf(inverse_lerp(T.STICK_DEADZONE,1,absf(axis)),0,1)
		steer = signf(axis)*lerpf(u,u*u,0.38)
		air = air or Input.is_joy_button_pressed(pad,JOY_BUTTON_B)
		turbo = turbo or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
		vent = vent or Input.is_joy_button_pressed(pad,JOY_BUTTON_X)
	if _down(KEY_W,KEY_UP): gas = 1
	if _down(KEY_S,KEY_DOWN): brake = 1
	if _down(KEY_A,KEY_LEFT): steer = -1
	if _down(KEY_D,KEY_RIGHT): steer = 1
	previous = Vector3(p.s,p.x,p.drift)
	interpolate = true
	if p.in_pit: previous.x = p.pit_distance
	var was_pit = p.in_pit
	p.step(dt,gas,brake,steer,1.0 if air else 0.0,turbo,vent)
	if was_pit!=p.in_pit:
		interpolate = false
	if p.since_hit==0:
		kick = true
		if pad>=0:
			Input.start_joy_vibration(pad,0.38,0.48*p.shock,0.16)

func _process(dt):
	if not paused:
		_view(dt)
	audio.mix(p,paused,kick,dt,world.gates)
	kick = false
	hud.queue_redraw()

func _view(dt):
	elapsed += dt
	world.advance(dt)
	# Interpolate the guide point across 120 Hz ticks, including the timing seam.
	var station = p.pit_distance if p.in_pit else p.s
	var offset_x = p.x
	var drift = p.drift
	if interpolate:
		var f = Engine.get_physics_interpolation_fraction()
		var step_s = (p.pit_distance if p.in_pit else p.s)-previous.x
		if step_s > road.length*.5: step_s -= road.length
		if step_s < -road.length*0.5:
			step_s += road.length
		station = previous.x+step_s*f
		offset_x = lerpf(previous.y,p.x,f)
		drift = lerp_angle(previous.z,p.drift,f)
	pod.position = road.pos(station,offset_x)
	var dir = road.tangent(station)
	if p.in_pit:
		pod.position = road.pit_pos(station,offset_x)
		var v = road.pit_dir(station)
		dir = Vector2(v.x,v.z)
	var heading = atan2(dir.x,-dir.y)+drift
	pod.rotation.y = -heading
	pod.animate(p,dt)
	var goal = heading+clampf(angle_difference(p.drift,p.nose)*0.32,-0.11,0.11)
	cam_heading = goal if snap else lerp_angle(cam_heading,goal,1.0-exp(-dt/T.CAMERA_LAG))
	snap = false
	var ratio = minf(1.15,p.speed/T.MAX_SPEED)
	var back = T.CAMERA_BACK+ratio*0.95
	var offset = Vector3(0,T.CAMERA_HEIGHT+ratio*0.54,back).rotated(Vector3.UP,-cam_heading)
	cam.position = pod.position+offset
	cam.position.y += p.shock*T.IMPACT_KICK*sin(elapsed*83)
	cam.rotation = Vector3(-0.182-ratio*0.018,-cam_heading,-p.bank*T.CAMERA_ROLL/T.MAX_BANK)
	cam.fov = lerpf(T.FOV_REST,T.FOV_FAST,ratio)
