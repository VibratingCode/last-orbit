extends SceneTree
func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func run() -> void:
	AudioServer.set_bus_mute(0, true)
	for i in 6:
		for k in ([2, 6, 12, 20, 30, 400][i]): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/t%s_%d.png" % ["res://shots", OS.get_cmdline_user_args()[0], i])
	quit()
