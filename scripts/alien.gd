class_name Alien extends CharacterBody3D
## A grey. Squads share a small number of firing turns; the rest move to cover or round the side.
const KINDS := {
	scout = {name = "Scout", hp = 62.0, speed = 3.3, dmg = 9.0, size = 1.28, far = 9.0, tint = Color(1, 1, 1), trim = Color(1, 1, 1), glow = Color(.30, 1, .42), rate = 1.0, cost = 1.0, worth = 4},
	stalker = {name = "Stalker", hp = 46.0, speed = 5.2, dmg = 8.0, size = 1.16, far = 5.5, tint = Color(.22, .24, .30), trim = Color(.55, .6, 1.2), glow = Color(.35, .65, 1), rate = 1.45, cost = 1.5, worth = 6},
	psychic = {name = "Mindbender", hp = 85.0, speed = 2.6, dmg = 14.0, size = 1.30, far = 11.0, tint = Color(.62, .50, .86), trim = Color(.8, .6, 1.4), glow = Color(.80, .38, 1), rate = 1.0, cost = 2.0, worth = 8},
	heavy = {name = "Brute", hp = 230.0, speed = 2.1, dmg = 9.0, size = 1.62, far = 6.5, tint = Color(.62, .24, .12), trim = Color(.5, .5, .5), glow = Color(1, .48, .12), rate = .85, cost = 3.0, worth = 14},
	husk = {name = "Husk", hp = 50.0, speed = 3.9, dmg = 26.0, size = 1.30, far = 1.0, tint = Color(.42, .36, .30), trim = Color(.5, .4, .3), glow = Color(1, .42, .08), rate = 1.0, cost = .7, worth = 2},
	boss = {name = "Overseer", hp = 950.0, speed = 2.5, dmg = 13.0, size = 2.25, far = 8.0, tint = Color(.20, .22, .22), trim = Color(1.6, 1.15, .4), glow = Color(1, .22, .20), rate = 1.15, cost = 0.0, worth = 120}}
static var looks := {}
var kind := "scout"
var k: Dictionary
var hp := 1.0
var maxhp := 1.0
var level: Level
var room: Level.Room
var model: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var muzzle: Node3D
var state := "spawn"
var t := 0.0
var goal := Vector3()
var way := PackedVector2Array()
var step := 0
var shots := 0
var clip := ""
var yaw := 0.0
var repath := 0.0
var stagger := 0.0
var burn := 0.0
var burnt := 0.0
var slow := 0.0
var shield := 0.0
var elite := false
var marked := 0.0 # until this moment of the run
var shocked := 0.0
var bones := {}
var flash := 0.0
var overlay: StandardMaterial3D
var meshes: Array[MeshInstance3D] = []
var blink := 0.0
var think := 0.0
var phase := 0
var mad := 1.0
var foot := 0.0
var unseen := 0.0
var safe := Vector3()
var arms: Reach
var gait := 1.0
func setup(kind_: String, lv: Level, r: Level.Room, deck: int, elite_ := false) -> void:
	kind = kind_
	k = KINDS[kind]
	level = lv
	room = r
	elite = elite_
	maxhp = k.hp * (1 + .27 * deck) * (1.7 if elite else 1.0)
	if kind == "boss": maxhp *= 1 + .22 * deck
	hp = maxhp
	mad = minf(2.4, .72 + .17 * deck) # the first deck is a warm-up
	collision_layer = 4
	collision_mask = 1
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = minf(.36, .22 * k.size)
	s.height = 1.3 * k.size
	c.shape = s
	c.position.y = s.height / 2 + .01
	add_child(c)
	model = Game.me.visitor.instantiate()
	add_child(model)
	model.scale = Vector3.ONE * k.size * (1.12 if elite else 1.0)
	ap = model.find_children("*", "AnimationPlayer")[0]
	skel = model.find_children("*", "Skeleton3D")[0]
	muzzle = model.find_child("Muzzle", true, false)
	for n in ["Head", "Chest", "Hips", "FootL", "FootR", "HandL"]: bones[n] = skel.find_bone(n)
	for n in ["Ready", "Stalk", "Run", "Levitate", "Telepathy", "Idle"]: ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	overlay = StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	overlay.albedo_color = Color(0, 0, 0, 0)
	Fx.keep("hurt", overlay)
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		meshes.append(m)
		var nm := String(m.name)
		if nm.contains("Glass"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, look(m.mesh.surface_get_material(i), nm))
		if kind == "psychic" and nm.begins_with("Ray"): m.visible = false
	if kind == "husk":
		gait = randf_range(.72, 1.18) * (1.0 if Game.me.outbreak else minf(1, .72 + .1 * deck))
		for m in meshes: if String(m.name).begins_with("Ray") or m.name == "SuitGlass": m.visible = false
		arms = Reach.new()
		skel.add_child(arms)
	add_to_group("aliens")
static func _look_key(a, b) -> String: return "%s/%s" % [a, b]
func look(m: Material, nm: String) -> Material:
	var key := _look_key(kind + str(elite), m.resource_name + ("" if not nm.contains("Glass") else "g"))
	if not looks.has(key):
		var d: StandardMaterial3D = m.duplicate()
		if m.resource_name not in ["Eye", "Eyelid", "Plasma", "Glass"]: d.vertex_color_use_as_albedo = true
		match m.resource_name:
			"Ceramic": d.albedo_color = k.tint if not elite else Color(1.25, .95, .35)
			"Copper": d.albedo_color = k.trim
			"Skin":
				d.roughness = .46
				d.rim_enabled = true
				d.rim = .25
				if kind == "boss": d.albedo_color = Color(.62, .50, .50)
				if kind == "husk": d.albedo_color = Color(.58, .62, .44)
			"Eye":
				d.metallic_specular = 1
				if kind == "husk":
					d.emission_enabled = true
					d.emission = k.glow
					d.emission_energy_multiplier = 2.6
				d.roughness = .05
			"Plasma":
				d.emission_enabled = true
				d.emission = k.glow
				d.emission_energy_multiplier = 3.2
			"Glass":
				d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				d.albedo_color = Color(.7, .85, .9, .06)
				d.roughness = .03
				d.metallic_specular = .8
				d.rim_enabled = true
				d.rim = .6
		looks[key] = d
	return looks[key]
func begin(pos: Vector3) -> void:
	global_position = pos
	safe = pos
	goal = pos
	yaw = atan2(Game.me.player.global_position.x - pos.x, Game.me.player.global_position.z - pos.z)
	rotation.y = yaw
	model.visible = false
	Fx.beam(pos, k.glow, 1.0)
	Sfx.at("beam", pos, -5)
	anim("Ready")
	set_state("spawn")
func set_state(s: String) -> void:
	state = s
	t = 0
func anim(n: String, sp := 1.0, bl := .18) -> void:
	if clip == n and n in ["Ready", "Stalk", "Run", "Levitate", "Telepathy"]:
		ap.speed_scale = sp
		return
	clip = n
	ap.speed_scale = sp
	ap.stop(true)
	ap.play(n, bl)
	if kind == "husk" and n in ["Run", "Stalk"]: ap.seek(randf() * ap.current_animation_length) # nobody in step
func bone(n: String) -> Vector3: return skel.global_transform * skel.get_bone_global_pose(bones[n]).origin
func size() -> float: return model.scale.x
func head() -> Vector3: return skel.global_transform * (skel.get_bone_global_pose(bones["Head"]) * Vector3(0, .085, .012))
func chest() -> Vector3: return bone("Chest")
func alive() -> bool: return state != "dead"
## Nearest approach of a shot to this body. Uses the posed skeleton, so ducking and leaning count.
func hit_test(a: Vector3, b: Vector3, fat: float) -> Dictionary:
	if state == "dead" or not model.visible: return {}
	var z := size()
	var h := head()
	if Geometry3D.get_closest_point_to_segment(global_position + Vector3.UP * .7 * z, a, b).distance_to(global_position + Vector3.UP * .7 * z) > 1.3 * z: return {}
	var p := Geometry3D.get_closest_point_to_segment(h, a, b)
	if p.distance_to(h) < .15 * z + fat: return {who = self, pos = p, head = true, dist = a.distance_to(p)}
	var hips := bone("Hips")
	for s in [[hips, chest(), .135], [hips, bone("FootL"), .085], [hips, bone("FootR"), .085], [chest(), bone("HandL"), .07]]:
		var q := Geometry3D.get_closest_points_between_segments(a, b, s[0], s[1])
		if q[0].distance_to(q[1]) < s[2] * z + fat: return {who = self, pos = q[0], head = false, dist = a.distance_to(q[0])}
	return {}
func hurt(d: float, pos: Vector3, dir: Vector3, hd: bool, quiet := false) -> void:
	if state == "dead" or state == "spawn": return
	if Game.me.horde.timer.insta > 0 and kind != "boss" and not quiet: d = maxf(d, hp + shield)
	if marked > Game.me.stats.time: d *= 1.18
	if shield > 0:
		shield -= d
		flash = .5
		overlay.albedo_color = Color(.3, .6, 1)
		if shield <= 0:
			Sfx.at("shieldbreak", chest(), 0)
			Fx.ring(chest(), Color(.4, .7, 1), 2.5, .4)
		return
	hp -= d
	flash = 1
	if not quiet:
		Fx.burst(pos, -dir * .5 + Vector3.UP * .4, Color(.25, 1, .35), 12 if not hd else 22, 3.6, .022, .45, -8, 1.4)
		Sfx.at("thud", pos, -9, 1.3)
	Game.me.hud.damage(pos, d, hd)
	if hp <= 0:
		die(dir, hd)
		return
	stagger += d
	if stagger > maxhp * (.38 if kind not in ["boss", "husk"] else (.22 if kind == "boss" else .7)) and state not in ["hit", "blink"] and not (kind == "heavy" and randf() < .5):
		stagger = 0
		release()
		anim("Hit", 1.5 if kind != "boss" else 1.0, .06)
		set_state("hit")
		Sfx.at("squeal", head(), -3, 1.25 / k.size)
	if kind == "stalker" and blink <= 0 and randf() < .55: vanish()
func die(dir: Vector3, hd: bool) -> void:
	hp = 0
	release()
	set_state("dead")
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3(dir.x, 0, dir.z).normalized() * 2.6
	anim("Fall", 1.5, .08)
	if arms: arms.active = false
	Sfx.at("squeal", head(), 0, 1.1 / k.size)
	if hd: Fx.burst(head(), Vector3.UP, Color(.25, 1, .35), 30, 5, .03, .6, -9, 1.6)
	if kind == "boss":
		Sfx.at("roar", head(), 4, .8)
		Fx.boom(chest(), 4, k.glow)
	Game.me.on_kill(self, hd)
	var w := create_tween()
	w.tween_interval(2.6)
	w.tween_callback(func(): Fx.beam(global_position, k.glow, .7))
	w.tween_method(func(v):
		for m in meshes: m.transparency = v, 0.0, 1.0, .5)
	w.tween_callback(queue_free)
var mark = null # who it is after: you, or one of the crew
var mark_t := 0.0
func target(d: float):
	mark_t -= d
	var p := Game.me.player
	if kind == "boss" or Game.me.crew.is_empty(): return p
	if mark_t <= 0 or not is_instance_valid(mark) or (mark is Crew and not mark.up()):
		mark_t = randf_range(1.2, 2.4)
		mark = p
		var best := global_position.distance_to(p.global_position) - 3
		for c in Game.me.crew:
			var ds: float = c.global_position.distance_to(global_position)
			if c.up() and ds < minf(best, 14):
				best = ds
				mark = c
	return mark
func release() -> void: Game.me.turns.erase(self)
func vanish() -> void:
	blink = randf_range(2.2, 4.0)
	release()
	Fx.beam(global_position, k.glow, .45)
	Fx.light(chest(), k.glow, 4, 5, .3)
	Sfx.at("beam", global_position, -8, 2.2)
	var p := choose_spot()
	model.visible = false
	set_state("blink")
	goal = p
func _process(d: float) -> void:
	if flash > 0:
		flash = maxf(0, flash - d * 7)
		if shield <= 0: overlay.albedo_color = Color(.5, .5, .5) * flash
		for m in meshes: m.material_overlay = overlay if flash > 0 else null
func sees(p: Vector3) -> bool: return Game.me.wall(head(), p).is_empty()
func choose_spot() -> Vector3:
	var pl := Game.me.player.global_position
	if kind == "husk": return pl
	if Game.me.outbreak: # shooters follow you from room to room
		var n := level.room_at(pl)
		if n and n.state == 2: room = n
	var best := global_position
	var top := -1e9
	var pool: Array[Vector3] = []
	for c in room.cover: if randf() < minf(.7, 16.0 / room.cover.size()) and c.distance_to(pl) < 17: pool.append(c)
	for i in 8: pool.append(level.random_spot(room, pl, 5))
	for c in pool:
		var dist := c.distance_to(pl)
		var s := -absf(dist - k.far) * .7 - c.distance_to(global_position) * .16 + randf() * 1.6
		if dist < 3: s -= 6
		var clear := Game.me.wall(c + Vector3.UP * 1.2 * k.size, pl + Vector3.UP * 1.5).is_empty()
		s += 2.6 if clear else -2.4
		if clear and not Game.me.wall(c + Vector3.UP * .5, pl + Vector3.UP * 1.0).is_empty(): s += 2.2 # low cover it can shoot over
		var mine := (c - pl).normalized()
		for a in Game.me.aliens:
			if a == self: continue
			if a.goal.distance_to(c) < 1.6: s -= 5
			s -= maxf(0, mine.dot((a.global_position - pl).normalized()) - .55) * 1.8 # spread out round the player
		if s > top:
			top = s
			best = c
	return best
func go(p: Vector3) -> void:
	if kind == "husk":
		think = 0
		set_state("hunt")
		return
	goal = p
	way = level.path(global_position, p)
	step = 1
	set_state("move")
func _physics_process(d: float) -> void:
	t += d
	blink -= d
	var pl = target(d)
	unseen += d
	if unseen > 9 and state in ["move", "aim"]: # out of the fight too long: walk straight at the player
		unseen = 4
		go(pl.global_position)
	velocity.y = 0
	if burn > 0:
		burn -= d
		burnt += d
		if burnt > .4:
			burnt = 0
			hurt(6 + maxhp * .012, chest(), Vector3.UP, false, true)
			Fx.burst(chest(), Vector3.UP, Color(1, .5, .1), 6, 2, .03, .5, 2)
	slow = maxf(0, slow - d)
	var pace: float = k.speed * (.45 if slow > 0 else 1.0) * (1.25 if phase > 1 else 1.0) * (1.25 if Game.me.on("fast") else 1.0)
	var to: Vector3 = pl.global_position - global_position
	var face := atan2(to.x, to.z)
	match state:
		"spawn":
			if t > .42: model.visible = true
			if t > .85:
				if randf() < .5: Sfx.at("chirp", head(), -2, 1.25 / k.size)
				go(choose_spot())
		"blink":
			if t > .3:
				global_position = goal
				safe = goal
				Fx.beam(goal, k.glow, .45)
				Sfx.at("beam", goal, -9, 2.4)
				model.visible = true
				yaw = face
				anim("Ready")
				set_state("aim")
		"dead":
			velocity = velocity.move_toward(Vector3.ZERO, d * 5)
			move_and_slide()
			return
		"hit":
			velocity = Vector3.ZERO
			if t > 1.1 / ap.speed_scale: go(choose_spot())
		"move":
			var done := step >= way.size()
			if not done:
				var p := Vector3(way[step].x, 0, way[step].y)
				var v := p - Vector3(global_position.x, 0, global_position.z)
				if v.length() < .35: step += 1
				var dir := v.normalized()
				for a in Game.me.aliens:
					if a != self and a.alive():
						var o: Vector3 = global_position - a.global_position
						if o.length() < 1.1 * k.size: dir += o.normalized() * .8
				var run := pace > 3 or kind == "heavy"
				velocity = velocity.lerp(dir.normalized() * pace, minf(1, d * 9))
				face = atan2(velocity.x, velocity.z)
				if kind == "psychic": anim("Levitate", 1.2)
				else: anim("Run" if run else "Stalk", (pace / 2.9 if run else pace / 1.2) / k.size)
				foot += d * pace
				if foot > .95 * k.size and kind != "psychic":
					foot = 0
					Sfx.at("step", global_position, -13 if kind != "boss" else -2, 1.45 / k.size, 5)
			think -= d
			if think <= 0:
				think = .25
				if t > 1.0 and to.length() < k.far + 3 and sees(pl.eye()) and take_turn(): done = true
			if done or t > 5:
				velocity = Vector3.ZERO
				anim("Ready" if kind != "psychic" else "Levitate")
				set_state("aim")
		"aim":
			velocity = Vector3.ZERO
			think -= d
			if think <= 0 and t > .15:
				think = .16
				if sees(pl.eye()):
					if take_turn(): attack()
					elif t > 1.6: go(choose_spot())
				elif t > .7: go(choose_spot())
		"fire": _firing(d, pl)
		"reload":
			velocity = Vector3.ZERO
			if t > 3.4 / ap.speed_scale: go(choose_spot())
		"hunt": face = _hunt(d, pl, pace * gait, to, face)
		"claw":
			velocity = velocity.lerp(to.normalized() * (1.6 if t < .35 and to.length() > .9 else 0.0), minf(1, d * 8))
			arms.swing = clampf((t - .12) / .45, 0, 1)
			if shots == 0 and t > .38:
				shots = 1
				Sfx.at("claw", chest(), -3)
				if Vector2(to.x, to.z).length() < 1.75 and absf(to.y) < 2.4 and sees(pl.eye()): pl.hurt(k.dmg * mad, global_position)
			if t > .95:
				arms.swing = 0
				go(pl.global_position)
		"slam":
			velocity = Vector3.ZERO
			if shots == 0 and t > 1.1:
				shots = 1
				summon()
			if t > 2.0: go(choose_spot())
	yaw = lerp_angle(yaw, face, minf(1, d * (9 if state != "fire" else 5)))
	rotation.y = yaw
	move_and_slide()
	global_position.y = 0
	if level.walkable(global_position): safe = global_position
	elif global_position.distance_to(safe) > (1.5 if kind != "husk" else 4.0): global_position = safe
	if kind == "boss" and state in ["move", "aim"]:
		var want := 1 if hp < maxhp * .66 else 0
		if hp < maxhp * .33: want = 2
		if want > phase:
			phase = want
			release()
			Sfx.at("roar", head(), 4)
			Fx.ring(global_position + Vector3.UP * .3, k.glow, 9, .8)
			anim("Telepathy", 1.4)
			set_state("slam")
			shots = 0
## Husks have one idea: get to you.
func _hunt(d: float, pl, pace: float, to: Vector3, face: float) -> float:
	var flat := Vector3(to.x, 0, to.z)
	arms.swing = 0
	think -= d
	if think <= 0:
		think = randf_range(.28, .5)
		way = PackedVector2Array()
		var up := Vector3.UP * .4
		if flat.length() > 3.5 or Game.me.wall(global_position + up, pl.global_position + up):
			way = level.path(global_position, pl.global_position)
			step = 1
		if way.size() > 1 or flat.length() < 3.5: unseen = 0
		elif unseen > 6: # shut in somewhere: come back in another way
			unseen = 0
			Fx.beam(global_position, k.glow, .5)
			global_position = level.random_spot(Game.me.here, pl.global_position, 7)
			safe = global_position
		if randf() < .06: Sfx.at("groan", head(), -1, 1.25 / k.size, 7)
	var dir := flat.normalized()
	if step < way.size():
		var v := Vector3(way[step].x, 0, way[step].y) - Vector3(global_position.x, 0, global_position.z)
		if v.length() < .45: step += 1
		dir = v.normalized()
	for a in Game.me.aliens:
		if a != self and a.alive():
			var o: Vector3 = global_position - a.global_position
			if o.length() < .95: dir += o.normalized() * .7
	velocity = velocity.lerp(dir.normalized() * pace if flat.length() > .8 else Vector3.ZERO, minf(1, d * 7))
	anim("Run" if pace > 2.7 else "Stalk", (pace / 2.9 if pace > 2.7 else pace / 1.2) / k.size)
	foot += d * pace
	if foot > 1.2:
		foot = 0
		Sfx.at("step", global_position, -15, 1.1, 5)
	if flat.length() < 1.45 and absf(to.y) < 2.4 and sees(pl.eye()):
		shots = 0
		anim("Stalk", .5)
		set_state("claw")
		if randf() < .5: Sfx.at("groan", head(), 0, 1.5 / k.size, 7)
	return face if way.is_empty() or flat.length() < 4 or velocity.length() < .4 else atan2(velocity.x, velocity.z)
func take_turn() -> bool:
	var g := Game.me
	if g.turns.has(self): return true
	if g.turns.size() >= g.turn_cap and kind != "boss": return false
	g.turns.append(self)
	return true
func attack() -> void:
	unseen = 0
	shots = 0
	set_state("fire")
	if kind == "psychic": anim("Telepathy", 2.0)
	else: anim("Fire", k.rate)
	Sfx.at("raygun_charge", muzzle.global_position, -9, 1.2 / sqrt(k.size))
	if randf() < .35: Sfx.at("chirp", head(), -3, 1.25 / k.size)
func _firing(_d: float, pl) -> void:
	velocity = Vector3.ZERO
	var c := t * ap.speed_scale
	if kind == "psychic":
		if shots == 0 and t > .8:
			shots = 1
			for i in (3 if elite else 2):
				var o := head() + Vector3(randf_range(-.6, .6), .35, randf_range(-.6, .6))
				var b := Bolt.fire(o, (pl.chest() - o).normalized().rotated(Vector3.UP, (i - .5) * .9) * 6.5, k.dmg * mad, k.glow, 1.7)
				b.homing = 1.5
				b.life = 5
			Sfx.at("raygun_fire_bay", head(), -3, .6)
		if t > 1.7: finish()
		return
	var marks := [.30, .78, 1.26]
	if shots < 3 and c >= marks[shots]:
		shots += 1
		shoot(pl)
	if c > 1.7: finish()
func finish() -> void:
	release()
	stagger *= .5
	if kind != "psychic" and randf() < .16 and kind != "boss":
		anim("Reload", 1.4)
		set_state("reload")
		Sfx.at("raygun_reload", chest(), -8)
	else: go(choose_spot())
func shoot(pl) -> void:
	var m := muzzle.global_position
	var sp := 14.0 + 2.5 * mad
	var aim: Vector3 = pl.chest() + pl.velocity * (m.distance_to(pl.chest()) / sp) * randf_range(.2, .85)
	var dir := (aim - m).normalized()
	var n := 1
	if kind == "heavy": n = 4
	if kind == "boss": n = [3, 5, 7][phase]
	for i in n:
		var a := (i - (n - 1) / 2.0) * (.10 if kind == "heavy" else .13)
		var v := dir.rotated(Vector3.UP, a + randfn(0, .018)) + Vector3.UP * randfn(0, .012)
		var b := Bolt.fire(m, v.normalized() * sp, k.dmg * mad, k.glow, 1.0 if kind != "boss" else 1.5)
		if kind == "boss" and phase == 2 and i % 3 == 0: b.homing = .7
	Fx.flare(m, k.glow, .35, .1)
	Fx.light(m, k.glow, 3, 4, .12)
	Sfx.at("raygun_fire_bay", m, -2, clampf(1.25 / k.size, .6, 1.2), 11)
func summon() -> void:
	shield = maxhp * .10
	for i in 2 + phase: Game.me.spawn("scout" if i != 1 else "stalker", room)
	for i in 14:
		var a := i * TAU / 14
		Bolt.fire(global_position + Vector3.UP * 1.1, Vector3(sin(a), 0, cos(a)) * 9, k.dmg * mad, k.glow, 1.4)
	Sfx.at("boom", global_position, -3, 1.2)
