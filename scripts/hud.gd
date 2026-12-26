class_name Hud extends CanvasLayer
## Everything drawn over the picture.
const INK := Color(.90, .95, .94)
const DIM := Color(.62, .70, .71)
const RED := Color(1, .36, .32)
const BLUE := Color(.46, .78, 1)
const LIME := Color(.52, 1, .56)
var draw_ := Control.new()
var lens := ColorRect.new()
var page := Control.new()
var font := SystemFont.new()
var bold := SystemFont.new()
var hits := 0.0
var hit_head := false
var hit_kill := false
var pains: Array = []
var nums: Array = []
var msg := ["", ""]
var msg_t := 0.0
var scope := false
var red := 0.0
var fade := 0.0
var white := 0.0
var burst := 0.0
var back := Callable() # what B does here
var shop := false
var keep := false # hold the highlighted button when the page is redrawn
var page_t := 0
var foot: Label
var tint := Color.WHITE
func _init() -> void: process_mode = PROCESS_MODE_ALWAYS
func _ready() -> void:
	font.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Segoe UI", "sans-serif"])
	font.font_weight = 400
	bold.font_names = font.font_names
	bold.font_weight = 700
	for c in [draw_, page]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	lens.set_anchors_preset(Control.PRESET_FULL_RECT)
	lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ls := Shader.new()
	ls.code = "shader_type canvas_item;uniform vec2 size;void fragment(){float d=distance(UV*size,size*.5)-size.y*.43;COLOR=vec4(0.,0.,0.,smoothstep(-2.,0.,d));}"
	lens.material = ShaderMaterial.new()
	lens.material.shader = ls
	add_child(lens)
	move_child(lens, 0)
	draw_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE # or it swallows mouse look
	draw_.draw.connect(paint)
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 20
	page.theme = t
func _process(d: float) -> void:
	hits -= d * 5
	msg_t -= d
	red = maxf(0, red - d * 1.6)
	white = maxf(0, white - d * 1.4)
	burst = maxf(0, burst - d * 1.3)
	for p in pains: p[1] -= d
	pains = pains.filter(func(p): return p[1] > 0)
	for n in nums: n.t += d
	nums = nums.filter(func(n): return n.t < .8)
	lens.visible = scope and Game.me.state == "play" and Game.me.player != null
	if lens.visible: lens.material.set_shader_parameter("size", lens.size)
	draw_.queue_redraw()
	if foot and is_instance_valid(foot): foot.text = Pad.glyph("WASD move    Shift run    Space jump    Q dash    Left mouse fire    Right mouse aim    R reload    V melee    E use    1-5 guns    T torch     M map    Tab skills    G ultimate", "Left stick move, click to run    Right stick look    RT fire    LT aim    A jump    B or LB dash    X use or reload    RB melee    Y swap    D-pad up torch, down ultimate    View skills")
func hit(hd: bool, kill: bool) -> void:
	hits = 1
	hit_head = hd
	hit_kill = kill
func damage(p: Vector3, d: float, hd: bool) -> void:
	for n in nums:
		if n.t < .12 and n.p.distance_to(p) < .8:
			n.d += d
			n.h = n.h or hd
			return
	nums.append({p = p, d = d, h = hd, t = 0.0, x = randf_range(-24, 24)})
func pain(from: Vector3) -> void:
	pains.append([from, 1.0])
	red = minf(1, red + .4)
func wipe() -> void: white = 1
func flash_(c: Color) -> void:
	tint = c
	burst = 1
func say(a: String, b := "") -> void:
	msg = [a, b]
	msg_t = 3.6
func text(p: Vector2, s: String, size: int, c: Color, align := 0, f: Font = null) -> void:
	var ft: Font = f if f else font
	var w := ft.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	p.x -= w * [0, .5, 1][align]
	draw_.draw_string(ft, p + Vector2(1.5, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, .55 * c.a))
	draw_.draw_string(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
func bar(p: Vector2, z: Vector2, v: float, c: Color) -> void:
	draw_.draw_rect(Rect2(p, z), Color(.02, .04, .05, .62))
	draw_.draw_rect(Rect2(p, Vector2(z.x * clampf(v, 0, 1), z.y)), c)
func paint() -> void:
	var g := Game.me
	var S := draw_.size
	if g.state == "title" or g.player == null: return
	var pl := g.player
	var mid := S / 2
	if red > 0 or pl.hp < pl.st.hpmax * .3:
		var a := maxf(red * .5, (.22 + .08 * sin(g.clock * 5)) if pl.hp < pl.st.hpmax * .3 and pl.shield <= 0 else 0.0)
		for i in 10: draw_.draw_rect(Rect2(Vector2.ONE * i * 12, S - Vector2.ONE * i * 24), Color(.9, .06, .04, a * pow(1 - i / 10.0, 2)), false, 12)
	if white > 0: draw_.draw_rect(Rect2(Vector2.ZERO, S), Color(0, 0, 0, white))
	if burst > 0: draw_.draw_rect(Rect2(Vector2.ZERO, S), Color(tint.lerp(Color.WHITE, .5), burst * .7))
	if g.state != "play": return
	if scope:
		var r := S.y * .43
		draw_.draw_arc(mid, r, 0, TAU, 128, Color(.02, .03, .03), 8, true)
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
			draw_.draw_line(mid + d * 8, mid + d * r, Color(0, 0, 0, .9), 1.4)
			draw_.draw_line(mid + d * r * .45, mid + d * r, Color(0, 0, 0, .95), 5)
		draw_.draw_circle(mid, 1.8, RED)
	elif pl.ads < .6:
		var sp: float = 5 + Player.GUNS[pl.gun].spread * 5 * pl.st.spread + Vector2(pl.velocity.x, pl.velocity.z).length() * 1.2 + pl.recoil.y * 260
		for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
			draw_.draw_line(mid + d * sp, mid + d * (sp + 9), Color(0, 0, 0, .5), 4)
			draw_.draw_line(mid + d * sp, mid + d * (sp + 9), INK, 2)
	if hits > 0:
		var c := RED if hit_kill else (Color(1, .85, .35) if hit_head else INK)
		c.a = hits
		var z := 15.0 if hit_kill else 11.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_.draw_line(mid + d * 6, mid + d * z, c, 2.5, true)
	for p in pains:
		var v: Vector3 = p[0] - pl.global_position
		var a := atan2(v.x, v.z) - pl.yaw + PI
		draw_.draw_arc(mid, 130, -a - PI / 2 - .28, -a - PI / 2 + .28, 20, Color(1, .25, .2, p[1] * .8), 7, true)
	var cam := pl.cam
	for n in nums:
		if cam.is_position_behind(n.p): continue
		var q := cam.unproject_position(n.p) + Vector2(n.x, -20 - n.t * 46)
		var c := Color(1, .85, .35) if n.h else INK
		c.a = 1 - pow(n.t / .8, 3)
		text(q, str(roundi(n.d)), 26 if n.h else 20, c, 1, bold)
	# health, shield, dash
	var b := Vector2(44, S.y - 58)
	bar(b, Vector2(300, 16), pl.hp / pl.st.hpmax, INK if pl.hp > pl.st.hpmax * .3 else RED)
	bar(b - Vector2(0, 13), Vector2(300, 8), pl.shield / maxf(1, pl.st.shmax), BLUE)
	text(b + Vector2(0, -24), str(ceili(pl.hp)), 38, INK if pl.hp > pl.st.hpmax * .3 else RED, 0, bold)
	text(b + Vector2(300, -24), str(ceili(pl.shield)), 24, BLUE, 2, bold)
	bar(b + Vector2(0, 21), Vector2(120, 4), 1 - maxf(0, pl.dash_cd) / pl.st.dash, LIME if pl.dash_cd <= 0 else DIM)
	# gun
	var e := Vector2(S.x - 44, S.y - 42)
	var am: int = pl.ammo[pl.gun]
	var full := pl.cap(pl.gun)
	text(e + Vector2(-86, 0), str(am), 58, INK if am > full * .25 else RED, 2, bold)
	text(e + Vector2(0, 0), "∞" if pl.spare[pl.gun] < 0 else str(pl.spare[pl.gun]), 30, DIM, 2)
	text(e + Vector2(0, -62), pl.title(pl.gun), 20, Horde.VIOLET.lightened(.25) if pl.packed.has(pl.gun) else Arsenal.TINT[Player.GUNS[pl.gun].tier], 2)
	for i in pl.guns.size():
		var on: bool = pl.guns[i] == pl.gun
		text(e + Vector2(-(pl.guns.size() - 1 - i) * 26, -94), str(i + 1), 20, LIME if on else Color(DIM, .7), 2, bold if on else font)
	# boss
	if g.boss and is_instance_valid(g.boss) and g.boss.alive():
		text(Vector2(mid.x, 54), "Influenza" if g.boss is Virus else "The Overseer", 24, INK, 1, bold)
		bar(Vector2(mid.x - 300, 66), Vector2(600, 12), g.boss.hp / g.boss.maxhp, RED)
		if g.boss.shield > 0: bar(Vector2(mid.x - 300, 80), Vector2(600, 5), g.boss.shield / (g.boss.maxhp * .1), BLUE)
	elif g.here and g.here.state == 1 and g.aliens.size() + g.waves.size() > 0:
		text(Vector2(mid.x, 50), "%d hostile%s" % [g.aliens.size(), "" if g.aliens.size() == 1 else "s"], 22, INK, 1)
	var o := g.nearest()
	g.horde.paint(self)
	g.horde.skills.paint(self)
	if not Game.racing: g.missions.paint(self)
	var deal := ""
	if o and o.kind in ["gun", "wall", "box"] and o.what != "" and (o.kind != "box" or o.st == "ready"): deal = o.what
	var tall := 72 if o and o.kind in Horde.KINDS and g.horde.price(o) > 0 else 42
	if o: draw_.draw_rect(Rect2(mid.x - 290, mid.y + 150, 580, tall + (54 if deal else 0)), Color(.01, .03, .04, .72))
	if deal:
		var gd: Dictionary = Player.GUNS[deal]
		text(mid + Vector2(0, 150 + tall + 14), gd.tag, 19, DIM.lightened(.25), 1)
		var full_: bool = not pl.guns.has(deal) and pl.guns.size() >= pl.st.slots
		text(mid + Vector2(0, 150 + tall + 40), "%s%s" % [Arsenal.TIER[gd.tier], "     Swaps out: %s" % pl.title(pl.gun) if full_ else ""], 17, Arsenal.TINT[gd.tier] if not full_ else Color(1, .75, .4), 1, bold)
	if o and o.kind in Horde.KINDS:
		var c := g.horde.price(o)
		var no: bool = c > g.horde.points or g.horde.prompt(o) in ["Needs power", "Sold out"]
		text(mid + Vector2(0, 179), (Pad.glyph("E", "X") + "   " if not no else "") + g.horde.prompt(o), 24, INK if not no else DIM, 1, bold)
		if c > 0: text(mid + Vector2(0, 208), "%d points" % c, 20, Color(1, .85, .42) if not no else RED, 1, bold)
	elif o and o.kind in Missions.KINDS:
		var ok: bool = g.missions.can(o)
		text(mid + Vector2(0, 179), (Pad.glyph("E", "X") + "   " if ok else "") + g.missions.prompt(o), 24, INK if ok else DIM, 1, bold)
	elif o:
		var w: String = {med = "Heal to full", gun = "Take the " + (Player.GUNS[o.what].name if o.what else ""), cache = "Open the alien cache", lift = g.lift_text()}[o.kind]
		text(mid + Vector2(0, 179), Pad.glyph("E", "X") + "   " + w, 24, INK, 1, bold)
	if msg_t > 0:
		var c := Color(INK, clampf(msg_t, 0, 1))
		text(Vector2(mid.x, S.y * .24), msg[0], 46, c, 1, bold)
		text(Vector2(mid.x, S.y * .24 + 36), msg[1], 22, Color(DIM, c.a), 1)
	wide = Input.is_action_pressed("map")
	map(Vector2(S.x - 134, 128), pl)
	if Game.racing:
		draw_.draw_rect(Rect2(34, 30, 250, 92 + g.splits.size() * 26), Color(.01, .03, .04, .72))
		text(Vector2(50, 58), "AI speedrun%s" % ("   try %d" % g.tries if g.tries > 1 else ""), 20, LIME, 0, bold)
		text(Vector2(50, 104), clock_(g.stats.time), 42, INK, 0, bold)
		for i in g.splits.size(): text(Vector2(50, 136 + i * 26), "Deck %d   %s" % [i + 1, clock_(g.splits[i])], 19, DIM)
static func clock_(t: float) -> String: return "%d:%04.1f" % [int(t) / 60, fmod(t, 60)]
var wide := false
func map(c: Vector2, pl: Player) -> void:
	var g := Game.me
	var R := 88.0
	var hub := Rect2()
	var k := 1.5
	var rot := pl.yaw
	if wide: # the whole floor, north up
		R = 360.0
		k = 2.9
		rot = 0
		c = draw_.size / 2
		for s in g.level.strips: hub = hub.merge(Rect2(s[0])) if hub.has_area() else Rect2(s[0])
		k = minf(k, 660.0 / (maxf(hub.size.x, hub.size.y) * Level.T))
	var mid := Vector3(hub.get_center().x, 0, hub.get_center().y) * Level.T if wide else pl.global_position
	var disc := PackedVector2Array()
	for i in 48: disc.append(c + Vector2.from_angle(i * TAU / 48) * R)
	if wide:
		R = 2000.0 # nothing is cut off
		var z := hub.size * Level.T * k + Vector2(80, 80)
		draw_.draw_rect(Rect2(c - z / 2, z), Color(.02, .04, .05, .90))
		text(c + Vector2(0, z.y / 2 + 34), "Gold: jobs     Blue dots: crew     Green: you, and the lift     Red room: Overseer", 19, INK, 1)
	else: draw_.draw_circle(c, R + 8, Color(.02, .04, .05, .55))
	var to := func(p: Vector3) -> Vector2: return c + Vector2(p.x - mid.x, p.z - mid.z).rotated(rot) * k
	for s in g.level.strips:
		var id: int = s[1]
		var z := Vector2(s[0].size) * Level.T
		var m := Vector3(s[0].position.x, 0, s[0].position.y) * Level.T + Vector3(z.x, 0, z.y) / 2
		var p: Vector2 = to.call(m)
		if p.distance_to(c) > R + z.length() * k / 2: continue
		var col := Color(.35, .42, .44, .5)
		if id >= 0:
			var r := g.level.rooms[id]
			col = Color(.55, .66, .68, .85) if r.state == 2 else (Color(1, .4, .35, .8) if r.state == 1 else Color(.35, .42, .44, .5))
			if r.state == 0 and r.type == "boss": col = Color(.75, .2, .2, .7)
			if r.type == "armory" and r.state == 0: col = Color(.3, .55, .8, .7)
			if r.type == "medbay" and r.state == 0: col = Color(.8, .4, .5, .7)
			if r.type == "cell" and r.state == 0: col = Color(.75, .6, .25, .7)
		var q := PackedVector2Array()
		for v in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: q.append(p + (v * z / 2 * k).rotated(rot))
		for l in (Geometry2D.intersect_polygons(q, disc) if p.distance_to(c) + z.length() * k / 2 > R else [q]): if not Geometry2D.triangulate_polygon(l).is_empty(): draw_.draw_colored_polygon(l, col)
	for o in g.things:
		if o.kind in ["med", "gun", "lift"]:
			var at_: Vector2 = to.call(o.pos)
			if at_.distance_to(c) < R: draw_.draw_circle(at_, 3.5, {med = Color(1, .5, .6), gun = Color(.55, .85, 1), lift = LIME}[o.kind])
		if o.kind not in Horde.KINDS: continue
		var p: Vector2 = to.call(o.pos)
		if p.distance_to(c) > R: continue
		var tone: Color = {perk = Color(1, .8, .4), box = Color(.45, .9, 1), over = Horde.VIOLET, wall = Color(.8, .9, .95), power = RED, door = Color(1, .45, .3), drop = LIME}[o.kind]
		draw_.draw_rect(Rect2(p - Vector2.ONE * (2.6 if o.kind != "box" else 4.0), Vector2.ONE * (5.2 if o.kind != "box" else 8.0)), tone)
	for a in g.aliens:
		if not a.model.visible: continue
		var p: Vector2 = to.call(a.global_position)
		if p.distance_to(c) < R: draw_.draw_circle(p, 3.4 if a.kind != "boss" else 6.0, RED)
	for m in g.crew: if is_instance_valid(m):
		var p: Vector2 = to.call(m.global_position)
		if p.distance_to(c) < R: draw_.draw_circle(p, 3.6, Color(.45, .85, 1) if m.state == "free" else RED)
	if not Game.racing:
		var marks: Array = []
		for m in g.missions.list: for s in g.missions.spots(m): marks.append([s, Missions.GOLD])
		if g.flu: marks.append_array(g.flu.marks())
		for m in marks: # jobs too far away to show sit on the rim
			var p: Vector2 = to.call(m[0]) - c
			p = c + p.limit_length(R - 2)
			draw_.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)]), m[1])
	var me_: Vector2 = to.call(pl.global_position)
	var tri := PackedVector2Array()
	for v in [Vector2(0, -7), Vector2(5, 6), Vector2(-5, 6)]: tri.append(me_ + (v * (1.4 if wide else 1.0)).rotated(rot - pl.yaw))
	draw_.draw_colored_polygon(tri, LIME)
# ---------- pages ----------
func stops() -> Array: return page.find_children("*", "Control", true, false).filter(func(c): return (c is Button and not c.disabled and c != nose or c is HSlider) and not gone(c))
func gone(c: Node) -> bool:
	while c != page and c:
		if c.is_queued_for_deletion(): return true
		c = c.get_parent()
	return false
func refocus(i: int) -> void: # -1 is the main button, or the first
	var l := stops()
	if l.is_empty(): return
	if i < 0:
		i = 0
		for k in l.size(): if l[k].has_meta("main"): i = k
	l[clampi(i, 0, l.size() - 1)].grab_focus()
func wipe_page() -> void:
	var f := get_viewport().gui_get_focus_owner()
	var at := stops().find(f) if f and (shop or keep) else -1
	page_t = Time.get_ticks_msec()
	back = Callable()
	shop = false
	keep = false
	foot = null
	for c in page.get_children(): c.queue_free()
	if Pad.me.on: refocus.call_deferred(at)
func show_play() -> void: wipe_page()
func shade(a := .62) -> void:
	var r := ColorRect.new()
	r.color = Color(.01, .02, .025, a)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(r)
func column(x: float, y: float, w: float, gap := 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.anchor_left = x
	v.anchor_right = x
	v.anchor_top = y
	v.anchor_bottom = y
	v.offset_right = w
	v.add_theme_constant_override("separation", gap)
	page.add_child(v)
	return v
func label(to: Node, s: String, size: int, c := INK, heavy := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if heavy: l.add_theme_font_override("font", bold)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(l)
	return l
static func boxy(bg: Color, edge: Color, w := 1, pad := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(w)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(pad)
	return s
func button(to: Node, s: String, f: Callable, main := false) -> Button:
	var b := Button.new()
	b.text = s
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", bold)
	b.add_theme_font_size_override("font_size", 24 if main else 20)
	var on := LIME if main else Color(.10, .15, .16, .85)
	b.add_theme_stylebox_override("normal", boxy(on, LIME if main else Color(.4, .5, .5, .5), 1, 12))
	b.add_theme_stylebox_override("hover", boxy(on.lightened(.18), INK, 1, 12))
	b.add_theme_stylebox_override("pressed", boxy(on.darkened(.2), INK, 1, 12))
	b.add_theme_stylebox_override("focus", boxy(Color(0, 0, 0, 0), INK, 5, 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(c, Color(.02, .08, .04) if main else INK)
	if main: b.set_meta("main", true)
	b.pressed.connect(func():
		Sfx.play("tick", -8)
		f.call())
	to.add_child(b)
	return b
func show_title() -> void:
	wipe_page()
	var v := column(.07, .20, 430, 12)
	label(v, "Last Orbit", 84, INK, true)
	label(v, "The greys took the station. You are the last one aboard with a gun.", 22, DIM)
	v.add_child(HSeparator.new())
	button(v, "Start a run", Game.me.begin, true)
	button(v, "More ways to play", show_modes)
	button(v, "Workshop   (%d salvage)" % Game.me.meta.salvage, show_shop)
	button(v, "Settings", show_options.bind("title"))
	button(v, "Quit", func(): get_tree().quit())
	if Game.me.meta.runs > 0: label(v, "Best: deck %d of %d,  round %d     Wins: %d" % [Game.me.meta.best, Game.DECKS, Game.me.meta.rounds, Game.me.meta.wins], 18, DIM)
	nose = Button.new() # nothing to see here
	nose.flat = true
	nose.focus_mode = Control.FOCUS_NONE
	nose.size = Vector2(54, 54)
	for k in ["normal", "hover", "pressed"]: nose.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	nose.pressed.connect(Game.me.boop)
	page.add_child(nose)
	var h := column(.07, 1, 1340)
	h.offset_top = -62
	foot = label(h, "", 17, DIM)
var nose: Button
func show_modes() -> void:
	wipe_page()
	shade(.74)
	back = show_title
	label(column(.07, .06, 900), "More ways to play", 52, INK, true)
	var gr := GridContainer.new()
	gr.columns = 3
	gr.anchor_left = .07
	gr.anchor_right = .07
	gr.anchor_top = .20
	gr.anchor_bottom = .20
	gr.add_theme_constant_override("h_separation", 22)
	gr.add_theme_constant_override("v_separation", 22)
	page.add_child(gr)
	var tint_ := [LIME, RED, Color(1, .62, .25), Color(1, .35, .45), Color(.55, .78, 1), Color(.76, .62, 1)]
	for i in Modes.ALL.size():
		var k: String = Modes.ALL.keys()[i]
		var c: Color = tint_[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(430, 236)
		b.add_theme_stylebox_override("normal", boxy(Color(.05, .08, .09, .94), Color(c, .55), 2, 22))
		b.add_theme_stylebox_override("hover", boxy(Color(.09, .14, .15, .98), c, 3, 22))
		b.add_theme_stylebox_override("pressed", boxy(Color(.12, .19, .20, 1), INK, 3, 22))
		b.add_theme_stylebox_override("focus", boxy(Color(0, 0, 0, 0), INK, 5, 22))
		b.pressed.connect(func():
			Sfx.play("tick", -8)
			Game.me.begin(k))
		if i == 0: b.set_meta("main", true)
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		for m in ["left", "right", "top", "bottom"]: v.set("offset_" + m, 24 if m in ["left", "top"] else -24)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 12)
		b.add_child(v)
		label(v, Modes.ALL[k][0], 32, c, true)
		label(v, Modes.ALL[k][1], 20, INK)
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sp)
		var best := Modes.record(k)
		if best: label(v, best, 18, DIM)
		gr.add_child(b)
	button(column(.07, .84, 220), "Back", show_title)
func show_cure() -> void:
	wipe_page()
	shade(.74)
	back = show_title
	var v := column(.07, .16, 640, 14)
	label(v, "The Cure", 72, Color(1, .75, .35), true)
	label(v, "You have the flu. The station's medical logs say someone up here was close to ending it, for good.", 24, INK)
	label(v, "Find three ingredients, cook them in the big pot, and try the result on influenza itself.", 24, INK)
	label(v, "You will sneeze. It ruins your aim. It is also quite dangerous to stand in front of.", 24, DIM)
	if Game.me.meta.records.has("cure"): label(v, "Cured in %s. You can always cure it again." % clock_(Game.me.meta.records.cure), 20, LIME)
	v.add_child(HSeparator.new())
	button(v, "Start sneezing", Game.me.begin.bind("cure"), true)
	button(v, "Back to bed", show_title)
func show_shop() -> void:
	Shop.note = ""
	Shop.show(self)
func show_options(from: String) -> void:
	wipe_page()
	shade(.72)
	var leave := func():
		Game.me.save()
		if from == "title": show_title()
		else: show_pause()
	back = leave
	label(column(.07, .06, 480), "Settings", 52, INK, true)
	var l := column(.07, .18, 480, 8)
	var r := column(.45, .18, 480, 8)
	label(l, "General", 24, LIME, true)
	label(r, "Controller", 24, LIME, true)
	for s in [["Mouse speed", "sens", .2, 3.0, l], ["Field of view", "fov", 65.0, 100.0, l], ["Sound volume", "sfx", 0.0, 1.0, l], ["Music volume", "music", 0.0, 1.0, l], ["3D resolution (lower is faster)", "res", .5, 1.0, l], ["Stick speed", "stick", .3, 2.5, r], ["Aim assist", "assist", 0.0, 1.0, r], ["Rumble", "rumble", 0.0, 1.5, r], ["Gyro aiming while LT is held", "gyro", 0.0, 4.0, r]]:
		var t := label(s[4], "", 20)
		var h := HSlider.new()
		h.min_value = s[2]
		h.max_value = s[3]
		h.step = .05 if s[1] != "fov" else 1.0
		h.value = Game.me.opt[s[1]]
		h.custom_minimum_size = Vector2(440, 28)
		var show_ := func(x): t.text = "%s   %s" % [s[0], "off" if x <= 0 else (str(int(x)) if s[1] == "fov" else "%d%%" % roundi(x * 100))]
		show_.call(h.value)
		h.focus_entered.connect(func(): t.add_theme_color_override("font_color", LIME))
		h.focus_exited.connect(func(): t.add_theme_color_override("font_color", INK))
		h.value_changed.connect(func(x):
			Game.me.opt[s[1]] = x
			show_.call(x)
			if s[1] == "rumble": Pad.rumble(.4, .6, .15)
			Game.me.volumes())
		s[4].add_child(h)
	var f := button(r, "Stick up and down: %s" % ("flipped" if Game.me.opt.flip > .5 else "normal"), func(): pass)
	f.pressed.connect(func():
		Game.me.opt.flip = 1.0 - Game.me.opt.flip
		f.text = "Stick up and down: %s" % ("flipped" if Game.me.opt.flip > .5 else "normal"))
	var pads := Input.get_connected_joypads()
	label(r, "Connected: %s" % Input.get_joy_name(pads[0]) if pads else "No controller found. For a Steam Controller, add this game to Steam and start it from there.", 17, DIM)
	button(l, "Back", leave, true)
func show_pause() -> void:
	wipe_page()
	shade()
	var v := column(.07, .18, 400, 12)
	back = Game.me.resume
	label(v, "Paused", 60, INK, true)
	button(v, "Resume", Game.me.resume, true)
	var sk := Game.me.horde.skills
	button(v, "Skill trees   (%d point%s)" % [sk.points, "" if sk.points == 1 else "s"], Game.me.open_skills)
	button(v, "Settings", show_options.bind("pause"))
	button(v, "Give up this run", func():
		Game.me.bank()
		Game.me.title())
	var r := column(.52, .18, 560, 6)
	label(r, "This run's upgrades", 26, INK, true)
	if Game.me.have.is_empty(): label(r, "None yet. Clear a room to earn one.", 20, DIM)
	for k in Game.me.have: label(r, "%s%s   %s" % [Upgrades.ALL[k][0], " x%d" % Game.me.have[k] if Game.me.have[k] > 1 else "", Upgrades.ALL[k][1]], 18, Upgrades.TINT[Upgrades.ALL[k][2]])
	if sk.have: label(r, "Skills: %s" % ", ".join(sk.have.keys().map(func(k): return Skills.all()[k][0])), 18, Color(.80, .68, 1))
	var run: Array = Game.me.active.map(func(k): return Shop.CONTRACTS[k][0] if Shop.CONTRACTS.has(k) else Shop.SUPPLIES[k][0])
	if run: label(r, "From the Workshop: %s" % ", ".join(run), 18, Color(1, .82, .35))
	if Game.me.pay_rate > 1: label(r, "Salvage x%.2f" % Game.me.pay_rate, 18, Color(1, .82, .35))
func show_cards(l: Array, rerolls: int) -> void:
	wipe_page()
	shade(.68)
	var t := column(.5, .13, 0)
	t.offset_left = -400
	t.offset_right = 400
	label(t, "Choose an upgrade", 46, INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -500
	row.offset_right = 500
	row.offset_top = -150
	row.offset_bottom = 170
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	page.add_child(row)
	for i in l.size():
		var u: Array = Upgrades.ALL[l[i]]
		var c: Color = Upgrades.TINT[u[2]]
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 320)
		b.add_theme_stylebox_override("normal", boxy(Color(.05, .08, .09, .94), Color(c, .6), 2, 22))
		b.add_theme_stylebox_override("hover", boxy(Color(.09, .14, .15, .98), c, 3, 22))
		b.add_theme_stylebox_override("pressed", boxy(Color(.12, .19, .20, 1), INK, 3, 22))
		b.add_theme_stylebox_override("focus", boxy(Color(0, 0, 0, 0), INK, 5, 22))
		b.pressed.connect(func(): Game.me.take(l[i]))
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		for m in ["left", "right", "top", "bottom"]: v.set("offset_" + m, 24 if m in ["left", "top"] else -24)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 14)
		b.add_child(v)
		label(v, Upgrades.TIER[u[2]], 18, c)
		label(v, u[0], 32, INK, true)
		label(v, u[1], 22, DIM.lightened(.2))
		var n: int = Game.me.have.get(l[i], 0)
		if n: label(v, "You have %d" % n, 18, c)
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sp)
		label(v, str(i + 1) if not Pad.me.on else "", 24, c, true)
		row.add_child(b)
	if rerolls > 0:
		var f := column(.5, .82, 0)
		f.offset_left = -120
		f.offset_right = 120
		button(f, "%sReroll   (%d left)" % [Pad.glyph("", "Y   "), rerolls], Game.me.reroll)
func show_end(won: bool) -> void:
	wipe_page()
	shade(.72)
	var g := Game.me
	var v := column(.07, .16, 520, 10)
	var words := Modes.ending(g, won)
	label(v, words[0], 64, LIME if won else RED, true)
	label(v, words[1], 22, DIM)
	v.add_child(HSeparator.new())
	for s in [["Greys killed", str(g.stats.kills)], ["Headshot kills", str(g.stats.heads)], ["Rooms opened" if g.outbreak else "Rooms cleared", str(g.stats.rooms)], ["Crew saved", str(g.stats.saved)], ["Jobs done", str(g.stats.jobs)], ["Points earned", str(g.horde.earned)], ["Skill level", str(g.horde.skills.level)], ["Time", "%d:%02d" % [int(g.stats.time) / 60, int(g.stats.time) % 60]], ["Salvage recovered", "+%d" % g.stats.salvage]]:
		var h := HBoxContainer.new()
		v.add_child(h)
		label(h, s[0], 22, DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var q := label(h, s[1], 24, INK, true)
		q.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(HSeparator.new())
	button(v, "Run again", func():
		get_tree().paused = false
		g.begin(g.mode), true)
	button(v, "Main menu", g.title)
