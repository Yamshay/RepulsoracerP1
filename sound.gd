extends Node
# All voices are synthesised locally at start-up. Loop oscillators use integer
# frequencies so their phases match at the end of the one-second buffer.
enum { PORT, STARBOARD, CORE, TURBINE, WIND, BRAKE, VANE, SCRAPE, IMPACT, PASS, RELEASE }
const RATE = 32000
var voices = []
var limiter
var mute = false
var spool = 0.0
var previous_gas = 0.0
var gate = -1
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 616
	for j in 11:
		var clip = AudioStreamWAV.new()
		var pcm = PackedByteArray()
		pcm.resize(4*RATE)
		var low = 0.0
		var high = 0.0
		var slow = 0.0
		var pan = -.57 if j==PORT else (.57 if j==STARBOARD else 0.0)
		for i in RATE:
			var t = float(i)/RATE
			var a = t*TAU
			var white = rng.randf_range(-1,1)
			low = lerpf(low,white,.16)
			high = lerpf(high,white,.5)
			slow = lerpf(slow,white,.033)
			var v = 0.0
			match j:
				PORT,STARBOARD:
					var cycle = a*(46+j*2)+.17*sin((4+j)*a)
					var pulse = pow(.5+.5*cos((12+j)*a),3)
					v = .44*sin(cycle)+.26*sin(cycle*2+.52*sin(cycle))+.17*sin(cycle*3+.6)
					v = v*(.73+.27*pulse)+(.28+pulse*.46)*low
				CORE:
					v = tanh(1.24*(.59*sin(38*a+.33*sin(5*a))+.33*sin(76*a)+.52*low))
				TURBINE:
					v = .21*sin(a*236+.88*sin(19*a))+.14*sin(354*a)+.11*sin(710*a+.8*sin(13*a))+.48*low
				WIND:
					v = 1.8*slow+.52*low+.10*high
				BRAKE:
					v = .34*sin(192*a+2*sin(22*a))+.26*sin(98*a)+.88*low
				VANE:
					v = (.55*high+.45*low+.11*sin(a*603))*(.74+.26*sin(25*a))
				SCRAPE:
					v = (.81*white+.27*sin(775*a+5*sin(70*a)))*(.62+.38*sin(48*a))
				IMPACT:
					v = (1.8*low+1.2*sin(55*a+6*(1-exp(-t*65))))*exp(-8*t)+white*exp(-35*t)
				PASS:
					v = (1.22*low+.21*high+.16*sin(a*(245-145*t)))*exp(-((t-.19)*9)**2)
				RELEASE:
					v = (low*1.40+.22*sin(110*a+19*(1-exp(-t*26))))*exp(-7*t)
			var other = rng.randf_range(-1,1)*.047 if j in [WIND,VANE,PASS] else 0
			pcm.encode_s16(i*4,int(clampf(v*(1-pan)-other,-1,1)*31500))
			pcm.encode_s16(i*4+2,int(clampf(v*(1+pan)+other,-1,1)*31500))
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = RATE
		clip.stereo = true
		clip.data = pcm
		clip.loop_end = RATE
		if j<IMPACT:
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		var voice = AudioStreamPlayer.new()
		voice.stream = clip
		voice.volume_db = -80
		add_child(voice)
		voices.append(voice)
		if j<IMPACT: voice.play()
	limiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.2
	AudioServer.add_bus_effect(0,limiter)

func _exit_tree():
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==limiter:
			AudioServer.remove_bus_effect(0,i)
			break
	for voice in voices:
		voice.stop()
		voice.stream = null

func mix(p,paused,hit,dt,gates):
	if paused or mute:
		for voice in voices: voice.volume_db = -80
		return
	var speed = p.speed/preload("res://setup.gd").MAX_SPEED
	var gas = p.gas*(1-p.brake)*(1-.8*p.air)*(.16 if p.cut>0 else 1.)
	spool = lerpf(spool,gas,1-exp(-dt*6.2))
	var load_gain = .083+.14*gas+.062*spool
	var levels = [load_gain,load_gain,.10+.16*spool,.035+.14*spool+.045*speed,
		.40*speed*speed,.22*p.brake,.41*p.air,.32*p.contact,.57,.26*speed,.34]
	for j in levels.size():
		voices[j].volume_db = linear_to_db(maxf(.0001,levels[j]))
	for j in 2:
		voices[j].pitch_scale = .76+1.23*speed+.54*spool+p.bank*(j-.5)*.26
	voices[CORE].pitch_scale = .92+.55*speed+.27*spool
	voices[TURBINE].pitch_scale = .57+1.4*speed+.52*spool
	voices[WIND].pitch_scale = .6+.58*speed
	voices[BRAKE].pitch_scale = .62+1.18*speed
	voices[VANE].pitch_scale = .78+speed*.56
	voices[SCRAPE].pitch_scale = .76+speed*.50
	if hit: voices[IMPACT].play()
	if previous_gas>.58 and gas<=.58 and speed>.18: voices[RELEASE].play()
	previous_gas = gas
	for idx in gates.size():
		var gap = fposmod(gates[idx]-p.s,p.road.length)
		if gap<.19*p.speed and idx!=gate and speed>.21:
			voices[PASS].play()
			gate = idx
