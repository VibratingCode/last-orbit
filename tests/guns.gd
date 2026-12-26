extends SceneTree
## Fires every gun at a line of greys. -- --part=0..3 splits the work.  godot --headless --fixed-fps 60 -s res://tests/guns.gd
var ok := 0
var bad := 0
var G
var p
func check(n: String, v: bool) -> void:
	if not v: print("GUN FAIL ", n)
	if v: ok += 1
	else: bad += 1
func wait(t: float) -> void: await create_timer(t).timeout
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func grey(at: Vector3) -> Alien:
	var a = G.spawn("husk", G.level.rooms[0])
	a.set_physics_process(false)
	a.state = "move"
	a.model.visible = true
	a.global_position = at
	a.maxhp = 100000.0
	a.hp = 100000.0
	return a
func run() -> void:
	var part := 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = int(a.substr(7))
	await wait(1)
	G = root.get_node("Main")
	seed(5)
	G.begin(true)
	G.horde.rest = 9999
	p = G.player
	var all: Array = Player.GUNS.keys()
	if part == 0:
		check("76 guns", all.size() == 76)
		var names := {}
		for k in all: names[Player.GUNS[k].name] = 1
		check("no two share a name", names.size() == 76)
	var c: Vector3 = G.level.rooms[0].center
	for o in G.things: if o.kind == "wall" and part == 0: check("wall " + o.what, o.cost > 0)
	for i in all.size():
		if i % 4 != part: continue
		var k: String = all[i]
		var g: Dictionary = Player.GUNS[k]
		for a in G.aliens.duplicate():
			a.queue_free()
		G.aliens.clear()
		p.set_physics_process(true)
		p.global_position = c + Vector3(0, .05, 4.5)
		p.velocity = Vector3.ZERO
		p.yaw = 0
		p.pitch = -.09
		p.st = Player.basic()
		p.st.slots = 2
		p.guns.assign(["Pistol"])
		p.gun = "Pistol"
		p.act = {}
		p.give(k)
		for t in 200:
			if p.gun == k and p.act.is_empty(): break
			await wait(.05)
		check(k + " comes out", p.gun == k and p.nodes[g.base].visible)
		check(k + " parts", g.parts.is_empty() or p.nodes[g.base].get_node_or_null("Extra") != null)
		var l := [grey(c + Vector3(0, 0, -.5)), grey(c + Vector3(.5, 0, -2.2)), grey(c + Vector3(-.7, 0, -2.6))]
		await wait(.1)
		var full: int = p.ammo[k]
		var hold: float = 0.0
		var pulls := 0
		p.hp = 50
		var was_hp := 50.0
		var t0: float = G.stats.time
		while G.stats.time - t0 < 3.0 and p.ammo[k] > 0: # hold or click for three seconds
			p.pitch = -.09
			p.fire()
			await physics_frame
			p.recoil = Vector2.ZERO
		var fired: int = full - p.ammo[k]
		var took: float = maxf(G.stats.time - t0, .3)
		await wait(1.6 if g.has("bolt") or g.has("meteor") else .5)
		var d0: float = 100000.0 - l[0].hp
		var rest: float = 200000.0 - l[1].hp - l[2].hp
		check("%s uses ammo (%d)" % [k, fired], fired > 0)
		check("%s hurts greys (%.0f)" % [k, d0 + rest], d0 + rest > 30)
		if g.has("slow"): check(k + " slows", l.any(func(a): return a.slow > 0) or d0 > 0)
		if g.has("chain") or g.has("hop") or g.has("chill") or g.has("blast"): check("%s reaches others (%.0f)" % [k, rest], rest > 0 or l[1].slow > 0)
		if g.has("mark"): check(k + " marks", l.any(func(a): return a.marked > 0))
		p.ammo[k] = 0
		p.spare[k] = maxi(p.spare[k], 60)
		p.cool = 0
		p.act = {}
		p.reload()
		var r0: float = G.stats.time
		while (p.ammo[k] < p.cap(k) or not p.act.is_empty()) and G.stats.time - r0 < 12: await physics_frame
		check("%s reloads (%d of %d)" % [k, p.ammo[k], p.cap(k)], p.ammo[k] == p.cap(k) or p.spare[k] == 0)
		p.pack(k)
		check(k + " overcharges", p.title(k) != g.name)
		print("GUNS %-12s t%d  %4.0f dps on one, %4.0f on two behind, %3d rounds in %.1fs, reload %.1fs" % [k, g.tier, d0 / took, rest / took, fired, took, G.stats.time - r0])
	print("GUN part %d: %d ok, %d failed" % [part, ok, bad])
	quit()
