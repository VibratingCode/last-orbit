extends SceneTree
var G
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func snap(n: String, t := .5) -> void:
	await create_timer(t).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/sk_%s.png" % n)
func go(l: Array) -> void:
	G.begin(true)
	G.horde.rest = 999
	G.horde.skills.points = 20
	for k in l: G.horde.skills.learn(k)
	G.horde.skills.points = 2
	G.horde.skills.gain(13)
	G.player.set_physics_process(false)
	var c: Vector3 = G.level.rooms[0].center
	G.player.global_position = c + Vector3(0, 0, 4)
	G.player.yaw = 0
	for n in 5:
		var a = G.spawn("husk", G.level.rooms[0])
		a.set_physics_process(false)
		a.global_position = c + Vector3(n - 2, 0, -3.5 - n % 2)
		a.model.visible = true
		a.state = "aim"
		a.hp = 9999
		a.maxhp = 9999
	G.hud.msg_t = 0
	await create_timer(.4).timeout
func run() -> void:
	await create_timer(2).timeout
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	await go(["phase", "mark", "spread", "hole", "steady"])
	G.open_skills()
	await snap("tree")
	G.resume()
	G.horde.skills.fire_ult()
	await snap("hole", 1.4)
	await go(["drone", "clock", "twin", "sentry"])
	G.horde.skills.fire_ult()
	await snap("sentry", 1.6)
	await go(["static_", "wire", "cap", "tempest"])
	G.horde.skills.fire_ult()
	await create_timer(1.0).timeout
	for a in G.horde.skills.near(G.player.eye(), 18, 3): G.horde.skills.arc(a.chest() + Vector3.UP * 2, a, 1)
	await snap("storm", .03)
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
