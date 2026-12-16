extends Control
const T = preload("res://setup.gd")
const PAPER = Color("eaf5fa")
const MUTED = Color("93acbd")
const AQUA = Color("65f5e0")
const RED = Color("ff714e")
const INK = Color("05121e")
var game
var page = 0
var row = 0
var normal = SystemFont.new()
var bold = SystemFont.new()
var title = SystemFont.new()
var screens = [
	["Testing","Pilot’s Journey","Single Race","Time Trial","Settings","Quit"],
	["Start session","Circuit","Racer","Back"],
	["Render quality","Fullscreen","Sound","Orbit speed","Auto return","Show FPS","Beam tension","Back"]
]
func init(g):
	game = g
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for face in [normal,bold,title]: face.font_names = ["Bahnschrift","Arial"]
	bold.font_weight = 740
	title.font_weight = 850
	title.font_italic = true

func _text(x,y,txt,pt,c=PAPER,face=null,right=false):
	var f = face if face else bold
	var w = f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x if right else 0.
	draw_string(f,Vector2(round(x-w),round(y)),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)

func _rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func _bounds(i):
	return Rect2(66,252+i*65,488,56)

func _enabled(i):
	return page!=0 or i not in [1,2,3]

func _adjust(dir):
	if page==1:
		if row==1: game.choose_track(posmod(game.road.id+dir,3))
		if row==2: game.choose_racer(posmod(game.racer+dir,4))
	elif page==2:
		match row:
			0: game._quality()
			1: game._screen()
			2: game.audio.mute = not game.audio.mute
			3: game.orbit_rate = posmod(game.orbit_rate+dir,3)
			4: game.auto_return = not game.auto_return
			5: game.show_fps = not game.show_fps
			6: game.p.mode = posmod(game.p.mode+dir,3)

func _back():
	row = 4 if page==2 else 0
	page = 0

func _choose(dir=1):
	if page==0:
		match row:
			0,4:
				page = 1 if row==0 else 2
				row = 0
			5: game._quit()
	elif row==screens[page].size()-1: _back()
	elif page==1 and row==0: game.start_test()
	else: _adjust(dir)

func handle(e):
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		for i in screens[page].size():
			if _bounds(i).has_point(e.position) and _enabled(i):
				row = i
				if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
					_choose(-1 if e.position.x<340 else 1)
				break
		return true
	if not e.is_pressed() or e.is_echo(): return true
	var key = e.keycode if e is InputEventKey else -1
	var btn = e.button_index if e is InputEventJoypadButton else -1
	if key in [KEY_F11,KEY_F3,KEY_F4,KEY_M]: return false
	if key==KEY_ESCAPE or btn==JOY_BUTTON_B: _back()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or btn in [JOY_BUTTON_A,JOY_BUTTON_START]: _choose()
	elif key==KEY_LEFT or btn==JOY_BUTTON_DPAD_LEFT: _adjust(-1)
	elif key==KEY_RIGHT or btn==JOY_BUTTON_DPAD_RIGHT: _adjust(1)
	else:
		var step = 0
		if key==KEY_DOWN or btn==JOY_BUTTON_DPAD_DOWN: step = 1
		if key==KEY_UP or btn==JOY_BUTTON_DPAD_UP: step = -1
		if step:
			row = posmod(row+step,screens[page].size())
			while not _enabled(row): row = posmod(row+step,screens[page].size())
	return true

func _value(i):
	if page==1:
		return ["",game.road.VENUES[game.road.id],T.RACERS[game.racer],""][i]
	if page==2:
		return ["Eco" if game.low else "Native", "On" if game.fullscreen else "Off","Muted" if game.audio.mute else "On",["Slow","Normal","Fast"][game.orbit_rate],"On" if game.auto_return else "Off","On" if game.show_fps else "Off",T.PROFILES[game.p.mode].name,""][i]
	return ""

func _draw():
	var h = size.y
	var w = size.x
	_rect(0,0,588,h,Color("05121ef7"))
	for i in 160:
		_rect(588+i*2,0,2,h,Color(INK,.76*pow(1.-i/160.,3)))
		_rect(588,h-i*1.6-1.6,w-588,1.7,Color(INK,.97*pow(1.-i/160.,1.8)))
	for i in 3:
		var x = 68+16*i
		draw_colored_polygon(PackedVector2Array([Vector2(x,69),Vector2(x+11,69),Vector2(x+22,46),Vector2(x+11,46)]),RED if i==0 else AQUA)
	_text(143,65,"P R O T O T Y P E     /     0 5",16,MUTED)
	_text(63,141,"REPULSORACER",55,PAPER,title)
	_text(490,141,"P1",55,RED,title)
	_rect(66,174,487,1,Color("294055"))
	_text(66,218,["MAIN MENU","TESTING    /    FREE DRIVE","SETTINGS"][page],19,AQUA)
	for i in screens[page].size():
		var b = _bounds(i)
		var y = b.position.y
		var sel = row==i
		var col = INK if sel else (PAPER if _enabled(i) else Color("5a7080"))
		draw_rect(b,AQUA if sel else Color("102332" if _enabled(i) else "091925"))
		_text(87,y+37,screens[page][i],24,col)
		var value = _value(i)
		if value!="":
			_text(302,y+36,"‹",29,col)
			_text(497,y+36,value,20,INK if sel else AQUA,bold,true)
			_text(522,y+36,"›",29,col)
		elif not _enabled(i): _text(531,y+35,"LOCKED",15,col,bold,true)
		elif sel: _text(529,y+37,"›",32,col,bold,true)
	var road = game.road
	if page==1:
		_text(68,565,road.VENUES[road.id].to_upper(),22)
		_text(68,598,"%.2f KM    /    4 SECTORS"%(road.length/1000.),17,MUTED)
		_text(68,648,["Urban twilight","High desert","Polar offshore"][road.id],19,AQUA,normal)
		_text(68,678,["Linked esses","Long sweepers","Technical inlets"][road.id],19,PAPER,normal)
		var route = game.hud.route
		for i in route.size()-1:
			draw_line(Vector2(431,625)+route[i]*1.16,Vector2(431,625)+route[i+1]*1.16,road.COLORS[road.sector(i*road.length/240.)],3.5,true)
		draw_circle(Vector2(431,625)+route[0]*1.16,5,RED)
	_rect(66,h-93,487,1,Color("294055"))
	_text(67,h-54,"D-pad / Arrows     A / Enter   Select     B / Esc   Back",17,MUTED,normal)
	_text(w-56,h-122,"0%d    /    04      +      %s"%[game.racer+1,road.VENUES[road.id].to_upper()],18,AQUA,bold,true)
	_text(w-55,h-56,T.RACERS[game.racer].to_upper(),56,PAPER,title,true)
