extends SceneTree
# Instantiate every selection through the actual menu and simulate flight.
var failed = 0
func _initialize(): call_deferred("run")

func tap(g,code):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	g._input(e)

func run():
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	for i in 3:
		for j in 4:
			tap(g,KEY_ENTER)
			tap(g,KEY_DOWN)
			if i!=g.road.id: tap(g,KEY_RIGHT)
			tap(g,KEY_DOWN)
			if j!=g.racer: tap(g,KEY_RIGHT)
			tap(g,KEY_UP)
			tap(g,KEY_UP)
			tap(g,KEY_ENTER)
			var p = g.p
			for frame in 180:
				p.step(1./120.,1.,0.,0.,0.)
				g._process(1./120.)
			var ok = g.road.id==i and g.racer==j and g.pod.model==j and g.world.track==g.road and g.audio.racer==j
			ok = ok and p.speed>44 and p.s>10 and not g.menu.visible and g.hud.p==p and g.hud.route.size()==241
			if not ok: failed += 1
			print(g.road.VENUES[i]," / ",g.T.RACERS[j]," ",ok)
			await process_frame
			tap(g,KEY_ESCAPE)
			tap(g,KEY_HOME)
			await process_frame
	g.queue_free()
	await create_timer(.4).timeout
	print("Matrix failures ",failed)
	quit(failed)
