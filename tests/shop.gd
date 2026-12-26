extends SceneTree
## Buys, packs, signs and uses everything in the Workshop.  godot --headless -s res://tests/shop.gd
var ok := 0
var bad := 0
var G
func check(n: String, v: bool) -> void:
	print("SHOP ", "ok   " if v else "FAIL ", n)
	if v: ok += 1
	else: bad += 1
func _initialize() -> void:
	DirAccess.remove_absolute("user://test_only.cfg")
	change_scene_to_file("res://main.tscn")
	run.call_deferred()
func wait(t: float) -> void: await create_timer(t).timeout
func with(l: Array, signed := [], endless := false) -> void:
	G.meta.temp = {}
	for k in l: G.meta.temp[k] = 0
	G.meta.contracts = signed
	G.begin(endless)
	G.set_physics_process(true)
	await physics_frame
func run() -> void:
	await wait(1.5)
	G = root.get_node("Main")
	var M = G.meta
	check("test save is separate and empty", G.locked and M.salvage == 0)
	for i in 4:
		Shop.tab = i
		Shop.show(G.hud)
		await process_frame
	Shop.refit("body")
	check("no salvage, no refit", Shop.has("body") == 0)
	M.salvage = 100000
	await with([])
	var b: Dictionary = G.player.st.duplicate()
	G.title()
	for k in Shop.REFITS:
		var was: int = M.salvage
		for i in 9: Shop.refit(k)
		if Shop.has(k) != Shop.REFITS[k][2].size() or was - M.salvage != Shop.REFITS[k][2].reduce(func(x, y): return x + y): check("refit " + k, false)
	check("every refit buys to its limit at the listed price", true)
	await with([])
	var s: Dictionary = G.player.st
	check("suit refits", s.hpmax == b.hpmax + 50 and s.shmax == b.shmax + 40 and s.speed > b.speed and s.armor > .1 and s.leech == 3 and s.second == 1)
	check("gun refits", s.dmg > 1.19 and s.mag > 1.29 and s.reload > 1.29 and s.crit > 1.29 and G.player.guns.size() == 2)
	print("SHOP cards waiting ", G.picks.size(), ", state ", G.state)
	check("station refits", s.luck > .1 and G.horde.points == 1250 and G.rerolls == 3 and G.picks.size() + int(G.state == "choice") == 2 and Shop.slots() == 5)
	check("drone bay", G.stage.get_children().filter(func(n): return n is Drone).size() == 1)
	M.perks = {}
	G.title()
	M.deals = ["stim"]
	var c: int = M.salvage
	Shop.supply("stim")
	check("deal is half price", M.salvage == c - 20)
	Shop.supply("stim")
	check("putting it back refunds it", M.salvage == c and M.temp.is_empty())
	for k in ["stim", "plate", "key", "hot"]: Shop.supply(k)
	check("only three fit", M.temp.size() == 3)
	M.temp = {}
	var got := Shop.blind()
	check("unlabelled box", M.temp.has(got) and M.temp[got] == 0)
	await with(["stim", "plate", "key"])
	check("stim and plate", G.player.st.hpmax == 150 and G.player.hp == 150 and G.player.st.shmax == 90)
	check("supplies are used up", M.temp.is_empty())
	check("crate key is free once", G.horde.price(G.horde.box) == 0 and G.horde.can(G.horde.box))
	G.horde.use(G.horde.box)
	check("then full price", G.horde.points == 500 and G.horde.box_cost() == 950)
	await with(["advance", "sample", "hot"])
	check("advance, sample, hot sidearm", G.horde.points == 1500 and G.horde.owned.size() == 1 and G.player.packed.has("Pistol"))
	await with([])
	check("nothing carries to the run after", G.active.is_empty() and G.horde.points == 500 and G.player.packed.is_empty() and G.player.st.hpmax == 100)
	await with(["loaded"], [], true)
	check("smuggled crate in Outbreak", G.player.guns.size() == 2 and (G.player.guns.has("Rifle") or G.player.guns.has("RayGun")))
	await with(["foil"])
	var good := true
	G.picks = [0.0, 0.0, 0.0]
	for i in 3:
		G.choose()
		for k in G.offer: good = good and Upgrades.ALL[k][2] >= 1
		G.take(G.offer[0])
	check("foil pack: three rare draws", good and G.foil == 0)
	await with(["panic"])
	G.player.shield = 0
	G.player.hurt(80, G.player.global_position)
	check("panic charge fires once", G.player.hp > 0 and not G.on("panic"))
	await with(["drone"], [], true)
	G.horde.rest = 999
	var a = G.spawn("husk", G.level.rooms[0])
	await wait(4)
	check("hired drone shoots", not is_instance_valid(a) or a.hp < a.maxhp)
	await with(["magnet"], ["glass", "bare", "swarm", "fast", "dark"])
	check("contracts bite", G.player.st.hpmax == 50 and G.player.st.shmax == 0 and G.env.environment.ambient_light_energy < .1)
	check("and pay", absf(G.pay_rate - 3.65) < .01)
	G.stats.salvage = 100
	c = M.salvage
	G.bank()
	check("salvage is multiplied", M.salvage == c + 365)
	M.contracts = []
	await with([])
	M.kills = {Pistol = 24}
	var p: float = G.player.power()
	Shop.scored("Pistol")
	check("mastery adds damage", Shop.rank("Pistol") == 1 and is_equal_approx(G.player.power(), p * 1.04))
	Shop.next_finish("Pistol")
	check("finish picked", Shop.finish("Pistol") == 1)
	await with([])
	check("finish shows on the gun", G.player.nodes.Pistol.find_children("*", "MeshInstance3D", true, false).any(func(m): return m.material_overlay != null))
	M.perks = {body = 2}
	M.temp = {key = 45}
	G.save()
	M.perks = {}
	M.temp = {}
	M.kills = {}
	G.load_save()
	check("save and load", M.perks.body == 2 and M.temp.key == 45 and M.kills.Pistol == 25 and M.paint.Pistol == 1)
	DirAccess.remove_absolute("user://test_only.cfg")
	print("SHOP %d ok, %d failed" % [ok, bad])
	quit()
