class_name Crew extends CharacterBody3D
## Someone still alive up here. Held in a pod until you let them out, then they follow you, shoot, and help in their own way.
const ROLES := { # what they are, how they help, suit colour
	medic = ["Medic", "Patches you up between fights", Color(1, .42, .42)],
	engineer = ["Engineer", "Machines cost 20% less", Color(1, .70, .22)],
	gunner = ["Security", "Shoots twice as hard", Color(.40, .62, 1)],
	quarter = ["Quartermaster", "Keeps finding you ammo", Color(.55, .85, .42)],
	science = ["Scientist", "You do 12% more damage", Color(.78, .55, 1)]}
const NAMES := ["Okafor", "Lindqvist", "Tanaka", "Moreau", "Reyes", "Baptiste", "Novak", "Haddad", "Achterberg", "Mbeki", "Castellanos", "Yoon", "Petrov", "Oduya", "Finch", "Kowalczyk"]
const HELLO := ["You're not a grey. Best news all week.", "About time. My foot's asleep.", "I had a whole escape plan. Yours is better.", "Did anyone feed my plants?", "Give me a gun and point me at them.", "I owe you a coffee. Several."]
const CHAT := ["Behind us?", "I hate this deck.", "Nice shot.", "Stay close.", "They really did a number on this place.", "Do you hear that?", "One day we'll laugh about this."]
const DOWN := ["I'm hit!", "Little help?", "I can't get up!"]
const CAP := 4
static var used := []
var role := "medic"
var who := "Okafor"
var state := "held" # held, free, down, home
var hp := 130.0
var maxhp := 130.0
var since := 9.0
var left := 0.0
var line := ""
var line_t := 0.0
var model: Node3D
var ap: AnimationPlayer
var muzzle: Node3D
var clip := ""
var way := PackedVector2Array()
var step := 0
var think := 0.0
var cool := 1.0
var gift := 12.0
var foe: Alien
var yaw := 0.0
var paid := false # already counted as saved
var pod: Node3D
var spot := {} # the entry in Game.things that lets you free or lift them
static var looks := {}
static func make(role_ := "") -> Crew:
	var c := Crew.new()
	c.role = role_ if role_ != "" else ROLES.keys()[randi() % ROLES.size()]
	var l := NAMES.filter(func(n): return not used.has(n))
	if l.is_empty():
		used.clear()
		l = NAMES.duplicate()
	c.who = l[randi() % l.size()]
	used.append(c.who)
	return c
func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = .26
	s.height = 1.6
	c.shape = s
	c.position.y = .81
	add_child(c)
	model = Game.me.visitor.instantiate()
	add_child(model)
	model.scale = Vector3.ONE * 1.26
	ap = model.find_children("*", "AnimationPlayer")[0]
	muzzle = model.find_child("Muzzle", true, false)
	for n in ["Idle", "Run", "Walk", "Ready", "Curious"]: if ap.has_animation(n): ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var nm := String(m.name)
		if nm == "Body" or nm.begins_with("Eye") or nm.begins_with("Lid"): m.visible = false # a person's face stays behind the gold visor
		if nm.begins_with("Ray"): m.visible = state != "held"
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, look(m.mesh.surface_get_material(i), nm))
	anim("Idle")
func look(m: Material, nm: String) -> Material:
	var key := "%s/%s/%s" % [role, m.resource_name, nm == "SuitGlass"]
	if looks.has(key): return looks[key]
	var d: StandardMaterial3D = m.duplicate()
	if m.resource_name not in ["Plasma", "Glass"]: d.vertex_color_use_as_albedo = true
	var c: Color = ROLES[role][2]
	match m.resource_name:
		"Ceramic": d.albedo_color = Color(1.05, 1.05, 1.08)
		"Copper": d.albedo_color = c * 1.3
		"Undersuit": d.albedo_color = c.lerp(Color(.5, .5, .5), .35)
		"Plasma":
			d.emission_enabled = true
			d.emission = Color(.45, .85, 1)
			d.emission_energy_multiplier = 2.4
		"Glass":
			if nm == "SuitGlass": # a gold visor
				d.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				d.albedo_color = Color(.95, .62, .20)
				d.metallic = 1.0
				d.roughness = .12
	looks[key] = d
	return d
func anim(n: String, sp := 1.0) -> void:
	if clip == n:
		ap.speed_scale = sp
		return
	clip = n
	ap.speed_scale = sp
	ap.play(n, .2)
func eye() -> Vector3: return global_position + Vector3.UP * 1.5
func chest() -> Vector3: return global_position + Vector3.UP * 1.1
func title() -> String: return "%s %s" % [ROLES[role][0], who]
func up() -> bool: return state == "free"
func say(l: Array) -> void:
	line = l[randi() % l.size()]
	line_t = 3.6
	Sfx.at("radio", eye(), -8, 1, 8)
func hold(at: Vector3) -> void: # shut in a pod in the middle of a room
	global_position = at + Vector3.UP * .25
	var bx := Level.bx
	pod = Node3D.new()
	Game.me.level.add_child(pod)
	pod.position = at
	var c := Color(1, .62, .25)
	var m := MeshInstance3D.new()
	var parts := {hull = [bx.call(Vector3(1.7, .24, 1.7), Vector3(0, .12, 0), .08), bx.call(Vector3(1.7, .30, 1.7), Vector3(0, 2.55, 0), .10)], trim = [], glow = [bx.call(Vector3(1.3, .03, 1.3), Vector3(0, .25, 0), .01), bx.call(Vector3(1.3, .03, 1.3), Vector3(0, 2.39, 0), .01)]}
	for x in [-.72, .72]: for z in [-.72, .72]: parts.trim.append(bx.call(Vector3(.13, 2.3, .13), Vector3(x, 1.35, z), .04))
	m.mesh = Level.forge(parts, {hull = Game.me.level.mats.hull, trim = Game.me.level.mats.trim, glow = Fx.glow_mat(c, 2.4)})
	pod.add_child(m)
	var f := MeshInstance3D.new()
	f.name = "Field"
	var q := BoxMesh.new()
	q.size = Vector3(1.4, 2.1, 1.4)
	f.mesh = q
	f.position.y = 1.33
	f.material_override = Fx.fade_mat(c, .16)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pod.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.0
	l.omni_range = 5
	l.position.y = 2.0
	pod.add_child(l)
	Game.me.level.solid(Vector3(1.7, 2.7, 1.7), Transform3D(Basis(), at + Vector3.UP * 1.35))
	for x in range(-1, 1): for y in range(-1, 1): Game.me.level.nav.set_point_solid(Game.me.level.cell(at + Vector3(x + .5, 0, y + .5)), true)
	spot = {kind = "pod", node = null, spin = null, what = "", pos = at, who = self}
	Game.me.things.append(spot)
func free_() -> void:
	Game.me.things.erase(spot)
	state = "free"
	since = 9
	Sfx.at("open", chest(), 0)
	Fx.ring(global_position + Vector3.UP * .3, Color(.5, 1, .7), 2.4, .5)
	if pod: pod.get_node("Field").queue_free()
	for m: MeshInstance3D in model.find_children("Ray*", "MeshInstance3D", true, false): m.visible = true
	global_position = Game.me.level.random_near(global_position, 2.6)
	say(HELLO)
	Game.me.crew.append(self)
	Game.me.hud.say("%s is with you" % title(), ROLES[role][1])
	if role == "science": Game.me.player.st.dmg += .12
func hurt(d: float, _from: Vector3) -> void:
	if state != "free" or Game.me.state != "play": return
	hp -= d * .55
	since = 0
	if hp > 0: return
	hp = 0
	state = "down"
	left = 40.0
	anim("Fall", 1.4)
	say(DOWN)
	Game.me.hud.say("%s is down" % title(), "Get to them before the timer runs out")
	spot = {kind = "downed", node = null, spin = null, what = "", pos = global_position, who = self}
	Game.me.things.append(spot)
func lift_up() -> void:
	Game.me.things.erase(spot)
	state = "free"
	hp = maxhp * .6
	since = 0
	clip = ""
	anim("Ready")
	Sfx.at("shieldup", chest(), -4)
	say(["Thanks. Let's not do that again.", "I'm good. I'm good.", "Owe you two now."])
func leave() -> void: # gone for good, or safely home; either way no longer walking with you
	Game.me.things.erase(spot)
	Game.me.crew.erase(self)
	if role == "science" and state in ["free", "down"]: Game.me.player.st.dmg -= .12
	state = "home"
func board() -> void:
	Fx.beam(global_position, Color(.4, 1, .5), .9)
	Sfx.at("beam", global_position, -6, 1.3)
	leave()
	queue_free()
func beside(gap := 2.2) -> Vector3: # near you, but not in your face
	var p := Game.me.player
	var f := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	var best := p.global_position
	var top := 9.0
	for i in 6:
		var q := Game.me.level.random_near(p.global_position, gap)
		var s := (q - p.global_position).normalized().dot(f) + (3.0 if q.distance_to(p.global_position) < .5 else 0.0)
		if s < top:
			top = s
			best = q
	return best
func _physics_process(d: float) -> void:
	line_t -= d
	var g := Game.me
	var p := g.player
	if state == "held" or state == "home" or p == null or p.dead or g.state != "play": return
	if state == "down":
		left -= d
		if left <= 0:
			g.hud.say("%s didn't make it" % title(), "")
			Fx.beam(global_position, Color(.6, .7, .8), .8)
			leave()
			queue_free()
		return
	since += d
	if since > 5: hp = minf(maxhp, hp + 14 * d)
	if role == "medic" and p.since > 3 and p.hp < p.st.hpmax: p.hp = minf(p.st.hpmax, p.hp + 3.0 * d)
	if role == "quarter":
		gift -= d
		if gift <= 0:
			gift = 20
			for k in p.guns: if p.spare[k] >= 0: p.spare[k] = mini(p.stock(k) * 2, p.spare[k] + maxi(1, int(p.stock(k) * .09)))
			if randf() < .3: say(["Found you some rounds.", "Here, you dropped these. Sort of."])
	think -= d
	var i := g.crew.find(self)
	var far := global_position.distance_to(p.global_position)
	if think <= 0:
		think = randf_range(.3, .45)
		foe = null
		var best := 17.0
		for a in g.aliens:
			if not a.alive() or a.state == "spawn" or not a.model.visible: continue
			var ds: float = a.global_position.distance_to(global_position)
			if ds < best and g.wall(eye(), a.chest()).is_empty():
				best = ds
				foe = a
		way = PackedVector2Array()
		if far > 3.0 + i * .7: way = g.level.path(global_position, p.global_position)
		step = 1
		if far > 24 or (far > 5 and way.size() < 2): # left behind, or a door shut between us
			Fx.beam(global_position, Color(.5, .8, 1), .5)
			global_position = beside()
			Fx.beam(global_position, Color(.5, .8, 1), .5)
		if foe == null and randf() < .004: say(CHAT)
	var want := Vector3.ZERO
	if step < way.size() and far > 2.4 + i * .7:
		var v := Vector3(way[step].x, 0, way[step].y) - Vector3(global_position.x, 0, global_position.z)
		if v.length() < .4: step += 1
		want = v.normalized() * (6.6 if far > 7 else 4.6)
	for o in g.crew: # not on top of each other, or of you
		if o != self and o.state == "free" and o.global_position.distance_to(global_position) < 1.1: want += (global_position - o.global_position).normalized() * 1.5
	if far < 1.3: want += (global_position - p.global_position).normalized() * 2.5
	var ahead := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD
	var off := global_position - p.global_position
	off.y = 0
	if off.length() < 7 and off.normalized().dot(ahead) > .86: # out of your line of fire
		var side := ahead.cross(Vector3.UP)
		want += side * (3.4 if off.dot(side) >= 0 else -3.4)
	want.y = 0
	velocity = velocity.lerp(want, minf(1, d * 8))
	var sp := velocity.length()
	var to: Vector3 = (foe.chest() if foe and is_instance_valid(foe) else global_position + velocity) - global_position
	if foe or sp > .5: yaw = lerp_angle(yaw, atan2(to.x, to.z), minf(1, d * 9))
	rotation.y = yaw
	anim("Run" if sp > 1.2 else ("Ready" if g.aliens else "Idle"), sp / 3.4 if sp > 1.2 else 1.0)
	move_and_slide()
	global_position.y = 0
	cool -= d
	if foe and is_instance_valid(foe) and foe.alive() and cool <= 0:
		cool = randf_range(.42, .6)
		var hit := foe.chest() + Vector3(randf_range(-.1, .1), randf_range(-.1, .1), 0)
		var m := muzzle.global_position
		Fx.tracer(m, hit, Color(.45, .85, 1), .016, .1)
		Fx.flare(m, Color(.45, .85, 1), .22, .08)
		Sfx.at("raygun_fire_bay", m, -12, 1.35, 6)
		g.horde.helper = true
		foe.hurt(10.0 * (2 if role == "gunner" else 1) * (1 + .3 * g.deck + .12 * g.horde.round_), hit, (hit - m).normalized(), false)
		g.horde.helper = false
## Name over the head, and whatever they are saying.
func paint(h: Hud) -> void:
	var p := Game.me.player
	var at := global_position + Vector3.UP * (2.15 if state != "down" else 1.0)
	if p.cam.is_position_behind(at): return
	var far := at.distance_to(p.eye())
	if far > 26 and state != "down": return
	if state == "held" and (far > 12 or Game.me.wall(p.eye(), at)): return
	var q := p.cam.unproject_position(at)
	var c: Color = ROLES[role][2].lightened(.25)
	h.text(q, title(), 18, Color(c, .95 if far < 14 else .6), 1, h.bold)
	if state == "free" and hp < maxhp * .98: h.bar(q + Vector2(-34, 7), Vector2(68, 4), hp / maxhp, c)
	if state == "down": h.text(q + Vector2(0, 22), "Down   %ds" % ceili(left), 20, Hud.RED, 1, h.bold)
	if line_t > 0 and far < 18: h.text(q + Vector2(0, -24), line, 20, Color(Hud.INK, clampf(line_t, 0, 1)), 1)
