extends CanvasLayer
# পুরান ঢাকার ৪০০ নম্বর গলি — Clean Minimal Bengali UI Controller (Godot 4.8 v5.5, HarfBuzz!)

signal start_new_game
signal continue_game
signal zone_selected(zone_id: String)
signal action_pressed(action_name: String)
signal mobile_move_changed(dir: Vector2)
signal teaser_requested
signal teaser_stopped
signal epilogue_requested
signal play_again_requested
signal reset_all_requested
signal qte_flash_pressed
signal qte_failed
signal pharm_escape_choice(choice: String)
signal raid_choice(choice: String)
signal raid_failed
signal puzzle_radio_solved
signal puzzle_darkroom_solved
signal puzzle_breaker_solved

const BG_DARK := Color(0.047, 0.063, 0.09, 0.90)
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
var clock_progress: ProgressBar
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

var menu_drawer: PanelContainer
var mobile_pad: Control
var mobile_right: Control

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
var rewind_rect: ColorRect
var rewind_clock_lbl: Label
var viewfinder_panel: PanelContainer
var viewfinder_timer := 0.0
var sunrise_lbl: Label
var lightning_rect: ColorRect
var stealth_lbl: Label
var ride_lbl: Label

var ending_panel: Control
var end_badge: Label
var end_title: Label
var end_loc: Label
var end_text: Label
var end_stats: Label
var epilogue_box: PanelContainer
var btn_epilogue: Button

var qte_active := false
var qte_left := 6.0
var qte_bar: ProgressBar
var qte_lbl: Label
var raid_active := false
var raid_left := 45.0
var raid_lbl: Label

var radar_player_pos := Vector3.ZERO
var radar_targets: Array = []
var radar_active_id := ""

func _ready() -> void:
	font_reg = load("res://assets/fonts/HindSiliguri-Regular.ttf")
	font_bold = load("res://assets/fonts/HindSiliguri-Bold.ttf")
	_build_title_screen()
	_build_hud()
	_build_menu_drawer()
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
		b.add_theme_stylebox_override("normal", _style_box(AMBER, AMBER, 8))
		b.add_theme_stylebox_override("hover", _style_box(Color("#ffc061"), AMBER, 8))
	else:
		b.add_theme_color_override("font_color", TEXT_LIGHT)
		b.add_theme_stylebox_override("normal", _style_box(Color(0.08, 0.11, 0.16, 0.90), Color(1, 1, 1, 0.16), 8))
		b.add_theme_stylebox_override("hover", _style_box(Color(0.96, 0.68, 0.28, 0.22), AMBER, 8))
	return b

func _make_lbl(txt: String, size: int = 16, col: Color = TEXT_LIGHT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font_bold if bold else font_reg)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _make_bar(col: Color, h: int = 5) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.max_value = 100
	pb.value = 45
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, h)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	pb.add_theme_stylebox_override("fill", fill)
	return pb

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
	scrim.color = Color(0.03, 0.045, 0.075, 0.72)
	title_panel.add_child(scrim)

	var card := VBoxContainer.new()
	card.position = Vector2(56, 128)
	card.custom_minimum_size = Vector2(600, 0)
	card.add_theme_constant_override("separation", 14)
	title_panel.add_child(card)

	var logo := TextureRect.new()
	logo.custom_minimum_size = Vector2(460, 144)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	if ResourceLoader.exists("res://assets/branding/title_logo.png"):
		logo.texture = load("res://assets/branding/title_logo.png")
	card.add_child(logo)

	card.add_child(_make_lbl("রাত ১০:৪৪ হওয়ার আগে দোকান, রিকশা, পত্রিকা স্টল ও বুড়িগঙ্গা ঘাটের সূত্র মেলাও।", 18, Color("#e2e8f0")))

	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	card.add_child(row)

	btn_continue = _make_btn("চালিয়ে যাও", true, 48)
	btn_continue.visible = GameState.has_save()
	btn_continue.pressed.connect(func(): emit_signal("continue_game"))
	row.add_child(btn_continue)

	var btn_start := _make_btn("নতুন খেলা", not btn_continue.visible, 48)
	btn_start.pressed.connect(func(): emit_signal("start_new_game"))
	row.add_child(btn_start)

	var btn_teaser := _make_btn("টিজার (৪৫s)", false, 48)
	btn_teaser.pressed.connect(func(): emit_signal("teaser_requested"))
	row.add_child(btn_teaser)

	var btn_tl := _make_btn("টাইমলাইন", false, 48)
	btn_tl.pressed.connect(func(): emit_signal("action_pressed", "timeline"))
	row.add_child(btn_tl)

	card.add_child(_make_lbl("সংস্করণ ৫.৫ | Godot 4.8 Compatibility | ৪৯টি বাংলা ভয়েস ও ৬টি এন্ডিং", 13, TEXT_MUTED))

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	add_child(hud_root)

	# TOP-LEFT: Calm sleek clock pill + objective line (no giant box stack!)
	var left_v := VBoxContainer.new()
	left_v.position = Vector2(14, 12)
	left_v.custom_minimum_size = Vector2(228, 0)
	left_v.add_theme_constant_override("separation", 6)
	hud_root.add_child(left_v)

	var clk_panel := PanelContainer.new()
	var cstyle := _style_box(Color(0.04, 0.06, 0.09, 0.78), AMBER, 6, 0)
	cstyle.border_width_left = 3
	clk_panel.add_theme_stylebox_override("panel", cstyle)
	left_v.add_child(clk_panel)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 2)
	clk_panel.add_child(cv)
	var line := HBoxContainer.new()
	lbl_loop = _make_lbl("লুপ ১", 13, AMBER, true)
	lbl_loop.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_loop.custom_minimum_size = Vector2(68, 0)
	lbl_act = _make_lbl("অধ্যায় ১/৪", 13, TEAL, true)
	lbl_act.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl_act.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_act.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(lbl_loop)
	line.add_child(lbl_act)
	cv.add_child(line)
	lbl_clock = _make_lbl("১০:০০ PM", 22, Color.WHITE, true)
	cv.add_child(lbl_clock)
	clock_progress = _make_bar(AMBER, 3)
	clock_progress.max_value = 44.0
	clock_progress.value = 0.0
	cv.add_child(clock_progress)

	var obj_bg := PanelContainer.new()
	obj_bg.add_theme_stylebox_override("panel", _style_box(Color(0.04, 0.06, 0.09, 0.65), Color(0, 0, 0, 0), 6, 0))
	left_v.add_child(obj_bg)
	lbl_obj = _make_lbl("লক্ষ্য: চা স্টলে আলী চাচার সাথে কথা বলো", 13, Color("#e2e8f0"), true)
	obj_bg.add_child(lbl_obj)

	# TOP-RIGHT: Radar + just 2 clean buttons (Phone + Menu drawer!)
	var right_v := VBoxContainer.new()
	right_v.anchor_left = 1.0; right_v.anchor_right = 1.0
	right_v.offset_left = -210; right_v.offset_right = -14; right_v.offset_top = 12
	right_v.add_theme_constant_override("separation", 5)
	hud_root.add_child(right_v)

	radar_ctrl = Control.new()
	radar_ctrl.custom_minimum_size = Vector2(96, 96)
	radar_ctrl.size_flags_horizontal = Control.SIZE_SHRINK_END
	radar_ctrl.draw.connect(_draw_radar)
	right_v.add_child(radar_ctrl)

	lbl_radar_dist = _make_lbl("আলী চাচা", 12, Color("#fde68a"), true)
	lbl_radar_dist.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_v.add_child(lbl_radar_dist)

	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_END
	qrow.add_theme_constant_override("separation", 6)
	right_v.add_child(qrow)
	var b_phone := _make_btn("ফোন", false, 44)
	b_phone.pressed.connect(func(): emit_signal("action_pressed", "phone"))
	var b_menu := _make_btn("মেনু", true, 44)
	b_menu.pressed.connect(func(): menu_drawer.visible = not menu_drawer.visible)
	qrow.add_child(b_phone)
	qrow.add_child(b_menu)

	lbl_fps = _make_lbl("60 FPS", 11, TEXT_MUTED)
	lbl_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_v.add_child(lbl_fps)

	# Center interact prompt
	interact_box = PanelContainer.new()
	interact_box.anchor_left = 0.5; interact_box.anchor_right = 0.5
	interact_box.anchor_top = 0.62; interact_box.anchor_bottom = 0.62
	interact_box.offset_left = -180; interact_box.offset_right = 180
	interact_box.visible = false
	interact_box.add_theme_stylebox_override("panel", _style_box(BG_DARK, AMBER, 8, 1))
	hud_root.add_child(interact_box)
	lbl_interact = _make_lbl("[E] কথা বলো", 15, Color.WHITE, true)
	lbl_interact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_box.add_child(lbl_interact)

	# Toast message
	toast_lbl = _make_lbl("", 14, Color("#fef08a"), true)
	toast_lbl.anchor_left = 0.5; toast_lbl.anchor_right = 0.5
	toast_lbl.anchor_top = 0.14; toast_lbl.anchor_bottom = 0.14
	toast_lbl.offset_left = -260; toast_lbl.offset_right = 260
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.visible = false
	toast_lbl.add_theme_stylebox_override("normal", _style_box(Color("#111620"), AMBER, 8))
	hud_root.add_child(toast_lbl)

	# MOBILE/TOUCH CONTROLS (Left D-pad + Right thumb action arc!)
	var show_touch := OS.get_name() in ["Android", "iOS"]
	mobile_pad = Control.new()
	mobile_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	mobile_pad.offset_left = 18; mobile_pad.offset_top = -196
	mobile_pad.offset_right = 196; mobile_pad.offset_bottom = -18
	mobile_pad.visible = show_touch
	hud_root.add_child(mobile_pad)
	for ds in [["▲", Vector2(56, 0), Vector2(0, 1)], ["▼", Vector2(56, 108), Vector2(0, -1)], ["◀", Vector2(0, 54), Vector2(-1, 0)], ["▶", Vector2(112, 54), Vector2(1, 0)]]:
		var mb := _make_btn(ds[0], false, 52)
		mb.position = ds[1]
		var mv_dir: Vector2 = ds[2]
		mb.button_down.connect(func(): emit_signal("mobile_move_changed", mv_dir))
		mb.button_up.connect(func(): emit_signal("mobile_move_changed", Vector2.ZERO))
		mobile_pad.add_child(mb)

	mobile_right = Control.new()
	mobile_right.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mobile_right.offset_left = -246; mobile_right.offset_top = -140
	mobile_right.offset_right = -18; mobile_right.offset_bottom = -18
	mobile_right.visible = show_touch
	hud_root.add_child(mobile_right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	mobile_right.add_child(rv)
	var mr := HBoxContainer.new()
	mr.alignment = BoxContainer.ALIGNMENT_END
	mr.add_theme_constant_override("separation", 6)
	rv.add_child(mr)
	for pair in [["টর্চ", "flashlight"], ["রিকশা", "rickshaw"], ["ছবি", "snapshot"]]:
		var ab := _make_btn(pair[0], false, 44)
		var aid: String = pair[1]
		ab.pressed.connect(func(): emit_signal("action_pressed", aid))
		mr.add_child(ab)
	var b_act := _make_btn("E কাজ", true, 54)
	b_act.pressed.connect(func(): emit_signal("action_pressed", "interact"))
	rv.add_child(b_act)

func _build_menu_drawer() -> void:
	menu_drawer = PanelContainer.new()
	menu_drawer.anchor_left = 1.0; menu_drawer.anchor_right = 1.0
	menu_drawer.offset_left = -336; menu_drawer.offset_right = -12
	menu_drawer.offset_top = 12; menu_drawer.offset_bottom = 660
	menu_drawer.visible = false
	menu_drawer.add_theme_stylebox_override("panel", _style_box(Color(0.05, 0.07, 0.1, 0.97), Color(1, 1, 1, 0.16), 10))
	add_child(menu_drawer)

	var sc := ScrollContainer.new()
	menu_drawer.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	sc.add_child(v)

	var hdr := HBoxContainer.new()
	var t := _make_lbl("মেনু ও মানচিত্র", 18, AMBER, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bc := _make_btn("বন্ধ", false, 40)
	bc.pressed.connect(func(): menu_drawer.visible = false)
	hdr.add_child(t); hdr.add_child(bc)
	v.add_child(hdr)

	v.add_child(_make_lbl("আস্থা ও সন্দেহ", 13, TEXT_MUTED, true))
	v.add_child(_make_lbl("আলী চাচা", 12, TEXT_LIGHT)); bar_ali = _make_bar(TEAL, 6); v.add_child(bar_ali)
	v.add_child(_make_lbl("নীলা", 12, TEXT_LIGHT)); bar_neela = _make_bar(TEAL, 6); v.add_child(bar_neela)
	v.add_child(_make_lbl("জব্বার সন্দেহ", 12, TEXT_LIGHT)); bar_jabbar = _make_bar(RED, 6); v.add_child(bar_jabbar)

	v.add_child(_make_lbl("টুলস", 13, TEXT_MUTED, true))
	var tgrid := GridContainer.new()
	tgrid.columns = 2
	tgrid.add_theme_constant_override("h_separation", 6)
	tgrid.add_theme_constant_override("v_separation", 6)
	v.add_child(tgrid)
	for pair in [["ক্লু-বোর্ড", "clueboard"], ["টাইমলাইন", "timeline"], ["ব্যাগ", "inventory"], ["রিকশা (R)", "rickshaw"], ["টর্চ (F)", "flashlight"], ["ছবি (V)", "snapshot"], ["সাউন্ড", "mute"]]:
		var b := _make_btn(pair[0], false, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var aid: String = pair[1]
		b.pressed.connect(func():
			menu_drawer.visible = false
			emit_signal("action_pressed", aid)
		)
		tgrid.add_child(b)

	v.add_child(_make_lbl("এলাকায় যাও (১০ জোন)", 13, TEXT_MUTED, true))
	var zgrid := GridContainer.new()
	zgrid.columns = 2
	zgrid.add_theme_constant_override("h_separation", 6)
	zgrid.add_theme_constant_override("v_separation", 6)
	v.add_child(zgrid)
	for z in GameData.ZONES:
		var zb := _make_btn(z["label"], false, 44)
		zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var zid: String = z["id"]
		zb.pressed.connect(func():
			menu_drawer.visible = false
			emit_signal("zone_selected", zid)
		)
		zgrid.add_child(zb)

func _draw_radar() -> void:
	var r := 45.0
	var c := Vector2(48.0, 48.0)
	radar_ctrl.draw_circle(c, r, Color(0.05, 0.08, 0.14, 0.88))
	radar_ctrl.draw_arc(c, r, 0, TAU, 36, Color(0.96, 0.68, 0.28, 0.72), 2.0)
	for t in radar_targets:
		var rel: Vector3 = (t["pos"] - radar_player_pos) * 0.9
		var p := c + Vector2(rel.x, rel.z)
		var is_act := str(t["id"]) == radar_active_id
		if p.distance_to(c) > r - 5.0:
			if not is_act: continue
			p = c + (p - c).normalized() * (r - 5.0)
		radar_ctrl.draw_circle(p, 4.5 if is_act else 2.8, AMBER if is_act else TEAL)
	radar_ctrl.draw_circle(c, 4.0, Color.WHITE)

func _build_dialogue_box() -> void:
	dlg_panel = PanelContainer.new()
	dlg_panel.anchor_left = 0.5; dlg_panel.anchor_right = 0.5
	dlg_panel.anchor_top = 1.0; dlg_panel.anchor_bottom = 1.0
	dlg_panel.offset_left = -440; dlg_panel.offset_right = 440
	dlg_panel.offset_top = -280; dlg_panel.offset_bottom = -14
	dlg_panel.visible = false
	var ds := _style_box(Color(0.05, 0.07, 0.1, 0.96), AMBER, 10, 0)
	ds.border_width_top = 2
	dlg_panel.add_theme_stylebox_override("panel", ds)
	add_child(dlg_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	dlg_panel.add_child(h)

	dlg_portrait = TextureRect.new()
	dlg_portrait.custom_minimum_size = Vector2(96, 114)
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
	dlg_speaker = _make_lbl("আলী চাচা", 18, AMBER, true)
	dlg_role = _make_lbl("", 12, TEXT_MUTED)
	dlg_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var btn_replay := _make_btn("আবার শোনো", false, 40)
	btn_replay.pressed.connect(func():
		if AudioManager.current_voice_id != "": AudioManager.play_voice(AudioManager.current_voice_id)
	)
	hdr.add_child(dlg_speaker); hdr.add_child(dlg_role); hdr.add_child(btn_replay)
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
	panel.anchor_left = 0.5; panel.anchor_right = 0.5
	panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -380; panel.offset_right = 380
	panel.offset_top = -270; panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", _style_box(Color("#111620"), Color(1, 1, 1, 0.16), 10, 1))
	modal_backdrop.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var head := HBoxContainer.new()
	modal_title = _make_lbl("প্যানেল", 20, AMBER, true)
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var btn_close := _make_btn("বন্ধ করো", false, 44)
	btn_close.pressed.connect(close_modal)
	head.add_child(modal_title); head.add_child(btn_close)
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
	bskip.offset_left = -90; bskip.offset_right = 90; bskip.offset_top = -64; bskip.offset_bottom = -16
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

	rewind_rect = ColorRect.new()
	rewind_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rewind_rect.color = Color(0.02, 0.03, 0.06, 0.96)
	rewind_rect.visible = false
	add_child(rewind_rect)
	var rv := VBoxContainer.new()
	rv.set_anchors_preset(Control.PRESET_CENTER)
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rewind_rect.add_child(rv)
	rewind_clock_lbl = _make_lbl("১০:৪৪ PM", 56, AMBER, true)
	rewind_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rewind_clock_lbl)
	var rsub := _make_lbl("সময় উল্টো ঘুরছে...", 20, Color("#dbeafe"))
	rsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rsub)

	viewfinder_panel = PanelContainer.new()
	viewfinder_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewfinder_panel.offset_left = 36; viewfinder_panel.offset_top = 36
	viewfinder_panel.offset_right = -36; viewfinder_panel.offset_bottom = -36
	viewfinder_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewfinder_panel.visible = false
	viewfinder_panel.add_theme_stylebox_override("panel", _style_box(Color(0, 0, 0, 0), Color("#fde047"), 6, 2))
	add_child(viewfinder_panel)
	var vfl := _make_lbl("REC | ISO 1600 | 1/125s", 14, Color("#fde047"), true)
	vfl.size_flags_horizontal = Control.SIZE_SHRINK_END
	vfl.size_flags_vertical = Control.SIZE_SHRINK_END
	viewfinder_panel.add_child(vfl)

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

	stealth_lbl = _make_lbl("ছাউনির নিচে লুকিয়ে আছো", 12, Color("#bbf7d0"), true)
	stealth_lbl.anchor_left = 0.5; stealth_lbl.anchor_right = 0.5
	stealth_lbl.offset_left = -110; stealth_lbl.offset_right = 110; stealth_lbl.offset_top = 14; stealth_lbl.offset_bottom = 42
	stealth_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stealth_lbl.visible = false
	stealth_lbl.add_theme_stylebox_override("normal", _style_box(Color(0.06, 0.2, 0.16, 0.92), Color("#34d399"), 6))
	add_child(stealth_lbl)

	ride_lbl = _make_lbl("রিকশায় চলছো  |  W গতি  |  Space বেল  |  R নামো", 13, Color("#dcfce7"), true)
	ride_lbl.anchor_left = 0.5; ride_lbl.anchor_right = 0.5
	ride_lbl.anchor_top = 1.0; ride_lbl.anchor_bottom = 1.0
	ride_lbl.offset_left = -200; ride_lbl.offset_right = 200; ride_lbl.offset_top = -54; ride_lbl.offset_bottom = -18
	ride_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ride_lbl.visible = false
	ride_lbl.add_theme_stylebox_override("normal", _style_box(BG_DARK, Color("#4ade80"), 6))
	add_child(ride_lbl)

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
	card.offset_top = -255; card.offset_bottom = 255
	card.add_theme_stylebox_override("panel", _style_box(Color("#111620"), AMBER, 10, 1))
	ending_panel.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	end_badge = _make_lbl("TRUE ENDING", 14, AMBER, true); end_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(end_badge)
	end_title = _make_lbl("নতুন সকাল", 40, Color.WHITE, true); end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(end_title)
	end_loc = _make_lbl("", 15, TEAL, true); end_loc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(end_loc)
	end_text = _make_lbl("", 16, Color("#e2e8f0")); end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(end_text)
	end_stats = _make_lbl("", 14, Color("#fde68a"), true); end_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(end_stats)

	epilogue_box = PanelContainer.new()
	epilogue_box.visible = false
	epilogue_box.add_theme_stylebox_override("panel", _style_box(Color(0.24, 0.77, 0.71, 0.14), TEAL, 6))
	epilogue_box.add_child(_make_lbl("পোস্ট-ক্রেডিট (৪০১ নম্বর গলি): “রাফসান... ৪০০-র পর ৪০১ নম্বর গলির ঘড়িটা এখন ঠিক রাত ১০টায় বাজছে।”", 14, Color.WHITE))
	v.add_child(epilogue_box)

	var btns := HFlowContainer.new()
	btns.alignment = FlowContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("h_separation", 8)
	v.add_child(btns)
	var b_card := _make_btn("এন্ডিং কার্ড সেভ (JPG)", true, 44)
	b_card.pressed.connect(func(): _save_ending_card())
	btns.add_child(b_card)
	btn_epilogue = _make_btn("পোস্ট-ক্রেডিট: ৪০১ গলি", false, 44)
	btn_epilogue.pressed.connect(func():
		epilogue_box.visible = true
		emit_signal("epilogue_requested")
	)
	btns.add_child(btn_epilogue)
	var b_again := _make_btn("আবার খেলো", false, 44)
	b_again.pressed.connect(func(): emit_signal("play_again_requested"))
	btns.add_child(b_again)
	var b_rst := _make_btn("রিসেট", false, 44)
	b_rst.pressed.connect(func(): emit_signal("reset_all_requested"))
	btns.add_child(b_rst)

func _save_ending_card() -> void:
	var dir := "user://snaps"
	DirAccess.make_dir_recursive_absolute(dir)
	var out := "%s/Lane400_Ending_%s.jpg" % [dir, GameState.active_ending]
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_jpg(out, 0.9)
		show_toast("এন্ডিং কার্ড সেভ হয়েছে: " + ProjectSettings.globalize_path(out))

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0: toast_lbl.visible = false
	if viewfinder_timer > 0.0:
		viewfinder_timer -= delta
		if viewfinder_timer <= 0.0: viewfinder_panel.visible = false
	if qte_active:
		qte_left -= delta
		if qte_bar: qte_bar.value = maxf(0.0, qte_left)
		if qte_lbl: qte_lbl.text = "%s সেকেন্ড বাকি!" % GameData.to_bn(maxi(0, int(ceil(qte_left))))
		if qte_left <= 0.0:
			qte_active = false
			close_modal()
			emit_signal("qte_failed")
	if raid_active:
		raid_left -= delta
		if raid_lbl: raid_lbl.text = "%s সেকেন্ড বাকি — ছবিগুলো লুকিয়ে এখনই সিদ্ধান্ত নাও:" % GameData.to_bn(maxi(0, int(ceil(raid_left))))
		if raid_left <= 0.0:
			raid_active = false
			close_modal()
			emit_signal("raid_failed")

func show_viewfinder() -> void:
	viewfinder_panel.visible = true
	viewfinder_timer = 0.65

func show_rewind_animation(start_min: float) -> void:
	rewind_rect.visible = true
	var cur := maxf(18.0, start_min)
	while cur > 0.0:
		rewind_clock_lbl.text = GameData.format_clock(cur)
		cur -= 3.0
		await get_tree().create_timer(0.06).timeout
	rewind_clock_lbl.text = "১০:০০ PM"
	await get_tree().create_timer(0.35).timeout
	rewind_rect.visible = false

func flash_lightning() -> void:
	if lightning_rect:
		lightning_rect.color = Color(0.86, 0.92, 1.0, 0.38)
		create_tween().tween_property(lightning_rect, "color:a", 0.0, 0.25)

func show_toast(msg: String) -> void:
	toast_lbl.text = msg
	toast_lbl.visible = true
	toast_timer = 4.0

func update_hud() -> void:
	lbl_loop.text = "লুপ %s" % GameData.to_bn(GameState.loop)
	lbl_act.text = "অধ্যায় %s/৪" % GameData.to_bn(GameState.compute_act())
	lbl_clock.text = GameData.format_clock(GameState.minutes)
	lbl_clock.add_theme_color_override("font_color", RED if GameState.minutes >= 38.0 else Color.WHITE)
	clock_progress.value = clampf(GameState.minutes, 0.0, 44.0)
	bar_ali.value = GameState.ali_trust
	bar_neela.value = GameState.neela_trust
	bar_jabbar.value = GameState.jabbar_suspicion
	lbl_obj.text = "লক্ষ্য: " + GameState.get_active_objective()["text"]
	var fv := Engine.get_frames_per_second()
	lbl_fps.text = "%d FPS" % fv if fv > 5 else "60 FPS"
	var show_touch := (OS.get_name() in ["Android", "iOS"]) and not any_modal_open()
	if mobile_pad: mobile_pad.visible = show_touch
	if mobile_right: mobile_right.visible = show_touch

func update_radar(player_pos: Vector3, _player_yaw: float, targets: Array) -> void:
	radar_player_pos = player_pos
	radar_targets = targets
	var obj := GameState.get_active_objective()
	radar_active_id = str(obj["target_id"])
	for t in targets:
		if str(t["id"]) == radar_active_id:
			var dist := int(round(player_pos.distance_to(t["pos"])))
			lbl_radar_dist.text = "%s (%s মি)" % [obj["label"], GameData.to_bn(dist)]
			break
	radar_ctrl.queue_redraw()

func set_hover(item: Dictionary) -> void:
	if item.is_empty(): interact_box.visible = false
	else:
		lbl_interact.text = "[E] " + str(item["label"])
		interact_box.visible = true

func any_modal_open() -> bool:
	return dlg_panel.visible or modal_backdrop.visible or ending_panel.visible or menu_drawer.visible

func start_dialogue(nodes: Array) -> void:
	menu_drawer.visible = false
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
	if ResourceLoader.exists(ch["portrait"]): dlg_portrait.texture = load(ch["portrait"])
	dlg_text.text = node.get("text", "")
	if node.has("voice"): AudioManager.play_voice(node["voice"], ch["name"])
	if node.has("on_enter"): node["on_enter"].call()
	for c in dlg_choices_box.get_children(): c.queue_free()
	var choices: Array = node.get("choices", [])
	if choices.is_empty():
		btn_dlg_next.visible = true
	else:
		btn_dlg_next.visible = false
		for ch_opt in choices:
			var tag := str(ch_opt.get("tag", ""))
			var prefix := "[%s] " % tag if tag != "" else ""
			var btn := _make_btn(prefix + str(ch_opt.get("label", "")), false, 44)
			if ch_opt.get("locked", false): btn.modulate = Color(0.85, 0.85, 0.85, 0.68)
			var opt: Dictionary = ch_opt
			btn.pressed.connect(func():
				AudioManager.play_sfx("switch")
				if opt.get("locked", false):
					show_toast(str(opt.get("lock_hint", opt.get("label", ""))))
					return
				if opt.has("effect"): opt["effect"].call()
				if opt.has("next"):
					var merged: Array = opt["next"].duplicate()
					merged.append_array(dialogue_queue)
					dialogue_queue = merged
				_show_next_node()
			)
			dlg_choices_box.add_child(btn)

func close_dialogue() -> void:
	AudioManager.stop_voice()
	dlg_panel.visible = false

func _clear_modal(title: String) -> void:
	menu_drawer.visible = false
	qte_active = false
	raid_active = false
	modal_title.text = title
	for c in modal_body.get_children(): c.queue_free()
	modal_backdrop.visible = true

func close_modal() -> void:
	qte_active = false
	raid_active = false
	modal_backdrop.visible = false

func _add_evidence_thumb(path: String, caption: String) -> void:
	if not ResourceLoader.exists(path): return
	modal_body.add_child(_make_lbl(caption, 13, AMBER, true))
	var tr := TextureRect.new()
	tr.texture = load(path)
	tr.custom_minimum_size = Vector2(360, 185)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	modal_body.add_child(tr)

func open_phone() -> void:
	_clear_modal("স্মার্টফোন (%s)" % GameData.format_clock(GameState.minutes))
	GameState.unread_sms = 0
	modal_body.add_child(_make_lbl("মেসেজ:", 15, AMBER, true))
	for i in range(GameState.messages.size() - 1, -1, -1):
		var m: Dictionary = GameState.messages[i]
		modal_body.add_child(_make_lbl("• %s (%s): %s" % [m["sender"], m["time"], m["text"]], 14))
	modal_body.add_child(_make_lbl("\nক্যামেরা গ্যালারি:", 15, TEAL, true))
	for cid in GameState.clues:
		var c: Dictionary = GameData.CLUES.get(cid, {})
		if c.has("image"): _add_evidence_thumb(c["image"], c["title"])
	for spath in GameState.photo_paths:
		if FileAccess.file_exists(spath):
			var img := Image.load_from_file(spath)
			if img != null:
				var tr := TextureRect.new()
				tr.texture = ImageTexture.create_from_image(img)
				tr.custom_minimum_size = Vector2(360, 185)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				modal_body.add_child(tr)
	modal_body.add_child(_make_lbl("\nভয়েস রেকর্ডার (%sটি):" % GameData.to_bn(GameState.unlocked_voices.size()), 15, TEAL, true))
	for v in GameState.unlocked_voices:
		var b := _make_btn("শোনো: %s — %s" % [v["speaker"], str(v["text"]).left(36)], false, 40)
		var vid: String = v["id"]
		b.pressed.connect(func(): AudioManager.play_voice(vid))
		modal_body.add_child(b)

func open_inventory() -> void:
	_clear_modal("সংগৃহীত জিনিসপত্র (%sটি)" % GameData.to_bn(GameState.items.size()))
	var has_watch := GameState.items.has("pocket_watch")
	if GameState.items.is_empty():
		modal_body.add_child(_make_lbl("ব্যাগ এখনো খালি।", 15, TEXT_MUTED)); return
	for iid in GameState.items:
		var it: Dictionary = GameData.ITEMS[iid]
		var tag := " [মেমোরি-লকড]" if has_watch else (" [প্লট-লকড]" if it["memory_locked"] else "")
		modal_body.add_child(_make_lbl("• %s%s — %s" % [it["name"], tag, it["desc"]], 15))

func open_clueboard() -> void:
	_clear_modal("ডিটেকটিভ ক্লু-বোর্ড (%s/%s | সত্য %s/%s)" % [GameData.to_bn(GameState.clues.size()), GameData.to_bn(GameData.CLUES.size()), GameData.to_bn(GameState.deductions.size()), GameData.to_bn(GameData.DEDUCTIONS.size())])
	var selected := {"id": ""}
	var hint := _make_lbl("দুটি সম্পর্কিত ক্লু সিলেক্ট করো:", 14, TEXT_MUTED)
	modal_body.add_child(hint)
	for cid in GameState.clues:
		var c: Dictionary = GameData.CLUES[cid]
		var btn := _make_btn("%s — %s" % [c["title"], c["desc"]], false, 46)
		var cid_s: String = cid
		btn.pressed.connect(func():
			if selected["id"] == "":
				selected["id"] = cid_s; hint.text = "সিলেক্টেড: " + c["title"]; return
			var a := str(selected["id"]); var b := cid_s; selected["id"] = ""
			for d in GameData.DEDUCTIONS:
				if (d["a"] == a and d["b"] == b) or (d["b"] == a and d["a"] == b):
					if not GameState.deductions.has(d["id"]):
						GameState.deductions.append(d["id"])
						GameState.ali_trust = mini(100, GameState.ali_trust + 10)
						GameState.neela_trust = mini(100, GameState.neela_trust + 10)
						AudioManager.play_sfx("clue")
						show_toast("নতুন সত্য: " + d["title"])
						GameState.save_game(); open_clueboard()
					return
			hint.text = "এই দুটি ক্লু সরাসরি মেলে না!"
		)
		modal_body.add_child(btn)
		if c.has("image"): _add_evidence_thumb(c["image"], "প্রমাণ ছবি: " + c["title"])
	if not GameState.deductions.is_empty():
		modal_body.add_child(_make_lbl("\nপ্রমাণিত সত্য:", 15, TEAL, true))
		for did in GameState.deductions:
			for d in GameData.DEDUCTIONS:
				if d["id"] == did: modal_body.add_child(_make_lbl("• %s: %s" % [d["title"], d["desc"]], 14, Color("#99f6e4")))

func open_timeline() -> void:
	_clear_modal("লুপ টাইমলাইন ও ৬টি এন্ডিং ট্রি")
	for node in GameData.TIMELINE_NODES:
		modal_body.add_child(_make_lbl("%s — %s" % [node["act"], node["title"]], 15, AMBER, true))
		for st in node["steps"]: modal_body.add_child(_make_lbl("  - " + st, 14))
	modal_body.add_child(_make_lbl("\nসংগৃহীত এন্ডিং ট্রফি (%s/৬):" % GameData.to_bn(GameState.discovered_endings.size()), 15, TEAL, true))
	for k in GameData.ENDINGS.keys():
		var e: Dictionary = GameData.ENDINGS[k]
		var unlocked := GameState.discovered_endings.has(k)
		modal_body.add_child(_make_lbl("%s %s (%s) — %s" % ["[আনলকড]" if unlocked else "[লকড]", e["title"], e["badge"], e["location"]], 14, AMBER if unlocked else TEXT_MUTED))

func open_radio_puzzle() -> void:
	_clear_modal("পাজল #১: রেডিও ও মায়া ফার্মেসি (৯২.৪ → ১০১.৬ → ৮৮.০)")
	var info := _make_lbl("ফ্রিকোয়েন্সি ঘোরাও: ৯২.৪ → ১০১.৬ → ৮৮.০", 15)
	modal_body.add_child(info)
	var freq_lbl := _make_lbl("92.4 MHz", 26, AMBER, true); modal_body.add_child(freq_lbl)
	var slider := HSlider.new(); slider.min_value = 88.0; slider.max_value = 108.0; slider.step = 0.2; slider.value = 92.4; modal_body.add_child(slider)
	var sf := {"v101": false}
	slider.value_changed.connect(func(v: float):
		freq_lbl.text = "%.1f MHz" % v
		if absf(v - 101.6) < 0.6: sf["v101"] = true; info.text = "১০১.৬ MHz — এবার ৮৮.০ তে নামাও!"
		elif absf(v - 88.0) < 0.4 and sf["v101"]:
			info.text = "৮৮.০ MHz — মর্স কোড: ৪-০-০-৩"
			AudioManager.play_sfx("morse"); GameState.radio_solved = true; GameState.add_clue("radio_code")
	)
	var inp := LineEdit.new(); inp.placeholder_text = "৪-অঙ্কের কোড"; modal_body.add_child(inp)
	var b_ok := _make_btn("তালা খোলো", true, 44)
	b_ok.pressed.connect(func():
		var code := inp.text.strip_edges()
		for i in 10: code = code.replace(GameData.BN_DIGITS[i], str(i))
		if code == "4003": close_modal(); emit_signal("puzzle_radio_solved")
		else: AudioManager.play_sfx("blackout"); show_toast("ভুল কোড!")
	)
	modal_body.add_child(b_ok)

func open_darkroom_puzzle() -> void:
	_clear_modal("পাজল #২: লাল ডার্করুম (ডেভেলপার → স্টপ → ফিক্সার)")
	var st := {"step": 0}; var order := ["developer", "stop", "fixer"]
	var res_lbl := _make_lbl("ফিল্ম স্ট্রিপটি খালি...", 14, TEXT_MUTED); modal_body.add_child(res_lbl)
	for p in [["ফিক্সার (Fixer)", "fixer"], ["ডেভেলপার (Developer)", "developer"], ["স্টপ বাথ (Stop Bath)", "stop"]]:
		var btn := _make_btn(p[0], false, 48); var key: String = p[1]
		btn.pressed.connect(func():
			if key == order[st["step"]]:
				AudioManager.play_sfx("switch"); btn.disabled = true; st["step"] += 1
				res_lbl.text = "ধাপ %s/৩ সম্পন্ন!" % GameData.to_bn(st["step"])
				if st["step"] == 3:
					res_lbl.text = "৩টি গোপন ছবি উদ্ধার হয়েছে!"
					_add_evidence_thumb("res://assets/portraits/photo_1_jabbar.jpg", "ছবি ১: জব্বার")
					_add_evidence_thumb("res://assets/portraits/photo_2_ali.jpg", "ছবি ২: আলী চাচা")
					_add_evidence_thumb("res://assets/portraits/photo_3_sohel.jpg", "ছবি ৩: সিলভার ব্রেসলেট")
					var bgo := _make_btn("এগিয়ে যাও (জব্বার আসছে!)", true, 46)
					bgo.pressed.connect(func(): close_modal(); emit_signal("puzzle_darkroom_solved"))
					modal_body.add_child(bgo)
			else: AudioManager.play_sfx("blackout"); st["step"] = 0; res_lbl.text = "ভুল ক্রম!"
		)
		modal_body.add_child(btn)

func open_breaker_puzzle() -> void:
	_clear_modal("পাজল #৩: ব্রেকার সুইচ ও সিসিটিভি")
	modal_body.add_child(_make_lbl("চা স্টল (B), মূল গলি (A), তিনতলার ছাদ (D) ON করো; ফার্মেসি গোডাউন (C) বন্ধ রাখো!", 14))
	var sw := {"A": false, "B": false, "C": false, "D": false}
	for p in [["সুইচ A: ৪০০ নম্বর গলি", "A"], ["সুইচ B: চা স্টল", "B"], ["সুইচ C: ফার্মেসি গোডাউন", "C"], ["সুইচ D: তিনতলার ছাদ", "D"]]:
		var btn := _make_btn(p[0] + " [OFF]", false, 48); var k: String = p[1]; var lb: String = p[0]
		btn.pressed.connect(func():
			if k == "C": AudioManager.play_sfx("blackout"); show_toast("শর্ট-সার্কিট!"); return
			sw[k] = not sw[k]; AudioManager.play_sfx("switch")
			btn.text = lb + (" [ON]" if sw[k] else " [OFF]")
			if sw["A"] and sw["B"] and sw["D"] and not sw["C"]:
				_add_evidence_thumb("res://assets/portraits/cctv_sohel.jpg", "সিসিটিভি (১০:৪৩ PM): পোড়া দাগওয়ালা লোকটি সোহেল!")
				var bgo := _make_btn("ফুটেজ সেভ করে বের হও", true, 46)
				bgo.pressed.connect(func(): close_modal(); emit_signal("puzzle_breaker_solved"))
				modal_body.add_child(bgo)
		)
		modal_body.add_child(btn)

func open_qte_modal() -> void:
	_clear_modal("জব্বার তোর কলার ধরে ফেলেছে!")
	qte_left = 6.0; qte_active = true
	qte_bar = _make_bar(RED, 10); qte_bar.max_value = 6.0; qte_bar.value = 6.0
	modal_body.add_child(qte_bar)
	qte_lbl = _make_lbl("৬ সেকেন্ড বাকি!", 18, RED, true)
	modal_body.add_child(qte_lbl)
	var b := _make_btn("টর্চ চোখে মারো (F)!", true, 54)
	b.pressed.connect(func(): close_modal(); emit_signal("qte_flash_pressed"))
	modal_body.add_child(b)

func open_pharm_escape() -> void:
	_clear_modal("ফ্ল্যাশব্যাক ও জব্বারের ঘেরাও!")
	modal_body.add_child(_make_lbl("বাইরে জব্বার: “শালা ভেতরেই আছে! দরজাটা লাগা!”", 16))
	var b1 := _make_btn("[Escape] ভেন্টিলেটর দিয়ে পালাও", true, 48)
	b1.pressed.connect(func(): close_modal(); emit_signal("pharm_escape_choice", "vent"))
	var b2 := _make_btn("[Caught] দরজার সামনে দাঁড়িয়ে থাকো", false, 48)
	b2.pressed.connect(func(): close_modal(); emit_signal("pharm_escape_choice", "caught"))
	modal_body.add_child(b1); modal_body.add_child(b2)

func open_darkroom_raid() -> void:
	_clear_modal("সিঁড়িতে বুটের শব্দ! জব্বার উঠছে!")
	raid_left = 45.0; raid_active = true
	raid_lbl = _make_lbl("৪৫ সেকেন্ড বাকি — সিদ্ধান্ত নাও:", 16, RED, true)
	modal_body.add_child(raid_lbl)
	for p in [["[Stealth] আলমারিতে লুকাও", "closet"], ["[Escape] নীলাকে নিয়ে ছাদ দিয়ে পালাও", "roof"], ["[Risk] দরজা খুলে ডিল করো", "deal"]]:
		var b := _make_btn(p[0], p[1] == "roof", 46); var ch: String = p[1]
		b.pressed.connect(func(): close_modal(); emit_signal("raid_choice", ch))
		modal_body.add_child(b)

func show_ending(end_id: String) -> void:
	var e: Dictionary = GameData.ENDINGS.get(end_id, GameData.ENDINGS["true"])
	end_badge.text = str(e["badge"]).to_upper()
	end_title.text = e["title"]
	end_loc.text = "স্থান: " + e["location"]
	end_text.text = e["text"]
	end_stats.text = "এন্ডিং: %s/৬ | লুপ: %s | ক্লু: %s/%s | সত্য: %s/%s" % [
		GameData.to_bn(GameState.discovered_endings.size()), GameData.to_bn(GameState.loop),
		GameData.to_bn(GameState.clues.size()), GameData.to_bn(GameData.CLUES.size()),
		GameData.to_bn(GameState.deductions.size()), GameData.to_bn(GameData.DEDUCTIONS.size()),
	]
	btn_epilogue.visible = (end_id in ["true", "secret"] or GameState.discovered_endings.size() >= 2)
	epilogue_box.visible = false; sunrise_lbl.visible = false; ending_panel.visible = true
	if e.has("voice"): AudioManager.play_voice(e["voice"])
