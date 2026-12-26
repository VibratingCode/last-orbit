class_name Upgrades
## Every upgrade a run can offer. tier 0 common, 1 rare, 2 alien tech. max = how many times it stacks.
const ALL := {
	hollow = ["Hollow points", "+18% damage with every gun", 0, 6, {dmg = .18}],
	fast = ["Greased action", "+16% rate of fire", 0, 4, {rate = .16}],
	hands = ["Quick hands", "Reload 25% faster", 0, 4, {reload = .25}],
	mags = ["Deep magazines", "+34% magazine size", 0, 3, {mag = .34}],
	plates = ["Suit plating", "+25 health, and heal 25", 0, 5, {hpmax = 25.0}],
	cell = ["Bigger shield cell", "+20 shield", 0, 5, {shmax = 20.0}],
	pump = ["Coolant pump", "Shield refills 60% faster", 0, 3, {shrate = 8.4}],
	boots = ["Servo boots", "Move 10% faster", 0, 3, {speed = .10}],
	sights = ["Match sights", "+30% headshot damage", 0, 4, {crit = .30}],
	choke = ["Tight choke", "Shots land 30% closer together", 0, 2, {spread = -.30}],
	fists = ["Hydraulic knuckles", "Melee hits twice as hard", 0, 2, {melee = 1.0}],
	leech = ["Blood exchanger", "Each kill heals 5 health", 1, 3, {leech = 5.0}],
	fire = ["Incendiary load", "Hits have a 22% chance to set greys alight", 1, 3, {burn = .22}],
	chain = ["Arc coil", "Hits have a 20% chance to arc to nearby greys", 1, 3, {chain = .20}],
	pierce = ["Tungsten core", "Shots go through one more grey", 1, 3, {pierce = 1}],
	frenzy = ["Adrenal feed", "A kill gives +35% fire rate and speed for 3.5 s", 1, 2, {frenzy = .35}],
	thrift = ["Matter printer", "20% of shots use no ammo", 1, 2, {thrift = .20}],
	jets = ["Jump jets", "One more jump in mid-air", 1, 2, {jumps = 1}],
	thrust = ["Thruster pack", "Dash recharges 35% sooner", 1, 2, {dash = -.42}],
	armor = ["Reactive weave", "Take 12% less damage", 1, 3, {armor = .12}],
	cryo = ["Cryo rounds", "Hits slow greys for 1.2 s", 1, 1, {slow = 1.2}],
	boom = ["Volatile rounds", "Hits have a 16% chance to explode", 2, 3, {boom = .16}],
	nova = ["Shield nova", "Your shield bursts for 90 damage when it breaks", 2, 2, {nova = 90.0}],
	second = ["Backup life support", "Survive one killing blow, at half health", 2, 2, {second = 1}],
	exec = ["Last stand", "+50% damage while below 40% health", 2, 2, {exec = .50}]}
const TIER := ["Common", "Rare", "Alien tech"]
const TINT := [Color(.70, .82, .88), Color(.45, .72, 1.0), Color(.45, 1.0, .52)]
static func roll(have: Dictionary, n: int, luck: float, least := 0) -> Array:
	var out := []
	var guard := 0
	while out.size() < n and guard < 400:
		guard += 1
		var r := randf() - luck
		var tier := 2 if r < .09 else (1 if r < .40 else 0)
		tier = maxi(tier, least)
		var pool := ALL.keys().filter(func(k): return ALL[k][2] == tier and have.get(k, 0) < ALL[k][3] and not out.has(k))
		if pool: out.append(pool[randi() % pool.size()])
	return out
static func apply(st: Dictionary, k: String) -> void:
	for s in ALL[k][4]: st[s] += ALL[k][4][s]
	st.spread = maxf(.3, st.spread)
	st.dash = maxf(.4, st.dash)
