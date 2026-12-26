extends SceneTree
## Frame cost with the limit off. godot -s res://tests/bench.gd -- --set=view|crowd|fire|cost
## Window 1600x900, but 3D is drawn at as many pixels as a 2560x1600 screen.
var G
var p
var vp: RID
var set_ := "view"
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--set="): set_ = a.substr(6)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	seed(77)
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func wait(t: float) -> void: await create_timer(t).timeout
func measure(n: String, secs := 2.0, each := Callable()) -> void:
	await wait(.4)
	var f: Array[float] = []
	var cpu := 0.0
	var gpu := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < secs * 1e6:
		if each.is_valid(): each.call()
		await process_frame
		var now := Time.get_ticks_usec()
		f.append((now - last) / 1000.0)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var c := f.size()
	var sum: float = f.reduce(func(a, b): return a + b, 0.0)
	f.sort()
	print("BENCH %-26s %5.0f fps | avg %5.2f p99 %6.2f max %6.2f ms | gpu %5.2f render-cpu %5.2f | %4d draws %5.2fM tris %5d nodes" % [n, 1000.0 * c / sum, sum / c, f[int(c * .99)], f[-1], gpu / c, cpu / c,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
func crowd(n: int, live := true) -> void:
	for a in G.aliens.duplicate(): a.queue_free()
	G.aliens.clear()
	seed(5)
	var kinds := ["husk", "husk", "scout", "stalker", "heavy", "psychic"]
	for i in n:
		var a = G.spawn(kinds[i % 6], G.level.rooms[0])
		a.hp = 1e9
		a.maxhp = 1e9
		if not live: a.set_physics_process(false)
func run() -> void:
	await wait(1)
	G = root.get_node("Main")
	AudioServer.set_bus_mute(0, true)
	vp = root.get_viewport_rid()
	root.scaling_3d_scale = 1.687 if not set_ in ["cpu", "hitch"] else .25 # tiny picture: only the processor matters
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await measure("title screen", 1.5)
	G.god = true
	seed(77)
	var t := Time.get_ticks_usec()
	G.begin(true)
	print("BENCH start of a run: %.0f ms in one go" % ((Time.get_ticks_usec() - t) / 1000.0))
	G.horde.rest = 99999
	p = G.player
	p.yaw = .6
	p.st.hpmax = 1e9
	p.hp = 1e9
	await wait(1.5)
	if set_ == "view":
		for i in 4:
			p.yaw = i * PI / 2 + .3
			await measure("quiet room, side %d" % i, 1.2)
		t = Time.get_ticks_usec()
		G.deck = 3
		G.outbreak = false
		G.make_deck()
		print("BENCH new deck: %.0f ms in one go" % ((Time.get_ticks_usec() - t) / 1000.0))
		await wait(.5)
		await measure("deck 4 quiet", 1.2)
	if set_ in ["crowd", "cpu"]:
		for n in ([6, 12, 24] if set_ == "crowd" else [0, 12, 24]):
			crowd(n)
			await wait(1.5)
			p.yaw = .6
			await measure("%d greys fighting" % n, 2.5)
	if set_ in ["fire", "cpu"]:
		for k in (["Stapler", "Campfire", "Swarm", "Storm", "Thumper", "Broom"] if set_ == "fire" else ["Campfire", "Swarm", "Storm", "Broom"]):
			crowd(12)
			p.guns.assign([k])
			p.gun = k
			p.ammo[k] = 50
			p.spare[k] = 50
			p.dress(k)
			for n in Player.ORDER: p.nodes[n].visible = n == p.base(k)
			await wait(1.2)
			await measure("12 greys + " + k, 2.0, func():
				p.ammo[k] = 50
				p.act = {}
				p.pitch = -.05
				p.recoil = Vector2.ZERO
				p.fire())
	if set_ == "cost":
		crowd(12, false)
		for a in G.aliens:
			a.model.visible = true
			a.state = "move"
		p.set_physics_process(false)
		p.set_process(false)
		await wait(1)
		var e: Environment = G.env.environment
		await measure("everything on", 1.2)
		e.ssao_enabled = false
		await measure("- contact shading", 1.0)
		e.ssao_enabled = true
		e.glow_enabled = false
		await measure("- glow", 1.0)
		e.glow_enabled = true
		root.msaa_3d = Viewport.MSAA_DISABLED
		await measure("- edge smoothing", 1.0)
		root.msaa_3d = Viewport.MSAA_2X
		var sh: Array = G.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled)
		for l in sh: l.shadow_enabled = false
		await measure("- shadows (%d lights)" % sh.size(), 1.0)
		for l in sh: l.shadow_enabled = true
		var om: Array = G.find_children("*", "OmniLight3D", true, false).filter(func(l): return l.visible)
		for l in om: l.visible = false
		await measure("- lamps (%d)" % om.size(), 1.0)
		for l in om: l.visible = true
		var pr: Array = G.find_children("*", "ReflectionProbe", true, false)
		for l in pr: l.visible = false
		await measure("- reflections (%d)" % pr.size(), 1.0)
		for l in pr: l.visible = true
		for a in G.aliens: a.model.visible = false
		await measure("- greys", 1.0)
		for a in G.aliens: a.model.visible = true
		p.holder.visible = false
		await measure("- hands and gun", 1.0)
		p.holder.visible = true
		G.hud.visible = false
		await measure("- screen text and map", 1.0)
		G.hud.visible = true
		root.mesh_lod_threshold = 4
		await measure("+ simpler distant models", 1.0)
		root.mesh_lod_threshold = 2
		root.scaling_3d_scale = 1.0
		await measure("at 1600x900", 1.0)
	if set_ == "hitch": await hitches()
	if set_ == "try": await tries()
	if set_ == "rooms": # stand in many rooms of one big floor, walls hiding things or not
		seed(3)
		G.begin("run")
		G.player.set_physics_process(false)
		G.set_physics_process(false)
		await wait(1.0)
		for cull in [false, true, false, true]:
			root.use_occlusion_culling = cull
			var sum := 0.0
			var gpu := 0.0
			var cnt := 0
			for r in G.level.rooms.slice(0, 10):
				G.player.global_position = r.center + Vector3(1, 0, 1)
				G.player.yaw = r.id * 1.1
				for i in 10: await process_frame
				var t0 := Time.get_ticks_usec()
				for i in 60:
					await process_frame
					gpu += RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
				sum += (Time.get_ticks_usec() - t0) / 1000.0
				cnt += 60
			print("BENCH rooms, hidden rooms skipped %s: %.0f fps, gpu %.2f ms, %d draws, %.2fM tris" % [cull, cnt / sum * 1000, gpu / cnt, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	if set_ == "res":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		crowd(12)
		await wait(1.5)
		for r in [1.0, .75, .5]:
			root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if r < 1 else Viewport.SCALING_3D_MODE_BILINEAR
			root.scaling_3d_scale = r
			await measure("%s full screen, 3D at %d%%" % [DisplayServer.window_get_size(), r * 100], 1.5)
	if set_ == "why": await why()
	if set_ == "play": await play()
	DirAccess.remove_absolute("user://test_only.cfg")
	quit()
var rows := []
func one(n: String, f: Callable, settle := 25) -> void: # cost of doing something once: the call, and the worst frame it causes
	for i in settle: await process_frame
	var t := Time.get_ticks_usec()
	f.call()
	var call_ := (Time.get_ticks_usec() - t) / 1000.0
	var worst := 0.0
	var last := t
	for i in 12:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	rows.append([worst, call_, n])
func hitches() -> void:
	var Q: Vector3 = p.global_position + Vector3(0, 1, -3)
	for i in 2:
		var w: String = ["first", "again"][i]
		for k in ["scout", "stalker", "heavy", "psychic", "husk", "boss"]: await one("%s spawn %s" % [w, k], func(): G.spawn(k, G.level.rooms[0]))
		for a in G.aliens: a.set_physics_process(false)
		await wait(.1)
		await one(w + " bolt", func(): Bolt.fire(Q, Vector3(1, 0, 0), 1, Color.RED, 1))
		await one(w + " boom", func(): Fx.boom(Q, 3, Color(1, .5, .2)))
		await one(w + " tracer", func(): Fx.tracer(Q, Q + Vector3.ONE, Color.RED))
		await one(w + " burst", func(): Fx.burst(Q, Vector3.UP, Color.RED))
		await one(w + " bullet mark", func(): Fx.mark(Q, Vector3.UP))
		await one(w + " beam", func(): Fx.beam(Q, Color.RED))
		await one(w + " black hole", func():
			var o := Hole.new()
			o.life = .1
			G.stage.add_child(o)
			o.global_position = Q)
		await one(w + " pickup", func(): G.put_thing("hp", Q - Vector3.UP))
		await one(w + " kill", func(): G.aliens[-1].die(Vector3.BACK, true))
		await one(w + " doors lock", func(): G.level.lock(G.level.rooms[0], true))
		for k in ["Wasp", "Thumper", "Rattler", "Swarm"]:
			await one("%s show %s" % [w, k], func():
				p.guns.assign([k])
				p.ammo[k] = 50
				p.spare[k] = 50
				p.gun = k
				p.show_gun(k))
			p.act = {}
			p.cool = 0
			await one("%s shot %s" % [w, k], func(): p.fire())
		await one(w + " gun on a stand", func(): G.put_thing("gun", G.level.rooms[1].center, "Eddie"))
		await one(w + " upgrade cards", func():
			G.offer = ["armor", "leech", "boom"]
			G.hud.show_cards(G.offer, 1))
		G.hud.show_play()
		G.outbreak = false
		await one(w + " new deck", func(): G.make_deck())
		G.outbreak = true
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, 32): print("HITCH %6.1f ms worst frame (%6.1f in the call)  %s" % r)
var slow_run := 0
func play() -> void: # the AI really playing, for the feel of it
	G.bot = true
	G.god = false
	G.begin(false)
	Engine.time_scale = 1
	for g in Player.ORDER: G.player.give(g)
	var ticks := Engine.get_physics_frames()
	var f: Array[float] = []
	var last := Time.get_ticks_usec()
	var t0 := last
	var was := ""
	while Time.get_ticks_usec() - t0 < 40e6:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		f.append(ms)
		if G.player and is_instance_valid(G.player): G.player.hp = G.player.st.hpmax
		var n := Engine.get_physics_frames() - ticks
		ticks = Engine.get_physics_frames()
		if ms > 10 and f.size() > 3 and slow_run < 2: print("STUTTER %5.1f ms (gpu %.1f, draw calls %.1f, %d ticks) at %4.1fs: greys %d, %s, gun %s, state %s" % [ms, RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), n, (now - t0) / 1e6, G.aliens.size(), was, G.player.gun if G.player else "", G.state])
		slow_run = slow_run + 1 if ms > 10 else 0
		if slow_run == 5:
			var l := [G, G.player, G.horde, G.horde.skills, G.hud] + root.find_children("*", "Alien", true, false) + root.find_children("*", "Bolt", true, false)
			for o in l:
				for fn in ["_physics_process", "_process"]:
					if not o.has_method(fn): continue
					var t := Time.get_ticks_usec()
					o.call(fn, .0001)
					var took := (Time.get_ticks_usec() - t) / 1000.0
					if took > .4: print("BENCH GUILTY %s %s %.1f ms  %s" % [o.get_script().get_global_name(), fn, took, [o.kind, o.state, o.global_position, o.velocity, o.way.size()] if o is Alien else ""])
			for sig in [["hud.paint", func(): G.hud.draw_.queue_redraw()], ["bot", func(): G.player._bot(.0001)], ["path", func(): G.level.path(G.player.global_position, G.aliens[0].global_position if G.aliens else Vector3.ZERO)], ["bot_target", func(): G.bot_target()], ["nearest", func(): G.nearest()], ["slide", func(): G.player.move_and_slide()]]:
				var t := Time.get_ticks_usec()
				sig[1].call()
				print("BENCH   %s %.2f ms" % [sig[0], (Time.get_ticks_usec() - t) / 1000.0])
			print("BENCH   nodes %d, monitors: collision pairs %d, active bodies %d, things %d, nums %d, pains %d" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS), Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS), G.things.size(), G.hud.nums.size(), G.hud.pains.size()])
		was = "wave %d deck %d kills %d" % [G.waves.size(), G.deck, G.stats.kills]
	f.sort()
	var c := f.size()
	print("BENCH AI playing: %.0f fps avg, p50 %.2f p99 %.2f p99.9 %.2f max %.1f ms, frames over 8 ms: %d of %d" % [c / 40.0, f[c / 2], f[int(c * .99)], f[int(c * .999)], f[-1], f.filter(func(x): return x > 8).size(), c])

func tries() -> void: # which picture settings are worth changing, quiet room with 6 still greys
	crowd(6, false)
	for a in G.aliens:
		a.model.visible = true
		a.state = "move"
	p.set_physics_process(false)
	p.set_process(false)
	await wait(1.5)
	var e: Environment = G.env.environment
	await measure("as shipped", 1.3)
	var sm: ShaderMaterial = e.sky.sky_material
	sm.shader.code = sm.shader.code.replace("TIME*.004", "0.")
	await wait(.3)
	await measure("sky not redone every frame", 1.3)
	root.mesh_lod_threshold = 2
	await measure(" + detail step 2 px", 1.0)
	root.mesh_lod_threshold = 2
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_LOW, true, .5, 2, 50, 300)
	await measure(" + contact shading low", 1.0)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, .5, 2, 50, 300)
	await measure(" + contact shading very low", 1.0)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true, .5, 2, 50, 300)
	var ms: Array = G.level.mats.values().filter(func(m): return m is StandardMaterial3D and m.uv1_triplanar)
	for m in ms: m.normal_enabled = false
	await measure(" + walls without bumps", 1.0)
	for m in ms:
		m.normal_enabled = true
		m.roughness_texture = null
	await measure(" + walls, no gloss map", 1.0)
	for m in ms:
		m.roughness_texture = Fx.cache.grime
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	await measure(" + walls, plain filter", 1.0)
	for m in ms: m.uv1_triplanar = false
	await measure(" + walls, not triplanar", 1.0)
	for m in ms: m.uv1_triplanar = true
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	await measure(" + no FXAA", 1.0)
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	e.fog_enabled = false
	await measure(" + no fog", 1.0)
	e.fog_enabled = true
	e.adjustment_enabled = false
	await measure(" + no colour adjust", 1.0)
	e.adjustment_enabled = true
	p.torch.visible = not p.torch.visible
	await measure(" + torch switched", 1.0)
func clockit(n: String, f: Callable, times := 3) -> void:
	var l := []
	for i in times:
		var t := Time.get_ticks_usec()
		f.call()
		l.append("%.2f" % ((Time.get_ticks_usec() - t) / 1000.0))
		await process_frame
		await process_frame
	print("BENCH why  %-28s %s ms" % [n, l])
func why() -> void:
	await clockit("level layout+shell", func():
		var l := Level.new()
		l.rng.seed = 4
		l.theme = Level.THEMES[1]
		l.mats = G.level.mats
		l.add_child(l.body)
		G.stage.add_child(l)
		l._layout(9)
		l._shell()
		l.queue_free())
	var l := Level.new()
	l.rng.seed = 4
	l.theme = Level.THEMES[1]
	l.mats = G.level.mats
	l.add_child(l.body)
	G.stage.add_child(l)
	l._layout(9)
	l._shell()
	await clockit("dress 9 rooms", func(): for r in l.rooms: l._dress(r), 1)
	await clockit("lights", func(): l._lights(), 1)
	await clockit("paths", func(): l._nav(), 1)
	l.queue_free()
	await clockit("Player.new + add", func():
		var q := Player.new()
		G.stage.add_child(q)
		q.queue_free(), 2)
	await clockit("Horde.new + add", func():
		var q := Horde.new()
		G.stage.add_child(q)
		q.queue_free(), 2)
	await clockit("save", func(): G.save(), 2)
	await clockit("show_play", func(): G.hud.show_play(), 2)
	await clockit("furnish", func(): G.horde.furnish(), 1)
	await clockit("gun_model", func(): G.horde.gun_model("Rifle").free())
	await clockit("hands instantiate", func(): G.hands.instantiate().free())
	await clockit("grey instantiate", func(): G.visitor.instantiate().free())
	var Q: Vector3 = p.global_position + Vector3(0, 1, -3)
	await wait(1)
	for k in ["flare", "burst", "ring", "light", "sound", "tracer"]:
		await clockit("effect: " + k, effect.bind(k, Q), 5)
		await wait(.3)
		await clockit("effect after a pause: " + k, effect.bind(k, Q), 1)
func effect(k: String, Q: Vector3) -> void:
	match k:
		"flare": Fx.flare(Q, Color.RED, 1, .02)
		"burst": Fx.burst(Q, Vector3.UP, Color.RED, 36, 5, .025, .05)
		"ring": Fx.ring(Q, Color.RED, 1, .02)
		"light": Fx.light(Q, Color.RED, 1, 3, .02)
		"sound": Sfx.at("boom", Q)
		"tracer": Fx.tracer(Q, Q + Vector3.ONE, Color.RED, .01, .02)
