extends SceneTree
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
var n := 0
func snap() -> void:
	await RenderingServer.frame_post_draw
	n += 1
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i((n - 1) % 2 * 960, (n - 1) / 2 * 540))
var sheet := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
func run() -> void:
	await create_timer(.35).timeout
	var G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	await snap()
	await create_timer(1).timeout
	G.hud.show_options("title")
	await create_timer(.3).timeout
	await snap()
	G.begin(true)
	G.horde.rest = 9999
	var p = G.player
	p.guns.assign(["Rifle"])
	p.ammo.Rifle = 5
	p.spare.Rifle = 20
	p.gun = "Rifle"
	p.show_gun("Rifle")
	await create_timer(1).timeout
	p.set_physics_process(false)
	p.ads = 1
	await create_timer(.5).timeout
	await snap()
	p.ads = 0
	await create_timer(.4).timeout
	var Q: Vector3 = p.eye() + p.look() * 4
	Fx.boom(Q, 2, Color(1, .5, .2))
	Fx.zap(Q + Vector3(-2, 0, 0), Q + Vector3(2, 0, 0), Color(.5, .7, 1), .03)
	Fx.tracer(Q + Vector3(-2, -.6, 0), Q + Vector3(2, -.6, 0), Color(1, .4, .3), .03, .5)
	await process_frame
	await process_frame
	await create_timer(.03).timeout
	await snap()
	sheet.save_png("res://shots/perf_look.png")
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
