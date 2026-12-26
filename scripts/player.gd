class_name Player extends CharacterBody3D
## The astronaut: movement, five guns with real reloads, and everything upgrades change.
const BASE := {
	Pistol = {name = "M9 Sidearm", dmg = 19.0, mag = 12, every = .15, spread = .9, pellets = 1, kick = 1.0, snd = "pistol", muzzle = 19.6, reserve = -1, sight = 2.4, zoom = 58.0, head = 2.0, casing = "pistol", auto = false, tag = "Never runs out of spare magazines"},
	Revolver = {name = "Ironclad .44", dmg = 66.0, mag = 6, every = .36, spread = .4, pellets = 1, kick = 2.6, snd = "revolver", muzzle = 21.4, reserve = 48, sight = 2.05, zoom = 52.0, head = 2.5, casing = "", auto = false, tag = "Huge headshots"},
	Shotgun = {name = "Drift 12", dmg = 12.5, mag = 6, every = .80, spread = 3.4, pellets = 10, kick = 3.6, snd = "shotgun", muzzle = 76.6, reserve = 42, sight = 2.45, zoom = 60.0, head = 1.5, casing = "hull", fall = true, auto = false, tag = "Clears a doorway"},
	Rifle = {name = "Cold Bore Mk 5", dmg = 170.0, mag = 5, every = 1.36, spread = 2.0, pellets = 1, kick = 3.4, snd = "rifle", muzzle = 82.5, reserve = 35, sight = 5.0, zoom = 20.0, head = 3.0, casing = "rifle", pierce = 4, auto = false, tag = "Goes through the whole line"},
	RayGun = {name = "Stolen Ray Gun", dmg = 25.0, mag = 24, every = .15, spread = .7, pellets = 1, kick = .8, snd = "raygun", muzzle = 22.0, reserve = 192, sight = 7.4, zoom = 58.0, head = 1.6, casing = "", bolt = {v = 46.0, size = .9}, auto = true, tag = "Hold the trigger"}}
static var GUNS := Arsenal.build(BASE) # the five frames, and seventy guns built on them
const ORDER := ["Pistol", "Revolver", "Shotgun", "Rifle", "RayGun"]
const EVENTS := {Pistol_Reload = [[.30, "mag_out"], [1.15, "mag_in"]], Pistol_EmptyReload = [[.30, "mag_out"], [1.15, "mag_in"], [1.95, "slide"]], Revolver_Reload = [[.16, "cyl_open"], [.50, "eject"], [1.5, "round_in"], [2.24, "cyl_close"]],
	Shotgun_Fire = [[.36, "pump_back"], [.56, "pump_fwd"]], Shotgun_LoadShell = [[.33, "shell_in"]], Shotgun_LoadEnd = [[.34, "pump_back"], [.54, "pump_fwd"]], Rifle_Fire = [[.40, "bolt_up"], [.55, "bolt_back"], [.78, "bolt_fwd"], [.99, "bolt_down"]],
	Rifle_LoadStart = [[.27, "bolt_up"], [.42, "bolt_back"]], Rifle_LoadShell = [[.36, "round_in"]], Rifle_LoadEnd = [[.17, "bolt_fwd"], [.37, "bolt_down"]], RayGun_Reload = [[.42, "raygun_reload"]]}
var cam := Camera3D.new()
var holder := Node3D.new()
var vm: Node3D
var ap: AnimationPlayer
var nodes := {}
var hips := {}
var torch := SpotLight3D.new()
var yaw := 0.0
var pitch := 0.0
var st := {} # what the upgrades add up to
var hp := 100.0
var shield := 40.0
var since := 9.0
var guns: Array[String] = ["Pistol"]
var ammo := {}
var spare := {}
var gun := "Pistol"
var clip := ""
var act := {}
var ads := 0.0
var cool := 0.0
var recoil := Vector2()
var shake := 0.0
var bob := 0.0
var air := 0
var dash_t := 0.0
var dash_cd := 0.0
var dash_v := Vector3()
var frenzy := 0.0
var ground := true
var fall := 0.0
var sway := Vector2()
var foot := 0.0
var queued := false
var dead := false
var land := 0.0
var bot_t := 0.0
var bot_go := Vector3()
var bot_jink := 0.0
var stuck := 0.0
var stuck_at := Vector3()
var flashes := {}
var packed := {}
var worn := {} # which gun each frame is dressed as
var burst_left := 0
var burst_t := 0.0
var spin := 0.0
var shove := 0.0
var quiet_t := 0.0
var virgin := true # nothing fired since the last reload
var on_foe = null
var heat := 0.0
var grudge := {}
static func basic() -> Dictionary:
	return {hpmax = 100.0, shmax = 40.0, shrate = 14.0, dmg = 1.0, rate = 1.0, reload = 1.0, mag = 1.0, crit = 1.0, speed = 1.0, jumps = 1, dash = 1.4, leech = 0.0, boom = 0.0, burn = 0.0, chain = 0.0, pierce = 0, frenzy = 0.0, nova = 0.0, spread = 1.0, thrift = 0.0, slow = 0.0, armor = 0.0, luck = 0.0, melee = 1.0, second = 0, exec = 0.0, slots = 5}
func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = .34
	s.height = 1.78
	c.shape = s
	c.position.y = .89
	add_child(c)
	add_child(cam)
	cam.position.y = 1.62
	cam.fov = 78
	cam.near = .03
	cam.far = 900
	cam.add_child(holder)
	vm = Game.me.hands.instantiate()
	holder.add_child(vm)
	ap = vm.find_children("*", "AnimationPlayer")[0]
	for n in ORDER:
		nodes[n] = vm.find_child(n, true, false)
		ap.get_animation(n + "_Idle").loop_mode = Animation.LOOP_LINEAR
		ap.get_animation(n + "_Sprint").loop_mode = Animation.LOOP_LINEAR
		var x: Transform3D = nodes[n].transform
		hips[n] = Transform3D(x.basis.orthonormalized(), x.origin * .01)
	for m: MeshInstance3D in vm.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 4
		m.layers = 2
		m.lod_bias = 1
		for i in m.mesh.get_surface_count():
			var o := m.mesh.surface_get_material(i) as StandardMaterial3D
			if o == null: continue
			m.set_surface_override_material(i, view_mat(o, String(m.name).begins_with("Rifle")))
	for n in ORDER:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(16, 16)
		f.mesh = q
		var mt := Fx.fade_mat(Color(1, .72, .35) if n != "RayGun" else Color(.35, 1, .5), 5)
		mt.albedo_texture = Fx.halo()
		mt.use_fov_override = true
		mt.fov_override = 60
		mt.use_z_clip_scale = true
		mt.z_clip_scale = .22
		f.material_override = mt
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position.z = -GUNS[n].muzzle - 2
		f.visible = false
		nodes[n].add_child(f)
		flashes[n] = f
	torch.light_color = Color(.95, .97, 1)
	torch.light_energy = 2.2
	torch.spot_range = 26
	torch.spot_angle = 27
	torch.spot_angle_attenuation = .7
	torch.shadow_enabled = true
	torch.light_cull_mask = 1
	torch.position = Vector3(.18, -.05, 0)
	cam.add_child(torch)
	st = basic()
	for g in ORDER: paint(g)
static var lenses := {} # the hands' own version of each material, kept from run to run
static func view_mat(o: StandardMaterial3D, rifle: bool) -> StandardMaterial3D:
	if lenses.has(o): return lenses[o]
	var q: StandardMaterial3D = o.duplicate()
	Arsenal.near(q)
	if o.resource_name == "RayPlasma": q.emission_energy_multiplier = 3
	if o.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and o.albedo_texture == null: q.albedo_color = Color(.2, .3, .3, .16)
	if rifle and not o.vertex_color_use_as_albedo and o.albedo_texture == null: # scope lenses
		q.albedo_color = Color(.012, .03, .045)
		q.metallic = .6
		q.roughness = .06
	lenses[o] = q
	return q
func fill() -> void:
	hp = st.hpmax
	shield = st.shmax
	for g in guns:
		ammo[g] = cap(g)
		spare[g] = GUNS[g].reserve
	show_gun("Pistol")
func base(g: String) -> String: return GUNS[g].base
func cap(g: String) -> int: return maxi(1, roundi(GUNS[g].mag * st.mag * (1.5 if packed.has(g) else 1.0)))
func stock(g: String) -> int: return roundi(GUNS[g].reserve * (1.5 if packed.has(g) else 1.0))
func title(g: String) -> String: return Horde.PACKED.get(g, "%s, overcharged" % GUNS[g].name) if packed.has(g) else GUNS[g].name
## The Overcharger: far more damage, a bigger magazine and a violet glow.
func pack(g: String) -> void:
	packed[g] = true
	ammo[g] = cap(g)
	if spare[g] >= 0: spare[g] = maxi(spare[g], stock(g))
	paint(g)
	start("Draw", 1.0, Callable(), 0)
func paint(g: String) -> void: # overcharged violet, or the finish picked in the Workshop
	var b := base(g)
	if worn.get(b, b) != g: return
	var f := Shop.finish(g)
	Shop.coat(nodes[b], Color(.075, .018, .15) if packed.has(g) else Shop.FINISH[f][1], packed.has(g) or f > 0, true)
	var fl: MeshInstance3D = flashes[b]
	fl.material_override.albedo_color = Color(3.2, 1.5, 5) if packed.has(g) else GUNS[g].col * 5
	fl.position.z = (-GUNS[g].muzzle - 2) * (1.0)
func dress(g: String) -> void:
	var b := base(g)
	if worn.get(b, "") != g:
		worn[b] = g
		Arsenal.wear(nodes[b], g, true)
	paint(g)
func lose(g: String) -> void: # its replacement starts from scratch
	guns.erase(g)
	if packed.erase(g): paint(g)
func give(g: String) -> void:
	if not guns.has(g):
		if guns.size() >= st.slots: lose(gun)
		guns.append(g)
	ammo[g] = cap(g)
	spare[g] = -1 if GUNS[g].reserve < 0 else maxi(spare.get(g, 0), stock(g))
	swap(g)
func eye() -> Vector3: return global_position + Vector3.UP * 1.62
func chest() -> Vector3: return global_position + Vector3.UP * 1.15
func look() -> Vector3: return -cam.global_basis.z
# ---------- animation ----------
func play(n: String, sp := 1.0, bl := .08) -> void:
	clip = n
	ap.stop(true)
	ap.play(base(gun) + "_" + n, bl, sp)
func start(n: String, sp := 1.0, then := Callable(), bl := .08) -> void:
	play(n, sp, bl)
	act = {n = n, t = 0.0, d = ap.get_animation(base(gun) + "_" + n).length, sp = sp, then = then, ev = EVENTS.get(base(gun) + "_" + n, []).duplicate()}
func show_gun(g: String) -> void:
	gun = g
	dress(g)
	for n in ORDER: nodes[n].visible = n == base(g)
	burst_left = 0
	spin = 0
	heat = 0
	start("Draw", 1.3, Callable(), 0)
	Sfx.play("draw", -8)
func swap(g: String) -> void:
	if g == gun or not guns.has(g) or act.get("n", "") == "Holster": return
	start("Holster", 1.7, func(): show_gun(g))
func reload() -> void:
	if act.get("n", "") in ["Reload", "EmptyReload", "LoadStart", "LoadShell", "LoadEnd", "Holster", "Draw", "Melee"] or ammo[gun] >= cap(gun) or spare[gun] == 0: return
	if act.get("n", "") == "Fire" and act.t < .2: return
	var s: float = st.reload
	burst_left = 0
	if base(gun) in ["Shotgun", "Rifle"]: start("LoadStart", s * 1.15, shell)
	else:
		var n := "EmptyReload" if base(gun) == "Pistol" and ammo[gun] == 0 else "Reload"
		start(n, s * (1.15 if base(gun) != "Revolver" else 1.0), func(): top_up(cap(gun)))
func top_up(n: int) -> void:
	var need := mini(n, cap(gun) - ammo[gun])
	if spare[gun] >= 0:
		need = mini(need, spare[gun])
		spare[gun] -= need
	ammo[gun] += need
	virgin = true
	if need > 0 and Game.me.horde.skills.has("fresh"): Game.me.horde.skills.fresh = 3
func shell() -> void:
	if queued or ammo[gun] >= cap(gun) or spare[gun] == 0:
		queued = false
		start("LoadEnd", st.reload * 1.1)
		return
	start("LoadShell", st.reload * 1.15, func():
		top_up(maxi(1, ceili(cap(gun) / float(mini(GUNS[gun].mag, BASE[base(gun)].mag)))))
		shell(), .05)
func busy() -> bool: return not act.is_empty() and not (act.n == "Fire")
# ---------- shooting ----------
func fire() -> void:
	var g: Dictionary = GUNS[gun]
	if cool > 0 or dead: return
	if act.get("n", "") in ["LoadStart", "LoadShell"] and ammo[gun] > 0:
		queued = true
		return
	if busy(): return
	if ammo[gun] <= 0:
		Sfx.play("dry", -6)
		cool = .25
		reload()
		return
	var haste: float = st.rate * Game.me.horde.skills.haste() * (1 + (st.frenzy if frenzy > 0 else 0.0))
	cool = maxf(cool, -.016) + g.every / haste / (lerpf(.22, 1.0, spin) if g.has("spin") else 1.0)
	burst_left = g.get("burst", 1) - 1
	burst_t = .065 / haste
	var fast: float = haste * BASE[g.base].every / g.every
	if fast > 2.4 or g.has("open") or g.has("burst"): # too quick for the hands to work the action
		if clip != "Idle" or not act.is_empty():
			act = {}
			play("Idle", 1.0, .1)
	else: start("Fire", clampf(fast, .75, 2.4), Callable(), .03)
	shoot()
func shoot() -> void: # one round leaves the gun
	var g: Dictionary = GUNS[gun]
	var ray_: bool = g.base == "RayGun"
	Game.me.stats.shots = Game.me.stats.get("shots", 0) + 1
	var boost := 1.0
	if g.has("last") and ammo[gun] == 1: boost = g.last
	if g.has("first") and virgin: boost = g.first
	virgin = false
	if randf() >= st.thrift and not Game.me.horde.skills.going("deadeye"): ammo[gun] -= 1
	if g.has("flame"):
		flame(g)
		return
	if quiet_t <= 0:
		quiet_t = g.get("quiet", 0.0)
		var key: String = g.snd
		if not key.contains("_"): key += "_fire_bay" if ray_ else "_shot_bay"
		Sfx.play(key, (-4 if not ray_ else -6) + (3 if boost > 1 else 0), g.get("pitch", 1.0) * (.84 if packed.has(gun) else 1.0))
	if g.casing != "" and not g.has("bolt"): get_tree().create_timer(.75 if g.base in ["Shotgun", "Rifle"] and not g.has("open") else .42).timeout.connect(func(): Sfx.play("casing_" + g.casing, -15))
	recoil += Vector2(randf_range(-.25, .25), 1) * g.kick * .011 * (1 - .35 * ads)
	shove = minf(1.6, shove + g.kick * .35)
	shake = maxf(shake, g.kick * .10)
	Pad.rumble(.15 + g.kick * .10, minf(1, g.kick * .22), .06 + g.kick * .03)
	var tip := tip_at()
	var tone: Color = g.col if not packed.has(gun) else Horde.VIOLET
	if g.every > .055 or randf() < .5:
		var fl: MeshInstance3D = flashes[g.base]
		fl.visible = true
		fl.rotation.z = randf() * TAU
		fl.scale = Vector3.ONE * randf_range(.8, 1.3) * clampf(.55 + g.kick * .28, .6, 2.0)
		var tw := fl.create_tween()
		tw.tween_interval(.045)
		tw.tween_callback(fl.hide)
		Fx.light(tip, tone, 4, 9, .08)
	var moving := Vector2(velocity.x, velocity.z).length() / 6
	var sp: float = deg_to_rad(g.spread) * st.spread * lerpf(1.0, .12 if g.pellets < 5 else .75, ads) * (1 + moving * .5 * (1 - ads))
	if g.has("spray"): Fx.burst(tip, look(), tone, 9, 13, .07, .5, 1.5, 2.2)
	if g.has("wave"): Fx.ring(tip + look() * 1.5, tone, 5, .35)
	for i in g.pellets:
		var a := randf() * TAU
		var q := sp * sqrt(randf())
		var side: float = deg_to_rad(g.fan) * ((i + .5) / g.pellets - .5) * 2 if g.has("fan") else 0.0
		var dir := (cam.global_basis * Vector3(cos(a) * tan(q) + tan(side), sin(a) * tan(q), -1)).normalized()
		if g.has("bolt"):
			var far := eye() + dir * 60
			var hit := Game.me.wall(eye(), far)
			var foe := Game.me.trace(eye(), hit.position if hit else far, .06, [])
			var goal: Vector3 = foe.pos if foe else (hit.position if hit else far)
			if goal.distance_to(tip) < 1.2: goal = tip + dir
			var o: Dictionary = g.bolt
			var b := Bolt.fire(tip, (goal - tip).normalized() * o.v, g.dmg * power() * boost, tone if not g.has("rainbow") else Color.from_hsv(i / 5.0, .75, 1), o.size)
			b.mine = true
			b.load_up(g, st.pierce)
			if randf() < st.boom / float(g.pellets): b.blast = maxf(b.blast, 2.6)
		else: ray(dir, g, tip, boost, tone)
	Game.me.horde.skills.fresh -= 1
	Game.me.alert(global_position)
# ---------- the flamethrower ----------
var jet: CPUParticles3D
var embers: CPUParticles3D
var glow: OmniLight3D
var roar := AudioStreamPlayer.new()
var lit := 0.0 # how long the trigger still counts as held
var squirt := 0
func flame(g: Dictionary) -> void: # a cone of burning fuel; hurts three ticks at a time
	if lit <= 0:
		Sfx.play("fl_start", -3)
		squirt = 2
	lit = .13
	squirt += 1
	shake = maxf(shake, .16)
	Pad.rumble(.35, .12, .1)
	if squirt % 3: return
	var from := eye()
	var f := look()
	var d: float = g.dmg * 3 * power()
	for a in Game.me.aliens.duplicate() + Game.me.targets.duplicate():
		if not a.alive() or a.state == "spawn" or not (a is Nest or a.model.visible): continue
		var v: Vector3 = a.chest() - from
		var along := v.dot(f)
		if along < -.2 or along > g.flame or (v - f * along).length() > .55 + along * .13 or Game.me.wall(from, a.chest()): continue
		a.hurt(d * (1.25 - .6 * along / g.flame), a.chest(), f, false, squirt % 6 != 0)
		affect(g, a, false, d, a.chest(), f)
		if squirt % 6 == 0 or not a.alive(): landed(a, false, d)
	if squirt % 6 == 0: # light whatever it reaches
		var w := Game.me.wall(from, from + f * g.flame)
		var at: Vector3 = w.position + w.normal * .3 if w else from + f * g.flame
		if w or f.y < -.05: Blaze.drop(Vector3(at.x, .02, at.z), 5 * power())
func _jet(d: float) -> void:
	lit = maxf(0, lit - d)
	var on := lit > 0 and not dead
	if jet == null:
		if not on: return
		jet = Blaze.fire(150, .62, true)
		jet.spread = 5
		jet.initial_velocity_min = 19
		jet.initial_velocity_max = 25
		jet.linear_accel_min = -12
		jet.linear_accel_max = -6
		jet.gravity = Vector3(0, 1.5, 0)
		jet.scale_amount_min = 1.5
		jet.scale_amount_max = 3.0
		jet.direction = Vector3.FORWARD
		get_parent().add_child(jet)
		embers = CPUParticles3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * .022
		b.material = Fx.glow_mat(Color(1, .55, .15), 3.5)
		embers.mesh = b
		embers.amount = 40
		embers.lifetime = .9
		embers.direction = Vector3.FORWARD
		embers.spread = 11
		embers.initial_velocity_min = 8
		embers.initial_velocity_max = 20
		embers.gravity = Vector3(0, -5, 0)
		embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(embers)
		glow = OmniLight3D.new()
		glow.light_color = Color(1, .52, .18)
		glow.omni_range = 11
		get_parent().add_child(glow)
		var s: AudioStreamWAV = Sfx.me.pick("fl_loop")
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		roar.stream = s
		roar.bus = &"Sfx"
		roar.volume_db = -60
		add_child(roar)
	if on and not roar.playing: roar.play()
	if jet.emitting and not on: Sfx.play("fl_stop", -8)
	jet.emitting = on
	embers.emitting = on
	var x := Transform3D(cam.global_basis, tip_at() if nodes else eye())
	jet.global_transform = x
	embers.global_transform = x
	if on:
		var w := Game.me.wall(eye(), eye() + look() * 13)
		jet.lifetime = clampf((w.position.distance_to(eye()) if w else 13.0) / 19.0, .10, .62) # no flames through walls
	glow.global_position = eye() + look() * (2.5 if on else 1.0)
	glow.light_energy = lerpf(glow.light_energy, (4.5 + sin(Game.me.clock * 41) * .7 + sin(Game.me.clock * 67) * .5) if on else 0.0, minf(1, d * 14))
	roar.volume_db = move_toward(roar.volume_db, -5.0 if on else -60.0, d * (900 if on else 260))
	if roar.volume_db <= -59 and roar.playing: roar.stop()
func power() -> float: return st.dmg * (1.0 + (st.exec if hp < st.hpmax * .4 else 0.0)) * (2.3 if packed.has(gun) else 1.0) * (1 + .04 * Shop.rank(gun)) * Game.me.horde.skills.power() * (1 + grudge.get(gun, 0.0))
func tip_at() -> Vector3:
	var p: Vector3 = cam.global_transform.affine_inverse() * (nodes[base(gun)].global_transform * Vector3(0, 0, -GUNS[gun].muzzle))
	var s := tan(deg_to_rad(cam.fov) / 2) / tan(deg_to_rad(60.0) / 2)
	return cam.global_transform * Vector3(p.x * s, p.y * s, p.z)
func ray(dir: Vector3, g: Dictionary, tip: Vector3, boost: float, tone: Color) -> void:
	var from := eye()
	var to: Vector3 = from + dir * g.get("reach", 120.0)
	var w := Game.me.wall(from, to)
	if w: to = w.position
	var left: int = st.pierce + g.get("pierce", 0)
	var seen: Array = []
	while true:
		var h := Game.me.trace(from, to, .015 if not g.has("spray") else .2, seen)
		if h.is_empty(): break
		seen.append(h.who)
		var d: float = g.dmg * power() * boost * (g.head * st.crit if h.head else 1.0)
		if g.has("fall"): d *= clampf(1.25 - h.dist * .05, .35, 1)
		if g.has("far"): d *= 1 + minf(1.6, h.dist * .055)
		if g.has("ramp"):
			heat = minf(1.0, heat + g.ramp) if h.who == on_foe else 0.0
			on_foe = h.who
			d *= 1 + heat
		h.who.hurt(d, h.pos, dir, h.head)
		landed(h.who, h.head, d)
		affect(g, h.who, h.head, d, h.pos, dir)
		if randf() < st.boom / maxf(1, g.pellets * .3): Bolt.blow(h.pos, 2.6, maxf(30, d), Color(1, .55, .2), h.who)
		if left <= 0:
			to = h.pos
			w = {}
			break
		left -= 1
	if g.has("bent"): Fx.zap(tip, to, tone, .03)
	elif not g.has("spray") and not g.has("wave"): Fx.tracer(tip, to, tone, g.get("thick", .02 if g.kick >= 3.4 and g.pellets == 1 else .010), .14 if g.kick >= 3.4 and g.pellets == 1 else .06)
	if w:
		if g.has("meteor"): meteor(to + w.normal * .1, g)
		if g.has("blast"): Bolt.blow(to + w.normal * .1, g.blast, g.dmg * power() * .6, tone, null)
		if g.has("spray") or g.has("quiet") and randf() > .3: return
		Fx.burst(to, w.normal, tone.lerp(Color(1, .7, .35), .5), 7, 5, .012, .3)
		Fx.mark(to, w.normal)
		if randf() < (1.0 if g.pellets == 1 else .25): Sfx.at("steel_small", to, -14)
func meteor(p: Vector3, g: Dictionary) -> void:
	var top := Vector3(p.x + .8, 3.6, p.z + .5)
	Fx.ring(Vector3(p.x, .15, p.z), g.col, g.meteor, .5)
	var d: float = g.dmg * power()
	get_tree().create_timer(.38, false).timeout.connect(func():
		Fx.tracer(top, p, g.col, .35, .25)
		Bolt.blow(Vector3(p.x, .5, p.z), g.meteor, d * 1.4, g.col, null))
## Everything a gun does to a grey besides hurting it.
func affect(g: Dictionary, a, hd: bool, d: float, pos: Vector3, dir: Vector3) -> void:
	var gm := Game.me
	var tone: Color = g.col
	if a is Nest:
		if g.has("burn"): a.burn = 3
		return
	if g.has("leech"): hp = minf(st.hpmax, hp + g.leech)
	if g.has("grudge") and not a.alive(): grudge[gun] = minf(1.0, grudge.get(gun, 0.0) + g.grudge)
	if g.has("gone") and not a.alive(): Bolt.blow(a.chest(), g.gone, g.dmg * power() * 1.2, tone, a)
	if g.has("blast") and not g.has("bolt"): Bolt.blow(pos, g.blast, d * .6, tone, a)
	if g.has("meteor"): meteor(pos, g)
	if g.has("chain"):
		for o in gm.horde.skills.near(a.chest(), 7, g.chain, [a]):
			Fx.zap(a.chest(), o.chest(), tone, .022)
			o.hurt(d * .5, o.chest(), (o.chest() - a.chest()).normalized(), false)
	if g.has("hop"):
		var from = a
		var hit := [a]
		for i in g.hop:
			var l: Array = gm.horde.skills.near(from.chest(), 9, 1, hit)
			if l.is_empty(): break
			Fx.tracer(from.chest(), l[0].chest(), tone, .018, .16)
			l[0].hurt(d * .75, l[0].chest(), (l[0].chest() - from.chest()).normalized(), false)
			hit.append(l[0])
			from = l[0]
	if g.has("chill"):
		Fx.ring(a.chest(), tone, g.chill, .4)
		for o in gm.horde.skills.near(a.chest(), g.chill, 9): o.slow = maxf(o.slow, g.slow)
	if not a.alive(): return
	if g.has("burn"): a.burn = 3
	if g.has("slow"): a.slow = maxf(a.slow, g.slow)
	if g.has("mark"): a.marked = gm.stats.time + 4
	if g.has("stun") and randf() < g.stun and a.kind != "boss": a.stagger = a.maxhp
	if a.kind != "boss" and (g.has("push") or g.has("pull")):
		var flat := (dir * Vector3(1, 0, 1)).normalized()
		if g.has("push"): a.move_and_collide(flat * g.push)
		elif a.global_position.distance_to(global_position) > 2.2: a.move_and_collide(-flat * g.pull)
func landed(a, hd: bool, d: float) -> void:
	Game.me.stats.landed = Game.me.stats.get("landed", 0) + 1
	Game.me.hud.hit(hd, not a.alive())
	if a is Nest:
		Sfx.play("tick", -9)
		return
	Game.me.horde.on_hit(a)
	Game.me.horde.skills.on_hit(a, hd, d)
	Sfx.play("crit" if hd else "tick", -9)
	if not a.alive(): return
	if randf() < st.burn: a.burn = 3
	if st.slow > 0: a.slow = st.slow
	if randf() < st.chain:
		var n := 0
		for o in Game.me.aliens.duplicate():
			if o != a and o.alive() and o.chest().distance_to(a.chest()) < 6 and n < 3:
				n += 1
				Fx.tracer(a.chest(), o.chest(), Color(.5, .75, 1), .03, .2)
				o.hurt(d * .5, o.chest(), (o.chest() - a.chest()).normalized(), false)
func melee() -> void:
	if act.get("n", "") in ["Melee", "Holster", "Draw"]: return
	start("Melee", 1.25)
	Sfx.play("dash", -8, 1.4)
	get_tree().create_timer(.17).timeout.connect(func():
		Game.me.horde.skills.on_melee()
		for n in Game.me.targets.duplicate(): if n.alive() and n.chest().distance_to(eye()) < 2.8: n.hurt(60 * st.melee * power(), n.chest(), look(), false)
		for a in Game.me.aliens.duplicate():
			var v: Vector3 = a.chest() - eye()
			if a.alive() and v.length() < 2.6 + a.size() * .2 and v.normalized().dot(look()) > .55:
				Game.me.horde.fists = true
				a.hurt(55 * st.melee * Game.me.horde.skills.melee() * power(), a.chest(), look(), false)
				Game.me.horde.fists = false
				a.stagger += 60
				a.velocity += look() * 5
				landed(a, false, 55)
				Sfx.play("thud", -2)
				Pad.rumble(.2, .7, .12)
				shake = .5)
func hurt(d: float, from: Vector3) -> void:
	if dead or dash_t > 0 or Game.me.state != "play": return
	d *= (1 - st.armor) * Game.me.horde.skills.guard()
	if Game.bot and Game.me.god: d = 0
	since = 0
	Game.me.hud.pain(from)
	Game.me.stats.taken += d
	shake = maxf(shake, .45)
	Pad.rumble(.5, .65, .18)
	if shield > 0:
		shield -= d
		if shield <= 0:
			d = -shield
			shield = 0
			Sfx.play("shieldbreak", -5)
			if st.nova > 0:
				Fx.ring(global_position + Vector3.UP * .4, Color(.4, .75, 1), 6, .5)
				for a in Game.me.aliens.duplicate():
					if a.global_position.distance_to(global_position) < 6: a.hurt(st.nova, a.chest(), Vector3.UP, false)
		else:
			Sfx.play("raygun_hit", -8)
			return
	hp -= d
	Sfx.play("hurt", -3)
	if hp > 0 and hp < st.hpmax * .3 and Game.me.on("panic"):
		Game.me.active.erase("panic")
		Fx.boom(chest(), 7)
		for a in Game.me.aliens.duplicate(): if a.global_position.distance_to(global_position) < 7: a.hurt(180, a.chest(), Vector3.UP, false)
		Game.me.hud.say("Panic charge", "That bought you a moment")
	if Game.bot: Game.me.log_hp()
	if hp <= 0:
		if Game.me.mode == "guns":
			Game.me.knocked()
			return
		if st.second > 0:
			st.second -= 1
			hp = st.hpmax * .5
			shield = st.shmax
			Fx.boom(chest(), 7, Color(.5, .8, 1))
			for a in Game.me.aliens.duplicate(): if a.global_position.distance_to(global_position) < 8: a.hurt(120, a.chest(), Vector3.UP, false)
			Game.me.hud.say("Second wind", "Your backup life support kicked in")
			return
		hp = 0
		dead = true
		Game.me.die()
func on_kill() -> void:
	if st.leech > 0: hp = minf(st.hpmax, hp + st.leech)
	if st.frenzy > 0: frenzy = 3.5
# ---------- movement ----------
func _unhandled_input(e: InputEvent) -> void:
	if Game.me.state != "play" or dead or Game.bot: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = .0021 * Game.me.opt.sens * cam.fov / 78
		yaw -= e.screen_relative.x * s
		pitch = clampf(pitch - e.screen_relative.y * s, -1.5, 1.5)
		sway = (sway + e.screen_relative * .0009).limit_length(.05)
	if e.is_action_pressed("reload"): reload()
	elif e.is_action_pressed("melee"): melee()
	elif e.is_action_pressed("torch"):
		torch.visible = not torch.visible
		Sfx.play("dry", -12, 1.6)
	elif e.is_action_pressed("dash"): dash()
	elif e.is_action_pressed("next"): swap(guns[(guns.find(gun) + 1) % guns.size()])
	elif e.is_action_pressed("prev"): swap(guns[(guns.find(gun) - 1 + guns.size()) % guns.size()])
	for i in 5:
		if e.is_action_pressed("gun%d" % (i + 1)): swap(guns[i] if i < guns.size() else gun)
func dash(dir := Vector3.ZERO) -> void:
	if dash_cd > 0 or dead: return
	if dir == Vector3.ZERO:
		var i := Input.get_vector("left", "right", "fwd", "back")
		dir = Basis(Vector3.UP, yaw) * (Vector3(i.x, 0, i.y) if i.length() > .1 else Vector3.FORWARD)
	dash_v = dir.normalized() * 17
	dash_t = .17
	dash_cd = st.dash
	Game.me.horde.skills.on_dash()
	Sfx.play("dash", -4)
func _physics_process(d: float) -> void:
	if Game.me.state != "play": return
	var mv := Vector3()
	var run := false
	var jump := false
	var aim := false
	var pull := false
	if Game.bot:
		var b := _bot(d)
		mv = b[0]
		aim = b[1]
		pull = b[2]
		run = Game.racing and Game.me.aliens.is_empty() and mv.length() > .5
		if run and dash_cd <= 0 and mv.normalized().dot(Basis(Vector3.UP, yaw) * Vector3.FORWARD) > .97: dash(mv)
	elif not dead and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Pad.me.on):
		var turn := Pad.me.look(d, self)
		yaw += turn.x
		pitch = clampf(pitch + turn.y, -1.5, 1.5)
		sway = (sway - turn * .35).limit_length(.05)
		var i := Input.get_vector("left", "right", "fwd", "back")
		mv = Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y)
		aim = Input.is_action_pressed("aim")
		if i.y > -.3 or aim: Pad.me.sprint = false
		run = (Input.is_action_pressed("run") or Pad.me.sprint) and i.y < -.3 and not aim
		jump = Input.is_action_just_pressed("jump")
		pull = Input.is_action_pressed("fire") if GUNS[gun].auto else Input.is_action_just_pressed("fire")
	if pull: run = false
	var reloading: bool = act.get("n", "") in ["Reload", "EmptyReload", "LoadStart", "LoadShell", "LoadEnd", "Holster", "Draw", "Melee"]
	var pace: float = 5.4 * st.speed * Game.me.horde.skills.speed() * (1.42 if run else 1.0) * (.62 if aim and not reloading else 1.0) * (1.15 if frenzy > 0 else 1.0)
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(mv * pace, minf(1, d * (13 if ground else 3.5)))
	if dash_t > 0:
		dash_t -= d
		flat = dash_v if dash_t > 0 else dash_v.normalized() * pace
	velocity = Vector3(flat.x, velocity.y - 17 * d, flat.z)
	if jump and air < st.jumps:
		velocity.y = 5.6
		air += 1
		Sfx.play("step", -10, .8)
	fall = velocity.y
	move_and_slide()
	var on := is_on_floor()
	if on and not ground:
		land = clampf(-fall * .012, 0, .12)
		Sfx.play("step", -6)
	if on: air = 0
	ground = on
	if on: foot += Vector2(velocity.x, velocity.z).length() * d
	if foot > (2.1 if not run else 2.7):
		foot = 0
		Sfx.play("step", -14 if not run else -10)
	since += d
	dash_cd -= d
	frenzy -= d
	cool -= d
	quiet_t -= d
	shove = lerpf(shove, 0, minf(1, d * 14))
	spin = move_toward(spin, 1.0 if pull and ammo[gun] > 0 and not busy() else 0.0, d * (1.3 if pull else .7))
	if burst_left > 0 and not dead:
		burst_t -= d
		if burst_t <= 0:
			burst_t = .065 / st.rate
			burst_left = burst_left - 1 if ammo[gun] > 0 and not busy() else 0
			if ammo[gun] > 0 and not busy(): shoot()
	if since > 3.2 and shield < st.shmax and not dead:
		if since - d <= 3.2: Sfx.play("shieldup", -12)
		shield = minf(st.shmax, shield + st.shrate * d)
	ads = move_toward(ads, 1.0 if aim and not reloading else 0.0, d * 6.5)
	if pull and not dead: fire()
	if not act.is_empty():
		act.t += d * act.sp
		while act.ev and act.t >= act.ev[0][0]: Sfx.play(act.ev.pop_front()[1], -7)
		if act.t >= act.d - .02:
			var f: Callable = act.then
			act = {}
			if f.is_valid(): f.call()
	if act.is_empty():
		var want := "Sprint" if run and mv.length() > .1 else "Idle"
		if clip != want: play(want, 1.0, .2)
func _process(d: float) -> void:
	if Game.me.state == "title": return
	recoil = recoil.lerp(Vector2.ZERO, minf(1, d * 9))
	shake = maxf(0, shake - d * 2.4)
	land = lerpf(land, 0, minf(1, d * 9))
	var sp := Vector2(velocity.x, velocity.z).length()
	if ground: bob += d * sp * 1.75
	rotation.y = yaw
	var j := shake * shake * .03
	cam.rotation = Vector3(clampf(pitch + recoil.y, -1.55, 1.55), recoil.x * .5, 0) + Vector3(randf_range(-j, j), randf_range(-j, j), randf_range(-j, j) * 1.5)
	if dead:
		cam.rotation.z = lerpf(cam.rotation.z, .5, .8)
		cam.position.y = lerpf(cam.position.y, .35, minf(1, d * 4))
	else: cam.position = Vector3(0, 1.62 - land + sin(bob * 2) * .012 * minf(1, sp / 5), 0)
	var e := smoothstep(0.0, 1.0, ads)
	cam.fov = lerpf(cam.fov, lerpf(Game.me.opt.fov + (6 if sp > 7 else 0), GUNS[gun].zoom, e), minf(1, d * 18))
	sway = sway.lerp(Vector2.ZERO, minf(1, d * 9))
	var h: Transform3D = hips[base(gun)]
	var tn := nodes[base(gun)].get_node_or_null("Extra/Turning") as Node3D
	if tn: tn.rotation.z += d * 26 * spin
	var a := Transform3D(Basis(), Vector3(0, -GUNS[gun].sight * .01, h.origin.z * .92)) * h.affine_inverse()
	var q := 1 - e * .85
	var x := Transform3D().interpolate_with(a, e)
	x.origin += Vector3(cos(bob) * .006, -absf(sin(bob)) * .007 - land * .5, 0) * minf(1, sp / 5) * q + Vector3(-sway.x, sway.y, 0) * .6 * q + Vector3(0, .012, 0) * (1 - e) + Vector3(0, .003, .022) * shove * (1 - e * .5)
	x.basis = x.basis * Basis.from_euler(Vector3(sway.y * .7, -sway.x * .8, -sway.x * .8) * q)
	holder.transform = x
	var glass: bool = base(gun) == "Rifle" and not GUNS[gun].has("open") and e > .9
	holder.visible = not glass and not dead
	Game.me.hud.scope = glass
	_jet(d)
# ---------- a simple stand-in player for testing ----------
func _pick(foe: Alien, far: float) -> String:
	var want: Array = ["Shotgun", "RayGun", "Revolver", "Rifle"] if far < 6 else (["Rifle", "RayGun", "Revolver", "Shotgun"] if foe.kind in ["boss", "heavy"] else ["RayGun", "Revolver", "Rifle", "Shotgun"])
	var l := guns.filter(func(k): return k != "Pistol" and ammo[k] + spare[k] > 0)
	l.sort_custom(func(a, b): return want.find(base(a)) - GUNS[a].tier * 1.5 < want.find(base(b)) - GUNS[b].tier * 1.5)
	return l[0] if l else "Pistol"
func _bot(d: float) -> Array:
	var g := Game.me
	bot_t -= d
	bot_jink -= d
	var foe: Alien = null
	var best := 1e9
	for a in g.aliens:
		if a.alive() and a.model.visible:
			var ds: float = a.global_position.distance_to(global_position)
			if g.wall(eye(), a.head()).is_empty() and ds < best:
				best = ds
				foe = a
	if bot_t <= 0:
		bot_t = .4
		var to := g.bot_target()
		if not g.aliens.is_empty(): to = foe.global_position if foe and best > 9 else (g.aliens[0].global_position if foe == null else g.level.random_spot(g.here if g.here else g.level.rooms[0], foe.global_position, 6))
		var shop = g.horde.bot_want() if g.god or g.aliens.is_empty() else null
		if shop != null and shop.distance_to(global_position) > (9 if Game.racing else (400 if g.mode == "outbreak" else 22)): shop = null
		if shop != null: to = shop
		elif g.outbreak and g.aliens.is_empty(): to = g.level.random_spot(g.here, global_position, 6)
		var w := g.level.path(global_position, to)
		bot_go = Vector3(w[mini(1, w.size() - 1)].x, 0, w[mini(1, w.size() - 1)].y) if w.size() > 1 else to
	if Game.racing: # caught on a corner: step off somewhere else for a moment
		stuck = stuck + d if global_position.distance_to(stuck_at) < .5 and foe == null else 0.0
		if stuck == 0: stuck_at = global_position
		if stuck > 1.2:
			stuck = 0
			bot_t = .7
			var away := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
			bot_go = Vector3(global_position.x, 0, global_position.z) + away * 3
			dash(away)
	var v := bot_go - Vector3(global_position.x, 0, global_position.z)
	if v.length() < .4: bot_t = 0
	var want := yaw
	var wp := 0.0
	if foe:
		var p := (foe.head() if base(gun) in ["Rifle", "Revolver"] or g.wall(eye(), foe.chest()) else foe.chest()) - eye()
		want = atan2(-p.x, -p.z)
		wp = atan2(p.y, Vector2(p.x, p.z).length())
		if bot_jink <= 0:
			bot_jink = randf_range(1.5, 3.5)
			dash(foe.global_basis.x * (1 if randf() < .5 else -1))
			if g.test_gun != "": swap(g.test_gun)
			elif Game.racing: swap(_pick(foe, best))
			elif randf() < .3: swap(guns[randi() % guns.size()])
	elif v.length() > .1: want = atan2(-v.x, -v.z)
	yaw = lerp_angle(yaw, want, minf(1, d * 11))
	pitch = lerpf(pitch, wp, minf(1, d * 11))
	if foe: Game.me.stats.seen = Game.me.stats.get("seen", 0.0) + d
	if foe == null and ammo[gun] < cap(gun) * .6: reload()
	if ammo[gun] == 0 and spare[gun] == 0: swap(guns[randi() % guns.size()])
	if foe == null: for n in g.targets:
		if n.global_position.distance_to(global_position) < 2.6:
			var to_: Vector3 = n.chest() - eye()
			want = atan2(-to_.x, -to_.z)
			melee()
	if Game.racing and foe and foe.kind == "husk" and best < 2.6: melee()
	if foe and foe.kind == "husk" and best < 6: # back off from claws, sidestepping
		var b := (global_position - foe.global_position) * Vector3(1, 0, 1)
		v = b.normalized() + b.normalized().cross(Vector3.UP) * (.8 if fmod(g.clock, 6) < 3 else -.8)
	var slack := clampf(.13 / maxf(1, best), .018, .09)
	return [v.normalized() if v.length() > .2 else Vector3.ZERO, foe != null and best > 5, foe != null and absf(angle_difference(yaw, want)) < slack and absf(pitch - wp) < slack and (GUNS[gun].auto or randf() < .3)]
