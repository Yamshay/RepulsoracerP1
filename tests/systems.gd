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
	var p = make()
	p.select_vane(-1)
	drive(p,30)
	check(absf(p.vane-1.5)<.001 and is_equal_approx(p.vane_value(T.VANE_DRAG),9.5),"half step")
	p.select_vane(-1)
	check(p.vane_target==0,"queue lower")
	drive(p,15)
	for i in 6: p.select_vane(1)
	check(p.vane_target==4 and p.vane<1.3,"reverse in flight")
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
		while p.damage<=0 and ticks<6000:
			drive(p,1)
			ticks += 1
			if p.heat>=T.HEAT_WARNING and warn==0: warn = ticks
		print("Full pressure ",i+1," warning ",snapped(warn*DT,.01)," damage ",snapped(ticks*DT,.01))
		check(warn>0 and warn<ticks and absf(ticks*DT-T.DAMAGE_THRESHOLD/T.HEAT_BUILD[i])<.02,"thermal window")
		drive(p,600)
		check(p.damage>=24.99 and p.since_hit>3 and p.shock==0,"sustained thermal damage without impact")
		drive(p,120,0,0,0,false,true)
		check(p.heat>.90 and p.heat<1 and p.damage>=24.99,"gradual cooling")
		drive(p,900)
		check(p.damage==0,"repair")
		p.reset()
		check(p.pressure==0 and p.heat==0 and p.vane==2 and p.vane_target==2,"reset")
	test_edges()
	test_pit()
	print("Systems checks ",checks," failures ",failures)
	quit(failures)

func test_edges():
	var p = make()
	for s in range(1,int(road.length),5):
		for sign_x in [-1,1]:
			p.s = s
			p.valid = true
			p.contact = 0.
			p.speed = 100.
			p.x = sign_x*(T.HALF_WIDTH-.4)
			p._edges(DT)
			check(p.curb and not p.runoff and p.valid and p.speed==100,"curb")
			p.x = sign_x*(T.HALF_WIDTH+1.)
			p._edges(DT)
			check(p.runoff and p.speed<100 and p.valid and p.contact==0,"runoff")
			p.x = sign_x*(T.HALF_WIDTH+T.RUNOFF_WIDTH)
			p.drift = 0.
			p._edges(DT)
			check(not p.valid and (p.contact>0)==road.barrier(s,sign_x),"outer limit")
	for i in 20:
		var a = road.grid_slot(i)
		check(absf(a.y)+T.GRID_WIDTH/2<T.HALF_WIDTH and T.GRID_WIDTH>9.7 and T.GRID_LENGTH>12.0,"grid size")
		for j in i:
			var diff = (road.grid_slot(j)-a).abs()
			check(diff.x>T.GRID_LENGTH or diff.y>T.GRID_WIDTH,"grid spacing")

func test_pit():
	var p = make()
	p.s = road.pit_in-310
	p.speed = 195
	p.best = 65.
	p.toggle_pit()
	for i in 1200:
		drive(p,1,1)
		if p.in_pit: break
	check(p.in_pit and not p.valid and road.pit_pos(0).distance_to(road.pos(road.pit_in))<.05,"entry")
	p.pressure = .4
	drive(p,60,1,0,0,true)
	check(not p.boost and p.pressure>=.4,"pit turbo lock")
	var before = p.pit_distance
	p.reset()
	check(p.in_pit and p.pit_distance==before,"pit reset")
	var peak = 0.
	var crossed = false
	for i in 9000:
		if not p.in_pit: break
		drive(p,1,1)
		peak = maxf(peak,p.speed)
		if p.pit_crossed and not crossed:
			crossed = true
			check(p.lap_time==0 and p.best==65 and p.completed==0 and not p.valid,"pit timing line")
	print("Pit length ",road.pit_length," peak km/h ",peak*3.6," in/out ",road.pit_in," / ",road.pit_out)
	check(crossed and peak*3.6<=T.PIT_KMH+.01 and not p.in_pit,"limiter")
	check(p.s==road.pit_out and p.s>road.corners[0].end and road.pit_pos(road.pit_length).distance_to(road.pos(p.s))<.05,"merge")
	p.s = road.length-.01
	drive(p,1,1)
	check(p.valid and p.best==65 and p.completed==0,"out lap void")
