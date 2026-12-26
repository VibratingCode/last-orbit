class_name Sfx extends Node
## Plays a random take of a sound, never the same one twice running.
static var me: Sfx
var takes := {}
var last := {}
var calm := AudioStreamPlayer.new()
var hot := AudioStreamPlayer.new()
var heat := 0.0
var want := 0.0
func _init():
	me = self
	process_mode = PROCESS_MODE_ALWAYS
func _ready():
	for f in ResourceLoader.list_directory("res://sounds"):
		if f.ends_with(".wav"):
			var n := f.get_basename()
			var k := n.substr(0, n.rfind("_"))
			if not takes.has(k): takes[k] = []
			takes[k].append(load("res://sounds/" + f))
	for p in [[calm, "calm"], [hot, "hot"]]:
		var s: AudioStreamWAV = load("res://music/%s.wav" % p[1])
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		p[0].stream = s
		p[0].bus = &"Music"
		add_child(p[0])
	calm.volume_db = -4
	hot.volume_db = -60
	calm.play()
	hot.play()
func _process(d):
	heat = move_toward(heat, want, d * (.9 if want > heat else .25))
	hot.volume_db = linear_to_db(maxf(.001, heat)) - 5
func pick(k: String) -> AudioStream:
	if not takes.has(k):
		push_warning("no sound " + k)
		return null
	var l: Array = takes[k]
	var i := randi() % l.size()
	if l.size() > 1 and i == last.get(k, -1): i = (i + 1) % l.size()
	last[k] = i
	return l[i]
static func play(k: String, db := 0.0, pitch := 1.0) -> void:
	var s := me.pick(k)
	if s == null: return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(.985, 1.015)
	p.bus = &"Sfx"
	p.finished.connect(p.queue_free)
	me.add_child(p)
	p.play()
static func at(k: String, pos: Vector3, db := 0.0, pitch := 1.0, reach := 9.0) -> void:
	var s := me.pick(k)
	if s == null or Game.me == null or Game.me.stage == null: return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = reach
	p.max_db = 3
	p.pitch_scale = pitch * randf_range(.97, 1.03)
	p.bus = &"Sfx"
	p.finished.connect(p.queue_free)
	Game.me.stage.add_child(p)
	p.global_position = pos
	p.play()
