extends SceneTree
const T = preload("res://setup.gd")
const Flight = preload("res://flight.gd")
const DT = 1.0/120
var road = preload("res://circuit.gd").new()
var failures = 0
var checks = 0

func check(ok,label):
	checks += 1
	if not ok:
		failures += 1
		if failures<12: print("FAIL ",label)

func make(index=2):
	var p = Flight.new(road)
	p.s = 10.
	p.x = 0.
	p.vane = float(index)
	p.vane_target = index
	return p

func drive(p,n,gas=0.,brake=0.,air=0.,boost=false,vent=false):
	for i in n:
		p.step(DT,gas,brake,0,air,boost,vent)

func _init():
	dynamics()
	var p = make()
	p.select_vane(-1)
	drive(p,15)
	check(absf(p.vane-1.5)<.001 and is_equal_approx(p.vane_value(T.VANE_DRAG),9.5),"half step")
	p.select_vane(-1)
	check(p.vane_target==0,"queue lower")
	drive(p,15)
	for i in 6: p.select_vane(1)
	check(p.vane_target==4 and p.vane<1.1,"reverse in flight")
	drive(p,165)
	check(absf(p.vane-4.)<.001,"arrival")
	var last_pressure = 10.
	var last_coast = 0.
	var last_gas = 0.
	for i in 5:
		p = make(i)
		p.speed = 100.
		drive(p,120)
		check(p.speed>last_coast and p.pressure<last_pressure,"coast and collection")
		check(absf(p.pressure-T.VANE_COLLECTION[i])<.00001,"collection rate")
		last_coast = p.speed
		last_pressure = p.pressure
		var coast = p.speed
		p = make(i)
		p.speed = 100.
		drive(p,120,1.)
		check(p.speed>last_gas,"drag under power")
		print(i+1," speed after 1s of coast / gas ",snapped(coast,.01)," / ",snapped(p.speed,.01)," charge ",snapped(p.pressure,.001))
		last_gas = p.speed
	check(last_pressure==0,"closed ducts")
	var forces = []
	for pedal in [0.,.25,.50,.75,1.]:
		p = make()
		p.speed = 100.
		drive(p,30,0,pedal)
		forces.append(p.brake)
	for i in range(1,4):
		check(forces[i]*2<forces[i-1]+forces[i+1],"progressive brake")
	check(forces.back()==1,"full brake")
	var speeds = []
	for inputs in [[0.,0.],[.5,0.],[.5,1.]]:
		p = make(0)
		p.speed = 100.
		drive(p,30,0,inputs[0],inputs[1])
		speeds.append(p.speed)
	check(speeds[0]>speeds[1] and speeds[1]>speeds[2],"brake stacking")
	p = make(4)
	p.s = road.length-660
	p.pressure = 1.
	drive(p,120,1,0,0,true)
	check(absf(p.pressure-.75)<.001 and p.speed>70,"partial thrust")
	drive(p,40)
	check(not p.boost and absf(p.pressure-.75)<.001,"release")
	drive(p,360,1,0,0,true)
	print("Turbo final speed ",p.speed*3.6," pressure ",p.pressure)
	check(p.pressure==0 and p.speed>T.MAX_SPEED,"four seconds")
	p = make()
	drive(p,130,1,0,0,true)
	check(not p.boost and p.pressure==0,"no empty pulsing")
	for inputs in [[1.,0.],[0.,1.]]:
		p = make(4)
		p.pressure = .5
		drive(p,60,1,inputs[0],inputs[1],true)
		check(not p.boost and p.pressure==.5,"brake interlock")
	p = make(4)
	p.pressure = .75
	var control = make(4)
	drive(control,120,1)
	drive(p,120,1,0,0,true,true)
	check(p.vent and not p.boost and absf(p.pressure-.41)<.001 and p.speed==control.speed,"vent priority without speed penalty")
	drive(p,60)
	check(not p.vent and absf(p.pressure-.41)<.001,"stop venting")
	for i in 5:
		p = make(i)
		p.pressure = 1.
		var warn = 0
		var ticks = 0
		while p.damage<=0 and ticks<15000:
			drive(p,1)
			ticks += 1
			if p.heat>=T.HEAT_WARNING and warn==0: warn = ticks
		print("Full pressure ",i+1," warning ",snapped(warn*DT,.01)," damage ",snapped(ticks*DT,.01))
		check(warn>0 and warn<ticks and absf(ticks*DT-T.DAMAGE_THRESHOLD/T.HEAT_BUILD[i])<.02,"thermal window")
		drive(p,600)
		check(p.damage>=12.49 and p.since_hit>3 and p.shock==0,"sustained thermal damage without impact")
		drive(p,120,0,0,0,false,true)
		check(p.heat>.90 and p.heat<1 and p.damage>=12.49,"gradual cooling")
		drive(p,900)
		check(p.damage==0,"repair")
		p.reset()
		check(p.pressure==0 and p.heat==0 and p.vane==2 and p.vane_target==2,"reset")
	for venue in 3:
		road = preload("res://circuit.gd").new(venue)
		test_edges()
		test_pit()
	print("Systems checks ",checks," failures ",failures)
	quit(failures)

func test_edges():
	var p = make()
	for s in range(1,int(road.length),5):
		for k in [-1,1]:
			p.s = s
			p.contact = 0
			p.x = k*(road.half_width(s)-1.)
			p.speed = 100
			p._edges(DT)
			check(p.contact==0 and p.speed==100 and p.x==k*(road.half_width(s)-1.),"free curb")
			var open = road.apron(s)>0 and k>0
			p.x = k*(road.half_width(s)+.45)
			p._edges(DT)
			check(p.contact==0 and p.runoff!=open,"surface boundaries")
			p.x = k*55
			p._edges(DT)
			check(p.contact>0,"outer rail contact")
	for i in 20:
		var a = road.grid_slot(i)
		check(absf(a.y)+T.GRID_WIDTH/2<T.HALF_WIDTH and T.GRID_WIDTH>9.7 and T.GRID_LENGTH>12.0,"grid size")
		for j in i:
			var diff = (road.grid_slot(j)-a).abs()
			check(diff.x>T.GRID_LENGTH or diff.y>T.GRID_WIDTH,"grid spacing")

func test_pit():
	# Approach the same fork with different lines and speeds.
	for offset in [-14.,0.,18.]:
		var stay = make()
		stay.s = road.pit_in-170
		stay.x = offset
		drive(stay,420,1)
		check(not stay.in_pit and stay.s>road.pit_in and stay.valid and stay.speed>80,"stay out")
	for delay in [0,46]:
		var p = make()
		p.s = road.pit_in-148.
		p.speed = 62.
		p.x = 13.
		p.best = 65.
		var peak = 0.
		var hits = 0
		var entered = false
		var exited = false
		var crossing = false
		var lateral = 0.
		for tick in 7200:
			# Only steering, throttle and brake inputs from here to T2.
			var command = 0.
			var gas = 1.
			var pedal = 0.
			if not entered:
				var u = smoothstep(road.pit_in-148+delay*.5,road.pit_in-32.,p.s+24)
				var target = lerpf(13.,road.PIT_OFFSET,u)
				command = (target-p.x)*.049-p.drift*2.7-(p.nose-p.drift)*2.1
				gas = .55
				pedal = .45 if p.speed>61 else 0.
			elif p.in_pit:
				var d = p.pit_distance
				var rate = -road.pit_dir(d+7).signed_angle_to(road.pit_dir(d+11),Vector3.UP)*10.
				command = (rate-p.drift*2.55-p.x*.075-(p.nose-p.drift-rate*.15)*1.6)/T.YAW_LIMIT
			else:
				var rate = road.segment(p.s+9).k*p.speed
				command = (rate-p.drift*2.55-p.x*.065-(p.nose-p.drift-rate*.15)*1.6)/T.YAW_LIMIT
				gas = .4
			p.step(DT,gas,pedal,clampf(command,-1.,1.),0)
			if p.contact>0: hits += 1
			if p.in_pit:
				entered = true
				lateral = maxf(lateral,absf(p.x))
				peak = maxf(peak,p.speed)
				if p.pit_crossed: crossing = true
			elif entered:
				exited = true
				if p.s>road.pit_out+95: break
			elif p.s>road.pit_in: break
		print("Entry delay ",delay," max pit offset ",lateral," limit ",peak*3.6," contact ticks ",hits," exit ",p.s)
		check(entered and crossing and exited and p.s>road.corners[0].end,"manual transit")
		check(peak*3.6<=T.PIT_KMH+.01 and hits==0,"clean pit route")
		check(p.completed==0 and p.best==65 and not p.valid,"pit timing")
		p.s = road.length-.01
		p.x = 0.
		p.drift = 0.
		drive(p,1,1)
		check(p.valid and p.best==65 and p.completed==0,"out lap void")

func dynamics():
	var previous = 999.
	for i in 5:
		var q = make(i)
		q.speed = 100.
		q.steer = 1.
		q.gas = 1.
		q.step(DT,1.,0.,1.,0.)
		var normalized = q.rotation_rate*q.speed/T.TURN_FORCE
		check(normalized<previous and absf(normalized-T.VANE_TURN[i])<.0001,"turn at equal reference speed")
		previous = normalized
	var p = make(4)
	p.pressure = 1.
	drive(p,4,1,0,0,true)
	check(p.plume<.02,"tap")
	drive(p,39,1,0,0,true)
	check(p.plume>.46 and p.plume<.53,"half turbo")
	drive(p,45,1,0,0,true)
	check(p.plume>.999,"peak")
	drive(p,10)
	check(not p.boost and p.plume>.4 and p.plume<.95,"fade")
	drive(p,30)
	check(p.plume==0,"extinguished")
	for turn in [1.,-1.,0.]:
		p.speed = 100.
		p.steer = turn
		p.rotation_rate = .83*turn
		for i in 120:
			var last = p.bank
			p._pose(DT,T.PROFILES[1])
			check(absf(p.bank-last)<=T.BANK_SLEW*DT+.000001,"bank slew")
