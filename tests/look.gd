extends SceneTree
## Stands in front of each new thing and takes a picture.
var G
var dir := "res://shots/horde"
func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(dir + "/" + n + ".png"))
func face(o, back := 2.6, side := .5) -> void:
	var z: Vector3 = o.node.basis.z
	G.player.global_position = Vector3(o.pos.x, 0, o.pos.z) + z * back + o.node.basis.x * side
	var v: Vector3 = o.pos - G.player.global_position
	G.player.yaw = atan2(-v.x, -v.z)
	G.player.pitch = -.02
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	await create_timer(3).timeout
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	await snap("title")
	G.bot = true
	G.begin(true)
	G.bot = false
	var H = G.horde
	H.rest = 999
	H.points = 60000
	await create_timer(1.5).timeout
	for o in G.things: if o.kind == "door":
		var r = o.room
		G.player.global_position = o.pos + Vector3(r.center.x - o.pos.x, 0, r.center.z - o.pos.z).normalized() * -1.7
		var v: Vector3 = o.pos - G.player.global_position
		G.player.yaw = atan2(-v.x, -v.z)
		await create_timer(.3).timeout
		await snap("door")
		break
	for o in G.things.duplicate(): if o.kind == "door" and o.room.state == 0: H.use(o)
	for o in G.things.duplicate():
		if o.kind == "power": 
			face(o)
			await create_timer(.4).timeout
			await snap("power")
			H.use(o)
	for o in G.things.duplicate():
		if o.kind in ["perk", "over", "wall", "box"]:
			face(o, 2.0 if o.kind != "over" else 2.9)
			if o.kind == "box":
				G.use()
				await create_timer(4.2).timeout
			await create_timer(.35).timeout
			await snap(o.kind + "_" + o.what)
			if o.kind in ["perk", "over"]: H.use(o)
	await create_timer(1.6).timeout
	var c: Vector3 = G.level.rooms[0].center
	G.player.global_position = c + Vector3(0, 0, 5)
	G.player.yaw = 0
	var i := 0
	for k in Horde.DROPS:
		H.put_drop(c + Vector3((i - 2) * 1.3, 0, 1.0), k)
		i += 1
	await create_timer(.3).timeout
	await snap("drops")
	for o in G.things.duplicate(): if o.kind == "drop": o.t = .01
	G.god = true
	H.timer.double = 20.0
	H.timer.insta = 14.0
	H.round_ = 7
	H.fighting = true
	H.gap = 9999
	G.player.st.armor = 1.0
	for n in 14:
		var a = G.spawn("husk", G.level.rooms[0])
		a.global_position = c + Vector3((n % 5 - 2) * 1.5, 0, -4 + n / 5 * 1.3)
		a.safe = a.global_position
	await create_timer(1.25).timeout
	await snap("horde1")
	await create_timer(.5).timeout
	await snap("horde2")
	await create_timer(.7).timeout
	await snap("claw")
	var t := Time.get_ticks_usec()
	var worst := 0
	var n := 0
	var was := t
	while Time.get_ticks_usec() - t < 4000000:
		await process_frame
		n += 1
		worst = maxi(worst, Time.get_ticks_usec() - was)
		was = Time.get_ticks_usec()
	print("LOOK fps with 14 husks %.0f, slowest frame %.1f ms" % [n / 4.0, worst / 1000.0])
	G.player.st.armor = 0
	G.player.st.second = 0
	G.god = false
	G.player.hurt(9999, c)
	await create_timer(3.2, true, false, true).timeout
	await snap("dead")
	quit()
