extends Node
## Dynamic orchestral-style music (autoload: Music), synthesised in code on a background
## thread. Four layers loop in sync; combat intensity fades them in and out:
##   strings pad (always) -> tremolo strings (alert) -> war drums (fight) -> brass (heavy fight)
## Intensity rises with kills and attacks and drifts back down on its own.

const RATE := 16000
const LOOP := 12.0  ## seconds; four chords of three seconds
const ROOTS := [220.0, 174.61, 261.63, 196.0]  ## A F C G
const CHORDS := [[1.0, 1.2, 1.5, 2.0], [1.0, 1.25, 1.5, 2.0], [1.0, 1.25, 1.5, 2.0], [1.0, 1.25, 1.5, 2.0]]

## Intensity at which each layer starts to be heard.
## Layers: 0 strings pad, 1 tremolo, 2 drums, 3 brass, 4 calm piano, 5 battle piano, 6 heavy drums.
## The calm piano plays in quiet times and fades out as a fight builds; the battle layers take over.
const THRESHOLDS := [0.0, 0.2, 0.4, 0.65, 0.0, 0.55, 0.82]
const LAYER_DB := [-12.0, -16.0, -10.0, -13.0, -7.0, -8.0, -8.0]

var intensity := 0.1  ## smoothed value 0..1
var floor_level := 0.1
var _target := 0.1
var _players: Array[AudioStreamPlayer] = []
var _thread: Thread
var _ready_layers: Array = []
var _started := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_thread = Thread.new()
	_thread.start(_build_layers)
	EventBus.enemy_killed.connect(func(_t): bump(0.16))
	EventBus.hit_landed.connect(func(): bump(0.02))
	EventBus.base_attacked.connect(func(_s): bump(1.0))
	EventBus.wave_started.connect(func(_w): floor_level = 0.6; bump(0.5))
	EventBus.wave_cleared.connect(func(_w): floor_level = 0.15)
	EventBus.mission_started.connect(func(_m): floor_level = 0.35; bump(0.3))
	EventBus.mission_completed.connect(func(_m, _s): floor_level = 0.1)
	EventBus.mission_abandoned.connect(func(_m): floor_level = 0.1)


func _exit_tree() -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()


## Push the intensity up for a moment (0..1).
func bump(amount: float) -> void:
	_target = clampf(maxf(_target, floor_level) + amount, 0.0, 1.0)


func set_floor(level: float) -> void:
	floor_level = clampf(level, 0.0, 1.0)


func _process(delta: float) -> void:
	_target = move_toward(_target, floor_level, delta * 0.06)
	intensity = move_toward(intensity, _target, delta * (0.8 if _target > intensity else 0.2))
	if not _started:
		if _thread != null and not _thread.is_alive() and _thread.is_started():
			var layers: Array = _thread.wait_to_finish()
			_start(layers)
		return
	for i in _players.size():
		var t := 1.0
		if i == 4:
			t = 1.0 - smoothstep(0.3, 0.6, intensity)
		elif i > 0:
			t = smoothstep(THRESHOLDS[i], THRESHOLDS[i] + 0.2, intensity)
		_players[i].volume_db = lerpf(-60.0, LAYER_DB[i], t) if t > 0.001 else -80.0


func _start(layers: Array) -> void:
	_started = true
	for layer in layers:
		var player := AudioStreamPlayer.new()
		player.stream = layer
		player.bus = "Music"
		player.volume_db = -80.0
		add_child(player)
		_players.append(player)
	for player in _players:
		player.play()


# --- Synthesis (runs on a thread) ---

func _build_layers() -> Array:
	var n := int(LOOP * RATE)
	return [_loop_wav(_pad(n)), _loop_wav(_tremolo(n)), _loop_wav(_drums(n)), _loop_wav(_brass(n)),
			_loop_wav(_piano_calm(n)), _loop_wav(_piano_battle(n)), _loop_wav(_heavy_drums(n))]


func _loop_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := Synth.to_wav(samples, RATE)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples.size()
	return wav


## Frequency snapped so a whole number of cycles fit in the loop (no click at the seam).
func _snap(f: float) -> float:
	return roundf(f * LOOP) / LOOP


## Weight of chord k at time t, a smooth bump 6 s wide that wraps around the loop.
func _chord_env(k: int, t: float) -> float:
	var centre := 3.0 * k + 1.5
	var d := absf(fposmod(t - centre + LOOP * 0.5, LOOP) - LOOP * 0.5)
	return clampf(1.0 - d / 3.0, 0.0, 1.0)


func _pad(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 4:
		var freqs: Array = []
		for ratio in CHORDS[k]:
			freqs.append(_snap(ROOTS[k] * ratio))
		var bass := _snap(ROOTS[k] * 0.5)
		for i in n:
			var t := float(i) / RATE
			var env := _chord_env(k, t)
			if env <= 0.0:
				continue
			env = env * env * (3.0 - 2.0 * env)
			var s := sin(TAU * bass * t) * 0.5
			for f in freqs:
				# Two slightly detuned partials + an octave give a string-section shimmer.
				s += sin(TAU * f * t) * 0.18 + sin(TAU * (f + 1.0 / LOOP * 2.0) * t) * 0.14 + sin(TAU * f * 2.0 * t) * 0.05
			out[i] += s * env * 0.45
	return out


func _tremolo(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 4:
		var f := _snap(ROOTS[k] * 3.0)
		var f2 := _snap(ROOTS[k] * 3.75)
		for i in n:
			var t := float(i) / RATE
			var env := _chord_env(k, t)
			if env <= 0.0:
				continue
			var trem := 0.5 + 0.5 * sin(TAU * 8.0 * t)
			out[i] += (sin(TAU * f * t) + sin(TAU * f2 * t)) * 0.3 * trem * env
	return out


func _drums(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var beats := 24  # 120 bpm over 12 s
	for b in beats:
		var accent := 1.0 if b % 4 == 0 else (0.6 if b % 2 == 0 else 0.0)
		if b % 8 == 7:
			accent = 0.8  # fill before the bar
		if accent <= 0.0:
			continue
		var start := int(float(b) * 0.5 * RATE)
		for i in int(0.45 * RATE):
			var idx := start + i
			if idx >= n:
				break
			var t := float(i) / RATE
			var f := lerpf(110.0, 48.0, minf(t * 8.0, 1.0))
			out[idx] += (sin(TAU * f * t) * exp(-t * 7.0) * 0.9 + rng.randf_range(-1.0, 1.0) * exp(-t * 60.0) * 0.25) * accent
	return out


func _brass(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 4:
		var root := _snap(ROOTS[k])
		var fifth := _snap(ROOTS[k] * 1.5)
		var start := int(3.0 * k * RATE)
		for i in int(2.6 * RATE):
			var idx := start + i
			if idx >= n:
				break
			var t := float(i) / RATE
			# Slow swell then release: a horn call on each chord.
			var env := minf(t / 0.35, 1.0) * exp(-maxf(t - 0.6, 0.0) * 1.6)
			var s := 0.0
			for h in range(1, 6):
				s += sin(TAU * root * h * t) / float(h) + sin(TAU * fifth * h * t) / float(h) * 0.6
			out[idx] += s * env * 0.28
	return out


# --- Piano (stage 96) ---

## One piano note mixed into out at time start (seconds). It wraps past the loop end so the seam is clean.
func _note(out: PackedFloat32Array, start: float, freq: float, length: float, vol: float) -> void:
	var n := out.size()
	var first := int(start * RATE)
	var count := int(length * RATE)
	for i in count:
		var t := float(i) / RATE
		var env := minf(t / 0.006, 1.0)
		var s := 0.0
		for h in range(1, 7):
			s += sin(TAU * freq * float(h) * t * (1.0 + 0.0004 * float(h * h))) * exp(-t * (2.2 + float(h) * 0.9)) / float(h)
		out[(first + i) % n] += s * env * vol


## Calm: slow rolling arpeggios in the left hand with a singing melody on top (A minor, F, C, G).
func _piano_calm(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var pattern := [0, 1, 2, 3, 2, 1, 2, 1]
	var melody := [
		[[0.0, 3, 1.4], [1.5, 2, 0.7], [2.25, 3, 0.7]],
		[[0.0, 2, 1.4], [1.5, 3, 0.7], [2.25, 2, 0.7]],
		[[0.0, 3, 1.4], [1.5, 2, 0.7], [2.25, 1, 0.7]],
		[[0.0, 2, 1.4], [1.5, 1, 0.7], [2.25, 0, 0.7]],
	]
	for k in 4:
		var base := 3.0 * float(k)
		var ratios: Array = CHORDS[k]
		_note(out, base, ROOTS[k] * 0.5, 2.8, 0.34)
		for j in 8:
			_note(out, base + 0.375 * float(j), ROOTS[k] * float(ratios[pattern[j]]), 1.6, 0.16)
		for m in melody[k]:
			_note(out, base + float(m[0]), ROOTS[k] * 2.0 * float(ratios[int(m[1])]), 2.2, 0.2)
	return out


## Battle: a hard driving sixteenth-note ostinato with octave bass hits.
func _piano_battle(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 4:
		var base := 3.0 * float(k)
		var ratios: Array = CHORDS[k]
		for j in 24:
			var t0 := base + 0.125 * float(j)
			var step := j % 4
			if step == 0:
				_note(out, t0, ROOTS[k] * 0.5, 0.5, 0.36)
				_note(out, t0, ROOTS[k], 0.5, 0.26)
			else:
				var r: float = float(ratios[(floori(float(j) / 4.0) + step) % 4])
				_note(out, t0, ROOTS[k] * 2.0 * r, 0.3, 0.17)
	return out


## Double-time kick with a backbeat crack: the top of the fight.
func _heavy_drums(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for b in 48:
		var start := int(float(b) * 0.25 * RATE)
		var snare := b % 4 == 2
		for i in int(0.3 * RATE):
			var t := float(i) / RATE
			var v := 0.0
			if snare:
				v = rng.randf_range(-1.0, 1.0) * exp(-t * 22.0) * 0.55 + sin(TAU * 190.0 * t) * exp(-t * 28.0) * 0.3
			else:
				v = sin(TAU * lerpf(95.0, 45.0, minf(t * 10.0, 1.0)) * t) * exp(-t * 9.0) * 0.8
			out[(start + i) % n] += v
	return out
