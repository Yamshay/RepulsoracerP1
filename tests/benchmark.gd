extends SceneTree
const T = preload("res://setup.gd")
func _initialize():
	call_deferred("bench")
func bench():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	var args = OS.get_cmdline_user_args()
	if "--caldera" in args: g.choose_track(1)
	if "--boreal" in args: g.choose_track(2)
	g.start_test()
	var r = g.road
	var p = g.p
	var samples = []
	if g.pad>=0:
		print("Pad axes RT LT X ",Input.get_joy_axis(g.pad,JOY_AXIS_TRIGGER_RIGHT)," ",Input.get_joy_axis(g.pad,JOY_AXIS_TRIGGER_LEFT)," ",Input.get_joy_axis(g.pad,JOY_AXIS_LEFT_X))
	if "--eco" in OS.get_cmdline_user_args():
		var e = InputEventKey.new()
		e.keycode = KEY_F4
		e.pressed = true
		g._input(e)
	for j in 80:
		await process_frame
	print("Render scale ",root.scaling_3d_scale)
	print("Render: ",root.size," | ",root.get_texture().get_image().get_size()," | MSAA ",root.msaa_3d," | vsync ",DisplayServer.window_get_vsync_mode())
	var prev = Time.get_ticks_usec()
	var start = prev
	for frame in 3500:
		for i in 4:
			var c = r.upcoming(p.s)
			var dist = r.distance_to_turn(p.s,c)
			var desired = sqrt(c.radius*56.0)
			var brake = 1.0 if p.speed**2-desired**2 > 130*maxf(0,dist-14) else 0.0
			var gas = 1.0 if brake==0 and (dist>32 or p.speed<desired) else 0.0
			var rate = r.segment(p.s+p.speed*0.205).k*p.speed
			var cap = minf(T.YAW_LIMIT,T.TURN_FORCE/maxf(p.speed,1.0))*(1+0.15*(1.0-p.gas))
			var steer = clampf((rate-p.drift*2.15-p.x*.018-(p.nose-p.drift-rate*T.PROFILES[p.mode].lag)*1.6)/cap,-1,1)
			g.previous = Vector3(p.s,p.x,p.drift)
			g.interpolate = true
			p.step(1.0/120,gas,brake,steer,0)
		g._process(1.0/30)
		await process_frame
		var now = Time.get_ticks_usec()
		samples.append((now-prev)/1000.0)
		prev = now
		if p.completed: break
	samples.sort()
	print("Frames ",samples.size()," real seconds ",(prev-start)/1000000.0," avg fps ",samples.size()*1000000.0/(prev-start)," median ms ",samples[samples.size()/2]," p95 ms ",samples[int(samples.size()*0.95)]," p99 ms ",samples[int(samples.size()*0.99)]," peak ms ",samples.back()," lap ",p.last)
	g.queue_free()
	await create_timer(0.5).timeout
	quit()
