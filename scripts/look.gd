class_name Look
extends RefCounted
## The realistic look of the world: its textures and materials, and the graphics setting.

const NAMES := ["Low: for slower computers", "Medium", "High", "Ultra: sharpest, for fast computers"]
enum {GRASS, LEAVES, SAND, ROCK, MUD, GRAVEL, TAR, ROUGH, PLASTER, BRICK, CONCRETE, SLATE, PLANKS, FLOOR, IRON, BARK}
const LAYERS := 16
static var quality := -1          # 0 low, 1 medium, 2 high, 3 ultra; -1 until it is chosen
static var mats := {}
static var arrays: Array = []
static var means := PackedVector3Array()
static var on_change: Array = []    # called when the setting changes

static func plain() -> bool: return RenderingServer.get_current_rendering_method() == "gl_compatibility"

static func start() -> void:
	if quality < 0: quality = 1 if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else 0

static func pic(n: String) -> Texture2D: return load("res://assets/world/" + n)

## All ground and wall pictures in two stacks, so that one material can use any of them.
static func _load() -> void:
	if not arrays.is_empty(): return
	start()
	var sets := [[], []]; means.resize(LAYERS)
	for i in LAYERS:
		for j in 2:
			var im := pic("tex/%02d_%s.webp" % [i, ["c", "n"][j]]).get_image()
			if im == null: im = Image.create(4, 4, false, Image.FORMAT_RGB8) # the tests run without a screen
			if im.is_compressed(): im.decompress()
			im.convert([Image.FORMAT_RGB8, Image.FORMAT_RGBA8][j])
			if quality == 0 and im.get_width() > 512: im.resize(512, 512, Image.INTERPOLATE_BILINEAR)
			if j == 0:
				var one := im.duplicate(); one.resize(1, 1, Image.INTERPOLATE_TRILINEAR); var c: Color = one.get_pixel(0, 0).srgb_to_linear(); means[i] = Vector3(c.r, c.g, c.b)
			im.generate_mipmaps(); sets[j].append(im)
	for j in 2: var t := Texture2DArray.new(); t.create_from_images(sets[j]); arrays.append(t)

static func mat(n: String, p := {}, key := "") -> ShaderMaterial:
	var k := n + key
	if not mats.has(k):
		_load()
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % n)
		m.set_shader_parameter("col", arrays[0]); m.set_shader_parameter("nra", arrays[1]); m.set_shader_parameter("mean", means); m.set_shader_parameter("noise", pic("tex/noise.webp"))
		for q in p: m.set_shader_parameter(q, p[q])
		mats[k] = m
	return mats[k]

## Rain darkens the ground and fills puddles.
static func set_wet(v: float) -> void:
	for k in ["ground", "road", "wall"]: if mats.has(k): mats[k].set_shader_parameter("wet", v)

static func sky_material() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/sky.gdshader")
	m.set_shader_parameter("shape", load("res://assets/world/cloud_shape.res")); m.set_shader_parameter("detail", load("res://assets/world/cloud_detail.res")); m.set_shader_parameter("weather", pic("tex/weather.webp")); m.set_shader_parameter("noise", pic("tex/noise.webp"))
	m.set_shader_parameter("direct", plain())
	return m

static func set_quality(q: int, main: Node) -> void:
	quality = q; apply(main.get_viewport(), main.scenery)
	for c in on_change: if c.is_valid(): c.call()

static func apply(vp: Viewport, s: Node) -> void:
	start(); var q := quality; var e: Environment = s.env; var sun: DirectionalLight3D = s.sun
	e.ssao_enabled = q > 0; e.ssil_enabled = q >= 2; e.ssr_enabled = q >= 2; e.volumetric_fog_enabled = q >= 2; e.glow_enabled = true
	# Medium and High blend each frame with the ones before, which is cheap but smears leaves and clouds as you move. Ultra works every frame out by itself.
	var crisp := q == 3 and not plain()
	vp.msaa_3d = Viewport.MSAA_4X if crisp else (Viewport.MSAA_2X if q == 0 or plain() else Viewport.MSAA_DISABLED); vp.use_taa = q > 0 and not crisp and not plain(); vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if crisp else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if plain() or crisp else Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = [0.75, 0.9, 1.0, 1.0][q]
	vp.mesh_lod_threshold = [3.0, 1.5, 1.0, 0.6][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [80.0, 140.0, 200.0, 320.0][q]
	s.sky.set_shader_parameter("steps", [30, 32, 46, 56][q]); s.sky.set_shader_parameter("full", crisp)
