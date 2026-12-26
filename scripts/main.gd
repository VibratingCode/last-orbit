class_name Game extends Node3D
## A run: five random decks, one life. Everything you pick up is gone when you die, except salvage.
static var me: Game
static var bot := false
static var racing := false # the AI speedrun: a bot worth watching
var splits := []
var tries := 0
var tree := []
var stall := 0.0
var stall_n := 0
const DECKS := 5
var visitor: PackedScene
var hands: PackedScene
var state := "title"
var stage: Node3D
var level: Level
var player: Player
var hud: Hud
var aliens: Array[Alien] = []
var turns: Array = []
var turn_cap := 2
var deck := 0
var here: Level.Room
var waves := []
var wait := 0.0
var have := {}
var stats := {}
var picks := []
var offer := []
var rerolls := 0
var boss: Alien
var things: Array = []
var meta := {salvage = 0, best = 0, wins = 0, runs = 0, rounds = 0, records = {}, perks = {}, temp = {}, contracts = [], deals = [], kills = {}, paint = {}}
var active := [] # supplies and contracts in force this run
var foil := 0
var pay_rate := 1.0
var opt := {sens = 1.0, fov = 78.0, sfx = 1.0, music = .6, stick = 1.0, assist = .6, rumble = .8, gyro = 1.0, flip = 0.0, res = 1.0}
var env: WorldEnvironment
var clock := 0.0
var slowmo := 0.0
var shot_dir := ""
var next_shot := 3.0
var shot_n := 0
var bot_end := 0.0
var fps: Array[float] = []
var test_deck := 0 # test switches, only read together with --bot
var god := false
var test_boss := false
var pace := 1.0
var test_menu := false
var test_gun := ""
var test_out := false
var locked := OS.get_cmdline_args().has("-s") # test scripts never touch the save
var outbreak := false
var horde: Horde
var missions: Missions
var flu: Flu # only in the hidden mode
var mode := "run"
var test_mode := ""
var crew: Array = [] # walking with you
var held: Array = [] # still locked up
var targets: Array = [] # things to shoot that are not greys
var left := 600.0 # Last Call: seconds until the reactor goes
var rung := 0 # Hand-Me-Downs: how far up the ladder, and what is on it
var rung_n := 0
var ladder := []
var from_pause := false
var cam0: Camera3D
var demo: Node3D
func _init() -> void: me = self
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "--bot": bot = true
		if a == "--speedrun":
			bot = true
			racing = true
			for k in Shop.REFITS: meta.perks[k] = Shop.REFITS[k][2].size() # a fully refitted suit; bots never save
		if a.begins_with("--shots="): shot_dir = a.substr(8)
		if a.begins_with("--time="): bot_end = float(a.substr(7))
		if a.begins_with("--deck="): test_deck = int(a.substr(7))
		if a == "--god": god = true
		if a.begins_with("--speed="): pace = float(a.substr(8))
		if a == "--boss": test_boss = true
		if a == "--menu": test_menu = true
		if a == "--outbreak": test_out = true
		if a.begins_with("--mode="): test_mode = a.substr(7)
		if a.begins_with("--gun="): test_gun = a.substr(6)
	randomize()
	keys()
	load_save()
	if meta.deals.is_empty(): Shop.new_deals()
	add_child(Sfx.new())
	add_child(Pad.new())
	visitor = load("res://models/visitor.glb")
	hands = load("res://models/viewmodel.glb")
	for f in [visitor, hands]: # switch the painted colours on
		var n: Node = f.instantiate()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var o := m.mesh.surface_get_material(i) as StandardMaterial3D
				if o and m.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR: o.vertex_color_use_as_albedo = true
		n.free()
	env = WorldEnvironment.new()
	add_child(env)
	sky()
	hud = Hud.new()
	add_child(hud)
	volumes()
	title()
	if bot and not test_menu: begin.call_deferred(test_mode if test_mode else ("outbreak" if test_out else "run"))
func keys() -> void:
	var m := {fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], jump = [KEY_SPACE], run = [KEY_SHIFT], dash = [KEY_Q, KEY_CTRL, KEY_ALT], reload = [KEY_R], melee = [KEY_V, KEY_C], use = [KEY_E, KEY_F], torch = [KEY_T], gun1 = [KEY_1], gun2 = [KEY_2], gun3 = [KEY_3], gun4 = [KEY_4], gun5 = [KEY_5], menu = [KEY_ESCAPE, KEY_P], full = [KEY_F11], skills = [KEY_TAB, KEY_K], map = [KEY_M], ult = [KEY_G]}
	for a in m:
		InputMap.add_action(a)
		for c in m[a]:
			var e := InputEventKey.new()
			e.physical_keycode = c
			InputMap.action_add_event(a, e)
	for p in [["fire", MOUSE_BUTTON_LEFT], ["aim", MOUSE_BUTTON_RIGHT], ["prev", MOUSE_BUTTON_WHEEL_UP], ["next", MOUSE_BUTTON_WHEEL_DOWN], ["melee", MOUSE_BUTTON_XBUTTON1], ["ult", MOUSE_BUTTON_MIDDLE]]:
		if not InputMap.has_action(p[0]): InputMap.add_action(p[0])
		var e := InputEventMouseButton.new()
		e.button_index = p[1]
		InputMap.action_add_event(p[0], e)
func load_save() -> void:
	if bot: return
	var c := ConfigFile.new()
	if c.load("user://" + ("test_only.cfg" if locked else "last_orbit.cfg")) == OK:
		for k in meta: meta[k] = c.get_value("meta", k, meta[k])
		for k in opt: opt[k] = c.get_value("options", k, opt[k])
func save() -> void:
	if bot: return
	var c := ConfigFile.new()
	for k in meta: c.set_value("meta", k, meta[k])
	for k in opt: c.set_value("options", k, opt[k])
	c.save("user://" + ("test_only.cfg" if locked else "last_orbit.cfg"))
func volumes() -> void:
	var vp := get_viewport()
	if not is_equal_approx(vp.scaling_3d_scale, opt.res) and not locked: # fewer pixels for the 3D, sharpened back up; words stay crisp
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if opt.res < .99 else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = opt.res
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(.0001, opt.sfx)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(.0001, opt.music)) - 6)
	if bot and (not racing or DisplayServer.get_name() == "headless"): AudioServer.set_bus_mute(0, true)
func sky() -> void:
	var s := Shader.new()
	s.code = "shader_type sky;float h(vec3 p){p=fract(p*.3183+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}float n(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}float fb(vec3 p){return n(p)*.5+n(p*2.1)*.25+n(p*4.3)*.125+n(p*8.9)*.07;}void sky(){vec3 d=EYEDIR;vec3 g=d*190.;vec3 c=floor(g);float r=h(c);float s=smoothstep(.45,.0,length(fract(g)-.5))*step(.985,r)*(r-.985)*90.;vec3 col=vec3(s)*mix(vec3(.7,.8,1.),vec3(1.,.85,.7),h(c+3.));col+=vec3(.10,.05,.16)*pow(fb(d*2.5+4.),3.)*1.2;vec3 pc=normalize(vec3(.55,.05,-.8));float a=acos(clamp(dot(d,pc),-1.,1.));float R=.42;if(a<R){vec3 u=normalize(cross(vec3(0,1,0),pc)),v=cross(pc,u);vec2 q=vec2(dot(d,u),dot(d,v))/sin(R);float z=sqrt(max(0.,1.-dot(q,q)));vec3 N=vec3(q,z);float l=clamp(dot(N,normalize(vec3(-.7,.35,.55))),0.,1.);float land=smoothstep(.47,.53,fb(N*2.6+7.));vec3 e=mix(vec3(.02,.09,.22),mix(vec3(.07,.16,.05),vec3(.30,.24,.13),n(N*5.)),land);e=mix(e,vec3(.85),smoothstep(.50,.72,fb(N*3.4+2.)));col=e*l*1.5+vec3(.2,.45,1.)*pow(1.-z,3.)*l*1.4;}else col+=vec3(.2,.45,1.)*exp(-(a-R)*38.)*.35;COLOR=col;}"
	var m := ShaderMaterial.new()
	m.shader = s
	var k := Sky.new()
	k.sky_material = m
	k.process_mode = Sky.PROCESS_MODE_QUALITY
	k.radiance_size = Sky.RADIANCE_SIZE_64
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = k
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(.55, .63, .70)
	e.ambient_light_energy = .22
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.15
	e.ssao_enabled = true
	e.ssao_radius = .8
	e.ssao_intensity = 2.2
	e.glow_enabled = true
	e.glow_intensity = .55
	e.glow_bloom = .04
	e.glow_hdr_threshold = 1.15
	e.fog_enabled = true
	e.fog_light_color = Color(.30, .38, .44)
	e.fog_light_energy = .25
	e.fog_density = .010
	e.fog_sky_affect = 0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.08
	env.environment = e
# ---------- title ----------
func clear_stage() -> void:
	aliens.clear()
	turns.clear()
	things.clear()
	crew.clear()
	held.clear()
	targets.clear()
	Blaze.all.clear()
	flu = null
	boss = null
	here = null
	player = null
	if stage: stage.queue_free()
	stage = Node3D.new()
	stage.process_mode = PROCESS_MODE_PAUSABLE
	add_child(stage)
func on(k: String) -> bool: return active.has(k)
func ambient(e: float) -> void: env.environment.ambient_light_energy = e * (.35 if on("dark") else 1.0)
func title() -> void:
	active = []
	get_tree().paused = false
	Engine.time_scale = pace
	clear_stage()
	state = "title"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.me.want = 0
	level = Level.new()
	stage.add_child(level)
	level.build(4, 11)
	env.environment.ambient_light_energy = .22
	cam0 = Camera3D.new()
	stage.add_child(cam0)
	cam0.fov = 38
	cam0.current = true
	demo = visitor.instantiate()
	stage.add_child(demo)
	var c := level.rooms[0].center
	demo.scale = Vector3.ONE * 1.3
	demo.position = c + Vector3(.9, 0, 0)
	demo.rotation.y = -.25
	for m: MeshInstance3D in demo.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).contains("Glass"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap: AnimationPlayer = demo.find_children("*", "AnimationPlayer")[0]
	ap.get_animation("Ready").loop_mode = Animation.LOOP_LINEAR
	ap.play("Ready")
	cam0.position = c + Vector3(-.15, 1.25, 3.5)
	cam0.look_at(c + Vector3(.05, 1.02, 0))
	for l in [[Vector3(-1.6, 2.6, 2.2), Color(1, .95, .88), 6.0], [Vector3(2.8, 1.8, -1.4), Color(.3, 1, .45), 9.0]]:
		var s := SpotLight3D.new()
		stage.add_child(s)
		s.position = c + l[0]
		s.look_at(c + Vector3(.9, 1.0, 0))
		s.light_color = l[1]
		s.light_energy = l[2]
		s.spot_range = 8
		s.spot_angle = 35
		s.shadow_enabled = true
	hud.show_title()
	warm()
## First use of anything is slow, so use everything once under the title screen's floor, a little each frame.
var warmed := 0
func warm() -> void:
	if DisplayServer.get_name() == "headless": return
	var here_ := stage
	var on_title := func() -> bool: return state == "title" and stage == here_
	await get_tree().process_frame
	var at := level.rooms[0].center + Vector3(.3, -1.1, -4.2) # in the lens, but well under the floor
	while warmed < 13 and on_title.call():
		var i := warmed
		warmed += 1
		if i < 12: # every kind of grey, plain and golden
			var a := Alien.new()
			stage.add_child(a)
			a.setup(Alien.KINDS.keys()[i / 2], level, level.rooms[0], 0, i % 2 == 1)
			a.process_mode = Node.PROCESS_MODE_DISABLED
			a.collision_layer = 0
			a.position = at
			a.scale = Vector3.ONE * .1
			for m in a.meshes: m.material_overlay = a.overlay
			get_tree().create_timer(.3).timeout.connect(func():
				if is_instance_valid(a): for m in a.meshes: m.transparency = .5)
			get_tree().create_timer(.6).timeout.connect(func(): if is_instance_valid(a): a.queue_free())
		else:
			Fx.flare(at, Color.RED, .1, .2)
			Fx.burst(at, Vector3.DOWN, Color.RED, 4, .1)
			Fx.tracer(at, at + Vector3(.4, 0, 0), Color.RED, .01, .2)
			Fx.ring(at, Color.RED, .2, .2)
			Fx.mark(at, Vector3.UP)
			var b := Bolt.fire(at, Vector3.DOWN * .01, 0, Color.RED, .2)
			b.set_physics_process(false)
			get_tree().create_timer(.4).timeout.connect(func(): if is_instance_valid(b): b.queue_free())
			var h := Hole.new()
			h.set_physics_process(false)
			stage.add_child(h)
			h.position = at
			h.get_children().map(func(c): if c is Light3D: c.visible = false)
			get_tree().create_timer(.4).timeout.connect(func(): if is_instance_valid(h): h.queue_free())
		for n in 3: await get_tree().process_frame
	var v: Node = hands.instantiate()
	for m: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var o := m.mesh.surface_get_material(i) as StandardMaterial3D
			if o == null or Player.lenses.has(o): continue
			Player.view_mat(o, String(m.name).begins_with("Rifle")).get_rid()
			await get_tree().process_frame
			if not on_title.call():
				v.free()
				return
	v.free()
	for view in [true, false]:
		for k in Player.GUNS:
			if not on_title.call(): return
			if Arsenal.ready_up(k, view): await get_tree().process_frame
# ---------- a run ----------
func decks() -> int: return {run = DECKS, rush = DECKS, cure = 4, evac = 1}.get(mode, 9999)
func begin(m: Variant = "run") -> void: # a name from Modes, or true for Outbreak
	mode = m if m is String else ("outbreak" if m else "run")
	var endless := mode in ["outbreak", "guns"]
	active = meta.temp.keys() + meta.contracts
	pay_rate = Shop.bonus(meta.contracts, meta.temp)
	meta.temp = {}
	outbreak = endless
	deck = test_deck if bot else 0
	have = {}
	stats = {kills = 0, heads = 0, taken = 0.0, time = 0.0, rooms = 0, salvage = 0, jobs = 0, saved = 0}
	clear_stage()
	horde = Horde.new()
	stage.add_child(horde)
	missions = Missions.new()
	stage.add_child(missions)
	if mode == "cure":
		flu = Flu.new()
		stage.add_child(flu)
	left = 600.0
	rung = 0
	rung_n = 0
	ladder = Modes.ladder() if mode == "guns" else []
	player = Player.new()
	stage.add_child(player)
	if outbreak: player.st.slots = 2
	if mode == "guns": player.st.slots = 1
	Shop.fit(player.st)
	player.fill()
	Shop.kit(player, horde)
	if bot and god and not outbreak: for g in Player.ORDER: player.give(g)
	meta.runs += 1
	tries += 1
	splits = []
	if racing: tree = Skills.route()
	save()
	picks.clear()
	for i in meta.perks.get("draft", 0): picks.append(0.0)
	make_deck()
	if bot and test_boss:
		for r in level.rooms: if r.type == "boss": player.global_position = r.center + Vector3(0, 0, 6)
	state = "play"
	hud.show_play()
	capture()
func capture() -> void:
	if not bot: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func make_deck() -> void:
	for a in aliens: a.queue_free()
	aliens.clear()
	turns.clear()
	for t in things: if t.node and is_instance_valid(t.node): t.node.queue_free()
	things.clear()
	if level: level.queue_free()
	level = Level.new()
	stage.add_child(level)
	for h in held: if is_instance_valid(h): h.queue_free()
	held.clear()
	level.build(randi() % 5 if outbreak or mode == "evac" else (deck % 5 if mode != "cure" else [0, 2, 3, 2][deck]), randi(), Modes.plan(mode, deck))
	var th: Dictionary = level.theme
	env.environment.fog_light_color = th.glow.lerp(Color(.35, .40, .44), .6)
	env.environment.ambient_light_color = th.lamp.lerp(Color(.5, .6, .7), .5)
	here = level.rooms[0]
	boss = null
	rerolls = meta.perks.get("reroll", 0)
	turn_cap = 2 + int(deck >= 1) + int(deck >= 3) + int(deck >= 7)
	player.global_position = level.rooms[0].center
	player.velocity = Vector3.ZERO
	var l := level.rooms[level.rooms[0].links[0]].center - player.global_position
	player.yaw = atan2(-l.x, -l.z)
	for c in crew: c.global_position = c.beside()
	if outbreak:
		horde.furnish()
		missions.setup()
		ambient(.16 if mode == "outbreak" else .22)
		if mode == "guns":
			hud.say("Hand-Me-Downs", "Three kills, then you get someone else's gun. Twenty to go")
			hand_me()
		else: hud.say("Outbreak", "Hold out. Earn points, open the station, get the power on")
		return
	ambient(.22)
	for r in level.rooms:
		if r.type == "medbay": put_thing("med", r.center)
		if r.type == "armory": armory(r)
		if r.type == "quiet" or r.type == "elite":
			for i in 2: put_thing(["hp", "ammo"][i], level.random_spot(r, r.center, 7))
	horde.furnish()
	missions.setup()
	if mode == "rush":
		for i in 2: picks.append(.12)
		hud.say("Overseer %d of %d" % [deck + 1, DECKS], "Arm yourself. It's waiting" if deck % 2 == 0 else "There are two of them this time")
		return
	if mode == "evac":
		for r in level.rooms: if r.type == "boss": r.type = "fight"
		put_thing("lift", level.random_spot(level.rooms[0], player.global_position, 4))
		hud.say("Last Call", "Ten minutes. Find the crew, walk them back to this lift")
		return
	if flu:
		flu.setup()
		return
	if deck >= DECKS:
		hud.say("Floor %d: %s" % [deck + 1, th.name], "It keeps going down")
		return
	hud.say("Deck %d: %s" % [deck + 1, th.name], ["Clear the station. Find the Overseer.", "They have the engines.", "They have been growing something.", "This is where they kept us.", "End it."][deck])
func armory(r: Level.Room) -> void:
	var show_ := []
	if deck == 0 and not player.guns.has("Salamander"): show_.append("Salamander") # everybody should get a go
	while show_.size() < 3: show_.append(Arsenal.pick(deck + 1.0, player.guns + show_))
	for i in show_.size(): put_thing("gun", r.center + Vector3((i - (show_.size() - 1) / 2.0) * 2.6, 0, 0), show_[i])
func put_thing(kind: String, pos: Vector3, what := "") -> void:
	var n := Node3D.new()
	level.add_child(n)
	n.global_position = pos
	var col: Color = {med = Color(1, .3, .35), gun = Color(.55, .85, 1), cache = Color(1, .8, .3), lift = Color(.4, 1, .5), hp = Color(1, .3, .35), ammo = Color(1, .75, .3)}[kind]
	var small := kind in ["hp", "ammo"]
	var bx := Level.bx
	var spin := Node3D.new()
	if small:
		var m := MeshInstance3D.new()
		m.mesh = Level.forge({hull = [bx.call(Vector3(.26, .16, .18), Vector3.ZERO, .03)], glow = [bx.call(Vector3(.27, .03, .19), Vector3.ZERO, .005), bx.call(Vector3(.05, .165, .10), Vector3.ZERO, .005)] if kind == "ammo" else [bx.call(Vector3(.16, .02, .05), Vector3(0, .08, 0), .005), bx.call(Vector3(.05, .02, .16), Vector3(0, .081, 0), .005)]}, {hull = level.mats.hull, glow = Fx.glow_mat(col, 3)})
		spin.add_child(m)
		spin.position.y = .45
	else:
		var m := MeshInstance3D.new()
		m.mesh = Level.forge({hull = [bx.call(Vector3(1.1, .5, 1.1), Vector3(0, .25, 0), .12)], trim = [bx.call(Vector3(.8, .5, .8), Vector3(0, .62, 0), .10)], glow = [bx.call(Vector3(1.0, .03, 1.0), Vector3(0, .51, 0), .01), bx.call(Vector3(.62, .02, .62), Vector3(0, .878, 0), .005)]} if kind != "lift" else {trim = [bx.call(Vector3(2.6, .10, 2.6), Vector3(0, .05, 0), .04)], glow = [bx.call(Vector3(2.2, .02, 2.2), Vector3(0, .105, 0), .005)]}, {hull = level.mats.hull, trim = level.mats.trim, glow = Fx.glow_mat(col, 2.2)})
		n.add_child(m)
		spin.position.y = 1.35
		if kind != "lift":
			level.solid(Vector3(1.1, .9, 1.1), Transform3D(Basis(), pos + Vector3.UP * .45))
			for x in range(-1, 1): for y in range(-1, 1): level.nav.set_point_solid(level.cell(pos + Vector3(x + .5, 0, y + .5)), true)
		if kind == "gun":
			var g := horde.gun_model(what)
			spin.add_child(g)
			g.position = Vector3(0, 0, .2)
		elif kind in ["med", "cache"]:
			var m2 := MeshInstance3D.new()
			m2.mesh = Level.forge({glow = [bx.call(Vector3(.5, .16, .16), Vector3.ZERO, .03), bx.call(Vector3(.16, .5, .16), Vector3.ZERO, .03)] if kind == "med" else [bx.call(Vector3(.34, .34, .34), Vector3.ZERO, .08)]}, {glow = Fx.glow_mat(col, 1.6)})
			spin.add_child(m2)
	n.add_child(spin)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = .5 if small else 1.6
	l.omni_range = 2.2 if small else 4.5
	l.position.y = .6 if small else 1.8
	n.add_child(l)
	things.append({kind = kind, node = n, spin = spin, what = what, pos = pos})
func _own(n: Node, o) -> void:
	n.owner = o
	for c in n.get_children(): _own(c, o)
func wall(a: Vector3, b: Vector3) -> Dictionary:
	if a.is_equal_approx(b): return {}
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
func trace(a: Vector3, b: Vector3, fat: float, skip: Array) -> Dictionary:
	var best := {}
	for x in aliens:
		if skip.has(x): continue
		var h := x.hit_test(a, b, fat)
		if h and (best.is_empty() or h.dist < best.dist): best = h
	for x in targets:
		if skip.has(x): continue
		var h: Dictionary = x.hit_test(a, b, fat)
		if h and (best.is_empty() or h.dist < best.dist): best = h
	if best and horde.skills.going("deadeye"): best.head = true
	if best: best.mult = Player.GUNS[player.gun].head * player.st.crit if best.head else 1.0
	return best
func alert(_p: Vector3) -> void: pass
func spawn(kind: String, r: Level.Room, elite := false) -> Alien:
	var a: Alien = Virus.new() if kind == "virus" else Alien.new()
	stage.add_child(a)
	a.setup(kind, level, r, deck, elite)
	a.begin(level.random_spot(r, player.global_position, 9.0))
	aliens.append(a)
	return a
func enter(r: Level.Room) -> void:
	here = r
	if r.state != 0: return
	if r.type in ["armory", "medbay"]:
		r.state = 2
		event(r.type)
		hud.say("Armoury" if r.type == "armory" else "Medical bay", "Take one" if r.type == "armory" else "One full heal")
		return
	if r.type == "quiet" and randf() < .7 or (r.type == "boss" and flu and deck == 3):
		r.state = 2
		return
	r.state = 1
	level.lock(r, true)
	waves = []
	missions.entered(r)
	if r.type == "boss":
		waves = [[["boss", false]]] if mode != "rush" or deck % 2 == 0 else [[["boss", false], ["boss", false]]]
	elif r.type == "quiet": # not so quiet
		waves = [[]]
		for i in 5 + deck: waves[0].append(["husk", false])
		hud.say("It's a trap", "")
	else:
		var pool := ["scout", "husk"]
		if r.depth >= 2: pool.append("husk")
		if deck >= 1 or r.depth >= 2: pool.append("stalker")
		if deck >= 1: pool.append("psychic")
		if deck >= 1 and r.depth >= 2 or deck >= 2: pool.append("heavy")
		for w in (2 if deck < 2 else 3):
			var budget := 1.9 + minf(deck, 9) * 1.15 + r.depth * .35 + w * .6
			if on("swarm"): budget = budget * 1.4 + .4
			var l := []
			if r.type == "elite" and w == 1: l.append([pool[-1], true])
			while budget > .4 and l.size() < (7 if not on("swarm") else 10):
				var k: String = pool[randi() % pool.size()]
				if Alien.KINDS[k].cost > budget + .6: k = "scout"
				budget -= Alien.KINDS[k].cost
				l.append([k, false])
			waves.append(l)
	wait = .5
	Sfx.me.want = 1
func on_kill(a: Alien, hd: bool) -> void:
	aliens.erase(a)
	stats.kills += 1
	if hd: stats.heads += 1
	stats.salvage += int(a.k.worth * (2 if a.elite else 1))
	player.on_kill()
	horde.on_kill(a, hd)
	missions.on_kill(a, hd)
	if mode == "guns" and not horde.helper:
		rung_n += 1
		if rung_n >= 3: climb.call_deferred()
	horde.skills.on_kill(a, hd)
	if not horde.helper and not horde.hush: Shop.scored(player.gun)
	Sfx.play("kill", -8)
	if a.kind == "boss" and aliens.any(func(x): return x.kind == "boss"): boss = aliens.filter(func(x): return x.kind == "boss")[0] # one down
	elif a.kind == "boss":
		for o in aliens.duplicate(): o.hurt(99999, o.chest(), Vector3.UP, false)
		slowmo = 1.2
	elif not outbreak:
		var luck := randf()
		if luck < .20 + (.15 if player.hp < player.st.hpmax * .5 else 0.0): put_thing("hp", a.global_position)
		elif luck < .62 and player.guns.size() > 1: put_thing("ammo", a.global_position)
func room_clear() -> void:
	var r := here
	r.state = 2
	level.lock(r, false)
	Sfx.me.want = 0
	stats.rooms += 1
	missions.cleared(r)
	if r.type == "boss":
		put_thing("lift", r.center)
		picks.append(.25)
		hud.say("Overseer down" if not (flu and deck == 3) else "Cured", "Influenza is over. Take the lift home" if flu and deck == 3 else "Take the lift" if deck < decks() - 1 else "Take the lift home")
	elif r.type == "elite": picks.append(.22)
	elif stats.rooms % 2 == 1: picks.append(0.0) # floors are three times the size, so every other room
	else: put_thing("cache" if randf() < .12 else "hp", level.random_near(player.global_position, 2.5))
	wait = 1.1 if r.type != "boss" else 3.2
func choose() -> void:
	var luck: float = picks.pop_front() + deck * .03 + player.st.luck
	offer = Upgrades.roll(have, 3, luck, int(foil > 0))
	foil -= 1
	if offer.is_empty(): return
	state = "choice"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_cards(offer, rerolls)
	event("cards")
	if racing: get_tree().create_timer(.9).timeout.connect(func(): take(best_card()))
	elif bot: get_tree().create_timer(.4).timeout.connect(func(): take(offer[randi() % offer.size()]))
func best_card() -> String:
	var like := ["second", "boom", "hollow", "leech", "chain", "fast", "armor", "frenzy", "pierce", "plates", "nova", "cell", "fire", "boots", "exec", "hands", "pump", "mags", "sights", "thrust"]
	var l := offer.duplicate()
	l.sort_custom(func(a, b): return posmod(like.find(a), 99) < posmod(like.find(b), 99))
	return l[0]
func show_learning() -> void: # let whoever is watching see the tree
	open_skills()
	await get_tree().create_timer(.7).timeout
	while horde.skills.points > 0 and tree: 
		while tree and horde.skills.has(tree[0]): tree.pop_front()
		if tree.is_empty() or not horde.skills.learn(tree.pop_front()): break
		horde.skills.show()
		await get_tree().create_timer(.6).timeout
	close_skills()
func reroll() -> void:
	if rerolls <= 0: return
	rerolls -= 1
	offer = Upgrades.roll(have, 3, .05 + player.st.luck, int(foil >= 0 and on("foil")))
	hud.show_cards(offer, rerolls)
func take(k: String) -> void:
	if state != "choice": return
	have[k] = have.get(k, 0) + 1
	Upgrades.apply(player.st, k)
	if k == "plates": player.hp += 25
	if k == "cell": player.shield += 20
	if on("bare"):
		player.st.shmax = 0.0
		player.shield = 0
	Sfx.play("upgrade", -6)
	state = "play"
	get_tree().paused = false
	hud.show_play()
	capture()
func use() -> void:
	var o := nearest()
	if o.is_empty(): return
	if o.kind in Horde.KINDS:
		horde.use(o)
		return
	if o.kind in Missions.KINDS:
		missions.use(o)
		return
	match o.kind:
		"med":
			player.hp = player.st.hpmax
			Sfx.play("shieldup", -4)
			drop(o)
		"gun":
			player.give(o.what)
			for t in things.duplicate(): if t.kind == "gun": drop(t)
			hud.say(Player.GUNS[o.what].name, Player.GUNS[o.what].tag)
		"cache":
			picks.append(.35)
			wait = .1
			drop(o)
		"lift":
			if not lift_ok():
				Sfx.play("nope", -6)
				return
			for c in crew.duplicate():
				if c.paid: continue
				c.paid = true
				stats.saved += 1
				stats.salvage += 25
			while crew.size() > 3: crew[0].board()
			splits.append(stats.time)
			if racing: print("RACE try %d deck %d cleared at %.1f, hp %.0f, skills %s, have %s" % [tries, deck + 1, stats.time, player.hp, horde.skills.have.keys(), have])
			if deck + 1 >= decks(): win()
			else:
				deck += 1
				if bot: print("BOT reached deck %d at %.0fs, hp %.0f, %d upgrades, guns %d" % [deck + 1, stats.time, player.hp, have.values().reduce(func(a, b): return a + b, 0), player.guns.size()])
				Sfx.play("beam", 0, .8)
				hud.wipe()
				player.hp = minf(player.st.hpmax, player.hp + player.st.hpmax * .3)
				make_deck()
func lift_ok() -> bool: return stats.saved > 0 if mode == "evac" else (flu == null or deck == 3 or flu.have_it())
func lift_text() -> String:
	if mode == "evac": return "Leave now, with %d saved" % stats.saved if stats.saved else "Not without somebody"
	return "Ride the lift" if lift_ok() else "You still need %s" % Modes.CURE[deck].to_lower()
# ---------- Hand-Me-Downs ----------
func hand_me() -> void: # the gun on this rung, and only that one
	var k: String = ladder[rung]
	player.guns.clear()
	player.guns.append(k)
	player.ammo[k] = player.cap(k)
	player.spare[k] = -1
	player.burst_left = 0
	player.show_gun(k)
func climb() -> void:
	if state != "play" or rung_n < 3: return
	rung_n = 0
	rung += 1
	if rung >= ladder.size():
		win()
		return
	hand_me()
	Sfx.play("upgrade", -8)
	hud.say(Player.GUNS[ladder[rung]].name, "Gun %d of %d.  %s" % [rung + 1, ladder.size(), Player.GUNS[ladder[rung]].tag])
func knocked() -> void: # dying here costs a gun, not the run
	player.hp = player.st.hpmax
	player.shield = player.st.shmax
	rung = maxi(0, rung - 1)
	rung_n = 0
	Fx.boom(player.chest(), 7, Color(.5, .8, 1))
	for a in aliens.duplicate(): if a.global_position.distance_to(player.global_position) < 8: a.hurt(150, a.chest(), Vector3.UP, false)
	rung_n = 0
	hand_me()
	hud.say("Knocked down a gun", Player.GUNS[ladder[rung]].name)
# ---------- shh ----------
var boops := 0
var boop_t := 0.0
func boop() -> void:
	if state != "title" or demo == null: return
	boops = boops + 1 if clock - boop_t < 5 else 1
	boop_t = clock
	var ap: AnimationPlayer = demo.find_children("*", "AnimationPlayer")[0]
	ap.play("Hit", .06, 1.6 if boops < 3 else 1.0)
	ap.queue("Ready")
	if boops < 3:
		Sfx.play("sniff", 0, 1.3)
		return
	boops = 0
	Sfx.play("sneeze", 2, 1.5)
	var at := demo.global_position + demo.global_basis * Vector3(0, 1.18, .2)
	Fx.burst(at, demo.global_basis.z, Color(.7, 1, .8), 40, 5, .014, .8, -4, 1.2)
	hud.white = .0
	get_tree().create_timer(.75).timeout.connect(func(): if state == "title": hud.show_cure())
func drop(o: Dictionary) -> void:
	things.erase(o)
	if is_instance_valid(o.node):
		if o.kind in ["hp", "ammo", "lift"]: o.node.queue_free()
		else:
			o.spin.queue_free()
			o.node.get_child(o.node.get_child_count() - 1).queue_free()
func nearest() -> Dictionary:
	var best := {}
	var near := 2.2
	for o in things:
		if o.kind in ["hp", "ammo", "drop"] or (o.kind in Horde.KINDS and horde.prompt(o) == "") or (o.kind in Missions.KINDS and missions.prompt(o) == ""): continue
		var ds := Vector2(o.pos.x - player.global_position.x, o.pos.z - player.global_position.z).length()
		if ds < near:
			near = ds
			best = o
	return best
func bot_target() -> Vector3:
	var hurt_: bool = player.hp < player.st.hpmax * .6
	if not racing:
		if mode == "evac" and (crew.size() >= 3 or (crew and held.is_empty()) or stats.saved > 0 and (held.is_empty() and crew.is_empty() or left < 60)):
			for o in things: if o.kind == "lift": return o.pos
		var job = missions.goal()
		if job != null: return job
		if flu and flu.marks(): return flu.marks()[0][0]
	for o in things:
		if o.kind == "gun" and level.room_at(o.pos).state == 2 or (o.kind == "lift" and mode != "evac") or (o.kind == "med" and hurt_ and level.room_at(o.pos).state == 2): return o.pos
	var best: Level.Room = null
	if racing:
		for o in things: if o.kind in ["hp", "cache"] and here and here.state == 2 and o.pos.distance_to(player.global_position) < 9 and (o.kind == "cache" or hurt_): return o.pos
		var ready_: bool = stats.rooms >= deck * 3 + 2 or level.rooms.all(func(r): return r.state != 0 or r.type == "boss")
		if ready_: for r in level.rooms: if r.type == "boss" and r.state == 0: return r.center
	for r in level.rooms:
		if r.state == 0 and r.type != "boss":
			if best == null or r.center.distance_to(player.global_position) < best.center.distance_to(player.global_position): best = r
	if best == null:
		for r in level.rooms: if r.type == "boss": best = r
	return best.center if best else level.random_spot(level.rooms[0], player.global_position, 6)
func _physics_process(d: float) -> void:
	if state != "play" or player == null or player.dead: return
	stats.time += d
	if racing:
		if stats.kills + stats.rooms * 100 != stall_n:
			stall_n = stats.kills + stats.rooms * 100
			stall = 0
		stall += d
		if fmod(stall, 25) < d and stall > 6: print("RACE stall %.0fs deck %d at %s go %s here %s/%d wait %.1f gun %s ammo %s greys %s" % [stall, deck + 1, player.global_position.snapped(Vector3.ONE * .1), player.bot_go.snapped(Vector3.ONE * .1), here.type, here.state, wait, player.gun, player.ammo[player.gun], aliens.map(func(a): return [a.kind, a.state, a.global_position.snapped(Vector3.ONE * .1), roundi(a.hp), a.model.visible, wall(player.eye(), a.head()).is_empty()])])
	var r := level.room_at(player.global_position)
	if outbreak:
		if r and r.state == 2: here = r
	elif r and r != here and (here == null or here.state != 1):
		var p := player.global_position
		var a := Vector3(r.rect.position.x, 0, r.rect.position.y) * Level.T
		var b := Vector3(r.rect.end.x, 0, r.rect.end.y) * Level.T
		if minf(minf(p.x - a.x, b.x - p.x), minf(p.z - a.z, b.z - p.z)) > 1.1: enter(r)
	if mode == "evac":
		var was := left
		left -= d
		for t in [120, 60, 30, 10]: if was > t and left <= t:
			Sfx.play("alarm", 0)
			hud.say("%d seconds" % t if t < 120 else "Two minutes", "Get to the lift")
		for c in crew.duplicate():
			if c.up() and c.global_position.distance_to(level.rooms[0].center) < 7:
				stats.saved += 1
				stats.salvage += 25
				hud.say("%s is safe" % c.title(), "%d home, %d still held" % [stats.saved, held.size()])
				c.board()
		if left <= 0:
			for i in 6: Fx.boom(player.eye() + Vector3(randf_range(-4, 4), randf_range(-1, 1), randf_range(-4, 4)), 5)
			hud.flash_(Color(1, .7, .4))
			player.hp = 0
			player.dead = true
			die()
			return
	wait -= d
	if here and here.state == 1 and wait <= 0:
		if aliens.is_empty() or (aliens.size() <= 1 and waves and here.type != "boss"):
			if waves:
				for s in waves.pop_front():
					var x := spawn(s[0], here, s[1])
					if s[0] in ["boss", "virus"]:
						boss = x
						x.global_position = here.center + (Vector3(0, 0, -7) if s[0] == "virus" else Vector3(3, 0, 0) if aliens.filter(func(q): return q.kind == "boss").size() > 1 else Vector3.ZERO)
						Sfx.at("roar", x.global_position + Vector3.UP * 2, 5)
						hud.say("The Overseer" if s[0] == "boss" else "Influenza", "It has been watching you" if s[0] == "boss" else "Ten thousand years of runny noses. End it")
				wait = 1.5
			elif aliens.is_empty(): room_clear()
	elif picks and wait <= 0 and (here == null or here.state != 1): choose()
	for o in things.duplicate():
		if o.kind in ["hp", "ammo"]:
			var v: Vector3 = player.global_position - o.node.global_position
			if v.length() < 2.6: o.node.global_position += v.normalized() * d * 7
			if v.length() < .7:
				if o.kind == "hp": player.hp = minf(player.st.hpmax, player.hp + 16)
				else:
					for g in player.guns: if player.spare[g] >= 0: player.spare[g] = mini(player.spare[g] + maxi(2, int(player.stock(g) * .2)), player.stock(g) * 2)
				Sfx.play("pickup", -8)
				drop(o)
	if racing and aliens.is_empty() and state == "play" and wait <= 0 and horde.skills.points > 0 and tree and here and here.state != 1: show_learning()
	if bot:
		var o := nearest()
		if o and (o.kind not in Horde.KINDS or horde.can(o)) and (o.kind not in Missions.KINDS or missions.can(o)) and (o.kind != "lift" or lift_ok() and (mode != "evac" or held.is_empty() and crew.is_empty() or left < 60)) and (o.kind != "med" or player.hp < player.st.hpmax * .6): use()
func _process(d: float) -> void:
	clock += d / Engine.time_scale
	if slowmo > 0:
		slowmo -= d / Engine.time_scale
		Engine.time_scale = .28 if slowmo > 0 else pace
	for o in things:
		if o.spin and is_instance_valid(o.spin): o.spin.rotation.y = clock * 1.1
	if state == "title" and cam0 and demo and hud.nose and is_instance_valid(hud.nose):
		hud.nose.position = cam0.unproject_position(demo.global_position + demo.global_basis * Vector3(0, 1.215, .12)) - hud.nose.size / 2
		if fmod(clock, 24) < d and clock > 20: Sfx.play("sniff", -12, 1.4) # poor thing
	if state == "title" and cam0: cam0.position.x = level.rooms[0].center.x - .15 + sin(clock * .25) * .22
	if bot_end > 0 and clock > bot_end and stats.is_empty(): get_tree().quit()
	if state == "play" and bot and player: fps.append(1.0 / maxf(.0001, d))
	if shot_dir != "" and clock > next_shot:
		next_shot = clock + 2.5
		shot_n += 1
		snap.call_deferred("%02d_%s" % [shot_n, state])
	if bot_end > 0 and clock > bot_end and stats:
		fps.sort()
		print("BOT deck %d rooms %d kills %d heads %d taken %.0f time %.0f hp %.0f state %s guns %s have %s" % [deck + 1, stats.rooms, stats.kills, stats.heads, stats.taken, stats.time, player.hp if player else 0.0, state, player.guns if player else [], have])
		print("BOT detail ", stats)
		print("BOT horde round %d points %d earned %d perks %s power %s packed %s queue %d things %s" % [horde.round_, horde.points, horde.earned, horde.owned.keys(), horde.power, player.packed.keys() if player else [], horde.queue.size(), things.map(func(t): return t.kind)])
		print("BOT skills level %d ult %s have %s" % [horde.skills.level, horde.skills.ult, horde.skills.have.keys()])
		if player: print("BOT wants job %s at %s, target %s, shop %s, near %s, jobs %s" % [missions.list.filter(func(m): return not m.done).map(func(m): return m.k), missions.goal(), bot_target(), horde.bot_want(), nearest().get("kind", ""), missions.list.map(func(m): return [m.k, m.n, m.need])])
		if player: print("BOT player ", player.global_position, " going ", player.bot_go, " here ", here.id if here else -1, " state ", here.state if here else -1, " waves ", waves.size(), " wait ", wait)
		for a in aliens: print("BOT grey ", a.kind, " ", a.state, " t ", a.t, " at ", a.global_position, " goal ", a.goal, " step ", a.step, "/", a.way.size(), " room ", level.room_at(a.global_position).id if level.room_at(a.global_position) else -1, " vis ", a.model.visible, " walk ", level.walkable(a.global_position))
		if fps: print("FPS median %.0f, worst 1%% %.0f" % [fps[fps.size() / 2], fps[fps.size() / 100]])
		get_tree().quit()
func log_hp() -> void: pass
func event(n: String) -> void:
	if shot_dir != "": get_tree().create_timer(.3).timeout.connect(func(): snap("ev_%s_%d" % [n, int(clock)]))
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir + "/" + n + ".png")
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("full"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e.is_action_pressed("menu"):
		if state == "play" and not player.dead: pause()
		elif state == "pause": resume()
	if state == "play" and e.is_action_pressed("use"): use()
	if state == "play" and not bot and e.is_action_pressed("ult"): horde.skills.fire_ult()
	if state == "choice" and e is InputEventKey and e.pressed:
		for i in 3: if e.is_action_pressed("gun%d" % (i + 1)) and i < offer.size(): take(offer[i])
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and not bot and player and not player.dead: pause()
func pause() -> void:
	state = "pause"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_pause()
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("skills") and state in ["play", "skills"] and not bot and player and not player.dead:
		get_viewport().set_input_as_handled()
		if state == "play": open_skills()
		else: close_skills()
	elif state == "skills" and e.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		close_skills()
func open_skills() -> void:
	from_pause = state == "pause"
	state = "skills"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	horde.skills.open()
func close_skills() -> void:
	if from_pause: pause()
	else: resume()
func resume() -> void:
	state = "play"
	get_tree().paused = false
	save()
	hud.show_play()
	capture()
func bank() -> void:
	stats.salvage = int(stats.salvage * pay_rate)
	meta.salvage += stats.salvage
	Shop.new_deals()
	if mode == "outbreak": meta.rounds = maxi(meta.rounds, horde.round_)
	elif mode == "run": meta.best = maxi(meta.best, deck + 1)
	elif mode == "deep": meta.records.deep = maxi(meta.records.get("deep", 0), deck + 1)
	save()
func die() -> void:
	Sfx.me.want = 0
	Engine.time_scale = .4
	bank()
	await get_tree().create_timer(2.4, true, false, true).timeout
	Engine.time_scale = pace
	if player == null: return
	state = "dead"
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_end(false)
	event("dead")
	if bot:
		if outbreak: print("BOT outbreak round %d, earned %d, perks %s, power %s" % [horde.round_, horde.earned, horde.owned.keys(), horde.power])
		if racing: print("RACE try %d died on deck %d at %.1f, room %s, skills %s" % [tries, deck + 1, stats.time, here.type if here else "", horde.skills.have.keys()])
		print("BOT died deck %d after %.0fs, %d kills, rooms %d, guns %s" % [deck + 1, stats.time, stats.kills, stats.rooms, player.guns])
		await get_tree().create_timer(3).timeout
		get_tree().paused = false
		begin(mode)
func win() -> void:
	state = "win"
	if mode == "run": meta.wins += 1
	stats.salvage += {run = 200, cure = 200, rush = 150, guns = 120, evac = 30 * stats.saved}.get(mode, 0)
	if mode in ["cure", "rush", "guns"]: meta.records[mode] = minf(meta.records.get(mode, 1e9), stats.time)
	if mode == "evac": meta.records.evac = maxi(meta.records.get("evac", 0), stats.saved)
	bank()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("upgrade", 0)
	hud.show_end(true)
	event("win")
	if racing:
		print("RACE WON in %.1f, splits %s" % [stats.time, splits])
		if DisplayServer.get_name() == "headless": get_tree().quit()
	if bot: print("BOT WON %s, jobs %d, saved %d, after" % [mode, stats.jobs, stats.saved], " %.0fs, %d kills" % [stats.time, stats.kills])
