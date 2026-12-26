class_name Fx
## Short-lived visual effects.
static var cache := {}
static func glow_mat(c: Color, e := 4.0) -> StandardMaterial3D:
	var k := "%s%.1f" % [c.to_html(), e]
	if not cache.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(c.r * e, c.g * e, c.b * e)
		m.disable_receive_shadows = true
		cache[k] = m
	return cache[k]
static func fade_mat(c: Color, e := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c.r * e, c.g * e, c.b * e, 1)
	return m
static func keep(k: String, m: Material) -> void: # the engine throws a shader away with its last material; hold one so it is built once, not once a shot
	if cache.has("keep_" + k): return
	cache["keep_" + k] = m.duplicate()
	cache["keep_" + k].get_rid() # asking for it is what builds it
static func halo() -> Texture2D:
	if not cache.has("halo"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0, .25, 1])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, .35), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(.5, .5)
		t.fill_to = Vector2(.5, 0)
		cache["halo"] = t
	return cache["halo"]
static func put(n: Node3D, pos: Vector3) -> void:
	n.position = pos # before it joins, or sparks fly from the middle of the station
	Game.me.stage.add_child(n)
	n.global_position = pos
static func light(pos: Vector3, c: Color, e: float, r: float, t: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.light_volumetric_fog_energy = .3
	put(l, pos)
	var w := l.create_tween()
	w.tween_property(l, "light_energy", 0.0, t)
	w.tween_callback(l.queue_free)
static func flare(pos: Vector3, c: Color, size: float, t: float) -> void:
	var s := Sprite3D.new()
	s.texture = halo()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.pixel_size = size / 64.0
	s.material_override = null
	var m := fade_mat(c, 3)
	m.albedo_texture = halo()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	keep("flare", m)
	s.material_override = m
	put(s, pos)
	var w := s.create_tween().set_parallel()
	w.tween_property(m, "albedo_color:a", 0.0, t)
	w.tween_property(s, "scale", Vector3.ONE * 1.7, t)
	w.chain().tween_callback(s.queue_free)
static func burst(pos: Vector3, dir: Vector3, c: Color, n := 14, speed := 5.0, size := .025, life := .5, grav := -9.0, e := 3.0) -> void:
	var p := CPUParticles3D.new()
	var k := "bm%.3f%s%.1f" % [size, c.to_html(), e]
	if not cache.has(k):
		var b := BoxMesh.new()
		b.size = Vector3(size, size, size * 2.6)
		b.material = glow_mat(c, e)
		cache[k] = b
	p.mesh = cache[k]
	p.amount = n
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = life
	p.direction = dir if dir.length() > .01 else Vector3.UP
	p.spread = 48 if dir.length() > .01 else 180
	p.initial_velocity_min = speed * .3
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, grav, 0)
	p.particle_flag_align_y = false
	p.scale_amount_min = .4
	p.scale_amount_max = 1.2
	if not cache.has("shrink"):
		var cu := Curve.new()
		cu.add_point(Vector2(0, 1))
		cu.add_point(Vector2(1, 0))
		cache["shrink"] = cu
	p.scale_amount_curve = cache["shrink"]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put(p, pos)
	p.emitting = true
	p.finished.connect(p.queue_free)
static func tracer(a: Vector3, b: Vector3, c: Color, w := .012, t := .07) -> void:
	var l := a.distance_to(b)
	if l < .3: return
	var m := MeshInstance3D.new()
	if not cache.has("rod"): cache["rod"] = BoxMesh.new()
	m.mesh = cache["rod"]
	var mt := fade_mat(c, 2.2)
	keep("fade", mt)
	m.material_override = mt
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	put(m, (a + b) / 2)
	m.look_at(b, Vector3.UP if absf((b - a).normalized().y) < .98 else Vector3.RIGHT)
	m.scale = Vector3(w, w, l)
	var tw := m.create_tween()
	tw.tween_property(mt, "albedo_color:a", 0.0, t)
	tw.tween_callback(m.queue_free)
static func zap(from: Vector3, to: Vector3, c: Color, w := .028) -> void: # a crooked line of light
	var n := maxi(2, int(from.distance_to(to) / .9))
	var q := from
	for i in range(1, n + 1):
		var r := from.lerp(to, i / float(n)) + (Vector3(randf_range(-.18, .18), randf_range(-.18, .18), randf_range(-.18, .18)) if i < n else Vector3.ZERO)
		tracer(q, r, c, w, .14)
		q = r
	flare(to, c, .5, .12)
static func ring(pos: Vector3, c: Color, r: float, t: float) -> void:
	var m := MeshInstance3D.new()
	if not cache.has("torus"):
		var x := TorusMesh.new()
		x.inner_radius = .93
		x.outer_radius = 1.0
		x.rings = 48
		x.ring_segments = 6
		cache["torus"] = x
	m.mesh = cache["torus"]
	var mt := fade_mat(c, 2)
	keep("fade", mt)
	m.material_override = mt
	m.scale = Vector3.ONE * .1
	put(m, pos)
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "scale", Vector3(r, r * .4, r), t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mt, "albedo_color:a", 0.0, t)
	tw.chain().tween_callback(m.queue_free)
static func beam(pos: Vector3, c: Color, t := 1.0) -> void:
	var m := MeshInstance3D.new()
	if not cache.has("tube"):
		var x := CylinderMesh.new()
		x.top_radius = .5
		x.bottom_radius = .5
		x.height = 3.9
		x.cap_top = false
		x.cap_bottom = false
		cache["tube"] = x
	m.mesh = cache["tube"]
	var mt := fade_mat(c, .9)
	keep("fade", mt)
	m.material_override = mt
	m.scale = Vector3(.05, 1, .05)
	put(m, pos + Vector3.UP * 1.95)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, t * .35).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(t * .3)
	tw.tween_property(m, "scale", Vector3(.02, 1, .02), t * .35)
	tw.tween_callback(m.queue_free)
	light(pos + Vector3.UP, c, 5, 6, t)
static func boom(pos: Vector3, r := 3.0, c := Color(1, .55, .2)) -> void:
	flare(pos, c, r * .9, .28)
	burst(pos, Vector3.ZERO, c, 36, r * 4, .05, .6)
	ring(pos, c, r, .4)
	light(pos, c, 9, r * 3, .35)
	Sfx.at("boom", pos, 0, 1, 14)
static func mark(pos: Vector3, n: Vector3) -> void:
	var d := Decal.new()
	if not cache.has("hole"):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0, .22, .4, 1])
		g.colors = PackedColorArray([Color(0, 0, 0, 1), Color(.01, .01, .01, 1), Color(.03, .03, .03, .55), Color(.05, .05, .05, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(.5, .5)
		t.fill_to = Vector2(.5, 0)
		cache["hole"] = t
	d.texture_albedo = cache["hole"]
	d.size = Vector3(.14, .12, .14) * randf_range(.8, 1.2)
	put(d, pos)
	if absf(n.y) < .95: d.global_basis = Basis(n.cross(Vector3.UP).normalized(), n, n.cross(Vector3.UP).normalized().cross(n)).orthonormalized()
	var tw := d.create_tween()
	tw.tween_interval(14)
	tw.tween_property(d, "albedo_mix", 0.0, 2)
	tw.tween_callback(d.queue_free)
