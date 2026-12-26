extends SceneTree
## Plays with real key and mouse events, to prove the controls work.  godot -s res://tests/keys.gd
var ok := 0
var bad := 0
func check(n: String, v: bool) -> void:
	print("KEYS ", "ok   " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func key(a: String, down: bool) -> void:
	var e: InputEvent = InputMap.action_get_events(a)[0].duplicate()
	e.pressed = down
	Input.parse_input_event(e)
func tap(a: String, t := .1) -> void:
	key(a, true)
	await create_timer(t).timeout
	key(a, false)
	await create_timer(.05).timeout
func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func run() -> void:
	await create_timer(2).timeout
	var G = root.get_node("Main")
	check("title shows", G.state == "title")
	G.hud.show_shop()
	await create_timer(.2).timeout
	G.hud.show_options("title")
	await create_timer(.2).timeout
	G.hud.show_title()
	await create_timer(.2).timeout
	for b in G.hud.page.find_children("*", "Button", true, false):
		if b.text == "Start a run": b.pressed.emit()
	await create_timer(1.2).timeout
	check("run starts", G.state == "play")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await create_timer(.1).timeout
	print("KEYS mouse captured: ", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var p = G.player
	var a: Vector3 = p.global_position
	await tap("fwd", .4)
	check("W walks", p.global_position.distance_to(a) > .8)
	var y: float = p.yaw
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(200, 0)
	m.screen_relative = Vector2(200, 0)
	Input.parse_input_event(m)
	await create_timer(.1).timeout
	check("mouse turns", absf(p.yaw - y) > .2)
	var n: int = p.ammo.Pistol
	await tap("fire")
	check("click fires once", p.ammo.Pistol == n - 1)
	await create_timer(.5).timeout
	await tap("reload")
	await create_timer(2.6).timeout
	check("R reloads", p.ammo.Pistol == p.cap("Pistol"))
	key("aim", true)
	await create_timer(.4).timeout
	check("right mouse aims", p.ads > .9)
	key("aim", false)
	key("jump", true)
	await create_timer(.15).timeout
	check("space jumps", p.global_position.y > .3)
	key("jump", false)
	await create_timer(1.0).timeout
	a = p.global_position
	await tap("dash")
	check("Q dashes", p.global_position.distance_to(a) > .8)
	await create_timer(.5).timeout
	await tap("melee")
	check("V punches", p.act.get("n", "") == "Melee")
	p.give("Shotgun")
	await create_timer(1.4).timeout
	check("new gun comes up", p.gun == "Shotgun")
	await create_timer(.6).timeout
	n = p.ammo.Shotgun
	for i in 2:
		await tap("fire")
		await create_timer(1.0).timeout
	check("shotgun fires", p.ammo.Shotgun == n - 2)
	await tap("reload")
	await create_timer(2.6).timeout
	check("shells load one by one", p.ammo.Shotgun == n)
	await tap("gun1")
	await create_timer(1.3).timeout
	check("1 swaps gun", p.gun == "Pistol")
	await tap("next")
	await create_timer(1.3).timeout
	check("wheel swaps gun", p.gun == "Shotgun")
	await tap("menu")
	check("Esc pauses", G.state == "pause" and paused)
	await create_timer(.2).timeout
	await tap("menu")
	check("Esc resumes", G.state == "play" and not paused)
	G.picks.append(0.0)
	G.wait = 0
	await create_timer(.4).timeout
	check("cards open", G.state == "choice")
	await tap("gun2")
	check("2 picks a card", G.state == "play" and G.have.size() == 1)
	print("KEYS %d ok, %d failed" % [ok, bad])
	quit()
