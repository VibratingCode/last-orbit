class_name Missions extends Node
## The jobs on each floor: three small ones, a reward for each, and a better one for doing the lot.
const KINDS := ["pod", "downed", "breaker", "uplink", "disc", "fuel", "socket", "sample", "pot"]
const GOLD := Color(1, .80, .32)
const JOBS := { # name, what to do, how many
	rescue = ["Someone's alive", "Free the crew", 1],
	breakers = ["Lights on", "Reset the breakers", 3],
	discs = ["Black box", "Find the flight recorders", 4],
	nests = ["Pest control", "Destroy the egg nests", 3],
	uplink = ["Call home", "Hold the uplink for 20 seconds", 1],
	fuel = ["Heavy lifting", "Carry the fuel cell to its socket", 1],
	bounty = ["Wanted", "Kill the marked grey", 1],
	sharp = ["Sharpshooter", "Kill 6 greys with headshots", 6],
	sweep = ["Quick sweep", "Clear a room in 35 seconds", 1]}
const WANTED := ["Old One-Eye", "The Landlord", "Grandfather", "Mister Teeth", "The Accountant", "Aunt Sorrow"]
var g: Game
var list: Array = []
var hot := {} # the uplink that is running
var hot_t := 0.0
var hot_gap := 0.0
var carry := false
var prey_room: Level.Room
var entered_at := 0.0
var toast := ""
var toast_t := 0.0
var next_round := 2
var done_all := false
func _init() -> void: g = Game.me
func setup() -> void:
	list.clear()
	hot = {}
	carry = false
	prey_room = null
	done_all = false
	next_round = 2
	for n in g.targets: if is_instance_valid(n): n.queue_free()
	g.targets.clear()
	for r in g.level.rooms: if r.type == "cell":
		var c := Crew.make()
		g.stage.add_child(c)
		g.held.append(c)
		c.hold(r.center)
	if g.held: add("rescue", g.held.size())
	if g.mode in ["guns", "rush", "outbreak"]: return
	var pool := ["breakers", "discs", "nests", "uplink", "fuel", "bounty", "sharp", "sweep"]
	pool.shuffle()
	var want := {evac = 2, cure = 1}.get(g.mode, 2) as int
	for k in pool:
		if want > 0 and add(k): want -= 1
func rooms() -> Array: # where a job may be put
	if g.outbreak: return g.level.rooms.filter(func(r): return r.state == 2)
	var l := g.level.rooms.filter(func(r): return r.type in ["fight", "quiet", "elite"])
	l.shuffle()
	return l
func wall(r: Level.Room): # a free stretch of wall in this room
	var l: Array = g.horde.spots.get(r.id, [])
	return l.pop_back() if l else null
func add(k: String, need := 0) -> bool:
	var m := {k = k, name = JOBS[k][0], text = JOBS[k][1], n = 0, need = need if need else JOBS[k][2], done = false}
	var l := rooms()
	l.shuffle()
	var c := Color(1, .75, .3)
	match k:
		"breakers", "uplink", "fuel":
			var spots := []
			for r in l:
				var w = wall(r)
				if w: spots.append(w)
				if spots.size() >= m.need: break
			if spots.size() < m.need: return false
			for w in spots: device({breakers = "breaker", uplink = "uplink", fuel = "socket"}[k], w)
			if k == "fuel": loose("fuel", l[-1])
		"discs":
			if l.size() < 2: return false
			for i in m.need: loose("disc", l[i % l.size()])
		"nests":
			if l.is_empty(): return false
			for i in m.need:
				var n := Nest.new()
				g.stage.add_child(n)
				n.global_position = g.level.random_spot(l[i % l.size()], g.player.global_position, 8)
				g.targets.append(n)
		"bounty":
			l = l.filter(func(r): return r.type == "fight")
			if l.is_empty() or g.outbreak: return false
			prey_room = l[0]
			m.name = "Wanted: " + WANTED[randi() % WANTED.size()]
	list.append(m)
	return true
func loose(kind: String, r: Level.Room) -> void:
	var c := {disc = Color(.45, .85, 1), fuel = Color(1, .55, .2)}[kind] as Color
	var n := Node3D.new()
	g.level.add_child(n)
	n.position = g.level.random_spot(r, r.center, 6)
	var spin := Node3D.new()
	n.add_child(spin)
	spin.position.y = .95
	var bx := Level.bx
	var m := MeshInstance3D.new()
	m.mesh = Level.forge({hull = [bx.call(Vector3(.42, .30, .26), Vector3.ZERO, .05)] if kind == "disc" else [bx.call(Vector3(.44, .16, .44), Vector3(0, .38, 0), .06), bx.call(Vector3(.44, .16, .44), Vector3(0, -.38, 0), .06), bx.call(Vector3(.10, .22, .30), Vector3(0, .54, 0), .03)],
		glow = [bx.call(Vector3(.43, .04, .27), Vector3.ZERO, .01), bx.call(Vector3(.08, .08, .03), Vector3(.10, .08, .135), .01)] if kind == "disc" else [bx.call(Vector3(.30, .62, .30), Vector3.ZERO, .08)]}, {hull = g.level.mats.accent, glow = Fx.glow_mat(c, 2.0)})
	spin.add_child(m)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.2
	l.omni_range = 3.5
	l.position.y = 1.3
	n.add_child(l)
	g.things.append({kind = kind, node = n, spin = spin, what = "", pos = n.position})
func device(kind: String, w: Transform3D) -> void: # fixed to a wall; +Z faces the room
	var n := Node3D.new()
	g.level.add_child(n)
	n.transform = w
	var c := {breaker = Color(1, .35, .25), uplink = Color(.4, .85, 1), socket = Color(1, .55, .2)}[kind] as Color
	var bx := Level.bx
	var mats := {hull = g.level.mats.hull, trim = g.level.mats.trim, glow = Fx.glow_mat(c, 2.2)}
	var parts := {
		breaker = {hull = [bx.call(Vector3(.95, 1.3, .30), Vector3(0, 1.4, .30), .05)], trim = [bx.call(Vector3(.75, .9, .06), Vector3(0, 1.4, .46), .03), bx.call(Vector3(.14, 2.0, .12), Vector3(.25, 3.0, .24), .03)], glow = [bx.call(Vector3(.14, .34, .10), Vector3(-.18, 1.4, .52), .03), bx.call(Vector3(.14, .34, .10), Vector3(.02, 1.4, .52), .03), bx.call(Vector3(.14, .34, .10), Vector3(.22, 1.4, .52), .03)]},
		uplink = {hull = [bx.call(Vector3(1.5, .9, .7), Vector3(0, .45, .5), .08)], trim = [bx.call(Vector3(1.6, .1, .85), Vector3(0, .95, .52), .03), bx.call(Vector3(1.3, .8, .08), Vector3(0, 1.55, .28), .03), bx.call(Vector3(.10, 1.4, .10), Vector3(.62, 2.3, .3), .03)], glow = [bx.call(Vector3(1.15, .64, .02), Vector3(0, 1.55, .33), .01), bx.call(Vector3(.34, .34, .05), Vector3(.62, 3.0, .32), .02), bx.call(Vector3(.9, .02, .3), Vector3(0, 1.01, .6), .005)]},
		socket = {hull = [bx.call(Vector3(1.2, 1.9, .5), Vector3(0, .95, .42), .08)], trim = [bx.call(Vector3(.62, 1.05, .10), Vector3(0, 1.05, .68), .04), bx.call(Vector3(.2, 2.0, .16), Vector3(-.35, 2.9, .3), .04), bx.call(Vector3(.2, 2.0, .16), Vector3(.35, 2.9, .3), .04)], glow = [bx.call(Vector3(.05, 1.1, .05), Vector3(-.36, 1.05, .72), .01), bx.call(Vector3(.05, 1.1, .05), Vector3(.36, 1.05, .72), .01)]}}[kind] as Dictionary
	var m := MeshInstance3D.new()
	m.mesh = Level.forge(parts, mats)
	n.add_child(m)
	if kind != "breaker": g.level.solid(Vector3(1.4, 2, .8), n.transform * Transform3D(Basis(), Vector3(0, 1, .45)))
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.5
	l.omni_range = 4
	n.add_child(l)
	l.position = Vector3(0, 1.7, 1.2)
	g.things.append({kind = kind, node = n, spin = null, what = "", pos = n.position + n.basis.z * .8, lamp = l, mesh = m, mats = mats, parts = parts})
func settle(o: Dictionary) -> void: # a finished device turns green and stops asking
	g.things.erase(o)
	var c := Color(.4, 1, .5)
	var mats: Dictionary = o.mats.duplicate()
	mats.glow = Fx.glow_mat(c, 2.2)
	o.mesh.mesh = Level.forge(o.parts, mats)
	o.lamp.light_color = c
func quiet_here(o: Dictionary) -> bool: # nothing left to fight in this room
	var r := g.level.room_at(o.pos)
	return r == null or r.state == 2
func prompt(o: Dictionary) -> String:
	if o.kind != "downed" and not quiet_here(o): return ""
	match o.kind:
		"pod": return "Free %s" % o.who.title() if g.crew.size() < Crew.CAP else "Four is all you can look after"
		"downed": return "Help %s up" % o.who.title()
		"breaker": return "Reset the breaker"
		"uplink": return "Call home" if hot.is_empty() else ""
		"disc": return "Take the flight recorder"
		"fuel": return "Pick up the fuel cell"
		"socket": return "Fit the fuel cell" if carry else "Needs a fuel cell"
		"sample", "pot": return g.flu.prompt(o)
	return ""
func can(o: Dictionary) -> bool: return prompt(o) not in ["", "Needs a fuel cell", "Four is all you can look after"]
func use(o: Dictionary) -> void:
	if not can(o):
		if prompt(o) != "": Sfx.play("nope", -6)
		return
	match o.kind:
		"pod":
			g.held.erase(o.who)
			o.who.free_()
			did("rescue")
		"downed": o.who.lift_up()
		"breaker":
			settle(o)
			Sfx.at("breaker", o.pos + Vector3.UP, 0)
			did("breakers")
		"uplink":
			hot = o
			hot_t = 0
			hot_gap = 1.5
			Sfx.at("poweron", o.pos + Vector3.UP, -6, 1.4)
			g.hud.say("Calling home", "Stay close until it gets through")
		"disc", "fuel":
			g.things.erase(o)
			o.node.queue_free()
			Sfx.play("disc", -4, 1.0 if o.kind == "disc" else .7)
			if o.kind == "fuel":
				carry = true
				g.hud.say("Fuel cell", "Take it to the socket on your map")
			else: did("discs")
		"socket":
			carry = false
			settle(o)
			Sfx.at("poweron", o.pos + Vector3.UP, 0)
			did("fuel")
		"sample", "pot": g.flu.use(o)
func did(k: String, n := 1) -> void:
	for m in list:
		if m.k != k or m.done: continue
		m.n += n
		if m.n >= m.need: finish(m)
		else:
			toast = "%s   %d of %d" % [m.name, m.n, m.need]
			toast_t = 2.6
		return
func finish(m: Dictionary) -> void:
	m.done = true
	m.at = g.clock
	g.stats.jobs += 1
	var pay: int = 300 + 100 * mini(g.deck, 8)
	g.horde.earn(pay)
	g.stats.salvage += 12 + 4 * mini(g.deck, 8)
	Sfx.play("mission", -3)
	toast = "%s done   +%d points" % [m.name, pay]
	if g.mode == "evac":
		g.left += 60
		toast += "   +1 minute"
	toast_t = 4
	if g.player.is_inside_tree(): g.horde.put_drop(g.level.random_near(g.player.global_position, 3))
	if g.outbreak:
		next_round = g.horde.round_ + 2
		return
	if not done_all and list.size() > 1 and list.all(func(x): return x.done):
		done_all = true
		g.picks.append(.35)
		g.hud.say("Every job done", "Choose a better upgrade")
# ---------- what the run tells us ----------
func entered(r: Level.Room) -> void: # a fight is starting
	entered_at = g.stats.time
	if r == prey_room:
		var a := g.spawn("heavy" if g.deck > 0 else "stalker", r, true)
		a.maxhp *= 1.5
		a.hp = a.maxhp
		a.set_meta("wanted", true)
		var m: Dictionary = list.filter(func(x): return x.k == "bounty")[0]
		g.hud.say(m.name, "There's a price on this one")
func cleared(_r: Level.Room) -> void: if g.stats.time - entered_at < 35: did("sweep")
func on_kill(a: Alien, hd: bool) -> void:
	if a.has_meta("wanted"): did("bounty")
	if hd and not g.horde.helper: did("sharp")
func spots(m: Dictionary) -> Array: # where this job wants you
	if m.done: return []
	match m.k:
		"rescue": return g.things.filter(func(o): return o.kind == "pod").map(func(o): return o.pos)
		"nests": return g.targets.map(func(n): return n.global_position)
		"bounty": return [prey_room.center] if prey_room and prey_room.state == 0 else g.aliens.filter(func(a): return a.has_meta("wanted")).map(func(a): return a.global_position)
		"fuel": return g.things.filter(func(o): return o.kind == ("socket" if carry else "fuel")).map(func(o): return o.pos)
	var kind: String = {breakers = "breaker", discs = "disc", uplink = "uplink"}.get(m.k, "")
	return g.things.filter(func(o): return o.kind == kind).map(func(o): return o.pos) if kind else []
func goal(): # for the test player
	for o in g.things: if o.kind == "downed": return o.pos
	for m in list:
		if m.k == "rescue" and g.crew.size() >= Crew.CAP: continue
		var best = null
		for s in spots(m): if best == null or s.distance_to(g.player.global_position) < best.distance_to(g.player.global_position): best = s
		if best != null: return best
	return null
func _physics_process(d: float) -> void:
	if g.state != "play" or g.player == null or g.player.dead: return
	toast_t -= d
	for o in g.things.duplicate(): if o.kind == "disc" and Vector2(o.pos.x - g.player.global_position.x, o.pos.z - g.player.global_position.z).length() < 1.2: use(o)
	if g.outbreak and g.mode == "outbreak" and g.horde.round_ >= next_round and list.all(func(x): return x.done):
		list.clear()
		var pool := ["sharp", "uplink", "discs", "nests", "breakers"]
		pool.shuffle()
		for k in pool:
			if add(k):
				g.hud.say("New job: %s" % list[0].name, list[0].text)
				break
	if hot.is_empty(): return
	var close: bool = hot.pos.distance_to(g.player.global_position) < 9
	if close: hot_t += d
	hot_gap -= d
	if hot_gap <= 0 and close and g.aliens.size() < 9:
		hot_gap = 2.4
		var r := g.level.room_at(hot.pos)
		if r: g.spawn("husk" if randf() < .75 else "scout", r)
	if hot_t >= 20:
		settle(hot)
		hot = {}
		did("uplink")
# ---------- on screen ----------
func paint(h: Hud) -> void:
	var S := h.draw_.size
	var p := g.player
	var y := 262.0
	if g.flu: y = g.flu.paint(h, y)
	if g.mode == "evac":
		var c := Hud.INK if g.left > 60 else Hud.RED
		h.text(Vector2(S.x - 38, y + 8), "%d:%02d" % [int(maxf(0, g.left)) / 60, int(maxf(0, g.left)) % 60], 40, c, 2, h.bold)
		h.text(Vector2(S.x - 38, y + 34), "%d home   %d with you   %d still held" % [g.stats.saved, g.crew.size(), g.held.size()], 18, Hud.DIM, 2)
		y += 70
	if g.mode == "guns":
		h.text(Vector2(S.x - 38, y + 8), "Gun %d of %d" % [mini(g.rung + 1, Modes.RUNGS), Modes.RUNGS], 28, Hud.INK, 2, h.bold)
		h.text(Vector2(S.x - 38, y + 34), "%d more kill%s   %s" % [3 - g.rung_n, "" if g.rung_n == 2 else "s", Hud.clock_(g.stats.time)], 18, Hud.DIM, 2)
	var seen := list.filter(func(m): return not m.done or g.clock - m.at < 6)
	if seen: h.draw_.draw_rect(Rect2(S.x - 330, y - 24, 306, seen.size() * 50 + 6), Color(.01, .03, .04, .5))
	for m in seen:
		var c := GOLD if not m.done else Hud.LIME
		h.text(Vector2(S.x - 38, y), m.name, 19, c, 2, h.bold)
		var n: String = "Done" if m.done else m.text + ("   %d/%d" % [m.n, m.need] if m.need > 1 else "")
		if m.k == "uplink" and hot and not m.done: n = "Holding   %d%%" % int(hot_t * 5)
		if m.k == "fuel" and carry: n = "Find the socket"
		h.text(Vector2(S.x - 38, y + 21), n, 17, Hud.DIM.lightened(.2), 2)
		y += 50
	var marks := []
	for m in list: for s in spots(m): marks.append([s, GOLD])
	if g.flu: marks.append_array(g.flu.marks())
	for o in g.things: if o.kind == "lift": marks.append([o.pos, Hud.LIME])
	for m in marks:
		var at: Vector3 = m[0] + Vector3.UP * 1.9
		var far := at.distance_to(p.eye())
		if far < 5 or p.cam.is_position_behind(at): continue
		var q := p.cam.unproject_position(at)
		if q.x < 0 or q.x > S.x or q.y < 0 or q.y > S.y: continue
		var a := .85 if q.distance_to(S / 2) > 90 else .3
		h.draw_.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -8), q + Vector2(8, 0), q + Vector2(0, 8), q + Vector2(-8, 0)]), Color(m[1], a))
		h.text(q + Vector2(0, 26), "%d m" % far, 16, Color(m[1], a), 1)
	if toast_t > 0: h.text(Vector2(S.x / 2, S.y * .34), toast, 24, Color(GOLD, clampf(toast_t, 0, 1)), 1, h.bold)
	for c in g.crew + g.held: if is_instance_valid(c): c.paint(h)
	if hot:
		h.bar(Vector2(S.x / 2 - 150, 92), Vector2(300, 8), hot_t / 20, Color(.4, .85, 1))
		if hot.pos.distance_to(p.global_position) >= 9: h.text(Vector2(S.x / 2, 124), "Get back to the uplink", 20, Hud.RED, 1, h.bold)
