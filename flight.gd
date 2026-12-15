extends RefCounted
const T = preload("res://setup.gd")
var road
var mode = 1
var s = 0.0
var x = 0.0
var speed = 0.0
var nose = 0.0 # engine heading relative to tangent
var drift = 0.0 # actual velocity angle relative to tangent
var steer = 0.0
var swing = 0.0
var swing_rate = 0.0
var bank = 0.0
var body_bank = 0.0
var split_start = 0.0
var sector_times = [0.0,0.0,0.0,0.0]
var rotation_rate = 0.0
var gas = 0.0
var brake = 0.0
var air = 0.0
var vane = 2.0
var vane_target = 2
var pressure = 0.0
var heat = 0.0
var boost = false
var vent = false
var runoff = false
var curb = false
var repair_wait = 0.0
var pit_requested = false
var in_pit = false
var pit_distance = 0.0
var pit_offset = 0.0
var pit_crossed = false
var invalid_reason = ""
var damage = 0.0
var cut = 0.0
var rub = 0.0
var contact = 0.0
var shock = 0.0
var side = 0.0
var since_hit = 10.0
var lap_time = 0.0
var completed = 0
var best = 0.0
var last = 0.0
var valid = true
var report = ""
var report_time = 0.0

func _init(track):
	road = track
	s = road.grid_slot(0).x
	x = road.grid_slot(0).y

func reset():
	# Re-centre at the same station so repeated resets cannot advance a lap.
	x = 0.0
	speed = 0.0
	nose = 0.0
	drift = 0.0
	steer = 0.0
	swing = 0.0
	swing_rate = 0.0
	bank = 0.0
	body_bank = 0.0
	rotation_rate = 0.0
	damage = 0.0
	repair_wait = 0.0
	pit_requested = false
	pit_offset = 0.0
	runoff = false
	curb = false
	vane = 2.0
	vane_target = 2
	pressure = 0.0
	heat = 0.0
	boost = false
	vent = false
	cut = 0.0
	gas = 0.0
	brake = 0.0
	air = 0.0
	shock = 0.0
	contact = 0.0
	rub = 0.0
	since_hit = 10.0
	if s>=0:
		_invalidate("RESET")
	report = "POD RESET"
	report_time = 1.4

func vane_value(values):
	var lo = clampi(floori(vane),0,4)
	var hi = mini(lo+1,4)
	return lerpf(values[lo],values[hi],vane-lo)

func select_vane(delta):
	vane_target = clampi(vane_target+delta,0,4)

func _invalidate(reason):
	valid = false
	invalid_reason = reason

# Both hit regions still feed a shared pool. Thermal events don't kick the camera.
func _damage(amount,_region):
	damage = minf(100.0,damage+amount)
	repair_wait = T.REPAIR_DELAY

func _turbines(dt,turbo_input,vent_input):
	vane = move_toward(vane,float(vane_target),dt/T.VANE_SECONDS_PER_STEP)
	vent = vent_input and pressure>0
	var armed = turbo_input and not vent_input and not in_pit and brake<=0 and air<=0
	boost = armed and pressure>0
	var fraction = 0.0
	# Holding an empty discharge valve cannot pulse newly collected charge.
	if vent_input or armed:
		var amount = dt*(T.VENT_RATE if vent_input else T.PRESSURE_CONSUME)
		fraction = minf(1.0,pressure/amount)
		pressure = maxf(0.0,pressure-amount)
		if pressure<1e-10: pressure = 0.0
	else:
		pressure = minf(1.0,pressure+vane_value(T.VANE_COLLECTION)*clampf(speed/50.0,0,1)*dt)
	if pressure>=1.0:
		heat = minf(T.DAMAGE_THRESHOLD,heat+vane_value(T.HEAT_BUILD)*dt)
		if heat>=T.DAMAGE_THRESHOLD:
			_damage(T.HEAT_DAMAGE*dt,"thermal")
	else:
		heat = maxf(0.0,heat-T.HEAT_COOL*(.35+.65*(1.0-pressure))*dt)
	return fraction if boost else 0.0

func toggle_pit():
	if not in_pit:
		pit_requested = not pit_requested

func _pit_step(dt):
	# Guided transit. Keep longitudinal control and converge to the lane centre.
	var limit = T.PIT_KMH/3.6
	speed = minf(speed,limit)
	pit_distance = minf(road.pit_length,pit_distance+speed*dt)
	x = pit_offset*(1.0-smoothstep(0.0,145.0,pit_distance))
	var d = road.pit_dir(pit_distance)
	var ahead = road.pit_dir(pit_distance+2.0)
	rotation_rate = -d.signed_angle_to(ahead,Vector3.UP)*speed*.5
	nose = move_toward(nose,0.,dt*2)
	drift = move_toward(drift,0.,dt*2)
	steer = 0
	_pose(dt,T.PROFILES[mode])
	lap_time += dt
	if not pit_crossed and pit_distance>=road.pit_line:
		pit_crossed = true
		lap_time = 0
		split_start = 0
		sector_times.fill(0.0)
		s = 0.0
	if pit_distance>=road.pit_length:
		in_pit = false
		s = road.pit_out
		x = 0
		report = "PIT EXIT   /   STEER"
		report_time = 1.6

func step(dt,throttle,pedal,stick,airbrake,turbo_input=false,vent_input=false):
	var profile = T.PROFILES[mode]
	since_hit += dt
	report_time = maxf(0,report_time-dt)
	cut = maxf(0,cut-dt)
	shock = maxf(0,shock-dt*3.8)
	contact = maxf(0,contact-dt*4)
	# Repeated touches build friction. A single brush never reaches the threshold.
	rub = clampf(rub+dt*(1.0 if contact>0.0 else -1.3),0.0,0.78)
	gas = move_toward(gas,throttle,dt*6.5)
	brake = move_toward(brake,pow(clampf(pedal,0,1),T.BRAKE_CURVE),dt*5.8)
	air = move_toward(air,airbrake,dt*8)
	steer = move_toward(steer,stick,dt*(4.0 if absf(stick)>absf(steer) else 6.0))
	var boost_fraction = _turbines(dt,turbo_input,vent_input)
	repair_wait = maxf(0,repair_wait-dt)
	if repair_wait<=0 and heat<T.DAMAGE_THRESHOLD:
		damage = maxf(0,damage-T.REPAIR_RATE*dt)
	var thrust = gas*(1.0-brake)*(1.0-air*0.82)
	# Poorly aligned thrust wastes acceleration. A taut line gives a stronger exit.
	var error = absf(nose-drift)+0.24*absf(swing)
	var alignment = clampf(1.0-error*1.36,0.35,1.0)
	var power = (1.0-0.0028*damage)*(0.2 if cut>0 else 1.0)
	var thrust_base = T.THRUST+T.EXIT_THRUST*(1.0-smoothstep(40,105,speed))
	var accel = thrust_base*power*thrust*alignment*vane_value(T.VANE_POWER)
	accel += T.BOOST_ACCEL*power*alignment*boost_fraction
	accel -= vane_value(T.VANE_DRAG)*clampf(speed/40.0,0,1)
	accel -= T.COAST*(1.0-thrust)+T.BRAKES*brake+T.AIR_DRAG*air
	accel -= (speed/T.MAX_SPEED)**2*(11.0+34.0*thrust)
	accel -= speed*(0.062*absf(steer)+error*0.085)
	accel -= T.WALL_DRAG*speed*smoothstep(0.26,0.72,rub)
	speed = clampf(speed+accel*dt,0.0,T.BOOST_SPEED)
	if in_pit:
		_pit_step(dt)
		return
	if pit_requested and s<=road.pit_in:
		# Auto brake to the marked limiter line when entry is armed.
		speed = minf(speed,sqrt((T.PIT_KMH/3.6)**2+2*T.PIT_DECEL*(road.pit_in-s)))
	# Trail braking vectorises the engines. Air vanes add yaw and delay capture.
	var turn_gain = 1.0+0.15*(1.0-gas)+brake*(0.60-0.48*brake)+0.57*air
	var capacity = minf(T.YAW_LIMIT,T.TURN_FORCE/maxf(speed,1.0))*minf(speed/17.0,1.0)
	capacity *= profile.turn*turn_gain
	var k = road.segment(s).k
	# No extra progress from running inside the curve beyond the legal edge.
	var legal_x = clampf(x,-T.HALF_WIDTH,T.HALF_WIDTH)
	var ds = speed*cos(drift)/maxf(0.6,1.0-k*legal_x)
	var road_rate = k*ds
	var assist = clampf(road_rate,-capacity,capacity)*T.COURSE_ASSIST
	var command = clampf(steer*capacity+assist,-capacity,capacity)
	var restore = lerpf(2.15,0.66,absf(steer))*(1.0-0.54*air)
	rotation_rate = command-restore*nose
	nose = clampf(nose+(rotation_rate-road_rate)*dt,-0.92,0.92)
	var lag = profile.lag*lerpf(.80,1.0,smoothstep(32,95,speed))*(1.0+1.15*air-0.25*brake)
	drift += ((nose-drift)/lag-road_rate)*dt
	drift = clampf(drift,-0.98,0.98)
	_pose(dt,profile)
	var idx = road.sector(s)
	var old_s = s
	x += speed*sin(drift)*dt
	s += ds*dt
	if pit_requested and old_s<=road.pit_in and s>road.pit_in:
		in_pit = true
		pit_requested = false
		pit_crossed = false
		pit_distance = 0
		s = road.pit_in
		speed = minf(speed,T.PIT_KMH/3.6)
		pit_offset = clampf(x,-T.HALF_WIDTH-T.RUNOFF_WIDTH+T.POD_RADIUS,T.HALF_WIDTH+T.RUNOFF_WIDTH-T.POD_RADIUS)
		curb = false
		runoff = false
		_invalidate("PITS")
		return
	_edges(dt)
	if s>=0:
		lap_time += dt
	if road.sector(s)!=idx or s>=road.length:
		sector_times[idx] = lap_time-split_start if valid else 0.0
		split_start = lap_time
	if s>=road.length:
		split_start = 0.0
		s -= road.length
		if valid:
			completed += 1
			last = lap_time
			report = "LAP COMPLETE"
			if best==0 or last<best:
				best = last
				report = "SESSION BEST"
		else:
			report = "NEW TIMED LAP"
		report_time = 3.0
		lap_time = 0.0
		valid = true
		invalid_reason = ""

func _edges(dt):
	var beyond = absf(x)-T.HALF_WIDTH
	curb = beyond > -T.CURB_WIDTH and beyond<=0
	runoff = beyond>0
	if runoff:
		var depth = clampf(beyond/T.POD_RADIUS,0.0,1.0)
		speed *= maxf(0,1.0-T.RUNOFF_DRAG*(.18+depth)*dt)
		if beyond>=T.POD_RADIUS and s>=0:
			_invalidate("WIDE")
	var limit = T.HALF_WIDTH+T.RUNOFF_WIDTH-T.POD_RADIUS
	if absf(x)>limit:
		side = signf(x)
		x = side*limit
		if road.barrier(s,side):
			_wall(speed*absf(sin(drift)))
		else:
			# Open aprons guide a stranded pod back without a phantom wall hit.
			drift = -side*.14
			nose = -side*.12

func _wall(normal_speed):
	contact = 1.0
	var hard = normal_speed>T.HARD_HIT and since_hit>0.42
	if hard:
		since_hit = 0.0
		var severity = clampf((normal_speed-T.HARD_HIT)/42.0,0.12,1)
		_damage((8+severity*32)*T.DAMAGE_SCALE,"left" if side<0 else "right")
		shock = 0.5+severity*0.5
		speed *= 1.0-T.HARD_LOSS-0.25*severity
		cut = T.CUT_SECONDS*(0.6+severity)
		swing_rate += side*severity*4
		drift = -side*(0.10+severity*0.15)
		nose = -side*0.09
	else:
		# Glance along the wall with no health loss.
		drift = -side*0.028
		nose = -side*0.022

func _pose(dt,profile):
	# Trailing mass on a damped pair of cables feeds back into alignment.
	var target = clampf(((nose-drift)*2.1+rotation_rate*0.40)*profile.flex*T.SWING_GAIN,-1.45,1.45)
	swing_rate += ((target-swing)*profile.spring-swing_rate*profile.damping)*dt
	swing = clampf(swing+swing_rate*dt,-1.65,1.65)
	# Roll reacts to lateral thrust. The pilot follows on a slower spring.
	var load_factor = clampf(rotation_rate*speed/T.TURN_FORCE,-1.0,1.0)
	var roll = T.MAX_BANK*(0.74*load_factor+0.26*steer*minf(1.0,speed/45))
	bank = lerpf(bank,roll,1.0-exp(-dt/T.BANK_RESPONSE))
	body_bank = lerpf(body_bank,bank*0.54,1.0-exp(-dt/T.COCKPIT_DELAY))
