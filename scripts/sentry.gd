class_name Sentry extends Node3D
## The Engineer's turret: folds up out of the floor, shoots until its time runs out.
var life := 20.0
var t := 0.0
var cool := .5
var gun := Node3D.new()
func _ready() -> void:
	var bx := Level.bx
	var c := Color(.36, .95, .82)
	var mats := {hull = Level.hull_mat(Color(.82, .85, .85), .4, .3), trim = Level.hull_mat(Color(.12, .14, .16), .4, .7), glow = Fx.glow_mat(c, 2.4)}
	var m := MeshInstance3D.new()
	m.mesh = Level.forge({hull = [bx.call(Vector3(.52, .10, .52), Vector3(0, .05, 0), .04), bx.call(Vector3(.20, .14, .20), Vector3(0, .68, 0), .03)], trim = [bx.call(Vector3(.12, .62, .12), Vector3(0, .38, 0), .02), bx.call(Vector3(.76, .05, .10), Vector3(0, .03, 0), .015), bx.call(Vector3(.10, .05, .76), Vector3(0, .03, 0), .015)], glow = [bx.call(Vector3(.40, .015, .40), Vector3(0, .105, 0), .004)]}, mats)
	add_child(m)
	var b := MeshInstance3D.new()
	b.mesh = Level.forge({hull = [bx.call(Vector3(.30, .24, .42), Vector3(0, 0, .02), .05), bx.call(Vector3(.10, .20, .26), Vector3(.22, 0, .02), .03), bx.call(Vector3(.10, .20, .26), Vector3(-.22, 0, .02), .03)], trim = [bx.call(Vector3(.05, .05, .50), Vector3(.08, .02, -.40), .012), bx.call(Vector3(.05, .05, .50), Vector3(-.08, .02, -.40), .012)], glow = [bx.call(Vector3(.20, .03, .02), Vector3(0, .07, -.20), .005), bx.call(Vector3(.02, .12, .18), Vector3(.275, 0, .02), .004), bx.call(Vector3(.02, .12, .18), Vector3(-.275, 0, .02), .004)]}, mats)
	gun.add_child(b)
	gun.position.y = .88
	add_child(gun)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.1
	l.omni_range = 3.5
	l.position.y = 1.2
	add_child(l)
	scale = Vector3.ONE * .05
	create_tween().tween_property(self, "scale", Vector3.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _physics_process(d: float) -> void:
	var g := Game.me
	if g.state != "play" or g.player == null or g.player.dead: return
	t += d
	if t > life:
		Fx.boom(gun.global_position, 1.6, Color(.36, .95, .82))
		queue_free()
		return
	var l := g.horde.skills.near(gun.global_position + Vector3.UP * .1, 22, 1)
	var foe: Alien = l[0] if l else null
	var to := foe.chest() if foe else gun.global_position + Vector3(sin(t * .8), 0, cos(t * .8)) * 5
	if t > .4: gun.global_basis = gun.global_basis.orthonormalized().slerp(Basis.looking_at(to - gun.global_position), minf(1, d * 12))
	cool -= d
	if foe and cool <= 0:
		cool = .17
		var tip := gun.global_position - gun.global_basis.z * .66 + gun.global_basis.x * (.08 if int(t * 6) % 2 else -.08)
		Fx.tracer(tip, to, Color(.5, 1, .85), .016, .07)
		Fx.flare(tip, Color(.6, 1, .85), .3, .05)
		Sfx.at("raygun_fire_bay", tip, -13, 1.35, 7)
		g.horde.skills.harm(foe, 20 * g.horde.skills.lift(), tip)
