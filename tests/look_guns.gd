extends SceneTree
var G
var p
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func shot() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func run() -> void:
	await create_timer(2).timeout
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	seed(4)
	G.begin(true)
	G.horde.rest = 9999
	p = G.player
	p.global_position = G.level.rooms[0].center + Vector3(0, .05, 3)
	p.set_physics_process(false)
	p.yaw = 0
	p.torch.visible = true
	G.hud.msg_t = 0
	var sheet: Image
	var i := 0
	for k in Player.GUNS:
		p.guns.assign([k])
		p.ammo[k] = p.cap(k)
		p.spare[k] = 10
		p.gun = k
		p.dress(k)
		for n in Player.ORDER: p.nodes[n].visible = n == p.base(k)
		p.play("Idle", 1, 0)
		p.ap.advance(.5)
		G.hud.msg_t = 0
		p.ads = 0
		await process_frame
		await process_frame
		if i % 25 == 0: sheet = Image.create(1920, 1080, false, Image.FORMAT_RGB8)
		var im: Image = await shot()
		im = im.get_region(Rect2i(500, 380, 1100, 520))
		im.convert(Image.FORMAT_RGB8)
		im.resize(384, 216, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, 384, 216), Vector2i(i % 5 * 384, i / 5 % 5 * 216))
		i += 1
		if i % 25 == 0: sheet.save_png("res://shots/guns_%d.png" % (i / 25))
	sheet = Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	i = 0
	for k in ["Wasp", "Potato", "Thumper", "Faithful", "Spinner", "Smart", "Lullaby", "Goodbye", "Twin"]: # down the sights
		if not Player.GUNS.has(k): k = "Broom"
		p.guns.assign([k])
		p.gun = k
		p.ammo[k] = p.cap(k)
		p.spare[k] = 10
		p.dress(k)
		for n in Player.ORDER: p.nodes[n].visible = n == p.base(k)
		p.play("Idle", 1, 0)
		p.ap.advance(.5)
		p.ads = 1
		await create_timer(.35).timeout
		var im: Image = await shot()
		im.convert(Image.FORMAT_RGB8)
		im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
		i += 1
	sheet.save_png("res://shots/guns_ads.png")
	G.title()
	G.meta.kills = {Wasp = 80, Railroad = 30, Boomerang = 700, Pistol = 30}
	Shop.tab = 3
	Shop.chosen = "Railroad"
	Shop.show(G.hud)
	await create_timer(.5).timeout
	(await shot()).save_png("res://shots/guns_shop.png")
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
