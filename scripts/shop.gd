class_name Shop
## The Workshop: refits that last for ever, supplies for one run, contracts that pay you to suffer, and gun mastery.
const ROWS := [["Suit", ["body", "cell", "weave", "step", "field", "switch"]], ["Guns", ["arms", "barrel", "clip", "oil", "eye", "bench"]], ["Station", ["draft", "reroll", "charm", "purse", "rack", "drone"]]]
const REFITS := { # name, what each level does, prices, stat changes a level
	body = ["Tougher suit", "+10 health", [40, 80, 140, 220, 320], {hpmax = 10.0}],
	cell = ["Spare shield cell", "+8 shield", [40, 80, 140, 220, 320], {shmax = 8.0}],
	weave = ["Woven lining", "Take 4% less damage", [90, 180, 300], {armor = .04}],
	step = ["Tuned servos", "Move 4% faster", [70, 140, 240], {speed = .04}],
	field = ["Field surgeon", "Kills heal 1.5 health", [160, 340], {leech = 1.5}],
	switch = ["Dead man's switch", "Survive one killing blow each run", [600], {second = 1}],
	arms = ["Gun locker", "Begin with a second gun", [250], {}],
	barrel = ["Machined barrels", "+4% damage", [60, 120, 200, 300, 420], {dmg = .04}],
	clip = ["Extended magazines", "+10% magazine size", [70, 140, 240], {mag = .10}],
	oil = ["Oiled actions", "Reload 10% faster", [60, 120, 200], {reload = .10}],
	eye = ["Range time", "+10% headshot damage", [70, 140, 240], {crit = .10}],
	bench = ["Bench mark", "The Overcharger costs 25% less", [350], {}],
	draft = ["Field kit", "Begin with an upgrade card", [150, 400], {}],
	reroll = ["Second opinion", "One more card reroll a deck", [80, 160, 300], {}],
	charm = ["Lucky charm", "Better upgrade cards", [100, 220, 380], {luck = .035}],
	purse = ["Deep purse", "Begin with 250 more points", [60, 130, 220], {}],
	rack = ["Cargo rack", "Pack one more supply", [180, 420], {}],
	drone = ["Drone bay", "Your own drone, every run", [900], {}]}
const SUPPLIES := { # name, what it does, price, colour
	stim = ["Stim pack", "+50 health", 40, Color(1, .36, .32)],
	plate = ["Ablative shield", "+50 shield", 40, Color(.46, .78, 1)],
	magnet = ["Salvage magnet", "+35% salvage from this run", 60, Color(1, .82, .35)],
	key = ["Crate key", "Your first mystery crate is free", 45, Color(.45, .85, 1)],
	advance = ["Pay advance", "Begin with 1000 more points", 60, Color(1, .82, .35)],
	panic = ["Panic charge", "Blasts everything near you when you are almost dead", 55, Color(1, .55, .2)],
	foil = ["Foil pack", "Your first 3 card draws are all rare or better", 90, Color(.45, 1, .52)],
	sample = ["Free sample", "Begin with a random machine perk", 90, Color(.80, .45, 1)],
	loaded = ["Smuggled crate", "Begin with a Rifle or a Ray Gun", 110, Color(.45, 1, .5)],
	hot = ["Hot sidearm", "Your pistol starts overcharged", 120, Color(.72, .40, 1)],
	drone = ["Hired drone", "Hovers beside you and shoots greys", 140, Color(.5, .9, 1)]}
const CONTRACTS := { # name, the catch, salvage bonus
	swarm = ["Full house", "40% more greys everywhere", .50],
	fast = ["Double time", "Greys move 25% faster", .40],
	dark = ["Lights out", "The station is nearly dark", .35],
	bare = ["No shield", "Your shield is gone for the whole run", .45],
	glass = ["Glass suit", "You have half your health", .60]}
const RANKS := [25, 75, 150, 300, 600]
const FINISH := [["Factory", Color(0, 0, 0)], ["Frost", Color(.03, .13, .25)], ["Ember", Color(.27, .06, .0)], ["Acid", Color(.05, .22, .02)], ["Rose", Color(.26, .03, .13)], ["Gold", Color(.62, .42, .07)]]
const BLIND := 50
static func m() -> Dictionary: return Game.me.meta
static func has(k: String) -> int: return m().perks.get(k, 0)
static func slots() -> int: return 3 + has("rack")
static func cost(k: String) -> int: return SUPPLIES[k][2] / (2 if m().deals.has(k) else 1)
static func pay(n: int) -> bool:
	if m().salvage < n:
		Sfx.play("nope", -6)
		return false
	m().salvage -= n
	Sfx.play("cash", -6)
	return true
static func refit(k: String) -> void:
	var n := has(k)
	if n >= REFITS[k][2].size() or not pay(REFITS[k][2][n]): return
	m().perks[k] = n + 1
	Sfx.play("upgrade", -8)
	Game.me.save()
static func supply(k: String) -> void: # click again to put it back
	if m().temp.has(k):
		m().salvage += m().temp[k]
		m().temp.erase(k)
		Sfx.play("tick", -4)
	elif m().temp.size() >= slots():
		Sfx.play("nope", -6)
		return
	elif pay(cost(k)): m().temp[k] = cost(k)
	Game.me.save()
static func blind() -> String: # an unlabelled box: cheap, but you get what you get
	var pool := SUPPLIES.keys().filter(func(k): return not m().temp.has(k))
	if pool.is_empty() or m().temp.size() >= slots():
		Sfx.play("nope", -6)
		return ""
	if not pay(BLIND): return ""
	var k: String = pool[randi() % pool.size()]
	m().temp[k] = 0
	Sfx.play("boxopen", -4)
	Game.me.save()
	return k
static func sign_up(k: String) -> void:
	if m().contracts.has(k): m().contracts.erase(k)
	else: m().contracts.append(k)
	Sfx.play("tick", -4)
	Game.me.save()
static func bonus(contracts: Array, temp) -> float:
	var x := 1.0
	for k in contracts: x += CONTRACTS[k][2]
	return x + (.35 if temp.has("magnet") else 0.0)
static func new_deals() -> void:
	var l := SUPPLIES.keys()
	l.shuffle()
	m().deals = l.slice(0, 2)
static func rank(g: String) -> int:
	var n: int = m().kills.get(g, 0)
	return RANKS.filter(func(r): return n >= r).size()
static func finish(g: String) -> int: return mini(m().paint.get(g, 0), rank(g))
static func next_finish(g: String) -> void:
	m().paint[g] = (finish(g) + 1) % (rank(g) + 1)
	Game.me.save()
static func scored(g: String) -> void:
	var was := rank(g)
	m().kills[g] = m().kills.get(g, 0) + 1
	if rank(g) > was:
		Sfx.play("upgrade", -5)
		Game.me.hud.say("%s mastery %d" % [Player.GUNS[g].name, rank(g)], "+4%% damage for good, and the %s finish" % FINISH[rank(g)][0])
## Everything that has to be in place before the player is filled up.
static func fit(st: Dictionary) -> void:
	for k in REFITS: for s in REFITS[k][3]: st[s] += REFITS[k][3][s] * has(k)
	var g := Game.me
	if g.on("stim"): st.hpmax += 50
	if g.on("plate"): st.shmax += 50
	if g.on("glass"): st.hpmax = roundf(st.hpmax / 2)
	if g.on("bare"): st.shmax = 0.0
## And everything that comes after.
static func kit(p: Player, h: Horde) -> void:
	var g := Game.me
	h.points += 250 * has("purse") + (1000 if g.on("advance") else 0)
	h.free_box = g.on("key")
	g.foil = 3 if g.on("foil") else 0
	if g.on("hot"): p.pack("Pistol")
	if has("arms") and not (g.outbreak and g.on("loaded")): p.give(Arsenal.pick(0, ["Pistol"], 0, 1))
	if g.on("loaded"): p.give(["Rifle", "RayGun"][randi() % 2])
	if g.on("sample"): h.grant(["lung", "quick", "twin", "legs"][randi() % 4])
	for i in has("drone") + int(g.on("drone")): Drone.launch(i)
# ---------- the screen ----------
static var tab := 0
static var chosen := "Pistol"
static var note := ""
static func show(h: Hud) -> void:
	h.wipe_page()
	h.shop = true
	h.back = h.show_title
	h.shade(.80)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.offset_left = -750
	root.offset_right = 750
	root.offset_top = -430
	root.offset_bottom = 430
	root.add_theme_constant_override("separation", 14)
	h.page.add_child(root)
	var top := HBoxContainer.new()
	root.add_child(top)
	h.label(top, "Workshop", 48, Hud.INK, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.label(top, "%d salvage" % m().salvage, 34, Color(1, .82, .35), true).autowrap_mode = TextServer.AUTOWRAP_OFF
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	root.add_child(tabs)
	var names := ["Refits", "Supplies", "Contracts", "Gun mastery"]
	for i in 4:
		var b := h.button(tabs, names[i], func():
			tab = i
			note = ""
			show(h), i == tab)
		b.custom_minimum_size.x = 210
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.label(root, [ "Bolted on for good. Every run from now on starts with these.", "Packed for your next run only, then used up. %d of %d packed. Click one again to put it back." % [m().temp.size(), slots()], "Sign any you dare. Each makes runs harder and pays more salvage, until you cross it out.", "Kills with a gun make it hit harder for good, and unlock a finish. Every rank adds 4% damage."][tab] if note == "" else note, 20, Hud.DIM if note == "" else Hud.LIME)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)
	[_refits, _supplies, _contracts, _mastery][tab].call(h, body)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	root.add_child(foot)
	var going: Array = m().temp.keys().map(func(k): return SUPPLIES[k][0]) + m().contracts.map(func(k): return CONTRACTS[k][0])
	h.label(foot, "%sNext run: %s%s" % [Pad.glyph("", "LB / RB change tab    B back\n"), ", ".join(going) if going else "nothing packed", "     Salvage x%.2f" % bonus(m().contracts, m().temp) if bonus(m().contracts, m().temp) > 1 else ""], 18, Hud.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.button(foot, "Start a run", Game.me.begin, true)
	h.button(foot, "Outbreak", Game.me.begin.bind(true), true)
	h.button(foot, "Back", h.show_title)
static func line(to: Node, gap := 12) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	to.add_child(r)
	return r
static func card(h: Hud, to: Node, title: String, text: String, foot: String, c: Color, lit: bool, dim: bool, f: Callable, size := Vector2(240, 158)) -> VBoxContainer:
	var b := Button.new()
	b.custom_minimum_size = size
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", Hud.boxy(Color(c.r * .16, c.g * .16, c.b * .16, .97) if lit else Color(.05, .08, .09, .95), Color(c, 1.0 if lit else .4), 2, 12))
	b.add_theme_stylebox_override("hover", Hud.boxy(Color(c.r * .2, c.g * .2, c.b * .2, 1), c, 3, 12))
	b.add_theme_stylebox_override("pressed", Hud.boxy(Color(.12, .19, .20, 1), Hud.INK, 3, 12))
	b.add_theme_stylebox_override("focus", Hud.boxy(Color(0, 0, 0, 0), Hud.INK, 5, 12))
	if f.is_valid(): b.pressed.connect(f)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "top", "right", "bottom"]: v.set("offset_" + s, 13 if s in ["left", "top"] else -11)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	b.add_child(v)
	h.label(v, title, 21, Hud.INK if not dim else Hud.DIM, true)
	h.label(v, text, 16, Hud.DIM.lightened(.15)).size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.label(v, foot, 17, c if not dim else Hud.DIM, true)
	to.add_child(b)
	return v
static func pips(v: Node, n: int, top: int, c: Color) -> void:
	var r := line(v, 5)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in top:
		var p := ColorRect.new()
		p.custom_minimum_size = Vector2(24, 6)
		p.color = c if i < n else Color(.25, .31, .33)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(p)
static func _refits(h: Hud, to: Node) -> void:
	var tone := [Hud.BLUE, Color(1, .62, .35), Hud.LIME]
	for i in 3:
		h.label(to, ROWS[i][0], 20, tone[i], true)
		var r := line(to)
		for k in ROWS[i][1]:
			var u: Array = REFITS[k]
			var n := has(k)
			var full: bool = n >= u[2].size()
			var v := card(h, r, u[0], u[1] + (" a level" if u[2].size() > 1 else ""), "Fitted" if full else "%d salvage" % u[2][n], tone[i], n > 0, not full and m().salvage < u[2][n], func():
				refit(k)
				show(h))
			pips(v, n, u[2].size(), tone[i])
static func _supplies(h: Hud, to: Node) -> void:
	var r: HBoxContainer
	var l := SUPPLIES.keys()
	for i in 12:
		if i % 4 == 0: r = line(to)
		if i == 11:
			card(h, r, "Unlabelled box", "A random supply, sight unseen. No refunds", "%d salvage" % BLIND, Hud.INK, false, m().salvage < BLIND or m().temp.size() >= slots(), func():
				var k := blind()
				note = "Inside the box: %s. %s." % [SUPPLIES[k][0], SUPPLIES[k][1]] if k else ""
				show(h), Vector2(350, 160))
			continue
		var k: String = l[i]
		var u: Array = SUPPLIES[k]
		var on: bool = m().temp.has(k)
		card(h, r, u[0], u[1], "Packed" if on else ("%d salvage%s" % [cost(k), "   half price, this run only" if m().deals.has(k) else ""]), u[3], on, not on and (m().salvage < cost(k) or m().temp.size() >= slots()), func():
			note = ""
			supply(k)
			show(h), Vector2(350, 160))
static func _contracts(h: Hud, to: Node) -> void:
	var r := line(to)
	for k in CONTRACTS:
		var u: Array = CONTRACTS[k]
		var on: bool = m().contracts.has(k)
		card(h, r, u[0], u[1], "+%d%% salvage\n%s" % [roundi(u[2] * 100), "Signed" if on else "Click to sign"], Hud.RED, on, false, func():
			sign_up(k)
			show(h), Vector2(280, 270))
	h.label(to, "Salvage from your next run: x%.2f" % bonus(m().contracts, m().temp), 30, Color(1, .82, .35), true)
static func _mastery(h: Hud, to: Node) -> void:
	var row := line(to, 18)
	if not Player.GUNS.has(chosen): chosen = "Pistol"
	var g := chosen
	var gd: Dictionary = Player.GUNS[g]
	var n := rank(g)
	var k: int = m().kills.get(g, 0)
	var f := finish(g)
	var c: Color = Color(1, .82, .35) if n >= 5 else Arsenal.TINT[gd.tier]
	var v := card(h, row, gd.name, "%s\n%s\n\n%d kills%s" % [Arsenal.TIER[gd.tier], gd.tag, k, "\nNext rank at %d" % RANKS[n] if n < 5 else "\nMastered"], "+%d%% damage\nFinish: %s%s" % [n * 4, FINISH[f][0], "" if n == 0 else "  (click to change)"], c, true, false, func():
		if n > 0: next_finish(g)
		show(h), Vector2(380, 590))
	v.get_parent().size_flags_horizontal = Control.SIZE_FILL
	show_gun(v, g, f)
	pips(v, n, 5, c)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	row.add_child(right)
	for b in Player.ORDER:
		h.label(right, {Pistol = "Pistols", Revolver = "Revolvers", Shotgun = "Shotguns and launchers", Rifle = "Rifles", RayGun = "Ray guns"}[b], 16, Hud.DIM, true)
		var grid := GridContainer.new()
		grid.columns = 8
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		right.add_child(grid)
		for q in Player.GUNS:
			if Player.GUNS[q].base != b: continue
			var kc: Color = Arsenal.TINT[Player.GUNS[q].tier]
			var x := h.button(grid, Player.GUNS[q].name, func():
				chosen = q
				show(h))
			x.add_theme_font_size_override("font_size", 13)
			x.custom_minimum_size = Vector2(131, 40)
			x.clip_text = true
			x.alignment = HORIZONTAL_ALIGNMENT_CENTER
			var got := rank(q)
			x.add_theme_stylebox_override("normal", Hud.boxy(Color(kc.r * .2, kc.g * .2, kc.b * .2, .97) if q == g else Color(.05, .08, .09, .95), Color(kc, 1.0 if q == g else (.75 if got else .25)), 2 if q == g or got else 1, 4))
			x.add_theme_stylebox_override("focus", Hud.boxy(Color(0, 0, 0, 0), Hud.INK, 4, 4))
			for t in ["font_color", "font_hover_color", "font_focus_color"]: x.add_theme_color_override(t, kc.lightened(.35) if m().kills.get(q, 0) else Hud.DIM)
static func show_gun(v: VBoxContainer, g: String, f: int) -> void: # the gun itself, lit in a little room of its own
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = Vector2(0, 230)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(box)
	v.move_child(box, 1)
	var s := SubViewport.new()
	s.own_world_3d = true
	s.transparent_bg = true
	s.msaa_3d = Viewport.MSAA_4X
	box.add_child(s)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(.7, .8, .9)
	e.environment.ambient_light_energy = .7
	s.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.8, .5, 0)
	sun.light_energy = 1.8
	s.add_child(sun)
	var tool := Horde.new()
	var gun := tool.gun_model(g)
	tool.free()
	s.add_child(gun)
	coat(gun, FINISH[f][1], f > 0)
	var bb := AABB()
	var first := true
	for q: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		var a := gun.transform.affine_inverse() * q.global_transform * q.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	gun.scale = Vector3.ONE / maxf(.001, maxf(bb.size.z, bb.size.y * 1.6))
	gun.rotation = Vector3(0, PI / 2 + .35, 0)
	gun.position = -(gun.basis * bb.get_center())
	var cam := Camera3D.new()
	s.add_child(cam)
	cam.position = Vector3(0, .08, .92)
	cam.rotation.x = -.1
	cam.fov = 50
	cam.near = .01
static func coat(gun: Node, c: Color, on: bool, view := false) -> void:
	var o: StandardMaterial3D = null
	if on:
		o = StandardMaterial3D.new()
		o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		o.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		o.albedo_color = c
		if view:
			o.use_fov_override = true
			o.fov_override = 60
			o.use_z_clip_scale = true
			o.z_clip_scale = .22
	if on: Fx.keep("coat%s" % view, o)
	for q: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false): if not q.mesh is QuadMesh: q.material_overlay = o
