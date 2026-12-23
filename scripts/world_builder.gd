extends Node3D
# পুরান ঢাকার ৪০০ নম্বর গলি — Upgraded 3D World Builder (Godot 4.8 OpenGL 3 Compatibility)
# Features: Detailed BD vehicles (spoked rickshaw, CNG, Sadarghat bus w/ Bengali board, police strobe, SUV, bike),
# GLB characters + arms/props/patrol cone, living shopkeepers, street dogs, pedestrians,
# upgraded Buriganga Ghat (jetty, waves, lantern pole, boat), lightning & True Ending sunrise!

signal lightning_struck

var interactables: Array = []
var vehicles: Array = []
var pedestrians: Array = []
var street_lights: Array = []
var dog_tails: Array = []
var character_nodes: Dictionary = {}

var env_node: WorldEnvironment
var world_env: Environment
var moon_light: DirectionalLight3D
var rain_particles: CPUParticles3D
var flag_mesh: MeshInstance3D
var boat_node: Node3D
var water_mesh: MeshInstance3D
var fan_node: Node3D
var ride_rickshaw: Node3D
var jabbar_node: Node3D
var jabbar_cone: MeshInstance3D
var sohel_flame: OmniLight3D
var police_red: MeshInstance3D
var police_blue: MeshInstance3D
var moon_disc: MeshInstance3D
var arch_sign_label: Label3D
var arch_sign_label_back: Label3D
var font_bold: FontFile
var brick_tex: ImageTexture
var asphalt_tex: ImageTexture
var puddle_rough_tex: ImageTexture
var awning_tex: ImageTexture
var tin_tex: ImageTexture

var lights_off := false
var sunrise_active := false
var sunrise_progress := 0.0
var elapsed := 0.0
var loop_minutes := 0.0
var loop_num := 1
var jabbar_ally := false
var lightning_timer := 18.0
var lightning_flash := 0.0

func _ready() -> void:
	font_bold = load("res://assets/fonts/HindSiliguri-Bold.ttf")
	_build_procedural_textures()
	_build_environment()
	_build_sky_details()
	_build_avenue_and_sidewalks()
	_build_arch_and_flag()
	_build_buildings_and_shops()
	_build_tea_stall_and_house()
	_build_warehouse_and_control_room()
	_build_chawkbazar_and_buriganga_ghat()
	_build_streetlamps_and_trees()
	_build_power_lines()
	_build_characters()
	_build_living_crowd()
	_build_vehicles()
	_build_rain()

func _build_procedural_textures() -> void:
	# 1. Weathered Old Dhaka Brick Texture (128x128)
	var bimg := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		var row := int(y / 16)
		var is_mortar_y := (y % 16) < 2
		for x in 128:
			var offset := 16 if row % 2 == 1 else 0
			var is_mortar_x := ((x + offset) % 32) < 2
			if is_mortar_y or is_mortar_x:
				bimg.set_pixel(x, y, Color("#2a2623"))
			else:
				var grain := float(((x * 17 + y * 31 + row * 13) % 19) - 9) * 0.008
				bimg.set_pixel(x, y, Color(0.36 + grain, 0.22 + grain * 0.7, 0.19 + grain * 0.5, 1.0))
	brick_tex = ImageTexture.create_from_image(bimg)

	# 2. Wet Cracked Asphalt + Puddle Roughness Map (128x128)
	var aimg := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rimg := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var n := float((x * 29 + y * 47 + (x ^ y) * 11) % 31) / 31.0
			var puddle := sin(x * 0.08) * cos(y * 0.06) > 0.42
			if puddle:
				aimg.set_pixel(x, y, Color(0.08, 0.10, 0.14, 1.0))
				rimg.set_pixel(x, y, Color(0.08, 0.08, 0.08, 1.0))
			else:
				var v := 0.11 + n * 0.07
				aimg.set_pixel(x, y, Color(v, v + 0.01, v + 0.03, 1.0))
				rimg.set_pixel(x, y, Color(0.62 + n * 0.25, 0.62, 0.62, 1.0))
	asphalt_tex = ImageTexture.create_from_image(aimg)
	puddle_rough_tex = ImageTexture.create_from_image(rimg)

	# 3. Striped Old Dhaka Shop Awning (64x64)
	var awimg := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var stripe := int(x / 8) % 2 == 0
			awimg.set_pixel(x, y, Color("#e2e8f0") if stripe else Color("#991b1b"))
	awning_tex = ImageTexture.create_from_image(awimg)

	# 4. Corrugated Tin Roof (64x64)
	var timg := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var rib := sin(x * 0.78) * 0.08
			timg.set_pixel(x, y, Color(0.32 + rib, 0.22 + rib * 0.7, 0.18 + rib * 0.5, 1.0))
	tin_tex = ImageTexture.create_from_image(timg)

func _build_sky_details() -> void:
	# Glowing moon disc + subtle star field
	moon_disc = MeshInstance3D.new()
	var ms := SphereMesh.new(); ms.radius = 4.2; ms.height = 8.4
	moon_disc.mesh = ms
	moon_disc.material_override = _mat(Color("#fef3c7"), 0.1, 0.0, Color("#fde68a"), 2.4)
	moon_disc.position = Vector3(28.0, 48.0, -142.0)
	add_child(moon_disc)
	var smat := _mat(Color("#e2e8f0"), 0.1, 0.0, Color("#e2e8f0"), 1.6)
	for i in range(0, 32):
		var sx := float((i * 73) % 140 - 70)
		var sy := 24.0 + float((i * 29) % 34)
		var sz := -135.0 + float((i * 19) % 40)
		_add_box(self, Vector3(0.35, 0.35, 0.35), Vector3(sx, sy, sz), smat)

func _build_power_lines() -> void:
	var wire_mat := _mat(Color("#0f1218"), 0.8)
	for wz in [6.0, -10.0, -26.0, -44.0, -62.0, -80.0, -96.0]:
		for h_off in [0.0, 0.45]:
			var w := _add_box(self, Vector3(22.0, 0.04, 0.04), Vector3(0.0, 6.85 + h_off, wz), wire_mat)
			w.rotation.z = 0.03 if h_off == 0.0 else -0.025

func switch_to_alley_401() -> void:
	if arch_sign_label: arch_sign_label.text = "পুরান ঢাকার ৪০১ নম্বর গলি"
	if arch_sign_label_back: arch_sign_label_back.text = "পুরান ঢাকার ৪০১ নম্বর গলি"
	world_env.background_color = Color("#08171c")
	world_env.fog_light_color = Color("#08171c")
	lights_off = false

func _mat(col: Color, rough: float = 0.72, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_wheel(parent: Node3D, pos: Vector3, radius: float = 0.34, width: float = 0.14) -> void:
	var tire := _add_cyl(parent, radius, radius, width, pos, _mat(Color("#0f1318"), 0.85), 14)
	tire.rotation.z = PI / 2.0
	var rim := _add_cyl(parent, radius * 0.56, radius * 0.56, width + 0.02, pos, _mat(Color("#cbd5e1"), 0.35, 0.8), 10)
	rim.rotation.z = PI / 2.0

func _add_bengali_sign(parent: Node3D, text: String, pos: Vector3, size: Vector3, bg: Color, fg: Color, rot_y: float = 0.0, px_size: float = 0.0085) -> Label3D:
	_add_box(parent, size, pos, _mat(bg, 0.5, 0.05, bg, 0.22), rot_y)
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font = font_bold
	lbl.font_size = 54
	lbl.pixel_size = px_size
	lbl.modulate = fg
	lbl.outline_size = 4
	lbl.outline_modulate = Color(0, 0, 0, 0.85)
	var offset := Vector3(0, 0, size.z * 0.54).rotated(Vector3.UP, rot_y)
	lbl.position = pos + offset
	lbl.rotation.y = rot_y
	parent.add_child(lbl)
	return lbl

func _build_environment() -> void:
	world_env = Environment.new()
	world_env.background_mode = Environment.BG_COLOR
	world_env.background_color = Color("#0c1628")
	world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_env.ambient_light_color = Color("#5a7099")
	world_env.ambient_light_energy = 0.88
	world_env.fog_enabled = true
	world_env.fog_light_color = Color("#0e1a2e")
	world_env.fog_density = 0.011
	env_node = WorldEnvironment.new()
	env_node.environment = world_env
	add_child(env_node)

	moon_light = DirectionalLight3D.new()
	moon_light.rotation_degrees = Vector3(-42, 26, 0)
	moon_light.light_color = Color("#b8d0f8")
	moon_light.light_energy = 1.05
	add_child(moon_light)

func _build_avenue_and_sidewalks() -> void:
	var asphalt := _mat(Color.WHITE, 1.0, 0.14)
	asphalt.albedo_texture = asphalt_tex
	asphalt.roughness_texture = puddle_rough_tex
	asphalt.uv1_scale = Vector3(4.0, 26.0, 1.0)
	var sidewalk := _mat(Color("#a88b7d"), 0.86)
	sidewalk.albedo_texture = brick_tex
	sidewalk.uv1_scale = Vector3(2.0, 24.0, 1.0)
	var curb_y := _mat(Color("#eab308"), 0.6)
	var curb_b := _mat(Color("#111317"), 0.6)
	var lane_w := _mat(Color("#e2e8f0"), 0.5, 0.0, Color("#e2e8f0"), 0.18)

	_add_box(self, Vector3(16.0, 0.12, 132.0), Vector3(0.0, -0.06, -46.0), asphalt)
	_add_box(self, Vector3(5.6, 0.24, 130.0), Vector3(-10.8, 0.12, -46.0), sidewalk)
	_add_box(self, Vector3(5.6, 0.24, 130.0), Vector3(10.8, 0.12, -46.0), sidewalk)
	_add_box(self, Vector3(1.1, 0.22, 118.0), Vector3(0.0, 0.11, -47.0), _mat(Color("#6b5c52"), 0.8))

	for i in range(0, 38):
		var cz := 11.0 - float(i) * 3.1
		var cmat := curb_y if i % 2 == 0 else curb_b
		_add_box(self, Vector3(0.18, 0.24, 1.5), Vector3(-0.56, 0.12, cz), cmat)
		_add_box(self, Vector3(0.18, 0.24, 1.5), Vector3(0.56, 0.12, cz), cmat)
		if i % 2 == 0:
			_add_box(self, Vector3(0.16, 0.02, 2.2), Vector3(-4.2, 0.012, cz), lane_w)
			_add_box(self, Vector3(0.16, 0.02, 2.2), Vector3(4.2, 0.012, cz), lane_w)

func _build_arch_and_flag() -> void:
	var pillar := _mat(Color("#9a3412"), 0.72)
	_add_box(self, Vector3(0.8, 7.6, 0.8), Vector3(-10.2, 3.8, 13.0), pillar)
	_add_box(self, Vector3(0.8, 7.6, 0.8), Vector3(10.2, 3.8, 13.0), pillar)
	arch_sign_label_back = _add_bengali_sign(self, "পুরান ঢাকার ৪০০ নম্বর গলি", Vector3(0.0, 7.3, 13.0), Vector3(12.2, 1.35, 0.35), Color("#1e1b2e"), Color("#fde047"), PI, 0.015)
	arch_sign_label = _add_bengali_sign(self, "পুরান ঢাকার ৪০০ নম্বর গলি", Vector3(0.0, 7.3, 12.6), Vector3(12.2, 1.35, 0.35), Color("#1e1b2e"), Color("#fde047"), 0.0, 0.015)

	_add_cyl(self, 0.05, 0.06, 6.2, Vector3(0.0, 3.2, -16.0), _mat(Color("#cbd5e1"), 0.4, 0.8))
	flag_mesh = _add_box(self, Vector3(2.2, 1.32, 0.04), Vector3(1.12, 5.55, -16.0), _mat(Color("#006a4e"), 0.7))
	var red_disc := _add_cyl(flag_mesh, 0.36, 0.36, 0.06, Vector3(-0.1, 0.0, 0.0), _mat(Color("#f42a41"), 0.7, 0.0, Color("#f42a41"), 0.25), 20)
	red_disc.rotation.x = PI / 2.0

func _build_buildings_and_shops() -> void:
	var wall_colors: Array[Color] = [Color("#3b3532"), Color("#443c38"), Color("#363d49"), Color("#4b3831"), Color("#3d3f35")]
	var win_lit := _mat(Color("#fde68a"), 0.3, 0.0, Color("#f59e0b"), 1.05)
	var win_dark := _mat(Color("#151c27"), 0.4)

	for idx in range(0, 8):
		var bz := 4.0 - float(idx) * 14.2
		for side in [-1, 1]:
			var h := 10.5 + float((idx * 3 + (1 if side > 0 else 0)) % 4) * 2.4
			var bx := float(side) * 15.8
			var wmat := _mat(wall_colors[(idx + (1 if side > 0 else 0)) % wall_colors.size()].lightened(0.28), 0.88)
			wmat.albedo_texture = brick_tex
			wmat.uv1_scale = Vector3(2.5, 2.5, 1.0)
			_add_box(self, Vector3(6.2, h, 12.6), Vector3(bx, h * 0.5, bz), wmat)
			for wy in range(1, int(h / 2.8)):
				for wz in [-3.5, 0.0, 3.5]:
					var lit := (idx + wy + int(wz)) % 3 != 0
					_add_box(self, Vector3(0.08, 1.35, 1.5), Vector3(float(side) * 12.65, float(wy) * 2.6 + 1.5, bz + wz), win_lit if lit else win_dark)

	var bulb_cols: Array[Color] = [Color("#fde047"), Color("#f97316"), Color("#38bdf8"), Color("#f43f5e")]
	for gz in [4.0, -14.0, -32.0, -52.0, -72.0, -90.0]:
		for b in range(-4, 5):
			var bc: Color = bulb_cols[abs(b) % bulb_cols.size()]
			_add_box(self, Vector3(0.18, 0.18, 0.18), Vector3(float(b) * 1.85, 6.2 - absf(float(b)) * 0.18, gz), _mat(bc, 0.2, 0.0, bc, 1.8))

	var shops := [
		{"id": "noor_elec", "title": "নূর ইলেকট্রনিক্স", "label": "নূর ইলেকট্রনিক্সের ক্যামেরা লগ দেখো", "z": -16.0, "bg": Color("#172554"), "fg": Color("#93c5fd")},
		{"id": "fuchka", "title": "রহিম মামার ফুচকা", "label": "রহিম মামার ফুচকা স্টলে সাক্ষ্য নাও", "z": -24.5, "bg": Color("#7c2d12"), "fg": Color("#fde047")},
		{"id": "fashion_house", "title": "নিউ ফ্যাশন হাউস", "label": "নিউ ফ্যাশন হাউসে জ্যাকেট বিল খোঁজো", "z": -33.0, "bg": Color("#581c87"), "fg": Color("#f5d0fe")},
		{"id": "mama_sweets", "title": "মামা সুইটস", "label": "মামা সুইটসের রাতের খাতা দেখো", "z": -42.5, "bg": Color("#7f1d1d"), "fg": Color("#fef08a")},
		{"id": "pharmacy", "title": "মায়া ফার্মেসি", "label": "মায়া ফার্মেসির তালা ও লগবুক", "z": -55.0, "bg": Color("#064e3b"), "fg": Color("#6ee7b7")},
		{"id": "jilapi", "title": "গরম জিলাপি স্টল", "label": "জিলাপির ঠোঙার গোপন রসিদ দেখো", "z": -64.0, "bg": Color("#9a3412"), "fg": Color("#fed7aa")},
		{"id": "kebab", "title": "কাবাব ঘর", "label": "কাবাব ঘরের বৃদ্ধের সাথে কথা বলো", "z": -82.0, "bg": Color("#451a03"), "fg": Color("#fbbf24")},
	]
	for sh in shops:
		var sx := 12.1
		var sz: float = sh["z"]
		_add_bengali_sign(self, sh["title"], Vector3(sx, 3.3, sz), Vector3(4.8, 0.9, 0.25), sh["bg"], sh["fg"], -PI / 2.0)
		var awm := _mat(sh["bg"].lightened(0.45), 0.72)
		awm.albedo_texture = awning_tex
		_add_box(self, Vector3(2.4, 0.14, 5.0), Vector3(10.8, 2.75, sz), awm)
		_add_box(self, Vector3(0.95, 1.0, 3.6), Vector3(10.4, 0.74, sz), _mat(Color("#78350f"), 0.7))
		_add_box(self, Vector3(0.6, 0.45, 0.6), Vector3(10.4, 1.46, sz - 0.8), _mat(sh["fg"], 0.4, 0.1, sh["fg"], 0.2))
		_add_box(self, Vector3(0.6, 0.35, 0.6), Vector3(10.4, 1.4, sz + 0.8), _mat(Color("#e2e8f0"), 0.45))
		interactables.append({"id": sh["id"], "label": sh["label"], "pos": Vector3(9.4, 1.2, sz), "radius": 5.5})

	var graf := Label3D.new()
	graf.text = "১০:৪৪"
	graf.font = font_bold
	graf.font_size = 110
	graf.pixel_size = 0.012
	graf.modulate = Color("#ef4444")
	graf.position = Vector3(12.55, 2.2, -11.0)
	graf.rotation.y = -PI / 2.0
	add_child(graf)

	_add_box(self, Vector3(1.15, 0.12, 1.15), Vector3(-9.5, 0.96, -18.0), _mat(Color("#d4a373"), 0.65))
	_add_box(self, Vector3(0.9, 0.7, 0.9), Vector3(-9.5, 0.56, -18.0), _mat(Color("#3f2e21"), 0.8))
	interactables.append({"id": "carrom", "label": "ক্যারাম বোর্ডের আড্ডায় কান পাতো", "pos": Vector3(-9.2, 1.1, -18.0), "radius": 5.0})

func _build_tea_stall_and_house() -> void:
	_add_bengali_sign(self, "আলী ভাইয়ের চা স্টল", Vector3(-11.4, 3.35, 3.0), Vector3(5.2, 0.95, 0.25), Color("#451a03"), Color("#fde047"), PI / 2.0)
	var tin_mat := _mat(Color("#e8c7b8"), 0.72)
	tin_mat.albedo_texture = tin_tex
	_add_box(self, Vector3(3.2, 0.16, 5.4), Vector3(-10.0, 2.85, 3.0), tin_mat)
	# Soft wispy radial tea kettle steam puffs (billboarded QuadMesh, zero hard bubble edges!)
	var pimg := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for py in 32:
		for px in 32:
			var dist := Vector2(px - 15.5, py - 15.5).length() / 15.5
			var a := maxf(0.0, 1.0 - dist * dist) * 0.22
			pimg.set_pixel(px, py, Color(0.95, 0.97, 1.0, a))
	var ptex := ImageTexture.create_from_image(pimg)
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_texture = ptex
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var steam := CPUParticles3D.new()
	steam.amount = 14; steam.lifetime = 1.6
	steam.position = Vector3(-9.4, 1.62, 3.0)
	steam.direction = Vector3(0.0, 1.0, 0.0); steam.spread = 22.0
	steam.initial_velocity_min = 0.45; steam.initial_velocity_max = 0.85
	steam.gravity = Vector3.ZERO
	var qm := QuadMesh.new(); qm.size = Vector2(0.42, 0.42)
	steam.mesh = qm
	steam.material_override = steam_mat
	add_child(steam)
	_add_box(self, Vector3(1.0, 1.0, 3.8), Vector3(-9.6, 0.74, 3.0), _mat(Color("#5c3a21"), 0.7))
	_add_cyl(self, 0.18, 0.22, 0.34, Vector3(-9.4, 1.42, 3.0), _mat(Color("#cbd5e1"), 0.28, 0.85))
	# Red/blue plastic stools outside tea stall
	for stz in [1.4, 2.3, 4.1]:
		_add_cyl(self, 0.19, 0.22, 0.44, Vector3(-8.4, 0.46, stz), _mat(Color("#dc2626") if stz < 3.0 else Color("#2563eb"), 0.48))
	_add_box(self, Vector3(0.32, 0.26, 0.48), Vector3(-9.4, 1.38, 1.6), _mat(Color("#422006"), 0.55))
	interactables.append({"id": "radio", "label": "আলী চাচার রেডিও ঘোরাও (পাজল ১)", "pos": Vector3(-9.0, 1.3, 1.6), "radius": 4.8})
	fan_node = Node3D.new()
	fan_node.position = Vector3(-9.8, 2.68, 3.0)
	add_child(fan_node)
	_add_box(fan_node, Vector3(1.3, 0.04, 0.14), Vector3.ZERO, _mat(Color("#1f2937"), 0.5))
	_add_box(fan_node, Vector3(0.14, 0.04, 1.3), Vector3.ZERO, _mat(Color("#1f2937"), 0.5))

	_add_box(self, Vector3(2.8, 0.24, 9.0), Vector3(-10.0, 4.28, -42.5), _mat(Color("#475569"), 0.82))
	_add_box(self, Vector3(0.16, 1.05, 9.0), Vector3(-8.65, 4.9, -42.5), _mat(Color("#1e293b"), 0.5, 0.7))
	_add_cyl(self, 0.08, 0.08, 4.6, Vector3(-8.9, 2.4, -39.0), _mat(Color("#334155"), 0.45, 0.8))
	interactables.append({"id": "iron_pipe", "label": "লোহার পাইপ বেয়ে দোতলার বারান্দায় ওঠো", "pos": Vector3(-8.5, 1.2, -39.0), "radius": 4.8})
	_add_box(self, Vector3(0.45, 0.06, 0.32), Vector3(-9.2, 0.30, -37.2), _mat(Color("#fef3c7"), 0.8), 0.35)
	interactables.append({"id": "diary", "label": "সিঁড়ির নিচে পোড়া ডায়েরি দেখো", "pos": Vector3(-8.4, 0.9, -37.2), "radius": 5.0})
	var dr_light := OmniLight3D.new()
	dr_light.light_color = Color("#dc2626")
	dr_light.light_energy = 2.6
	dr_light.omni_range = 6.5
	dr_light.position = Vector3(-10.0, 5.8, -45.2)
	add_child(dr_light)
	_add_box(self, Vector3(1.1, 0.85, 2.0), Vector3(-10.2, 4.82, -45.2), _mat(Color("#3f1215"), 0.6))
	interactables.append({"id": "darkroom", "label": "তিনতলার লাল ডার্করুম (ফিল্ম ডেভেলপ)", "pos": Vector3(-9.5, 5.0, -45.2), "radius": 6.0})

func _build_warehouse_and_control_room() -> void:
	_add_bengali_sign(self, "কন্ট্রোল রুম", Vector3(11.8, 3.25, -73.0), Vector3(4.0, 0.85, 0.25), Color("#0f172a"), Color("#38bdf8"), -PI / 2.0)
	_add_box(self, Vector3(1.4, 2.2, 2.2), Vector3(10.8, 1.34, -73.0), _mat(Color("#334155"), 0.5, 0.7))
	interactables.append({"id": "control_room", "label": "ব্রেকার সুইচ ও সিসিটিভি কন্ট্রোল রুম", "pos": Vector3(9.4, 1.2, -73.0), "radius": 5.8})

	_add_bengali_sign(self, "কেমিক্যাল গোডাউন", Vector3(-11.8, 4.1, -87.5), Vector3(5.6, 1.0, 0.3), Color("#450a0a"), Color("#fca5a5"), PI / 2.0)
	_add_box(self, Vector3(3.4, 4.0, 9.0), Vector3(-11.9, 2.1, -87.5), _mat(Color("#292524"), 0.9))
	for dz in [-2.6, -1.6, 2.2]:
		_add_cyl(self, 0.36, 0.36, 0.95, Vector3(-9.6, 0.72, -87.5 + dz), _mat(Color("#1e3a8a"), 0.48, 0.3))

func _build_chawkbazar_and_buriganga_ghat() -> void:
	_add_cyl(self, 0.65, 0.95, 16.5, Vector3(13.5, 8.25, -96.0), _mat(Color("#e2e8f0"), 0.72))
	_add_cyl(self, 0.08, 0.7, 3.0, Vector3(13.5, 18.0, -96.0), _mat(Color("#10b981"), 0.4, 0.5))
	_add_bengali_sign(self, "চকবাজার আজকের পত্রিকা", Vector3(11.4, 3.1, -98.0), Vector3(5.0, 0.9, 0.25), Color("#064e3b"), Color("#fde047"), -PI / 2.0)
	_add_box(self, Vector3(1.1, 0.95, 3.2), Vector3(9.8, 0.72, -98.0), _mat(Color("#78350f"), 0.75))
	interactables.append({"id": "newspaper", "label": "চকবাজার পত্রিকা স্টল ও প্রেস", "pos": Vector3(8.5, 1.2, -98.0), "radius": 6.0})

	_add_bengali_sign(self, "বুড়িগঙ্গা ঘাট", Vector3(0.0, 4.1, -110.2), Vector3(5.0, 0.9, 0.25), Color("#0c4a6e"), Color("#bae6fd"), 0.0)
	water_mesh = _add_box(self, Vector3(58.0, 0.2, 34.0), Vector3(0.0, -0.35, -130.0), _mat(Color("#0c2d48"), 0.14, 0.46))
	var wood_mat := _mat(Color("#6b4423"), 0.85)
	for s in range(0, 5):
		_add_box(self, Vector3(9.0, 0.22, 1.15), Vector3(0.0, 0.12 - float(s) * 0.1, -110.8 - float(s) * 1.1), wood_mat)
	for px in [-4.2, 4.2]:
		_add_cyl(self, 0.12, 0.14, 2.2, Vector3(px, 0.75, -114.6), wood_mat)
	_add_cyl(self, 0.05, 0.07, 4.4, Vector3(-3.8, 2.0, -112.4), _mat(Color("#926c3b"), 0.82))
	_add_box(self, Vector3(0.95, 0.06, 0.06), Vector3(-3.35, 4.0, -112.4), _mat(Color("#926c3b"), 0.82))
	var lantern := _add_box(self, Vector3(0.28, 0.4, 0.28), Vector3(-2.9, 3.65, -112.4), _mat(Color("#fbbf24"), 0.2, 0.0, Color("#f59e0b"), 3.2))
	var glight := OmniLight3D.new()
	glight.light_color = Color("#fbbf24")
	glight.light_energy = 2.8
	glight.omni_range = 13.0
	glight.position = lantern.position
	add_child(glight)

	boat_node = Node3D.new()
	boat_node.position = Vector3(0.0, -0.18, -118.2)
	add_child(boat_node)
	_add_box(boat_node, Vector3(7.6, 0.65, 2.0), Vector3(0.0, 0.15, 0.0), _mat(Color("#5c3a21"), 0.85))
	_add_box(boat_node, Vector3(1.8, 0.5, 1.3), Vector3(-4.2, 0.3, 0.0), _mat(Color("#4a2d18"), 0.85))
	_add_box(boat_node, Vector3(1.8, 0.5, 1.3), Vector3(4.2, 0.3, 0.0), _mat(Color("#4a2d18"), 0.85))
	var canopy := _add_cyl(boat_node, 1.05, 1.05, 3.2, Vector3(0.0, 0.95, 0.0), _mat(Color("#7c532c"), 0.9), 14)
	canopy.rotation.z = PI / 2.0
	_add_box(boat_node, Vector3(0.24, 0.3, 0.24), Vector3(-4.6, 0.85, 0.0), _mat(Color("#fde68a"), 0.2, 0.0, Color("#f59e0b"), 2.8))
	interactables.append({"id": "majhi", "label": "রহমত মাঝির নৌকা ও সাক্ষ্য", "pos": Vector3(0.0, 1.1, -113.5), "radius": 6.8})

func _build_streetlamps_and_trees() -> void:
	var pole_mat := _mat(Color("#334155"), 0.55, 0.7)
	var lamp_mat := _mat(Color("#fef08a"), 0.2, 0.0, Color("#f5ae48"), 2.6)
	var trunk_mat := _mat(Color("#4e342e"), 0.9)
	var leaf_mat := _mat(Color("#1e4620"), 0.86)
	for i in range(0, 7):
		var lz := 4.0 - float(i) * 18.0
		_add_cyl(self, 0.09, 0.13, 6.8, Vector3(0.0, 3.4, lz), pole_mat)
		_add_box(self, Vector3(3.4, 0.1, 0.12), Vector3(0.0, 6.7, lz), pole_mat)
		_add_box(self, Vector3(0.42, 0.14, 0.28), Vector3(-1.5, 6.62, lz), lamp_mat)
		_add_box(self, Vector3(0.42, 0.14, 0.28), Vector3(1.5, 6.62, lz), lamp_mat)
		if i % 2 == 0:
			var ol := OmniLight3D.new()
			ol.light_color = Color("#ffcf87")
			ol.light_energy = 3.8
			ol.omni_range = 20.0
			ol.position = Vector3(0.0, 6.2, lz)
			add_child(ol)
			street_lights.append({"light": ol, "base": 3.8, "idx": i})
		if i < 6:
			var tz := lz - 9.0
			_add_cyl(self, 0.16, 0.24, 3.0, Vector3(0.0, 1.5, tz), trunk_mat)
			var crown := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.55; sm.height = 2.6
			crown.mesh = sm
			crown.material_override = leaf_mat
			crown.position = Vector3(0.0, 3.65, tz)
			add_child(crown)

func _build_character_node(char_id: String, pos: Vector3, label_text: String, shirt_col: Color, bottom_col: Color, is_hooded: bool = false, radius: float = 5.4) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var ring := _add_cyl(root, 0.48, 0.48, 0.03, Vector3(0, 0.02, 0), _mat(shirt_col, 0.4, 0.0, shirt_col, 0.65), 18)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glb_path := "res://assets/models/%s.glb" % char_id
	var loaded_glb := false
	if char_id in ["ali", "neela", "jabbar"] and ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path)
		if packed != null:
			var inst := packed.instantiate()
			inst.scale = Vector3(0.88, 0.88, 0.88)
			inst.position = Vector3(0, 0.96, 0)
			inst.rotation.y = PI
			root.add_child(inst)
			_add_cyl(root, 0.21, 0.25, 0.72, Vector3(0, 0.36, 0), _mat(bottom_col, 0.78), 14)
			_add_box(root, Vector3(0.11, 0.08, 0.22), Vector3(-0.09, 0.04, 0.05), _mat(Color("#111418"), 0.6))
			_add_box(root, Vector3(0.11, 0.08, 0.22), Vector3(0.09, 0.04, 0.05), _mat(Color("#111418"), 0.6))
			# Properly proportioned lower arms below shoulders (clear of head/ears/chest!) + signature props
			_add_cyl(root, 0.042, 0.036, 0.36, Vector3(-0.33, 0.64, 0.0), _mat(shirt_col, 0.7))
			_add_cyl(root, 0.042, 0.036, 0.36, Vector3(0.33, 0.64, 0.04), _mat(shirt_col, 0.7))
			if char_id == "ali":
				_add_cyl(root, 0.048, 0.036, 0.1, Vector3(0.35, 0.56, 0.18), _mat(Color("#fef3c7"), 0.3, 0.0, Color("#fde68a"), 0.2))
			elif char_id == "neela":
				_add_cyl(root, 0.048, 0.048, 0.025, Vector3(0.35, 0.62, 0.2), _mat(Color("#f59e0b"), 0.2, 0.8, Color("#f59e0b"), 1.0))
			elif char_id == "jabbar":
				var rod := _add_cyl(root, 0.02, 0.02, 0.82, Vector3(0.35, 0.62, 0.28), _mat(Color("#cbd5e1"), 0.25, 0.88))
				rod.rotation.x = PI / 2.6
			loaded_glb = true

	if not loaded_glb:
		_add_cyl(root, 0.24, 0.28, 0.72, Vector3(0, 0.36, 0), _mat(bottom_col, 0.8), 12)
		_add_cyl(root, 0.26, 0.24, 0.78, Vector3(0, 1.06, 0), _mat(shirt_col, 0.7), 12)
		var head := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radius = 0.2; hs.height = 0.42
		head.mesh = hs
		head.material_override = _mat(Color("#966447"), 0.55)
		head.position = Vector3(0, 1.62, 0)
		root.add_child(head)
		if is_hooded:
			_add_box(root, Vector3(0.46, 0.48, 0.42), Vector3(0, 1.64, -0.05), _mat(Color("#0f172a"), 0.68))
			_add_box(root, Vector3(0.1, 0.025, 0.02), Vector3(0.07, 1.56, 0.19), _mat(Color("#ef4444"), 0.4, 0.0, Color("#ef4444"), 0.4))
			sohel_flame = OmniLight3D.new()
			sohel_flame.light_color = Color("#f97316")
			sohel_flame.light_energy = 2.0
			sohel_flame.omni_range = 4.2
			sohel_flame.position = Vector3(0.28, 1.18, 0.32)
			root.add_child(sohel_flame)

	character_nodes[char_id] = root
	if label_text != "":
		interactables.append({"id": char_id, "label": label_text, "pos": pos + Vector3(0, 1.2, 0), "radius": radius, "node": root})
	return root

func _build_characters() -> void:
	var ali_n := _build_character_node("ali", Vector3(-8.8, 0.24, 3.0), "আলী চাচার সাথে কথা বলো", Color("#dcd7c9"), Color("#1b3b5a"))
	ali_n.rotation.y = 0.85
	jabbar_node = _build_character_node("jabbar", Vector3(-4.2, 0.0, -24.0), "জব্বার ভাইয়ের মুখোমুখি হও", Color("#2f2a2b"), Color("#1f2937"))
	# Stealth patrol cone attached to Jabbar
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.1; cone_mesh.bottom_radius = 1.6; cone_mesh.height = 5.0
	jabbar_cone = MeshInstance3D.new()
	jabbar_cone.mesh = cone_mesh
	jabbar_cone.material_override = _mat(Color("#fb923c"), 0.3, 0.0, Color("#fb923c"), 0.8, 0.18)
	jabbar_cone.rotation.x = -PI / 2.0
	jabbar_cone.position = Vector3(0, 1.1, 2.7)
	jabbar_node.add_child(jabbar_cone)
	var neela_n := _build_character_node("neela", Vector3(-9.5, 4.38, -42.5), "দোতলার বারান্দায় নীলার সাথে কথা বলো", Color("#1e4d52"), Color("#5b1d30"))
	neela_n.rotation.y = 1.2
	_build_character_node("sohel", Vector3(-8.6, 0.24, -87.5), "সোহেলের মুখোমুখি হও (গোডাউন)", Color("#111827"), Color("#0f172a"), true, 6.2)
	var majhi_n := _build_character_node("majhi", Vector3(-2.3, -0.05, -114.2), "", Color("#e2e8f0"), Color("#334155"))
	majhi_n.rotation.y = 0.35

func _build_living_crowd() -> void:
	# Shopkeepers standing behind right-side counters
	for sk in [[10.9, -24.5, Color("#f59e0b")], [10.9, -33.0, Color("#a855f7")], [10.9, -64.0, Color("#f97316")], [10.9, -82.0, Color("#eab308")]]:
		_build_character_node("sk", Vector3(sk[0], 0.24, sk[1]), "", sk[2], Color("#1e293b"))
	# 2 walking sidewalk pedestrians
	for p in [[-10.2, -12.0, -1.0, 1.6, Color("#38bdf8")], [9.8, -50.0, 1.0, 1.8, Color("#4ade80")]]:
		var pn := _build_character_node("ped", Vector3(p[0], 0.24, p[1]), "", p[4], Color("#0f172a"))
		pedestrians.append({"node": pn, "dir": p[2], "speed": p[3]})
	# 2 cute low-poly Old Dhaka street dogs (placed clear of Ali Chacha's initial spawn prompt!)
	for dz in [8.2, -14.5]:
		var dog := Node3D.new()
		dog.position = Vector3(-8.4, 0.24, dz)
		add_child(dog)
		_add_box(dog, Vector3(0.28, 0.24, 0.56), Vector3(0, 0.26, 0), _mat(Color("#a16207"), 0.85))
		_add_box(dog, Vector3(0.2, 0.2, 0.22), Vector3(0, 0.36, 0.32), _mat(Color("#854d0e"), 0.85))
		var tail := _add_box(dog, Vector3(0.05, 0.2, 0.05), Vector3(0, 0.38, -0.3), _mat(Color("#a16207"), 0.85))
		dog_tails.append(tail)
		interactables.append({"id": "street_dog", "label": "পথকুকুরটিকে আদর করো", "pos": dog.position + Vector3(0, 0.4, 0), "radius": 2.6})

func _build_vehicles() -> void:
	var specs := [
		{"lane_x": -6.0, "dir": -1.0, "z": 6.0, "speed": 2.9, "type": "rickshaw"},
		{"lane_x": -2.7, "dir": -1.0, "z": -18.0, "speed": 5.5, "type": "cng"},
		{"lane_x": -2.7, "dir": -1.0, "z": -60.0, "speed": 6.2, "type": "suv"},
		{"lane_x": 2.7, "dir": 1.0, "z": -92.0, "speed": 6.8, "type": "bus"},
		{"lane_x": 6.0, "dir": 1.0, "z": -46.0, "speed": 5.2, "type": "police"},
		{"lane_x": 6.0, "dir": 1.0, "z": -8.0, "speed": 7.2, "type": "bike"},
	]
	for s in specs:
		var vn := Node3D.new()
		vn.position = Vector3(s["lane_x"], 0.0, s["z"])
		if s["dir"] < 0: vn.rotation.y = PI
		add_child(vn)
		var vtype: String = s["type"]
		if vtype == "rickshaw":
			_add_box(vn, Vector3(1.15, 0.45, 1.3), Vector3(0, 0.65, -0.35), _mat(Color("#b91c1c"), 0.55))
			_add_box(vn, Vector3(1.18, 0.95, 0.92), Vector3(0, 1.32, -0.52), _mat(Color("#15803d"), 0.6))
			_add_box(vn, Vector3(1.18, 0.2, 1.0), Vector3(0, 1.82, -0.52), _mat(Color("#eab308"), 0.55))
			# Puller silhouette + 3 wheels
			_add_cyl(vn, 0.16, 0.18, 0.62, Vector3(0, 1.05, 0.65), _mat(Color("#e2e8f0"), 0.7))
			var ph := MeshInstance3D.new()
			var sp := SphereMesh.new(); sp.radius = 0.14; sp.height = 0.28
			ph.mesh = sp; ph.material_override = _mat(Color("#8c5838"), 0.6); ph.position = Vector3(0, 1.48, 0.65)
			vn.add_child(ph)
			_add_wheel(vn, Vector3(-0.6, 0.34, -0.5), 0.34, 0.08)
			_add_wheel(vn, Vector3(0.6, 0.34, -0.5), 0.34, 0.08)
			_add_wheel(vn, Vector3(0.0, 0.34, 0.9), 0.32, 0.08)
			ride_rickshaw = vn
			interactables.append({"id": "rickshaw_ride", "label": "কাদের মিয়ার রিকশায় ওঠো (R)", "pos": vn.position + Vector3(0, 1.1, 0), "radius": 4.8, "node": vn})
		elif vtype == "cng":
			_add_box(vn, Vector3(1.38, 1.15, 2.5), Vector3(0, 0.85, 0), _mat(Color("#15803d"), 0.4))
			_add_box(vn, Vector3(1.42, 0.14, 2.52), Vector3(0, 0.52, 0), _mat(Color("#facc15"), 0.4))
			_add_box(vn, Vector3(1.25, 0.55, 0.06), Vector3(0, 1.18, 1.26), _mat(Color("#93c5fd"), 0.2, 0.2))
			_add_wheel(vn, Vector3(-0.68, 0.25, -0.78), 0.25, 0.12)
			_add_wheel(vn, Vector3(0.68, 0.25, -0.78), 0.25, 0.12)
			_add_wheel(vn, Vector3(0.0, 0.25, 0.98), 0.25, 0.12)
		elif vtype == "bus":
			_add_box(vn, Vector3(2.38, 2.55, 7.6), Vector3(0, 1.68, 0), _mat(Color("#b91c1c"), 0.42, 0.2))
			_add_box(vn, Vector3(2.42, 0.22, 7.64), Vector3(0, 1.0, 0), _mat(Color("#fde047"), 0.4))
			_add_box(vn, Vector3(2.1, 0.82, 0.08), Vector3(0, 2.15, 3.82), _mat(Color("#93c5fd"), 0.2, 0.3))
			_add_bengali_sign(vn, "৪০০ গলি - চকবাজার - সদরঘাট", Vector3(0, 2.75, 3.84), Vector3(2.0, 0.38, 0.06), Color("#090d14"), Color("#fde047"), 0.0, 0.0042)
			for wz in [-2.6, -0.8, 1.0, 2.6]:
				_add_box(vn, Vector3(2.42, 0.65, 1.25), Vector3(0, 2.08, wz), _mat(Color("#fde68a"), 0.3, 0.0, Color("#f59e0b"), 0.32))
			for wz in [-2.4, 2.2]:
				_add_wheel(vn, Vector3(-1.18, 0.45, wz), 0.45, 0.22)
				_add_wheel(vn, Vector3(1.18, 0.45, wz), 0.45, 0.22)
		elif vtype == "police":
			_add_box(vn, Vector3(1.88, 1.12, 4.35), Vector3(0, 0.88, 0), _mat(Color("#1e3a8a"), 0.38, 0.3))
			_add_box(vn, Vector3(1.75, 0.68, 2.0), Vector3(0, 1.72, 0.3), _mat(Color("#f8fafc"), 0.38))
			police_red = _add_box(vn, Vector3(0.45, 0.16, 0.25), Vector3(-0.35, 2.12, 0.4), _mat(Color("#ef4444"), 0.2, 0.0, Color("#ef4444"), 3.2))
			police_blue = _add_box(vn, Vector3(0.45, 0.16, 0.25), Vector3(0.35, 2.12, 0.4), _mat(Color("#3b82f6"), 0.2, 0.0, Color("#3b82f6"), 3.2))
			for wz in [-1.35, 1.35]:
				_add_wheel(vn, Vector3(-0.92, 0.34, wz), 0.34, 0.18)
				_add_wheel(vn, Vector3(0.92, 0.34, wz), 0.34, 0.18)
		elif vtype == "suv":
			_add_box(vn, Vector3(1.92, 1.0, 4.35), Vector3(0, 0.86, 0), _mat(Color("#0f172a"), 0.28, 0.5))
			_add_box(vn, Vector3(1.72, 0.68, 2.85), Vector3(0, 1.66, -0.15), _mat(Color("#1e293b"), 0.28, 0.4))
			for wz in [-1.35, 1.35]:
				_add_wheel(vn, Vector3(-0.94, 0.34, wz), 0.34, 0.18)
				_add_wheel(vn, Vector3(0.94, 0.34, wz), 0.34, 0.18)
		else: # bike
			_add_box(vn, Vector3(0.32, 0.6, 1.65), Vector3(0, 0.68, 0), _mat(Color("#334155"), 0.4, 0.5))
			_add_cyl(vn, 0.15, 0.18, 0.62, Vector3(0, 1.25, -0.05), _mat(Color("#ef4444"), 0.6))
			var hel := MeshInstance3D.new()
			var hsm := SphereMesh.new(); hsm.radius = 0.16; hsm.height = 0.3
			hel.mesh = hsm; hel.material_override = _mat(Color("#0f172a"), 0.2, 0.3); hel.position = Vector3(0, 1.68, 0.0)
			vn.add_child(hel)
			_add_wheel(vn, Vector3(0, 0.3, -0.62), 0.3, 0.1)
			_add_wheel(vn, Vector3(0, 0.3, 0.62), 0.3, 0.1)
		_add_box(vn, Vector3(0.85, 0.14, 0.08), Vector3(0, 0.72, 2.2 if vtype in ["suv", "police"] else (3.84 if vtype == "bus" else 1.28)), _mat(Color("#fef9c3"), 0.2, 0.0, Color("#fde047"), 2.4))
		vehicles.append({"node": vn, "dir": s["dir"], "speed": s["speed"], "type": vtype})

func _build_rain() -> void:
	rain_particles = CPUParticles3D.new()
	rain_particles.amount = 260
	rain_particles.lifetime = 0.85
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(16.0, 1.0, 48.0)
	rain_particles.position = Vector3(0.0, 14.0, -45.0)
	rain_particles.direction = Vector3(0.05, -1.0, 0.0)
	rain_particles.spread = 4.0
	rain_particles.initial_velocity_min = 18.0
	rain_particles.initial_velocity_max = 22.0
	var pm := BoxMesh.new()
	pm.size = Vector3(0.03, 0.55, 0.03)
	rain_particles.mesh = pm
	rain_particles.material_override = _mat(Color(0.75, 0.86, 1.0, 0.42), 0.1, 0.0, Color(0.6, 0.78, 1.0), 0.35)
	add_child(rain_particles)

func set_lights_off(off: bool) -> void:
	lights_off = off

func start_sunrise() -> void:
	sunrise_active = true
	sunrise_progress = 0.0
	AudioManager.play_sfx("birds")

func get_ride_pos() -> Vector3:
	return ride_rickshaw.position if ride_rickshaw else Vector3(-6.0, 0.0, 6.0)

func is_jabbar_spotting(player_pos: Vector3, hidden: bool) -> bool:
	if jabbar_node == null or jabbar_ally or lights_off or sunrise_active or hidden:
		return false
	if loop_num < 2 and loop_minutes < 14.0:
		return false
	var to_p := player_pos - jabbar_node.position
	to_p.y = 0.0
	if to_p.length() < 0.7 or to_p.length() > 5.0:
		return false
	var fwd := Vector3(sin(jabbar_node.rotation.y), 0.0, cos(jabbar_node.rotation.y))
	return fwd.dot(to_p.normalized()) > 0.62

func _process(delta: float) -> void:
	elapsed += delta
	if flag_mesh: flag_mesh.rotation.y = sin(elapsed * 3.8) * 0.16
	if fan_node: fan_node.rotation.y += delta * 6.8
	if boat_node:
		boat_node.position.y = -0.18 + sin(elapsed * 1.5) * 0.05
		boat_node.rotation.z = sin(elapsed * 1.1) * 0.025
	if water_mesh: water_mesh.position.y = -0.35 + sin(elapsed * 1.8) * 0.04
	if sohel_flame: sohel_flame.light_energy = 1.6 + absf(sin(elapsed * 12.0)) * 0.9
	if police_red and police_blue:
		var blink := int(elapsed * 5.0) % 2 == 0
		police_red.visible = blink
		police_blue.visible = not blink
	for dt_tail in dog_tails:
		dt_tail.rotation.z = sin(elapsed * 7.0) * 0.4
	for p in pedestrians:
		var pn: Node3D = p["node"]
		pn.position.z += float(p["dir"]) * float(p["speed"]) * delta
		if pn.position.z < -104.0: pn.position.z = 10.0
		elif pn.position.z > 10.0: pn.position.z = -104.0

	if jabbar_node:
		var stealth_active := (loop_num >= 2 or loop_minutes >= 14.0) and not jabbar_ally and not lights_off and not sunrise_active
		jabbar_cone.visible = stealth_active
		var pdir := sin(elapsed * 0.35)
		jabbar_node.position.z = -25.0 + pdir * 4.5
		jabbar_node.rotation.y = 0.0 if cos(elapsed * 0.35) >= 0.0 else PI
		for it in interactables:
			if it["id"] == "jabbar":
				it["pos"] = jabbar_node.position + Vector3(0, 1.2, 0)

	for v in vehicles:
		var vn: Node3D = v["node"]
		vn.position.z += float(v["dir"]) * float(v["speed"]) * delta
		if vn.position.z < -108.0: vn.position.z = 12.0
		elif vn.position.z > 12.0: vn.position.z = -108.0
		if vn == ride_rickshaw:
			for it in interactables:
				if it["id"] == "rickshaw_ride":
					it["pos"] = vn.position + Vector3(0, 1.1, 0)

	if sunrise_active:
		sunrise_progress = minf(1.0, sunrise_progress + delta * 0.34)
		var dawn := Color("#0c1628").lerp(Color("#f59e0b"), minf(1.0, sunrise_progress * 1.3))
		if sunrise_progress > 0.5:
			dawn = dawn.lerp(Color("#60a5fa"), (sunrise_progress - 0.5) * 1.6)
		world_env.background_color = dawn
		world_env.fog_light_color = dawn
		moon_light.light_color = Color("#fde68a")
		moon_light.light_energy = 1.0 + sunrise_progress * 2.0
		rain_particles.emitting = false
	else:
		rain_particles.emitting = true
		if not lights_off and loop_minutes >= 8.0:
			lightning_timer -= delta
			if lightning_timer <= 0.0:
				lightning_flash = 1.0
				lightning_timer = randf_range(16.0, 28.0)
				AudioManager.play_sfx("thunder")
				emit_signal("lightning_struck")
		if lightning_flash > 0.0:
			lightning_flash = maxf(0.0, lightning_flash - delta * 4.2)
			moon_light.light_energy = 1.05 + lightning_flash * 2.6
			world_env.background_color = Color("#0c1628").lerp(Color("#dbeafe"), lightning_flash * 0.38)
		else:
			moon_light.light_energy = 1.05
			world_env.background_color = Color("#0c1628")

	for sl in street_lights:
		var l: OmniLight3D = sl["light"]
		if lights_off or sunrise_active:
			l.light_energy = 0.0
		elif loop_minutes >= 36.0:
			l.light_energy = float(sl["base"]) * (0.35 if sin(elapsed * 16.0 + float(sl["idx"])) > 0.7 else 1.0)
		else:
			l.light_energy = float(sl["base"]) * (0.94 + sin(elapsed * 2.5 + float(sl["idx"])) * 0.06)
