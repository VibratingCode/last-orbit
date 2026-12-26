class_name Drone extends Node3D
## A small friend that hovers at your shoulder and shoots whatever it can see.
var side := 1.0
var rise := 0.0
var cool := 2.0
var t := 0.0
var eye := MeshInstance3D.new()
static func launch(i: int) -> void:
	var d := Drone.new()
	d.side = 1.0 if i % 2 == 0 else -1.0
	d.rise = i / 2 * .42
	Game.me.stage.add_child(d)
	d.global_position = Game.me.player.global_position + Vector3.UP * 2
func _ready() -> void:
	var bx := Level.bx
	var c := Color(.4, .9, 1)
	var m := MeshInstance3D.new()
	m.mesh = Level.forge({hull = [bx.call(Vector3(.20, .15, .24), Vector3.ZERO, .05)], trim = [bx.call(Vector3(.46, .025, .07), Vector3(0, .03, 0), .01), bx.call(Vector3(.10, .03, .18), Vector3(.24, .03, 0), .012), bx.call(Vector3(.10, .03, .18), Vector3(-.24, .03, 0), .012), bx.call(Vector3(.03, .03, .14), Vector3(0, -.08, -.12), .01)], glow = [bx.call(Vector3(.07, .012, .14), Vector3(.24, .01, 0), .003), bx.call(Vector3(.07, .012, .14), Vector3(-.24, .01, 0), .003)]},
		{hull = Level.hull_mat(Color(.80, .84, .86), .4, .3), trim = Level.hull_mat(Color(.12, .14, .16), .4, .7), glow = Fx.glow_mat(c, 2.2)})
	add_child(m)
	var b := SphereMesh.new()
	b.radius = .045
	b.height = .09
	b.material = Fx.glow_mat(c, 3)
	eye.mesh = b
	eye.position = Vector3(0, .01, -.12)
	add_child(eye)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = .35
	l.omni_range = 2
	add_child(l)
func _physics_process(d: float) -> void:
	var g := Game.me
	var p := g.player
	if p == null or g.state != "play" or p.dead: return
	t += d
	var want := p.eye() + Basis(Vector3.UP, p.yaw) * Vector3(1.35 * side, .42 + rise + sin(t * 2.2 + side) * .06, -1.7)
	var w := g.wall(p.eye(), want)
	if w: want = p.eye().lerp(w.position, .7)
	global_position = global_position.lerp(want, minf(1, d * 5)) if global_position.distance_to(want) < 14 else want
	var foe: Alien = null
	var best := 18.0
	for a in g.aliens:
		if not a.alive() or not a.model.visible or a.state == "spawn": continue
		var ds: float = a.chest().distance_to(global_position)
		if ds < best and g.wall(global_position, a.chest()).is_empty():
			best = ds
			foe = a
	var to := foe.chest() if foe else p.eye() + p.look() * 12
	if to.distance_to(global_position) > .2: global_basis = global_basis.orthonormalized().slerp(Basis.looking_at(to - global_position), minf(1, d * 9))
	cool -= d
	if foe and cool <= 0:
		cool = .75 if not g.horde.skills.has("clock") else .37
		var hit := foe.chest()
		Fx.tracer(eye.global_position, hit, Color(.4, .9, 1), .014, .1)
		Fx.flare(eye.global_position, Color(.4, .9, 1), .16, .08)
		Sfx.at("raygun_fire_bay", global_position, -16, 1.8, 5)
		g.horde.helper = true # the drone's kills are not your gun's
		foe.hurt(11 * (1 + .3 * g.deck + .12 * g.horde.round_), hit, (hit - global_position).normalized(), false)
		g.horde.helper = false
