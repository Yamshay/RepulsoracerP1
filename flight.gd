extends RefCounted
const T = preload("res://setup.gd")
var road
var mode = 1
var s = -52.0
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
	cut = 0.0
	gas = 0.0
	brake = 0.0
	air = 0.0
	shock = 0.0
	contact = 0.0
	rub = 0.0
	since_hit = 10.0
	if s>=0:
		valid = false
	report = "POD RESET"
	report_time = 1.4

func step(dt,throttle,pedal,stick,airbrake):
	var profile = T.PROFILES[mode]
	since_hit += dt
	report_time = maxf(0,report_time-dt)
	cut = maxf(0,cut-dt)
	shock = maxf(0,shock-dt*3.8)
	contact = maxf(0,contact-dt*4)
	# Repeated touches build friction. A single brush never reaches the threshold.
	rub = clampf(rub+dt*(1.0 if contact>0.0 else -1.3),0.0,0.78)
	if since_hit > T.REPAIR_DELAY:
		damage = maxf(0,damage-T.REPAIR_RATE*dt)
	gas = move_toward(gas,throttle,dt*6.5)
	brake = move_toward(brake,pedal,dt*5.8)
	air = move_toward(air,airbrake,dt*8)
	steer = move_toward(steer,stick,dt*(4.0 if absf(stick)>absf(steer) else 6.0))
	var thrust = gas*(1.0-brake)*(1.0-air*0.82)
	# Poorly aligned thrust wastes acceleration. A taut line gives a stronger exit.
	var error = absf(nose-drift)+0.24*absf(swing)
	var alignment = clampf(1.0-error*1.36,0.35,1.0)
	var power = (1.0-0.0028*damage)*(0.2 if cut>0 else 1.0)
	var accel = T.THRUST*power*thrust*alignment
	accel -= T.COAST*(1.0-thrust)+T.BRAKES*brake+T.AIR_DRAG*air
	accel -= (speed/T.MAX_SPEED)**2*(11.0+34.0*thrust)
	accel -= speed*(0.062*absf(steer)+error*0.085)
	accel -= T.WALL_DRAG*speed*smoothstep(0.26,0.72,rub)
	speed = clampf(speed+accel*dt,0.0,T.MAX_SPEED)
	# Trail braking vectorises the engines. Air vanes add yaw and delay capture.
	var turn_gain = 1.0+0.15*(1.0-gas)+brake*(0.60-0.48*brake)+0.57*air
	var capacity = minf(T.YAW_LIMIT,T.TURN_FORCE/maxf(speed,1.0))*minf(speed/22.0,1.0)
	capacity *= profile.turn*turn_gain
	var k = road.segment(s).k
	var ds = speed*cos(drift)/maxf(0.6,1.0-k*x)
	var road_rate = k*ds
	var assist = clampf(road_rate,-capacity,capacity)*T.COURSE_ASSIST
	var command = clampf(steer*capacity+assist,-capacity,capacity)
	var restore = lerpf(2.15,0.66,absf(steer))*(1.0-0.54*air)
	rotation_rate = command-restore*nose
	nose = clampf(nose+(rotation_rate-road_rate)*dt,-0.92,0.92)
	var lag = profile.lag*(1.0+1.15*air-0.25*brake)
	drift += ((nose-drift)/lag-road_rate)*dt
	drift = clampf(drift,-0.98,0.98)
	# Trailing mass on a damped pair of cables feeds back into alignment.
	var target = clampf(((nose-drift)*2.1+rotation_rate*0.40)*profile.flex,-1.45,1.45)
	swing_rate += ((target-swing)*profile.spring-swing_rate*profile.damping)*dt
	swing = clampf(swing+swing_rate*dt,-1.65,1.65)
	# Roll reacts to lateral thrust. The pilot follows on a slower spring.
	var load_factor = clampf(rotation_rate*speed/T.TURN_FORCE,-1.0,1.0)
	var roll = T.MAX_BANK*(0.74*load_factor+0.26*steer*minf(1.0,speed/45))
	bank = lerpf(bank,roll,1.0-exp(-dt/T.BANK_RESPONSE))
	body_bank = lerpf(body_bank,bank*0.54,1.0-exp(-dt/T.COCKPIT_DELAY))
	var idx = road.sector(s)
	x += speed*sin(drift)*dt
	s += ds*dt
	var limit = T.HALF_WIDTH-T.POD_RADIUS
	if absf(x)>limit:
		side = signf(x)
		x = side*limit
		_wall(speed*absf(sin(drift)))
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

func _wall(normal_speed):
	contact = 1.0
	var hard = normal_speed>T.HARD_HIT and since_hit>0.42
	if hard:
		since_hit = 0.0
		var severity = clampf((normal_speed-T.HARD_HIT)/42.0,0.12,1)
		damage = minf(100,damage+(8+severity*32)*T.DAMAGE_SCALE)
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
