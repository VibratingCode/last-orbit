extends SceneTree
var G
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func snap(n: String) -> void:
	await create_timer(.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/shop_%s.png" % n))
func run() -> void:
	await create_timer(2.5).timeout
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	G.meta.salvage = 598
	G.meta.perks = {body = 2, barrel = 3, arms = 1, charm = 1}
	G.meta.kills = {Pistol = 82, Revolver = 31, Rifle = 640, RayGun = 160}
	G.meta.paint = {Pistol = 2, Revolver = 1, Rifle = 5, RayGun = 4}
	Shop.supply("drone")
	Shop.supply("magnet")
	Shop.sign_up("dark")
	for i in 4:
		Shop.tab = i
		Shop.show(G.hud)
		await snap(str(i))
	G.begin(true)
	G.player.set_physics_process(false)
	G.horde.rest = 999
	G.player.swap("Pistol")
	var c: Vector3 = G.level.rooms[0].center
	G.player.global_position = c + Vector3(0, 0, 5)
	G.player.yaw = 0
	for n in 4: 
		var a = G.spawn("husk", G.level.rooms[0])
		a.global_position = c + Vector3(n - 1.5, 0, -4)
		a.set_physics_process(false)
		a.model.visible = true
		a.state = "aim"
	await snap("run")
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
