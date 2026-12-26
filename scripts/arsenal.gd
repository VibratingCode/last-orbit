class_name Arsenal
## Seventy more guns on five frames. A frame brings the hands, the reload and the body; a row here brings the rest.
## Row: [frame, name, what it does, tier, colour, metal tint, numbers and behaviour, parts bolted on]
const TIER := ["Standard", "Custom", "Exotic", "Relic"]
const TINT := [Color(.70, .82, .88), Color(.45, .72, 1.0), Color(.85, .55, 1.0), Color(1.0, .80, .32)]
const COST := [600, 1100, 1800, 2600]
const W := Color(1, .82, .55) # plain muzzle flash
const FIRE := Color(1, .42, .10)
const ICE := Color(.55, .88, 1)
const ZAP := Color(.50, .68, 1)
const VOID := Color(.70, .38, 1)
const ACID := Color(.65, 1, .22)
const PINK := Color(1, .42, .72)
const ROWS := {
	# ---- pistol frame ----
	Wasp = ["Pistol", "Wasp 9", "Tiny, angry and fully automatic", 0, W, Color(.75, .72, .62), {dmg = 10.5, mag = 28, every = .07, spread = 2.2, kick = .45, auto = true, snd = "w_smg", reserve = 252}, ["stick", "brake"]],
	Triplet = ["Pistol", "Triplet", "Three quick shots for every pull", 0, W, Color(.62, .70, .82), {dmg = 18.0, mag = 21, every = .40, burst = 3, kick = .8, snd = "w_smg", pitch = .9, reserve = 168}, ["brake", "stick"]],
	Lullaby = ["Pistol", "Lullaby", "Whisper quiet, brutal to the head", 0, W, Color(.35, .36, .40), {dmg = 25.0, mag = 12, every = .19, spread = .4, kick = .6, head = 3.4, snd = "w_hush", reserve = 108}, ["supp", "reflex"]],
	Needle = ["Pistol", "Needlepoint", "Thin darts that pass through three greys", 1, Color(.7, 1, .95), Color(.80, .88, .90), {dmg = 17.0, mag = 30, every = .10, spread = 1.0, kick = .4, auto = true, pierce = 3, snd = "w_hush", pitch = 1.5, reserve = 240}, ["long", "coil", "reflex"]],
	Matchstick = ["Pistol", "Matchstick", "Every hit sets a grey alight", 1, FIRE, Color(.95, .52, .34), {dmg = 20.0, mag = 14, every = .18, burn = true, snd = "pistol_shot_bay", pitch = .88, reserve = 126}, ["tube", "bell"]],
	ColdOne = ["Pistol", "Cold Shoulder", "Chilled rounds slow whatever they touch", 1, ICE, Color(.66, .84, 1), {dmg = 20.0, mag = 14, every = .16, slow = 2.0, snd = "w_ice", reserve = 126}, ["fins", "tank"]],
	Cling = ["Pistol", "Static Cling", "Every hit jumps to one more grey", 1, ZAP, Color(.60, .66, .92), {dmg = 16.0, mag = 18, every = .15, chain = 1, snd = "w_zap", reserve = 144}, ["coil", "tube"]],
	Sisters = ["Pistol", "Twin Sisters", "Two barrels, two bullets, one trigger", 0, W, Color(.90, .84, .74), {dmg = 15.0, mag = 14, every = .17, pellets = 2, spread = 1.4, kick = 1.2, snd = "pistol_shot_bay", pitch = .92, reserve = 126}, ["twin", "brake"]],
	Handful = ["Pistol", "Handful", "A shotgun that fits in a glove box", 0, W, Color(.70, .55, .42), {dmg = 10.0, mag = 6, every = .42, pellets = 7, spread = 4.5, kick = 2.4, fall = true, snd = "shotgun_shot_bay", pitch = 1.35, reserve = 54}, ["bell", "twin"]],
	PopRocks = ["Pistol", "Pop Rocks", "Lobs small charges that pop on contact", 1, Color(1, .6, .3), Color(.85, .40, .30), {dmg = 44.0, mag = 8, every = .42, kick = 1.6, snd = "w_thump", pitch = 1.3, reserve = 64, bolt = {v = 30.0, blast = 2.4, grav = 9.0, size = .9}}, ["mortar", "reflex"]],
	Leech = ["Pistol", "House Leech", "Every hit gives you a little health", 2, Color(1, .25, .35), Color(.62, .20, .24), {dmg = 21.0, mag = 15, every = .15, leech = 1.2, snd = "w_goo", pitch = 1.3, reserve = 135}, ["tube", "spikes"]],
	Ricky = ["Pistol", "Ricky Shay", "Bullets skip on to two more greys", 2, Color(1, .82, .4), Color(1, .84, .50), {dmg = 24.0, mag = 12, every = .18, hop = 2, snd = "pistol_shot_bay", pitch = 1.15, reserve = 108}, ["long", "fins"]],
	Stapler = ["Pistol", "The Stapler", "Fifty small reasons to stop walking", 1, W, Color(.85, .30, .28), {dmg = 9.0, mag = 50, every = .055, spread = 2.8, kick = .35, auto = true, snd = "w_smg", pitch = 1.25, reserve = 350}, ["drum", "shroud"]],
	Paperweight = ["Pistol", "Paperweight", "Seven huge rounds that shove greys back", 1, W, Color(.92, .92, .95), {dmg = 72.0, mag = 7, every = .46, kick = 3.0, push = .7, snd = "revolver_shot_bay", pitch = .82, reserve = 56}, ["shroud", "brake"]],
	Lucky = ["Pistol", "Lucky Seven", "The last round in the magazine hits seven times as hard", 2, Color(.6, 1, .5), Color(.50, .85, .55), {dmg = 26.0, mag = 7, every = .17, last = 7.0, snd = "pistol_shot_bay", pitch = 1.05, reserve = 84}, ["orb", "fins"]],
	# ---- revolver frame ----
	Goodbye = ["Revolver", "The Long Goodbye", "Hits harder the further away they are", 1, W, Color(.72, .74, .80), {dmg = 58.0, every = .42, far = true, spread = .2, zoom = 38.0, snd = "revolver_shot_bay", pitch = .9}, ["long", "long2"]],
	Snub = ["Revolver", "Stub Nose", "Fan the hammer and hope", 0, W, Color(.60, .50, .44), {dmg = 36.0, every = .16, auto = true, spread = 3.4, kick = 1.8, snd = "revolver_shot_bay", pitch = 1.2, reserve = 66}, ["brake"]],
	Verdict = ["Revolver", "The Verdict", "Five pellets in every chamber", 0, W, Color(.55, .58, .62), {dmg = 17.0, every = .44, pellets = 5, spread = 3.0, kick = 3.0, fall = true, snd = "shotgun_shot_bay", pitch = 1.2, reserve = 42}, ["shroud", "bell"]],
	Potato = ["Revolver", "Hot Potato", "Every round explodes", 2, Color(1, .55, .2), Color(.86, .46, .28), {dmg = 72.0, every = .48, blast = 2.6, kick = 3.0, snd = "w_big", pitch = 1.5, reserve = 42}, ["mortar", "reflex"]],
	Spot = ["Revolver", "Black Spot", "Marks greys: they take 18% more from everything", 1, Color(1, .3, .3), Color(.22, .22, .25), {dmg = 62.0, every = .36, mark = true, snd = "revolver_shot_bay", pitch = .95, reserve = 54}, ["supp", "tube"]],
	Thunder = ["Revolver", "Thunderclap", "Lightning leaps to three more greys", 2, ZAP, Color(.52, .60, .90), {dmg = 60.0, every = .42, chain = 3, snd = "w_zap", pitch = .75, reserve = 48}, ["coil", "orb"]],
	Frostbite = ["Revolver", "Frostbite", "Freezes a grey nearly solid", 1, ICE, Color(.70, .88, 1), {dmg = 58.0, every = .40, slow = 4.0, snd = "w_ice", pitch = .8, reserve = 48}, ["spikes", "fins"]],
	Suns = ["Revolver", "Six Suns", "Burning rounds that burst into flame", 2, FIRE, Color(1, .62, .30), {dmg = 62.0, every = .40, burn = true, blast = 1.8, snd = "revolver_shot_bay", pitch = .78, reserve = 48}, ["tube", "orb"]],
	Skewer = ["Revolver", "Skewer", "One bullet, as many greys as you can line up", 1, Color(.8, .95, 1), Color(.82, .84, .88), {dmg = 74.0, every = .44, pierce = 8, snd = "revolver_shot_bay", pitch = .86, reserve = 48}, ["long", "blade"]],
	Double = ["Revolver", "Double Down", "Keep hitting the same grey: +25% each time, up to double", 1, Color(1, .8, .35), Color(.90, .76, .42), {dmg = 56.0, every = .32, ramp = .25, snd = "revolver_shot_bay", pitch = 1.05, reserve = 54}, ["twin"]],
	Boomerang = ["Revolver", "Second Thoughts", "Throws a blade that comes back", 2, Color(.5, 1, .85), Color(.40, .70, .66), {dmg = 76.0, every = .50, snd = "w_twang", reserve = 48, bolt = {v = 24.0, back = true, size = 1.5, disc = true}}, ["saw", "reflex"]],
	Grave = ["Revolver", "Gravedigger", "Greys it kills blow up", 1, Color(.75, 1, .5), Color(.40, .44, .34), {dmg = 64.0, every = .38, gone = 3.4, snd = "revolver_shot_bay", pitch = .72, reserve = 54}, ["shroud", "spikes"]],
	Noon = ["Revolver", "High Noon", "The first shot after a reload does triple", 1, Color(1, .88, .5), Color(.95, .86, .66), {dmg = 60.0, every = .34, first = 3.0, snd = "revolver_shot_bay", reserve = 54}, ["long", "fins"]],
	# ---- shotgun frame ----
	Broom = ["Shotgun", "The Broom", "Automatic. Sweeps rooms", 1, W, Color(.50, .52, .54), {dmg = 7.0, mag = 16, every = .27, pellets = 9, spread = 4.2, kick = 1.8, auto = true, fall = true, snd = "shotgun_shot_bay", pitch = 1.12, reserve = 96}, ["drum", "shroud"]],
	Trouble = ["Shotgun", "Double Trouble", "Two shells. That is usually enough", 0, W, Color(.62, .56, .50), {dmg = 13.0, mag = 2, every = .22, pellets = 16, spread = 5.0, kick = 5.0, fall = true, snd = "shotgun_shot_bay", pitch = .88, reserve = 40}, ["twin"]],
	Slugger = ["Shotgun", "Slugger", "One slug the size of a thumb", 0, W, Color(.72, .74, .72), {dmg = 135.0, every = .82, pellets = 1, spread = .5, head = 2.2, kick = 4.2, push = .5, snd = "w_big", pitch = 1.3, reserve = 36}, ["brake", "reflex"]],
	Furnace = ["Shotgun", "Furnace Breath", "A wall of burning pellets", 1, FIRE, Color(.95, .50, .30), {dmg = 11.0, pellets = 11, spread = 5.0, burn = true, fall = true, snd = "shotgun_shot_bay", pitch = .84, reserve = 42}, ["bell", "tank"]],
	Blizzard = ["Shotgun", "Blizzard", "Everything it hits slows to a crawl", 1, ICE, Color(.70, .88, 1), {dmg = 10.5, pellets = 11, spread = 4.4, slow = 3.0, fall = true, snd = "w_ice", pitch = .7, reserve = 42}, ["tank", "fins"]],
	Wide = ["Shotgun", "Wide Load", "Fires a perfectly flat line", 1, Color(1, .75, .5), Color(.88, .72, .36), {dmg = 26.0, pellets = 13, fan = 22.0, spread = .4, fall = true, snd = "shotgun_shot_bay", reserve = 42}, ["vanes", "brake"]],
	NailBomb = ["Shotgun", "Party Favour", "A shell that bursts into eight more", 2, PINK, Color(.95, .55, .75), {dmg = 80.0, every = .9, pellets = 1, spread = .8, snd = "w_thump", reserve = 36, bolt = {v = 34.0, split = 8, blast = 1.6, size = 1.3}}, ["mortar", "reflex"]],
	Thumper = ["Shotgun", "Thumper", "Grenades. Aim a little high", 1, Color(1, .6, .25), Color(.44, .50, .36), {dmg = 125.0, mag = 5, every = .85, pellets = 1, spread = .4, snd = "w_thump", reserve = 30, bolt = {v = 27.0, blast = 3.8, grav = 11.0, size = 1.4}}, ["mortar", "reflex"]],
	Carpet = ["Shotgun", "Carpet Sample", "Three bouncing charges a shot", 2, Color(1, .7, .3), Color(.70, .42, .30), {dmg = 60.0, every = .95, pellets = 3, fan = 12.0, spread = .5, snd = "w_thump", pitch = 1.15, reserve = 36, bolt = {v = 20.0, blast = 2.6, grav = 12.0, bounce = 2, life = 1.5, size = 1.1}}, ["twin", "drum"]],
	Bees = ["Shotgun", "Bee Keeper", "Six angry bees that find their own way", 2, Color(1, .85, .2), Color(1, .80, .25), {dmg = 31.0, every = .80, pellets = 6, spread = 14.0, snd = "w_smg", pitch = .7, reserve = 42, bolt = {v = 17.0, home = 6.5, size = .6}}, ["shroud", "spikes"]],
	Airhorn = ["Shotgun", "Air Horn", "Blows greys clean across the room", 1, Color(.85, .95, 1), Color(.92, .30, .26), {dmg = 12.0, every = .75, pellets = 10, spread = 9.0, reach = 11.0, push = 2.6, stun = .5, wave = true, snd = "w_horn", reserve = 48}, ["dish"]],
	Campfire = ["Shotgun", "Campfire", "Little tongues of fire. Bring greys, not marshmallows", 2, FIRE, Color(.80, .36, .24), {dmg = 5.0, mag = 90, every = .05, pellets = 2, spread = 7.0, kick = .1, auto = true, burn = true, reach = 10.0, pierce = 3, spray = true, snd = "w_flame", quiet = .16, reserve = 360}, ["tank", "bell", "tube"]],
	Salamander = ["Shotgun", "Salamander", "A proper flamethrower. The fuel keeps burning where it lands", 2, FIRE, Color(.66, .68, .62), {dmg = 6.5, mag = 140, every = .05, pellets = 1, spread = 2.5, kick = .05, auto = true, burn = true, flame = 13.0, casing = "", snd = "w_flame", reserve = 560}, ["torch", "tank", "tube"]],
	Sprinkler = ["Shotgun", "Lawn Sprinkler", "Glowing balls that bounce off every wall", 1, Color(.4, 1, .75), Color(.36, .76, .58), {dmg = 26.0, every = .62, pellets = 5, spread = 6.0, snd = "w_plasma", pitch = 1.5, reserve = 48, bolt = {v = 26.0, bounce = 5, size = .9, life = 3.0}}, ["vanes", "orb"]],
	Roast = ["Shotgun", "Sunday Roast", "A rocket launcher, basically", 2, Color(1, .5, .2), Color(.42, .46, .40), {dmg = 260.0, mag = 2, every = 1.1, pellets = 1, spread = .2, kick = 4.5, snd = "w_rocket", reserve = 14, bolt = {v = 30.0, blast = 5.0, size = 2.0}}, ["mortar", "vanes", "reflex"]],
	# ---- rifle frame ----
	Faithful = ["Rifle", "Old Faithful", "An honest automatic rifle", 0, W, Color(.52, .55, .50), {dmg = 23.0, mag = 30, every = .105, spread = 1.5, kick = .9, zoom = 48.0, head = 1.9, auto = true, pierce = 0, open = true, snd = "w_auto", reserve = 210}, ["boxmag", "reflex", "brake"]],
	Rattler = ["Rifle", "Rattlesnake", "A hundred rounds and no manners", 1, W, Color(.60, .58, .46), {dmg = 18.0, mag = 100, every = .08, spread = 2.6, kick = .8, zoom = 52.0, head = 1.6, auto = true, pierce = 0, open = true, snd = "w_lmg", reserve = 300}, ["drum", "shroud", "reflex"]],
	Metronome = ["Rifle", "Metronome", "Three-round bursts, right on the beat", 0, W, Color(.62, .68, .78), {dmg = 34.0, mag = 24, every = .44, burst = 3, spread = .7, kick = 1.1, zoom = 42.0, head = 2.1, pierce = 1, open = true, snd = "w_auto", pitch = 1.1, reserve = 168}, ["boxmag", "reflex", "fins"]],
	Whisper = ["Rifle", "Whisper", "A silenced scope rifle that keeps up", 1, W, Color(.30, .32, .34), {dmg = 112.0, mag = 8, every = .55, kick = 1.6, auto = false, snd = "w_hush", pitch = .7, reserve = 48}, ["supp"]],
	Tall = ["Rifle", "Tall Order", "Three rounds. Each one is a decision", 2, Color(1, .7, .4), Color(.50, .48, .42), {dmg = 460.0, mag = 3, every = 1.8, kick = 7.0, pierce = 9, push = 1.2, snd = "w_big", reserve = 18}, ["long", "brake", "shroud"]],
	Railroad = ["Rifle", "Railroad", "Straight through everything, all the way", 3, Color(.45, .95, 1), Color(.60, .72, .84), {dmg = 330.0, mag = 4, every = 1.4, pierce = 40, kick = 4.0, spread = .0, thick = .07, snd = "w_rail", reserve = 24}, ["rail", "coil"]],
	Pincushion = ["Rifle", "Pincushion", "Bolts stick, tick, then burst", 1, Color(1, .65, .3), Color(.62, .44, .30), {dmg = 95.0, mag = 6, every = .75, kick = 1.2, zoom = 32.0, open = true, snd = "w_twang", reserve = 36, bolt = {v = 62.0, stick = .6, blast = 3.0, size = .9}}, ["bow", "reflex"]],
	Spinner = ["Rifle", "Spin Doctor", "Takes a moment to get going. Worth it", 2, W, Color(.68, .70, .74), {dmg = 15.0, mag = 160, every = .045, spread = 3.0, kick = .55, zoom = 56.0, head = 1.6, auto = true, pierce = 0, open = true, spin = true, snd = "w_lmg", pitch = 1.25, reserve = 480}, ["gat", "drum", "reflex"]],
	Eddie = ["Rifle", "Steady Eddie", "As fast as you can click, and dead straight", 0, W, Color(.72, .66, .54), {dmg = 60.0, mag = 12, every = .24, spread = .3, kick = 1.5, zoom = 30.0, head = 2.4, pierce = 1, snd = "w_auto", pitch = .85, reserve = 84}, ["boxmag", "brake"]],
	Storm = ["Rifle", "Lightning Rod", "Hold it down. The storm does the rest", 2, ZAP, Color(.48, .58, .90), {dmg = 20.0, mag = 40, every = .11, spread = .8, kick = .5, zoom = 50.0, head = 1.5, auto = true, chain = 2, pierce = 0, open = true, bent = true, snd = "w_zap", pitch = 1.2, reserve = 240}, ["coil", "orb", "reflex"]],
	Popsicle = ["Rifle", "Popsicle", "Freezes the target and everything beside it", 1, ICE, Color(.74, .90, 1), {dmg = 135.0, mag = 5, every = 1.1, slow = 5.0, chill = 3.5, snd = "w_ice", pitch = .6, reserve = 30}, ["spikes", "tank"]],
	Meteor = ["Rifle", "Falling Star", "A meteor lands where the bullet does", 3, Color(1, .5, .2), Color(.90, .50, .32), {dmg = 120.0, mag = 5, every = 1.25, meteor = 4.2, snd = "rifle_shot_bay", pitch = .8, reserve = 30}, ["orb", "vanes"]],
	Smart = ["Rifle", "Smart Alec", "Bullets that steer themselves", 2, Color(.4, 1, .55), Color(.40, .60, .50), {dmg = 27.0, mag = 32, every = .12, spread = 5.0, kick = .5, zoom = 52.0, auto = true, open = true, snd = "w_auto", pitch = 1.35, reserve = 224, bolt = {v = 38.0, home = 9.0, size = .55}}, ["boxmag", "vanes", "reflex"]],
	Grudge = ["Rifle", "The Grudge", "+4% damage for every grey it kills, all run long", 2, Color(1, .3, .3), Color(.42, .22, .24), {dmg = 25.0, mag = 26, every = .13, spread = 1.2, kick = .9, zoom = 46.0, head = 1.9, auto = true, pierce = 0, open = true, grudge = .04, snd = "w_auto", pitch = .8, reserve = 182}, ["boxmag", "blade", "reflex"]],
	# ---- ray gun frame ----
	Sunbeam = ["RayGun", "Sunbeam", "A steady beam that gets hotter the longer it touches", 2, Color(1, .85, .35), Color(1, .84, .50), {dmg = 9.0, mag = 110, every = .05, spread = .0, kick = .0, ramp = .06, thick = .035, snd = "w_beam", quiet = .2, reserve = 550}, ["dish"]],
	Bubble = ["RayGun", "Bubble Wand", "Slow bubbles that burn whatever they drift through", 1, Color(.5, .85, 1), Color(.70, .86, 1), {dmg = 23.0, mag = 10, every = .5, snd = "w_goo", pitch = .7, reserve = 70, auto = false, bolt = {v = 7.0, tick = .22, size = 3.2, life = 5.0}}, ["bell"]],
	Comet = ["RayGun", "Pocket Comet", "One big ball of plasma at a time", 1, Color(.35, 1, .5), Color(.60, .92, .66), {dmg = 95.0, mag = 8, every = .65, kick = 2.4, auto = false, snd = "w_plasma", reserve = 56, bolt = {v = 34.0, blast = 3.2, size = 2.4}}, ["orb", "fins"]],
	Cyclops = ["RayGun", "Cyclops", "A wide blast of light through everyone in front", 2, Color(1, .32, .30), Color(.92, .40, .38), {dmg = 76.0, mag = 10, every = .55, pellets = 7, fan = 20.0, spread = .5, reach = 16.0, pierce = 9, kick = 2.0, auto = false, thick = .04, snd = "w_rail", pitch = 1.5, reserve = 70}, ["dish", "vanes"]],
	Prism = ["RayGun", "Prism", "Splits every shot into five colours", 1, Color(.9, .7, 1), Color(.94, .90, 1), {dmg = 18.0, mag = 20, every = .24, pellets = 5, fan = 9.0, spread = .3, kick = 1.0, rainbow = true, snd = "raygun_fire_bay", pitch = 1.3, reserve = 160, bolt = {v = 46.0, size = .7}}, ["spikes"]],
	Bug = ["RayGun", "Lightning Bug", "Short reach. Arcs through a crowd", 1, ZAP, Color(.56, .64, .95), {dmg = 11.0, mag = 70, every = .06, reach = 15.0, chain = 2, spread = 1.0, kick = .1, bent = true, snd = "w_zap", pitch = 1.4, quiet = .12, reserve = 420}, ["coil", "orb"]],
	IcePick = ["RayGun", "Ice Pick", "A stream of icicles", 1, ICE, Color(.76, .92, 1), {dmg = 19.0, mag = 32, every = .10, slow = 1.6, snd = "w_ice", pitch = 1.4, reserve = 224, bolt = {v = 52.0, size = .75, pierce = 1}}, ["spikes", "fins"]],
	LittleVoid = ["RayGun", "Little Void", "Opens a small black hole where it lands", 3, VOID, Color(.44, .30, .60), {dmg = 40.0, mag = 3, every = 1.6, auto = false, kick = 2.0, snd = "w_void", reserve = 15, bolt = {v = 26.0, hole = 2.2, size = 1.8}}, ["rail", "orb"]],
	Hopscotch = ["RayGun", "Hopscotch", "Jumps from grey to grey to grey", 2, PINK, Color(1, .62, .82), {dmg = 34.0, mag = 18, every = .26, hop = 5, auto = false, kick = 1.0, thick = .02, snd = "raygun_fire_bay", pitch = 1.5, reserve = 126}, ["coil", "vanes"]],
	Swarm = ["RayGun", "Swarm Caller", "Endless little seekers", 3, Color(.95, .55, 1), Color(.74, .44, .86), {dmg = 23.0, mag = 48, every = .075, spread = 9.0, kick = .3, snd = "raygun_fire_bay", pitch = 1.8, reserve = 336, bolt = {v = 22.0, home = 8.0, size = .5}}, ["vanes", "spikes"]],
	Drool = ["RayGun", "Drool", "Acid that sticks, burns and softens them up", 1, ACID, Color(.66, .84, .36), {dmg = 36.0, mag = 14, every = .30, burn = true, mark = true, auto = false, snd = "w_goo", reserve = 98, bolt = {v = 22.0, grav = 9.0, blast = 2.0, size = 1.4}}, ["tank", "bell"]],
	Eraser = ["RayGun", "Mind Eraser", "Stuns whatever it touches", 2, Color(.9, .5, 1), Color(.80, .56, .92), {dmg = 46.0, mag = 14, every = .34, stun = 1.0, mark = true, auto = false, snd = "w_void", pitch = 1.8, reserve = 98, bolt = {v = 40.0, size = 1.3}}, ["dish", "coil"]],
	ComeHere = ["RayGun", "Come Here", "Drags greys to you. Have a plan", 1, Color(.4, 1, .9), Color(.44, .82, .78), {dmg = 13.0, mag = 60, every = .07, pull = .28, reach = 26.0, kick = .1, thick = .03, slow = .5, snd = "w_beam", pitch = .75, quiet = .2, reserve = 300}, ["dish", "rail"]],
	BigBang = ["RayGun", "Big Bang", "One shot. One very large problem", 3, Color(1, .9, .6), Color(1, .88, .62), {dmg = 900.0, mag = 1, every = 1.0, auto = false, kick = 8.0, snd = "w_rocket", pitch = .8, reserve = 8, bolt = {v = 22.0, blast = 7.5, size = 3.4}}, ["orb", "rail", "vanes"]]}
# where things bolt on, in the frame's own centimetres; the barrel points down -z
const AT := {
	Pistol = {tip = -19.6, r = 1.0, low = -2.6, mag = Vector3(0, -12.4, 3.2), mid = -12.0, tail = Vector3(0, -1.5, 1.5), wide = 1.3, dot = Vector3(0, 3.6, -1.5), big = 2.0},
	Revolver = {tip = -21.4, r = 1.1, low = -2.0, mag = Vector3(0, -4.4, -4.0), mid = -13.5, tail = Vector3(0, -2, 3.5), wide = 1.1, dot = Vector3(0, 3.8, -1.0), big = 2.0},
	Shotgun = {tip = -76.6, r = 1.6, low = -4.4, mag = Vector3(0, -7.0, -10.5), mid = -58.0, tail = Vector3(0, -3, 6), wide = 2.1, dot = Vector3(0, 4.6, -14.0), big = 3.2},
	Rifle = {tip = -82.5, r = 1.6, low = -5.0, mag = Vector3(0, -8.6, -10.5), mid = -64.0, tail = Vector3(0, -3, 8), wide = 2.4, dot = Vector3(0, 4.9, -13.0), big = 3.2},
	RayGun = {tip = -22.0, r = 2.2, low = -3.4, mag = Vector3(0, -4.5, -8.0), mid = -15.0, tail = Vector3(0, 0, 9), wide = 3.4, dot = Vector3(0, 7.4, -2.0), big = 3.4}}
const REACH := {long = 11.0, long2 = 9.0, supp = 13.0, brake = 3.4, rail = 12.0, bell = 4.5, dish = 5.0, gat = 6.0, mortar = 3.0, orb = 3.4, torch = 7.0}
static var meshes := {}
static var mats := {}
static func build(base: Dictionary) -> Dictionary: # the five originals first, then everything else on top of its frame
	var out := {}
	for k in base:
		out[k] = base[k].duplicate(true)
		out[k].merge({base = k, tier = {Pistol = 0, Revolver = 0, Shotgun = 0, Rifle = 1, RayGun = 2}[k], col = W if k != "RayGun" else Color(.35, 1, .5), parts = []})
	for k in ROWS:
		var r: Array = ROWS[k]
		var g: Dictionary = base[r[0]].duplicate(true)
		for x in ["bolt", "pierce", "fall"]: g.erase(x)
		g.merge({base = r[0], name = r[1], tag = r[2], tier = r[3], col = r[4], skin = r[5], parts = r[7]}, true)
		if r[0] == "Rifle": g.pierce = 4
		g.merge(r[6], true)
		var tip: float = -AT[r[0]].tip
		var more := 0.0
		for p in r[7]: more = maxf(more, REACH.get(p, 0.0)) if p != "long2" else more + REACH.long2
		g.muzzle = tip + more
		if r[7].has("reflex"): g.sight = AT[r[0]].dot.y
		if g.casing == "hull" and g.has("bolt"): g.casing = ""
		out[k] = g
	return out
static func pick(luck: float, not_: Array, least := 0, most := 3) -> String: # a random gun; better ones turn up later in a run
	var bag := []
	for k in Player.GUNS:
		var t: int = Player.GUNS[k].tier
		if k == "Pistol" or not_.has(k) or t < least or t > most: continue
		bag.append([k, [6.0, 3.5 + luck * .6, 1.4 + luck * .7, .35 + luck * .35][t]])
	var sum: float = bag.reduce(func(a, b): return a + b[1], 0.0)
	var x := randf() * sum
	for b in bag:
		x -= b[1]
		if x <= 0: return b[0]
	return bag[-1][0]
# ---------- models ----------
static func steel(c: Color, view: bool, rough := .34, glow := false) -> StandardMaterial3D:
	var key := "%s%s%s%s" % [c.to_html(), view, rough, glow]
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = .85 if not glow else 0.0
	m.roughness = rough
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.4
	if view: near(m)
	mats[key] = m
	return m
static func near(m: StandardMaterial3D) -> void: # same lens and depth squeeze as the rest of the hands
	m.use_fov_override = true
	m.fov_override = 60
	m.use_z_clip_scale = true
	m.z_clip_scale = .22
static func stain(m: StandardMaterial3D, c: Color, glow: Color) -> StandardMaterial3D:
	var key := "%d%s%s" % [m.get_instance_id(), c.to_html(), glow.to_html()]
	if mats.has(key): return mats[key]
	var q: StandardMaterial3D = m.duplicate()
	if m.resource_name == "RayPlasma":
		q.albedo_color = glow
		q.emission = glow
	else: q.albedo_color = Color(m.albedo_color.r * c.r, m.albedo_color.g * c.g, m.albedo_color.b * c.b, m.albedo_color.a)
	mats[key] = q
	return q
static func ready_up(k: String, view: bool) -> bool: # true if there was something to build
	var key := "%s%s" % [k, view]
	if meshes.has(key) or Player.GUNS[k].parts.is_empty(): return false
	meshes[key] = _forge(Player.GUNS[k], view)
	return true
## Turn a frame into the gun called k: tint it, hide what it does not use, bolt on the extras.
static func wear(gun: Node3D, k: String, view: bool) -> void:
	var g: Dictionary = Player.GUNS[k]
	for c in gun.get_children(): if c.name.begins_with("Extra"):
		gun.remove_child(c)
		c.queue_free()
	var scope := gun.find_child("Rifle_p_138", true, false)
	if scope: scope.visible = not g.has("open")
	for m: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is QuadMesh and m.material_override: continue
		if not m.has_meta("mats"):
			var l := []
			for i in m.mesh.get_surface_count(): l.append(m.get_active_material(i))
			m.set_meta("mats", l)
		var l2: Array = m.get_meta("mats")
		for i in l2.size():
			var o := l2[i] as StandardMaterial3D
			var plain: bool = o == null or not g.has("skin") or o.resource_name in ["material_1", "material_11", "material_2", "RayGlass", "RayRubber"] or o.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			m.set_surface_override_material(i, o if plain else stain(o, g.skin, g.col))
	if g.parts.is_empty(): return
	var ex := Node3D.new()
	ex.name = "Extra"
	gun.add_child(ex)
	var key := "%s%s" % [k, view]
	ready_up(k, view)
	for i in 2:
		if meshes[key][i] == null: continue
		var m := MeshInstance3D.new()
		m.mesh = meshes[key][i]
		m.name = ["Fixed", "Turning"][i]
		ex.add_child(m)
		if view:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.layers = 2
			m.extra_cull_margin = 4
static func _forge(g: Dictionary, view: bool) -> Array:
	var a: Dictionary = AT[g.base]
	var skin: Color = g.skin
	var kit := {hull = steel(skin.darkened(.35), view), dark = steel(Color(.10, .105, .115).lerp(skin, .08), view, .42), glow = steel(g.col, view, .3, true)}
	if g.col == W: kit.glow = steel(Color(1, .62, .22), view, .3, true)
	var out := []
	var sets := [{}, {}] # fixed, turning
	var tool := func(part: int, mat: String, mesh: PrimitiveMesh, x: Transform3D) -> void:
		if not sets[part].has(mat): sets[part][mat] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
		var s: Array = sets[part][mat]
		var arr := mesh.get_mesh_arrays()
		var ids: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var from: int = s[0].size()
		for i in ids.size(): ids[i] += from
		s[0].append_array(x * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		s[1].append_array(Transform3D(x.basis, Vector3.ZERO) * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		s[2].append_array(ids)
	var rod := func(mat: String, r0: float, r1: float, from: Vector3, to: Vector3, part := 0) -> void: # a round bar, r0 at from
		var c := CylinderMesh.new()
		c.bottom_radius = r0
		c.top_radius = r1
		c.height = from.distance_to(to)
		c.radial_segments = 28
		c.rings = 1
		var d := (to - from).normalized()
		tool.call(part, mat, c, Transform3D(Basis(Quaternion(Vector3.UP, d)) if d.dot(Vector3.UP) > -.99 else Basis(Vector3.RIGHT, PI), (from + to) / 2))
	var hoop := func(mat: String, r: float, t: float, at: Vector3, part := 0) -> void:
		var c := TorusMesh.new()
		c.inner_radius = r - t
		c.outer_radius = r + t
		c.rings = 32
		c.ring_segments = 10
		tool.call(part, mat, c, Transform3D(Basis(Vector3.RIGHT, PI / 2), at))
	var slab := func(mat: String, z: Vector3, at: Vector3, turn := Basis(), part := 0) -> void:
		var c := BoxMesh.new()
		c.size = z
		tool.call(part, mat, c, Transform3D(turn, at))
	var tip: float = a.tip
	var r: float = a.r
	for p in g.parts:
		match p:
			"long":
				rod.call("hull", r * .8, r * .72, Vector3(0, 0, tip + 1), Vector3(0, 0, tip - 11))
				for i in 3: hoop.call("dark", r * .85, r * .16, Vector3(0, 0, tip - 1.5 - i * 4.2))
			"long2":
				rod.call("hull", r * .72, r * .66, Vector3(0, 0, tip - 11), Vector3(0, 0, tip - 20))
				rod.call("dark", r * .95, r * .95, Vector3(0, 0, tip - 17.5), Vector3(0, 0, tip - 20.2))
			"supp":
				rod.call("dark", r * 1.55, r * 1.55, Vector3(0, -.25, tip + .5), Vector3(0, -.25, tip - 12.6))
				for i in 5: hoop.call("hull", r * 1.55, r * .09, Vector3(0, -.25, tip - 1.4 - i * 2.4))
			"brake":
				rod.call("dark", r * 1.15, r * 1.15, Vector3(0, 0, tip + .4), Vector3(0, 0, tip - 3.4))
				for i in 2: slab.call("hull", Vector3(r * 3.0, r * 1.2, .7), Vector3(0, 0, tip - .9 - i * 1.5))
			"twin":
				var y := -r * 2.0 if g.base != "Shotgun" else 0.0
				var x := 0.0 if g.base != "Shotgun" else r * 2.05
				rod.call("hull", r * .95, r * .95, Vector3(x, y, a.mid + 8), Vector3(x, y, tip))
				if x: rod.call("hull", r * .95, r * .95, Vector3(-x, y, a.mid + 8), Vector3(-x, y, tip))
				rod.call("dark", r * .6, r * .6, Vector3(x, y, tip + .2), Vector3(x, y, tip - .15))
				slab.call("dark", Vector3(maxf(2 * x, r * 1.6) + r, maxf(-y, r * 1.2) + r, 1.6), Vector3(0, y / 2 - .3, tip + 3.5))
			"gat":
				for i in 6:
					var q := Vector3(cos(i * TAU / 6), sin(i * TAU / 6), 0) * r * 1.25
					rod.call("hull", r * .46, r * .46, q + Vector3(0, 0, tip + 26), q + Vector3(0, 0, tip - 6), 1)
				for z in [tip - 4, tip + 8, tip + 22]: rod.call("dark", r * 1.95, r * 1.95, Vector3(0, 0, z), Vector3(0, 0, z - 1.4), 1)
				hoop.call("glow", r * 1.95, .16, Vector3(0, 0, tip + 20), 1)
			"drum":
				var c: Vector3 = a.mag + Vector3(0, -2.0, 0)
				var q := 4.4 if g.base in ["Pistol", "Revolver"] else 6.4
				rod.call("dark", q, q, c + Vector3(-2.3, 0, 0), c + Vector3(2.3, 0, 0))
				for s in [-1, 1]:
					rod.call("hull", q * .72, q * .6, c + Vector3(2.3 * s, 0, 0), c + Vector3(2.8 * s, 0, 0))
					rod.call("glow", q * .2, q * .2, c + Vector3(2.8 * s, 0, 0), c + Vector3(2.95 * s, 0, 0))
				slab.call("dark", Vector3(1.9, 5, 3.2), a.mag + Vector3(0, 2.2, 0))
			"stick":
				for i in 4: slab.call("dark", Vector3(1.7, 3.0, 3.6), a.mag + Vector3(0, -.8 - i * 2.4, -i * i * .22), Basis(Vector3.RIGHT, .10 * i))
				slab.call("hull", Vector3(2.0, .7, 4.0), a.mag + Vector3(0, -9.7, -2.2), Basis(Vector3.RIGHT, .32))
			"boxmag":
				for i in 5: slab.call("dark", Vector3(2.1, 3.0, 6.0), a.mag + Vector3(0, 1.6 - i * 2.5, -i * i * .28), Basis(Vector3.RIGHT, .085 * i))
				slab.call("hull", Vector3(2.5, .8, 6.5), a.mag + Vector3(0, -9.6, -4.8), Basis(Vector3.RIGHT, .36))
			"stock":
				for y in [-.2, -2.0]: rod.call("dark", .32, .32, a.tail + Vector3(0, y, 0), a.tail + Vector3(0, y - 1, 13))
				slab.call("hull", Vector3(1.8, 6.5, 1.1), a.tail + Vector3(0, -2.8, 13.2))
			"coil":
				for i in 5: hoop.call("glow", r * 1.42, r * .15, Vector3(0, 0, a.mid + 4 - i * (2.4 if g.base in ["Pistol", "Revolver", "RayGun"] else 5.0)))
				for s in [-1, 1]: rod.call("dark", .22, .22, Vector3(r * 1.55 * s, 0, a.mid + 5), Vector3(r * 1.55 * s, 0, tip + 1))
			"fins":
				for i in 6: slab.call("hull", Vector3(a.wide * 2.5, .28, 1.0), Vector3(0, -.5, a.mid + 3 - i * 1.7))
				for s in [-1, 1]: slab.call("glow", Vector3(.14, .22, 9), Vector3(a.wide * 1.0 * s, -.1, a.mid - 1.2))
			"tube":
				for s in [-1, 1]:
					rod.call("glow", .42, .42, Vector3(a.wide * 1.12 * s, -.3, a.mid + 6), Vector3(a.wide * 1.12 * s, -.3, a.mid - 4))
					for z in [6, 1, -4]: rod.call("dark", .62, .62, Vector3(a.wide * 1.12 * s, -.3, a.mid + z + .4), Vector3(a.wide * 1.12 * s, -.3, a.mid + z - .4))
			"rail":
				for s in [-1, 1]:
					slab.call("hull", Vector3(.8, r * 1.5, 24), Vector3(r * 1.1 * s, 0, tip))
					slab.call("glow", Vector3(.12, r * .8, 22), Vector3(r * 1.1 * s - .45 * s, 0, tip - .4))
				for i in 3: slab.call("dark", Vector3(r * 3.2, .5, 1.0), Vector3(0, -r * .9, tip + 8 - i * 8))
			"dish":
				rod.call("hull", r * .7, r * 2.0, Vector3(0, -.2, tip + 1), Vector3(0, -.2, tip - 3.6))
				hoop.call("glow", r * 1.95, .2, Vector3(0, -.2, tip - 3.7))
				rod.call("glow", .45, .1, Vector3(0, -.2, tip - 3), Vector3(0, -.2, tip - 6))
			"bell":
				rod.call("hull", r * .95, r * 1.75, Vector3(0, 0, tip + 1), Vector3(0, 0, tip - 4.4))
				hoop.call("dark", r * 1.72, .2, Vector3(0, 0, tip - 4.4))
				rod.call("dark", r * 1.4, r * 1.4, Vector3(0, 0, tip - 4.3), Vector3(0, 0, tip - 4.45))
			"torch":
				rod.call("hull", r * 1.25, r * 1.25, Vector3(0, 0, a.mid + 6), Vector3(0, 0, tip + 2))
				for i in 9: hoop.call("dark", r * 1.3, r * .10, Vector3(0, 0, a.mid + 4 - i * 2.0))
				rod.call("dark", r * .8, r * 1.5, Vector3(0, 0, tip + 2), Vector3(0, 0, tip - 4))
				rod.call("dark", r * 1.62, r * 1.62, Vector3(0, 0, tip - 4), Vector3(0, 0, tip - 7))
				for i in 8:
					var q := Vector3(cos(i * TAU / 8), sin(i * TAU / 8), 0) * r * 1.64
					rod.call("glow", .28, .28, q + Vector3(0, 0, tip - 4.6), q + Vector3(0, 0, tip - 6.4))
				rod.call("hull", .3, .3, Vector3(0, -r * 2.0, a.mid + 2), Vector3(0, -r * 2.0, tip - 5))
				rod.call("glow", .5, .12, Vector3(0, -r * 2.0, tip - 5), Vector3(0, -r * 1.5, tip - 8))
				rod.call("hull", 2.9, 2.9, Vector3(-5.2, .6, a.mid + 26), Vector3(-5.2, .6, a.mid + 4))
				for z in [26.4, 15.0, 3.6]: rod.call("dark", 3.1, 3.1, Vector3(-5.2, .6, a.mid + z + .7), Vector3(-5.2, .6, a.mid + z - .7))
				rod.call("glow", .5, .5, Vector3(-5.2, 3.6, a.mid + 23), Vector3(-5.2, 3.6, a.mid + 7))
				rod.call("dark", .7, .7, Vector3(-5.2, .6, a.mid + 4), Vector3(-1.4, 0, a.mid - 4))
			"mortar":
				var q: float = a.big
				rod.call("hull", q, q, Vector3(0, -q * .35, a.mid + 5), Vector3(0, -q * .35, tip - 3))
				rod.call("dark", q * .82, q * .82, Vector3(0, -q * .35, tip - 2.6), Vector3(0, -q * .35, tip - 3.1))
				for z in [tip - 2.4, (tip + a.mid) / 2, a.mid + 4]: hoop.call("dark", q * 1.02, q * .09, Vector3(0, -q * .35, z))
				hoop.call("glow", q * 1.02, .14, Vector3(0, -q * .35, tip - 1))
			"tank":
				for s in [-1, 1]:
					var c := Vector3(1.5 * s, a.low - 1.4, a.mid)
					rod.call("glow", 1.05, 1.05, c + Vector3(0, 0, 4.5), c + Vector3(0, 0, -4.5))
					for z in [4.6, 0, -4.6]: rod.call("dark", 1.25, 1.25, c + Vector3(0, 0, z + .5), c + Vector3(0, 0, z - .5))
			"blade":
				slab.call("hull", Vector3(.35, 1.9, 15), Vector3(0, a.low + .4, tip - 3.5))
				slab.call("hull", Vector3(.35, 1.35, 1.35), Vector3(0, a.low + .4, tip - 11), Basis(Vector3.RIGHT, PI / 4))
				slab.call("glow", Vector3(.12, .16, 14), Vector3(0, a.low - .6, tip - 3.4))
			"reflex":
				var c: Vector3 = a.dot
				var w := 1.45
				for s in [-1, 1]: slab.call("dark", Vector3(.26, 2.9, 1.5), c + Vector3(w * s, -.1, 0))
				slab.call("dark", Vector3(w * 2 + .26, .26, 1.5), c + Vector3(0, 1.4, 0))
				slab.call("dark", Vector3(w * 2 + .3, .5, 3.6), c + Vector3(0, -1.6, .6))
				slab.call("glow", Vector3(.14, .14, .05), c)
				slab.call("dark", Vector3(1.2, maxf(.2, c.y - 2.4), 2.4), c + Vector3(0, -(c.y - 2.4) / 2 - 1.7, .6))
			"bow":
				for s in [-1, 1]:
					slab.call("hull", Vector3(9, .7, 1.4), Vector3(4.4 * s, -.6, tip + 13), Basis(Vector3.UP, -.35 * s))
					slab.call("hull", Vector3(8, .55, 1.0), Vector3(12 * s, -.6, tip + 17.5), Basis(Vector3.UP, -.72 * s))
					rod.call("glow", .10, .10, Vector3(15 * s, -.6, tip + 20), Vector3(0, -.6, tip + 30))
				rod.call("glow", .3, .3, Vector3(0, r + .7, tip + 30), Vector3(0, r + .7, tip + 1))
			"spikes":
				for i in 7:
					var q := i * 2.4
					var d := Vector3(cos(q) * .8, -absf(sin(q)) * .9 - .1, -.7).normalized()
					var o := Vector3(0, 0, a.mid + 5 - i * 2.2)
					rod.call("glow", .55, .02, o + d * r * .7, o + d * (r + 2.2 + (i % 3) * .9))
			"orb":
				var s := SphereMesh.new()
				s.radius = r * .85
				s.height = r * 1.7
				s.radial_segments = 24
				s.rings = 12
				tool.call(0, "glow", s, Transform3D(Basis(), Vector3(0, 0, tip - 2.2)))
				for i in 3:
					var q := Vector3(cos(i * TAU / 3 - PI / 2), sin(i * TAU / 3 - PI / 2), 0)
					rod.call("hull", .3, .14, q * r * 1.0 + Vector3(0, 0, tip + 1), q * r * 1.2 + Vector3(0, 0, tip - 3.4))
			"saw":
				rod.call("hull", 3.4, 3.4, Vector3(0, -1.9, tip + 1), Vector3(0, -2.1, tip + 1), 0)
				for i in 10:
					var q := i * TAU / 10
					slab.call("hull", Vector3(1.0, .2, 1.0), Vector3(cos(q) * 3.5, -2.0, tip + 1 + sin(q) * 3.5), Basis(Vector3.UP, q + PI / 4))
				rod.call("glow", 1.2, 1.2, Vector3(0, -1.8, tip + 1), Vector3(0, -2.2, tip + 1))
			"shroud":
				rod.call("dark", r * 1.35, r * 1.35, Vector3(0, 0, a.mid + 5), Vector3(0, 0, tip + 1.2))
				for i in 6:
					for s in [-1, 1]: rod.call("glow", .34, .34, Vector3(r * 1.28 * s, 0, lerpf(a.mid + 3, tip + 3, i / 5.0)), Vector3(r * 1.4 * s, 0, lerpf(a.mid + 3, tip + 3, i / 5.0)))
			"vanes":
				for s in [-1, 1]:
					slab.call("hull", Vector3(4.6, .3, 6.5), Vector3((a.wide + 2.0) * s, -.6, a.mid + 1), Basis(Vector3.UP, .42 * s) * Basis(Vector3.BACK, .3 * s))
					slab.call("glow", Vector3(4.4, .12, .3), Vector3((a.wide + 2.0) * s, -.5, a.mid - 2.6), Basis(Vector3.UP, .42 * s) * Basis(Vector3.BACK, .3 * s))
	for s in sets:
		if s.is_empty():
			out.append(null)
			continue
		var m := ArrayMesh.new()
		for k in s:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = s[k][0]
			arr[Mesh.ARRAY_NORMAL] = s[k][1]
			arr[Mesh.ARRAY_INDEX] = s[k][2]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			m.surface_set_material(m.get_surface_count() - 1, kit[k])
		out.append(m)
	return out
