class_name Modes
## Ways to play. Each row: name, what it is, what counts as a record.
const ALL := {
	run = ["Story run", "Five floors, one life. Clear the station and burn the mothership.", ""],
	outbreak = ["Outbreak", "Endless rounds. Earn points, open doors, get the power on.", "rounds"],
	evac = ["Last Call", "One enormous floor and ten minutes until the reactor goes. Free the crew and walk them back to the lift.", "evac"],
	rush = ["Overseer Rush", "Nothing but bosses. Five of them, sometimes two at once.", "rush"],
	guns = ["Hand-Me-Downs", "Three kills swaps your gun for another one. Get through twenty. Dying costs you a gun, not the run.", "guns"],
	deep = ["Deep Station", "The same station, but it never runs out of floors.", "deep"]}
const CURE := ["A bowl of chicken soup", "The last lemon in space", "A frankly alarming ginger root"]
const RUNGS := 20
static func record(m: String) -> String:
	var r: Dictionary = Game.me.meta.records
	match m:
		"run": return "Best: deck %d of %d.  Wins: %d" % [Game.me.meta.best, Game.DECKS, Game.me.meta.wins] if Game.me.meta.runs else ""
		"outbreak": return "Best: round %d" % Game.me.meta.rounds if Game.me.meta.rounds else ""
		"evac": return "Best: %d brought home" % r.evac if r.has("evac") else ""
		"rush", "guns": return "Best: %s" % Hud.clock_(r[m]) if r.has(m) else ""
		"deep": return "Best: floor %d" % r.deep if r.has("deep") else ""
	return ""
static func plan(m: String, deck: int) -> Dictionary: # what the floor needs
	match m:
		"outbreak": return {n = 14, cells = 0}
		"guns": return {n = 8}
		"rush": return {n = 4}
		"evac": return {n = 24, cells = 9, quiet = 5, elites = 3}
		"cure": return {n = 14 if deck < 3 else 8, cells = 1, quiet = 3 if deck < 3 else 1, elites = 1, lab = deck < 3}
	return {n = 18 + mini(deck, 4), cells = 1 + int(deck >= 2), quiet = 4, elites = 2}
static func ladder() -> Array: # nineteen different guns, then the one you started with
	var l := Player.GUNS.keys().filter(func(k): return k != "Pistol")
	l.shuffle()
	l = l.slice(0, RUNGS - 1).map(func(k): return String(k))
	l.append("Pistol")
	return l
static func ending(g: Game, won: bool) -> Array: # headline and a line under it
	match g.mode:
		"evac": return ["%d brought home" % g.stats.saved if won else "The reactor blew" if g.left <= 0 else "Nobody is coming back", "The station went up behind you." if won else "%d made it to the lift before that." % g.stats.saved]
		"rush": return ["Out of Overseers" if won else "Outranked", "All five, in %s." % Hud.clock_(g.stats.time) if won else "You got to number %d." % (g.deck + 1)]
		"guns": return ["Hands full", "Twenty guns in %s." % Hud.clock_(g.stats.time)]
		"deep": return ["Too deep", "You reached floor %d, %s." % [g.deck + 1, g.level.theme.name]]
		"cure": return ["Influenza: cured" if won else "Still sniffling", "For everyone, forever. Now get some rest, and drink something warm." if won else "The flu wins this one. It won't win the next."]
		"outbreak": return ["Overrun", "You held out to round %d." % g.horde.round_]
	return ["You made it home" if won else "Lost in orbit", "The mothership is burning up behind you." if won else "You reached deck %d, %s." % [g.deck + 1, g.level.theme.name]]
