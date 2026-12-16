extends SceneTree
const Road = preload("res://circuit.gd")
const Flight = preload("res://flight.gd")
const T = preload("res://setup.gd")
var failed = 0

func check(ok,what):
	if not ok:
		print("FAILED ",what)
		failed += 1

func _init():
	for venue in 3: run(venue)
	print("Failures ",failed)
	quit(failed)

func run(venue):
	var r = Road.new(venue)
	print("Track ",r.length," m, closure ",r.cursor)
	print("Sector starts ",r.splits)
	check(r.length>6000 and r.length<[6650,9000,7800][venue] and r.splits.size()==4,"layout")
	check(r.corners.back().start-r.splits[3]>500,"hairpin approach")
	check(r.cursor.distance_to(r.point(0))<0.01,"track closes")
	var p = Flight.new(r)
	p._wall(8.0)
	check(p.damage==0.0,"brush")
	p.speed = 130
	p._wall(34.0)
	check(p.cut>0 and p.damage>0 and p.speed<120,"hit")
	p.reset()
	check(p.speed==0 and p.damage==0 and p.x==0,"reset")
	var dt = 1.0/120.0
	for mode in 3:
		p = Flight.new(r)
		p.mode = mode
		var peak = 0.0
		var hits = 0
		var rolls = []
		var bank_min = 0.0
		var bank_max = 0.0
		var brushes = 0
		var width = 0.0
		for tick in 18000:
			var c = r.upcoming(p.s)
			var dist = r.distance_to_turn(p.s,c)
			var desired = sqrt(c.radius*56.0)
			var brake = 1.0 if p.speed**2-desired**2 > 130*maxf(0,dist-14) else 0.0
			var accel = 1.0 if brake==0 and (dist>32 or p.speed<desired) else 0.0
			var look = p.s+p.speed*0.205
			var rate = r.segment(look).k*p.speed
			var capacity = minf(T.YAW_LIMIT,T.TURN_FORCE/maxf(p.speed,1.0))*T.PROFILES[mode].turn*(1+0.15*(1.0-p.gas))
			var steer = clampf((rate-p.drift*2.15-p.x*0.018-(p.nose-p.drift-rate*T.PROFILES[mode].lag)*1.6)/capacity,-1,1)
			var old = p.contact
			p.step(dt,accel,brake,steer,0)
			if p.s>3880 and p.s<4750:
				bank_min = minf(bank_min,p.bank)
				bank_max = maxf(bank_max,p.bank)
				if absf(p.bank)>.16 and (rolls.is_empty() or rolls.back()!=signf(p.bank)):
					rolls.append(signf(p.bank))
			if p.contact>old:
				brushes += 1
			if p.since_hit==0:
				hits += 1
			width = maxf(width,absf(p.x))
			peak = maxf(peak,p.speed)
			if p.completed:
				break
		print("Esses roll ",rolls," angles ",rad_to_deg(bank_min)," / ",rad_to_deg(bank_max))
		if venue==0: check(rolls==[-1.,1.,-1.],"bank reversals")
		check(absf(p.sector_times.reduce(func(a,b):return a+b)-p.last)<.01,"timing")
		print(mode,"  lap ",p.last,"  peak ",peak*3.6,"  contacts ",brushes,"  hard ",hits," lateral ",width)
		check(p.completed==1 and hits==0,"complete controlled lap")
	# Neutral steering must continue straight into a bend until contact.
	p = Flight.new(r)
	p.s = r.corners[0].start
	p.speed = 72
	var origin = r.pos(p.s,p.x)
	for i in 70: p.step(dt,1,0,0,0)
	check(absf(r.pos(p.s,p.x).z-origin.z)<.02 and absf(p.nose)>.25,"no steering assist")
	p = Flight.new(r)
	p.s = 12.
	p.speed = 80
	p.x = 19
	for i in 240: p.step(dt,1,0,0,0)
	check(absf(p.x-19)<.001,"no centering")
	p.steer = 1.
	p.speed = 100.
	p.rotation_rate = .83
	for i in 120: p._pose(dt,T.PROFILES[1])
	check(p.bank<=T.MAX_BANK+.001,"ordinary bank")
	for i in 390: p._pose(dt,T.PROFILES[1])
	check(absf(p.bank-T.EXTENDED_BANK)<.001,"extended bank")
	var coast = Flight.new(r)
	var trail = Flight.new(r)
	var slide = Flight.new(r)
	for driver in [coast,trail,slide]:
		driver.speed = 90
	for i in 42:
		coast.step(dt,0,0,1,0)
		trail.step(dt,0,0.55,1,0)
		slide.step(dt,0,0,1,1)
	check(trail.speed<coast.speed and trail.nose>coast.nose,"trail braking rotation")
	check(slide.speed<trail.speed and slide.nose>trail.nose and slide.nose-slide.drift>trail.nose-trail.drift,"air brake slip")
	p.s = r.length-0.01
	p.reset()
	check(not p.valid,"reset voids current lap")
	var before = p.best
	for i in 60:
		p.step(dt,1,0,0,0)
	check(p.valid and p.best==before,"restart timing")
	p._wall(35.0)
	for i in 1500:
		p.step(dt,0,0,0,0)
	check(p.damage==0 and p.cut==0,"repair")
