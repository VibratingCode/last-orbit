extends SceneTree
## Learns and uses every skill.  godot --headless -s res://tests/skills.gd
var ok := 0
var bad := 0
var G
var K
var p
func check(n: String, v: bool) -> void:
	print("SKILL ", "ok   " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func wait(t: float) -> void: await create_timer(t).timeout
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func fresh(l: Array) -> void: # a clean run with these skills, whatever they need
	G.begin(true)
	G.horde.rest = 9999
	K = G.horde.skills
	p = G.player
	await wait(.7)
	K.points = 99
	for k in l: K.learn(k)
	p.global_position = G.level.rooms[0].center
	p.yaw = 0
	p.pitch = 0
func grey(at: Vector3, hp := 5000.0) -> Alien:
	var a = G.spawn("husk", G.level.rooms[0])
	a.set_physics_process(false)
	a.state = "move"
	a.model.visible = true
	a.global_position = p.global_position + at
	a.maxhp = hp
	a.hp = hp
	return a
func run() -> void:
	await wait(1.5)
	G = root.get_node("Main")
	await fresh([])
	K.points = 0
	check("no points, no skill", not K.learn("steady") and K.have.is_empty())
	K.gain(18)
	check("18 experience is level 1", K.level == 1 and K.points == 1 and K.need() == 24)
	check("branches need the skill above", not K.learn("header") and K.note.contains("Steady hands"))
	check("first skill", K.learn("steady") and K.points == 0)
	K.points = 9
	check("ultimate needs a finished branch", not K.learn("deadeye"))
	for k in ["header", "skip", "deadeye"]: K.learn(k)
	check("one branch reaches the ultimate", K.ult == "deadeye")
	for k in ["phase", "after", "reset"]: K.learn(k)
	check("only one ultimate a run", not K.learn("hole") and K.note.contains("Dead Eye"))
	var b: float = K.power()
	p.ads = 1
	check("steady hands", is_equal_approx(K.power(), b * 1.2))
	p.ads = 0
	var a = grey(Vector3(0, 0, -4))
	var o = grey(Vector3(1.5, 0, -4.5))
	await wait(.15)
	K.on_hit(a, true, 100)
	check("ricochet", o.hp < 5000 and o.hp > 4900)
	p.ammo.Pistol = 2
	a.hurt(99999, a.chest(), Vector3.UP, true)
	check("quick loader", p.ammo.Pistol == 5)
	p.dash_cd = 1
	o.hurt(99999, o.chest(), Vector3.UP, false)
	check("slipstream", p.dash_cd == 0)
	p.dash(Vector3.RIGHT)
	check("afterimage", K.power() > 1.4)
	await wait(2.3)
	check("afterimage ends", K.power() == 1.0)
	a = grey(Vector3(0, 0, -5))
	K.fire_ult()
	var n: int = p.ammo.Pistol
	p.act = {}
	p.cool = 0
	p.fire()
	check("dead eye saves ammo", p.ammo.Pistol == n)
	var c: Vector3 = a.chest()
	var h = G.trace(c + Vector3(0, 0, 4), c + Vector3(0, 0, -4), .1, [])
	check("dead eye makes headshots", not h.is_empty() and h.head)
	K.left = 0
	check("ultimate then recharges", K.cool > 40)
	K.fire_ult()
	check("and cannot be used early", K.left <= 0)
	await fresh(["steady", "fresh", "roll"])
	p.ammo.Pistol = 5
	p.top_up(12)
	check("fresh magazine", is_equal_approx(K.power(), 1.5))
	for i in 3:
		p.act = {}
		p.cool = 0
		p.fire()
	check("for three shots", K.power() == 1.0)
	for i in 7: grey(Vector3(i - 3, 0, -5)).hurt(99999, Vector3.ZERO, Vector3.UP, false)
	check("on a roll stops at 35%", is_equal_approx(K.haste(), 1.35))
	await fresh(["static_", "ground", "over", "wire", "cap", "tempest"])
	a = grey(Vector3(0, 0, -4))
	o = grey(Vector3(1.5, 0, -4))
	await wait(.15)
	p.shield = 0
	p.since = 0
	for i in 5: K.on_hit(a, false, 1)
	check("static arcs on the 5th hit", o.hp < 5000 and a.hp < 5000)
	check("grounding, capacitor", o.slow > 1 and p.shield >= 8)
	var was: float = o.hp
	a.hurt(99999, a.chest(), Vector3.UP, false)
	check("overload", o.hp < was - 50)
	o.shocked = 0
	o.global_position = p.global_position + Vector3(2, 0, 0)
	was = o.hp
	p.dash(Vector3.RIGHT)
	await wait(.35)
	check("live wire", o.hp < was)
	p.global_position = G.level.rooms[0].center
	o.global_position = p.global_position + Vector3(0, 0, -4)
	was = o.hp
	K.fire_ult()
	await wait(1.2)
	check("tempest", o.hp < was - 200)
	await fresh(["drone", "clock", "twin", "scrap", "mend", "sentry"])
	check("two drones", G.stage.get_children().filter(func(x): return x is Drone).size() == 2)
	p.give("Revolver")
	await wait(1.4)
	p.spare.Revolver = 10
	p.hp = 20
	a = grey(Vector3(0, 0, -5))
	a.hurt(99999, a.chest(), Vector3.UP, false)
	check("scavenger", p.spare.Revolver > 10)
	p.hp = 20
	p.since = 0
	await wait(1)
	check("field medic (%.1f)" % p.hp, p.hp > 21.5 and p.hp < 23)
	for i in 5: # different stations, so furniture is in different places
		await fresh(["drone", "clock", "twin", "sentry"])
		a = grey(Vector3(0, 0, -5), 50000)
		o = grey(Vector3(2.5, 0, 4), 50000)
		K.fire_ult()
		await wait(1.6)
		var t = G.stage.get_children().filter(func(x): return x is Sentry)
		var lost: float = 100000 - a.hp - o.hp
		var seen: int = K.near(t[0].gun.global_position + Vector3.UP * .1, 22, 5).size() if t else -1
		check("sentry %d: %d in sight, %.0f damage, floor %s" % [i, seen, lost, t[0].global_position if t else "none"], t and lost > 100 and seen > 0)
	await fresh(["fists", "slam", "rage", "skin", "blood", "rampage"])
	check("thick skin", p.st.hpmax == 140 and p.hp == 140)
	p.hp = 60
	p.since = 0
	check("berserk", is_equal_approx(K.power(), 1.3) and K.speed() > 1.1)
	a = grey(Vector3(0, 0, 2.5), 60)
	await wait(.15)
	p.act = {}
	p.melee()
	p.since = 0
	await wait(.3)
	check("shockwave reaches behind you, and heals", not is_instance_valid(a) or not a.alive() and p.hp == 76)
	K.fire_ult()
	check("rampage", is_equal_approx(K.guard(), .4) and K.melee() == 3.0 and K.speed() > 1.3)
	await fresh(["phase", "mark", "spread", "hole"])
	check("phase step", is_equal_approx(p.st.dash, 1.4 * .7))
	a = grey(Vector3(0, 0, -5))
	o = grey(Vector3(2, 0, -5))
	await wait(.15)
	K.on_hit(a, false, 1)
	a.hurt(100, a.chest(), Vector3.UP, false)
	check("mind rot", is_equal_approx(a.hp, 5000 - 118))
	a.hurt(99999, a.chest(), Vector3.UP, false)
	check("contagion", o.hp < 5000 and o.marked > G.stats.time)
	o.global_position = p.global_position + Vector3(4, 0, -6)
	o.hp = 5000
	p.yaw = 0
	await wait(.1)
	K.fire_ult()
	var hole = G.stage.get_children().filter(func(x): return x is Hole)[0]
	o.global_position = Vector3(hole.global_position.x, 0, hole.global_position.z + 3.4)
	await wait(1.2)
	var gap: float = Vector2(o.global_position.x - hole.global_position.x, o.global_position.z - hole.global_position.z).length()
	check("singularity pulls (3.4 m to %.1f m) and grinds (%.0f)" % [gap, 5000 - o.hp], gap < 1.5 and o.hp < 4950)
	G.meta.kills = {}
	a = grey(Vector3(0, 0, -5), 10)
	K.harm(a, 50, p.eye())
	check("skill kills do not count for gun mastery", G.meta.kills.is_empty())
	var e := InputEventAction.new()
	e.action = "skills"
	e.pressed = true
	Input.parse_input_event(e)
	await wait(.1)
	check("Tab opens the trees and pauses", G.state == "skills" and paused)
	check("30 skills on the page", G.hud.stops().size() == 31)
	Pad.me.touched(0)
	K.show()
	await wait(.1)
	var had: int = K.have.size()
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_A
	j.pressed = true
	Input.parse_input_event(j)
	await wait(.05)
	j = j.duplicate()
	j.pressed = false
	Input.parse_input_event(j)
	await wait(.1)
	check("controller lands on something you can learn, A learns it", K.have.size() == had + 1 and root.gui_get_focus_owner() != null)
	j = InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_B
	j.pressed = true
	Input.parse_input_event(j)
	await wait(.1)
	check("B goes back to the fight", G.state == "play" and not paused)
	G.pause()
	G.open_skills()
	G.close_skills()
	check("from pause it returns to pause", G.state == "pause")
	G.resume()
	G.begin(false)
	check("a new run starts with empty trees", G.horde.skills.have.is_empty() and G.horde.skills.level == 0)
	DirAccess.remove_absolute("user://test_only.cfg")
	print("SKILL %d ok, %d failed" % [ok, bad])
	quit()
