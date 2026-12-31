class_name Codes
extends Node
## Join codes. A small service (online/worker.js) introduces a friend to the host, then the two PCs talk directly, or through Cloudflare's relay if they cannot.
## The game's normal network traffic is carried across unchanged: each friend looks to the host like a player on the same PC, so friends who
## type an address can play in the same world. Only traffic for the game's own port is ever passed on.

const SERVICE := "https://thunder-r-codes.bramblestar2022.workers.dev" # address of our code service; empty means codes are switched off
const LETTERS := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
const FULL := 400000         # bytes waiting to be sent before new ones are dropped, as a busy line would
signal changed
signal lost                  # a friend's connection to the host broke

var code := ""               # the code friends type, while hosting
var state := "off"           # off, asking, on, down
var job := 0                 # goes up whenever we start or stop, so that old answers are ignored
var hosting := false
var key := ""
var ice := []
var links := {}              # who: Link
var out := []                # messages waiting to be handed over: [number, to, what]
var sent := 0
var ack := 0
var port := 0
var busy := 0.0              # seconds left of asking often, while somebody is connecting
var pump: Thread
var lock := Mutex.new()
var open := []               # links that carry traffic; shared with the pump
var stopping := false

class Link:
	var id := 0
	var pc: WebRTCPeerConnection
	var ch: WebRTCDataChannel
	var udp := PacketPeerUDP.new()
	var known := false       # the game on this side has spoken, so we know where to answer
	var live := false
	var age := 0.0

static func service() -> String:
	return OS.get_environment("THUNDER_CODES") if "-s" in OS.get_cmdline_args() else SERVICE # tests bring their own
static func ready_to_use() -> bool: return service() != "" and ClassDB.class_exists("WebRTCLibPeerConnection")
## What somebody typed, as a code, or "" if it is not one. Spaces, dashes and small letters are fine.
static func read(t: String) -> String:
	var c := t.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if c.length() != 6: return ""
	for x in c: if not x in LETTERS: return ""
	return c
static func pretty(c: String) -> String: return c.substr(0, 3) + "-" + c.substr(3) if c.length() == 6 else c
static func version() -> String: return str(ProjectSettings.get_setting("application/config/version", "dev"))

func _ask(path: String, what: Dictionary) -> Array:
	var h := HTTPRequest.new(); h.timeout = 10.0; h.body_size_limit = 1000000; add_child(h)
	if h.request(service() + path, ["content-type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(what)) != OK: h.queue_free(); return [0, {}]
	var r: Array = await h.request_completed
	h.queue_free()
	var d: Variant = JSON.parse_string(r[3].get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS else null
	return [r[1] if r[0] == HTTPRequest.RESULT_SUCCESS else 0, d if d is Dictionary else {}]

func _set_state(t: String) -> void:
	if state != t: state = t; changed.emit()

# ------------------------------------------------------------ the host
func host(p: int) -> void:
	stop()
	if not ready_to_use(): return
	hosting = true; port = p; job += 1; _set_state("asking"); _keep_hosting(job)

func _keep_hosting(j: int) -> void:
	while j == job:
		if state != "on":
			var r: Array = await _ask("/host", {"v": version(), "code": code, "key": key})
			if j != job: return
			if r[0] != 200 or read(str(r[1].get("code", ""))) == "": _set_state("down"); await _wait(15.0); continue
			if key != r[1].key: ack = 0; out.clear(); sent = 0
			code = r[1].code; key = r[1].key; ice = r[1].get("ice", []); _set_state("on"); changed.emit()
		var bad := 0
		while j == job and state == "on":
			await _wait(0.4 if busy > 0.0 else 3.0)
			if j != job: return
			var n: int = await _news()
			if j != job: return
			if n == 200: bad = 0
			else:
				bad += 1
				if n in [403, 404]: _set_state("asking") # the service forgot us: ask for the same code again
				elif bad > 5: _set_state("down")

func _wait(t: float) -> void:
	var until := Time.get_ticks_msec() + t * 1000.0; var j := job
	while Time.get_ticks_msec() < until and j == job and not (busy > 0.0 and t == 3.0): await get_tree().process_frame

## Hand over what we have and fetch what is waiting for us.
func _news() -> int:
	var j := job; var r: Array = await _ask("/poll", {"code": code, "key": key, "ack": ack, "out": out.slice(0, 60)})
	if j != job or r[0] != 200: return r[0]
	var got := int(r[1].get("got", 0)); out = out.filter(func(m): return m[0] > got)
	for m in r[1].get("box", []):
		if int(m[0]) <= ack: continue
		ack = int(m[0]); _hear(m[1])
	return 200

func _hear(m: Dictionary) -> void:
	var from := int(m.get("from", 0))
	if hosting and m.get("join", false): busy = 40.0; var l := _link(from); if l: l.pc.create_offer(); return
	var l: Link = links.get(from); var d: Variant = m.get("m")
	if l == null or not d is Dictionary: return
	if d.has("sdp"): l.pc.set_remote_description(str(d.type), str(d.sdp))
	elif d.has("cand"): l.pc.add_ice_candidate(str(d.mid), int(d.i), str(d.cand))

func _tell(to: int, what: Dictionary) -> void: sent += 1; out.append([sent, to, what])

func _link(id: int) -> Link:
	var l := Link.new(); l.id = id; l.pc = WebRTCPeerConnection.new()
	if l.pc.initialize({"iceServers": ice}) != OK: return null
	l.pc.session_description_created.connect(_described.bind(id)); l.pc.ice_candidate_created.connect(func(mid, i, c): _tell(id, {"mid": mid, "i": i, "cand": c}))
	l.ch = l.pc.create_data_channel("game", {"negotiated": true, "id": 1, "ordered": false, "maxRetransmits": 0})
	if l.ch == null: return null
	l.ch.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	links[id] = l; return l
func _described(type: String, sdp: String, id: int) -> void:
	if links.has(id): links[id].pc.set_local_description(type, sdp); _tell(id, {"type": type, "sdp": sdp})

# ------------------------------------------------------------ the friend
## Finds the game behind a code. Gives "" once connected, with the port to join on this PC in `port`, or what went wrong.
func find(c: String) -> String:
	stop()
	if not ready_to_use(): return "Join codes are not switched on in this version. Use the host's address."
	job += 1; var j := job; hosting = false; _set_state("asking")
	var r: Array = await _ask("/join", {"code": c})
	if j != job: return "Stopped."
	if r[0] != 200:
		stop(); return {404: "No game has the code %s right now. Check it, and that your friend is still hosting." % pretty(c), 429: "Too many tries. Wait a minute and try again."}.get(r[0], "Could not reach the code service. Check your internet and try again.")
	if str(r[1].get("v", "")) != version(): stop(); return "Your friend has version %s and you have %s. Close the game and start it with the launcher, both of you." % [r[1].get("v", "?"), version()]
	code = c; key = r[1].key; ice = r[1].get("ice", [])
	var l := _link(1)
	if l == null: stop(); return "The connection could not be started."
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 35000:
		if j != job: return "Stopped."
		if l.live: return ""
		if l.pc.get_connection_state() == WebRTCPeerConnection.STATE_FAILED: break
		await _news(); if j != job: return "Stopped."
		if not l.live: await _wait(0.4)
	stop(); return "Found your friend's game, but could not get through to it. Try once more, or use Tailscale."

# ------------------------------------------------------------ carrying the traffic
func _process(dt: float) -> void:
	busy = maxf(busy - dt, 0.0)
	for id in links.keys():
		var l: Link = links[id]; l.pc.poll(); l.age += dt
		var st := l.pc.get_connection_state()
		if not l.live and l.ch.get_ready_state() == WebRTCDataChannel.STATE_OPEN: _carry(l)
		elif st in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED] or l.live and l.ch.get_ready_state() == WebRTCDataChannel.STATE_CLOSED or not l.live and l.age > 45.0:
			if hosting: _drop(l)
			elif l.live: stop(); lost.emit(); return

func _carry(l: Link) -> void:
	if hosting: l.udp.connect_to_host("127.0.0.1", port)
	else: l.udp.bind(0, "127.0.0.1"); port = l.udp.get_local_port()
	l.known = hosting; l.live = true
	lock.lock(); open.append(l); lock.unlock()
	if pump == null: stopping = false; pump = Thread.new(); pump.start(_run)

func _drop(l: Link) -> void:
	lock.lock(); open.erase(l); lock.unlock()
	links.erase(l.id); l.ch.close(); l.pc.close(); l.udp.close()

## Its own thread, so that a slow picture does not hold anybody else's traffic up.
func _run() -> void:
	var last := 0
	while true:
		if stopping: # let the goodbye through first
			if last == 0: last = Time.get_ticks_msec()
			elif Time.get_ticks_msec() - last > 150: return
		var moved := false
		lock.lock()
		for l in open:
			if l.ch.get_ready_state() != WebRTCDataChannel.STATE_OPEN: continue
			for i in 400:
				if l.ch.get_available_packet_count() == 0: break
				var p: PackedByteArray = l.ch.get_packet(); moved = true
				if l.known and p.size() > 0: l.udp.put_packet(p)
			for i in 400:
				if l.udp.get_available_packet_count() == 0: break
				var p: PackedByteArray = l.udp.get_packet(); moved = true
				if p.is_empty(): continue
				if not l.known: l.known = true; l.udp.set_dest_address(l.udp.get_packet_ip(), l.udp.get_packet_port())
				if l.ch.get_buffered_amount() < FULL: l.ch.put_packet(p)
		lock.unlock()
		if not moved: OS.delay_usec(1000)

func stop() -> void:
	if state != "off" and hosting and code != "" and is_inside_tree(): _ask("/close", {"code": code, "key": key})
	job += 1
	if pump: stopping = true; pump.wait_to_finish(); pump = null
	for l in links.values(): _drop(l)
	links = {}; open = []; out = []; sent = 0; ack = 0; code = ""; key = ""; ice = []; busy = 0.0; hosting = false; _set_state("off")

func _exit_tree() -> void: stop()
