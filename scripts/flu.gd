class_name Flu extends Node
## The hidden mode. You have the flu. So does the suit's microphone.
const BREW := 45.0
var g: Game
var got := 0 # ingredients in your bag
var next := 14.0
var tickle := -1.0
var brew := -1.0
var boss_in := false
func _init() -> void: g = Game.me
func setup() -> void:
	brew = -1
	boss_in = false
	next = 14
	if g.deck < 3:
		for r in g.level.rooms: if r.type == "lab": stand("sample", r.center, g.deck)
		g.hud.say("Floor %d" % (g.deck + 1), ["Achoo. There's soup on this floor. Find it", "Next: something sour", "Last one: something that bites back"][g.deck])
	else:
		for r in g.level.rooms: if r.type == "boss": stand("pot", r.center, 0)
		g.hud.say("The kitchen", "You have everything. Get to the big pot")
func have_it() -> bool: return got > g.deck
func stand(kind: String, at: Vector3, i: int) -> void:
	var n := Node3D.new()
	g.level.add_child(n)
	n.position = at
	var bx := Level.bx
	var c: Color = [Color(1, .75, .35), Color(1, .95, .3), Color(1, .6, .35)][i]
	var m := MeshInstance3D.new()
	m.mesh = Level.forge({hull = [bx.call(Vector3(1.2, .8, 1.2), Vector3(0, .4, 0), .12)], trim = [bx.call(Vector3(1.35, .12, 1.35), Vector3(0, .84, 0), .04)], glow = [bx.call(Vector3(1.22, .04, 1.22), Vector3(0, .62, 0), .01)]}, {hull = g.level.mats.hull, trim = g.level.mats.trim, glow = Fx.glow_mat(c, 2.2)})
	n.add_child(m)
	var spin := Node3D.new()
	spin.position.y = 1.15 if kind == "sample" else .9
	n.add_child(spin)
	var paint_ := func(col: Color, rough := .35, metal := 0.0) -> StandardMaterial3D:
		var q := StandardMaterial3D.new()
		q.albedo_color = col
		q.roughness = rough
		q.metallic = metal
		return q
	var add := func(mesh: PrimitiveMesh, at_: Vector3, mat: Material, z := Vector3.ONE, turn := Vector3.ZERO) -> void:
		var o := MeshInstance3D.new()
		mesh.material = mat
		o.mesh = mesh
		o.position = at_
		o.scale = z
		o.rotation = turn
		spin.add_child(o)
	var cyl := func(a: float, b: float, h: float) -> CylinderMesh:
		var q := CylinderMesh.new()
		q.top_radius = a
		q.bottom_radius = b
		q.height = h
		q.radial_segments = 64
		return q
	var orb := func(r: float) -> SphereMesh:
		var q := SphereMesh.new()
		q.radius = r
		q.height = r * 2
		return q
	if kind == "pot":
		add.call(cyl.call(.52, .46, .62), Vector3(0, .32, 0), paint_.call(Color(.72, .74, .78), .22, .95))
		add.call(cyl.call(.47, .47, .02), Vector3(0, .628, 0), Fx.glow_mat(Color(1, .62, .18), 1.1))
		for s in [-1, 1]: add.call(cyl.call(.05, .05, .22), Vector3(.60 * s, .46, 0), paint_.call(Color(.1, .1, .1), .5), Vector3.ONE, Vector3(PI / 2, 0, 0))
	elif i == 0:
		add.call(cyl.call(.34, .17, .24), Vector3(0, .02, 0), paint_.call(Color(.92, .94, .98), .15))
		add.call(cyl.call(.31, .31, .02), Vector3(0, .125, 0), paint_.call(Color(1, .72, .22), .1))
		for j in 5: add.call(orb.call(.045), Vector3(cos(j * 1.3) * .17, .14, sin(j * 1.3) * .17), paint_.call([Color(1, .45, .1), Color(.35, .7, .2), Color(.95, .88, .7)][j % 3]))
	elif i == 1:
		add.call(orb.call(.2), Vector3.ZERO, paint_.call(Color(1, .88, .10), .45), Vector3(1.35, 1, 1))
		for s in [-1, 1]: add.call(orb.call(.05), Vector3(.27 * s, 0, 0), paint_.call(Color(1, .85, .10), .45), Vector3(1.3, .9, .9))
	else:
		var gi: Material = paint_.call(Color(.78, .58, .34), .8)
		for q in [[Vector3.ZERO, Vector3(1.7, .8, .9), .15, 0.0], [Vector3(.22, .1, .02), Vector3(1.4, .8, .8), .10, .8], [Vector3(-.20, .11, 0), Vector3(1.3, .8, .8), .10, -.9], [Vector3(.05, -.12, .05), Vector3(1.1, .9, .8), .10, .4]]: add.call(orb.call(q[2]), q[0], gi, q[1], Vector3(0, 0, q[3]))
	var steam := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * .5
	var sm := Fx.fade_mat(Color(.9, .92, 1), .10)
	sm.albedo_texture = Fx.halo()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.material = sm
	steam.mesh = qm
	steam.amount = 10
	steam.lifetime = 1.8
	steam.direction = Vector3.UP
	steam.spread = 12
	steam.gravity = Vector3(0, .2, 0)
	steam.initial_velocity_min = .25
	steam.initial_velocity_max = .5
	if kind == "pot" or i == 0:
		n.add_child(steam)
		steam.position.y = 1.5
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2
	l.omni_range = 5
	l.position.y = 2.2
	n.add_child(l)
	g.level.solid(Vector3(1.3, .9, 1.3), Transform3D(Basis(), at + Vector3.UP * .45))
	for x in range(-1, 1): for y in range(-1, 1): g.level.nav.set_point_solid(g.level.cell(at + Vector3(x + .5, 0, y + .5)), true)
	g.things.append({kind = kind, node = n, spin = spin if kind == "sample" else null, inner = spin, what = "", pos = at})
func prompt(o: Dictionary) -> String:
	if o.kind == "sample": return "Take %s" % Modes.CURE[g.deck].to_lower()
	return "Start cooking" if brew < 0 else ""
func use(o: Dictionary) -> void:
	if o.kind == "sample":
		got = g.deck + 1
		g.things.erase(o)
		o.inner.queue_free()
		Sfx.play("perk", -4)
		g.hud.say(Modes.CURE[g.deck], ["Smells like being eight and off school.", "Vitamin C, and a lot of it.", "This will hurt it more than it hurts you."][g.deck])
		return
	brew = 0
	var r := g.level.room_at(o.pos)
	g.here = r
	r.state = 1
	g.level.lock(r, true)
	g.waves = [wave()]
	g.wait = 2.5
	Sfx.me.want = 1
	Sfx.at("poweron", o.pos + Vector3.UP, 0, .8)
	g.hud.say("Now it simmers", "They can smell it. Keep them off the pot")
func wave() -> Array:
	var l := []
	for i in 4: l.append(["husk", false])
	for k in ["scout", "stalker"]: l.append([k, false])
	return l
func achoo() -> void:
	var p := g.player
	Sfx.play("sneeze", 2)
	p.recoil += Vector2(randf_range(-1, 1) * .5, -.16)
	p.yaw += randf_range(-.35, .35)
	p.pitch = clampf(p.pitch + randf_range(-.18, .06), -1.4, 1.4)
	p.shake = 1.1
	Pad.rumble(.9, .9, .25)
	var f := p.look()
	Fx.burst(p.eye() + f * .5, f, Color(.8, 1, .85), 40, 11, .02, .7, -3, 1.2)
	Fx.ring(p.eye() + f * 1.2, Color(.75, 1, .8), 4.5, .35)
	for a in g.aliens.duplicate(): # the one good thing about it
		var v: Vector3 = a.global_position - p.global_position
		if not a.alive() or a.state == "spawn" or a.kind == "boss" or v.length() > 7: continue
		for i in 6: a.move_and_collide((v * Vector3(1, 0, 1)).normalized() * .45)
		a.stagger = a.maxhp
		a.hurt(30 * p.power(), a.chest(), v.normalized(), false)
	for c in g.crew: if randf() < .6: c.say(["Bless you.", "Gesundheit!", "Aim it at them!", "Ew.", "You should be in bed."])
func _physics_process(d: float) -> void:
	if g.state != "play" or g.player == null or g.player.dead: return
	next -= d
	if next < 1.1 and tickle < 0:
		tickle = 1.1
		Sfx.play("sniff", -2)
	if tickle > 0:
		tickle -= d
		if tickle <= 0:
			tickle = -1
			next = randf_range(13, 24)
			achoo()
	if brew < 0 or boss_in or g.here == null or g.here.state != 1: return
	brew += d
	if brew < BREW:
		if g.waves.is_empty(): g.waves.append(wave())
	else:
		boss_in = true
		for a in g.aliens.duplicate(): if a.alive(): a.hurt(99999, a.chest(), Vector3.UP, false, true)
		g.waves = [[["virus", false]]]
		g.wait = 2.0
		g.hud.flash_(Color(1, .8, .4))
		g.player.hp = g.player.st.hpmax
		g.player.shield = g.player.st.shmax
		g.player.st.dmg *= 1.5 # chicken soup
		Sfx.play("powerup", 0)
		g.hud.say("The cure is ready", "You drink some. You feel fantastic. Something else doesn't")
func marks() -> Array:
	var l := []
	for o in g.things: if o.kind in ["sample", "pot"] and prompt(o) != "": l.append([o.pos, Color(1, .75, .35)])
	return l
func paint(h: Hud, y: float) -> float:
	var S := h.draw_.size
	h.text(Vector2(S.x - 38, y), "The Cure", 19, Color(1, .75, .35), 2, h.bold)
	var s := ""
	if g.deck == 3: s = "Cook it" if brew < 0 else ("Simmering   %d%%" % int(minf(1, brew / BREW) * 100) if not boss_in else "Beat the flu")
	else: s = "Find %s" % Modes.CURE[g.deck].to_lower() if not have_it() else "Got it. Beat the Overseer, take the lift"
	h.text(Vector2(S.x - 38, y + 21), s, 17, Hud.DIM.lightened(.2), 2)
	if brew >= 0 and not boss_in: h.bar(Vector2(S.x / 2 - 150, 70), Vector2(300, 8), brew / BREW, Color(1, .65, .25))
	if tickle > 0: h.text(Vector2(S.x / 2, S.y * .42), "Ah" + ["...", "... ah...", "... ah... AH..."][clampi(int((1.1 - tickle) * 3), 0, 2)], 34, Hud.INK, 1, h.bold)
	return y + 54
