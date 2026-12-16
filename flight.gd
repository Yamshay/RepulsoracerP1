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
var spool = 0.
var plume = 0.
var vent = false
var runoff = false
var curb = false
var repair_wait = 0.0
var held_turn = 0.0
var in_pit = false
var pit_distance = 0.0
var wrong_way = false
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
	held_turn = 0.
	wrong_way = false
	runoff = false
	curb = false
	vane = 2.0
	vane_target = 2
	pressure = 0.0
	heat = 0.0
	boost = false
	spool = 0.
	plume = 0.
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
	# Only active discharge supplies thrust. Residual light and sound fade out.
	spool = move_toward(spool,1. if boost else 0.,dt/(T.TURBO_RISE if boost else T.TURBO_FADE))
	plume = smoothstep(0.,1.,spool)
	return fraction*(.1+.9*plume) if boost else 0.0

func _cross_pit_line():
	pit_crossed = true
	lap_time = 0
	split_start = 0
	sector_times.fill(0.0)
	s = 0.0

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
	var error = absf(angle_difference(drift,nose))+0.24*absf(swing)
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
	if in_pit: speed = minf(speed,T.PIT_KMH/3.6)
	# Trail braking vectorises the engines. Air vanes add yaw and delay capture.
	var turn_gain = 1.0+0.15*(1.0-gas)+brake*(0.60-0.48*brake)+0.57*air
	var capacity = minf(T.YAW_LIMIT,T.TURN_FORCE/maxf(speed,1.0))*minf(speed/17.0,1.0)
	capacity *= profile.turn*turn_gain*vane_value(T.VANE_TURN)
	# Turn in world space. Neutral input holds the pilot's heading.
	rotation_rate = steer*capacity
	nose = wrapf(nose+rotation_rate*dt,-PI,PI)
	var lag = profile.lag*lerpf(.80,1.0,smoothstep(32,95,speed))*(1.0+1.15*air-0.25*brake)
	drift = lerp_angle(drift,nose,1.0-exp(-dt/lag))
	_pose(dt,profile)
	var idx = road.sector(s)
	_advance(dt)
	_edges(dt)
	if in_pit:
		lap_time += dt
		if pit_distance>=road.pit_line and not pit_crossed: _cross_pit_line()
		return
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

# The centreline provides coordinates for telemetry, timing and rail
# contacts only. Project the free displacement back to the local surface.
func _advance(dt):
	var start = pit_distance if in_pit else s
	var tangent = road.route_forward(start,in_pit)
	var point = road.route_point(start,in_pit)+tangent.cross(Vector3.UP)*x
	point += tangent.rotated(Vector3.UP,-drift)*speed*dt
	var d = start+cos(drift)*speed*dt
	for i in 4:
		var forward = road.route_forward(d,in_pit)
		var along = (point-road.route_point(d,in_pit)).dot(forward)
		if in_pit and (d<0 or d>road.pit_length):
			d = clampf(d,0,road.pit_length)+along
			break
		if absf(along)<.0001: break
		d += along
	var next = road.route_forward(d,in_pit)
	var turn = tangent.signed_angle_to(next,Vector3.UP)
	nose = wrapf(nose+turn,-PI,PI)
	drift = wrapf(drift+turn,-PI,PI)
	x = (point-road.route_point(d,in_pit)).dot(next.cross(Vector3.UP))
	wrong_way = cos(drift)<0.
	if in_pit:
		pit_distance = d
		if d>road.pit_length or d<0:
			in_pit = false
			s = road.pit_out+(d-road.pit_length) if d>0 else road.pit_in+d
			x += road.PIT_OFFSET
			report = "PIT EXIT" if d>0 else "PIT ENTRY"
			report_time = 1.2
		return
	s = d
	# Check the round collision footprint against the exposed divider end.
	var gap = minf(road.pit_in-s,s-road.pit_out)
	if gap>=0. and gap<T.POD_RADIUS and absf(x-T.RAIL)<T.POD_RADIUS:
		var clearance = sqrt(T.POD_RADIUS*T.POD_RADIUS-gap*gap)
		if absf(x-T.RAIL)<clearance:
			side = -1. if x>T.RAIL else 1.
			x = T.RAIL-side*clearance
			_wall(speed*gap/T.POD_RADIUS)
	var entering = start<=road.pit_in and d>road.pit_in
	var reversing = start>=road.pit_out and d<road.pit_out
	if (entering or reversing) and x>T.RAIL:
		in_pit = true
		x -= road.PIT_OFFSET
		pit_crossed = reversing
		pit_distance = d-road.pit_in if entering else road.pit_length+d-road.pit_out
		s = road.pit_in if entering else 0.
		speed = minf(speed,T.PIT_KMH/3.6)
		_invalidate("PITS")
	elif start>=0 and s<0:
		_invalidate("REVERSE")
		s += road.length

func _edges(dt):
	var extension = road.apron(s) if not in_pit and x>0 else 0.
	var beyond = absf(x)-road.half_width(s)
	curb = not in_pit and extension==0 and beyond > -T.CURB_WIDTH and beyond<=0
	runoff = not in_pit and extension==0 and beyond>0
	if runoff:
		speed *= maxf(0,1.0-T.RUNOFF_DRAG*(.18+minf(1.,beyond/T.POD_RADIUS))*dt)
	var rail = T.PIT_WIDTH*.5 if in_pit else road.rail(s)+T.PIT_WIDTH*extension
	var limit = rail-T.POD_RADIUS
	if absf(x)>limit:
		side = signf(x)
		x = side*limit
		_wall(speed*absf(sin(drift)))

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
		_invalidate("IMPACT")
	# Only the physical barrier can deflect the craft. Scrubbing along a
	# wall preserves the tangential component, including reverse travel.
	if sin(drift)*side>0:
		var tangent = PI if cos(drift)<0 else 0.
		var rebound = (-.13 if hard else 0.)*side*signf(cos(drift))
		drift = wrapf(tangent+rebound,-PI,PI)
		nose = drift

func _pose(dt,profile):
	# Trailing mass on a damped pair of cables feeds back into alignment.
	var target = clampf((angle_difference(drift,nose)*2.1+rotation_rate*0.40)*profile.flex*T.SWING_GAIN,-1.45,1.45)
	swing_rate += ((target-swing)*profile.spring-swing_rate*profile.damping)*dt
	swing = clampf(swing+swing_rate*dt,-1.65,1.65)
	# Roll reacts to lateral thrust. The pilot follows on a slower spring.
	var load_factor = clampf(rotation_rate*speed/T.TURN_FORCE,-1.0,1.0)
	var demand = .74*load_factor+.26*steer*minf(1.,speed/45.)
	if signf(held_turn)!=signf(demand): held_turn = 0.
	if absf(demand)>.63:
		held_turn = clampf(held_turn+signf(demand)*dt,-5.,5.)
	else:
		held_turn = move_toward(held_turn,0.,dt*3.)
	var sustain = smoothstep(T.BANK_HOLD,T.BANK_HOLD+T.BANK_BUILD,absf(held_turn))
	var roll = lerpf(T.MAX_BANK,T.EXTENDED_BANK,sustain)*demand
	var returning = bank*roll<0 or absf(roll)<absf(bank)
	var response = T.BANK_RETURN if returning else T.BANK_RISE
	var eased = lerpf(bank,roll,1.0-exp(-dt/response))
	bank = move_toward(bank,eased,T.BANK_SLEW*dt)
	body_bank = lerpf(body_bank,bank*0.54,1.0-exp(-dt/T.COCKPIT_DELAY))
