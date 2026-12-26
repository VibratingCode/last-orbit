extends SceneTree
## Clean pictures for the README.
var G
var P
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	DirAccess.make_dir_recursive_absolute("res://shots/readme")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func wait(t: float) -> void: await create_timer(t).timeout
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg("res://shots/readme/%s.jpg" % n, .9)
func face(at: Vector3, from: Vector3) -> void:
	P.global_position = from
	var v := at - (from + Vector3.UP * 1.62)
	P.yaw = atan2(-v.x, -v.z)
	P.pitch = atan2(v.y, Vector2(v.x, v.z).length())
	P.rotation.y = P.yaw
func quiet() -> void:
	for r in G.level.rooms: r.state = 2
	G.picks.clear()
	G.hud.msg_t = 0
	G.missions.toast_t = 0
func run() -> void:
	AudioServer.set_bus_mute(0, true)
	await wait(1.2)
	G = root.get_node("Main")
	await snap("title")
	seed(4)
	G.begin("run")
	P = G.player
	quiet()
	P.give("Salamander")
	await wait(1.6)
	P.set_physics_process(false)
	var pod = G.things.filter(func(o): return o.kind == "pod")[0]
	var room = null
	for r in G.level.rooms: if r.type == "boss": room = r
	face(pod.pos + Vector3.UP * 1.2, G.level.random_near(pod.pos + Vector3(0, 0, .1), 3.4))
	await wait(.5)
	await snap("crew")
	face(room.center + Vector3(1.4, .8, -2), room.center + Vector3(-1, 0, 5.5))
	for i in 5:
		var a = G.spawn(["husk", "scout", "heavy", "husk", "stalker"][i], room)
		a.maxhp = 1e5
		a.hp = 1e5
		a.global_position = room.center + Vector3((i - 2) * 1.5, 0, -2 + i % 2)
	await wait(1.1)
	for a in G.aliens: a.set_physics_process(false)
	for i in 160:
		P.cool -= 1 / 200.0
		P.fire()
		await process_frame
	G.hud.nums.clear()
	await snap("salamander")
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
