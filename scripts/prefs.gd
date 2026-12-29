class_name Prefs
extends RefCounted
## Each kind of sound has its own volume, and the player's settings are kept between games.

## name on screen, bus, sound played by the Try button
const KINDS := [["Everything", "Master", "hit"], ["Guns and explosions", "Guns", "rifle"], ["Engines", "Engines", "engine"], ["Sirens", "Sirens", "siren"],
	["Footsteps and handling", "Steps", "reload"], ["Rain and thunder", "Weather", "thunder"], ["Voice chat", "Voices", ""], ["Control tower", "Tower", ""], ["Music", "Music", ""], ["Phone and alerts", "Alerts", "ring"]]
const OF := {"rifle": "Guns", "pistol": "Guns", "sniper": "Guns", "smg": "Guns", "shotgun": "Guns", "heavy": "Guns", "magnum": "Guns", "silenced": "Guns", "boom": "Guns", "step": "Steps", "swing": "Steps", "click": "Steps", "reload": "Steps", "thunder": "Weather", "rain": "Weather", "siren": "Sirens"}
const FILE := "user://settings.cfg"
static var vol := {}
static var mine := {}   # how the player looks, from the character editor

static func setup() -> void:
	for k in KINDS:
		if AudioServer.get_bus_index(k[1]) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, k[1])
		vol[k[1]] = 1.0
	var c := ConfigFile.new()
	if c.load(FILE) == OK:
		for k in vol.keys(): vol[k] = clampf(float(c.get_value("sound", k, 1.0)), 0, 1)
		Vehicle.assist = c.get_value("play", "assist", true); Vehicle.loose = c.get_value("play", "loose", true); Player.invert_y = c.get_value("play", "backdown", true)
		Player.easy = c.get_value("play", "easy", true); Player.simple = c.get_value("play", "simple", true); Player.tilt = c.get_value("play", "tilt", true); Player.sim = c.get_value("play", "sim", true); Pad.speed = c.get_value("play", "padspeed", 1.0); Pad.flip = c.get_value("play", "padflip", false); Pad.rumble = c.get_value("play", "rumble", true); Atc.speak = c.get_value("play", "speak", true)
		var lk = c.get_value("me", "look", {}); mine = Looks.clean(lk) if lk is Dictionary else {}
		Look.quality = clampi(int(c.get_value("look", "quality", -1)), -1, 3)
	for k in vol: set_volume(k, vol[k])

static func bus(sound: String) -> String: return OF.get(sound, "Alerts")

static func set_volume(k: String, v: float) -> void:
	vol[k] = v
	var i := AudioServer.get_bus_index(k)
	if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001))); AudioServer.set_bus_mute(i, v <= 0.001)

## The computer's own voice does not go through our mixer, so its volume is worked out here.
static func tower_volume() -> int: return int(70.0 * vol.get("Tower", 1.0) * vol.get("Master", 1.0))

static func apply(main: Node) -> void:
	var c := ConfigFile.new()
	if c.load(FILE) == OK: main.player.sens = c.get_value("play", "sens", main.player.sens); main.voice.open_mic = c.get_value("play", "mic", false)

static func save(main: Node) -> void:
	var c := ConfigFile.new(); c.load(FILE) # keeps what is not changed here
	for k in vol: c.set_value("sound", k, vol[k])
	for p in [["assist", Vehicle.assist], ["loose", Vehicle.loose], ["backdown", Player.invert_y], ["easy", Player.easy if School.was_easy == null else School.was_easy], ["simple", Player.simple], ["tilt", Player.tilt], ["sim", Player.sim], ["padspeed", Pad.speed], ["padflip", Pad.flip], ["rumble", Pad.rumble], ["speak", Atc.speak]]: c.set_value("play", p[0], p[1])
	if main.player: c.set_value("play", "sens", main.player.sens); c.set_value("play", "mic", main.voice.open_mic) # there is no player yet on the title screen
	c.set_value("look", "quality", Look.quality); c.set_value("me", "look", mine)
	c.save(FILE)
