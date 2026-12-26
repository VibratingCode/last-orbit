extends SceneTree
## Buys, opens and collects everything in Outbreak, then checks a normal run.  godot --headless -s res://tests/horde.gd
var ok := 0
var bad := 0
func check(n: String, v: bool) -> void:
	print("HORDE ", "ok   " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func _initialize() -> void:
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func wait(t: float) -> void: await create_timer(t).timeout
func stand(G, o) -> void:
	G.player.global_position = Vector3(o.pos.x, .05, o.pos.z) + (o.node.basis.z * .9 if o.node else Vector3.ZERO)
	await physics_frame
	await physics_frame
func find(G, k: String, w := ""):
	for o in G.things: if o.kind == k and (w == "" or o.what == w): return o
	return null
func run() -> void:
	await wait(1.5)
	var G = root.get_node("Main")
	G.bot = true # no saving, no mouse capture
	G.god = true
	for i in 40: # many random stations: every one must be complete and reachable
		G.begin(true)
		var all := true
		for k in ["wind", "lung", "quick", "twin", "legs", "pocket"]: all = all and find(G, "perk", k) != null
		for k in ["box", "over", "power"]: all = all and find(G, k) != null
		for k in ["Revolver", "Shotgun", "Rifle"]: all = all and find(G, "wall", k) != null
		if not all: check("station %d has every machine" % i, false)
		var L = G.level
		var doors := 0
		while true: # open whatever can be walked to until nothing is left
			var hit = null
			for o in G.things: if o.kind == "door" and L.reach(L.rooms[0].center, o.pos): hit = o
			if hit == null: break
			G.horde.open(hit.room)
			doors += 1
		if find(G, "door") != null: check("station %d opens fully" % i, false)
		for o in G.things: if o.kind in Horde.KINDS and not L.reach(L.rooms[0].center, o.pos): check("station %d: %s %s reachable" % [i, o.kind, o.what], false)
		await process_frame
	check("40 stations built, opened and walked", true)
	G.begin(true)
	G.bot = false
	G.set_process(true)
	var H = G.horde
	var P = G.player
	H.rest = 999
	check("starts with 500 points and one gun", H.points == 500 and P.guns == ["Pistol"])
	var d = find(G, "door")
	var room = d.room
	H.points = 0
	H.use(d)
	check("no points, no door", room.state == 0)
	H.points = 100000
	for o in G.things.duplicate(): if o.kind == "door" and is_instance_valid(o.room) and o.room.state == 0: H.use(o)
	check("doors open", find(G, "door") == null and G.level.rooms.all(func(r): return r.state == 2))
	var lung = find(G, "perk", "lung")
	H.use(lung)
	check("perks need power", not H.owned.has("lung"))
	await stand(G, find(G, "power"))
	check("standing at the switch finds it", G.nearest().get("kind", "") == "power")
	G.use()
	check("power on", H.power)
	var hp: float = P.st.hpmax
	await stand(G, lung)
	check("standing at a machine finds it", G.nearest().get("what", "") == "lung")
	var was: int = H.points
	G.use()
	check("Iron Lung adds health and costs 2500", P.st.hpmax == hp + 60 and H.points == was - 2500)
	was = H.points
	G.use()
	check("cannot buy it twice", H.points == was)
	H.use(find(G, "wall", "Revolver"))
	await wait(1.4)
	check("wall gun", P.guns == ["Pistol", "Revolver"] and P.gun == "Revolver")
	H.use(find(G, "wall", "Shotgun"))
	await wait(1.6)
	check("a third gun replaces the one in hand", P.guns == ["Pistol", "Shotgun"] and P.gun == "Shotgun")
	for k in ["quick", "twin", "legs", "pocket", "wind"]: H.use(find(G, "perk", k))
	check("all six perks", H.owned.size() == 6)
	H.use(find(G, "wall", "Rifle"))
	await wait(1.6)
	check("Deep Pockets carries three", P.guns.size() == 3)
	var pw: float = P.power()
	var mag: int = P.cap("Rifle")
	H.use(find(G, "over"))
	check("Overcharger", P.packed.has("Rifle") and P.power() > pw * 2.2 and P.cap("Rifle") > mag and P.title("Rifle") == "Absolute Zero")
	P.spare.Rifle = 0
	P.ammo.Rifle = 0
	H.take_drop("full")
	check("Full Load", P.ammo.Rifle == P.cap("Rifle") and P.spare.Rifle > 0)
	was = H.points
	H.use(H.box)
	check("crate costs 950", H.points == was - 950)
	await wait(3.8)
	check("crate offers a gun", H.box.st == "ready" and Player.GUNS.has(H.box.what) and not P.guns.has(H.box.what))
	var w: String = H.box.what
	H.use(H.box)
	await wait(1.6)
	check("crate gun in hand", P.guns.has(w) and P.guns.size() <= 3 and H.box.st == "shut")
	H.box.uses = 9
	var home: int = H.box.home
	H.box.free = false
	H.move_box()
	await wait(.2)
	check("crate moves room", H.box.home != home and H.box.uses == 0)
	for k in ["double", "insta", "sale"]: H.take_drop(k)
	check("Scrap Sale", H.price(H.box) == 10)
	var a = G.spawn("husk", G.level.rooms[0])
	await wait(1.1)
	was = H.points
	a.hurt(1, a.chest(), Vector3.UP, false)
	check("One Shot kills, Double Pay doubles", not a.alive() and H.points == was + 120)
	for i in 5: G.spawn("husk", G.level.rooms[0])
	await wait(1.1)
	was = H.points
	H.take_drop("nova")
	check("Star Burst clears and pays once", G.aliens.is_empty() and H.points == was + 800)
	P.hp = 5
	P.shield = 0
	P.st.armor = 0
	G.god = false
	P.hurt(500, P.global_position)
	check("Second Wind saves you once", not P.dead and P.hp > 5 and P.st.second == 0 and H.can(find(G, "perk", "wind")))
	P.global_position = G.level.rooms[0].center # a husk must actually reach and hurt you
	P.shield = 0
	P.hp = P.st.hpmax
	H.timer.insta = 0
	var b = G.spawn("husk", G.level.rooms[0])
	var least: float = P.hp
	for i in 80:
		await wait(.1)
		least = minf(least, P.hp)
	check("a husk walks over and claws", least < P.st.hpmax - 10)
	if is_instance_valid(b) and b.alive(): b.hurt(99999, b.chest(), Vector3.UP, false)
	H.round_ = 4
	H.rest = 0
	await wait(.3)
	check("round 5 is the shooting round", H.round_ == 5 and not H.queue.has("husk"))
	H.queue.clear()
	for x in G.aliens.duplicate(): x.hurt(99999, x.chest(), Vector3.UP, false)
	await wait(1.4)
	for x in G.aliens.duplicate(): x.hurt(99999, x.chest(), Vector3.UP, false)
	await wait(.3)
	check("round ends", not H.fighting)
	G.bot = true
	for i in 5:
		G.begin(false)
		G.deck = i
		G.make_deck()
		var miss := find(G, "box") == null or (i > 0 and find(G, "over") == null) or find(G, "door") != null
		check("deck %d: crate, machines, no paid doors" % (i + 1), not miss and G.player.st.slots == 5 and G.horde.power)
		await process_frame
	print("HORDE %d ok, %d failed" % [ok, bad])
	quit()
