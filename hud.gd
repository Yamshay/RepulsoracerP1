extends Control
const T = preload("res://setup.gd")
const dark = Color("081520ed")
const white = Color("f6fafb")
const gray = Color("a9c4d2")
const ice = Color("53f6ee")
const fire = Color("ff6333")
const amber = Color("ffbc51")
var game
var p
var road
var bold = SystemFont.new()
var regular = SystemFont.new()
var pit_route = PackedVector2Array()
var origin = Vector2.ZERO
var zoom = 1.
var route = PackedVector2Array()

func init(g):
	game = g
	p = g.p
	road = g.road
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for f in [regular,bold]:
		f.font_names = ["Bahnschrift","Arial"]
	bold.font_weight = 750
	route.clear()
	pit_route.clear()
	var bounds = Rect2(Vector2.ZERO,Vector2.ZERO)
	for i in 241: bounds = bounds.expand(road.point(i*road.length/240.))
	origin = bounds.get_center()
	zoom = minf(182./bounds.size.x,154./bounds.size.y)
	for i in 151:
		pit_route.append(_pit_map(road.pit_length*i/150.0))
	for i in 241:
		route.append(_map(road.length*i/240.0))

func _pit_map(d):
	var q = road.pit_pos(d)
	return (Vector2(q.x,q.z)-origin)*zoom

func _map(s):
	return (road.point(s)-origin)*zoom

func _text(x,y,txt,pt=20,col=white,align=0,heavy=true):
	var f = bold if heavy else regular
	var w = f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	draw_string(f,Vector2(round(x-w*align*0.5),y),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)

func _rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func _panel(x,y,w,h,c=dark):
	draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h-12),Vector2(x+w-12,y+h),Vector2(x,y+h)]),c)

func _time(t):
	if t<=0: return "--:--.---"
	var ms = int(t*1000)
	return "%02d:%02d.%03d" % [ms/60000,ms/1000%60,ms%1000]

func _draw():
	if game==null: return
	var w = size.x
	var h = size.y
	var mid = w/2
	var x = 36
	_panel(x,32,285,112)
	_rect(x,32,5,112,fire)
	_text(x+20,59,road.VENUES[road.id].to_upper(),17,white)
	_text(x+262,59,"LAP  %02d"%(p.completed+1),18,ice,2)
	_text(x+18,106,_time(p.lap_time),46)
	_text(x+21,132,"BEST   "+_time(p.best),17,gray)
	if not p.valid:
		_text(x+263,132,p.invalid_reason,16,amber,2)
	x = w-307
	_panel(x,32,271,89)
	_text(x+18,61,"BEAM",17,gray)
	_text(x+251,62,T.PROFILES[p.mode].name,22,ice,2)
	for j in 3:
		_rect(x+90+j*14,48,9,14,ice if j<=p.mode else Color("395360"))
	_text(x+18,96,"RACER",17,gray)
	_text(x+251,97,T.RACERS[game.racer].to_upper(),19,white,2)
	if game.show_fps:
		_panel(x+61,130,210,36)
		_text(x+254,155,("%d FPS    "%Engine.get_frames_per_second())+("75%   ECO" if game.low else "100%   2x"),17,gray,2)
	var idx = road.sector(p.s)
	var tint = road.COLORS[idx]
	_panel(36,150,285,38)
	_text(54,176,"S%d   %s"%[idx+1,road.NAMES[idx]],18,tint)
	_text(302,176,_time(maxf(0,p.lap_time-p.split_start)),18,white,2)
	var c = road.upcoming(p.s)
	var dist = road.distance_to_turn(p.s,c)
	var speed = roundi(sqrt(c.radius*56)*3.6/10)*10
	var entry = fposmod(road.pit_in-p.s,road.length)
	if not p.in_pit and entry<400:
		_panel(w-307,177,271,67)
		_text(w-289,204,"PIT ENTRY    /    %d M"%ceili(entry),19,amber)
		_text(w-289,230,"KEEP RIGHT   /   %d KM/H"%T.PIT_KMH,16,white)
	if p.in_pit:
		_panel(mid-183,32,366,77)
		_rect(mid-183,32,5,77,amber)
		_text(mid,63,"PIT LIMIT   %d   /   %03d KM/H"%[T.PIT_KMH,roundi(p.speed*3.6)],22,amber,1)
		_text(mid,91,"MANUAL    •    EXIT IN %d M"%ceili(road.pit_length-p.pit_distance),17,white,1)
	elif dist==0:
		var after = road.corners[c.id%road.corners.size()]
		var gap = road.distance_to_turn(p.s,after)
		if gap<180:
			_panel(mid-113,115,226,37)
			var direction = "R" if after.dir>0 else "L"
			_text(mid,141,"NEXT   %s   %d m    /    %d"%[direction,int(gap),roundi(sqrt(after.radius*56)*.36)*10],17,amber,1)
	if not p.in_pit and dist<430:
		var slow = p.speed>speed/3.6+2.5 and p.speed**2-(speed/3.6)**2>125*maxf(0,dist-26)
		var col = fire if slow else ice
		_panel(mid-144,32,288,77)
		_rect(mid-144,32,5,77,col)
		for j in 2:
			var v = Vector2(mid-111+18*j,70)
			draw_polyline(PackedVector2Array([v+Vector2(-9*c.dir,-16),v+Vector2(6*c.dir,0),v+Vector2(-9*c.dir,16)]),col,6,true)
		_text(mid-62,63,"T%02d   "%c.id+("%d m"%int(dist) if dist>0 else "TURN"),23)
		_text(mid-62,92,("BRAKE   " if slow else "AIM   ")+str(speed)+" KM/H",18,col)
	# Small north-up timing map.
	draw_set_transform(Vector2(133,h-139))
	draw_polyline(route,Color("0a1724d9"),11,true)
	for i in route.size()-1:
		draw_line(route[i],route[i+1],road.COLORS[road.sector(i*road.length/240)],4,true)
	draw_polyline(pit_route,amber if p.in_pit else gray,2,true)
	var start = _map(0)
	_rect(start.x-2,start.y-8,4,16,fire)
	var loc = _pit_map(p.pit_distance) if p.in_pit else _map(p.s)
	draw_circle(loc,9,dark)
	draw_circle(loc,6,ice)
	draw_set_transform(Vector2.ZERO)
	x = w-334
	var y = h-187
	_panel(x,y,298,151)
	_text(x+18,y+81,"%03d"%roundi(p.speed*3.6),84)
	_text(x+276,y+77,"KM/H",24,gray,2)
	for j in 36:
		_rect(x+19+j*7.28,y+92,5.3,6,(ice if j<29 else fire) if j<p.speed/T.MAX_SPEED*36 else Color("344857"))
	_text(x+19,y+129,"THR",15,ice)
	_text(x+154,y+129,"BRK",15,fire)
	for j in 2:
		var level = p.gas if j==0 else maxf(p.air,p.brake)
		_rect(x+58+136*j,y+120,84,7,Color("344857"))
		_rect(x+58+136*j,y+120,84*level,7,ice if j==0 else fire)
	_telemetry(w-334,h-431)
	var msg = ""
	if p.cut>0: msg = "IMPACT   /   THRUST LIMITED"
	elif p.heat>=T.HEAT_WARNING and p.pressure>=1: msg = "OVERHEAT   /   VENT NOW" if p.heat>=T.DAMAGE_THRESHOLD else "HEAT   /   BOOST OR VENT"
	elif p.vent: msg = "VENTING PRESSURE"
	elif p.boost: msg = "TURBO"
	elif p.wrong_way: msg = "WRONG WAY"
	elif p.in_pit and road.pit_length-p.pit_distance<95: msg = "MERGE LEFT   /   T02"
	elif p.in_pit and p.pit_distance<95: msg = "PIT BEND   /   RIGHT"
	elif p.runoff: msg = "RUNOFF"
	elif p.contact>0: msg = "WALL CONTACT"
	
	elif p.air>0.1: msg = "AIR BRAKE"
	elif p.report_time>0:
		msg = p.report+("   "+_time(p.last) if p.report in ["SESSION BEST","LAP COMPLETE"] else "")
	elif p.speed<2:
		msg = "RT   /   W     LAUNCH          •          ESC   /   START     CONTROLS"
	if msg!="":
		var wd = bold.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+46
		_panel(mid-wd/2,h-68,wd,46)
		_text(mid,h-38,msg,19,amber if p.cut>0 or p.air>0.1 or p.heat>=T.HEAT_WARNING else white,1)
	if p.shock>0:
		draw_rect(Rect2(0,0,w,h),Color(1,0.21,0.05,0.55*p.shock),false,26)
	if game.paused:
		_pause(mid,h/2)

func _pause(x,y):
	_rect(0,0,size.x,size.y,Color("07111cae"))
	_panel(x-370,y-307,740,614)
	_rect(x-370,y-307,740,5,fire)
	_text(x-330,y-242,"REPULSORACER P1",37)
	_text(x+330,y-243,"TEST  05",19,ice,2)
	var rows = [["Combined thrust","RT","W  /  Up"],["Brake","LT","S  /  Down"],["Steer","Left stick","A D  /  Left Right"],["Air brake","B","Space"],["Reset and repair","Y","R"],["Tighter / wider","LB / RB","Q / E"],["Turbo / vent (hold)","A / X","Shift / Ctrl"],["Beam tension","D-pad L / R","1    2    3"],["Racer   /   "+T.RACERS[game.racer],"D-pad up","Tab"],["Orbit / center","Right stick / R3","I J K L / C"],["Resume","Start","Esc / P"],["Main menu","View / Back","Home"]]
	for i in rows.size():
		var r = rows[i]
		var a = y-201+i*26
		_text(x-330,a,r[0],19,amber if i==8 else white)
		_text(x+91,a,r[1],19,ice,2)
		_text(x+330,a,r[2],19,gray,2)
	_rect(x-330,y+109,660,1,gray)
	_text(x-330,y+141,"F11   Fullscreen       F3   FPS       F4   "+("Eco" if game.low else "Native")+"       M   "+("Muted" if game.audio.mute else "Sound on"),19)
	_text(x-330,y+184,"Beam   "+T.PROFILES[p.mode].name+"      •      Last valid lap   "+_time(p.last),19,ice)
	_text(x-330,y+228,Input.get_joy_name(game.pad).left(44) if game.pad>=0 else "Keyboard    /    No controller detected",18,gray)
	for j in 4:
		_text(x-331+j*138,y+268,"S%d  %s"%[j+1,_time(p.sector_times[j])],15,road.COLORS[j])
	_text(x+330,y+268,"End   Quit",19,amber,2)

func _outline(points,col,width=1.6):
	draw_polyline(PackedVector2Array(points),col,width,true)

func _telemetry(x,y):
	draw_set_transform(Vector2(x,y))
	var brass = Color("efa54a")
	var mint = Color("72ffb4")
	var warn = p.heat>=T.HEAT_WARNING and p.pressure>=1.
	var hot = fire if warn else brass
	var hp = 1.-p.damage*.01
	var trace = mint if hp>.65 else (brass if hp>.32 else fire)
	_panel(0,0,298,236,Color("081520ef"))
	_text(18,25,"TWIN   /   0%d"%(game.racer+1),15,brass)
	_text(279,25,"SHARED HP   %d%%"%floori(100*hp),16,trace,2)
	_rect(16,35,266,1,Color("695035"))
	var middle = Vector2(149,121)
	for k in [-1,1]:
		var port = k<0
		var value = p.pressure if port else p.heat/T.DAMAGE_THRESHOLD
		var col = ice if port else hot
		var center = middle+Vector2(k*19,0)
		var angle = PI if port else 0.
		draw_arc(center,108,angle-.72,angle+.72,48,Color("86522e"),1.5,true)
		for j in 23:
			var a = angle+k*(-.65+j*.059)
			var axis = Vector2.from_angle(a)
			draw_line(center+axis*89,center+axis*103,col if j<roundi(23*value) else Color("324049"),4,true)
		var cx = 149+k*56
		var width = [17,21,15,19][game.racer]
		var pts = []
		for pt in [Vector2(-.7,0),Vector2(.7,0),Vector2(1,7),Vector2(1,54),Vector2(.76,63),Vector2(.76,92),Vector2(.94,96),Vector2(.94,112),Vector2(.67,121),Vector2(-.67,121),Vector2(-.94,112),Vector2(-.94,96),Vector2(-.76,92),Vector2(-.76,63),Vector2(-1,54),Vector2(-1,7),Vector2(-.7,0)]:
			pts.append(Vector2(cx+pt.x*width,58+pt.y))
		draw_colored_polygon(PackedVector2Array(pts),Color(trace,.085))
		_outline(pts,Color(trace,.21),5.)
		_outline(pts,trace,1.45)
		for j in [7,11,46,52,66,73,81,88,98,105,111]:
			var span = width*(.76 if j>60 and j<94 else .95)
			draw_line(Vector2(cx-span,58+j),Vector2(cx+span,58+j),trace,1.1)
		for j in [-1,1]:
			draw_rect(Rect2(cx+width*j*.56-2,75,4,23),trace,false,1.)
			if game.racer==2: _outline([Vector2(cx+j*14,95),Vector2(cx+j*27,128),Vector2(cx+j*14,125)],trace,1.)
			if game.racer==3: draw_rect(Rect2(cx+j*23-3,75,6,48),trace,false,1.3)
			if game.racer==1: _outline([Vector2(cx+j*22,80),Vector2(cx+j*30,92),Vector2(cx+j*30,103),Vector2(cx+j*22,99)],trace,1.)
		_rect(cx-3,74,6,26,Color(trace,.55))
		_text(43 if port else 255,200,"BOOST" if port else "HEAT",14,col,1)
		_text(43 if port else 255,222,"%d%%"%floori(value*100),17,col,1)
		draw_line(Vector2(cx-k*width,113),Vector2(149+k*29,113),brass,2)
	var moving = absf(p.vane-p.vane_target)>.00001
	var number = (floori(p.vane+.00001) if p.vane_target>p.vane else ceili(p.vane-.00001)) if moving else p.vane_target
	draw_arc(Vector2(149,113),30.,-.8*PI,.8*PI,42,Color(brass,.59),1.7,true)
	_text(149,72,"VANE",15,brass,1)
	_text(149,129,str(number+1),48,white,1)
	for i in 5:
		var d = absf(p.vane-i)
		var rect = Rect2(117+i*13,151,10,9)
		draw_rect(rect,Color("475463").lerp(ice,clampf(1.-d,0.,1.)))
		if moving and i==p.vane_target: draw_rect(rect.grow(1),amber,false,2)
	_text(149,182,"TO "+str(p.vane_target+1) if moving else "",16,amber,1)
	_text(149,213,("VENT" if warn else T.VANE_NAMES[number]),18,hot if warn else white,1)
	draw_set_transform(Vector2.ZERO)
