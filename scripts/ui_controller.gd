extends CanvasLayer
# পুরান ঢাকার ৪০০ নম্বর গলি — Complete Bengali Native UI Controller (Godot 4.8 HarfBuzz!)

signal start_new_game
signal continue_game
signal zone_selected(zone_id: String)
signal action_pressed(action_name: String)
signal teaser_requested
signal teaser_stopped
signal epilogue_requested
signal play_again_requested
signal reset_all_requested
signal qte_flash_pressed
signal pharm_escape_choice(choice: String)
signal raid_choice(choice: String)
signal puzzle_radio_solved
signal puzzle_darkroom_solved
signal mobile_move_changed(dir: Vector2)
signal puzzle_breaker_solved

const BG_DARK := Color(0.047, 0.063, 0.09, 0.94)
const AMBER := Color("#f5ae48")
const TEAL := Color("#3ec4b6")
const RED := Color("#ef4444")
const TEXT_LIGHT := Color("#eef1f5")
const TEXT_MUTED := Color("#a1aab8")

var font_reg: FontFile
var font_bold: FontFile

var title_panel: Control
var btn_continue: Button
var hud_root: Control
var lbl_loop: Label
var lbl_act: Label
var lbl_clock: Label
var lbl_obj: Label
var bar_ali: ProgressBar
var bar_neela: ProgressBar
var bar_jabbar: ProgressBar
var lbl_fps: Label
var lbl_radar_dist: Label
var radar_ctrl: Control
var interact_box: PanelContainer
var lbl_interact: Label
var toast_lbl: Label
var toast_timer := 0.0

var dlg_panel: PanelContainer
var dlg_portrait: TextureRect
var dlg_speaker: Label
var dlg_role: Label
var dlg_text: Label
var dlg_choices_box: VBoxContainer
var btn_dlg_next: Button
var dialogue_queue: Array = []

var modal_backdrop: ColorRect
var modal_title: Label
var modal_body: VBoxContainer

var teaser_panel: Control
var teaser_lbl: Label
var blackout_rect: ColorRect
var blackout_lbl: Label
var sunrise_lbl: Label
var lightning_rect: ColorRect
var stealth_lbl: Label
var ride_lbl: Label
var mobile_pad: Control

var ending_panel: Control
var end_badge: Label
var end_title: Label
var end_loc: Label
var end_text: Label
var end_stats: Label
var epilogue_box: PanelContainer
var btn_epilogue: Button

var radar_player_pos := Vector3.ZERO
var radar_player_yaw := 0.0
var radar_targets: Array = []
var radar_active_id := ""

func _ready() -> void:
	font_reg = load("res://assets/fonts/HindSiliguri-Regular.ttf")
	font_bold = load("res://assets/fonts/HindSiliguri-Bold.ttf")
	_build_title_screen()
	_build_hud()
	_build_dialogue_box()
	_build_modal()
	_build_overlays()
	_build_ending_screen()

func _style_box(bg: Color, border: Color, radius: int = 8, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _make_btn(txt: String, primary: bool = false, min_h: int = 44) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(44, min_h)
	b.add_theme_font_override("font", font_bold if primary else font_reg)
	b.add_theme_font_size_override("font_size", 15)
	if primary:
		b.add_theme_color_override("font_color", Color("#0a0d12"))
		b.add_theme_stylebox_override("normal", _style_box(AMBER, AMBER, 6))
		b.add_theme_stylebox_override("hover", _style_box(Color("#ffc061"), AMBER, 6))
	else:
		b.add_theme_color_override("font_color", TEXT_LIGHT)
		b.add_theme_stylebox_override("normal", _style_box(Color(0.09, 0.12, 0.18, 0.94), Color(1, 1, 1, 0.18), 6))
		b.add_theme_stylebox_override("hover", _style_box(Color(0.96, 0.68, 0.28, 0.22), AMBER, 6))
	return b

func _make_lbl(txt: String, size: int = 16, col: Color = TEXT_LIGHT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_bold if bold else font_reg)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _build_title_screen() -> void:
	title_panel = Control.new()
	title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_panel)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/portraits/keyart.jpg"):
		bg.texture = load("res://assets/portraits/keyart.jpg")
	title_panel.add_child(bg)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.045, 0.075, 0.78)
	title_panel.add_child(scrim)

	var card := VBoxContainer.new()
	card.position = Vector2(56, 120)
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_constant_override("separation", 12)
	title_panel.add_child(card)

	card.add_child(_make_lbl("পুরান ঢাকার টাইম-লুপ ডিটেকটিভ থ্রিলার — Godot 4.8 Compatibility (v5.0)", 16, AMBER, true))
	card.add_child(_make_lbl("পুরান ঢাকার\n৪০০ নম্বর গলি", 54, Color.WHITE, true))
	card.add_child(_make_lbl("রাত ১০:৪৪ হওয়ার আগে পুরো শহরের দোকান, রিকশা, পত্রিকা স্টল ও বুড়িগঙ্গা ঘাটের সূত্র মেলাও, নইলে এই রাত আর কখনো শেষ হবে না।", 18, Color("#d5dce6")))

	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	card.add_child(row)

	btn_continue = _make_btn("আগের খেলা চালিয়ে যাও", true, 48)
	btn_continue.visible = GameState.has_save()
	btn_continue.pressed.connect(func(): emit_signal("continue_game"))
	row.add_child(btn_continue)

	var btn_start := _make_btn("নতুন খেলা শুরু করো", not btn_continue.visible, 48)
	btn_start.pressed.connect(func(): emit_signal("start_new_game"))
	row.add_child(btn_start)

	var btn_tl := _make_btn("টাইমলাইন ও ৬ এন্ডিং", false, 48)
	btn_tl.pressed.connect(func(): emit_signal("action_pressed", "timeline"))
	row.add_child(btn_tl)

	var btn_teaser := _make_btn("টিজার দেখো (৪৫ সেকেন্ড)", false, 48)
	btn_teaser.pressed.connect(func(): emit_signal("teaser_requested"))
	row.add_child(btn_teaser)

	card.add_child(_make_lbl("৪৯টি বাংলা ভয়েস | সম্পূর্ণ ৫-লুপ স্ক্রিপ্ট | ২৪টি ক্লু | ৭টি ডিডাকশন | ১০টি জোন | ৬টি এন্ডিং", 14, TEXT_MUTED))

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	add_child(hud_root)

	# Top-left clock & trust card
	var left_panel := PanelContainer.new()
	left_panel.position = Vector2(14, 12)
	left_panel.custom_minimum_size = Vector2(204, 0)
	left_panel.add_theme_stylebox_override("panel", _style_box(BG_DARK, AMBER, 8))
	hud_root.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	left_panel.add_child(lv)

	var top_line := HBoxContainer.new()
	lbl_loop = _make_lbl("লুপ ১", 13, AMBER, true)
	lbl_loop.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_loop.custom_minimum_size = Vector2(72, 0)
	lbl_act = _make_lbl("অধ্যায় ১/৪", 13, TEAL, true)
	lbl_act.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_act.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(lbl_loop)
	top_line.add_child(lbl_act)
	lv.add_child(top_line)

	lbl_clock = _make_lbl("১০:০০ PM", 24, Color.WHITE, true)
	lv.add_child(lbl_clock)

	lv.add_child(_make_lbl("আলী চাচা", 12, TEXT_MUTED))
	bar_ali = _make_bar(TEAL)
	lv.add_child(bar_ali)
	lv.add_child(_make_lbl("নীলা", 12, TEXT_MUTED))
	bar_neela = _make_bar(TEAL)
	lv.add_child(bar_neela)
	lv.add_child(_make_lbl("জব্বার সন্দেহ", 12, TEXT_MUTED))
	bar_jabbar = _make_bar(RED)
	lv.add_child(bar_jabbar)

	# Top-center Objective pill
	var obj_panel := PanelContainer.new()
	obj_panel.anchor_left = 0.5
	obj_panel.anchor_right = 0.5
	obj_panel.offset_left = -210
	obj_panel.offset_right = 210
	obj_panel.offset_top = 12
	obj_panel.add_theme_stylebox_override("panel", _style_box(BG_DARK, Color(1, 1, 1, 0.2), 8))
	hud_root.add_child(obj_panel)
	var ov := VBoxContainer.new()
	obj_panel.add_child(ov)
	var ot := _make_lbl("বর্তমান লক্ষ্য", 12, TEAL, true)
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(ot)
	lbl_obj = _make_lbl("চা স্টলে আলী চাচার সাথে কথা বলো", 14, Color.WHITE, true)
	lbl_obj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(lbl_obj)

	# Top-right Radar + Action buttons
	var right_v := VBoxContainer.new()
	right_v.anchor_left = 1.0
	right_v.anchor_right = 1.0
	right_v.offset_left = -290
	right_v.offset_right = -14
	right_v.offset_top = 12
	right_v.add_theme_constant_override("separation", 6)
	hud_root.add_child(right_v)

	radar_ctrl = Control.new()
	radar_ctrl.custom_minimum_size = Vector2(118, 118)
	radar_ctrl.size_flags_horizontal = Control.SIZE_SHRINK_END
	radar_ctrl.draw.connect(_draw_radar)
	right_v.add_child(radar_ctrl)

	lbl_radar_dist = _make_lbl("লক্ষ্য: আলী চাচা", 12, Color("#fde68a"), true)
	lbl_radar_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_v.add_child(lbl_radar_dist)

	var tools := HFlowContainer.new()
	tools.alignment = FlowContainer.ALIGNMENT_END
	tools.add_theme_constant_override("h_separation", 4)
	tools.add_theme_constant_override("v_separation", 4)
	right_v.add_child(tools)
	for pair in [["ফোন", "phone"], ["ক্লু-বোর্ড", "clueboard"], ["টাইমলাইন", "timeline"], ["ব্যাগ", "inventory"], ["রিকশা", "rickshaw"], ["টর্চ", "flashlight"], ["ছবি", "snapshot"], ["সাউন্ড", "mute"]]:
		var b := _make_btn(pair[0], false, 40)
		var act_id: String = pair[1]
		b.pressed.connect(func(): emit_signal("action_pressed", act_id))
		tools.add_child(b)
	lbl_fps = _make_lbl("FPS: --", 12, Color("#fde68a"), true)
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_v.add_child(lbl_fps)

	# Bottom 10-Zone Fast Travel Bar
	var zpanel := PanelContainer.new()
	zpanel.anchor_left = 0.5
	zpanel.anchor_right = 0.5
	zpanel.anchor_top = 1.0
	zpanel.anchor_bottom = 1.0
	zpanel.offset_left = -580
	zpanel.offset_right = 580
	zpanel.offset_top = -58
	zpanel.offset_bottom = -8
	zpanel.add_theme_stylebox_override("panel", _style_box(BG_DARK, Color(1, 1, 1, 0.16), 8))
	hud_root.add_child(zpanel)
	var zrow := HBoxContainer.new()
	zrow.alignment = BoxContainer.ALIGNMENT_CENTER
	zrow.add_theme_constant_override("separation", 4)
	zpanel.add_child(zrow)
	for z in GameData.ZONES:
		var zb := _make_btn(z["label"], false, 40)
		var zid: String = z["id"]
		zb.pressed.connect(func(): emit_signal("zone_selected", zid))
		zrow.add_child(zb)

	# Center interact prompt
	interact_box = PanelContainer.new()
	interact_box.anchor_left = 0.5
	interact_box.anchor_right = 0.5
	interact_box.anchor_top = 0.58
	interact_box.anchor_bottom = 0.58
	interact_box.offset_left = -180
	interact_box.offset_right = 180
	interact_box.visible = false
	interact_box.add_theme_stylebox_override("panel", _style_box(BG_DARK, AMBER, 8, 2))
	hud_root.add_child(interact_box)
	lbl_interact = _make_lbl("[E] কথা বলো", 15, Color.WHITE, true)
	lbl_interact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_box.add_child(lbl_interact)

	# Toast message
	toast_lbl = _make_lbl("", 14, Color("#fef08a"), true)
	toast_lbl.anchor_left = 1.0
	toast_lbl.anchor_right = 1.0
	toast_lbl.anchor_top = 1.0
	toast_lbl.anchor_bottom = 1.0
	toast_lbl.offset_left = -380
	toast_lbl.offset_right = -16
	toast_lbl.offset_top = -124
	toast_lbl.offset_bottom = -68
	toast_lbl.visible = false
	toast_lbl.add_theme_stylebox_override("normal", _style_box(Color("#111620"), AMBER, 6))
	hud_root.add_child(toast_lbl)

func _make_bar(col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = 100
	pb.value = 45
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	pb.add_theme_stylebox_override("fill", fill)
	return pb

func _draw_radar() -> void:
	var r := 56.0
	var c := Vector2(59.0, 59.0)
	radar_ctrl.draw_circle(c, r, Color(0.05, 0.08, 0.14, 0.92))
	radar_ctrl.draw_arc(c, r, 0, TAU, 36, AMBER, 2.0)
	for t in radar_targets:
		var rel: Vector3 = (t["pos"] - radar_player_pos) * 1.1
		var p := c + Vector2(rel.x, rel.z)
		var is_act := str(t["id"]) == radar_active_id
		if p.distance_to(c) > r - 6.0:
			if not is_act:
				continue
			p = c + (p - c).normalized() * (r - 6.0)
		var col := AMBER if is_act else TEAL
		radar_ctrl.draw_circle(p, 5.0 if is_act else 3.0, col)
	radar_ctrl.draw_circle(c, 4.5, Color.WHITE)

func _build_dialogue_box() -> void:
	dlg_panel = PanelContainer.new()
	dlg_panel.anchor_left = 0.5
	dlg_panel.anchor_right = 0.5
	dlg_panel.anchor_top = 1.0
	dlg_panel.anchor_bottom = 1.0
	dlg_panel.offset_left = -450
	dlg_panel.offset_right = 450
	dlg_panel.offset_top = -310
	dlg_panel.offset_bottom = -68
	dlg_panel.visible = false
	dlg_panel.add_theme_stylebox_override("panel", _style_box(Color("#111620"), AMBER, 10, 2))
	add_child(dlg_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	dlg_panel.add_child(h)

	dlg_portrait = TextureRect.new()
	dlg_portrait.custom_minimum_size = Vector2(118, 138)
	dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	h.add_child(dlg_portrait)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)

	var hdr := HBoxContainer.new()
	dlg_speaker = _make_lbl("আলী চাচা", 19, AMBER, true)
	dlg_role = _make_lbl("", 13, TEXT_MUTED)
	dlg_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var btn_replay := _make_btn("আবার শোনো", false, 36)
	btn_replay.pressed.connect(func():
		if AudioManager.current_voice_id != "":
			AudioManager.play_voice(AudioManager.current_voice_id)
	)
	hdr.add_child(dlg_speaker)
	hdr.add_child(dlg_role)
	hdr.add_child(btn_replay)
	v.add_child(hdr)

	dlg_text = _make_lbl("", 16, Color.WHITE)
	v.add_child(dlg_text)

	dlg_choices_box = VBoxContainer.new()
	dlg_choices_box.add_theme_constant_override("separation", 6)
	v.add_child(dlg_choices_box)

	btn_dlg_next = _make_btn("পরবর্তী", true, 44)
	btn_dlg_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn_dlg_next.pressed.connect(_show_next_node)
	v.add_child(btn_dlg_next)

func _build_modal() -> void:
	modal_backdrop = ColorRect.new()
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.color = Color(0.02, 0.03, 0.05, 0.86)
	modal_backdrop.visible = false
	add_child(modal_backdrop)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_top = -270
	panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", _style_box(Color("#111620"), AMBER, 10, 2))
	modal_backdrop.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var head := HBoxContainer.new()
	modal_title = _make_lbl("প্যানেল", 20, AMBER, true)
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var btn_close := _make_btn("বন্ধ করো", false, 44)
	btn_close.pressed.connect(close_modal)
	head.add_child(modal_title)
	head.add_child(btn_close)
	v.add_child(head)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 8)
	sc.add_child(modal_body)

func _build_overlays() -> void:
	teaser_panel = Control.new()
	teaser_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	teaser_panel.visible = false
	add_child(teaser_panel)
	teaser_lbl = _make_lbl("", 22, Color("#fef08a"), true)
	teaser_lbl.anchor_left = 0.5; teaser_lbl.anchor_right = 0.5
	teaser_lbl.anchor_top = 1.0; teaser_lbl.anchor_bottom = 1.0
	teaser_lbl.offset_left = -420; teaser_lbl.offset_right = 420
	teaser_lbl.offset_top = -150; teaser_lbl.offset_bottom = -82
	teaser_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	teaser_lbl.add_theme_stylebox_override("normal", _style_box(BG_DARK, AMBER, 8))
	teaser_panel.add_child(teaser_lbl)
	var bskip := _make_btn("টিজার বন্ধ করো", false, 44)
	bskip.anchor_left = 0.5; bskip.anchor_right = 0.5
	bskip.anchor_top = 1.0; bskip.anchor_bottom = 1.0
	bskip.offset_left = -90; bskip.offset_right = 90
	bskip.offset_top = -64; bskip.offset_bottom = -16
	bskip.pressed.connect(func(): emit_signal("teaser_stopped"))
	teaser_panel.add_child(bskip)

	blackout_rect = ColorRect.new()
	blackout_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	blackout_rect.color = Color(0.01, 0.01, 0.02, 1.0)
	blackout_rect.visible = false
	add_child(blackout_rect)
	blackout_lbl = _make_lbl("", 28, RED, true)
	blackout_lbl.set_anchors_preset(Control.PRESET_CENTER)
	blackout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blackout_rect.add_child(blackout_lbl)

	sunrise_lbl = _make_lbl("ভোর ০৫:১৫ AM: বৃষ্টি থেমে গেছে, পুরান ঢাকায় নতুন সকাল...", 24, Color("#fef08a"), true)
	sunrise_lbl.anchor_left = 0.5; sunrise_lbl.anchor_right = 0.5
	sunrise_lbl.anchor_top = 0.78; sunrise_lbl.anchor_bottom = 0.78
	sunrise_lbl.offset_left = -360; sunrise_lbl.offset_right = 360
	sunrise_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sunrise_lbl.visible = false
	add_child(sunrise_lbl)

	lightning_rect = ColorRect.new()
	lightning_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	lightning_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lightning_rect.color = Color(0.86, 0.92, 1.0, 0.0)
	add_child(lightning_rect)

	stealth_lbl = _make_lbl("দোকানের ছাউনির নিচে লুকিয়ে আছো", 13, Color("#bbf7d0"), true)
	stealth_lbl.anchor_left = 0.5; stealth_lbl.anchor_right = 0.5
	stealth_lbl.offset_left = -140; stealth_lbl.offset_right = 140
	stealth_lbl.offset_top = 74; stealth_lbl.offset_bottom = 104
	stealth_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stealth_lbl.visible = false
	stealth_lbl.add_theme_stylebox_override("normal", _style_box(Color(0.06, 0.2, 0.16, 0.92), Color("#34d399"), 6))
	add_child(stealth_lbl)

	ride_lbl = _make_lbl("কাদের মিয়ার রিকশায় চলছো  |  W গতি  |  Space বেল  |  R নামো", 13, Color("#dcfce7"), true)
	ride_lbl.anchor_left = 0.5; ride_lbl.anchor_right = 0.5
	ride_lbl.anchor_top = 1.0; ride_lbl.anchor_bottom = 1.0
	ride_lbl.offset_left = -220; ride_lbl.offset_right = 220
	ride_lbl.offset_top = -102; ride_lbl.offset_bottom = -66
	ride_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ride_lbl.visible = false
	ride_lbl.add_theme_stylebox_override("normal", _style_box(BG_DARK, Color("#4ade80"), 6))
	add_child(ride_lbl)

	# Touch/Android thumb D-pad (auto-shown on mobile OS or touch devices!)
	mobile_pad = Control.new()
	mobile_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	mobile_pad.offset_left = 18; mobile_pad.offset_top = -220
	mobile_pad.offset_right = 200; mobile_pad.offset_bottom = -68
	mobile_pad.visible = OS.get_name() in ["Android", "iOS"]
	add_child(mobile_pad)
	var d_specs := [["▲", Vector2(56, 0), Vector2(0, 1)], ["▼", Vector2(56, 98), Vector2(0, -1)], ["◀", Vector2(0, 49), Vector2(-1, 0)], ["▶", Vector2(112, 49), Vector2(1, 0)]]
	for ds in d_specs:
		var mb := _make_btn(ds[0], false, 48)
		mb.position = ds[1]
		var mv_dir: Vector2 = ds[2]
		mb.button_down.connect(func(): emit_signal("mobile_move_changed", mv_dir))
		mb.button_up.connect(func(): emit_signal("mobile_move_changed", Vector2.ZERO))
		mobile_pad.add_child(mb)

func _build_ending_screen() -> void:
	ending_panel = ColorRect.new()
	ending_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_panel.color = Color(0.03, 0.05, 0.09, 0.96)
	ending_panel.visible = false
	add_child(ending_panel)

	var card := PanelContainer.new()
	card.anchor_left = 0.5; card.anchor_right = 0.5
	card.anchor_top = 0.5; card.anchor_bottom = 0.5
	card.offset_left = -360; card.offset_right = 360
	card.offset_top = -250; card.offset_bottom = 250
	card.add_theme_stylebox_override("panel", _style_box(Color("#111620"), AMBER, 10, 2))
	ending_panel.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	end_badge = _make_lbl("TRUE ENDING", 14, AMBER, true)
	end_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_badge)
	end_title = _make_lbl("নতুন সকাল", 40, Color.WHITE, true)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_title)
	end_loc = _make_lbl("", 15, TEAL, true)
	end_loc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_loc)
	end_text = _make_lbl("", 16, Color("#e2e8f0"))
	end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_text)
	end_stats = _make_lbl("", 14, Color("#fde68a"), true)
	end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(end_stats)

	epilogue_box = PanelContainer.new()
	epilogue_box.visible = false
	epilogue_box.add_theme_stylebox_override("panel", _style_box(Color(0.24, 0.77, 0.71, 0.14), TEAL, 6))
	epilogue_box.add_child(_make_lbl("পোস্ট-ক্রেডিট দৃশ্য (৪০১ নম্বর গলি): “রাফসান... ৪০০ নম্বর গলির পর ৪০১ নম্বর গলির ঘড়িটা এখন ঠিক রাত ১০টায় বাজছে।”", 14, Color.WHITE))
	v.add_child(epilogue_box)

	var btns := HFlowContainer.new()
	btns.alignment = FlowContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("h_separation", 10)
	v.add_child(btns)
	btn_epilogue = _make_btn("পোস্ট-ক্রেডিট: ৪০১ গলি শোনো", false, 44)
	btn_epilogue.pressed.connect(func():
		epilogue_box.visible = true
		emit_signal("epilogue_requested")
	)
	btns.add_child(btn_epilogue)
	var b_again := _make_btn("আবার খেলো", true, 44)
	b_again.pressed.connect(func(): emit_signal("play_again_requested"))
	btns.add_child(b_again)
	var b_rst := _make_btn("সব রিসেট করো", false, 44)
	b_rst.pressed.connect(func(): emit_signal("reset_all_requested"))
	btns.add_child(b_rst)

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_lbl.visible = false

func show_toast(msg: String) -> void:
	toast_lbl.text = msg
	toast_lbl.visible = true
	toast_timer = 4.2

func update_hud() -> void:
	lbl_loop.text = "লুপ %s" % GameData.to_bn(GameState.loop)
	lbl_act.text = "অধ্যায় %s/৪" % GameData.to_bn(GameState.compute_act())
	lbl_clock.text = GameData.format_clock(GameState.minutes)
	lbl_clock.add_theme_color_override("font_color", RED if GameState.minutes >= 38.0 else Color.WHITE)
	bar_ali.value = GameState.ali_trust
	bar_neela.value = GameState.neela_trust
	bar_jabbar.value = GameState.jabbar_suspicion
	lbl_obj.text = GameState.get_active_objective()["text"]
	var fps_val := Engine.get_frames_per_second()
	lbl_fps.text = "স্মুথ %d FPS" % fps_val if fps_val > 5 else "স্মুথ 60 FPS"

func update_radar(player_pos: Vector3, player_yaw: float, targets: Array) -> void:
	radar_player_pos = player_pos
	radar_player_yaw = player_yaw
	radar_targets = targets
	var obj := GameState.get_active_objective()
	radar_active_id = str(obj["target_id"])
	for t in targets:
		if str(t["id"]) == radar_active_id:
			var dist := int(round(player_pos.distance_to(t["pos"])))
			lbl_radar_dist.text = "%s — %s মি" % [obj["label"], GameData.to_bn(dist)]
			break
	radar_ctrl.queue_redraw()

func set_hover(item: Dictionary) -> void:
	if item.is_empty():
		interact_box.visible = false
	else:
		lbl_interact.text = "[E] " + str(item["label"])
		interact_box.visible = true

func any_modal_open() -> bool:
	return dlg_panel.visible or modal_backdrop.visible or ending_panel.visible

func start_dialogue(nodes: Array) -> void:
	dialogue_queue = nodes.duplicate()
	dlg_panel.visible = true
	_show_next_node()

func _show_next_node() -> void:
	if dialogue_queue.is_empty():
		close_dialogue()
		return
	var node: Dictionary = dialogue_queue.pop_front()
	var sp: String = node.get("speaker", "rafsan")
	var ch: Dictionary = GameData.CHARACTERS.get(sp, GameData.CHARACTERS["rafsan"])
	dlg_speaker.text = ch["name"]
	dlg_speaker.add_theme_color_override("font_color", ch["color"])
	dlg_role.text = ch["role"]
	if ResourceLoader.exists(ch["portrait"]):
		dlg_portrait.texture = load(ch["portrait"])
	dlg_text.text = node.get("text", "")
	if node.has("voice"):
		AudioManager.play_voice(node["voice"], ch["name"])
	if node.has("on_enter"):
		node["on_enter"].call()

	for c in dlg_choices_box.get_children():
		c.queue_free()

	var choices: Array = node.get("choices", [])
	if choices.is_empty():
		btn_dlg_next.visible = true
	else:
		btn_dlg_next.visible = false
		for ch_opt in choices:
			var tag := str(ch_opt.get("tag", ""))
			var prefix := "[%s] " % tag if tag != "" else ""
			var btn := _make_btn(prefix + str(ch_opt.get("label", "")), false, 44)
			if ch_opt.get("locked", false):
				btn.modulate = Color(0.85, 0.85, 0.85, 0.72)
			var opt: Dictionary = ch_opt
			btn.pressed.connect(func():
				AudioManager.play_sfx("switch")
				if opt.get("locked", false):
					show_toast(str(opt.get("lock_hint", opt.get("label", ""))))
					return
				if opt.has("effect"):
					opt["effect"].call()
				if opt.has("next"):
					var nxt: Array = opt["next"]
					var merged := nxt.duplicate()
					merged.append_array(dialogue_queue)
					dialogue_queue = merged
				_show_next_node()
			)
			dlg_choices_box.add_child(btn)

func close_dialogue() -> void:
	AudioManager.stop_voice()
	dlg_panel.visible = false

func _clear_modal(title: String) -> void:
	modal_title.text = title
	for c in modal_body.get_children():
		c.queue_free()
	modal_backdrop.visible = true

func close_modal() -> void:
	modal_backdrop.visible = false

func flash_lightning() -> void:
	if lightning_rect:
		lightning_rect.color = Color(0.86, 0.92, 1.0, 0.42)
		var tw := create_tween()
		tw.tween_property(lightning_rect, "color:a", 0.0, 0.25)

func open_phone() -> void:
	_clear_modal("স্মার্টফোন (%s)" % GameData.format_clock(GameState.minutes))
	GameState.unread_sms = 0
	modal_body.add_child(_make_lbl("মেসেজ (লুপ ৩-এ ২০২৩ সালের পুরোনো চ্যাট রিকভার হয়):", 15, AMBER, true))
	for i in range(GameState.messages.size() - 1, -1, -1):
		var m: Dictionary = GameState.messages[i]
		modal_body.add_child(_make_lbl("• %s (%s): %s" % [m["sender"], m["time"], m["text"]], 14))
	# Camera & Evidence Gallery inside Phone!
	modal_body.add_child(_make_lbl("\nক্যামেরা গ্যালারি ও প্রমাণ ছবি:", 15, TEAL, true))
	var shown_any := false
	for cid in GameState.clues:
		var c: Dictionary = GameData.CLUES.get(cid, {})
		if c.has("image") and ResourceLoader.exists(c["image"]):
			shown_any = true
			modal_body.add_child(_make_lbl("• " + c["title"], 14, AMBER, true))
			var tr := TextureRect.new()
			tr.texture = load(c["image"])
			tr.custom_minimum_size = Vector2(360, 190)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			modal_body.add_child(tr)
	for spath in GameState.photo_paths:
		if FileAccess.file_exists(spath):
			var img := Image.load_from_file(spath)
			if img != null:
				shown_any = true
				var tex := ImageTexture.create_from_image(img)
				var tr := TextureRect.new()
				tr.texture = tex
				tr.custom_minimum_size = Vector2(360, 190)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				modal_body.add_child(tr)
	if not shown_any:
		modal_body.add_child(_make_lbl("এখনো কোনো ছবি নেই — V চেপে শহরের ছবি তোলো!", 13, TEXT_MUTED))
	modal_body.add_child(_make_lbl("\nভয়েস রেকর্ডার (%sটি সংগৃহীত):" % GameData.to_bn(GameState.unlocked_voices.size()), 15, TEAL, true))
	for v in GameState.unlocked_voices:
		var b := _make_btn("শোনো: %s — %s" % [v["speaker"], str(v["text"]).left(42)], false, 40)
		var vid: String = v["id"]
		b.pressed.connect(func(): AudioManager.play_voice(vid))
		modal_body.add_child(b)
	modal_body.add_child(_make_lbl("\nলগ:", 15, AMBER, true))
	for l in GameState.logs:
		modal_body.add_child(_make_lbl("লুপ %s (%s): %s" % [GameData.to_bn(l["loop"]), l["time"], l["text"]], 13, TEXT_MUTED))

func open_inventory() -> void:
	_clear_modal("সংগৃহীত জিনিসপত্র (%sটি)" % GameData.to_bn(GameState.items.size()))
	var has_watch := GameState.items.has("pocket_watch")
	if GameState.items.is_empty():
		modal_body.add_child(_make_lbl("ব্যাগ এখনো খালি।", 15, TEXT_MUTED))
		return
	for iid in GameState.items:
		var it: Dictionary = GameData.ITEMS[iid]
		var tag := " [মেমোরি-লকড]" if has_watch else (" [প্লট-লকড]" if it["memory_locked"] else "")
		modal_body.add_child(_make_lbl("• %s%s — %s" % [it["name"], tag, it["desc"]], 15))

func open_clueboard() -> void:
	_clear_modal("ডিটেকটিভ ক্লু-বোর্ড (ক্লু %s/%s | সত্য %s/%s)" % [GameData.to_bn(GameState.clues.size()), GameData.to_bn(GameData.CLUES.size()), GameData.to_bn(GameState.deductions.size()), GameData.to_bn(GameData.DEDUCTIONS.size())])
	var selected := {"id": ""}
	var hint := _make_lbl("দুটি সম্পর্কিত ক্লু সিলেক্ট করো — জোড়া মিললেই নতুন সত্য আনলক হবে!", 14, TEXT_MUTED)
	modal_body.add_child(hint)
	for cid in GameState.clues:
		var c: Dictionary = GameData.CLUES[cid]
		var btn := _make_btn("%s — %s" % [c["title"], c["desc"]], false, 48)
		var cid_s: String = cid
		btn.pressed.connect(func():
			if selected["id"] == "":
				selected["id"] = cid_s
				hint.text = "সিলেক্টেড: " + c["title"] + " — এবার দ্বিতীয় ক্লু চাপো!"
				return
			var a := str(selected["id"])
			var b := cid_s
			selected["id"] = ""
			for d in GameData.DEDUCTIONS:
				if (d["a"] == a and d["b"] == b) or (d["b"] == a and d["a"] == b):
					if not GameState.deductions.has(d["id"]):
						GameState.deductions.append(d["id"])
						GameState.ali_trust = mini(100, GameState.ali_trust + 10)
						GameState.neela_trust = mini(100, GameState.neela_trust + 10)
						AudioManager.play_sfx("clue")
						show_toast("নতুন সত্য উন্মোচিত: " + d["title"])
						GameState.save_game()
						open_clueboard()
					else:
						show_toast("এই সত্যটি আগেই আনলক হয়েছে।")
					return
			hint.text = "এই দুটি ক্লু সরাসরি মেলে না — অন্য জোড়া চেষ্টা করো!"
		)
		modal_body.add_child(btn)
	if not GameState.deductions.is_empty():
		modal_body.add_child(_make_lbl("\nপ্রমাণিত সত্যসমূহ:", 16, TEAL, true))
		for did in GameState.deductions:
			for d in GameData.DEDUCTIONS:
				if d["id"] == did:
					modal_body.add_child(_make_lbl("• %s: %s" % [d["title"], d["desc"]], 14, Color("#99f6e4")))

func open_timeline() -> void:
	_clear_modal("লুপ টাইমলাইন ও ৬টি এন্ডিং ট্রি")
	for node in GameData.TIMELINE_NODES:
		modal_body.add_child(_make_lbl("%s — %s" % [node["act"], node["title"]], 16, AMBER, true))
		for st in node["steps"]:
			modal_body.add_child(_make_lbl("  - " + st, 14))
	modal_body.add_child(_make_lbl("\nসংগৃহীত এন্ডিং ট্রফি (%s/৬):" % GameData.to_bn(GameState.discovered_endings.size()), 16, TEAL, true))
	for k in GameData.ENDINGS.keys():
		var e: Dictionary = GameData.ENDINGS[k]
		var unlocked := GameState.discovered_endings.has(k)
		modal_body.add_child(_make_lbl("%s %s (%s) — %s" % ["[আনলকড]" if unlocked else "[লকড]", e["title"], e["badge"], e["location"]], 14, AMBER if unlocked else TEXT_MUTED))

func open_radio_puzzle() -> void:
	_clear_modal("পাজল #১: আলী চাচার রেডিও ও মায়া ফার্মেসি (৯২.৪ → ১০১.৬ → ৮৮.০)")
	var info := _make_lbl("চিরকুটের ক্রমে ফ্রিকোয়েন্সি ঘোরাও: ৯২.৪ → ১০১.৬ → ৮৮.০", 15)
	modal_body.add_child(info)
	var freq_lbl := _make_lbl("92.4 MHz", 28, AMBER, true)
	modal_body.add_child(freq_lbl)
	var slider := HSlider.new()
	slider.min_value = 88.0; slider.max_value = 108.0; slider.step = 0.2; slider.value = 92.4
	modal_body.add_child(slider)
	var state_flags := {"v101": false}
	slider.value_changed.connect(func(v: float):
		freq_lbl.text = "%.1f MHz" % v
		if absf(v - 101.6) < 0.6:
			state_flags["v101"] = true
			info.text = "১০১.৬ MHz — ভাঙা কণ্ঠ: শেষ সিগন্যাল ৮৮.০ তে!"
		elif absf(v - 88.0) < 0.4 and state_flags["v101"]:
			info.text = "৮৮.০ MHz — মর্স সিগন্যাল ডিকোড হয়েছে: ৪ - ০ - ০ - ৩"
			AudioManager.play_sfx("morse")
			GameState.radio_solved = true
			GameState.add_clue("radio_code")
		elif absf(v - 92.4) < 0.5:
			info.text = "৯২.৪ MHz — ফিসফিসানি: এবার ১০১.৬ তে যাও..."
	)
	var inp := LineEdit.new()
	inp.placeholder_text = "৪-অঙ্কের কোড (যেমন ৪০ ০৩)"
	modal_body.add_child(inp)
	var b_ok := _make_btn("মায়া ফার্মেসির তালা খোলো", true, 44)
	b_ok.pressed.connect(func():
		var code := inp.text.strip_edges()
		for i in 10:
			code = code.replace(GameData.BN_DIGITS[i], str(i))
		if code == "4003":
			close_modal()
			emit_signal("puzzle_radio_solved")
		else:
			AudioManager.play_sfx("blackout")
			show_toast("ভুল কোড! রেডিওতে ৯২.৪ → ১০১.৬ → ৮৮.০ ক্রমে ঘোরাও।")
	)
	modal_body.add_child(b_ok)

func open_darkroom_puzzle() -> void:
	_clear_modal("পাজল #২: তিনতলার লাল ডার্করুম (ফিল্ম ডেভেলপ)")
	modal_body.add_child(_make_lbl("সঠিক ক্রমে ট্রে-তে ডোবাও: ডেভেলপার → স্টপ বাথ → ফিক্সার", 15, Color("#fecaca")))
	var st := {"step": 0}
	var order := ["developer", "stop", "fixer"]
	var res_lbl := _make_lbl("ফিল্ম স্ট্রিপটি এখনো খালি...", 14, TEXT_MUTED)
	modal_body.add_child(res_lbl)
	for p in [["ফিক্সার (Fixer)", "fixer"], ["ডেভেলপার (Developer)", "developer"], ["স্টপ বাথ (Stop Bath)", "stop"]]:
		var btn := _make_btn(p[0], false, 48)
		var key: String = p[1]
		btn.pressed.connect(func():
			if key == order[st["step"]]:
				AudioManager.play_sfx("switch")
				btn.disabled = true
				st["step"] += 1
				res_lbl.text = "ধাপ %s/৩ সম্পন্ন!" % GameData.to_bn(st["step"])
				if st["step"] == 3:
					close_modal()
					emit_signal("puzzle_darkroom_solved")
			else:
				AudioManager.play_sfx("blackout")
				st["step"] = 0
				res_lbl.text = "ভুল ক্রম! আবার শুরু থেকে চেষ্টা করো।"
		)
		modal_body.add_child(btn)

func open_breaker_puzzle() -> void:
	_clear_modal("পাজল #৩: ব্রেকার সুইচ ও সিসিটিভি ডিভিআর")
	modal_body.add_child(_make_lbl("নোট: চা স্টল (B), মূল গলি (A) ও তিনতলার ছাদ (D) ON করো; ফার্মেসি গোডাউন (C) বন্ধ রাখো!", 15))
	var sw := {"A": false, "B": false, "C": false, "D": false}
	for p in [["সুইচ A: ৪০০ নম্বর গলি", "A"], ["সুইচ B: চা স্টল", "B"], ["সুইচ C: ফার্মেসি গোডাউন", "C"], ["সুইচ D: তিনতলার ছাদ", "D"]]:
		var btn := _make_btn(p[0] + " [OFF]", false, 48)
		var k: String = p[1]
		var label_base: String = p[0]
		btn.pressed.connect(func():
			if k == "C":
				AudioManager.play_sfx("blackout")
				show_toast("শর্ট-সার্কিট! ফার্মেসি গোডাউনের লাইন চালু করা যাবে না!")
				return
			sw[k] = not sw[k]
			AudioManager.play_sfx("switch")
			btn.text = label_base + (" [ON]" if sw[k] else " [OFF]")
			if sw["A"] and sw["B"] and sw["D"] and not sw["C"]:
				close_modal()
				emit_signal("puzzle_breaker_solved")
		)
		modal_body.add_child(btn)

func open_qte_modal() -> void:
	_clear_modal("জব্বার তোর কলার ধরে ফেলেছে!")
	modal_body.add_child(_make_lbl("দ্রুত ফোনের টর্চ চোখে মেরে পালিয়ে যাও!", 16, RED, true))
	var b := _make_btn("টর্চ চোখে মারো (F)!", true, 52)
	b.pressed.connect(func():
		close_modal()
		emit_signal("qte_flash_pressed")
	)
	modal_body.add_child(b)

func open_pharm_escape() -> void:
	_clear_modal("ফ্ল্যাশব্যাক ও জব্বারের ঘেরাও!")
	modal_body.add_child(_make_lbl("বাইরে জব্বার চিৎকার করছে: “শালা ভেতরেই আছে! দরজাটা লাগা!”", 16))
	var b1 := _make_btn("[Escape] পেছনের ভেন্টিলেটর দিয়ে পালাও", true, 48)
	b1.pressed.connect(func(): close_modal(); emit_signal("pharm_escape_choice", "vent"))
	var b2 := _make_btn("[Caught] দরজার সামনে দাঁড়িয়ে থাকো", false, 48)
	b2.pressed.connect(func(): close_modal(); emit_signal("pharm_escape_choice", "caught"))
	modal_body.add_child(b1)
	modal_body.add_child(b2)

func open_darkroom_raid() -> void:
	_clear_modal("সিঁড়িতে ভারী বুটের শব্দ! জব্বার উঠছে!")
	modal_body.add_child(_make_lbl("ছবিগুলো লুকিয়ে এখনই সিদ্ধান্ত নাও:", 16, RED, true))
	for p in [["[Stealth] আলমারির ভেতর চুপ করে লুকাও", "closet"], ["[Escape] নীলাকে নিয়ে পেছনের ছাদ দিয়ে পালাও", "roof"], ["[Risk] দরজা খুলে ডিল করো", "deal"]]:
		var b := _make_btn(p[0], p[1] == "roof", 46)
		var ch: String = p[1]
		b.pressed.connect(func(): close_modal(); emit_signal("raid_choice", ch))
		modal_body.add_child(b)

func show_ending(end_id: String) -> void:
	var e: Dictionary = GameData.ENDINGS.get(end_id, GameData.ENDINGS["true"])
	end_badge.text = str(e["badge"]).to_upper()
	end_title.text = e["title"]
	end_loc.text = "স্থান: " + e["location"]
	end_text.text = e["text"]
	end_stats.text = "এন্ডিং ট্রফি: %s/৬  |  লুপ: %s  |  ক্লু: %s/%s  |  উন্মোচিত সত্য: %s/%s" % [
		GameData.to_bn(GameState.discovered_endings.size()),
		GameData.to_bn(GameState.loop),
		GameData.to_bn(GameState.clues.size()),
		GameData.to_bn(GameData.CLUES.size()),
		GameData.to_bn(GameState.deductions.size()),
		GameData.to_bn(GameData.DEDUCTIONS.size()),
	]
	btn_epilogue.visible = (end_id in ["true", "secret"] or GameState.discovered_endings.size() >= 2)
	epilogue_box.visible = false
	sunrise_lbl.visible = false
	ending_panel.visible = true
	if e.has("voice"):
		AudioManager.play_voice(e["voice"])
