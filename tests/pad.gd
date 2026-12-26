extends SceneTree
## Plays with simulated controller events.  godot --headless -s res://tests/pad.gd
var ok := 0
var bad := 0
var G
func check(n: String, v: bool) -> void:
	print("PAD ", "ok   " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func wait(t: float) -> void: await create_timer(t).timeout
func press(b: int, t := .06) -> void:
	for d in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = d
		e.pressure = float(d)
		Input.parse_input_event(e)
		await wait(t)
func axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await wait(.03)
func focus() -> String:
	var f = root.gui_get_focus_owner()
	return f.text if f is Button else str(f)
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func run() -> void:
	await wait(1.5)
	G = root.get_node("Main")
	G.meta.salvage = 1000
	check("keyboard first", not Pad.me.on)
	await press(JOY_BUTTON_DPAD_DOWN)
	check("first press lights the main button", Pad.me.on and focus() == "Start a run")
	await press(JOY_BUTTON_DPAD_DOWN)
	check("d-pad moves down", focus().begins_with("More ways"))
	await axis(JOY_AXIS_LEFT_Y, 1)
	await axis(JOY_AXIS_LEFT_Y, 0)
	check("left stick moves down", focus().begins_with("Workshop"))
	await press(JOY_BUTTON_A)
	await wait(.5)
	check("A opens the Workshop", G.hud.shop)
	await press(JOY_BUTTON_RIGHT_SHOULDER)
	check("RB changes tab", Shop.tab == 1 and focus() == "Supplies")
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	await wait(.5)
	check("A packs a supply and keeps its place", G.meta.temp.size() == 1 and root.gui_get_focus_owner() != null and focus() == "")
	await press(JOY_BUTTON_A)
	check("A again puts it back", G.meta.temp.is_empty())
	await press(JOY_BUTTON_B)
	check("B goes back", not G.hud.shop and G.hud.foot != null and G.hud.foot.text.contains("RT fire"))
	G.hud.show_options("title")
	await wait(.6)
	var f = root.gui_get_focus_owner()
	G.hud.refocus(0)
	var was: float = G.opt.sens
	await press(JOY_BUTTON_DPAD_RIGHT)
	check("sliders move", G.opt.sens > was)
	await press(JOY_BUTTON_B)
	await wait(.6)
	await press(JOY_BUTTON_A)
	await wait(1.2)
	check("A starts a run", G.state == "play")
	var p = G.player
	var at: Vector3 = p.global_position
	await axis(JOY_AXIS_LEFT_Y, -1)
	await wait(.4)
	var v: float = Vector2(p.velocity.x, p.velocity.z).length()
	check("left stick walks", p.global_position.distance_to(at) > .5)
	await press(JOY_BUTTON_LEFT_STICK)
	await wait(.3)
	check("stick click sprints", Vector2(p.velocity.x, p.velocity.z).length() > v * 1.2)
	await axis(JOY_AXIS_LEFT_Y, -.45)
	await wait(.3)
	await axis(JOY_AXIS_LEFT_Y, 0)
	await wait(.2)
	check("letting go stops the sprint", not Pad.me.sprint)
	var y: float = p.yaw
	Pad.me.stick_test = Vector2(.4, 0)
	await wait(.3)
	var slow := absf(p.yaw - y)
	y = p.yaw
	Pad.me.stick_test = Vector2(1, 0)
	await wait(.3)
	var fast := absf(p.yaw - y)
	Pad.me.stick_test = Vector2.ZERO
	check("right stick turns, gently then fast (%.2f, %.2f)" % [slow, fast], slow > .01 and fast > slow * 4)
	var n: int = p.ammo.Pistol
	await axis(JOY_AXIS_TRIGGER_RIGHT, 1)
	await wait(.5)
	await axis(JOY_AXIS_TRIGGER_RIGHT, 0)
	check("right trigger fires one shot a pull", p.ammo.Pistol == n - 1)
	await press(JOY_BUTTON_X)
	check("X reloads", p.act.get("n", "") == "Reload")
	await wait(2.6)
	await axis(JOY_AXIS_TRIGGER_LEFT, 1)
	await wait(.4)
	check("left trigger aims", p.ads > .9)
	await axis(JOY_AXIS_TRIGGER_LEFT, 0)
	await press(JOY_BUTTON_A, .03)
	check("A jumps", p.velocity.y > 1)
	await wait(1)
	await press(JOY_BUTTON_B, .03)
	check("B dashes", p.dash_cd > .5)
	await press(JOY_BUTTON_RIGHT_SHOULDER, .03)
	check("RB punches", p.act.get("n", "") == "Melee")
	p.give("Revolver")
	await wait(2)
	await press(JOY_BUTTON_Y)
	await wait(1.5)
	check("Y swaps gun", p.gun == "Pistol")
	var tl: bool = p.torch.visible
	await press(JOY_BUTTON_DPAD_UP)
	check("d-pad up is the torch", p.torch.visible != tl)
	G.horde.points = 5000
	var w = null
	for o in G.things: if o.kind == "perk": w = o
	p.global_position = Vector3(w.pos.x, .05, w.pos.z) + w.node.basis.z * .9
	await wait(.1)
	p.ammo.Pistol = 3
	G.here = null
	await press(JOY_BUTTON_X)
	check("X buys when something is in front of you", G.horde.owned.has(w.what))
	await press(JOY_BUTTON_X)
	check("and reloads when it is not for sale", p.act.get("n", "") in ["Reload", "EmptyReload"] or G.state != "play")
	if G.state != "play": G.take(G.offer[0])
	var m := InputEventMouseMotion.new()
	m.relative = Vector2(5, 0)
	Input.parse_input_event(m)
	await wait(.05)
	check("trackpad mouse moves keep controller prompts", Pad.me.on)
	G.here = G.level.rooms[0]
	await press(JOY_BUTTON_START)
	check("Start pauses", G.state == "pause")
	await wait(.5)
	await press(JOY_BUTTON_B)
	check("B resumes without a dash", G.state == "play")
	G.picks = [0.0]
	G.wait = 0
	G.choose()
	await press(JOY_BUTTON_A)
	check("mashing A does not pick a card by accident", G.state == "choice")
	await wait(.5)
	await press(JOY_BUTTON_DPAD_RIGHT)
	var had: int = G.have.size()
	await press(JOY_BUTTON_A)
	check("d-pad and A pick a card", G.state == "play" and G.have.values().size() >= had)
	var a = G.spawn("husk", G.level.rooms[0])
	await wait(1)
	a.set_physics_process(false)
	a.global_position = p.global_position + Vector3(0, 0, -5)
	p.yaw = .05
	p.pitch = -.05
	Pad.me.touched(0)
	var o1: Vector2 = Pad.me._assist(Vector2(.01, 0), .008, p, 1.0, true)
	check("aim assist slows over a target, if in sight", o1.x < .0099 or not G.wall(p.eye(), a.chest()).is_empty())
	var k := InputEventKey.new()
	k.physical_keycode = KEY_W
	k.pressed = true
	Input.parse_input_event(k)
	await wait(.05)
	check("a key brings keyboard prompts back", not Pad.me.on)
	DirAccess.remove_absolute("user://test_only.cfg")
	print("PAD %d ok, %d failed" % [ok, bad])
	quit()
