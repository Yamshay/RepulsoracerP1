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
var route = PackedVector2Array()

func init(g):
	game = g
	p = g.p
	road = g.road
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for f in [regular,bold]:
		f.font_names = ["Bahnschrift","Arial"]
	bold.font_weight = 750
	for i in 241:
		route.append(_map(road.length*i/240.0))

func _map(s):
	return (road.point(s)-Vector2(-70,585))*0.109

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
	_text(x+20,59,"MERIDIAN",18,white)
	_text(x+262,59,"LAP  %02d"%(p.completed+1),18,ice,2)
	_text(x+18,106,_time(p.lap_time),46)
	_text(x+21,132,"BEST   "+_time(p.best),17,gray)
	if not p.valid:
		_text(x+263,132,"RESET",16,amber,2)
	x = w-307
	_panel(x,32,271,89)
	_text(x+18,61,"BEAM",17,gray)
	_text(x+251,62,T.PROFILES[p.mode].name,22,ice,2)
	for j in 3:
		_rect(x+90+j*14,48,9,14,ice if j<=p.mode else Color("395360"))
	_text(x+18,96,"HULL",17,gray)
	_text(x+251,97,"%d%%"%int(100-ceil(p.damage)),20,white if p.damage==0 else amber,2)
	for j in 12:
		_rect(x+90+j*8,85,6,11,(ice if p.damage==0 else amber) if j<(100-p.damage)*0.12 else Color("395360"))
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
	if dist==0:
		var after = road.corners[c.id%road.corners.size()]
		var gap = road.distance_to_turn(p.s,after)
		if gap<180:
			_panel(mid-113,115,226,37)
			var direction = "R" if after.dir>0 else "L"
			_text(mid,141,"NEXT   %s   %d m    /    %d"%[direction,int(gap),roundi(sqrt(after.radius*56)*.36)*10],17,amber,1)
	if dist<430:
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
	var start = _map(0)
	_rect(start.x-2,start.y-8,4,16,fire)
	var loc = _map(p.s)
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
	var msg = ""
	if p.cut>0: msg = "IMPACT   /   THRUST LIMITED"
	elif p.contact>0: msg = "WALL CONTACT"
	elif p.air>0.1: msg = "AIR BRAKE"
	elif p.report_time>0:
		msg = p.report+("   "+_time(p.last) if p.report in ["SESSION BEST","LAP COMPLETE"] else "")
	elif p.speed<2:
		msg = "RT   /   W     LAUNCH          •          ESC   /   START     CONTROLS"
	if msg!="":
		var wd = bold.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+46
		_panel(mid-wd/2,h-68,wd,46)
		_text(mid,h-38,msg,19,amber if p.cut>0 or p.air>0.1 else white,1)
	if p.shock>0:
		draw_rect(Rect2(0,0,w,h),Color(1,0.21,0.05,0.55*p.shock),false,26)
	if game.paused:
		_pause(mid,h/2)

func _pause(x,y):
	_rect(0,0,size.x,size.y,Color("07111cae"))
	_panel(x-370,y-307,740,614)
	_rect(x-370,y-307,740,5,fire)
	_text(x-330,y-242,"REPULSORACER P1",37)
	_text(x+330,y-243,"TEST  02",19,ice,2)
	var rows = [["Combined thrust","RT","W  /  Up"],["Brake","LT","S  /  Down"],["Steer","Left stick","A D  /  Left Right"],["Air brake","B","Space"],["Reset and repair","Y","R"],["Beam tension","LB  /  RB","1    2    3"],["Resume","Start","Esc  /  P"]]
	for i in rows.size():
		var r = rows[i]
		var a = y-181+i*42
		_text(x-330,a,r[0],22,white)
		_text(x+45,a,r[1],21,ice,2)
		_text(x+330,a,r[2],21,gray,2)
	_rect(x-330,y+100,660,1,gray)
	_text(x-330,y+141,"F11   Fullscreen       F3   FPS       F4   "+("Eco" if game.low else "Native")+"       M   "+("Muted" if game.audio.mute else "Sound on"),19)
	_text(x-330,y+184,"Beam   "+T.PROFILES[p.mode].name+"      •      Last valid lap   "+_time(p.last),19,ice)
	_text(x-330,y+228,Input.get_joy_name(game.pad).left(44) if game.pad>=0 else "Keyboard    /    No controller detected",18,gray)
	for j in 4:
		_text(x-331+j*138,y+268,"S%d  %s"%[j+1,_time(p.sector_times[j])],15,road.COLORS[j])
	_text(x+330,y+268,"Q   Quit",19,amber,2)
