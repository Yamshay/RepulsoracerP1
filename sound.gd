extends Node
# All voices are synthesised locally at start-up. Loop oscillators use integer
# frequencies so their phases match at the end of the one-second buffer.
const T = preload("res://setup.gd")
enum { PORT, STARBOARD, CORE, TURBINE, WIND, BRAKE, VANE, SCRAPE, SERVO, BOOST, BLEED, EDGE, SCREAM, GROWL, ROTOR, CHOIR, SPOOL_UP, HARMONIC, IMPACT, PASS, RELEASE, SHIFT, IGNITION }
const RATE = 32000
var voices = []
var limiter
var mute = false
var spool = 0.0
var selector = 2
var burning = false
var previous_gas = 0.0
var gate = -1
var racer = 0
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 616
	for j in IGNITION+1:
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
					var cycle = (41+j*2)*a+.22*sin(a*(6+j))+.085*sin(a*13)
					var pulse = pow(.5+.5*cos((14+j)*a),3)
					var motor = .62*sin(cycle)+.36*sin(2*cycle+.5*sin(cycle))+.22*sin(3*cycle+.7)+.11*sin(6*cycle)
					var grit = (.53*low+1.1*slow)*(.5+.7*pulse)
					v = tanh(1.65*(motor*(.58+.35*pulse)+grit))
				CORE:
					v = tanh(1.62*(.7*sin(46*a+.27*sin(a*7))+.28*sin(92*a)+.21*sin(139*a)+1.2*slow))
				TURBINE:
					v = .21*sin(a*236+.88*sin(19*a))+.14*sin(354*a)+.11*sin(710*a+.8*sin(13*a))+.48*low
				WIND:
					v = 1.8*slow+.52*low+.10*high
				BRAKE:
					v = .28*sin(126*a+1.6*sin(12*a))+.22*sin(63*a)+(.76+.28*sin(16*a))*low
				VANE:
					v = (.55*high+.45*low+.11*sin(a*603))*(.74+.26*sin(25*a))
				SCRAPE:
					v = (.81*white+.27*sin(775*a+5*sin(70*a)))*(.62+.38*sin(48*a))
				SERVO:
					v = (.48*sin(330*a+.4*sin(18*a))+.26*sin(667*a)+.32*high)*(.65+.35*sin(24*a))
				BOOST:
					v = tanh(1.5*(.62*sin(67*a+.4*sin(7*a))+.86*low+1.28*slow+.22*high+.18*sin(411*a)))
				BLEED:
					v = (.83*high+.31*white+.14*sin(950*a))*(.78+.22*cos(9*a))
				EDGE:
					v = (.74*low+.21*sin(71*a))*(.55+.45*cos(15*a))
				SCREAM:
					# Five firing pulses per cycle, detuned sidebands and an intake rasp.
					var theta = a*67+.052*sin(11*a)
					v = tanh(.44*sin(2*theta)+.55*sin(5*theta)+.32*sin(10*theta+.35*sin(a*23))+.17*sin(15*theta)+.42*low)
				GROWL:
					var theta = a*37+.32*sin(7*a)
					v = tanh(1.85*(sin(theta)+.52*sin(2*theta)+.29*sin(3*theta+.7)+1.2*slow+.75*low)*(.66+.34*sin(12*a)))
				ROTOR:
					var theta = a*89+.75*sin(a*12)
					v = tanh((.8*sin(theta)+.53*sin(3*theta)+.28*sin(4*theta)+.86*low)*(.59+.38*sin(22*a)))
				CHOIR:
					v = .48*sin(a*177+.51*sin(a*9))+.29*sin(264*a)+.21*sin(355*a)+.11*sin(533*a)+.55*slow
				SPOOL_UP:
					v = .39*sin(239*a+.68*sin(23*a))+.29*sin(360*a)+.81*high
				HARMONIC:
					v = .45*sin(294*a+.29*sin(14*a))+.33*sin(441*a)+.13*sin(883*a)+.76*low
				SHIFT:
					# Valve latch, a short compression sweep and a quieter return.
					v = (1.6*high+.84*sin(105*a+13*(1.-exp(-45*t))))*exp(-t*22)
					v += .84*sin(73*a+3*sin(27*t))*exp(-t*14)
					v += (.94*low+.42*sin(a*(460.-615.*t)))*exp(-t*7)
					v += (high+.52*sin(167*a))*exp(-absf(t-.173)*98.)
				IGNITION:
					v = (sin(48*a-8.*exp(-28*t))+2.2*slow+1.32*low)*exp(-t*5)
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

func restart():
	for i in range(IMPACT,voices.size()): voices[i].stop()
	spool = 0.
	selector = 2
	gate = -1
	previous_gas = 0.
	burning = false

func mix(p,paused,hit,dt,gates):
	if paused or mute:
		for voice in voices: voice.volume_db = -80
		return
	var speed = minf(1.15,p.speed/T.MAX_SPEED)
	var gas = p.gas*(1-p.brake)*(1-.8*p.air)*(.16 if p.cut>0 else 1.)
	spool = lerpf(spool,gas,1-exp(-dt*6.2))
	var travel = p.vane_target-p.vane
	var compression = (4.-p.vane)*.25*speed*(1.-gas)
	var load_gain = .074+T.AUDIO_LOAD*gas+.062*spool
	var lit = p.plume
	var pitch = .78+.106*p.vane
	var voice_rate = [.53, .83, .69, .58][racer]+speed*[1.68,.68,1.25,1.09][racer]+spool*.48
	load_gain *= [.74,1.,.8,.64][racer]
	var body = (.056+spool*.29+speed*.082+.082*lit)*[1.,1.13,1.,.93][racer]
	var levels = [load_gain,load_gain,.11+.22*spool+.15*compression+.07*lit,.03+.12*spool+.09*compression,
		T.AUDIO_WIND*speed*speed,T.AUDIO_BRAKE*p.brake,T.AUDIO_AIR*p.air,.32*p.contact,
		T.AUDIO_SERVO if absf(travel)>.001 else 0.,T.AUDIO_BOOST*lit,
		T.AUDIO_VENT if p.vent else 0.,speed*(.35 if p.runoff else (.15 if p.curb else 0.)),
		0.,0.,0.,0.,.24*smoothstep(.02,.5,p.spool)*(1.-.73*lit),.27*smoothstep(.43,1.,p.spool),
		.57,.26*speed,.34,.68,.31]
	levels[SCREAM+racer] = body
	levels[CORE] *= [ .77,1.19,.95,.71 ][racer]*(1.19-.08*p.vane)
	levels[TURBINE] *= .60+.21*p.vane
	voices[SCREAM+racer].pitch_scale = voice_rate*pitch
	voices[SPOOL_UP].pitch_scale = .62+2.06*p.spool
	voices[HARMONIC].pitch_scale = .90+.38*lit+.24*speed
	for j in levels.size():
		voices[j].volume_db = linear_to_db(maxf(.0001,levels[j]))
	for j in 2:
		voices[j].pitch_scale = (.85+.63*speed+.36*spool+.22*lit+p.bank*(j-.5)*.26)*pitch*[1.28,.77,1.09,.93][racer]
	voices[CORE].pitch_scale = .86+.28*speed+.21*spool+.31*compression+.14*p.brake
	voices[TURBINE].pitch_scale = (.57+1.4*speed+.52*spool)*pitch
	voices[WIND].pitch_scale = .6+.58*speed
	voices[BRAKE].pitch_scale = .62+1.18*speed
	voices[VANE].pitch_scale = .78+speed*.56
	voices[SCRAPE].pitch_scale = .76+speed*.50
	voices[SERVO].pitch_scale = .64+.19*p.vane
	voices[BOOST].pitch_scale = .71+.38*speed+.43*lit
	voices[BLEED].pitch_scale = .72+.6*p.pressure
	voices[EDGE].pitch_scale = .65+speed
	if p.vane_target!=selector:
		voices[SHIFT].pitch_scale = .62+.195*p.vane_target
		voices[SHIFT].play()
		selector = p.vane_target
	if p.boost and not burning: voices[IGNITION].play()
	burning = p.boost
	if hit: voices[IMPACT].play()
	if previous_gas>.58 and gas<=.58 and speed>.18: voices[RELEASE].play()
	previous_gas = gas
	if p.in_pit: return
	for idx in gates.size():
		var gap = fposmod(gates[idx]-p.s,p.road.length)
		if gap<.19*p.speed and idx!=gate and speed>.21:
			voices[PASS].play()
			gate = idx
