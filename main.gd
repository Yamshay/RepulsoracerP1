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
var fill = OmniLight3D.new()
var menu = preload("res://menu.gd").new()
var racer = 0
var orbit = Vector2.ZERO
var orbit_rate = 1
var auto_return = true
var idle = 0.
var orbit_axes = Vector2.ZERO
var showcasing = 0.
var block_turbo = false
var fullscreen = false

func _ready():
	get_tree().auto_accept_quit = false
	add_child(world)
	world.create(road)
	add_child(pod)
	cam.near = 0.15
	cam.far = 1900
	add_child(cam)
	fill.omni_range = 20.
	fill.light_color = Color("def6ff")
	fill.light_energy = 2.25
	fill.omni_attenuation = .52
	add_child(fill)
	add_child(audio)
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.init(self)
	layer.add_child(menu)
	menu.init(self)
	hud.hide()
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
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not menu.visible and p.speed>1:
		paused = true

func _input(e):
	if quitting: return
	if menu.visible:
		if e is InputEventJoypadButton: pad = e.device
		if menu.handle(e): return
	if not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey:
		match e.keycode:
			KEY_1,KEY_2,KEY_3: p.mode = e.keycode-KEY_1
			KEY_R: _reset()
			KEY_E:
				if not paused: p.select_vane(1)
			KEY_TAB: _swap()
			KEY_HOME:
				if paused: home()
			KEY_C: _center()
			KEY_Q:
				if not paused: p.select_vane(-1)
			KEY_END:
				if paused: _quit()
			KEY_ESCAPE,KEY_P,KEY_F1: paused = not paused
			KEY_F3: show_fps = not show_fps
			KEY_F11:
				_screen()
			KEY_F4:
				_quality()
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
			JOY_BUTTON_RIGHT_STICK: _center()
			JOY_BUTTON_BACK:
				if paused: home()

func _screen():
	fullscreen = not fullscreen
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _quality():
	low = not low
	world.quality(low)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = .75 if low else 1.

func _swap():
	if paused: choose_racer((racer+1)%T.RACERS.size())

func choose_racer(id):
	racer = id
	audio.racer = id
	var next = preload("res://pod.gd").new()
	next.model = id
	next.heavy = id in [1,3]
	next.transform = pod.transform
	remove_child(pod)
	pod.queue_free()
	pod = next
	add_child(pod)
	pod.animate(p,0.)

func _fresh():
	var mode = p.mode
	p = preload("res://flight.gd").new(road)
	p.mode = mode
	hud.init(self)
	paused = false
	snap = true
	interpolate = false
	kick = false
	_center()

func home():
	_fresh()
	hud.hide()
	menu.show()
	menu.page = 0
	menu.row = 0
	showcasing = 0.

func choose_track(id):
	if id==road.id: return
	road = preload("res://circuit.gd").new(id)
	remove_child(world)
	world.free()
	world = preload("res://world.gd").new()
	add_child(world)
	world.create(road)
	world.quality(low)
	_fresh()

func start_test():
	_fresh()
	menu.hide()
	hud.show()
	audio.restart()
	block_turbo = pad>=0 and Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
	_view(0.)

func _center():
	orbit = Vector2.ZERO
	orbit_axes = Vector2.ZERO
	idle = 0.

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
	_center()
	interpolate = false
	snap = true

func _down(a,b):
	return Input.is_key_pressed(a) or Input.is_key_pressed(b)

func _trigger(axis):
	if pad<0:
		return 0.0
	return clampf(inverse_lerp(T.TRIGGER_DEADZONE,1,Input.get_joy_axis(pad,axis)),0,1)

func _physics_process(dt):
	if paused or menu.visible:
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
		if not Input.is_joy_button_pressed(pad,JOY_BUTTON_A): block_turbo = false
		turbo = turbo or (not block_turbo and Input.is_joy_button_pressed(pad,JOY_BUTTON_A))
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
	audio.mix(p,paused or menu.visible,kick,dt,world.gates)
	kick = false
	if menu.visible: menu.queue_redraw()
	else: hud.queue_redraw()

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
	var frame = Basis.IDENTITY
	if not p.in_pit:
		frame = road.frame(station,offset_x)*Basis(Vector3.UP,atan2(dir.x,-dir.y))
	pod.basis = frame*Basis(Vector3.UP,-heading)
	pod.animate(p,dt)
	if menu.visible:
		showcasing += dt
		# Showcase on a clear grid bay away from the timing gantry.
		pod.position = road.pos(-114.,-8.)
		fill.visible = true
		fill.position = pod.to_global(Vector3(4,9,-3))
		var target = pod.to_global(Vector3(.1,1.95,.9))
		var eye = Vector3(12.,10.,-14.8).rotated(Vector3.UP,heading*-1.+.29*sin(showcasing*.19))
		cam.position = target+eye
		cam.look_at(target,Vector3.UP)
		cam.fov = 35.5
		cam.h_offset = -3.54
		return
	fill.visible = false
	cam.h_offset = 0.
	_orbit(dt)
	var goal = heading+clampf(angle_difference(p.drift,p.nose)*0.32,-0.11,0.11)
	cam_heading = goal if snap else lerp_angle(cam_heading,goal,1.0-exp(-dt/T.CAMERA_LAG))
	snap = false
	var ratio = minf(1.15,p.speed/T.MAX_SPEED)
	var back = T.CAMERA_BACK+ratio*0.95
	# Tilt the boom with the ribbon. A low orbit still clears the rails.
	var yaw = -cam_heading+orbit.x
	# Raise side views near the pit structures and the timing pylons.
	var side = -sin(orbit.x-p.drift)
	var lateral = side*back
	var span = T.PIT_WIDTH*.5 if p.in_pit else road.rail(station)
	var overhang = absf(offset_x+lateral)-span
	var rise = (.68 if p.in_pit else .48)*smoothstep(-3.,6.,overhang)*smoothstep(.04,.71,absf(orbit.x))
	var pitch = lerpf(orbit.y,maxf(orbit.y,rise),smoothstep(-3.,3.,overhang))
	var offset = Vector3(0,T.CAMERA_HEIGHT+ratio*.54-2.,back).rotated(Vector3.RIGHT,-pitch).rotated(Vector3.UP,yaw)
	cam.position = pod.position+frame*(Vector3.UP*2.+offset)
	cam.position.y += p.shock*T.IMPACT_KICK*sin(elapsed*83)
	cam.basis = frame*Basis.from_euler(Vector3(-.182-ratio*.018-pitch,yaw,-p.bank*T.CAMERA_ROLL/T.MAX_BANK))
	cam.fov = lerpf(T.FOV_REST,T.FOV_FAST,ratio)

func _orbit(dt):
	var axis = Vector2.ZERO
	if pad>=0:
		axis = Vector2(-Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),-Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
		var mag = minf(axis.length(),1.)
		axis = axis.normalized()*maxf(0.,(mag-.15)/.85)
	axis += Vector2(int(Input.is_key_pressed(KEY_J))-int(Input.is_key_pressed(KEY_L)),int(Input.is_key_pressed(KEY_I))-int(Input.is_key_pressed(KEY_K)))
	orbit_axes = orbit_axes.lerp(axis.limit_length(),1.-exp(-16.*dt))
	if axis.length_squared()>.0001: idle = 0.
	else: idle += dt
	if auto_return and idle>T.ORBIT_DELAY:
		orbit = orbit.lerp(Vector2.ZERO,1.-exp(-dt*4.6))
	else:
		orbit += orbit_axes*Vector2(1.,.65)*T.ORBIT_RATES[orbit_rate]*dt
		orbit.x = wrapf(orbit.x,-PI,PI)
		orbit.y = clampf(orbit.y,-.19,1.16)
