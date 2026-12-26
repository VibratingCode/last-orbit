class_name Bolt extends Node3D
## A travelling plasma shot, from a grey or from the player's ray gun.
var vel := Vector3()
var dmg := 10.0
var mine := false
var life := 4.0
var homing := 0.0
var color := Color(.3, 1, .45)
var size := 1.0
var pierce := 0
var blast := 0.0
var struck: Array = []
var gun := {} # the player's gun it came from, for everything else that gun does
var home := 0.0
var grav := 0.0
var bounce := 0
var back := false
var tick := 0.0
var tick_t := 0.0
var split := 0
var hole := 0.0
var stick := 0.0
var held = null
var age := 0.0
static func blow(p: Vector3, r: float, d: float, c: Color, skip) -> void: # an explosion that belongs to the player
	Fx.boom(p, r, c)
	_nests(p, r, d, skip)
	for a in Game.me.aliens.duplicate():
		if a != skip and a.alive() and a.chest().distance_to(p) < r: a.hurt(d * clampf(1.25 - a.chest().distance_to(p) / r * .6, .5, 1), a.chest(), (a.chest() - p).normalized(), false)
static func _nests(p: Vector3, r: float, d: float, skip) -> void:
	for n in Game.me.targets.duplicate(): if n != skip and n.alive() and n.chest().distance_to(p) < r: n.hurt(d, n.chest(), Vector3.UP, false)
func load_up(g: Dictionary, more: int) -> void:
	gun = g
	var o: Dictionary = g.bolt
	for k in ["blast", "home", "grav", "bounce", "back", "tick", "split", "hole", "stick", "life"]: if o.has(k): set(k, o[k])
	pierce = more + o.get("pierce", 0)
	if back or tick > 0: pierce = 999
	if back: life = 2.6
	if o.has("disc"): # a flat spinning blade
		for c in get_children(): if c is MeshInstance3D: c.visible = false
		var m := MeshInstance3D.new()
		var x := CylinderMesh.new()
		x.top_radius = .16
		x.bottom_radius = .16
		x.height = .012
		x.radial_segments = 7
		x.material = Fx.glow_mat(color, 2.2)
		m.mesh = x
		m.name = "Disc"
		add_child(m)
static func fire(from: Vector3, v: Vector3, d: float, c: Color, sz := 1.0) -> Bolt:
	var b := Bolt.new()
	b.vel = v
	b.dmg = d
	b.color = c
	b.size = sz
	var m := MeshInstance3D.new()
	if not Fx.cache.has("bolt"):
		var s := CapsuleMesh.new()
		s.radius = .035
		s.height = .5
		s.radial_segments = 10
		s.rings = 3
		Fx.cache["bolt"] = s
	m.mesh = Fx.cache["bolt"]
	m.rotation.x = PI / 2
	m.material_override = Fx.glow_mat(c.lerp(Color.WHITE, .55), 4)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(m)
	var h := MeshInstance3D.new()
	var k := "bh" + c.to_html()
	if not Fx.cache.has(k):
		var q := QuadMesh.new()
		q.size = Vector2.ONE * .55
		var mt := Fx.fade_mat(c, 1.6)
		mt.albedo_texture = Fx.halo()
		mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mt.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mt.distance_fade_min_distance = .7
		mt.distance_fade_max_distance = 3.5
		q.material = mt
		Fx.cache[k] = q
	h.mesh = Fx.cache[k]
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(h)
	if sz >= .8:
		var l := OmniLight3D.new()
		l.light_color = c
		l.light_energy = 1.4
		l.omni_range = 3.2
		b.add_child(l)
	b.scale = Vector3.ONE * sz
	Fx.put(b, from)
	b.look(v)
	return b
func look(v: Vector3) -> void:
	if v.length() > .01: basis = Basis.looking_at(v, Vector3.UP if absf(v.normalized().y) < .98 else Vector3.RIGHT).scaled(Vector3.ONE * size)
func _physics_process(d: float) -> void:
	life -= d
	age += d
	if held != null: # stuck fast, about to go off
		if is_instance_valid(held) and held is Node3D and held.alive(): global_position = held.chest()
		if life <= 0:
			blow(global_position, blast, dmg, color, null)
			queue_free()
		return
	if life <= 0:
		if mine and blast > 0 and bounce >= 0 and gun.has("bolt") and gun.bolt.has("bounce"): blow(global_position, blast, dmg, color, null)
		queue_free()
		return
	var g := Game.me
	if g.player == null: return
	if homing > 0 and not mine:
		var w := (g.player.chest() - global_position).normalized()
		vel = vel.normalized().slerp(w, minf(1, homing * d)).normalized() * vel.length()
		look(vel)
	if mine: _steer(d)
	var a := global_position
	var b := a + vel * d
	var h := g.wall(a, b)
	if h: b = h.position
	if mine:
		var r := g.trace(a, b, .10 * size, struck)
		if r:
			struck.append(r.who)
			if stick > 0:
				r.who.hurt(dmg * .4, r.pos, vel.normalized(), r.head)
				g.player.landed(r.who, r.head, dmg * .4)
				_hold(r.who, r.pos)
				return
			var hit: float = dmg * (r.mult as float)
			r.who.hurt(hit, r.pos, vel.normalized(), r.head)
			g.player.landed(r.who, r.head, hit)
			if gun: g.player.affect(gun, r.who, r.head, hit, r.pos, vel.normalized())
			splash(r.pos, r.who)
			_end(r.pos, r.who)
			if pierce <= 0:
				queue_free()
				return
			pierce -= 1
	else:
		for c in g.crew:
			if not c.up(): continue
			var s := Geometry3D.get_closest_points_between_segments(a, b, c.global_position + Vector3.UP * .3, c.global_position + Vector3.UP * 1.5)
			if s[0].distance_to(s[1]) < .30 + .05 * size:
				c.hurt(dmg, a - vel)
				splash(s[0], null)
				queue_free()
				return
		var p := g.player
		var q := Geometry3D.get_closest_points_between_segments(a, b, p.global_position + Vector3.UP * .35, p.global_position + Vector3.UP * 1.6)
		if q[0].distance_to(q[1]) < .36 + .05 * size:
			p.hurt(dmg, a - vel)
			splash(q[0], null)
			queue_free()
			return
		elif not struck and a.distance_to(p.eye()) < 1.7:
			struck.append(p)
			Sfx.at("raygun_hit", a, -16, 1.8)
	global_position = b
	if h and mine and (bounce > 0 or back):
		if back:
			age = 99
			vel = -vel
			struck.clear() # free to cut the same grey on the way home
		else:
			bounce -= 1
			vel = vel.bounce(h.normal) * (.62 if grav > 0 else .96)
			struck.clear()
		global_position = b + h.normal * .06
		look(vel)
		Sfx.at("steel_small", b, -12, 1.3)
		return
	if h and stick > 0 and mine:
		_hold(false, b + h.normal * .05)
		return
	if h:
		Fx.burst(b, h.normal, color, 10, 4, .02, .35)
		Fx.light(b, color, 2.5, 3.5, .15)
		Sfx.at("raygun_hit", b, -8)
		splash(b + h.normal * .1, null)
		if mine: _end(b + h.normal * .3, null)
		queue_free()
func splash(p: Vector3, skip) -> void:
	Fx.flare(p, color, .5 * size, .14)
	if blast > 0:
		blow(p, blast, dmg * (.75 if mine else .6), color, skip)
func _hold(who, p: Vector3) -> void:
	held = who
	life = stick
	global_position = p
	Sfx.at("tick", p, -2, 1.6)
func _end(p: Vector3, skip) -> void: # what comes out when it lands
	if hole > 0:
		var o := Hole.new()
		o.life = hole
		o.small = .62
		Game.me.stage.add_child(o)
		o.global_position = Vector3(p.x, clampf(p.y, 1.1, 2.2), p.z)
	for i in split:
		var a := i * TAU / split + randf() * .5
		var b := Bolt.fire(p + Vector3.UP * .1, Vector3(cos(a), randf_range(.1, .5), sin(a)).normalized() * 17, dmg * .5, color, .7)
		b.mine = true
		b.life = .7
		b.grav = 8
		b.blast = 1.3
		if skip != null: b.struck.append(skip)
	hole = 0
	split = 0
func _steer(d: float) -> void:
	if grav > 0:
		vel.y -= grav * d
		look(vel)
	if tick > 0:
		tick_t += d
		if tick_t > tick: # lets a slow orb burn the same grey again
			tick_t = 0
			struck.clear()
	var disc := get_node_or_null("Disc") as Node3D
	if disc: disc.rotation = Vector3(0, age * 24, 0)
	if back and age > .5:
		if age < 50: struck.clear()
		age = maxf(age, 50)
		var to := Game.me.player.chest() - global_position
		vel = to.normalized() * 26
		if to.length() < .9: queue_free()
	if home > 0 and age > .06:
		var best: Alien = null
		var near := .1
		for a in Game.me.aliens:
			if not a.alive() or a.state == "spawn" or not a.model.visible: continue
			var v: Vector3 = a.chest() - global_position
			var s := vel.normalized().dot(v.normalized()) + 1.2 - v.length() * .04
			if s > near and Game.me.wall(global_position, a.chest()).is_empty():
				near = s
				best = a
		if best:
			vel = vel.normalized().slerp((best.chest() - global_position).normalized(), minf(1, home * d)).normalized() * vel.length()
			look(vel)
