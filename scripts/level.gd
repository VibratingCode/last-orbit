class_name Level extends Node3D
## One random station deck: rooms on a grid, joined by corridors, dressed and lit.
const T := 4.0
const H := 4.0
const THEMES := [
	{name = "Habitat Ring", hull = Color(.62, .65, .67), trim = Color(.16, .18, .20), glow = Color(.55, .82, 1.0), lamp = Color(.86, .93, 1.0), accent = Color(.12, .28, .52)},
	{name = "Engineering", hull = Color(.44, .42, .40), trim = Color(.12, .11, .10), glow = Color(1.0, .60, .18), lamp = Color(1.0, .84, .64), accent = Color(.62, .27, .05)},
	{name = "Hydroponics", hull = Color(.50, .56, .50), trim = Color(.10, .14, .12), glow = Color(.45, 1.0, .50), lamp = Color(.86, 1.0, .84), accent = Color(.10, .36, .16)},
	{name = "Quarantine", hull = Color(.42, .40, .48), trim = Color(.10, .09, .13), glow = Color(.78, .42, 1.0), lamp = Color(.90, .82, 1.0), accent = Color(.30, .12, .46)},
	{name = "The Mothership", hull = Color(.24, .27, .27), trim = Color(.07, .08, .08), glow = Color(.32, 1.0, .46), lamp = Color(.74, 1.0, .82), accent = Color(.34, .13, .05)}]
class Room:
	var id := 0
	var cell := Vector2i()
	var rect := Rect2i()
	var type := "fight"
	var links: Array[int] = []
	var doors: Array = []
	var depth := 0
	var state := 0 # 0 unseen, 1 fighting, 2 clear
	var barriers: Array = []
	var center := Vector3()
	var cover: Array[Vector3] = []
var pitch := 7 # tiles from one room to the next
var big := false
var plan := {}
var strips: Array = [] # [tiles, room id] for the map: one block a room, one a corridor
var rooms: Array[Room] = []
var floors := {} # tile -> room id, or -1 for a corridor
var nav := AStarGrid2D.new()
var theme: Dictionary
var rng := RandomNumberGenerator.new()
var mats := {}
var props: Array[Transform3D] = []
var cover: Array[Vector3] = []
var body := StaticBody3D.new()
## Painted metal. Every face is flat, so each one takes its grime from straight ahead instead of blending three directions.
static func hull_mat(c: Color, rough: float, metal: float, sc := .5) -> ShaderMaterial:
	var key := "hull%s%.3f%.3f%.3f" % [c.to_html(), rough, metal, sc]
	if Fx.cache.has(key): return Fx.cache[key]
	if not Fx.cache.has("grime"):
		for k in ["grime", "bump"]:
			var n := FastNoiseLite.new()
			n.frequency = .006 if k == "grime" else .05
			n.fractal_octaves = 5
			var t := NoiseTexture2D.new()
			t.width = 512
			t.height = 512
			t.seamless = true
			t.generate_mipmaps = true
			t.noise = n
			if k == "bump":
				t.as_normal_map = true
				t.bump_strength = 1.2
			else:
				var g := Gradient.new()
				g.colors = PackedColorArray([Color(.80, .80, .81), Color(1, 1, 1)])
				t.color_ramp = g
			Fx.cache[k] = t
	if not Fx.cache.has("hull"):
		var sh := Shader.new()
		sh.code = "shader_type spatial;uniform vec3 tint;uniform float rough;uniform float metal;uniform float sc;uniform sampler2D grime:source_color,filter_linear_mipmap,repeat_enable;uniform sampler2D bump:hint_normal,filter_linear_mipmap,repeat_enable;void vertex(){mat3 mn=mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz));vec3 n=mn*NORMAL,a=abs(n);vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz*sc*vec3(1.,-1.,1.);vec3 t,b;if(a.y>=a.x&&a.y>=a.z){UV=p.xz;t=vec3(1.,0.,0.);b=vec3(0.,0.,-1.);}else if(a.x>a.z){UV=p.zy*vec2(-1.,1.);t=vec3(0.,0.,-1.);b=vec3(0.,1.,0.);}else{UV=p.xy;t=vec3(1.,0.,0.);b=vec3(0.,1.,0.);}TANGENT=t*mn;BINORMAL=b*mn;}void fragment(){vec3 g=texture(grime,UV).rgb;ALBEDO=tint*g;ROUGHNESS=rough*pow(g.r,.4545);METALLIC=metal;NORMAL_MAP=texture(bump,UV).rgb;NORMAL_MAP_DEPTH=.22;}"
		Fx.cache["hull"] = sh
	var m := ShaderMaterial.new()
	m.shader = Fx.cache["hull"]
	var lin := c.srgb_to_linear()
	for k in [["tint", Vector3(lin.r, lin.g, lin.b)], ["rough", rough], ["metal", metal], ["sc", sc], ["grime", Fx.cache["grime"]], ["bump", Fx.cache["bump"]]]: m.set_shader_parameter(k[0], k[1])
	Fx.cache[key] = m
	return m
## what: {} for the small title deck, or {n = rooms, cells = captives, quiet = empty rooms, elites, lab, boss}
func build(deck: int, seed_: int, what := {}) -> void:
	plan = what
	big = not what.is_empty()
	if big: pitch = 9
	rng.seed = seed_
	theme = THEMES[mini(deck, 4)]
	mats = {hull = hull_mat(theme.hull, .55, .35), trim = hull_mat(theme.trim, .5, .7), floor = hull_mat(theme.hull * .42, .42, .55, .35), accent = hull_mat(theme.accent, .45, .3), glow = Fx.glow_mat(theme.glow, 2.4), lamp = Fx.glow_mat(theme.lamp, 3.0)}
	_layout(what.get("n", 7 + mini(deck, 3)))
	_shell()
	for r in rooms: _dress(r)
	_lights()
	add_child(body) # last, so its hundred shapes go in at once
	_nav()
# ---------- plan ----------
func _layout(n: int) -> void:
	var taken := {Vector2i.ZERO: 0}
	var cells: Array[Vector2i] = [Vector2i.ZERO]
	var dirs := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
	var edges := []
	while cells.size() < n:
		var from: Vector2i = cells[cells.size() - 1] if rng.randf() < .55 else cells[rng.randi() % cells.size()]
		var c: Vector2i = from + dirs[rng.randi() % 4]
		if taken.has(c) or absi(c.x) > (3 if big else 2) or absi(c.y) > (3 if big else 2): continue
		taken[c] = cells.size()
		cells.append(c)
		edges.append([taken[from], taken[c]])
	for c in cells: # a loop or two, so there is more than one way round
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			if taken.has(c + d) and rng.randf() < .28 and not edges.has([taken[c], taken[c + d]]) and not edges.has([taken[c + d], taken[c]]): edges.append([taken[c], taken[c + d]])
	for i in cells.size():
		var r := Room.new()
		r.id = i
		r.cell = cells[i]
		var mid := cells[i] * pitch
		var a := Vector2i(rng.randi_range(1, 2), rng.randi_range(1, 2))
		var b := Vector2i(rng.randi_range(1, 2), rng.randi_range(1, 2))
		if big:
			a = Vector2i(rng.randi_range(1, 3), rng.randi_range(1, 3))
			b = Vector2i(rng.randi_range(1, 3), rng.randi_range(1, 3))
		if i == 0:
			a = Vector2i.ONE
			b = Vector2i.ONE
		r.rect = Rect2i(mid - a, a + b + Vector2i.ONE)
		rooms.append(r)
	for e in edges:
		rooms[e[0]].links.append(e[1])
		rooms[e[1]].links.append(e[0])
	var q := [0]
	var seen := {0: true}
	while q:
		var i: int = q.pop_front()
		for j in rooms[i].links:
			if not seen.has(j):
				seen[j] = true
				rooms[j].depth = rooms[i].depth + 1
				q.append(j)
	var order := range(1, n)
	order.sort_custom(func(x, y): return rooms[x].depth * 10 - rooms[x].links.size() > rooms[y].depth * 10 - rooms[y].links.size())
	rooms[0].type = "start"
	rooms[0].state = 2
	rooms[order[0]].type = "boss"
	var b := rooms[order[0]]
	b.rect = Rect2i(b.cell * pitch - Vector2i(2, 2), Vector2i(5, 5))
	if big: b.rect = Rect2i(b.cell * pitch - Vector2i(3, 3), Vector2i(7, 7))
	var rest := order.slice(1)
	rest.sort_custom(func(x, y): return rooms[x].links.size() < rooms[y].links.size())
	if big:
		var jobs := ["armory", "medbay"]
		for i in plan.get("cells", 0): jobs.append("cell")
		if plan.get("lab", false): jobs.append("lab")
		for i in mini(jobs.size(), rest.size()): rooms[rest[i]].type = jobs[i]
		var other := rest.slice(jobs.size())
		for i in mini(plan.get("elites", 0), other.size()): rooms[other.pop_back()].type = "elite"
		for i in mini(plan.get("quiet", 0), other.size()): rooms[other.pop_at(rng.randi() % other.size())].type = "quiet"
	else:
		rooms[rest[0]].type = "armory"
		if rest.size() > 3: rooms[rest[1]].type = "medbay"
		if rest.size() > 4: rooms[rest[rest.size() - 1]].type = "elite"
	for r in rooms:
		r.center = Vector3(r.cell.x * pitch + .5, 0, r.cell.y * pitch + .5) * T
		for x in range(r.rect.position.x, r.rect.end.x):
			for y in range(r.rect.position.y, r.rect.end.y): floors[Vector2i(x, y)] = r.id
		strips.append([r.rect, r.id])
	for e in edges:
		var p: Vector2i = rooms[e[0]].cell * pitch
		var z: Vector2i = rooms[e[1]].cell * pitch
		var d := (z - p).sign()
		var hall := Rect2i()
		while p != z:
			var w := p + d
			if not floors.has(w):
				floors[w] = -1
				hall = Rect2i(w, Vector2i.ONE) if not hall.has_area() else hall.merge(Rect2i(w, Vector2i.ONE))
			for s in [[p, w, d], [w, p, -d]]:
				if floors.get(s[0], -1) >= 0 and floors[s[1]] == -1: rooms[floors[s[0]]].doors.append([s[0], s[2]])
			p = w
		if hall.has_area(): strips.append([hall, -1])
func room_at(p: Vector3) -> Room:
	var t := Vector2i(floori(p.x / T), floori(p.z / T))
	var i: int = floors.get(t, -1)
	return rooms[i] if i >= 0 else null
# ---------- building ----------
static func bx(size: Vector3, pos: Vector3, bevel := .03) -> Array:
	return [size, pos, bevel]
static var shapes := {} # shape -> its surfaces, and shape + paint -> the finished mesh
static func forge(parts: Dictionary, m: Dictionary) -> ArrayMesh:
	var shape := parts.hash()
	var whole := [shape]
	for k in parts: whole.append(m[k].get_instance_id())
	if shapes.has(whole): return shapes[whole]
	if not shapes.has(shape): shapes[shape] = _cut(parts)
	var out := ArrayMesh.new()
	for k in parts:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, shapes[shape][k])
		out.surface_set_material(out.get_surface_count() - 1, m[k])
	shapes[whole] = out
	return out
static func _cut(parts: Dictionary) -> Dictionary:
	var out := {}
	for k in parts:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p in parts[k]:
			var z: Vector3 = p[0] / 2
			var b: float = minf(p[2], minf(z.x, minf(z.y, z.z)) * .8)
			var i := z - Vector3.ONE * b
			var vs := func(a: Vector3): return p[1] + a
			for ax in 3: # six faces, twelve bevels, eight corners
				var u := (ax + 1) % 3
				var v := (ax + 2) % 3
				for sg in [-1.0, 1.0]:
					var q := []
					for c in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
						var w := Vector3()
						w[ax] = z[ax] * sg
						w[u] = i[u] * c[0]
						w[v] = i[v] * c[1]
						q.append(vs.call(w))
					var n := Vector3()
					n[ax] = sg
					_quad(s, q, n)
					for s2 in [-1.0, 1.0]:
						var e := []
						for c in [[0, -1], [0, 1], [1, 1], [1, -1]]:
							var w := Vector3()
							w[ax] = (z[ax] if c[0] == 0 else i[ax]) * sg
							w[u] = (i[u] if c[0] == 0 else z[u]) * s2
							w[v] = i[v] * c[1]
							e.append(vs.call(w))
						var n2 := Vector3()
						n2[ax] = sg
						n2[u] = s2
						_quad(s, e, n2.normalized())
		s.index()
		out[k] = s.commit_to_arrays()
	return out
static func _quad(s: SurfaceTool, q: Array, n: Vector3) -> void:
	var flip: bool = (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0
	for i in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		s.set_normal(n)
		s.add_vertex(q[i])
func many(mesh: Mesh, at: Array, shadow := true) -> void:
	if at.is_empty(): return
	if big and at.size() > 12:
		var blocks := {}
		for x in at:
			var k := Vector2i(floori(x.origin.x / (pitch * T) + .5), floori(x.origin.z / (pitch * T) + .5))
			if not blocks.has(k): blocks[k] = []
			blocks[k].append(x)
		for k in blocks: _many(mesh, blocks[k], shadow)
	else: _many(mesh, at, shadow)
func _many(mesh: Mesh, at: Array, shadow: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i])
	var o := MultiMeshInstance3D.new()
	o.multimesh = mm
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
func solid(size: Vector3, x: Transform3D) -> void:
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	c.transform = x
	body.add_child(c)
func _shell() -> void:
	# faces point along +Z from the wall into the room; origin at the foot of the tile's edge
	var wall_a := forge({hull = [bx(Vector3(3.9, 1.5, .12), Vector3(0, 1.15, .06), .05), bx(Vector3(1.88, 1.35, .10), Vector3(-.98, 2.65, .06), .05), bx(Vector3(1.88, 1.35, .10), Vector3(.98, 2.65, .06), .05)],
		trim = [bx(Vector3(4, 4, .06), Vector3(0, 2, .0), .01), bx(Vector3(4, .34, .22), Vector3(0, .17, .1), .05), bx(Vector3(4, .30, .34), Vector3(0, 3.72, .16), .06), bx(Vector3(.16, 3.9, .26), Vector3(-1.96, 2, .1), .04), bx(Vector3(4, .08, .16), Vector3(0, 1.94, .08), .02)] + range(8).map(func(i): return bx(Vector3(.05, .05, .03), Vector3(-1.75 + (i % 4) * 1.166, .5 if i < 4 else 1.8, .125), .01)),
		accent = [bx(Vector3(3.9, .12, .015), Vector3(0, 1.62, .125), .005)], glow = [bx(Vector3(3.7, .035, .02), Vector3(0, 3.53, .30), .005), bx(Vector3(3.7, .025, .02), Vector3(0, .38, .16), .005)]}, mats)
	var ribs := range(7).map(func(i): return bx(Vector3(.09, 1.25, .10), Vector3(-1.05 + i * .35, 2.68, .10), .03))
	var wall_b := forge({hull = [bx(Vector3(3.9, 1.5, .12), Vector3(0, 1.15, .06), .05), bx(Vector3(.9, 1.35, .10), Vector3(-1.48, 2.65, .06), .05), bx(Vector3(.9, 1.35, .10), Vector3(1.48, 2.65, .06), .05)],
		trim = [bx(Vector3(4, 4, .06), Vector3(0, 2, .0), .01), bx(Vector3(4, .34, .22), Vector3(0, .17, .1), .05), bx(Vector3(4, .30, .34), Vector3(0, 3.72, .16), .06), bx(Vector3(.16, 3.9, .26), Vector3(-1.96, 2, .1), .04), bx(Vector3(1.3, .7, .10), Vector3(-.6, 1.15, .13), .04), bx(Vector3(.10, 3.5, .10), Vector3(1.55, 2, .20), .045), bx(Vector3(.10, 3.5, .10), Vector3(1.72, 2, .20), .045)] + ribs,
		accent = [bx(Vector3(.5, .7, .06), Vector3(.95, 1.15, .13), .03)], glow = [bx(Vector3(3.7, .035, .02), Vector3(0, 3.53, .30), .005), bx(Vector3(.05, .5, .02), Vector3(.02, 1.15, .185), .005), bx(Vector3(.22, .05, .02), Vector3(.95, 1.38, .165), .005)]}, mats)
	if not Fx.cache.has("pane"): Fx.cache["pane"] = StandardMaterial3D.new()
	var glass: StandardMaterial3D = Fx.cache["pane"]
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(.5, .7, .8, .07)
	glass.roughness = .04
	glass.metallic_specular = .9
	var wm := mats.duplicate()
	wm.glass = glass
	var window := forge({hull = [bx(Vector3(3.9, .85, .24), Vector3(0, .78, .06), .06), bx(Vector3(3.9, .42, .24), Vector3(0, 3.36, .06), .06)], trim = [bx(Vector3(4, .34, .3), Vector3(0, .17, .1), .05), bx(Vector3(4, .30, .40), Vector3(0, 3.72, .16), .06), bx(Vector3(.28, 3.9, .34), Vector3(-1.9, 2, .06), .06), bx(Vector3(.28, 3.9, .34), Vector3(1.9, 2, .06), .06), bx(Vector3(.10, 2, .20), Vector3(0, 2.2, .02), .03)], glow = [bx(Vector3(3.4, .03, .02), Vector3(0, 1.16, .19), .005)], glass = [bx(Vector3(3.6, 2, .03), Vector3(0, 2.2, .0), .005)]}, wm)
	var fl := forge({floor = [bx(Vector3(1.93, .1, 1.93), Vector3(-.985, -.05, -.985), .025), bx(Vector3(1.93, .1, 1.93), Vector3(.985, -.05, -.985), .025), bx(Vector3(1.93, .1, 1.93), Vector3(-.985, -.05, .985), .025), bx(Vector3(1.93, .1, 1.93), Vector3(.985, -.05, .985), .025)], trim = [bx(Vector3(4, .06, 4), Vector3(0, -.10, 0), .005)]}, mats)
	var ce := forge({trim = [bx(Vector3(4, .1, 4), Vector3(0, 4.05, 0), .01), bx(Vector3(4, .22, .3), Vector3(0, 3.9, 0), .05), bx(Vector3(.2, .16, 4), Vector3(1.2, 3.86, 0), .06), bx(Vector3(.12, .12, 4), Vector3(-1.3, 3.88, 0), .05), bx(Vector3(.12, .12, 4), Vector3(-1.48, 3.88, 0), .05)], hull = [bx(Vector3(1.7, .06, 1.7), Vector3(-.05, 3.98, 1), .02), bx(Vector3(1.7, .06, 1.7), Vector3(-.05, 3.98, -1), .02)]}, mats)
	var frame := forge({hull = [bx(Vector3(.72, 4, .7), Vector3(-1.66, 2, 0), .10), bx(Vector3(.72, 4, .7), Vector3(1.66, 2, 0), .10), bx(Vector3(2.7, .9, .7), Vector3(0, 3.55, 0), .10)], accent = [bx(Vector3(.10, 2.2, .74), Vector3(-1.62, 1.5, 0), .02), bx(Vector3(.10, 2.2, .74), Vector3(1.62, 1.5, 0), .02)], trim = [bx(Vector3(2.7, .06, .8), Vector3(0, .01, 0), .02)], glow = [bx(Vector3(.03, 2.9, .06), Vector3(-1.292, 1.55, 0), .005), bx(Vector3(.03, 2.9, .06), Vector3(1.292, 1.55, 0), .005), bx(Vector3(1.2, .06, .74), Vector3(0, 3.42, 0), .01)]}, mats)
	var A := []
	var B := []
	var W := []
	var F := []
	var C := []
	var D := []
	for t in floors:
		var m := Vector3(t.x + .5, 0, t.y + .5) * T
		F.append(Transform3D(Basis(), m))
		C.append(Transform3D(Basis(Vector3.UP, PI / 2 * float((t.x + t.y) % 2)), m))
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var o = floors.get(t + d)
			var dir := Vector3(d.x, 0, d.y)
			var x := Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), m + dir * T / 2)
			var open: bool = o != null and (o == floors[t] or (floors[t] >= 0 and rooms[floors[t]].doors.has([t, d])) or (o >= 0 and rooms[o].doors.has([t + d, -d])))
			if open: continue
			var clear := o == null
			for k in range(1, 4): clear = clear and not floors.has(t + d * k)
			var roll := rng.randf()
			if clear and floors[t] >= 0 and roll < .5: W.append(x)
			elif roll < .62: A.append(x)
			else: B.append(x)
			solid(Vector3(T, H, .4), x * Transform3D(Basis(), Vector3(0, H / 2, -.12)))
	for r in rooms:
		for d in r.doors:
			var dir := Vector3(d[1].x, 0, d[1].y)
			var x := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), Vector3(d[0].x + .5, 0, d[0].y + .5) * T + dir * T / 2)
			D.append(x)
			for s in [-1, 1]: solid(Vector3(.72, H, .7), x * Transform3D(Basis(), Vector3(1.66 * s, H / 2, 0)))
			solid(Vector3(2.7, .9, .7), x * Transform3D(Basis(), Vector3(0, 3.55, 0)))
			r.barriers.append(_barrier(x))
	many(wall_a, A)
	many(wall_b, B)
	many(window, W)
	many(fl, F, false)
	many(ce, C)
	many(frame, D)
	var e := Vector2(1e9, -1e9)
	for t in floors: e = Vector2(minf(e.x, minf(t.x, t.y)), maxf(e.y, maxf(t.x, t.y)))
	var span := (e.y - e.x + 4) * T
	for y in [-.25, H + .25]: solid(Vector3(span, .5, span), Transform3D(Basis(), Vector3((e.x + e.y + 1) / 2 * T, y, (e.x + e.y + 1) / 2 * T)))
func _barrier(x: Transform3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(2.7, 3.2, .3)
	c.shape = s
	c.position.y = 1.6
	c.disabled = true
	b.add_child(c)
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.62, 3.1)
	m.mesh = q
	m.position.y = 1.55
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not Fx.cache.has("barrier"):
		var sh := Shader.new()
		sh.code = "shader_type spatial;render_mode unshaded,blend_add,cull_disabled,shadows_disabled;instance uniform float on=0.;void fragment(){vec2 p=vec2(UV.x*7.,UV.y*8.);vec2 r=vec2(1.,1.732),h=r*.5;vec2 a=mod(p,r)-h,b=mod(p-h,r)-h;vec2 g=dot(a,a)<dot(b,b)?a:b;float e=max(abs(g.x),dot(abs(g),normalize(r)));float l=smoothstep(.42,.5,e);float w=.5+.5*sin(UV.y*22.-TIME*5.);float ed=smoothstep(.42,.5,max(abs(UV.x-.5),abs(UV.y-.5)));ALBEDO=vec3(1.,.22,.12)*(l*.9+.10+ed*1.6+w*.10)*step(1.-UV.y,on);ALPHA=on;}"
		var sm := ShaderMaterial.new()
		sm.shader = sh
		Fx.cache["barrier"] = sm
	m.material_override = Fx.cache["barrier"]
	b.add_child(m)
	b.transform = x
	b.visible = false
	add_child(b)
	return b
## Free stretches of solid wall: +Z faces into the room, origin at the foot of the wall.
func wall_spots(r: Room) -> Array:
	var out := []
	for x in range(r.rect.position.x, r.rect.end.x):
		for y in range(r.rect.position.y, r.rect.end.y):
			var t := Vector2i(x, y)
			for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				if floors.has(t + d): continue
				var dir := Vector3(d.x, 0, d.y)
				var at := Vector3(x + .5, 0, y + .5) * T + dir * T / 2
				var ok := true
				for q in props:
					if Vector2(q.origin.x - at.x, q.origin.z - at.z).length() < 2.5: ok = false
				for k in r.doors: # leave the doorways clear
					if (Vector3(k[0].x + .5, 0, k[0].y + .5) * T + Vector3(k[1].x, 0, k[1].y) * T / 2).distance_to(at) < 2.5: ok = false
				if ok and walkable(at - dir * 1.6): out.append(Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), at))
	return out
func block(door: Array, shut: bool) -> void: # keep path-finding out of a sealed doorway
	var d: Vector2i = door[1]
	for k in [1, 2]: nav.set_point_solid(door[0] * 4 + (Vector2i(3 if d.x > 0 else 0, k) if d.x else Vector2i(k, 3 if d.y > 0 else 0)), shut)
func reach(a: Vector3, b: Vector3) -> bool:
	var p := path(a, b)
	return p.size() > 0 and p[p.size() - 1].distance_to(Vector2(b.x, b.z)) < 2.2
func unsolid(x: Transform3D) -> void: # take away a machine's collision
	for c in body.get_children(): if Vector2(c.position.x - x.origin.x, c.position.z - x.origin.z).length() < .7 and c.shape.size.y < 1: c.queue_free()
func lock(r: Room, shut: bool, quiet := false) -> void:
	for b in r.barriers:
		b.get_child(0).set_deferred("disabled", not shut)
		b.visible = true
		var m: MeshInstance3D = b.get_child(1)
		var tw: Tween = b.create_tween()
		tw.tween_method(func(v): m.set_instance_shader_parameter("on", v), 0.0 if shut else 1.0, 1.0 if shut else 0.0, .35)
		if not shut: tw.tween_callback(b.hide)
	if r.barriers and not quiet: Sfx.play("barrier" if shut else "open", -4)
# ---------- furniture ----------
var kit := {}
func _dress(r: Room) -> void:
	if kit.is_empty(): kit = {
		crate = [forge({hull = [bx(Vector3(1.1, 1.0, 1.1), Vector3(0, .52, 0), .07)], trim = [bx(Vector3(1.16, .12, 1.16), Vector3(0, .08, 0), .03), bx(Vector3(1.16, .12, 1.16), Vector3(0, .98, 0), .03), bx(Vector3(.14, 1, 1.15), Vector3(-.4, .52, 0), .03), bx(Vector3(.14, 1, 1.15), Vector3(.4, .52, 0), .03)], accent = [bx(Vector3(.5, .3, 1.13), Vector3(0, .55, 0), .02)], glow = [bx(Vector3(.12, .04, 1.155), Vector3(0, .78, 0), .005)]}, mats), Vector3(1.16, 1.06, 1.16)],
		stack = [forge({hull = [bx(Vector3(1.1, 1.0, 1.1), Vector3(0, .52, 0), .07), bx(Vector3(.9, .8, .9), Vector3(.06, 1.46, .04), .07)], trim = [bx(Vector3(1.16, .12, 1.16), Vector3(0, .98, 0), .03), bx(Vector3(.96, .1, .96), Vector3(.06, 1.82, .04), .03), bx(Vector3(1.16, .12, 1.16), Vector3(0, .08, 0), .03)], accent = [bx(Vector3(.93, .2, .5), Vector3(.06, 1.45, .04), .02)]}, mats), Vector3(1.16, 1.88, 1.16)],
		pillar = [forge({hull = [bx(Vector3(.9, 4, .9), Vector3(0, 2, 0), .16)], trim = [bx(Vector3(1.2, .4, 1.2), Vector3(0, .2, 0), .10), bx(Vector3(1.2, .4, 1.2), Vector3(0, 3.8, 0), .10)], glow = [bx(Vector3(.06, 2.6, .93), Vector3(0, 2, 0), .005), bx(Vector3(.93, 2.6, .06), Vector3(0, 2, 0), .005)]}, mats), Vector3(1.1, 4, 1.1)],
		half = [forge({hull = [bx(Vector3(2.6, .95, .42), Vector3(0, .52, 0), .08)], trim = [bx(Vector3(2.7, .14, .54), Vector3(0, 1.03, 0), .04), bx(Vector3(2.7, .16, .56), Vector3(0, .08, 0), .04)], accent = [bx(Vector3(1.4, .16, .44), Vector3(0, .62, 0), .01)], glow = [bx(Vector3(2.3, .03, .45), Vector3(0, .84, 0), .005)]}, mats), Vector3(2.7, 1.1, .54)],
		console = [forge({hull = [bx(Vector3(1.9, .8, .8), Vector3(0, .4, 0), .08)], trim = [bx(Vector3(2.0, .10, .95), Vector3(0, .86, .03), .03), bx(Vector3(1.8, .72, .10), Vector3(0, 1.34, -.32), .03)], glow = [bx(Vector3(.52, .5, .012), Vector3(-.56, 1.36, -.262), .003), bx(Vector3(.52, .5, .012), Vector3(.0, 1.36, -.262), .003), bx(Vector3(.52, .5, .012), Vector3(.56, 1.36, -.262), .003), bx(Vector3(1.4, .012, .3), Vector3(0, .915, .12), .003)]}, mats), Vector3(2.0, 1.7, .95)],
		tank = [forge({trim = [bx(Vector3(1.3, .5, 1.3), Vector3(0, .25, 0), .12), bx(Vector3(1.3, .5, 1.3), Vector3(0, 2.65, 0), .12), bx(Vector3(.1, 2, .1), Vector3(-.55, 1.45, -.55), .03), bx(Vector3(.1, 2, .1), Vector3(.55, 1.45, -.55), .03), bx(Vector3(.1, 2, .1), Vector3(-.55, 1.45, .55), .03), bx(Vector3(.1, 2, .1), Vector3(.55, 1.45, .55), .03)], glow = [bx(Vector3(.7, 1.9, .7), Vector3(0, 1.45, 0), .2)]}, mats), Vector3(1.3, 2.9, 1.3)]}
	var put := {}
	var sets: Array = [[["crate", -2.6, -2.6], ["crate", -3.9, -2.9], ["stack", -3.1, -3.9]], [["pillar", -3, -3]], [["half", -3.4, -2.6], ["crate", -4.6, -3.6]], [["console", -3.6, -3.4]], [["tank", -3.4, -3.4], ["half", -3.4, -5.4]], [["stack", -2.8, -4.4], ["crate", -4.3, -2.8]], [["half", -2.8, -2.8]]]
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			if r.type == "start" and rng.randf() < .5: continue
			var big := r.type == "boss"
			var s: Array = [["pillar", -4.4, -4.4], ["half", -6.4, -2.8]] if big else sets[rng.randi() % sets.size()]
			for p in s:
				var at := r.center + Vector3(p[1] * -sx + rng.randf_range(-.2, .2), 0, p[2] * -sz + rng.randf_range(-.2, .2))
				if room_at(at + Vector3(1.4 * sx, 0, 0)) != r or room_at(at + Vector3(0, 0, 1.4 * sz)) != r: continue
				var yaw := (PI / 2 * rng.randi_range(0, 3)) if p[0] != "crate" else rng.randf() * TAU
				if p[0] == "half" and big: yaw = PI / 2 * rng.randi_range(0, 1)
				_place(put, kit, p[0], at, yaw)
	var ang := PI / 2 * rng.randi_range(0, 3)
	for sx in [r.rect.position.x, r.rect.end.x - 1]: # low dressing in the far corners
		for sy in [r.rect.position.y, r.rect.end.y - 1]:
			if big or absi(sx - r.cell.x * pitch) < 2 or absi(sy - r.cell.y * pitch) < 2 or rng.randf() < .35: continue
			_place(put, kit, ["tank", "stack", "console", "crate"][rng.randi() % 4], Vector3(sx + .5, 0, sy + .5) * T, ang)
	if big:
		for x in range(r.rect.position.x, r.rect.end.x):
			for y in range(r.rect.position.y, r.rect.end.y):
				var dx := absi(x - r.cell.x * pitch)
				var dy := absi(y - r.cell.y * pitch)
				if dx == 0 or dy == 0 or maxi(dx, dy) < 2 or rng.randf() > (.44 if r.type != "boss" else .22): continue # the lanes to the doors stay open
				var k: String = ["tank", "stack", "console", "crate", "half", "half", "pillar", "crate"][rng.randi() % 8]
				_place(put, kit, k, Vector3(x + .5, 0, y + .5) * T + Vector3(rng.randf_range(-.6, .6), 0, rng.randf_range(-.6, .6)), PI / 2 * rng.randi_range(0, 3))
	for k in put: many(kit[k][0], put[k])
func _place(put: Dictionary, kit: Dictionary, k: String, at: Vector3, yaw: float) -> void:
	var x := Transform3D(Basis(Vector3.UP, yaw), at)
	if not put.has(k): put[k] = []
	put[k].append(x)
	var z: Vector3 = kit[k][1]
	solid(z, x * Transform3D(Basis(), Vector3(0, z.y / 2, 0)))
	props.append(x.scaled_local(z))
	for d in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]: cover.append(at + x.basis * (d * (Vector3(z.x, 0, z.z) / 2 + Vector3.ONE * .7)))
func _lights() -> void:
	var lamp := forge({trim = [bx(Vector3(2.0, .12, .5), Vector3(0, 0, 0), .04)], lamp = [bx(Vector3(1.8, .05, .32), Vector3(0, -.06, 0), .02)]}, mats)
	var L := []
	for r in rooms:
		var n := 0
		for x in range(r.rect.position.x, r.rect.end.x):
			for y in range(r.rect.position.y, r.rect.end.y):
				if (x + y - r.cell.x * pitch - r.cell.y * pitch) % 2 == 0: L.append(Transform3D(Basis(), Vector3((x + .5) * T, 3.74, (y + .5) * T)))
		var half := Vector3(r.rect.size.x, 0, r.rect.size.y) * T * .25
		var mid := Vector3(r.rect.position.x + r.rect.size.x / 2.0, 0, r.rect.position.y + r.rect.size.y / 2.0) * T
		var nx := 2 if r.rect.size.x <= 5 else 3
		var nz := 2 if r.rect.size.y <= 5 else 3
		for i in nx:
			for j in nz:
				var full := half * 4
				_omni(mid + Vector3(full.x * ((i + .5) / nx - .5), 3.3, full.z * ((j + .5) / nz - .5)), theme.lamp, 2.6, 10.0, n == 0)
				n += 1
		var s := SpotLight3D.new()
		s.light_color = theme.lamp
		s.light_energy = 5.0 if not Game.me.on("dark") else .7
		s.spot_range = 9
		s.spot_angle = 62
		s.spot_attenuation = .8
		s.shadow_enabled = true
		s.distance_fade_enabled = true
		s.distance_fade_begin = 26
		s.distance_fade_shadow = 20
		s.distance_fade_length = 8
		add_child(s)
		s.position = r.center + Vector3(0, 3.7, 0)
		s.rotation.x = -PI / 2
		var p := ReflectionProbe.new()
		p.size = Vector3(r.rect.size.x * T + .4, H + .4, r.rect.size.y * T + .4)
		p.position = mid + Vector3(0, H / 2, 0)
		p.box_projection = true
		p.interior = true
		p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.intensity = .8
		add_child(p)
	for t in floors:
		if floors[t] < 0:
			var m := Vector3(t.x + .5, 0, t.y + .5) * T
			L.append(Transform3D(Basis(), m + Vector3(0, 3.74, 0)))
			if (t.x + t.y) % 2 == 0: _omni(m + Vector3(0, 3, 0), theme.glow.lerp(theme.lamp, .4), 1.8, 7.5, false)
	many(lamp, L, false)
func _omni(p: Vector3, c: Color, e: float, r: float, _s: bool) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e * (.10 if Game.me.on("dark") else 1.0)
	l.omni_range = r
	l.omni_attenuation = 1.1
	l.distance_fade_enabled = true
	l.distance_fade_begin = 32
	l.distance_fade_length = 8
	add_child(l)
	l.position = p
# ---------- paths, one square metre a cell ----------
func _nav() -> void:
	var a := Vector2i(1 << 20, 1 << 20)
	var b := -a
	for t in floors:
		a = Vector2i(mini(a.x, t.x), mini(a.y, t.y))
		b = Vector2i(maxi(b.x, t.x), maxi(b.y, t.y))
	nav.region = Rect2i(a * 4, (b - a + Vector2i.ONE) * 4)
	nav.cell_size = Vector2.ONE
	nav.offset = Vector2(.5, .5)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	nav.fill_solid_region(nav.region, true)
	for t in floors: nav.fill_solid_region(Rect2i(t * 4, Vector2i(4, 4)), false)
	for q in props: # inside a prop, plus an alien's shoulder width
		var z := q.basis.get_scale()
		var inv := q.affine_inverse()
		var far := ceili(Vector2(z.x, z.z).length() / 2 + .6) + 1
		var mid := cell(q.origin)
		for x in range(mid.x - far, mid.x + far + 1):
			for y in range(mid.y - far, mid.y + far + 1):
				if not nav.is_in_bounds(x, y): continue
				var l := inv * Vector3(x + .5, 0, y + .5)
				if absf(l.x) * z.x < z.x / 2 + .38 and absf(l.z) * z.z < z.z / 2 + .38: nav.set_point_solid(Vector2i(x, y), true)
	for t in floors: # keep off the walls and door posts
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var o = floors.get(t + d)
			var door: bool = o != null and o != floors[t]
			if o == floors[t]: continue
			for k in 4:
				if door and (k == 1 or k == 2): continue
				var c := Vector2i(t.x * 4, t.y * 4) + (Vector2i(3 if d.x > 0 else 0, k) if d.x else Vector2i(k, 3 if d.y > 0 else 0))
				nav.set_point_solid(c, true)
	var seen := {} # close off pockets nobody can walk to
	var q: Array[Vector2i] = [near(rooms[0].center)]
	seen[q[0]] = true
	while q:
		var c: Vector2i = q.pop_back()
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not seen.has(n) and nav.is_in_boundsv(n) and not nav.is_point_solid(n):
				seen[n] = true
				q.append(n)
	for t in floors:
		for i in 16:
			var c := Vector2i(t.x * 4 + i % 4, t.y * 4 + i / 4)
			if not seen.has(c): nav.set_point_solid(c, true)
	for r in rooms: if not seen.has(cell(r.center)): push_error("room %d is cut off" % r.id)
	cover = cover.filter(func(p): return walkable(p))
	for p in cover:
		var r := room_at(p)
		if r: r.cover.append(p)
func cell(p: Vector3) -> Vector2i: return Vector2i(floori(p.x), floori(p.z))
func walkable(p: Vector3) -> bool:
	var c := cell(p)
	return nav.is_in_boundsv(c) and not nav.is_point_solid(c)
func near(p: Vector3) -> Vector2i:
	var c := cell(p)
	for r in 5:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == r and nav.is_in_boundsv(q) and not nav.is_point_solid(q): return q
	return c
func path(a: Vector3, b: Vector3) -> PackedVector2Array:
	var p := near(a)
	var q := near(b)
	if not nav.is_in_boundsv(p) or not nav.is_in_boundsv(q): return PackedVector2Array()
	return nav.get_point_path(p, q, true)
func random_near(p: Vector3, gap: float) -> Vector3: # somewhere to stand close by, in the same space
	for i in 20:
		var a := randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * gap * randf_range(.6, 1.1)
		if walkable(q) and Game.me.wall(p + Vector3.UP, q + Vector3.UP).is_empty(): return Vector3(q.x, 0, q.z)
	return Vector3(p.x, 0, p.z)
func random_spot(r: Room, away: Vector3, gap: float) -> Vector3:
	var best := r.center
	var top := -1e9
	for i in 24:
		var p := Vector3(rng.randf_range(r.rect.position.x, r.rect.end.x) * T, 0, rng.randf_range(r.rect.position.y, r.rect.end.y) * T)
		if not walkable(p): continue
		var s := minf(p.distance_to(away), gap) + randf() * 2
		for a in Game.me.aliens: if a.goal.distance_to(p) < 1.5: s -= 6
		if s > top:
			top = s
			best = p
	return Vector3(floorf(best.x) + .5, 0, floorf(best.z) + .5)
