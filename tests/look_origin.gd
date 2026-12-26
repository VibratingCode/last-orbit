extends SceneTree
func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func red() -> int: # red pixels where the stray spot shows
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image().get_region(Rect2i(230, 610, 100, 100))
	var n := 0
	for x in 100: for y in 100: if im.get_pixel(x, y).r > .5: n += 1
	return n
func run() -> void:
	AudioServer.set_bus_mute(0, true)
	await create_timer(2.5).timeout
	var G = root.get_node("Main")
	var at: Vector3 = G.level.rooms[0].center + Vector3(.3, -1.1, -4.2)
	for k in ["flare", "burst", "tracer", "ring", "mark", "bolt", "light"]:
		var l := []
		match k:
			"flare": Fx.flare(at, Color.RED, .1, .2)
			"burst": Fx.burst(at, Vector3.DOWN, Color.RED, 4, .1)
			"tracer": Fx.tracer(at, at + Vector3(.4, 0, 0), Color.RED, .01, .2)
			"ring": Fx.ring(at, Color.RED, .2, .2)
			"mark": Fx.mark(at, Vector3.UP)
			"light": Fx.light(at, Color.RED, 1, 1, .2)
			"bolt":
				var b := Bolt.fire(at, Vector3.DOWN * .01, 0, Color.RED, .2)
				b.set_physics_process(false)
		for i in 8:
			l.append(await red())
			await process_frame
		print("ORIGIN ", k, " ", l)
		await create_timer(.7).timeout
	quit()
