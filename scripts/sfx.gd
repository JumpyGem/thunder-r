class_name Sfx
extends RefCounted
## All sounds are synthesised here, so nothing is borrowed.

static var c := {}

static func _wav(n: int, fn: Callable, loop := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(clampf(fn.call(i / 22050.0, i), -1, 1) * 32000))
	w.data = b
	if loop: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = n
	return w

static func get_sound(k: String) -> AudioStreamWAV:
	if c.has(k): return c[k]
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var lp := [0.0]
	var ns := func(a: float) -> float: lp[0] = lerpf(lp[0], r.randf_range(-1, 1), a); return lp[0]
	var w: AudioStreamWAV
	match k:
		"rifle": w = _wav(11000, func(t, _i): return ns.call(0.6) * (exp(-t * 34) * 1.6 + exp(-t * 9) * 0.22) + sin(TAU * (105 - t * 90) * t) * exp(-t * 26) * 1.1)
		"pistol": w = _wav(4500, func(t, _i): return ns.call(0.7) * exp(-t * 40) * 1.2 + sin(TAU * 150 * t) * exp(-t * 45) * 0.6)
		"sniper": w = _wav(16000, func(t, _i): return ns.call(0.4) * exp(-t * 9) * 1.5 + sin(TAU * 62 * t) * exp(-t * 14))
		"smg": w = _wav(5200, func(t, _i): return ns.call(0.62) * exp(-t * 36) * 1.3 + sin(TAU * 120 * t) * exp(-t * 40) * 0.8 + sin(TAU * 1900 * t) * exp(-absf(t - 0.05) * 160) * 0.07)
		"shotgun": w = _wav(16000, func(t, _i): return ns.call(0.34) * exp(-t * 11) * 1.9 + sin(TAU * 70 * t) * exp(-t * 16) + sin(TAU * 1300 * t) * exp(-absf(t - 0.17) * 90) * 0.06)
		"heavy": w = _wav(30000, func(t, _i): return ns.call(0.3) * exp(-t * 5.5) * 1.9 + sin(TAU * (48 - t * 12) * t) * exp(-t * 7) * 1.3 + ns.call(0.1) * exp(-absf(t - 0.35) * 5) * 0.8)
		"magnum": w = _wav(11000, func(t, _i): return ns.call(0.5) * exp(-t * 17) * 1.7 + sin(TAU * 85 * t) * exp(-t * 20))
		"silenced": w = _wav(3600, func(t, _i): return ns.call(0.3) * exp(-t * 48) * 0.75 + sin(TAU * 210 * t) * exp(-t * 60) * 0.3 + sin(TAU * 2100 * t) * exp(-absf(t - 0.045) * 200) * 0.08)
		"boom": w = _wav(30000, func(t, _i): return ns.call(0.12) * exp(-t * 3.2) * 3.0 + sin(TAU * 42 * t) * exp(-t * 5))
		"step": w = _wav(1500, func(t, _i): return ns.call(0.25) * exp(-t * 60) * 0.7)
		"swing": w = _wav(4500, func(t, _i): return ns.call(0.4) * sin(PI * minf(1, t / 0.2)) * 0.35)
		"hit": w = _wav(1800, func(t, _i): return sin(TAU * 900 * t) * exp(-t * 45) * 0.6)
		"click": w = _wav(900, func(t, _i): return ns.call(0.8) * exp(-t * 120) * 0.7)
		"reload": w = _wav(9000, func(t, _i): return ns.call(0.7) * (exp(-t * 90) + exp(-absf(t - 0.28) * 90) + exp(-absf(t - 0.36) * 120)) * 0.6)
		"ring": w = _wav(16000, func(t, _i): return (sin(TAU * 660 * t) + sin(TAU * 880 * t)) * 0.2 * (1.0 if fmod(t, 0.16) < 0.09 else 0.0))
		"beep": w = _wav(4400, func(t, _i): return sin(TAU * 660 * t) * 0.35 * exp(-t * 9))
		"beepgo": w = _wav(14000, func(t, _i): return (sin(TAU * 990 * t) + sin(TAU * 1980 * t) * 0.3) * 0.35 * exp(-t * 5))
		"party": # two bars at 120 beats a minute: kick, clap, hats, bass and a bright tune
			var bass := [55.0, 55.0, 82.41, 55.0, 73.42, 73.42, 98.0, 82.41]
			var top := [440.0, 0.0, 523.25, 659.25, 0.0, 523.25, 587.33, 0.0, 587.33, 0.0, 698.46, 880.0, 0.0, 783.99, 659.25, 587.33]
			w = _wav(88200, func(t, _i):
				var b := fmod(t, 0.5); var e := fmod(t, 0.25); var n: float = r.randf_range(-1, 1)
				var o := sin(TAU * (48.0 * b + 7.0 * (1.0 - exp(-b * 30.0)))) * exp(-b * 9.0) * 0.8
				if fmod(t + 0.5, 1.0) < 0.5: o += n * exp(-b * 22.0) * 0.3
				o += n * exp(-fmod(t + 0.125, 0.25) * 60.0) * 0.14
				var bf: float = bass[int(t * 2.0) % 8]
				o += (fmod(t * bf, 1.0) * 2.0 - 1.0) * 0.2 * minf(1.0, e * 50.0) * exp(-e * 5.0)
				var m: float = top[int(t * 4.0) % 16]
				if m > 0: o += (sin(TAU * m * t) + sin(TAU * m * 2.0 * t) * 0.35 + sin(TAU * m * 1.5 * t) * 0.2) * 0.17 * exp(-e * 7.0) * minf(1.0, e * 200.0)
				return o * 0.75, true)
		"thunder": w = _wav(50000, func(t, _i): return ns.call(0.05) * exp(-t * 1.5) * 4.0 * (0.6 + 0.4 * sin(t * 9)))
		"siren": w = _wav(26460, func(t, _i): var ph = TAU * (820.0 * t - 260.0 / (TAU / 1.2) * cos(TAU * t / 1.2)); return (sin(ph) + sin(ph * 2.0) * 0.3 + sin(ph * 3.0) * 0.15) * 0.3, true)
		"squeal": w = _wav(22050, func(t, _i): var ph = TAU * 760.0 * t + sin(TAU * 8.0 * t) * 1.6; return (sin(ph) * 0.3 + sin(ph * 1.5) * 0.14 + sin(ph * 2.0) * 0.08) * (0.8 + 0.2 * sin(TAU * 23.0 * t)) + ns.call(0.5) * 0.3, true)
		"rain": w = _wav(33000, func(_t, _i): return r.randf_range(-1, 1) * 0.09, true)
		"fanfare": w = _wav(48000, func(t, _i): var n: float = [392.0, 523.25, 659.25, 783.99][mini(3, int(t / 0.28))]; return (sin(TAU * n * t) + sin(TAU * n * 2 * t) * 0.4 + sin(TAU * n * 3 * t) * 0.2) * 0.25 * minf(1, (2.15 - t) * 2))
	c[k] = w
	return w

static func engine(kind: String) -> AudioStreamWAV:
	var k := "eng" + kind
	if c.has(k): return c[k]
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var lp := [0.0]
	var f: float = {"car": 60.0, "bike": 90.0, "tank": 40.0, "heli": 20.0, "jet": 120.0}[kind]
	c[k] = _wav(22050, func(t, _i):
		lp[0] = lerpf(lp[0], r.randf_range(-1, 1), 0.5 if kind == "jet" else 0.12)
		if kind == "heli": return lp[0] * (0.3 + 1.4 * pow(maxf(0, sin(TAU * f * 0.5 * t)), 4))
		if kind == "jet": return lp[0] * 0.5
		var s := fmod(t * f, 1.0) * 2 - 1
		return s * 0.22 + sin(TAU * f * 2 * t) * 0.12 + lp[0] * 0.25, true)
	return c[k]
