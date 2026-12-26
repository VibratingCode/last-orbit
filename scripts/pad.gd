class_name Pad extends Node
## Controllers. Steam presents a Steam Controller as a gamepad, with its pads or gyro as a mouse, so both may be used at once.
static var me: Pad
const BUTTONS := {jump = [JOY_BUTTON_A, JOY_BUTTON_PADDLE1], dash = [JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_PADDLE2], melee = [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_RIGHT_STICK, JOY_BUTTON_PADDLE4], next = [JOY_BUTTON_Y, JOY_BUTTON_DPAD_RIGHT], prev = [JOY_BUTTON_DPAD_LEFT], torch = [JOY_BUTTON_DPAD_UP], ult = [JOY_BUTTON_DPAD_DOWN], skills = [JOY_BUTTON_BACK], menu = [JOY_BUTTON_START], ui_accept = [JOY_BUTTON_A]}
const AXES := {left = [JOY_AXIS_LEFT_X, -1], right = [JOY_AXIS_LEFT_X, 1], fwd = [JOY_AXIS_LEFT_Y, -1], back = [JOY_AXIS_LEFT_Y, 1], aim = [JOY_AXIS_TRIGGER_LEFT, 1], fire = [JOY_AXIS_TRIGGER_RIGHT, 1]}
var on := false # the controller was the last thing touched
var dev := 0
var sprint := false
var idle := 99.0
func _init() -> void:
	me = self
	process_mode = PROCESS_MODE_ALWAYS
func _ready() -> void:
	for a in BUTTONS:
		for b in BUTTONS[a]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.device = -1
			InputMap.action_add_event(a, e)
	for a in AXES:
		var e := InputEventJoypadMotion.new()
		e.axis = AXES[a][0]
		e.axis_value = AXES[a][1]
		e.device = -1
		InputMap.action_add_event(a, e)
		InputMap.action_set_deadzone(a, .14 if a not in ["aim", "fire"] else .35)
	Input.set_ignore_joypad_on_unfocused_application(true)
	Input.joy_connection_changed.connect(func(d: int, here: bool):
		if here: Game.me.hud.say("Controller connected", Input.get_joy_name(d))
		elif on and d == dev and Game.me.state == "play" and not Game.bot: Game.me.pause())
func touched(d: int) -> void:
	dev = d
	idle = 0
	on = true
func _input(e: InputEvent) -> void:
	if Game.bot: return
	var g := Game.me
	if e is InputEventJoypadMotion:
		if absf(e.axis_value) > .4: touched(e.device)
		if g.state != "play" and absf(e.axis_value) > .5: wake()
	elif e is InputEventJoypadButton:
		if not e.pressed: return
		touched(e.device)
		if g.state == "play": _play(e.button_index)
		else: _menu(e.button_index)
	elif e is InputEventKey: on = false
	elif e is InputEventMouse and idle > (4.0 if g.state == "play" else .6): on = false # a trackpad or gyro sends mouse moves too
func done() -> void: get_viewport().set_input_as_handled()
func _play(b: int) -> void:
	var g := Game.me
	if g.player == null or g.player.dead: return
	if b in [JOY_BUTTON_X, JOY_BUTTON_PADDLE3]: # use what is in front of you, or else reload
		var o := g.nearest()
		if o and (o.kind not in Horde.KINDS or g.horde.can(o)): g.use()
		elif o and g.player.ammo[g.player.gun] >= g.player.cap(g.player.gun): g.use()
		else: g.player.reload()
	elif b == JOY_BUTTON_LEFT_STICK: sprint = not sprint
func wake() -> bool: # give the menu a starting point
	var f := get_viewport().gui_get_focus_owner()
	if f and f.is_visible_in_tree(): return false
	Game.me.hud.refocus(-1)
	done()
	return true
func _menu(b: int) -> void:
	var g := Game.me
	var h := g.hud
	if b == JOY_BUTTON_A and g.state not in ["title", "pause", "skills"] and Time.get_ticks_msec() - h.page_t < 450: # still mashing jump when the page came up
		done()
		return
	if b == JOY_BUTTON_Y and g.state == "title" and not h.back.is_valid(): g.boop() # you found it
	if b == JOY_BUTTON_B and h.back.is_valid():
		done()
		Sfx.play("tick", -8)
		h.back.call()
	elif b == JOY_BUTTON_Y and g.state == "choice" and g.rerolls > 0:
		done()
		g.reroll()
	elif b in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] and h.shop:
		done()
		Shop.tab = posmod(Shop.tab + (1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1), 4)
		Shop.note = ""
		Shop.show(h)
		h.refocus.call_deferred(Shop.tab)
	elif b in [JOY_BUTTON_A, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]: wake()
func _process(d: float) -> void:
	idle += d
	if Game.bot or DisplayServer.get_name() == "headless": return
	if Game.me.state != "play":
		var want := Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != want: Input.mouse_mode = want
static func glyph(key: String, pad: String) -> String: return pad if me.on else key
static func rumble(weak: float, strong: float, t: float) -> void:
	if me.on and not Game.bot and Game.me.opt.rumble > 0: Input.start_joy_vibration(me.dev, minf(1, weak * Game.me.opt.rumble), minf(1, strong * Game.me.opt.rumble), t)
## How far to turn this frame, in radians: x is yaw, y is pitch.
func look(d: float, p: Player) -> Vector2:
	var o: Dictionary = Game.me.opt
	var s := Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)) if stick_test == Vector2.ZERO else stick_test
	var out := Vector2()
	var l := s.length()
	if l > .12:
		var v := clampf((l - .12) / .84, 0, 1)
		s = s / l * (pow(v, 1.8) * 3.3 + maxf(0, v - .92) * 14) # fine near the middle, quick at the rim
		if o.flip > .5: s.y = -s.y
		out = Vector2(-s.x, -s.y * .68) * o.stick * d * lerpf(1.0, p.cam.fov / 78, .85)
	if on and o.assist > 0 and (l > .12 or p.velocity.length() > 1): out = _assist(out, d, p, o.assist, l > .12)
	if o.gyro > 0 and Input.has_joy_motion_sensors(dev):
		if not Input.is_joy_motion_sensors_enabled(dev): Input.set_joy_motion_sensors_enabled(dev, true)
		if p.ads > .3:
			var y := Input.get_joy_gyroscope(dev)
			if y.length() > .02: out += Vector2(y.y, y.x) * o.gyro * d
	return out
var stick_test := Vector2.ZERO
func _assist(out: Vector2, d: float, p: Player, k: float, moved: bool) -> Vector2: # drag over a target, and a light pull
	var best := 9.0
	var off := Vector2()
	var wide := 0.0
	for a in Game.me.aliens:
		if not a.alive() or not a.model.visible: continue
		var v: Vector3 = a.chest().lerp(a.head(), .4) - p.eye()
		var r := v.length()
		if r > 32: continue
		var q := Vector2(angle_difference(p.yaw, atan2(-v.x, -v.z)), atan2(v.y, Vector2(v.x, v.z).length()) - p.pitch)
		var w := atan(.42 * a.size() / maxf(1, r))
		if q.length() < w * 2.6 and q.length() < best and Game.me.wall(p.eye(), a.chest()).is_empty():
			best = q.length()
			off = q
			wide = w
	if best > 8: return out
	if moved: out *= 1 - .45 * k * (1 if best < wide else .5)
	return out + off.limit_length((.55 if best > wide * .35 else 0.0) * k * d)
