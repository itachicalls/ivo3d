extends Node
## The score follows the country, the air follows the architecture. Neither
## restarts when walking through a door to a room with the same recording.

const ROOT := "res://assets/audio/"
const ROOMS := {
	"title": ["moment", "orchard"], "conservatory": ["moment", "hall"],
	"descent": ["penumbra", "orchard"], "glade": ["penumbra", "orchard"],
	"tombs": ["stone", "tombs"], "bridge": ["unraveling", "orchard"],
	"pear": ["katabasis", "tombs"], "weir": ["rest", "aviary"],
	"nave": ["rest", "aviary"], "loft": ["rest", "aviary"],
	"choir": ["anabasis", "aviary"], "ink": ["stone", "hall"],
	"ribs": ["katabasis", "tombs"], "salt": ["unraveling", "hall"],
	"nursery": ["penumbra", "hall"], "canopy": ["anabasis", "orchard"],
	"breath": ["katabasis", "orchard"], "counterglass": ["unraveling", "orchard"],
	"credits": ["wildflowers", "orchard"],
}
const LEVEL_DB := {
	"step_soil": -15, "step_stone": -14, "step_wet": -12, "step_wood": -13,
	"jump": -11, "land": -9, "strike_1": -7, "strike_2": -7, "strike_3": -5,
	"hit": -5, "shatter": -4, "clang": -5, "hurt": -4, "guard_up": -10,
	"guard_block": -5, "throw": -8, "shard_take": -8, "beam_on": -12, "flutter": -14,
	"vine_let": -10, "bell": -5, "calm": -5, "mirror": -5, "revise": -4, "birth": -3,
	"gate": -5, "seed": -5, "page": -12, "ui_move": -14, "ui_ok": -11, "ui_back": -12,
	"whisper": -14, "coat": -10, "letter": -10, "splash": -5, "thaw": -9, "ring_let": -10,
	"pane_dark": -4, "pane_listen": -8, "verger_bell": -9, "wick_voice": -13,
	"wick_spit": -9, "wick_pounce": -9, "wick_hurt": -8, "mantis_voice": -8,
	"pear_root": -5, "pear_hit": -4, "beetle_voice": -11, "moth_voice": -15,
	"gull_cry": -10, "gull_dive": -8, "gull_far": -17, "wing": -12,
	"heron_voice": -10, "bell_ring": -5, "chor_cry": -4,
}
const TUNED := [
	"bell", "calm", "fruit", "mirror", "birth", "flower", "glint", "ui_ok", "beam_on",
	"seed", "span", "revise", "pane_dark", "pane_listen", "verger_bell", "bell_ring",
	"chor_song", "freeze", "ring_catch",
]


class Bed:
	# One slot per distinct recording, allocated on demand. Departed streams
	# are released. Reversing direction mid-transition reuses a playing slot.
	var voices := {}
	var positions := {}
	var target := ""
	var phase := 0.0

	func turn(parent: Node, path: String) -> void:
		if path == target:
			return
		if not voices.has(path):
			if not ResourceLoader.exists(path):
				return
			var track := load(path) as AudioStreamOggVorbis
			if track == null:
				return
			track.loop = true
			var player := AudioStreamPlayer.new()
			parent.add_child(player)
			player.stream = track
			player.volume_linear = 0.0
			player.play(float(positions.get(path, 0.0)))
			voices[path] = {"player": player, "power": 0.0, "start": 0.0}
		target = path
		phase = 0.0
		for voice: Dictionary in voices.values():
			voice.start = voice.power

	func mix_bed(step: float, gain: float) -> void:
		phase = minf(1.0, phase + step)
		# Interpolate power, not dB; even a three-way interruption sums to one.
		var weight := 0.5 - 0.5 * cos(PI * phase)
		for path: String in voices.keys():
			var voice: Dictionary = voices[path]
			var player: AudioStreamPlayer = voice.player
			voice.power = lerpf(voice.start, 1.0 if path == target else 0.0, weight)
			player.volume_linear = gain * sqrt(voice.power)
			if phase >= 1.0 and path != target:
				positions[path] = player.get_playback_position()
				player.stop()
				player.queue_free()
				voices.erase(path)


var _score := Bed.new()
var _air := Bed.new()
var _close: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer3D] = []
var _takes := {}
var _previous := {}
var _last_time := {}
var _rng := RandomNumberGenerator.new()
var _music_gain := 1.0
var _air_gain := 1.0
var _sfx_gain := 1.0
var _held := 0.0
var _silence := 0.0
var _duck_db := 0.0
var _focus_db := 0.0


func _ready() -> void:
	add_to_group("ivo_audio")
	for i in 10:
		var close := AudioStreamPlayer.new()
		add_child(close)
		_close.append(close)
	for i in 16:
		var source := AudioStreamPlayer3D.new()
		source.max_distance = 38.0
		source.unit_size = 7.0
		source.max_db = 0.0
		source.panning_strength = 0.8
		add_child(source)
		_world.append(source)


func configure(options: Dictionary) -> void:
	_music_gain = clampf(float(options.get("music", 1.0)), 0.0, 1.0)
	_air_gain = clampf(float(options.get("air", 1.0)), 0.0, 1.0)
	_sfx_gain = clampf(float(options.get("sfx", 1.0)), 0.0, 1.0)
	for player in _close + _world:
		if player.has_meta("level"):
			player.volume_linear = float(player.get_meta("level")) * _sfx_gain
	_mix(0.0)


func region(room: String, flags: Dictionary = {}) -> void:
	var pair: Array = ROOMS.get(room, ["penumbra", "orchard"])
	var track: String = pair[0]
	if room in ["descent", "glade", "tombs", "bridge", "pear"]:
		if flags.get("cinder_following", false) and not flags.get("maren_witnessed", false):
			track = "hands"
	elif room == "choir" and flags.get("aviary_sung", false):
		track = "rest"
	_score.turn(self, ROOT + "music/" + track + ".ogg")
	_air.turn(self, ROOT + "air/air_" + str(pair[1]) + ".ogg")


func play(cue: String, at: Vector3 = Vector3.INF) -> void:
	if cue == "strike":
		cue = "strike_1"
	if _close.is_empty() or _sfx_gain <= 0.0 or cue != cue.get_file():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_time.get(cue, -100)) < 42:
		return
	if not _takes.has(cue):
		var bank: Array[AudioStream] = []
		for n in range(1, 9):
			var path := ROOT + "sfx/%s_%d.wav" % [cue, n]
			if not ResourceLoader.exists(path):
				break
			bank.append(load(path))
		if bank.is_empty():
			return
		_takes[cue] = bank
	var takes: Array = _takes[cue]
	var pick := _rng.randi_range(0, takes.size() - 1)
	if takes.size() > 1 and pick == int(_previous.get(cue, -1)):
		pick = (pick + _rng.randi_range(1, takes.size() - 1)) % takes.size()
	_previous[cue] = pick
	_last_time[cue] = now
	var pool: Array = _world if at.is_finite() else _close
	# Oldest first, but never steal a ringing bell while an idle slot exists.
	var slot := 0
	for i in pool.size():
		if not pool[i].playing:
			slot = i
			break
	var player: Variant = pool.pop_at(slot)
	pool.append(player)
	player.stop()
	if player is AudioStreamPlayer3D:
		player.global_position = at
	player.stream = takes[pick]
	player.pitch_scale = 1.0 if cue in TUNED else _rng.randf_range(0.96, 1.04)
	var level := db_to_linear(float(LEVEL_DB.get(cue, -7.0)))
	player.set_meta("level", level)
	player.volume_linear = level * _sfx_gain
	player.play()


func hush(seconds: float) -> void:
	_held = maxf(_held, seconds)


func book_focus(paused: bool, speaking: bool) -> void:
	_focus_db = -7.0 if paused else (-4.0 if speaking else 0.0)


func _process(delta: float) -> void:
	_mix(delta)


func _mix(delta: float) -> void:
	_duck_db = move_toward(_duck_db, _focus_db, 17.0 * delta)
	_silence = move_toward(_silence, 1.0 if _held > 0.0 else 0.0, delta * (5.0 if _held > 0.0 else 0.75))
	_held = maxf(0.0, _held - delta)
	_score.mix_bed(delta / 3.2, _music_gain * db_to_linear(-8.0 + _duck_db - 61.0 * _silence))
	_air.mix_bed(delta / 2.4, _air_gain * db_to_linear(-7.0 + 0.7 * _duck_db - 56.0 * _silence))
