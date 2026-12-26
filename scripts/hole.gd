class_name Hole extends Node3D
## The Void walker's black hole: drags greys in and grinds them.
var life := 5.0
var small := 1.0
var t := 0.0
var beat := 0.0
var disc := MeshInstance3D.new()
var core := MeshInstance3D.new()
func _ready() -> void:
	var s := SphereMesh.new()
	s.radius = .42
	s.height = .84
	var k := StandardMaterial3D.new()
	k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	k.albedo_color = Color.BLACK
	s.material = k
	core.mesh = s
	add_child(core)
	if not Fx.cache.has("hole_sh"):
		var x := Shader.new()
		x.code = "shader_type spatial;render_mode unshaded,cull_disabled,blend_add,depth_draw_never,shadows_disabled;void fragment(){vec2 p=UV*2.-1.;float r=length(p),a=atan(p.y,p.x);float s=.5+.5*sin(a*3.+14./(r+.18)+TIME*7.);float f=smoothstep(1.,.45,r)*smoothstep(.26,.36,r);ALBEDO=mix(vec3(.45,.12,1.),vec3(1.,.75,1.),pow(smoothstep(.65,.3,r),2.))*(s*s*1.6+.35)*2.2;ALPHA=f;}"
		Fx.cache["hole_sh"] = x
	var sh: Shader = Fx.cache["hole_sh"]
	var m := ShaderMaterial.new()
	m.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 3.4
	disc.mesh = q
	disc.material_override = m
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.rotation = Vector3(-PI / 2 + .35, 0, .2)
	add_child(disc)
	var halo := MeshInstance3D.new() # the ring of bent light that always faces you
	var h := QuadMesh.new()
	h.size = Vector2.ONE * 1.5
	if not Fx.cache.has("hole_hs"):
		var x := Shader.new()
		x.code = "shader_type spatial;render_mode unshaded,blend_add,depth_draw_never,shadows_disabled;void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0].xyz),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1].xyz),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}void fragment(){float r=length(UV*2.-1.);ALBEDO=vec3(.8,.5,1.)*3.;ALPHA=smoothstep(.54,.6,r)*smoothstep(.85,.6,r);}"
		Fx.cache["hole_hs"] = x
	var hs: Shader = Fx.cache["hole_hs"]
	var hm := ShaderMaterial.new()
	hm.shader = hs
	h.material = hm
	halo.mesh = h
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var l := OmniLight3D.new()
	l.light_color = Color(.65, .35, 1)
	l.light_energy = 5
	l.omni_range = 9
	add_child(l)
	scale = Vector3.ONE * .02
	create_tween().tween_property(self, "scale", Vector3.ONE * small, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _physics_process(d: float) -> void:
	var g := Game.me
	if g.state != "play": return
	t += d
	disc.rotate_object_local(Vector3.BACK, d * 2)
	beat -= d
	var hit := beat <= 0
	if hit: beat = .25
	for a in g.aliens.duplicate():
		if not a.alive() or a.state == "spawn": continue
		var v: Vector3 = (global_position - a.global_position) * Vector3(1, 0, 1)
		if v.length() > 7.5 * small or not g.wall(global_position, a.chest()).is_empty(): continue
		if a.kind != "boss" and v.length() > .6: a.move_and_collide(v.normalized() * minf(v.length(), 7.0 * d))
		if hit and v.length() < 3.5: g.horde.skills.harm(a, 13 * g.horde.skills.lift(), global_position)
	if t > life:
		Fx.boom(global_position, 5 * small, Color(.7, .4, 1))
		for a in g.horde.skills.near(global_position, 5 * small, 20): g.horde.skills.harm(a, 90 * g.horde.skills.lift(), global_position)
		queue_free()
