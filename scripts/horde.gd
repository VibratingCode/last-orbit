class_name Horde extends Node
## Points and everything they buy, power-ups, and the rounds of the endless Outbreak mode.
const PERKS := { # name, what it does, price, colour, stat changes
	wind = ["Second Wind", "Survive one killing blow", 1500, Color(.35, .75, 1), {second = 1}],
	lung = ["Iron Lung", "+60 health", 2500, Color(1, .28, .24), {hpmax = 60.0}],
	quick = ["Quick Fix", "Reload 60% faster", 2500, Color(.40, 1, .45), {reload = .6}],
	twin = ["Twin Tap", "33% faster fire, 15% more damage", 2500, Color(1, .72, .22), {rate = .33, dmg = .15}],
	legs = ["Long Legs", "Move 15% faster, dash sooner", 2000, Color(1, .92, .35), {speed = .15, dash = -.3}],
	pocket = ["Deep Pockets", "Carry a third gun", 3500, Color(.80, .45, 1), {slots = 1}]}
const WALL := {Revolver = 600, Shotgun = 900, Rifle = 1200}
const DROPS := {full = ["Full Load", "All ammo refilled", Color(.45, 1, .5)], insta = ["One Shot", "Every hit kills", Color(1, .35, .3)], double = ["Double Pay", "Points are doubled", Color(1, .82, .3)], nova = ["Star Burst", "Every grey nearby burns up", Color(1, .55, .2)], sale = ["Scrap Sale", "Mystery crates cost 10", Color(.5, .8, 1)]}
const PACKED := {Pistol = "Last Word", Revolver = "Event Horizon", Shotgun = "Starbreaker", Rifle = "Absolute Zero", RayGun = "Little Sun"}
const KINDS := ["box", "perk", "wall", "over", "door", "power", "drop"]
const MOB := 14
const VIOLET := Color(.72, .40, 1)
var g: Game
var points := 500
var earned := 0
var power := true
var owned := {}
var winds := 0
var timer := {insta = 0.0, double = 0.0, sale = 0.0}
var floats: Array = []
var last := {}
var hush := false
var helper := false
var free_box := false
var fists := false
var round_ := 0
var queue: Array = []
var gap := 0.0
var rest := 3.0
var fighting := false
var drops_left := 4
var box := {}
var spots := {} # room id -> free places along its walls
var show_round := 0.0
var skills := Skills.new()
func _init() -> void:
	g = Game.me
	add_child(skills)
# ---------- points ----------
func earn(n: int) -> void:
	if hush: return
	if timer.double > 0: n *= 2
	points += n
	earned += n
	floats.append({n = n, t = 0.0, y = randf_range(-16, 16)})
	if floats.size() > 12: floats.pop_front()
func on_hit(a: Alien) -> void: # one shotgun blast pays once
	var f := Engine.get_physics_frames()
	if last.get(a.get_instance_id(), -9) == f: return
	last[a.get_instance_id()] = f
	if a.alive(): earn(10)
func pay(n: int) -> bool:
	if points < n:
		Sfx.play("nope", -6)
		return false
	points -= n
	floats.append({n = -n, t = 0.0, y = 0.0})
	Sfx.play("cash", -5)
	return true
func on_kill(a: Alien, hd: bool) -> void:
	last.erase(a.get_instance_id())
	if hush: return
	earn(130 if fists else (100 if hd else 60))
	var on: bool = timer.values().max() > 0
	if a.kind != "boss" and drops_left > 0 and randf() < (.045 if g.outbreak else .06) * (.6 if on else 1.0):
		drops_left -= 1
		put_drop(a.global_position)
# ---------- machines ----------
func furnish() -> void:
	spots.clear()
	box = {}
	drops_left = 4
	for r in g.level.rooms:
		var l := g.level.wall_spots(r)
		l.shuffle()
		spots[r.id] = l
	if g.mode == "guns": # nothing to buy, nowhere locked
		for r in g.level.rooms:
			r.type = "fight"
			r.state = 2
		return
	var pool: Array = g.level.rooms.filter(func(r): return r.type != "boss" and r.id != 0)
	pool.shuffle()
	if not g.outbreak:
		put_box(pool)
		var want := PERKS.keys().filter(func(k): return k not in ["wind", "pocket"] and not owned.has(k))
		want.shuffle()
		if winds < 3: want.push_front("wind")
		for k in want.slice(0, 2): put_machine("perk", k, pool)
		put_machine("wall", Arsenal.pick(g.deck, g.player.guns, 0, 1 if g.deck < 2 else 2), [g.level.rooms[0]] + pool)
		put_machine("wall", Arsenal.pick(g.deck, g.player.guns, 0, 1 if g.deck < 2 else 2), pool)
		if g.deck >= 1: put_machine("over", "", pool)
		return
	power = false
	var deep: Level.Room = g.level.rooms[0]
	for r in g.level.rooms: if r.type == "boss": deep = r
	for r in g.level.rooms: if r.id and absi(r.depth - 3) < absi(deep.depth - 3): deep = r # three doors in, wherever that is
	for r in g.level.rooms: r.type = "fight"
	put_machine("wall", "Revolver", [g.level.rooms[0]])
	put_machine("perk", "wind", [g.level.rooms[0]])
	put_machine("power", "", [deep])
	put_machine("over", "", [deep])
	put_box(pool)
	for k in ["lung", "quick", "twin", "legs", "pocket"]: put_machine("perk", k, pool)
	for k in ["Shotgun", "Rifle", "Salamander"]: put_machine("wall", k, pool)
	var up := ["Revolver", "Shotgun", "Rifle", "Salamander"]
	for i in 3:
		up.append(Arsenal.pick(0, up, 0, 1 if i < 2 else 2))
		put_machine("wall", up[-1], pool)
	for r in g.level.rooms:
		if r.state != 0: continue
		g.level.lock(r, true, true)
		for i in r.doors.size():
			g.level.block(r.doors[i], true)
			g.things.append({kind = "door", node = null, spin = null, what = "", pos = r.barriers[i].position, room = r, cost = mini(1500, 500 + 150 * r.depth)})
func find_spot(rooms: Array): # the emptiest of the rooms given
	var l := rooms.filter(func(r): return not spots[r.id].is_empty())
	if l.is_empty(): l = g.level.rooms.filter(func(r): return not spots[r.id].is_empty())
	if l.is_empty(): return null
	var used := {}
	for o in g.things: if o.kind in KINDS and o.has("home"): used[o.home] = used.get(o.home, 0) + 1
	var best = l[0]
	for r in l: if used.get(r.id, 0) < used.get(best.id, 0): best = r
	return [best.id, spots[best.id].pop_back()]
func gun_model(what: String) -> Node3D:
	var v: Node3D = g.hands.instantiate()
	var frame: String = Player.GUNS[what].base
	var m: Node3D = v.find_child(frame, true, false)
	m.get_parent().remove_child(m)
	v.free()
	g._own(m, null)
	m.scale = Vector3.ONE * (.018 if frame in ["Pistol", "Revolver", "RayGun"] else .011)
	m.rotation = Vector3.ZERO
	for h in m.find_children("*held*", "", true, false): h.free()
	Arsenal.wear(m, what, false)
	return m
func sign_(n: Node3D, s: String, pos: Vector3, c: Color, size := 30) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font = g.hud.bold
	l.font_size = size * 2
	l.pixel_size = .0025
	l.modulate = c.lerp(Color.WHITE, .35) * 1.5
	l.outline_size = 0
	n.add_child(l)
	l.position = pos
	return l
func put_machine(kind: String, what: String, rooms: Array) -> void:
	var s = find_spot(rooms)
	if s == null: return
	var n := Node3D.new()
	g.level.add_child(n)
	n.transform = s[1]
	var bx := Level.bx
	var c: Color = {perk = PERKS[what][3] if kind == "perk" else VIOLET, over = VIOLET, wall = Color(.55, .85, 1), power = Color(1, .30, .22)}[kind]
	var lit := Fx.glow_mat(c, 2.4)
	var face := StandardMaterial3D.new()
	face.albedo_color = c.darkened(.45)
	face.roughness = .4
	face.metallic = .35
	var mat := {hull = g.level.mats.hull, trim = g.level.mats.trim, glow = lit, face = face}
	var m := MeshInstance3D.new()
	n.add_child(m)
	var o := {kind = kind, node = n, spin = null, what = what, pos = n.position + n.basis.z * .6, home = s[0], cost = 0, lamp = null}
	var tall := true
	match kind:
		"perk":
			o.cost = PERKS[what][2]
			m.mesh = Level.forge({hull = [bx.call(Vector3(1.24, 2.3, .72), Vector3(0, 1.15, .50), .09)], trim = [bx.call(Vector3(1.32, .22, .80), Vector3(0, .11, .50), .05), bx.call(Vector3(.62, .50, .10), Vector3(-.12, .72, .86), .03)],
				face = [bx.call(Vector3(1.08, 1.05, .06), Vector3(0, 1.62, .86), .03), bx.call(Vector3(1.34, .40, .78), Vector3(0, 2.44, .50), .08)],
				glow = [bx.call(Vector3(.05, 1.95, .04), Vector3(-.58, 1.22, .87), .01), bx.call(Vector3(.05, 1.95, .04), Vector3(.58, 1.22, .87), .01), bx.call(Vector3(.40, .06, .02), Vector3(-.12, .92, .92), .005), bx.call(Vector3(.10, .10, .04), Vector3(.36, .84, .88), .02), bx.call(Vector3(.10, .10, .04), Vector3(.36, .66, .88), .02),
				bx.call(Vector3(.22, .52, .03), Vector3(0, 1.52, .90), .05), bx.call(Vector3(.10, .20, .03), Vector3(0, 1.88, .90), .03)]}, mat)
			sign_(n, PERKS[what][0], Vector3(0, 2.44, .90), c, 40)
		"over":
			o.cost = int((5000 if g.outbreak else 3000) * (.75 if Shop.has("bench") else 1.0))
			m.mesh = Level.forge({hull = [bx.call(Vector3(2.2, .95, .80), Vector3(0, .48, .52), .10), bx.call(Vector3(.34, 2.5, .72), Vector3(-.98, 1.25, .50), .08), bx.call(Vector3(.34, 2.5, .72), Vector3(.98, 1.25, .50), .08)], trim = [bx.call(Vector3(2.4, .30, .84), Vector3(0, 2.55, .52), .07), bx.call(Vector3(1.5, .08, .60), Vector3(0, .99, .52), .02), bx.call(Vector3(.16, .5, .16), Vector3(-.4, 2.2, .52), .04), bx.call(Vector3(.16, .5, .16), Vector3(.4, 2.2, .52), .04)],
				face = [bx.call(Vector3(1.4, .5, .05), Vector3(0, .52, .92), .02)], glow = [bx.call(Vector3(1.3, .02, .06), Vector3(0, 1.04, .30), .005), bx.call(Vector3(1.3, .02, .06), Vector3(0, 1.04, .74), .005), bx.call(Vector3(.05, 1.3, .05), Vector3(-.78, 1.7, .86), .01), bx.call(Vector3(.05, 1.3, .05), Vector3(.78, 1.7, .86), .01), bx.call(Vector3(.20, .12, .20), Vector3(-.4, 1.93, .52), .04), bx.call(Vector3(.20, .12, .20), Vector3(.4, 1.93, .52), .04)]}, mat)
			sign_(n, "Overcharger", Vector3(0, 2.55, .95), c, 44)
		"wall":
			o.cost = WALL.get(what, Arsenal.COST[Player.GUNS[what].tier])
			var short: bool = Player.GUNS[what].base in ["Pistol", "Revolver", "RayGun"]
			tall = false
			m.mesh = Level.forge({trim = [bx.call(Vector3(1.7, .85, .08), Vector3(0, 1.55, .20), .03)], glow = [bx.call(Vector3(1.74, .03, .05), Vector3(0, 1.99, .23), .01), bx.call(Vector3(1.74, .03, .05), Vector3(0, 1.11, .23), .01), bx.call(Vector3(.03, .88, .05), Vector3(-.87, 1.55, .23), .01), bx.call(Vector3(.03, .88, .05), Vector3(.87, 1.55, .23), .01)]}, mat)
			var gm := gun_model(what)
			n.add_child(gm)
			gm.rotation.y = PI / 2
			gm.scale = Vector3.ONE * (.024 if short else .0088)
			gm.position = Vector3(.15 if short else .30, 1.52, .33)
			sign_(n, "%s   %d" % [Player.GUNS[what].name, o.cost], Vector3(0, 1.0, .25), c, 26)
		"power":
			m.mesh = Level.forge({hull = [bx.call(Vector3(1.0, 1.5, .34), Vector3(0, 1.35, .32), .06)], trim = [bx.call(Vector3(.22, .95, .10), Vector3(0, 1.35, .51), .03), bx.call(Vector3(.3, 1.8, .12), Vector3(-.3, 3.0, .2), .04), bx.call(Vector3(.3, 1.8, .12), Vector3(.3, 3.0, .2), .04)], glow = [bx.call(Vector3(.8, .05, .03), Vector3(0, 2.0, .49), .01), bx.call(Vector3(.8, .05, .03), Vector3(0, .72, .49), .01)]}, mat)
			var arm := MeshInstance3D.new()
			arm.mesh = Level.forge({trim = [bx.call(Vector3(.09, .5, .09), Vector3(0, .25, .06), .03)], glow = [bx.call(Vector3(.34, .13, .13), Vector3(0, .52, .06), .04)]}, mat)
			n.add_child(arm)
			arm.position = Vector3(0, 1.35, .52)
			o.arm = arm
			sign_(n, "Power", Vector3(0, 2.25, .45), c, 40)
	if tall: g.level.solid(Vector3(2.2 if kind == "over" else 1.25, 2.6, .8), n.transform * Transform3D(Basis(), Vector3(0, 1.3, .5)))
	_lamp(o, n, c, Vector3(0, 1.9, 1.3), 1.3)
	if kind in ["perk", "over"] and not power: o.lamp.visible = false
	g.things.append(o)
func _lamp(o: Dictionary, n: Node3D, c: Color, at: Vector3, e: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = 4
	n.add_child(l)
	l.position = at
	o.lamp = l
func put_box(rooms: Array) -> void:
	var s = find_spot(rooms)
	if s == null: return
	var n := Node3D.new()
	g.level.add_child(n)
	n.transform = s[1]
	var c := Color(.45, .85, 1)
	var bx := Level.bx
	var mat := {hull = g.level.mats.accent, trim = g.level.mats.trim, glow = Fx.glow_mat(c, 2.6)}
	var m := MeshInstance3D.new()
	m.mesh = Level.forge({hull = [bx.call(Vector3(1.9, .62, .80), Vector3(0, .36, .55), .06)], trim = [bx.call(Vector3(2.0, .12, .90), Vector3(0, .08, .55), .03), bx.call(Vector3(.14, .68, .86), Vector3(-.6, .36, .55), .03), bx.call(Vector3(.14, .68, .86), Vector3(.6, .36, .55), .03)], glow = [bx.call(Vector3(1.7, .03, .60), Vector3(0, .67, .55), .005), bx.call(Vector3(.30, .05, .02), Vector3(0, .50, .965), .005), bx.call(Vector3(.05, .12, .02), Vector3(.13, .42, .965), .005), bx.call(Vector3(.05, .08, .02), Vector3(0, .37, .965), .005), bx.call(Vector3(.05, .05, .02), Vector3(0, .24, .965), .005)]}, mat)
	n.add_child(m)
	var lid := MeshInstance3D.new()
	lid.mesh = Level.forge({hull = [bx.call(Vector3(1.9, .16, .82), Vector3(0, .08, .41), .05)], trim = [bx.call(Vector3(.14, .20, .86), Vector3(-.6, .08, .41), .03), bx.call(Vector3(.14, .20, .86), Vector3(.6, .08, .41), .03)], glow = [bx.call(Vector3(.5, .02, .3), Vector3(0, .165, .41), .005)]}, mat)
	n.add_child(lid)
	lid.position = Vector3(0, .68, .14)
	g.level.solid(Vector3(1.95, .9, .85), n.transform * Transform3D(Basis(), Vector3(0, .45, .55)))
	box = {kind = "box", node = n, spin = null, what = "", pos = n.position + n.basis.z * .6, home = s[0], cost = 950, lid = lid, st = "shut", t = 0.0, uses = 0, guns = {}, lamp = null, place = s[1]}
	var some := []
	for i in 8:
		some.append(Arsenal.pick(3, some))
		_show(some[-1])
	_lamp(box, n, c, Vector3(0, 1.6, .9), 1.5)
	g.things.append(box)
func _show(k: String) -> void: # have this gun ready to float out of the crate
	if box.guns.has(k): return
	var gm := gun_model(k)
	box.node.add_child(gm)
	gm.rotation.y = PI / 2
	gm.visible = false
	box.guns[k] = gm
func box_cost() -> int: return 0 if free_box else 10 if timer.sale > 0 else 950
func roll_gun() -> String: return Arsenal.pick(1.5 + g.deck + round_ * .25, g.player.guns)
func price(o: Dictionary) -> int:
	return int(_price(o) * (.8 if g.crew.any(func(c): return c.role == "engineer" and c.up()) and o.kind != "door" else 1.0))
func _price(o: Dictionary) -> int:
	match o.kind:
		"box": return box_cost() if o.st == "shut" else 0
		"wall": return o.cost / 2 if g.player.guns.has(o.what) else o.cost
		"power": return 0
	return o.cost
## What the prompt says, or "" when there is nothing to do here.
func prompt(o: Dictionary) -> String:
	var p := g.player
	match o.kind:
		"door": return "Open the bulkhead"
		"power": return "" if power else "Throw the power switch"
		"box":
			if o.st == "shut": return "Open the mystery crate"
			return "Take the " + Player.GUNS[o.what].name if o.st == "ready" else ""
		"wall": return ("Ammo for the %s" if p.guns.has(o.what) else "Buy the %s") % Player.GUNS[o.what].name
		"perk":
			if not power: return "Needs power"
			if o.what == "wind" and (winds >= 3 or p.st.second > 0): return "" if p.st.second > 0 else "Sold out"
			if o.what != "wind" and owned.has(o.what): return ""
			return "%s: %s" % [PERKS[o.what][0], PERKS[o.what][1].to_lower()]
		"over":
			if not power: return "Needs power"
			return "" if p.packed.has(p.gun) else "Overcharge the " + Player.GUNS[p.gun].name
	return ""
func can(o: Dictionary) -> bool:
	var s := prompt(o)
	return s not in ["", "Needs power", "Sold out"] and points >= price(o)
func use(o: Dictionary) -> void:
	var s := prompt(o)
	if s == "": return
	if s in ["Needs power", "Sold out"]:
		Sfx.play("nope", -6)
		return
	var c := price(o)
	if c > 0 and not pay(c): return
	var p := g.player
	match o.kind:
		"door": open(o.room)
		"power":
			power = true
			Sfx.play("poweron", 0)
			o.arm.create_tween().tween_property(o.arm, "rotation:x", 2.7, .35).set_trans(Tween.TRANS_BACK)
			for t in g.things: if t.get("lamp"): t.lamp.visible = true
			g.ambient(.30)
			g.hud.say("Power on", "Perk machines and the Overcharger are running")
		"wall": p.give(o.what)
		"perk":
			var k: String = o.what
			grant(k)
			Sfx.play("perk", -4)
			Fx.ring(p.global_position + Vector3.UP * .3, PERKS[k][3], 2.5, .6)
			g.hud.say(PERKS[k][0], PERKS[k][1])
		"over":
			p.pack(p.gun)
			Sfx.play("over", -2)
			Fx.beam(o.node.position + o.node.basis.z * .6, VIOLET, 1.6)
			g.hud.say(p.title(p.gun), "More than twice the damage, half again the magazine")
		"box":
			if o.st == "ready":
				p.give(o.what)
				shut_box()
				return
			free_box = false
			o.uses += 1
			o.st = "roll"
			o.t = 0.0
			o.swap = 0.0
			o.free = c < 950
			Sfx.at("box", o.pos + Vector3.UP, 0, 1, 14)
			o.lid.create_tween().tween_property(o.lid, "rotation:x", -1.5, .4).set_trans(Tween.TRANS_BACK)
func grant(k: String) -> void:
	var p := g.player
	if k == "wind": winds += 1
	owned[k] = true
	for x in PERKS[k][4]: p.st[x] += PERKS[k][4][x]
	p.st.dash = maxf(.4, p.st.dash)
	if k == "lung": p.hp += 60
func open(r: Level.Room) -> void:
	r.state = 2
	g.level.lock(r, false, true)
	for x in r.doors: g.level.block(x, false)
	for t in g.things.duplicate(): if t.kind == "door" and t.room == r: g.things.erase(t)
	Sfx.play("buydoor", -3)
	g.stats.rooms += 1
func shut_box() -> void:
	for k in box.guns: box.guns[k].visible = false
	box.st = "shut"
	box.lid.create_tween().tween_property(box.lid, "rotation:x", 0.0, .3)
func move_box() -> void:
	Sfx.at("boxgone", box.pos + Vector3.UP, 0, 1, 14)
	Fx.beam(box.pos, Color(.45, .85, 1), 1.4)
	if not box.free: points += 950
	g.hud.say("The crate is gone", "It turned up somewhere else. You got your points back" if not box.free else "It turned up somewhere else")
	var was := box
	g.things.erase(was)
	var old: int = was.home
	put_box(g.level.rooms.filter(func(r): return r.id != old and r.id != 0 and (g.outbreak or r.type != "boss")))
	g.level.unsolid(was.place)
	was.node.queue_free()
	spots[old].push_front(was.place)
func _box(d: float) -> void:
	if box.is_empty() or box.st == "shut": return
	box.t += d
	var up := minf(1.0, box.t / 2.2)
	if box.st == "roll":
		box.swap -= d
		if box.swap <= 0:
			box.swap = .06 + .22 * pow(minf(1, box.t / 3.4), 2)
			var l: Array = box.guns.keys().filter(func(k): return k != box.what)
			box.what = l[randi() % l.size()]
		if box.t > 3.4:
			if box.uses >= 4 and randf() < .3:
				move_box()
				return
			box.what = roll_gun()
			_show(box.what)
			box.st = "ready"
			box.t = 0.0
			Sfx.at("boxopen", box.pos + Vector3.UP, 0, 1, 14)
	else:
		up = 1 - box.t / 9.0
		if box.t > 9: shut_box()
	for k in box.guns:
		var m: Node3D = box.guns[k]
		m.visible = k == box.what and box.st != "shut"
		m.position = Vector3(.12, .72 + up * .95, .62)
# ---------- power-ups ----------
func put_drop(pos: Vector3, what := "") -> void:
	if what == "":
		var l := ["full", "insta", "double", "nova"]
		if not box.is_empty() and box.uses > 0: l.append("sale")
		what = l[randi() % l.size()]
	var c: Color = DROPS[what][2]
	var n := Node3D.new()
	g.level.add_child(n)
	n.global_position = Vector3(pos.x, 0, pos.z)
	var spin := Node3D.new()
	n.add_child(spin)
	spin.position.y = 1.05
	var bx := Level.bx
	var m := MeshInstance3D.new()
	m.mesh = Level.forge({glow = {
		full = [bx.call(Vector3(.12, .34, .12), Vector3(-.17, 0, 0), .03), bx.call(Vector3(.12, .34, .12), Vector3.ZERO, .03), bx.call(Vector3(.12, .34, .12), Vector3(.17, 0, 0), .03), bx.call(Vector3(.52, .07, .16), Vector3(0, -.22, 0), .02)],
		insta = [bx.call(Vector3(.42, .34, .30), Vector3(0, .08, 0), .10), bx.call(Vector3(.24, .16, .24), Vector3(0, -.16, 0), .04)],
		double = [bx.call(Vector3(.09, .46, .09), Vector3(-.15, 0, 0), .02), bx.call(Vector3(.09, .46, .09), Vector3(.15, 0, 0), .02), bx.call(Vector3(.46, .09, .09), Vector3(0, .13, 0), .02), bx.call(Vector3(.46, .09, .09), Vector3(0, -.13, 0), .02)],
		nova = [bx.call(Vector3(.30, .30, .30), Vector3.ZERO, .12), bx.call(Vector3(.62, .07, .07), Vector3.ZERO, .02), bx.call(Vector3(.07, .62, .07), Vector3.ZERO, .02), bx.call(Vector3(.07, .07, .62), Vector3.ZERO, .02)],
		sale = [bx.call(Vector3(.50, .26, .26), Vector3(0, -.05, 0), .04), bx.call(Vector3(.54, .07, .30), Vector3(0, .13, 0), .02)]}[what]}, {glow = Fx.glow_mat(c, 1.7)})
	spin.add_child(m)
	var h := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 1.7)
	h.mesh = q
	var mt := Fx.fade_mat(c, .55)
	mt.albedo_texture = Fx.halo()
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	h.material_override = mt
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.position.y = 1.05
	n.add_child(h)
	var o := {kind = "drop", node = n, spin = spin, what = what, pos = n.position, t = 28.0, lamp = null}
	_lamp(o, n, c, Vector3(0, 1.1, 0), 1.8)
	g.things.append(o)
	Sfx.at("spawnup", n.position + Vector3.UP, 0, 1, 14)
func _drops(d: float) -> void:
	for o in g.things.duplicate():
		if o.kind != "drop": continue
		o.t -= d
		o.node.visible = o.t > 6 or fmod(o.t, .4) > .16
		var v: Vector3 = g.player.global_position - o.node.position
		if o.t <= 0 or Vector2(v.x, v.z).length() < 1.2:
			g.things.erase(o)
			o.node.queue_free()
			if o.t > 0: take_drop(o.what)
func take_drop(k: String) -> void:
	Sfx.play("powerup", -3)
	g.hud.say(DROPS[k][0], DROPS[k][1])
	Fx.ring(g.player.global_position + Vector3.UP * .3, DROPS[k][2], 3, .5)
	var p := g.player
	match k:
		"full":
			for x in p.guns:
				p.ammo[x] = p.cap(x)
				if p.spare[x] >= 0: p.spare[x] = maxi(p.spare[x], p.stock(x))
		"nova":
			Sfx.play("nova", 0)
			g.hud.flash_(DROPS[k][2])
			hush = true
			for a in g.aliens.duplicate(): if a.alive() and a.state != "spawn": a.hurt(250 if a.kind == "boss" else 99999, a.chest(), Vector3.UP, false, true)
			hush = false
			earn(400)
		_: timer[k] = 30.0
# ---------- rounds ----------
func start_round() -> void:
	round_ += 1
	fighting = true
	show_round = 5
	drops_left = 4
	gap = 1.0
	queue.clear()
	if round_ % 5 == 0: # a round of things that shoot back
		for i in 3 + round_ / 2: queue.append("stalker" if randf() < .75 else "psychic")
	else:
		for i in mini(90, int((4 + round_ * 2.6) * (1.4 if g.on("swarm") else 1.0))): queue.append("husk")
		for i in clampi((round_ - 5) / 2, 0, 6): queue[randi() % queue.size()] = "heavy"
	Sfx.play("round", -2)
	Sfx.me.want = 1
	g.hud.say("Round %d" % round_, "They are blinking in. Watch your back" if round_ % 5 == 0 else "")
func end_round() -> void:
	fighting = false
	rest = 7 if g.mode != "guns" else 2
	Sfx.play("roundend", -3)
	Sfx.me.want = 0
	if g.mode == "outbreak": g.meta.rounds = maxi(g.meta.get("rounds", 0), round_)
	if round_ % 5 == 0:
		put_drop(g.level.random_spot(g.here, g.player.global_position, 3), "full")
		g.picks.append(.12)
		g.wait = 3.0
func spawn(k: String) -> void:
	var p := g.player.global_position
	var l: Array = g.level.rooms.filter(func(r): return r.state == 2)
	l.sort_custom(func(a, b): return a.center.distance_to(p) < b.center.distance_to(p))
	var r: Level.Room = l[randi() % mini(3, l.size())]
	var a := g.spawn(k, r)
	var up := pow(1.1, maxi(0, round_ - 9))
	if k == "husk": a.maxhp = (48 + 26 * mini(round_ - 1, 9)) * up
	else: a.maxhp *= (1 + .10 * round_) * up
	if k == "husk": a.gait *= clampf(.46 + .10 * round_, .5, 1.1) # they shamble at first, then run
	a.hp = a.maxhp
	a.mad = minf(1.7, .8 + round_ * .035)
func _physics_process(d: float) -> void:
	if g.state != "play" or g.player == null or g.player.dead: return
	for k in timer: timer[k] = maxf(0, timer[k] - d)
	_box(d)
	_drops(d)
	if not g.outbreak: return
	show_round -= d
	var p := g.player
	if p.since > 4.5: p.hp = minf(p.st.hpmax, p.hp + 22 * d)
	if not fighting:
		rest -= d
		if rest <= 0 and g.picks.is_empty(): start_round()
		return
	gap -= d
	if queue and gap <= 0 and g.aliens.size() < mini(MOB, 6 + round_):
		gap = maxf(.3, 2.0 * pow(.92, round_))
		spawn(queue.pop_back())
	if queue.is_empty() and g.aliens.is_empty(): end_round()
## Where the test bot should go shopping, if it can afford anything.
func bot_want():
	for o in g.things:
		if o.kind == "drop" and o.t < 25: return o.pos
		if o.kind in KINDS and o.kind != "drop" and can(o) and (o.kind != "wall" or not g.player.guns.has(o.what)) and (o.kind != "door" or g.level.near(o.pos) != Vector2i.ZERO):
			if g.level.reach(g.player.global_position, o.pos): return o.pos
	return null
# ---------- on screen ----------
func paint(h: Hud) -> void:
	var S := h.draw_.size
	for f in floats: f.t += get_process_delta_time()
	floats = floats.filter(func(f): return f.t < .9)
	var at := Vector2(44, S.y - 158)
	var gold := Color(1, .85, .42)
	h.text(at, str(points), 40, gold, 0, h.bold)
	for f in floats:
		var c := gold if f.n > 0 else Hud.RED
		c.a = 1 - f.t / .9
		h.text(at + Vector2(118 + f.t * 70, -6 + f.y * f.t), "%+d" % f.n, 22, c, 0, h.bold)
	var x := 44.0
	for k in owned:
		if k == "wind" and g.player.st.second <= 0: continue
		var c: Color = PERKS[k][3]
		h.draw_.draw_rect(Rect2(x, S.y - 238, 34, 34), c.darkened(.55))
		h.draw_.draw_rect(Rect2(x, S.y - 238, 34, 34), c, false, 2)
		var w: PackedStringArray = PERKS[k][0].split(" ")
		h.text(Vector2(x + 17, S.y - 214), w[0][0] + w[1][0], 18, Color.WHITE, 1, h.bold)
		x += 42
	var on := timer.keys().filter(func(k): return timer[k] > 0)
	for i in on.size():
		var k: String = on[i]
		if timer[k] < 5 and fmod(timer[k], .5) < .2: continue
		var px := S.x / 2 + (i - (on.size() - 1) / 2.0) * 170
		h.text(Vector2(px, S.y - 74), DROPS[k][0], 22, DROPS[k][2], 1, h.bold)
		h.bar(Vector2(px - 60, S.y - 62), Vector2(120, 5), timer[k] / 30.0, DROPS[k][2])
	if g.outbreak and round_ > 0: # scratched tallies, then numerals
		var c := Color(.86, .10, .07)
		if show_round > 0: c = c.lerp(Color(1, .9, .85), .5 + .5 * sin(show_round * 7))
		var o := Vector2(48, 44)
		if round_ <= 10:
			for i in round_:
				var b := o + Vector2(i % 5 * 17 + (i / 5) * 106, 0)
				if i % 5 == 4: h.draw_.draw_line(o + Vector2((i / 5) * 106 - 8, 50), o + Vector2((i / 5) * 106 + 62, 8), c, 6, true)
				else: h.draw_.draw_line(b + Vector2(2 * sin(i * 3.1), 0), b + Vector2(3 * cos(i * 2.3), 58), c, 6, true)
		else: h.text(o + Vector2(0, 58), str(round_), 76, c, 0, h.bold)
