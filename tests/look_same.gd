extends SceneTree
## The same frozen views, for comparing before and after. -- --out=name
var G
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func run() -> void:
	var out := "x"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	await create_timer(1.5).timeout
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	root.scaling_3d_scale = 1.687
	seed(77)
	G.begin(true)
	G.horde.rest = 9999
	var p = G.player
	seed(3)
	for i in 3:
		var a = G.spawn(["scout", "heavy", "husk"][i], G.level.rooms[0])
		a.set_physics_process(false)
		a.state = "move"
	await create_timer(1.5).timeout
	p.set_physics_process(false)
	p.set_process(false)
	for a in G.aliens: a.ap.pause()
	p.ap.pause()
	p.ap.seek(0, true)
	p.pitch = 0
	G.hud.visible = false
	p.holder.transform = Transform3D(Basis(), Vector3(0, .012, 0))
	for i in 3:
		var a = G.aliens[i]
		a.global_position = G.level.rooms[0].center + Vector3(i * 1.3 - 1.3, 0, -1.5)
		a.model.visible = true
		a.rotation.y = 0
	p.global_position = G.level.rooms[0].center + Vector3(0, 0, 2.5)
	p.cam.position = Vector3(0, 1.62, 0)
	p.cam.fov = 78
	for i in 3:
		p.cam.rotation = Vector3.ZERO
		p.rotation = Vector3(0, [0, 1.9, 3.6][i], 0)
		p.dress(["Pistol", "Pistol", "RayGun"][i])
		for n in Player.ORDER: p.nodes[n].visible = n == ["Pistol", "Pistol", "RayGun"][i]
		p.ap.play(["Pistol", "Pistol", "RayGun"][i] + "_Idle", 0)
		p.ap.seek(0, true)
		p.ap.pause()
		await create_timer(.7).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://shots" % [out, i])
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
