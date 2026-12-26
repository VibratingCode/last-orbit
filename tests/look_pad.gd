extends SceneTree
var G
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func snap(n: String) -> void:
	Pad.me.touched(0)
	await create_timer(.5).timeout
	Pad.me.touched(0)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://shots/pad_%s.png" % n)
func run() -> void:
	await create_timer(2).timeout
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	Pad.me.touched(0)
	G.hud.show_title()
	await snap("0")
	G.hud.show_options("title")
	await snap("1")
	Shop.tab = 0
	Shop.show(G.hud)
	G.hud.refocus(6)
	await snap("2")
	G.begin(false)
	G.picks = [0.0]
	G.choose()
	await snap("3")
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
