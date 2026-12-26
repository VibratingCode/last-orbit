extends SceneTree
## The special things guns do. godot --headless --fixed-fps 60 -s res://tests/tricks.gd
var ok := 0
var bad := 0
var G
var p
var c: Vector3
func check(n: String, v: bool) -> void:
	print("TRICK %s %s" % ["ok  " if v else "FAIL", n])
	if v: ok += 1
	else: bad += 1
func wait(t: float) -> void: await create_timer(t).timeout
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func grey(z: float, hp := 100000.0, x := 0.0) -> Alien:
	var a = G.spawn("husk", G.level.rooms[0])
	a.set_physics_process(false)
	a.state = "move"
	a.model.visible = true
	a.global_position = c + Vector3(x, 0, z)
	a.maxhp = hp
	a.hp = hp
	return a
func arm(k: String) -> void:
	for a in G.aliens.duplicate(): a.queue_free()
	G.aliens.clear()
	p.st = Player.basic()
	p.st.spread = 0.0
	p.guns.assign(["Pistol"])
	p.gun = "Pistol"
	p.act = {}
	p.give(k)
	for t in 100:
		if p.gun == k and p.act.is_empty(): break
		await wait(.05)
	p.global_position = c + Vector3(0, .05, 4.5)
	p.velocity = Vector3.ZERO
	p.yaw = 0
	p.pitch = -.09
	p.recoil = Vector2.ZERO
	p.ads = 1
	p.cool = 0
	await physics_frame
func run() -> void:
	await wait(1)
	G = root.get_node("Main")
	G.begin(true)
	G.horde.rest = 9999
	p = G.player
	c = G.level.rooms[0].center
	await arm("Railroad")
	var l := [grey(1), grey(-.5), grey(-2)]
	await wait(.1)
	p.fire()
	await wait(.2)
	check("Railroad goes through three in a line", l.all(func(a): return a.hp < 100000))
	await arm("ComeHere")
	var a = grey(-2)
	await wait(.1)
	var z: float = a.global_position.z
	for i in 60:
		p.fire()
		p.recoil = Vector2.ZERO
		await physics_frame
	check("Come Here drags (%.1f m)" % (a.global_position.z - z), a.global_position.z > z + 1)
	await arm("Paperweight")
	a = grey(1)
	await wait(.1)
	z = a.global_position.z
	p.fire()
	await wait(.1)
	check("Paperweight shoves (%.1f m)" % (z - a.global_position.z), a.global_position.z < z - .4)
	await arm("Grudge")
	a = grey(1, 5)
	await wait(.1)
	var pw: float = p.power()
	p.fire()
	await wait(.1)
	check("Grudge grows on a kill", p.power() > pw * 1.03)
	await arm("Lucky")
	a = grey(1)
	await wait(.1)
	p.ammo.Lucky = 2
	p.fire()
	await wait(.3)
	var one: float = 100000 - a.hp
	p.recoil = Vector2.ZERO
	p.fire()
	await wait(.1)
	check("Lucky Seven's last round (%.0f then %.0f)" % [one, 100000 - a.hp - one], 100000 - a.hp - one > one * 3)
	await arm("LittleVoid")
	a = grey(0)
	await wait(.1)
	p.fire()
	await wait(.7)
	check("Little Void opens a hole", G.stage.get_children().any(func(n): return n is Hole))
	await wait(2.5)
	check("and it closes", not G.stage.get_children().any(func(n): return n is Hole))
	await arm("Boomerang")
	a = grey(0)
	await wait(.1)
	p.fire()
	await wait(.35)
	var out_: float = a.hp
	await wait(1.6)
	check("Second Thoughts hits again coming back", out_ < 100000 and a.hp < out_)
	await arm("Grave")
	a = grey(1, 5)
	var b = grey(.2, 100000, 1.2)
	await wait(.1)
	p.fire()
	await wait(.2)
	check("Gravedigger's kill blows up", b.hp < 100000)
	await arm("Metronome")
	var n: int = p.ammo.Metronome
	p.fire()
	await wait(.4)
	check("Metronome fires three per pull", p.ammo.Metronome == n - 3)
	await arm("Spinner")
	n = p.ammo.Spinner
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Input.action_press("fire")
	await wait(1)
	var first: int = n - p.ammo.Spinner
	await wait(1)
	var second: int = n - p.ammo.Spinner - first
	Input.action_release("fire")
	print("TRICK      spin %.2f, first second %d rounds, next second %d" % [p.spin, first, second])
	if second == 0: # no captured mouse when headless: turn the barrels by hand
		for i in 60:
			p.spin = 1
			p.fire()
			await physics_frame
		second = n - p.ammo.Spinner - first
		print("TRICK      by hand, spun up: %d rounds in half a second or so" % second)
	check("Spin Doctor gets going", second > maxi(first, 8))
	print("TRICKS %d ok, %d failed" % [ok, bad])
	quit()
