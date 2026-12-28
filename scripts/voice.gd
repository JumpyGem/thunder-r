class_name Voice
extends Node
## Proximity voice (hold V) and squad radio (hold B). 16 kHz, 8-bit companded, relayed by the host.

const RATE := 16000
var main: Node
var cap: AudioEffectCapture
var mic: AudioStreamPlayer
var buf := PackedFloat32Array()
var pos := 0.0
var players := {}   # person id -> {near, radio}
var talking := 0
var open_mic := false

func _ready() -> void:
	AudioServer.add_bus(); var b := AudioServer.bus_count - 1
	AudioServer.set_bus_name(b, "Mic"); AudioServer.set_bus_mute(b, false)
	cap = AudioEffectCapture.new()
	AudioServer.add_bus_effect(b, cap)
	AudioServer.add_bus(); var h := AudioServer.bus_count - 1
	AudioServer.set_bus_name(h, "Hush"); AudioServer.set_bus_mute(h, true)
	AudioServer.set_bus_send(b, "Hush")
	AudioServer.add_bus(); var r := AudioServer.bus_count - 1
	AudioServer.set_bus_name(r, "Radio"); AudioServer.set_bus_send(r, "Voices")
	var bp := AudioEffectBandPassFilter.new()
	bp.cutoff_hz = 1700; bp.resonance = 0.4
	AudioServer.add_bus_effect(r, bp)
	var dd := AudioEffectDistortion.new()
	dd.mode = AudioEffectDistortion.MODE_OVERDRIVE; dd.drive = 0.25; dd.post_gain = 4
	AudioServer.add_bus_effect(r, dd)
	mic = AudioStreamPlayer.new()
	mic.stream = AudioStreamMicrophone.new()
	mic.bus = "Mic"
	add_child(mic)

func _process(_dt: float) -> void:
	if not G.online or G.pids.is_empty() and G.is_host: talking = 0; return
	var typing: bool = main.hud.busy()
	var mode := 0
	if Input.is_action_pressed("radio") and not typing: mode = 2
	elif (Input.is_action_pressed("talk") and not typing) or open_mic: mode = 1
	if mode > 0 and not mic.playing: mic.play(); cap.clear_buffer()
	if mode == 0:
		if mic.playing: mic.stop()
		talking = 0
		buf.clear()
		return
	talking = mode
	var n := cap.get_frames_available()
	if n <= 0: return
	var fr := cap.get_buffer(n)
	var st := AudioServer.get_mix_rate() / RATE
	while pos < fr.size(): buf.append((fr[int(pos)].x + fr[int(pos)].y) * 0.5); pos += st
	pos -= fr.size()
	while buf.size() >= 640:
		var o := PackedByteArray()
		o.resize(640)
		for i in 640: o[i] = encode(buf[i])
		buf = buf.slice(640)
		if G.is_host: relay(G.me, mode, o)
		else: _up.rpc_id(1, mode, o)

static func encode(v: float) -> int: return int(roundf((signf(v) * log(1.0 + 255.0 * minf(absf(v), 1.0)) / log(256.0)) * 127.0)) + 128
static func decode(b: int) -> float:
	var v := (b - 128) / 127.0
	return signf(v) * (pow(256.0, absf(v)) - 1.0) / 255.0

@rpc("any_peer", "unreliable_ordered", "call_remote", 2) func _up(mode: int, d: PackedByteArray) -> void:
	if G.is_host and d.size() <= 1300:
		var id: String = G.pids.get(multiplayer.get_remote_sender_id(), "")
		if id != "": relay(id, mode, d)

func relay(from: String, mode: int, d: PackedByteArray) -> void:
	var q: Dictionary = G.s.members[from]
	var to = G.pids.duplicate()
	to[1] = G.me
	for pid in to:
		var o: Dictionary = G.s.members[to[pid]]
		if o.id == from: continue
		var how := 0
		if o.pos.distance_to(q.pos) < 45: how = 1
		elif mode == 2 and o.fac == q.fac: how = 2
		elif q.call == o.id and o.call == q.id: how = 2
		if how == 0: continue
		if pid == 1: play(from, how, d)
		else: _down.rpc_id(pid, from, how, d)

@rpc("authority", "unreliable_ordered", "call_remote", 2) func _down(from: String, how: int, d: PackedByteArray) -> void: play(from, how, d)

func play(from: String, how: int, d: PackedByteArray) -> void:
	var key := "%s%d" % [from, how]
	if not players.has(key) or not is_instance_valid(players[key]):
		var g := AudioStreamGenerator.new()
		g.mix_rate = RATE; g.buffer_length = 0.4
		var pl: Node
		if how == 1:
			var body: Variant = main.people.get(from)
			if body == null: return
			pl = AudioStreamPlayer3D.new(); pl.bus = "Voices"
			pl.max_distance = 45; pl.unit_size = 4; pl.position.y = 1.6
			body.add_child(pl)
		else:
			pl = AudioStreamPlayer.new(); pl.bus = "Radio"; add_child(pl)
		pl.stream = g
		players[key] = pl
	var p: Node = players[key]
	if not p.playing: p.play()
	var pb: Variant = p.get_stream_playback()
	if pb == null or pb.get_frames_available() < d.size(): return
	var fr := PackedVector2Array()
	fr.resize(d.size())
	for i in d.size(): var v := decode(d[i]); fr[i] = Vector2(v, v)
	pb.push_buffer(fr)
	main.hud.speaking[from] = Time.get_ticks_msec()
