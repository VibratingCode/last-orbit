extends SceneTree
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func run() -> void:
	await create_timer(1).timeout
	var G = root.get_node("Main")
	G.begin(true)
	G.horde.rest = 9999
	var p = G.player
	p.guns.assign(["Pistol"])
	p.give("Spinner")
	await create_timer(1.5).timeout
	p.guns.assign(["Spinner"])
	var a = G.spawn("husk", G.level.rooms[0])
	a.set_physics_process(false)
	a.state = "move"
	a.model.visible = true
	a.global_position = p.global_position + Vector3(0, 0, -4)
	a.maxhp = 1e6
	a.hp = 1e6
	G.bot = true
	var n: int = p.ammo.Spinner
	for i in 5:
		await create_timer(.5).timeout
		print("SPIN after %.1fs: spin %.2f, %d rounds this half second" % [(i + 1) * .5, p.spin, n - p.ammo.Spinner])
		n = p.ammo.Spinner
	quit()
