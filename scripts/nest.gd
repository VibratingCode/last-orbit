class_name Nest extends Node3D
## A cluster of eggs. Shoot it, burn it, hit it. It answers with husks.
var hp := 90.0
var maxhp := 90.0
var kind := "nest"
var burn := 0.0
var slow := 0.0
var marked := 0.0
var stagger := 0.0
var velocity := Vector3()
var state := "egg"
var burnt := 0.0
var eggs: Array[MeshInstance3D] = []
var flash := 0.0
var spat := false
func _ready() -> void:
	maxhp *= 1 + .3 * Game.me.deck + .08 * Game.me.horde.round_
	hp = maxhp
	if not Fx.cache.has("egg"):
		var s := SphereMesh.new()
		s.radius = .30
		s.height = .86
		s.radial_segments = 40
		s.rings = 22
		var sh := Shader.new()
		sh.code = "shader_type spatial;instance uniform float hot=0.;varying vec3 p;float n(vec3 q){return sin(q.x*17.+sin(q.y*9.))*sin(q.z*15.+sin(q.x*7.))*sin(q.y*13.);}void vertex(){p=VERTEX;VERTEX+=NORMAL*(n(VERTEX)*.016+sin(TIME*2.4+NODE_POSITION_WORLD.x*3.)*.012);}void fragment(){float v=smoothstep(.12,.0,abs(n(p*.8)));ALBEDO=mix(vec3(.10,.16,.07),vec3(.30,.10,.08),v);ROUGHNESS=.22;SPECULAR=.8;float g=pow(clamp(dot(NORMAL,VIEW),0.,1.),2.);EMISSION=vec3(.35,.85,.18)*(g*.35+v*.25)*(.8+.3*sin(TIME*2.4+NODE_POSITION_WORLD.x*3.))+vec3(1.,.8,.6)*hot;}"
		var m := ShaderMaterial.new()
		m.shader = sh
		s.material = m
		Fx.cache["egg"] = s
	for i in 7:
		var m := MeshInstance3D.new()
		m.mesh = Fx.cache["egg"]
		var a := i * TAU / 6
		m.position = Vector3(cos(a) * .48, .3, sin(a) * .48) if i < 6 else Vector3(0, .48, 0)
		m.rotation = Vector3(sin(a) * .35, a, -cos(a) * .35) if i < 6 else Vector3.ZERO
		m.scale = Vector3.ONE * (randf_range(.75, 1.05) if i < 6 else 1.3)
		add_child(m)
		eggs.append(m)
	var l := OmniLight3D.new()
	l.light_color = Color(.5, 1, .3)
	l.light_energy = 1.4
	l.omni_range = 4
	l.position.y = 1.2
	add_child(l)
func alive() -> bool: return state != "dead"
func chest() -> Vector3: return global_position + Vector3.UP * .5
func head() -> Vector3: return global_position + Vector3.UP * .8
func size() -> float: return 1.0
func move_and_collide(_v): return null
func hit_test(a: Vector3, b: Vector3, fat: float) -> Dictionary:
	if not alive(): return {}
	var p := Geometry3D.get_closest_point_to_segment(chest(), a, b)
	return {who = self, pos = p, head = false, dist = a.distance_to(p)} if p.distance_to(chest()) < .72 + fat else {}
func hurt(d: float, pos: Vector3, _dir: Vector3, _hd: bool, quiet := false) -> void:
	if not alive(): return
	hp -= d
	flash = 1
	Game.me.hud.damage(pos, d, false)
	if not quiet: Fx.burst(pos, Vector3.UP, Color(.6, 1, .25), 8, 3, .03, .5, -8, 1.4)
	if not spat and hp < maxhp * .7 and Game.me.aliens.size() < 10: # it calls for help once
		spat = true
		Sfx.at("groan", chest(), 0, .7)
		var r := Game.me.level.room_at(global_position)
		if r: for i in 2: Game.me.spawn("husk", r)
	if hp <= 0:
		state = "dead"
		Fx.boom(chest(), 2.2, Color(.6, 1, .25))
		Fx.burst(chest(), Vector3.UP, Color(.4, .9, .15), 40, 6, .06, .9, -9, 1.4)
		Game.me.targets.erase(self)
		Game.me.missions.did("nests")
		queue_free()
func _process(d: float) -> void:
	flash = maxf(0, flash - d * 6)
	for m in eggs: m.set_instance_shader_parameter("hot", flash * .8)
	if burn > 0:
		burn -= d
		burnt += d
		if burnt > .4:
			burnt = 0
			Fx.burst(chest(), Vector3.UP, Color(1, .5, .1), 5, 2, .03, .5, 2)
			hurt(maxhp * .08, chest(), Vector3.UP, false, true)
