extends SceneTree
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func run() -> void:
	await create_timer(2).timeout
	var G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	seed(9)
	G.begin(true)
	G.horde.rest = 9999
	G.horde.points = 5000
	var p = G.player
	p.give("Goodbye")
	await create_timer(1.5).timeout
	var i := 0
	for o in G.things:
		if o.kind == "wall" and not o.what in Player.ORDER and i < 2:
			i += 1
			var n: Vector3 = o.node.global_basis.z
			p.global_position = Vector3(o.node.global_position.x, .05, o.node.global_position.z) + n * 1.7
			p.velocity = Vector3.ZERO
			p.yaw = atan2(n.x, n.z)
			p.pitch = -.05
			await create_timer(.6).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://shots/deal_%d.png" % i)
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
