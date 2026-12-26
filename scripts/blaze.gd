class_name Blaze extends Node3D
## Burning fuel on the floor. Greys that walk through it catch fire; you are wearing a very good suit.
static var all: Array = []
var life := 3.6
var tick := 0.0
var dmg := 6.0
var p: CPUParticles3D
static func drop(at: Vector3, d: float) -> void:
	for b in all.duplicate():
		if not is_instance_valid(b) or b.is_queued_for_deletion(): all.erase(b)
	for b in all:
		if b.global_position.distance_to(at) < 1.0:
			b.life = maxf(b.life, 3.4)
			b.dmg = d
			return
	if all.size() >= 14: all.pop_front().life = 0
	var b := Blaze.new()
	b.dmg = d
	Fx.put(b, at)
	all.append(b)
static func fire(n: int, life_: float, jet := false) -> CPUParticles3D: # the flame itself, shared with the gun
	var f := CPUParticles3D.new()
	if not Fx.cache.has("flame"):
		var noise := FastNoiseLite.new()
		noise.frequency = .055
		noise.fractal_octaves = 3
		var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		for x in 96:
			for y in 96: # a ragged, licking blob
				var r := Vector2(x - 47.5, y - 47.5).length() / 47.5
				im.set_pixel(x, y, Color(1, 1, 1, clampf(smoothstep(1.0, .15, r + noise.get_noise_2d(x, y) * .55), 0, 1)))
		im.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = ImageTexture.create_from_image(im)
		m.albedo_color = Color(2.2, 2.0, 1.8)
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = .4
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.material = m
		Fx.cache["flame"] = q
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0, .12, .4, .72, 1])
		g.colors = PackedColorArray([Color(.5, .7, 1, .0), Color(1, .80, .38, .62), Color(1, .44, .08, .58), Color(.80, .16, .03, .42), Color(.10, .03, .02, 0)])
		Fx.cache["flamecol"] = g
		var c := Curve.new()
		c.max_value = 1
		for v in [Vector2(0, .13), Vector2(.18, .42), Vector2(.5, .8), Vector2(1, 1)]: c.add_point(v)
		Fx.cache["flamebig"] = c
		var c2 := Curve.new()
		for v in [Vector2(0, .5), Vector2(.25, 1), Vector2(1, .15)]: c2.add_point(v)
		Fx.cache["flamelow"] = c2
	f.mesh = Fx.cache["flame"]
	f.amount = n
	f.lifetime = life_
	f.color_ramp = Fx.cache["flamecol"]
	f.scale_amount_curve = Fx.cache["flamebig" if jet else "flamelow"]
	f.angle_min = -180
	f.angle_max = 180
	f.angular_velocity_min = -160
	f.angular_velocity_max = 160
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return f
func _ready() -> void:
	p = fire(14, .75)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = .5
	p.direction = Vector3.UP
	p.spread = 12
	p.initial_velocity_min = .8
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 1.4, 0)
	p.scale_amount_min = .5
	p.scale_amount_max = 1.0
	add_child(p)
	p.position.y = .2
	if all.size() % 3 == 0:
		var l := OmniLight3D.new()
		l.light_color = Color(1, .5, .15)
		l.light_energy = 2.2
		l.omni_range = 4.5
		l.position.y = .8
		add_child(l)
func _physics_process(d: float) -> void:
	life -= d
	tick -= d
	if life <= 0:
		p.emitting = false
		all.erase(self)
		for c in get_children(): if c is Light3D: c.light_energy = move_toward(c.light_energy, 0, d * 4)
		if life < -1: queue_free()
		return
	if tick > 0: return
	tick = .3
	var g := Game.me
	for a in g.aliens.duplicate():
		if a.alive() and a.state != "spawn" and Vector2(a.global_position.x - global_position.x, a.global_position.z - global_position.z).length() < 1.15:
			a.burn = maxf(a.burn, 2)
			a.hurt(dmg, a.chest(), Vector3.UP, false, true)
	for n in g.targets.duplicate(): if n.alive() and n.global_position.distance_to(global_position) < 1.4: n.hurt(dmg, n.chest(), Vector3.UP, false, true)
