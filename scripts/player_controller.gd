extends Node3D
# First-person Old Dhaka Player Camera, Torchlight, Footsteps, Mobile Touch & Rickshaw Ride (Godot 4.8)

signal interact_requested(interact_id: String)
signal hover_changed(item: Dictionary)

var camera: Camera3D
var torch: SpotLight3D
var world: Node3D

var yaw := 0.72
var pitch := -0.02
var base_y := 1.72
var on_balcony := false
var riding := false
var torch_on := false
var ui_blocked := true
var dragging := false
var last_mouse := Vector2.ZERO
var current_hover: Dictionary = {}
var mobile_move := Vector2.ZERO
var step_timer := 0.0

func setup(world_ref: Node3D) -> void:
	world = world_ref
	position = Vector3(-7.0, 1.72, 4.5)
	camera = Camera3D.new()
	camera.fov = 64.0
	camera.current = true
	add_child(camera)

	torch = SpotLight3D.new()
	torch.light_color = Color("#fff5d6")
	torch.light_energy = 0.0
	torch.spot_range = 24.0
	torch.spot_angle = 36.0
	camera.add_child(torch)
	_apply_rot()

func _apply_rot() -> void:
	rotation.y = yaw
	camera.rotation.x = pitch

func is_hidden_under_awning() -> bool:
	return absf(position.x) > 8.35 and not torch_on and not on_balcony

func set_mobile_move(dir: Vector2) -> void:
	mobile_move = dir

func teleport_to(zone_id: String) -> void:
	for z in GameData.ZONES:
		if z["id"] == zone_id:
			riding = false
			on_balcony = (zone_id == "balcony")
			position = z["pos"]
			base_y = position.y
			yaw = float(z["yaw"])
			pitch = float(z["pitch"])
			_apply_rot()
			return

func set_pose(pos: Vector3, next_yaw: float, next_pitch: float) -> void:
	riding = false
	on_balcony = false
	position = pos
	base_y = pos.y
	yaw = next_yaw
	pitch = next_pitch
	_apply_rot()

func toggle_torch() -> bool:
	torch_on = not torch_on
	torch.light_energy = 7.5 if torch_on else 0.0
	AudioManager.play_sfx("switch")
	return torch_on

func toggle_rickshaw() -> bool:
	riding = not riding
	AudioManager.play_sfx("bell")
	if riding:
		position = world.get_ride_pos() + Vector3(0, 1.85, 0)
	else:
		position.x = clampf(position.x, -9.2, 9.2)
		position.y = 1.72
		base_y = 1.72
	return riding

func trigger_nearest() -> void:
	if not current_hover.is_empty():
		emit_signal("interact_requested", str(current_hover["id"]))

func capture_snapshot() -> String:
	var dir := "user://snaps"
	DirAccess.make_dir_recursive_absolute(dir)
	var fname := "%s/snap_%d.jpg" % [dir, Time.get_unix_time_from_system()]
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_jpg(fname, 0.85)
		return fname
	return ""

func detect_photo_clue() -> Dictionary:
	# Smart angular ray-target detection matching Three.js DSLR clue targeting!
	var fwd := -camera.global_transform.basis.z
	var targets := [
		{"id": "photo_graffiti", "label": "দেয়ালের “১০:৪৪” গ্রাফিতি", "pos": Vector3(12.2, 2.2, -11.0), "max_d": 18.0},
		{"id": "photo_warehouse", "label": "কেমিক্যাল গোডাউনের সাইনবোর্ড", "pos": Vector3(-11.8, 3.2, -87.5), "max_d": 22.0},
		{"id": "photo_sohel", "label": "হুডি পরা সন্দেহভাজন (সোহেল)", "pos": Vector3(-8.6, 1.4, -87.5), "max_d": 20.0},
	]
	for t in targets:
		var to_t: Vector3 = t["pos"] - camera.global_position
		if to_t.length() < float(t["max_d"]) and fwd.dot(to_t.normalized()) > 0.88:
			return t
	for v in world.vehicles:
		if str(v["type"]) == "suv":
			var to_s: Vector3 = v["node"].global_position + Vector3(0, 1.0, 0) - camera.global_position
			if to_s.length() < 24.0 and fwd.dot(to_s.normalized()) > 0.88:
				return {"id": "photo_suv", "label": "কালো SUV (ঢাকা মেট্রো-ঘ ১৮-৯৯০১)"}
	return {}

func _unhandled_input(event: InputEvent) -> void:
	if ui_blocked:
		dragging = false
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		last_mouse = event.position
	elif event is InputEventMouseMotion and dragging:
		var d: Vector2 = event.position - last_mouse
		last_mouse = event.position
		yaw -= d.x * 0.0045
		pitch = clampf(pitch - d.y * 0.004, -0.55, 0.6)
		_apply_rot()
	elif event is InputEventScreenDrag:
		yaw -= event.relative.x * 0.0048
		pitch = clampf(pitch - event.relative.y * 0.004, -0.55, 0.6)
		_apply_rot()

func _process(delta: float) -> void:
	if world == null:
		return
	if riding and world.ride_rickshaw != null:
		var rp: Vector3 = world.ride_rickshaw.position
		position = Vector3(rp.x, 1.95, rp.z)
		if not ui_blocked and (Input.is_action_pressed("move_forward") or mobile_move.y > 0.2):
			world.ride_rickshaw.position.z -= 4.2 * delta
		_apply_rot()
	elif not ui_blocked:
		var mv := mobile_move
		if Input.is_action_pressed("move_forward"): mv.y += 1.0
		if Input.is_action_pressed("move_back"): mv.y -= 1.0
		if Input.is_action_pressed("move_right"): mv.x += 1.0
		if Input.is_action_pressed("move_left"): mv.x -= 1.0
		if mv.length() > 0.05:
			mv = mv.normalized()
			var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
			var rgt := Vector3(cos(yaw), 0.0, -sin(yaw))
			position += (fwd * mv.y + rgt * mv.x) * 7.2 * delta
			if on_balcony:
				position.x = clampf(position.x, -10.1, -8.6)
				position.z = clampf(position.z, -46.6, -39.6)
			else:
				position.x = clampf(position.x, -9.5, 9.5)
				position.z = clampf(position.z, -114.0, 13.0)
				if position.z > -106.0 and position.z < 11.0 and absf(position.x) < 0.72:
					position.x = -0.72 if position.x < 0.0 else 0.72
			position.y = base_y + sin(Time.get_ticks_msec() * 0.008) * 0.03
			step_timer -= delta
			if step_timer <= 0.0:
				AudioManager.play_sfx("footstep")
				step_timer = 0.44
		else:
			position.y = base_y

	var best: Dictionary = {}
	var best_d := 9999.0
	for it in world.interactables:
		var d := position.distance_to(it["pos"])
		if d < float(it["radius"]) and d < best_d:
			best_d = d
			best = it
	if str(best.get("id", "")) != str(current_hover.get("id", "")):
		current_hover = best
		emit_signal("hover_changed", best)
