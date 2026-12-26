extends SceneTree
## Everything added with the bigger floors.  godot --headless --fixed-fps 60 -s res://tests/modes.gd -- --part=0..3
var ok := 0
var bad := 0
var G
var P
func check(n: String, v: bool) -> void:
	print("MODE ", "ok   " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func wait(t: float) -> void: await create_timer(t).timeout
func go(m: String, deck := 0) -> void:
	paused = false
	G.begin(m)
	if deck:
		G.deck = deck
		G.make_deck()
	G.picks.clear()
	P = G.player
	P.hp = 1e6
	P.st.hpmax = 1e6
	await wait(.1)
func all(k: String) -> Array: return G.things.filter(func(o): return o.kind == k)
func use(o) -> void: G.missions.use(o)
func calm() -> void: # every room safe and empty
	for r in G.level.rooms: r.state = 2
	for a in G.aliens.duplicate(): a.queue_free()
	G.aliens.clear()
	G.waves = []
	G.picks.clear()
	paused = false
	G.state = "play"
func slay() -> void: for a in G.aliens.duplicate(): if a.alive() and a.state != "spawn": a.hurt(1e7, a.chest(), Vector3.FORWARD, false)
func job(k: String) -> Dictionary:
	G.missions.list.clear()
	calm()
	check("%s can be placed" % k, G.missions.add(k))
	return G.missions.list[0] if G.missions.list else {}
func run() -> void:
	await wait(1)
	G = root.get_node("Main")
	var part := 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = int(a.substr(7))
	await [floors, jobs, crews, modes][part].call()
	print("MODES part %d: %d ok, %d failed" % [part, ok, bad])
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
func floors() -> void:
	var old := Level.new()
	root.add_child(old)
	old.build(0, 5)
	var t := 0.0
	var tiles := 0
	var n := 0
	var worst := 0.0
	for m in ["run", "cure", "evac", "rush", "guns", "outbreak", "deep"]:
		var fine := true
		for i in 5:
			var t0 := Time.get_ticks_usec()
			G.mode = m
			await go(m, i if m in ["run", "deep"] else (mini(i, 3) if m == "cure" else 0))
			var L = G.level
			if m == "run":
				tiles += L.floors.size()
				n += 1
			for r in L.rooms:
				if not L.reach(L.rooms[0].center, r.center) and m != "outbreak":
					fine = false
					print("  cut off room ", r.id, " ", r.type)
			for o in G.things: if m != "outbreak" and o.kind not in ["door"] and not L.reach(L.rooms[0].center, o.pos):
				fine = false
				print("  cannot reach ", o.kind, " ", o.what)
			for x in G.targets: if not L.reach(L.rooms[0].center, x.global_position): fine = false
		check("%s: 5 floors, everything reachable" % m, fine)
	print("MODE average floor %.0f tiles, was %d" % [tiles / float(n), old.floors.size()])
	check("floors are at least 3 times the size", tiles / n > old.floors.size() * 3)
	await go("run")
	check("3 jobs on a floor", G.missions.list.size() == 3 and G.missions.list[0].k == "rescue")
	check("first armoury has the flamethrower", all("gun").any(func(o): return o.what == "Salamander"))
	await go("outbreak")
	check("Outbreak sells the flamethrower", all("wall").any(func(o): return o.what == "Salamander"))
func jobs() -> void:
	await go("run")
	var pts: int = G.horde.points
	var m := job("breakers")
	for o in all("breaker"): use(o)
	check("breakers: 3 of 3", m.done and all("breaker").is_empty())
	check("a job pays", G.horde.points >= pts + 300)
	m = job("discs")
	for o in all("disc"):
		P.global_position = o.pos
		await wait(.1)
	check("recorders picked up by walking over them", m.done)
	m = job("fuel")
	check("socket wants the cell first", not G.missions.can(all("socket")[0]))
	use(all("fuel")[0])
	use(all("socket")[0])
	check("fuel cell fitted", m.done and not G.missions.carry)
	m = job("nests")
	check("three nests", G.targets.size() == 3)
	for x in G.targets.duplicate():
		P.global_position = x.global_position + Vector3(0, 0, 0)
		var h: Dictionary = G.trace(x.chest() + Vector3(0, 3, 0), x.chest(), .02, [])
		if h and h.who == x: x.hurt(9999, x.chest(), Vector3.UP, false)
	check("nests can be shot", m.done and G.targets.is_empty())
	m = job("sharp")
	for i in 6:
		var a = G.spawn("husk", G.level.rooms[0])
		await wait(1)
		a.hurt(9999, a.head(), Vector3.FORWARD, true)
	check("six headshots", m.done)
	m = job("uplink")
	P.global_position = all("uplink")[0].pos
	use(all("uplink")[0])
	for i in 24:
		await wait(1)
		G.state = "play"
		paused = false
		slay()
	check("uplink held", m.done)
	await go("run")
	G.missions.list.clear()
	m = {}
	check("bounty can be placed", G.missions.add("bounty"))
	m = G.missions.list[0]
	var r = G.missions.prey_room
	P.global_position = r.center
	await wait(1.5)
	var w = G.aliens.filter(func(a): return a.has_meta("wanted"))
	check("the wanted grey turns up", w.size() == 1)
	if w: w[0].hurt(1e7, w[0].chest(), Vector3.FORWARD, false)
	check("bounty paid", m.done)
	G.missions.list.clear()
	G.missions.add("sweep")
	m = G.missions.list[0]
	for i in 16:
		await wait(.7)
		slay()
		if r.state == 2: break
	check("quick sweep", r.state == 2 and m.done)
	# the flamethrower
	await go("run")
	calm()
	P.give("Salamander")
	await wait(1.2)
	P.set_physics_process(false)
	var c: Vector3 = G.level.rooms[0].center
	P.global_position = c + Vector3(0, 0, 4)
	P.yaw = 0
	P.pitch = -.12
	P.rotation.y = 0
	await wait(.2)
	var a = G.spawn("heavy", G.level.rooms[0])
	var b = G.spawn("heavy", G.level.rooms[0])
	await wait(1)
	for q in [[a, Vector3(0, 0, -1)], [b, Vector3(3.6, 0, 3.6)]]:
		q[0].set_physics_process(false)
		q[0].hp = 1e6
		q[0].maxhp = 1e6
		q[0].global_position = c + q[1]
	await wait(.1)
	var am: int = P.ammo.Salamander
	for i in 90:
		P.cool -= 1 / 60.0
		P.fire()
		await process_frame
	check("flames hurt what is in front (%.0f)" % (1e6 - a.hp), a.hp < 1e6 - 100 and a.burn > 0)
	check("flames miss what is beside you", b.hp == 1e6)
	check("fuel burns down (%d)" % (am - P.ammo.Salamander), P.ammo.Salamander < am - 20)
	check("the floor keeps burning", Blaze.all.size() > 0)
	check("flame effect and roar running", P.jet.emitting and P.roar.playing)
	await wait(1.2)
	check("they stop when you let go", not P.jet.emitting and not P.roar.playing)
	await wait(5)
	check("fires go out", Blaze.all.is_empty())
func crews() -> void:
	await go("run")
	calm()
	var pod = all("pod")[0]
	var c = pod.who
	P.global_position = pod.pos + Vector3(0, 0, 2)
	await wait(.1)
	check("pod asks to be opened", G.nearest().get("kind", "") == "pod")
	use(pod)
	check("crew freed", G.crew == [c] and c.state == "free" and G.held.is_empty() and G.missions.list[0].done)
	var far = G.level.rooms[-1].center
	P.global_position = far
	await wait(2.5)
	check("they keep up (%.1f m)" % c.global_position.distance_to(P.global_position), c.global_position.distance_to(P.global_position) < 8)
	var a = G.spawn("scout", G.level.room_at(P.global_position))
	await wait(1)
	a.set_physics_process(false)
	a.global_position = P.global_position + Vector3(0, 0, 0)
	a.maxhp = 1e5
	a.hp = 1e5
	await wait(3)
	check("they shoot (%.0f)" % (1e5 - a.hp), a.hp < 1e5)
	a.mark_t = 0
	a.global_position = c.global_position
	P.global_position += Vector3(6, 0, 0)
	check("greys go for them too", a.target(.1) == c)
	calm()
	c.hurt(1e4, Vector3.ZERO)
	check("they go down", c.state == "down" and all("downed").size() == 1)
	use(all("downed")[0])
	check("you can help them up", c.state == "free" and c.hp > 0)
	c.hurt(1e4, Vector3.ZERO)
	c.left = .1
	await wait(.4)
	check("too slow and they are gone", G.crew.is_empty() and all("downed").is_empty())
	for k in Crew.ROLES: # what each one does
		var x := Crew.make(k)
		G.stage.add_child(x)
		var dmg: float = P.st.dmg
		var cost: int = G.horde.price(all("perk")[0])
		x.global_position = P.global_position
		x.free_()
		P.since = 9
		match k:
			"medic":
				P.hp = 100
				await wait(1)
				check("medic heals", P.hp > 101)
			"engineer": check("engineer makes machines cheaper", G.horde.price(all("perk")[0]) < cost)
			"science":
				check("scientist adds damage", P.st.dmg > dmg)
			"quarter":
				P.give("Shotgun")
				P.spare.Shotgun = 0
				x.gift = .1
				await wait(.3)
				check("quartermaster finds ammo", P.spare.Shotgun > 0)
		x.leave()
		x.queue_free()
		if k == "science": check("and takes it away again", is_equal_approx(P.st.dmg, dmg))
	for i in 4:
		var x := Crew.make()
		G.stage.add_child(x)
		x.global_position = P.global_position
		x.free_()
	G.put_thing("lift", P.global_position)
	var d: int = G.deck
	G.use()
	check("lift takes them along, three at most", G.deck == d + 1 and G.crew.size() == 3 and G.stats.saved == 4)
	await wait(.3)
	check("they arrive with you", G.crew.all(func(x): return x.global_position.distance_to(P.global_position) < 6))
func modes() -> void:
	# Last Call
	await go("evac")
	check("nine to save, no Overseer", G.held.size() == 9 and G.level.rooms.all(func(r): return r.type != "boss"))
	calm()
	P.global_position = all("lift")[0].pos
	await wait(.1)
	check("cannot leave alone", not G.lift_ok())
	for i in 4: use(all("pod")[0])
	check("only four at once", not G.missions.can(all("pod")[0]))
	P.global_position = G.level.rooms[0].center
	await wait(3)
	check("walked back, they board (%d)" % G.stats.saved, G.stats.saved == 4 and G.crew.is_empty())
	P.global_position = all("lift")[0].pos
	await physics_frame
	await physics_frame
	G.use()
	check("leaving wins", G.state == "win" and G.meta.records.evac == 4)
	await go("evac")
	G.left = .1
	await wait(3)
	check("too late loses", G.state == "dead")
	# bosses
	await go("rush", 1)
	for r in G.level.rooms: if r.type == "boss": P.global_position = r.center + Vector3(0, 0, 6)
	await wait(2.5)
	check("two Overseers at once", G.aliens.filter(func(a): return a.kind == "boss").size() == 2)
	G.boss.hurt(1e7, G.boss.chest(), Vector3.UP, false)
	await wait(.2)
	check("one dies, one fights on", G.aliens.size() >= 1 and G.boss.alive())
	for i in 8:
		slay()
		await wait(.5)
	check("then the lift comes", all("lift").size() == 1)
	# guns
	await go("guns")
	check("twenty different guns, ending on the pistol", G.ladder.size() == 20 and G.ladder[-1] == "Pistol" and P.guns == [G.ladder[0]])
	for i in 20:
		for j in 3:
			G.rung_n += 1
			if G.rung_n >= 3: G.climb()
		if i == 4:
			P.hurt(1e8, Vector3.ZERO)
			await wait(.1)
			check("dying costs a gun, not the run", G.rung == 4 and not P.dead)
			P.shield = 0
			for j in 3:
				G.rung_n += 1
				if G.rung_n >= 3: G.climb()
		if i < 19: if P.guns != [G.ladder[G.rung]]: check("rung %d hands over its gun" % i, false)
	check("twenty guns wins", G.state == "win" and G.meta.records.has("guns"))
	# deep
	await go("deep", 11)
	check("floor 12 exists", G.level.rooms.size() >= 18 and G.decks() > 100)
	# the secret
	G.title()
	await wait(.5)
	check("no sign of it in the menus", not (Modes.ALL.has("cure")))
	check("the button is on the nose, off the pad's list", G.hud.nose != null and not G.hud.stops().has(G.hud.nose))
	for i in 3:
		G.hud.nose.pressed.emit()
		await wait(.3)
	await wait(1)
	check("three boops open it", G.hud.page.find_children("*", "Label", true, false).any(func(l): return l.text == "The Cure"))
	for i in 3:
		await go("cure", i)
		G.flu.got = i
		calm()
		check("floor %d: lift waits for %s" % [i + 1, Modes.CURE[i]], not G.lift_ok() and all("sample").size() == 1)
		use(all("sample")[0])
		check("and then works", G.lift_ok())
	await go("cure", 3)
	var room
	for r in G.level.rooms: if r.type == "boss": room = r
	P.global_position = room.center + Vector3(0, 0, 6)
	await wait(1)
	check("kitchen is quiet until you cook", room.state == 2 and G.aliens.is_empty())
	var a = G.spawn("husk", room)
	await wait(1)
	a.set_physics_process(false)
	a.hp = 1e6
	a.maxhp = 1e6
	a.global_position = P.global_position + Vector3(0, 0, -2)
	var was: Vector3 = a.global_position
	G.flu.next = 1.0
	await wait(1.6)
	check("sneezing throws greys back (%.1f m)" % was.distance_to(a.global_position), was.distance_to(a.global_position) > 1)
	a.queue_free()
	G.aliens.clear()
	use(all("pot")[0])
	check("cooking shuts the doors", room.state == 1)
	for i in 70:
		await wait(1)
		G.picks.clear()
		if G.boss and is_instance_valid(G.boss): break
		slay()
	check("then the flu turns up", G.boss is Virus)
	if G.boss is Virus:
		var v = G.boss
		await wait(2)
		check("it can be shot", not G.trace(v.chest() + Vector3(0, 0, 4), v.chest(), .02, []).is_empty())
		var taken: float = G.stats.taken
		await wait(12)
		check("it fights (%.0f damage)" % (G.stats.taken - taken), G.stats.taken > taken)
		v.hurt(v.maxhp * .5, v.chest(), Vector3.UP, false)
		await wait(2)
		check("it mutates", v.phase >= 1)
		v.hurt(1e7, v.chest(), Vector3.UP, false)
		for i in 10:
			slay()
			await wait(.6)
		check("lift home", all("lift").size() == 1)
		P.global_position = all("lift")[0].pos
		await physics_frame
		await physics_frame
		G.use()
		check("influenza cured, on the record", G.state == "win" and G.meta.records.has("cure"))
