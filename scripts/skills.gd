class_name Skills extends Node
## Five trees grown with points earned from kills, wiped after every run. One ultimate per run.
## A skill is [name, what it does, what must be owned first (any one of them), column, row].
const TREES := {
	gun = ["Gunslinger", "Aim well, shoot fast", Color(1, .66, .26), {
		steady = ["Steady hands", "+20% damage while you aim down the sights", [], 1, 0],
		header = ["Quick loader", "Headshot kills put 3 rounds back in the gun", ["steady"], 0, 1],
		fresh = ["Fresh magazine", "The first 3 shots after a reload do 50% more", ["steady"], 2, 1],
		skip = ["Ricochet", "Headshots skip to another grey for 60% damage", ["header"], 0, 2],
		roll = ["On a roll", "Each kill adds 7% fire rate for 5 s, up to 35%", ["fresh"], 2, 2],
		deadeye = ["Dead Eye", "7 s: every hit is a headshot and shots cost no ammo", ["skip", "roll"], 1, 3]}],
	storm = ["Stormcaller", "Let lightning do the work", Color(.42, .74, 1), {
		static_ = ["Static", "Every 5th hit arcs lightning to 2 greys", [], 1, 0],
		ground = ["Grounding", "Greys struck by lightning slow down for 2 s", ["static_"], 0, 1],
		wire = ["Live wire", "Dashing shocks every grey you pass", ["static_"], 2, 1],
		over = ["Overload", "Shocked greys burst when they die", ["ground"], 0, 2],
		cap = ["Capacitor", "Each lightning strike refills 4 shield", ["wire"], 2, 2],
		tempest = ["Tempest", "8 s: lightning strikes the greys around you", ["over", "cap"], 1, 3]}],
	eng = ["Engineer", "Build friends that shoot", Color(.36, .95, .82), {
		drone = ["Welded drone", "A drone follows you and shoots greys", [], 1, 0],
		clock = ["Overclock", "Your drones fire twice as fast", ["drone"], 0, 1],
		scrap = ["Scavenger", "Every kill finds ammo for the gun you hold", ["drone"], 2, 1],
		twin = ["Twin build", "One more drone", ["clock"], 0, 2],
		mend = ["Field medic", "Your drones slowly heal you, even in the middle of a fight", ["scrap"], 2, 2],
		sentry = ["Sentry gun", "20 s: set down a turret that shreds greys", ["twin", "mend"], 1, 3]}],
	brawl = ["Brawler", "Get close, stay standing", Color(1, .40, .34), {
		fists = ["Iron fists", "Melee hits twice as hard, and melee kills heal 10", [], 1, 0],
		slam = ["Shockwave", "Melee hits every grey around you", ["fists"], 0, 1],
		skin = ["Thick skin", "+40 health, and heal 40", ["fists"], 2, 1],
		rage = ["Berserk", "Below half health: +30% damage and 15% speed", ["slam"], 0, 2],
		blood = ["Bloodlust", "Kills close to you heal 6", ["skin"], 2, 2],
		rampage = ["Rampage", "8 s: take 60% less damage, run faster, melee hits x3", ["rage", "blood"], 1, 3]}],
	void_ = ["Void walker", "Borrow what the greys can do", Color(.76, .50, 1), {
		phase = ["Phase step", "Your dash recharges 30% sooner", [], 1, 0],
		after = ["Afterimage", "+45% damage for 2 s after a dash", ["phase"], 0, 1],
		mark = ["Mind rot", "Greys you hit take 18% more damage for 4 s", ["phase"], 2, 1],
		reset = ["Slipstream", "A kill makes your dash ready at once", ["after"], 0, 2],
		spread = ["Contagion", "A marked grey hurts and marks others as it dies", ["mark"], 2, 2],
		hole = ["Singularity", "5 s: open a black hole where you look", ["reset", "spread"], 1, 3]}]}
const ULT := {deadeye = 7.0, tempest = 8.0, sentry = 20.0, rampage = 8.0, hole = 5.0}
const REST := 45.0
var g: Game
var have := {}
var points := 0
var level := 0
var xp := 0
var ult := ""
var left := 0.0 # seconds the ultimate has still to run
var cool := 0.0
var hits := 0
var fresh := 0
var streak := 0
var streak_t := 0.0
var after := 0.0
var beat := 0.0
var note := ""
func _init() -> void:
	g = Game.me
	process_physics_priority = 1
static func all() -> Dictionary:
	var out := {}
	for t in TREES: for k in TREES[t][3]: out[k] = TREES[t][3][k]
	return out
static func tree_of(k: String) -> String:
	for t in TREES: if TREES[t][3].has(k): return t
	return ""
static func route() -> Array: # what the AI goes for: one tree to its ultimate, then the rest of it, then a second
	var plans := {eng = ["drone", "clock", "twin", "sentry", "scrap", "mend"], storm = ["static_", "wire", "cap", "tempest", "ground", "over"], void_ = ["phase", "mark", "spread", "hole", "after", "reset"]}
	var l := plans.keys()
	l.shuffle()
	return plans[l[0]] + plans[l[1]].filter(func(k): return not ULT.has(k)) + ["steady", "fresh", "roll", "fists", "skin", "blood"]
func has(k: String) -> bool: return have.has(k)
func going(k: String) -> bool: return ult == k and left > 0
func need() -> int: return 18 + 6 * level
func lift() -> float: return 1 + .3 * g.deck + .12 * g.horde.round_ # keeps up with tougher greys
func why_not(k: String) -> String: # empty when it can be taken now
	var s: Array = all()[k]
	if has(k): return "You already have %s." % s[0]
	if ULT.has(k) and ult != "": return "One ultimate a run, and you chose %s." % all()[ult][0]
	if s[2] and not s[2].any(has): return "Take %s first." % " or ".join(s[2].map(func(x): return all()[x][0]))
	if points < 1: return "No skill points. Kills earn them."
	return ""
func learn(k: String) -> bool:
	note = why_not(k)
	if note != "":
		Sfx.play("dry", -8)
		return false
	points -= 1
	have[k] = true
	note = "%s learned." % all()[k][0]
	var p := g.player
	match k:
		"fists": p.st.melee += 1.0
		"skin":
			p.st.hpmax += 40.0
			p.hp += 40
		"phase": p.st.dash = maxf(.4, p.st.dash * .7)
		"drone", "twin": Drone.launch(g.stage.get_children().filter(func(n): return n is Drone).size())
	if ULT.has(k):
		ult = k
		note = "%s learned. Press %s to use it." % [all()[k][0], Pad.glyph("G", "D-pad down")]
	Sfx.play("upgrade", -8)
	return true
func gain(n: int) -> void:
	xp += n
	while xp >= need():
		xp -= need()
		level += 1
		points += 1
		Sfx.play("shieldup", -6, 1.4)
		if Game.bot and not Game.racing: _bot_learn()
func _bot_learn() -> void:
	var l := all().keys().filter(func(k): return why_not(k) == "")
	if l: learn(l[randi() % l.size()])
# ---------- what the skills change ----------
func power() -> float:
	var p := g.player
	var m := 1.0
	if has("steady") and p.ads > .6: m *= 1.2
	if fresh > 0: m *= 1.5
	if after > 0: m *= 1.45
	if has("rage") and p.hp < p.st.hpmax * .5: m *= 1.3
	return m
func haste() -> float: return 1 + .07 * streak if streak_t > 0 else 1.0
func speed() -> float: return (1.35 if going("rampage") else 1.0) * (1.15 if has("rage") and g.player.hp < g.player.st.hpmax * .5 else 1.0)
func guard() -> float: return .4 if going("rampage") else 1.0
func melee() -> float: return 3.0 if going("rampage") else 1.0
func near(at: Vector3, r: float, n: int, skip: Array = []) -> Array:
	var l := g.aliens.filter(func(a): return a.alive() and a.state != "spawn" and a.model.visible and not skip.has(a) and a.chest().distance_to(at) < r and g.wall(at, a.chest()).is_empty())
	l.sort_custom(func(a, b): return a.chest().distance_to(at) < b.chest().distance_to(at))
	return l.slice(0, n)
func harm(a: Alien, d: float, from: Vector3) -> void: # damage that is the skill's, not the gun's
	if not is_instance_valid(a) or not a.alive(): return
	var was := g.horde.helper
	g.horde.helper = true
	a.hurt(d, a.chest(), (a.chest() - from).normalized(), false)
	g.horde.helper = was
func arc(from: Vector3, a: Alien, d: float) -> void:
	var to := a.chest()
	var n := maxi(2, int(from.distance_to(to) / .8))
	var q := from
	for i in range(1, n + 1):
		var r := from.lerp(to, i / float(n)) + (Vector3(randf_range(-.2, .2), randf_range(-.2, .2), randf_range(-.2, .2)) if i < n else Vector3.ZERO)
		Fx.tracer(q, r, Color(.55, .8, 1), .028, .2)
		q = r
	Fx.flare(to, Color(.5, .75, 1), .7, .15)
	Sfx.at("raygun_hit", to, -9, 2.0)
	a.shocked = g.stats.time + 4
	if has("ground"): a.slow = maxf(a.slow, 2)
	if has("cap"): g.player.shield = minf(maxf(g.player.shield, g.player.st.shmax), g.player.shield + 4)
	harm(a, d, from)
func on_hit(a: Alien, hd: bool, d: float) -> void:
	if has("mark") and a.alive(): a.marked = g.stats.time + 4
	if hd and has("skip"):
		for o in near(a.chest(), 9, 1, [a]):
			Fx.tracer(a.head(), o.chest(), Color(1, .75, .35), .014, .12)
			harm(o, d * .6, a.head())
	if not has("static_"): return
	hits += 1
	if hits >= 5:
		hits = 0
		for o in near(a.chest(), 7, 2, [a]) if a.alive() else near(a.chest(), 7, 2): arc(a.chest(), o, 38 * lift())
		if a.alive(): arc(a.chest() + Vector3.UP, a, 38 * lift())
func on_kill(a: Alien, hd: bool) -> void:
	gain(mini(45, 2 + int(a.k.worth * (2 if a.elite else 1))))
	if cool > 0 and left <= 0: cool -= 1
	var p := g.player
	var mine := not g.horde.helper
	if hd and mine and has("header") and not g.horde.fists: p.ammo[p.gun] = mini(p.cap(p.gun), p.ammo[p.gun] + 3)
	if has("roll"):
		streak = mini(5, streak + 1) if streak_t > 0 else 1
		streak_t = 5
	if has("scrap") and p.spare[p.gun] >= 0: p.spare[p.gun] = mini(p.stock(p.gun) * 2, p.spare[p.gun] + maxi(1, roundi(p.cap(p.gun) * .15)))
	if has("reset"): p.dash_cd = 0
	var heal := 0
	if has("fists") and g.horde.fists: heal += 10
	if has("blood") and a.global_position.distance_to(p.global_position) < 6: heal += 6
	if heal: p.hp = minf(p.st.hpmax, p.hp + heal)
	var at := a.chest()
	if has("over") and a.shocked > g.stats.time:
		Fx.boom(at, 3.2, Color(.45, .72, 1))
		for o in near(at, 3.2, 9, [a]): harm(o, 55 * lift(), at)
	if has("spread") and a.marked > g.stats.time:
		Fx.ring(at, Color(.75, .45, 1), 5, .4)
		for o in near(at, 5, 9, [a]):
			o.marked = g.stats.time + 4
			harm(o, 40 * lift(), at)
func on_dash() -> void:
	if has("after"): after = 2
	if has("wire"):
		for i in 3: # sweep the path while the dash runs
			await get_tree().create_timer(.06, false).timeout
			if g.player == null or g.player.dead: return
			for o in near(g.player.chest(), 3.4, 6): if o.shocked < g.stats.time + 3.6: arc(g.player.chest() - Vector3.UP * .4, o, 45 * lift())
func on_melee() -> void:
	if not has("slam"): return
	var at := g.player.chest()
	Fx.ring(g.player.global_position + Vector3.UP * .3, Color(1, .45, .35), 4.2, .35)
	g.horde.fists = true
	for o in near(at, 4.2, 12):
		harm(o, 45 * g.player.st.melee * melee() * g.player.power(), at)
		if is_instance_valid(o) and o.alive():
			o.stagger += 60
			o.velocity += (o.global_position - g.player.global_position).normalized() * 6
	g.horde.fists = false
func fire_ult() -> void:
	if ult == "" or g.player == null or g.player.dead or g.state != "play": return
	if left > 0 or cool > 0:
		Sfx.play("dry", -8)
		return
	left = ULT[ult]
	cool = REST
	beat = 0
	var c: Color = TREES[tree_of(ult)][2]
	g.hud.flash_(c)
	g.hud.say(all()[ult][0], "")
	Sfx.play("roar" if ult == "rampage" else "beam", -4, 1.2)
	Pad.rumble(.6, .8, .3)
	Fx.ring(g.player.global_position + Vector3.UP * .3, c, 5, .5)
	if ult == "sentry":
		var f := Basis(Vector3.UP, g.player.yaw) * Vector3.FORWARD
		var w := g.wall(g.player.chest(), g.player.chest() + f * 2.4)
		var s := Sentry.new()
		s.life = left
		g.stage.add_child(s)
		s.global_position = g.player.global_position * Vector3(1, 0, 1) + f * (1.8 if w.is_empty() else maxf(.5, g.player.chest().distance_to(w.position) - .6))
	if ult == "hole":
		var from := g.player.eye()
		var to := from + g.player.look() * 14
		var w := g.wall(from, to)
		var h := g.trace(from, w.position if w else to, .3, [])
		var b := Hole.new()
		b.life = left
		g.stage.add_child(b)
		b.global_position = (h.pos if h else (w.position + w.normal * 1.2 if w else to)) as Vector3
		b.global_position.y = clampf(b.global_position.y, 1.2, 2.2)
func _physics_process(d: float) -> void:
	var p := g.player
	if p == null or p.dead or g.state != "play": return
	streak_t -= d
	after -= d
	left -= d
	if left <= 0: cool -= d
	if has("mend"): p.hp = minf(p.st.hpmax, p.hp + 2 * d)
	if going("tempest"):
		beat -= d
		if beat <= 0:
			beat = .32
			var l := near(p.eye(), 18, 5)
			if l:
				var a: Alien = l[randi() % l.size()]
				arc(a.chest() + Vector3(randf_range(-.6, .6), 2.2, randf_range(-.6, .6)), a, 70 * lift())
	if Game.bot and ult != "" and cool <= 0 and left <= 0 and near(p.eye(), 14, 3).size() >= 2: fire_ult()
# ---------- on screen ----------
func paint(h: Hud) -> void:
	var S := h.draw_.size
	var c := Color(.76, .62, 1)
	h.bar(Vector2(44, S.y - 138), Vector2(300, 4), xp / float(need()), c)
	h.text(Vector2(344, S.y - 146), "Level %d" % level, 16, Hud.DIM, 2)
	var x := 372.0
	if ult != "":
		var m := Vector2(398, S.y - 62)
		var t: Color = TREES[tree_of(ult)][2]
		h.draw_.draw_circle(m, 27, Color(.02, .04, .05, .7))
		var v: float = left / ULT[ult] if left > 0 else 1 - maxf(0, cool) / REST
		h.draw_.draw_arc(m, 25, -PI / 2, -PI / 2 + TAU * clampf(v, .001, 1), 48, t if left > 0 or cool <= 0 else Color(t, .45), 5, true)
		if left <= 0 and cool > 0: h.text(m + Vector2(0, 7), str(ceili(cool)), 20, Hud.DIM, 1, h.bold)
		else: h.text(m + Vector2(0, 7), Pad.glyph("G", "↓"), 21, t if left > 0 else Color.WHITE, 1, h.bold)
		x = 438
	if points > 0:
		var a := .72 + .28 * sin(g.clock * 4)
		var s := "%s   %d skill point%s" % [Pad.glyph("Tab", "View"), points, "" if points == 1 else "s"]
		h.draw_.draw_rect(Rect2(x - 10, S.y - 82, h.bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 20, 40), Color(.03, .02, .07, .82))
		h.text(Vector2(x, S.y - 54), s, 22, Color(c.lightened(.35), a), 0, h.bold)
func open() -> void:
	note = ""
	show()
func show() -> void:
	var h := g.hud
	h.wipe_page()
	h.keep = true
	h.back = g.close_skills
	h.shade(.86)
	var top := Control.new()
	top.set_anchors_preset(Control.PRESET_CENTER)
	h.page.add_child(top)
	var put := func(l: Control, at: Vector2, z: Vector2) -> Control:
		l.position = at
		l.size = z
		return l
	put.call(h.label(top, "Skill trees", 46, Hud.INK, true), Vector2(-750, -420), Vector2(500, 60))
	var pt := h.label(top, "%d skill point%s" % [points, "" if points == 1 else "s"], 30, Color(.84, .74, 1) if points else Hud.DIM, true)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	put.call(pt, Vector2(250, -408), Vector2(500, 40))
	put.call(h.label(top, "Kills earn skill points. Go deep in one tree or mix them. You can have one ultimate, and it all resets after the run.", 18, Hud.DIM), Vector2(-750, -362), Vector2(1100, 26))
	var i := 0
	for t in TREES:
		var tr: Array = TREES[t]
		var c: Color = tr[2]
		var x := -750.0 + i * 304
		i += 1
		var n: int = tr[3].keys().filter(has).size()
		var bg := Panel.new()
		bg.add_theme_stylebox_override("panel", Hud.boxy(Color(c.darkened(.88), .75), Color(c, .75 if n else .22), 1, 8))
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(bg)
		put.call(bg, Vector2(x, -322), Vector2(284, 616))
		put.call(h.label(top, tr[0], 25, c, true), Vector2(x + 14, -314), Vector2(256, 32))
		put.call(h.label(top, tr[1], 16, Hud.DIM), Vector2(x + 14, -284), Vector2(256, 22))
		var box := func(k: String) -> Rect2:
			var s: Array = tr[3][k]
			var wide: bool = s[3] == 1
			return Rect2(x + (10.0 if wide else (10.0 if s[3] == 0 else 146.0)), -250 + s[4] * 152, 264 if wide else 128, 132 if s[4] in [1, 2] else (92 if s[4] == 0 else 100))
		var ys := [-250.0, -138.0, 14.0, 166.0]
		var place := func(k: String) -> Rect2:
			var r: Rect2 = box.call(k)
			r.position.y = ys[tr[3][k][4]] + (12.0 if tr[3][k][4] == 3 else 0.0)
			return r
		for k in tr[3]: # the lines between them
			for q in tr[3][k][2]:
				var a: Rect2 = place.call(q)
				var b: Rect2 = place.call(k)
				var bar := ColorRect.new()
				bar.color = c if has(q) and has(k) else (Color(c, .55) if has(q) else Color(c, .16))
				bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
				top.add_child(bar)
				var cx := a.get_center().x if a.size.x < 200 else b.get_center().x
				put.call(bar, Vector2(cx - 2, a.end.y), Vector2(4, b.position.y - a.end.y))
		for k in tr[3]:
			var r: Rect2 = place.call(k)
			top.add_child(_node(h, k, tr[3][k], c, r))
	var f := h.label(top, note, 20, Color(1, .85, .45))
	put.call(f, Vector2(-750, 366), Vector2(1000, 30))
	var hint := h.label(top, Pad.glyph("Tab to go back", "D-pad to move    A learn    B back"), 17, Hud.DIM)
	put.call(hint, Vector2(-750, 394), Vector2(900, 26))
	var b := h.button(top, "Back to the fight", g.close_skills, true)
	put.call(b, Vector2(530, 364), Vector2(220, 52))
	b.remove_meta("main")
func _node(h: Hud, k: String, s: Array, c: Color, r: Rect2) -> Button:
	var b := Button.new()
	var own := has(k)
	var can := why_not(k) == ""
	var fill := c.darkened(.62) if own else (Color(.05, .08, .09, .96) if can else Color(.03, .045, .05, .9))
	b.position = r.position
	b.size = r.size
	b.set_meta("skill", k)
	if can and not h.stops().any(func(o): return o.has_meta("main")): b.set_meta("main", true)
	b.add_theme_stylebox_override("normal", Hud.boxy(fill, c if own or can else Color(c, .22), 3 if can else (2 if own else 1), 8))
	b.add_theme_stylebox_override("hover", Hud.boxy(fill.lightened(.08), c.lightened(.3), 3, 8))
	b.add_theme_stylebox_override("pressed", Hud.boxy(fill.lightened(.15), Hud.INK, 3, 8))
	b.add_theme_stylebox_override("focus", Hud.boxy(Color(0, 0, 0, 0), Hud.INK, 5, 8))
	b.pressed.connect(func():
		learn(k)
		show())
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 10
	v.offset_right = -8
	v.offset_top = 8
	v.offset_bottom = -6
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	b.add_child(v)
	var dim := 1.0 if own or can else .55
	h.label(v, s[0], 19 if ULT.has(k) else 17, Color(Hud.INK, dim), true)
	h.label(v, s[1], 15, Color(Hud.DIM.lightened(.25 if own or can else 0.0), maxf(.72, dim)))
	if ULT.has(k) or own: h.label(v, ("Learned" if own else "Ultimate"), 14, Color(c, 1.0 if own or can else .6), true)
	return b
