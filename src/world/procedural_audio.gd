class_name ProceduralAudio
## Static synthesizer for every sound Enara needs, generated at runtime.
##
## All streams are mono 22 kHz 16-bit WAVs. Looped sounds either use
## integer-cycle frequencies (seamless) or a half-second crossfade wrap.

const SR := 22050


static func generate(sound: String) -> AudioStreamWAV:
	match sound:
		"wind":
			return _loopable(_wind(9.0))
		"drone":
			return _loopable(_drone(12.0))
		"chant":
			return _loopable(_chant(14.4))
		"church_hymn":
			return _loopable(_chant(14.4))
		"metal":
			return _wav(_metal(), true)
		"heartbeat":
			return _loopable(_heartbeat(2.4))
		"crash":
			return _wav(_crash(2.5), false)
		"bell":
			return _wav(_bell(5.0), false)
		"rumble":
			return _loopable(_rumble(6.0))
		"whip":
			return _wav(_whip(), false)
		"creak":
			return _wav(_creak(), false)
		"footstep":
			return _wav(_footstep(), false)
		_:
			return _wav(PackedFloat32Array(), false)


# ---------------------------------------------------------------- helpers ---

static func _wav(samples: PackedFloat32Array, looped: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	wav.data = bytes
	if looped and samples.size() > 0:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


## Wraps a buffer into a seamless loop by crossfading its tail into its head.
static func _loopable(buf: PackedFloat32Array) -> AudioStreamWAV:
	var f := int(SR * 0.5)
	if buf.size() <= f + 16:
		return _wav(buf, true)
	var out := PackedFloat32Array()
	out.resize(buf.size())
	for i in buf.size():
		out[i] = buf[i]
	for i in f:
		var w := float(i) / float(f)
		out[i] = buf[i] * (1.0 - w) + buf[buf.size() - f + i] * w
	return _wav(out, true)


static func _normalize(buf: PackedFloat32Array, peak := 0.85) -> PackedFloat32Array:
	var mx := 0.0001
	for v in buf:
		mx = maxf(mx, absf(v))
	var g := peak / mx
	for i in buf.size():
		buf[i] *= g
	return buf


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


# ------------------------------------------------------------------ sounds ---

static func _wind(duration: float) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(12345)
	var b := 0.0
	var lp := 0.0
	for i in n:
		b = (b + 0.02 * rng.randf_range(-1.0, 1.0)) * 0.997
		lp = lerpf(lp, b, 0.05)
		# Periodic swell keeps the raw loop seam-free even before crossfade.
		var swell := 0.6 + 0.4 * sin(TAU * float(i) / float(n))
		out[i] = lp * 6.0 * swell
	return _normalize(out, 0.7)


static func _drone(duration: float) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var freqs := [55.0, 82.5, 110.0, 146.83]
	var amps := [0.5, 0.3, 0.25, 0.12]
	for v in freqs.size():
		var k := int(round(freqs[v] * duration))
		var f := k / duration
		var swell_k := int(round(2.0 * duration)) + v
		var swell_f := swell_k / duration
		for i in n:
			var t := float(i) / SR
			var swell := 0.6 + 0.4 * sin(TAU * swell_f * t + v * 1.7)
			out[i] += sin(TAU * f * t) * amps[v] * swell
	return _normalize(out, 0.65)


static func _chant(duration: float) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var freqs := [196.0, 246.94, 293.66, 392.0]
	var amps := [0.5, 0.38, 0.34, 0.22]
	var rng := _rng(4)
	for v in freqs.size():
		var k := int(round(freqs[v] * duration))
		var f := k / duration
		var vib_f := (int(round(5.0 * duration)) + v) / duration
		var swell_f := (int(round(2.0 * duration)) + v) / duration
		var phase := rng.randf() * TAU
		for i in n:
			var t := float(i) / SR
			var vib := 1.0 + 0.008 * sin(TAU * vib_f * t + v)
			phase += f * vib / SR
			var swell := 0.55 + 0.45 * sin(TAU * swell_f * t + v * 2.1)
			out[i] += sin(TAU * phase) * amps[v] * swell
	var lp := 0.0
	for i in n:
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.04)
		out[i] += lp * 0.05
	return _normalize(out, 0.8)


static func _metal() -> PackedFloat32Array:
	var bpm := 148.0
	var step_dur := 60.0 / bpm / 2.0
	var steps := [0, 0, 12, 0, 0, 10, 8, -1, 0, 0, 12, 0, 13, 0, 10, 8]
	var total := steps.size() * step_dur
	var n := int(SR * total)
	var out := PackedFloat32Array()
	out.resize(n)
	var base := 82.41
	for s in steps.size():
		if steps[s] < 0:
			continue
		var f := base * pow(2.0, steps[s] / 12.0)
		var start := int(SR * step_dur * s)
		var note_n := int(SR * step_dur * 0.92)
		var phase := 0.0
		for i in note_n:
			phase += f / SR
			var saw := 2.0 * fposmod(phase, 1.0) - 1.0
			var sub := 1.0 if fposmod(phase * 0.5, 1.0) < 0.5 else -1.0
			var env := exp(-6.0 * float(i) / note_n)
			var idx := start + i
			if idx < n:
				out[idx] += tanh((saw * 0.7 + sub * 0.5) * 2.2) * 0.5 * env
	var beat := int(SR * 60.0 / bpm)
	var k := 0
	while k * beat < n:
		var start := k * beat
		var ph := 0.0
		for i in int(SR * 0.14):
			var t := float(i) / SR
			ph += (95.0 * exp(-22.0 * t)) / SR
			var idx := start + i
			if idx < n:
				out[idx] += sin(TAU * ph) * exp(-18.0 * t) * 0.9
		k += 1
	return _normalize(out, 0.85)


static func _heartbeat(duration: float) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	for offset in [0.0, 0.34]:
		var start := int(SR * offset)
		var ph := 0.0
		for i in int(SR * 0.16):
			var t := float(i) / SR
			ph += (52.0 * exp(-10.0 * t)) / SR
			var idx := start + i
			if idx < n:
				out[idx] += sin(TAU * ph) * exp(-16.0 * t) * (0.9 if offset == 0.0 else 0.6)
	return out


static func _crash(duration: float) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(9)
	for i in n:
		var t := float(i) / SR
		var noise_v := rng.randf_range(-1.0, 1.0) * exp(-2.2 * t)
		var boom := sin(TAU * 43.0 * t) * exp(-1.8 * t) * 0.9
		out[i] = tanh((noise_v * 0.9 + boom) * 2.0) * 0.9
	return out


static func _bell(duration := 5.0) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var f0 := 392.0
	var partials := [[1.0, 1.0, 1.4], [2.76, 0.5, 2.2], [5.4, 0.25, 3.0], [8.9, 0.12, 4.0]]
	for p in partials:
		var ratio: float = p[0]
		var amp: float = p[1]
		var decay: float = p[2]
		for i in n:
			var t := float(i) / SR
			out[i] += sin(TAU * f0 * ratio * t) * amp * exp(-decay * t)
	return _normalize(out, 0.7)


static func _rumble(duration: float) -> PackedFloat32Array:
	var n := int(SR * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(21)
	var b := 0.0
	for i in n:
		var t := float(i) / SR
		b = (b + rng.randf_range(-1.0, 1.0) * 0.02) * 0.995
		var swell := 0.8 + 0.2 * sin(TAU * float(i) / float(n))
		out[i] = (b * 5.0 + sin(TAU * 33.0 * t) * 0.4) * swell
	return _normalize(out, 0.75)


static func _whip() -> PackedFloat32Array:
	var n := int(SR * 0.4)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(33)
	var prev := 0.0
	for i in n:
		var t := float(i) / SR
		var nz := rng.randf_range(-1.0, 1.0)
		var hp := nz - prev
		prev = nz
		out[i] = hp * exp(-18.0 * t) * (1.0 - exp(-400.0 * t)) * 1.6
	return _normalize(out, 0.8)


static func _creak() -> PackedFloat32Array:
	var n := int(SR * 1.1)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / SR
		var f := 260.0 + 120.0 * sin(t * 9.0) + 30.0 * sin(t * 37.0)
		ph += f / SR
		var pulse := maxf(0.0, sin(TAU * 11.0 * t))
		out[i] = sin(TAU * ph) * pulse * 0.35 * (1.0 - t / 1.1)
	return _normalize(out, 0.6)


static func _footstep() -> PackedFloat32Array:
	var n := int(SR * 0.18)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := _rng(77)
	var lp := 0.0
	for i in n:
		var t := float(i) / SR
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.25)
		out[i] = (lp * 0.8 + sin(TAU * 70.0 * t) * 0.4) * exp(-35.0 * t)
	return _normalize(out, 0.55)
