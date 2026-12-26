class_name Virus extends Alien
## Influenza itself, at a scale you can shoot. Spikes and all.
var ball := Node3D.new()
var spins := 0.0
var beat := 0.0
var turn := 0
var dash_to := Vector3()
const PINK := Color(1, .34, .52)
func setup(_k: String, lv: Level, r: Level.Room, deck: int, _e := false) -> void:
	super.setup("boss", lv, r, deck)
	maxhp = 2600.0
	hp = maxhp
	for m in meshes: m.visible = false
	meshes.clear()
	model.add_child(ball)
	ball.scale = Vector3.ONE / model.scale.x
	ball.position.y = 2.0 / model.scale.x
	build()
	for c in ball.get_children(): if c is MeshInstance3D: meshes.append(c)
func build() -> void:
	var skin := Shader.new()
	skin.code = "shader_type spatial;varying vec3 p;float n(vec3 q){return sin(q.x*9.+sin(q.y*7.))*sin(q.z*8.+sin(q.x*5.))*sin(q.y*10.);}void vertex(){p=VERTEX;VERTEX+=NORMAL*(n(VERTEX+TIME*.05)*.05+sin(TIME*3.)*.012);}void fragment(){float v=n(p*1.3)*.5+.5;ALBEDO=mix(vec3(.34,.42,.12),vec3(.60,.52,.20),v);ROUGHNESS=.38;SPECULAR=.7;float r=1.-clamp(dot(NORMAL,VIEW),0.,1.);EMISSION=vec3(.55,.75,.12)*pow(r,2.5)*.7+vec3(.25,.3,.03)*v*.35;}"
	var sm := ShaderMaterial.new()
	sm.shader = skin
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 128
	s.rings = 64
	s.material = sm
	var b := MeshInstance3D.new()
	b.mesh = s
	ball.add_child(b)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(.80, .10, .20)
	red.roughness = .32
	red.emission_enabled = true
	red.emission = Color(.9, .05, .15)
	red.emission_energy_multiplier = .5
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(.18, .38, .85)
	blue.roughness = .32
	blue.emission_enabled = true
	blue.emission = Color(.05, .25, .9)
	blue.emission_energy_multiplier = .5
	var long := [] # the two kinds of spike the real thing has
	var knob := []
	for i in 92:
		var y := 1 - (i + .5) / 92.0 * 2
		var a := i * 2.399963
		var n := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
		var x := Transform3D(Basis(Quaternion(Vector3.UP, n)) if n.y > -.999 else Basis(Vector3.RIGHT, PI), n * .97)
		if i % 5 == 0: knob.append(x)
		else: long.append(x)
	for k in 2:
		var st_ := SurfaceTool.new()
		var add := func(c: PrimitiveMesh, t: Transform3D) -> void: st_.append_from(c, 0, t)
		var cy := CylinderMesh.new()
		cy.top_radius = .035
		cy.bottom_radius = .022
		cy.height = .30
		cy.radial_segments = 14
		add.call(cy, Transform3D(Basis(), Vector3(0, .15, 0)))
		for j in (3 if k == 0 else 4):
			var q := SphereMesh.new()
			q.radius = .052 if k == 0 else .062
			q.height = q.radius * (2.6 if k == 0 else 1.5)
			q.radial_segments = 16
			q.rings = 10
			var a := j * TAU / (3 if k == 0 else 4)
			add.call(q, Transform3D(Basis(), Vector3(cos(a) * .045, .33, sin(a) * .045)))
		var mesh := st_.commit()
		mesh.surface_set_material(0, red if k == 0 else blue)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		var l: Array = long if k == 0 else knob
		mm.instance_count = l.size()
		for i in l.size(): mm.set_instance_transform(i, l[i])
		var o := MultiMeshInstance3D.new()
		o.multimesh = mm
		ball.add_child(o)
	var li := OmniLight3D.new()
	li.light_color = Color(.8, 1, .3)
	li.light_energy = 2.4
	li.omni_range = 7
	ball.add_child(li)
func mid() -> Vector3: return ball.global_position
func head() -> Vector3: return mid()
func chest() -> Vector3: return mid()
func hit_test(a: Vector3, b: Vector3, fat: float) -> Dictionary:
	if state in ["dead", "spawn"] or not model.visible: return {}
	var p := Geometry3D.get_closest_point_to_segment(mid(), a, b)
	return {who = self, pos = p + (a - p).normalized() * .9, head = false, dist = maxf(0, a.distance_to(p) - 1)} if p.distance_to(mid()) < 1.12 + fat else {}
func begin(pos: Vector3) -> void:
	super.begin(pos)
	goal = pos
func anim(_n: String, _s := 1.0, _b := .18) -> void: pass
func die(dir: Vector3, hd: bool) -> void:
	for i in 5: get_tree().create_timer(i * .16).timeout.connect(func(): if is_instance_valid(self): Fx.boom(mid() + Vector3(randf_range(-1, 1), randf_range(-.6, .6), randf_range(-1, 1)), 2.6, [PINK, Color(.8, 1, .3), Color(.4, .7, 1)][randi() % 3]))
	super.die(dir, hd)
	collision_mask = 0
func _physics_process(d: float) -> void:
	t += d
	var g := Game.me
	var pl := g.player
	ball.rotation += Vector3(.35, .6, .12) * d * (1 + spins)
	spins = move_toward(spins, 0, d * 2)
	ball.position.y = (2.0 + sin(g.clock * 1.7) * .14) / model.scale.x
	if state == "dead":
		ball.scale = ball.scale.move_toward(Vector3.ONE * .02, d * .22)
		return
	if state == "spawn":
		if t > .42: model.visible = true
		if t > 1.2: set_state("drift")
		return
	if pl == null or pl.dead: return
	if burn > 0:
		burn -= d
		burnt += d
		if burnt > .4:
			burnt = 0
			hurt(16, mid(), Vector3.UP, false, true)
	if state == "hit" and t > .5: set_state("drift")
	var ph := 0 if hp > maxhp * .66 else (1 if hp > maxhp * .33 else 2)
	if ph > phase:
		phase = ph
		beat = 1.6
		spins = 6
		Sfx.at("roar", mid(), 3, 1.3)
		Fx.ring(global_position + Vector3.UP * .3, PINK, 9, .8)
		g.hud.say(["", "It's mutating", "It's mutating again"][ph], "")
		for i in 2 + ph: g.spawn("husk", room)
	var to := pl.global_position - global_position
	to.y = 0
	beat -= d
	match state:
		"drift":
			if g.level.walkable(global_position + to.normalized()) and to.length() > 6: velocity = velocity.lerp(to.normalized() * (1.5 + .5 * phase), d * 2)
			else: velocity = velocity.lerp(to.normalized().cross(Vector3.UP) * (1.6 + .5 * phase), d * 2)
			if beat <= 0:
				turn += 1
				match turn % 4:
					0: # wind up, then charge
						set_state("aim")
						dash_to = to.normalized()
						Sfx.at("raygun_charge", mid(), 0, .6)
						Fx.ring(global_position + Vector3.UP * .2, PINK, 3, .7)
					1, 3: # spores in every direction, with gaps to stand in
						spins = 5
						var n := 12 + phase * 4
						for i in n:
							var a := (i + turn * .5) * TAU / n
							Bolt.fire(mid() + Vector3(sin(a), -.5, cos(a)), Vector3(sin(a) * 8, -.5, cos(a) * 8), 11, Color(.8, 1, .25), 1.5)
						Sfx.at("raygun_fire_bay", mid(), 0, .5)
						beat = 1.5 - phase * .25
					2: # copies of itself that follow you
						for i in 2 + phase:
							var b := Bolt.fire(mid() + Vector3(randf_range(-1, 1), .4, randf_range(-1, 1)), (pl.chest() - mid()).normalized().rotated(Vector3.UP, (i - 1) * .8) * 5.5, 14, PINK, 2.2)
							b.homing = 1.2
							b.life = 5.5
						Sfx.at("raygun_fire_bay", mid(), 0, .7)
						beat = 2.0 - phase * .3
		"aim":
			velocity = velocity.lerp(-dash_to * 1.2, d * 4)
			spins = 7
			if t > .8:
				set_state("charge")
				Sfx.at("dash", mid(), 2, .6)
		"charge":
			velocity = dash_to * (15 + phase * 2)
			spins = 9
			if to.length() < 1.7 and shots == 0:
				shots = 1
				pl.hurt(24, global_position)
			if t > .7 or get_slide_collision_count() > 0:
				shots = 0
				beat = 1.4
				velocity = Vector3.ZERO
				if get_slide_collision_count() > 0:
					Fx.boom(mid() + dash_to, 2, PINK)
				set_state("drift")
	move_and_slide()
	global_position.y = 0
	if not g.level.room_at(global_position) == room: global_position = safe
	else: safe = global_position
