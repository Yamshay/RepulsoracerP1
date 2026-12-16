extends SceneTree
# Measure actual stereo PCM after Godot's mixer and limiter.
var failures = 0
var probe
var sound
var p

func _initialize():
	call_deferred("run")

func run():
	var road = preload("res://circuit.gd").new()
	p = preload("res://flight.gd").new(road)
	sound = preload("res://sound.gd").new()
	root.add_child(sound)
	probe = AudioEffectCapture.new()
	probe.buffer_length = 1.5
	AudioServer.add_bus_effect(0,probe)
	await sample("Idle")
	p.gas = 1
	p.speed = 162
	for id in 4:
		sound.racer = id
		await sample("Thrust "+str(id))
	p.gas = 0
	p.brake = 1
	await sample("Brake")
	p.air = 1
	p.brake = 0
	await sample("Air brake")
	p.air = 0
	p.boost = true
	p.spool = .45
	p.plume = .425
	await sample("Spool")
	p.spool = 1.
	p.plume = 1.
	await sample("Turbo")
	p.boost = false
	p.spool = 0.
	p.plume = 0.
	p.vent = true
	await sample("Vent")
	p.vent = false
	p.vane_target = 0
	await sample("Vanes")
	p.vane_target = 2
	p.runoff = true
	await sample("Runoff")
	p.runoff = false
	p.contact = 1
	await sample("Scrape")
	p.contact = 0
	await sample("Impact")
	await sample("Pause")
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	sound.queue_free()
	await create_timer(.35).timeout
	print("Audio failures ",failures)
	quit(failures)

func sample(label):
	sound.mix(p,label=="Pause",false,.4,[])
	await create_timer(.15).timeout
	probe.clear_buffer()
	if label=="Impact": sound.mix(p,false,true,.1,[])
	await create_timer(.28).timeout
	var buf = probe.get_buffer(probe.get_frames_available())
	var peak = 0.0
	var energy = 0.0
	var diff = 0.0
	for pair in buf:
		peak = maxf(peak,maxf(absf(pair.x),absf(pair.y)))
		energy += pair.length_squared()*.5
		diff += absf(pair.x-pair.y)
	var rms = sqrt(energy/maxi(1,buf.size()))
	print(label," frames ",buf.size()," peak ",snapped(peak,.001)," rms ",snapped(rms,.0001))
	if buf.size()<1024 or peak>=1 or (label=="Pause" and rms>.001) or (label!="Pause" and (rms<.005 or diff<1)):
		failures += 1
