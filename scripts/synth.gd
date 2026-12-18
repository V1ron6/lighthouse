class_name Synth
extends RefCounted
## Builds sound effects from maths, so the game needs no audio files. Every recipe takes a
## random generator, so each call gives a slightly different variant.

const RATE := 22050


static func to_wav(samples: PackedFloat32Array, rate: int = RATE) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


## Noise burst plus a falling tone. The basis of most shots and impacts.
static func _blast(rng: RandomNumberGenerator, dur: float, noise_decay: float, noise_amp: float,
		f_start: float, f_end: float, tone_decay: float, tone_amp: float, square: bool = false) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	var smooth := rng.randf_range(0.35, 0.8)
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f_start, f_end, clampf(t / dur, 0.0, 1.0))
		phase += TAU * f / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), smooth)
		var tone := sin(phase)
		if square:
			tone = signf(tone) * 0.6 + tone * 0.4
		out[i] = lp * exp(-t * noise_decay) * noise_amp + tone * exp(-t * tone_decay) * tone_amp
	return out


static func make(kind: String, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var j := rng.randf_range(0.85, 1.2)  # per-variant pitch/time jitter
	match kind:
		"rifle":
			return to_wav(_blast(rng, 0.2, 26.0, 0.7, 1000.0 * j, 160.0, 18.0, 0.55))
		"carbine":
			return to_wav(_blast(rng, 0.12, 40.0, 0.5, 1500.0 * j, 300.0, 30.0, 0.5, true))
		"scatter":
			return to_wav(_blast(rng, 0.3, 14.0, 0.95, 500.0 * j, 90.0, 12.0, 0.5))
		"cannon":
			return to_wav(_blast(rng, 0.38, 11.0, 0.7, 320.0 * j, 45.0, 7.0, 0.85, true))
		"turret":
			return to_wav(_blast(rng, 0.14, 38.0, 0.5, 700.0 * j, 150.0, 30.0, 0.5, true))
		"hit":
			return to_wav(_blast(rng, 0.12, 45.0, 0.6, 220.0 * j, 90.0, 35.0, 0.6))
		"die":
			var s := _blast(rng, 0.55, 7.0, 0.5, 520.0 * j, 50.0, 6.0, 0.6)
			for i in s.size():
				s[i] *= 0.75 + 0.25 * sin(float(i) / RATE * TAU * 18.0)
			return to_wav(s)
		"alien_bolt":
			var n := int(0.32 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			var phase := 0.0
			for i in n:
				var t := float(i) / RATE
				var f := lerpf(1500.0 * j, 320.0, t / 0.32) * (1.0 + 0.06 * sin(t * 60.0))
				phase += TAU * f / RATE
				out[i] = sin(phase) * exp(-t * 8.0) * 0.55 + sin(phase * 2.01) * exp(-t * 14.0) * 0.2
			return to_wav(out)
		"snarl":
			# A low growl: a rough sawtooth with a fast wobble and a little breath on top.
			var n := int(0.5 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			var phase := 0.0
			var lp := 0.0
			for i in n:
				var t := float(i) / RATE
				var f := (95.0 * j) * (1.0 + 0.25 * sin(t * 38.0) + 0.3 * t)
				phase += f / RATE
				lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.3)
				var saw := fposmod(phase, 1.0) * 2.0 - 1.0
				var env := minf(1.0, t * 25.0) * exp(-t * 3.2)
				out[i] = (saw * 0.45 + lp * 0.3) * env * (0.7 + 0.3 * sin(t * 55.0))
			return to_wav(out)
		"screech":
			# A shrill rising-then-falling shriek for the flyers.
			var n := int(0.42 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			var phase := 0.0
			for i in n:
				var t := float(i) / RATE
				var f := lerpf(1900.0 * j, 900.0, t / 0.42) + sin(t * 70.0) * 120.0
				phase += TAU * f / RATE
				var env := minf(1.0, t * 40.0) * exp(-t * 4.5)
				out[i] = (signf(sin(phase)) * 0.3 + sin(phase * 1.5) * 0.25 + rng.randf_range(-1.0, 1.0) * 0.12) * env
			return to_wav(out)
		"slam":
			return to_wav(_blast(rng, 0.6, 9.0, 0.8, 110.0 * j, 28.0, 6.0, 0.95))
		"alert":
			var n := int(0.9 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			var phase := 0.0
			for i in n:
				var t := float(i) / RATE
				var f := 620.0 if int(t * 4.0) % 2 == 0 else 840.0
				phase += TAU * f / RATE
				var env := minf(1.0, fposmod(t * 4.0, 1.0) * 30.0) * minf(1.0, (0.9 - t) * 10.0)
				out[i] = (signf(sin(phase)) * 0.5 + sin(phase) * 0.5) * env * 0.35
			return to_wav(out)
		"radio":
			var n := int(0.26 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			for i in n:
				var t := float(i) / RATE
				var f := 1250.0 if t < 0.09 else (1850.0 if t < 0.18 else 0.0)
				var env := 1.0 if f > 0.0 else exp(-(t - 0.18) * 40.0)
				var tone := sin(TAU * f * t) * 0.3 if f > 0.0 else 0.0
				out[i] = (tone + rng.randf_range(-1.0, 1.0) * 0.12) * env * minf(1.0, (0.26 - t) * 20.0)
			return to_wav(out)
		"click":
			var n := int(0.06 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			for i in n:
				var t := float(i) / RATE
				out[i] = sin(TAU * 1800.0 * j * t) * exp(-t * 90.0) * 0.5
			return to_wav(out)
		"promote":
			var notes := [523.25, 659.25, 783.99, 1046.5]
			var n := int(1.1 * RATE)
			var out := PackedFloat32Array()
			out.resize(n)
			for k in notes.size():
				var start := k * 0.13
				for i in int(0.8 * RATE):
					var idx := int(start * RATE) + i
					if idx >= n:
						break
					var t := float(i) / RATE
					out[idx] += (sin(TAU * notes[k] * t) + 0.3 * sin(TAU * notes[k] * 2.0 * t)) * exp(-t * 5.0) * 0.25
			return to_wav(out)
		"explosion":
			return to_wav(_blast(rng, 0.9, 5.0, 0.9, 140.0 * j, 30.0, 5.0, 0.7))
	return null
