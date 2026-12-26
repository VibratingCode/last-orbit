extends SceneTree
## Pictures of the new things. Two sheets.
var sheet := Image.create(1920, 2160, false, Image.FORMAT_RGB8)
var n := 0
var G
var P
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func wait(t: float) -> void: await create_timer(t).timeout
func snap() -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(n % 2 * 960, n / 2 * 540))
	n += 1
func done(f: String) -> void:
	sheet.save_png("res://shots/%s.png" % f)
	n = 0
func face(at: Vector3, from: Vector3, up := 0.0) -> void:
	P.global_position = from
	var v := at - (from + Vector3.UP * 1.62)
	P.yaw = atan2(-v.x, -v.z)
	P.pitch = atan2(v.y, Vector2(v.x, v.z).length()) + up
	P.rotation.y = P.yaw
func calm() -> void:
	for r in G.level.rooms: r.state = 2
	G.picks.clear()
	P.st.hpmax = 1e5
	P.hp = 1e5
func run() -> void:
	AudioServer.set_bus_mute(0, true)
	await wait(1)
	G = root.get_node("Main")
	G.hud.show_modes()
	await wait(.3)
	await snap()
	seed(4)
	G.begin("run")
	P = G.player
	calm()
	P.set_physics_process(false)
	var pod = G.things.filter(func(o): return o.kind == "pod")[0]
	var side: Vector3 = G.level.random_near(pod.pos + Vector3(0, 0, .1), 3.2)
	face(pod.pos + Vector3.UP * 1.2, side)
	await wait(.6)
	await snap()
	Input.action_press("map")
	await wait(.2)
	await snap()
	Input.action_release("map")
	G.missions.use(pod)
	for k in ["gunner", "engineer"]:
		var x := Crew.make(k)
		G.stage.add_child(x)
		x.global_position = G.level.random_near(pod.pos, 3)
		x.free_()
	await wait(1.2)
	var mid := Vector3.ZERO
	for c in G.crew: mid += c.global_position / 3
	var from: Vector3 = G.level.random_near(mid, 3.6)
	face(mid + Vector3.UP * 1.0, from)
	await wait(.15)
	await snap()
	P.set_physics_process(true)
	P.give("Salamander")
	await wait(1.6)
	P.set_physics_process(false)
	var room = null
	for r in G.level.rooms: if r.type == "boss": room = r
	face(room.center + Vector3(0, .9, -3), room.center + Vector3(0, 0, 8))
	await wait(.4)
	await snap()
	for i in 3:
		var a = G.spawn("husk" if i else "scout", room)
		a.maxhp = 1e5
		a.hp = 1e5
		a.global_position = room.center + Vector3((i - 1) * 1.3, 0, -1 + i % 2)
	await wait(1)
	for a in G.aliens: a.set_physics_process(false)
	for i in 260:
		P.cool -= 1 / 200.0
		P.fire()
		await process_frame
	P.fire()
	await snap()
	face(room.center + Vector3(2, .3, -4), room.center + Vector3(0, 0, 4))
	for i in 200:
		P.cool -= 1 / 200.0
		P.fire()
		await process_frame
	await snap()
	await wait(.5)
	await snap()
	sheet.save_png("res://shots/modes_1.png")
	quit()
	return
	G.missions.add("nests")
	G.targets[0].global_position = room.center + Vector3(1, 0, 3)
	face(room.center + Vector3(1, .5, 3), room.center + Vector3(1, 0, 6))
	for a in G.aliens: a.queue_free()
	G.aliens.clear()
	await wait(3)
	await snap()
	G.missions.list.clear()
	for k in ["breakers", "uplink", "fuel"]: G.missions.add(k)
	for k in ["breaker", "uplink", "socket"].slice(1):
		var o = G.things.filter(func(q): return q.kind == k)[0]
		face(o.pos + Vector3.UP * 1.6, o.pos + o.node.basis.z * 2.6)
		await wait(.4)
		await snap()
	for i in [0, 1]:
		G.begin("cure")
		G.deck = i * 3
		G.make_deck()
		P = G.player
		calm()
		P.set_physics_process(false)
		var o = G.things.filter(func(q): return q.kind == ("sample" if i == 0 else "pot"))[0]
		face(o.pos + Vector3.UP * 1.1, o.pos + Vector3(.3, 0, 2.4))
		if i == 0:
			G.flu.next = .5
		await wait(.75)
		await snap()
	var v = G.spawn("virus", G.level.room_at(P.global_position))
	G.boss = v
	v.global_position = G.level.room_at(P.global_position).center + Vector3(0, 0, -3)
	P.global_position += Vector3(0, 0, 1)
	P.pitch = .02
	await wait(2.0)
	await snap()
	await done("modes_2")
	G.title()
	await wait(.6)
	await snap()
	G.boop()
	G.boop()
	G.boop()
	await wait(.12)
	await snap()
	await wait(1)
	await snap()
	print("LOOK nose ", G.hud.nose)
	sheet.save_png("res://shots/modes_3.png")
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
