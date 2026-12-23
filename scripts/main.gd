extends Node3D
# পুরান ঢাকার ৪০০ নম্বর গলি — Main Game Coordinator (Godot 4.8 Port, v5.0 Complete Parity!)

const WorldScript := preload("res://scripts/world_builder.gd")
const PlayerScript := preload("res://scripts/player_controller.gd")
const UIScript := preload("res://scripts/ui_controller.gd")

var world: Node3D
var player: Node3D
var ui: CanvasLayer
var teaser_running := false
var teaser_elapsed := 0.0
var teaser_stage := -1
var siren_played := false
var stealth_cooldown := 0.0
var shot_mode := false
var shot_timer := 0.0
var shot_step := 0

func _ready() -> void:
	world = WorldScript.new()
	add_child(world)
	player = PlayerScript.new()
	add_child(player)
	player.setup(world)
	ui = UIScript.new()
	add_child(ui)

	player.interact_requested.connect(_handle_interact)
	player.hover_changed.connect(ui.set_hover)
	world.lightning_struck.connect(ui.flash_lightning)
	ui.mobile_move_changed.connect(player.set_mobile_move)
	GameState.state_changed.connect(ui.update_hud)
	GameState.toast_requested.connect(ui.show_toast)
	if "--capture-shots" in OS.get_cmdline_user_args():
		shot_mode = true

	ui.start_new_game.connect(_on_new_game)
	ui.continue_game.connect(_on_continue_game)
	ui.zone_selected.connect(func(zid: String):
		player.teleport_to(zid)
		AudioManager.play_sfx("switch")
	)
	ui.action_pressed.connect(_handle_ui_action)
	ui.teaser_requested.connect(_start_teaser)
	ui.teaser_stopped.connect(_stop_teaser)
	ui.epilogue_requested.connect(func():
		world.switch_to_alley_401()
		player.set_pose(Vector3(0.0, 2.2, 22.0), 0.0, 0.06)
		AudioManager.play_voice("epilogue_401")
	)
	ui.qte_failed.connect(func(): _trigger_loop_reset("সময় শেষ! জব্বারের লোকজন ঘিরে ফেলেছে...", 2))
	ui.raid_failed.connect(func(): _trigger_loop_reset("ডার্করুমে দেরি হয়ে গেছে! জব্বার ঢুকে পড়েছে...", 4))
	ui.play_again_requested.connect(func(): get_tree().reload_current_scene())
	ui.reset_all_requested.connect(func():
		GameState.wipe_save()
		get_tree().reload_current_scene()
	)
	ui.qte_flash_pressed.connect(func():
		AudioManager.play_sfx("clue")
		GameState.add_item("brass_keys")
		GameState.add_item("pharmacy_note")
		GameState.advance_loop_if_needed(2)
		ui.show_toast("দারুণ! টর্চ চোখে মেরে জব্বারের কাছ থেকে চাবি ও চিরকুট নিয়ে পালিয়েছো!")
	)
	ui.pharm_escape_choice.connect(func(ch: String):
		if ch == "vent":
			GameState.push_sms("Unknown (N)", "গুড, ভেন্টিলেটর দিয়ে বেরিয়ে পড়েছো! পরের লুপে লোহার পাইপ দিয়ে দোতলার বারান্দায় এসো।")
			AudioManager.play_voice("neela_l2_sms", "নীলা")
			GameState.advance_loop_if_needed(3)
		else:
			_trigger_loop_reset("দরজায় আগুন ধরে গেল! লুপ ৩-এ আবার জেগে উঠছো...", 3)
	)
	ui.raid_choice.connect(func(ch: String):
		if ch == "closet":
			GameState.neela_trust = mini(100, GameState.neela_trust + 12)
			ui.show_toast("আলমারির ভেতর লুকিয়ে ছিলে—জব্বার চলে গেছে!")
		elif ch == "roof":
			GameState.neela_trust = mini(100, GameState.neela_trust + 18)
			ui.show_toast("নীলাকে নিয়ে পেছনের ছাদ দিয়ে পালিয়ে এসেছো!")
		else:
			GameState.jabbar_suspicion = mini(100, GameState.jabbar_suspicion + 25)
			ui.show_toast("ঝুঁকিপূর্ণ ডিল হয়েছে—সন্দেহ আরও বেড়েছে!")
		GameState.advance_loop_if_needed(4)
	)
	ui.puzzle_radio_solved.connect(func():
		AudioManager.play_sfx("clue")
		GameState.pharmacy_unlocked = true
		GameState.add_item("old_lens")
		GameState.add_item("secret_sim")
		GameState.add_clue("burned_logbook")
		GameState.add_clue("camera_lens")
		GameState.add_log("মায়া ফার্মেসি আনলক! পোড়া লগবুক, গোপন সিম ও ভাঙা লেন্স উদ্ধার।")
		AudioManager.play_voice("rafsan_l2_flashback", "রাফসান")
		ui.open_pharm_escape()
	)
	ui.puzzle_darkroom_solved.connect(func():
		AudioManager.play_sfx("clue")
		GameState.darkroom_solved = true
		GameState.add_item("darkroom_prints")
		GameState.add_clue("photo_jabbar")
		GameState.add_clue("photo_ali")
		GameState.add_clue("photo_sohel")
		GameState.add_clue("secret_polaroid")
		GameState.add_log("ডার্করুমে ৩টি ছবি ও গোপন পোলারয়েড ৪০১ ডেভেলপ হয়েছে!")
		GameState.advance_loop_if_needed(4)
		AudioManager.play_voice("jabbar_l3_raid", "জব্বার ভাই")
		ui.open_darkroom_raid()
	)
	ui.puzzle_breaker_solved.connect(func():
		AudioManager.play_sfx("clue")
		GameState.cctv_solved = true
		GameState.add_clue("cctv_footage")
		GameState.add_clue("rec_old_03")
		GameState.add_log("সিসিটিভি ফুটেজ ও REC_OLD_03 অডিও উদ্ধার! পোড়া দাগ = সোহেল!")
		AudioManager.play_voice("rafsan_l4_cctv", "রাফসান")
		GameState.push_sms("নীলা (কল)", "রাফসান! জলদি বাইরে আসো! জব্বার আলী চাচার গলায় রড ঠেকাইয়া ধরছে!")
		GameState.unlock_voice("rec_old_03_voice", "REC_OLD_03 (রাফসান)")
		GameState.advance_loop_if_needed(5)
	)
	ui.update_hud()

func _on_new_game() -> void:
	GameState.reset_run(true)
	GameState.started = true
	ui.title_panel.visible = false
	ui.hud_root.visible = true
	player.teleport_to("tea")
	ui.update_hud()
	ui.start_dialogue([{"speaker": "rafsan", "voice": "rafsan_l1_wake", "text": GameData.VOICE_TEXTS["rafsan_l1_wake"]}])

func _on_continue_game() -> void:
	GameState.load_game()
	GameState.started = true
	ui.title_panel.visible = false
	ui.hud_root.visible = true
	player.teleport_to("tea")
	ui.update_hud()
	ui.show_toast("সেভ করা খেলা থেকে শুরু হলো।")

func _handle_ui_action(act: String) -> void:
	match act:
		"phone": ui.open_phone()
		"clueboard": ui.open_clueboard()
		"timeline": ui.open_timeline()
		"inventory": ui.open_inventory()
		"rickshaw":
			var r: bool = player.toggle_rickshaw()
			ui.show_toast("কাদের মিয়ার রিকশায় উঠেছো! (W গতি, Space বেল, R নামো)" if r else "রিকশা থেকে নেমেছো।")
			if r:
				AudioManager.play_voice("kader_rickshaw_01", "কাদের মিয়া")
		"flashlight":
			var on: bool = player.toggle_torch()
			ui.show_toast("টর্চ চালু হয়েছে (F)।" if on else "টর্চ বন্ধ।")
		"interact":
			if not ui.any_modal_open(): player.trigger_nearest()
		"snapshot":
			AudioManager.play_sfx("shutter")
			ui.show_viewfinder()
			var clue_hit: Dictionary = player.detect_photo_clue()
			var p: String = player.capture_snapshot()
			if p != "":
				GameState.photo_paths.append(p)
				if not clue_hit.is_empty():
					GameState.add_clue(str(clue_hit["id"]))
					ui.show_toast("DSLR প্রমাণ শনাক্ত: " + str(clue_hit["label"]))
				else:
					ui.show_toast("ছবি সেভ হয়েছে (%sটি)!" % GameData.to_bn(GameState.photo_paths.size()))
				if GameState.photo_paths.size() >= 5:
					GameState.add_clue("dhaka_street_archive")
		"mute":
			AudioManager.set_muted(not AudioManager.muted)
			ui.show_toast("সাউন্ড বন্ধ।" if AudioManager.muted else "সাউন্ড চালু।")

func _start_teaser() -> void:
	teaser_running = true
	teaser_elapsed = 0.0
	teaser_stage = -1
	ui.title_panel.visible = false
	ui.teaser_panel.visible = true
	player.ui_blocked = true

func _stop_teaser() -> void:
	teaser_running = false
	AudioManager.stop_voice()
	world.set_lights_off(false)
	ui.teaser_panel.visible = false
	ui.title_panel.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if teaser_running:
			_stop_teaser()
		elif ui.modal_backdrop.visible:
			ui.close_modal()
		elif ui.dlg_panel.visible:
			ui.close_dialogue()
		return
	if not GameState.started or GameState.ending_active:
		return
	if event.is_action_pressed("interact") and not ui.any_modal_open():
		player.trigger_nearest()
	elif event.is_action_pressed("flashlight") and not ui.any_modal_open():
		_handle_ui_action("flashlight")
	elif event.is_action_pressed("rickshaw") and not ui.any_modal_open():
		_handle_ui_action("rickshaw")
	elif event.is_action_pressed("bell") and player.riding:
		AudioManager.play_sfx("bell")
	elif event.is_action_pressed("snapshot") and not ui.any_modal_open():
		_handle_ui_action("snapshot")
	elif event.is_action_pressed("phone"):
		ui.open_phone()
	elif event.is_action_pressed("clueboard"):
		ui.open_clueboard()
	elif event.is_action_pressed("inventory"):
		ui.open_inventory()
	elif event.is_action_pressed("timeline"):
		ui.open_timeline()

func _process(delta: float) -> void:
	if shot_mode:
		shot_timer += delta
		if shot_step == 0 and shot_timer > 0.6:
			_save_shot("title.png")
			_on_new_game()
			ui.close_dialogue()
			player.teleport_to("tea")
			shot_step = 1; shot_timer = 0.0
		elif shot_step == 1 and shot_timer > 0.7:
			_save_shot("tea_stall.png")
			player.teleport_to("ghat")
			shot_step = 2; shot_timer = 0.0
		elif shot_step == 2 and shot_timer > 0.7:
			_save_shot("buriganga_ghat.png")
			get_tree().quit()
		return
	if teaser_running:
		teaser_elapsed += delta
		var stage := int(teaser_elapsed / 7.5)
		if stage != teaser_stage:
			teaser_stage = stage
			match stage:
				0:
					player.set_pose(Vector3(-9.0, 2.2, 16.0), 0.0, -0.05)
					ui.teaser_lbl.text = "“পুরান ঢাকার এই গলিতে রাত ১০টার পর ঢুকলে... সে আর সকাল দেখে না।”"
					AudioManager.play_voice("teaser_hook")
				1:
					player.teleport_to("tea")
					ui.teaser_lbl.text = "আলী চাচা: “ভাই, চা টা খাইয়া তাড়াতাড়ি বাইর হইয়া যান।”"
					AudioManager.play_voice("ali_l1_01")
				2:
					world.set_lights_off(true)
					ui.teaser_lbl.text = "রাত ১০:৪৪ PM: সব লাইট নিভে গেল..."
					AudioManager.play_sfx("blackout")
				3:
					world.set_lights_off(false)
					player.teleport_to("balcony")
					ui.teaser_lbl.text = "“তিনটা লুপ লাগলো তোমার আমার মুখটা চিনতে, রাফসান?”"
					AudioManager.play_voice("neela_l3_01")
				4:
					player.teleport_to("climax")
					ui.teaser_lbl.text = "হুডি পরা লোকটার হাতে জ্বলছে লাইটার..."
					AudioManager.play_voice("sohel_l1_kill")
				_:
					_stop_teaser()
		return

	player.ui_blocked = ui.any_modal_open() or not GameState.started or GameState.ending_active
	ui.ride_lbl.visible = GameState.started and player.riding and not GameState.ending_active
	var hidden: bool = player.is_hidden_under_awning()
	var stealth_active := (GameState.loop >= 2 or GameState.minutes >= 14.0) and not GameState.jabbar_ally and not GameState.ending_active
	ui.stealth_lbl.visible = GameState.started and stealth_active and hidden
	stealth_cooldown = maxf(0.0, stealth_cooldown - delta)
	if GameState.started and not GameState.ending_active and not GameState.clock_paused:
		GameState.minutes += delta * 0.09
		world.loop_minutes = GameState.minutes
		world.loop_num = GameState.loop
		world.jabbar_ally = GameState.jabbar_ally
		AudioManager.set_rain_intensity(GameState.minutes / 44.0)
		if not siren_played and GameState.minutes >= 36.0:
			siren_played = true
			AudioManager.play_sfx("siren")
			ui.show_toast("দূরে পুলিশের টহল সাইরেন শোনা যাচ্ছে... হাতে মাত্র কয়েক মিনিট!")
		if stealth_active and not player.ui_blocked and not player.riding and stealth_cooldown <= 0.0 and world.is_jabbar_spotting(player.position, hidden):
			stealth_cooldown = 9.0
			GameState.jabbar_suspicion = mini(100, GameState.jabbar_suspicion + 18)
			AudioManager.play_voice("jabbar_l3_raid")
			if GameState.jabbar_suspicion >= 100:
				_trigger_loop_reset("জব্বারের টর্চের আলোয় ধরা পড়ে গেলে! গলি ঘিরে ফেলা হয়েছে...")
			else:
				ui.show_toast("সাবধান! জব্বারের টর্চে ধরা পড়েছো! (ছাউনির নিচে লুকাও বা টর্চ বন্ধ করো)")
		if GameState.minutes >= 44.0:
			_trigger_loop_reset("রাত ১০:৪৪ PM — মেইন সুইচ কেটে গেল! সময় শেষ...")
		ui.update_hud()
		ui.update_radar(player.position, player.yaw, world.interactables)

func _save_shot(fname: String) -> void:
	var dir := "C:/Users/User/.gemini/antigravity/brain/347908b6-97ba-4fb7-9695-e1525e184344/scratch/godot_shots"
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s" % [dir, fname])
		print("SAVED_SHOT=", fname)

func _trigger_loop_reset(reason: String, target_loop: int = -1) -> void:
	AudioManager.play_sfx("blackout")
	world.set_lights_off(true)
	ui.blackout_lbl.text = reason
	ui.blackout_rect.visible = true
	AudioManager.play_voice("sohel_l1_kill")
	await get_tree().create_timer(1.8).timeout
	ui.blackout_rect.visible = false
	AudioManager.play_sfx("rewind")
	await ui.show_rewind_animation(GameState.minutes)
	world.set_lights_off(false)
	var wake := GameState.apply_loop_reset(target_loop)
	player.teleport_to("tea")
	ui.start_dialogue([{"speaker": "rafsan", "voice": wake["voice"], "text": wake["text"]}])

func _finish_ending(end_id: String) -> void:
	GameState.ending_active = true
	GameState.active_ending = end_id
	ui.close_dialogue()
	if not GameState.discovered_endings.has(end_id):
		GameState.discovered_endings.append(end_id)
	GameState.save_game()
	if end_id == "true":
		ui.sunrise_lbl.visible = true
		world.start_sunrise()
		await get_tree().create_timer(3.2).timeout
	ui.show_ending(end_id)

func _handle_interact(id: String) -> void:
	if GameState.ending_active:
		return
	match id:
		"rickshaw_ride": _handle_ui_action("rickshaw")
		"street_dog":
			AudioManager.play_sfx("bark")
			ui.show_toast("পথকুকুরটা বৃষ্টির মাঝে দোকানের ছাউনির নিচে লেজ নাড়ছে!")
		"carrom":
			ui.start_dialogue([{"speaker": "vendor", "voice": "vendor_carrom_01", "text": GameData.VOICE_TEXTS["vendor_carrom_01"]}])
		"iron_pipe":
			if not GameState.items.has("brass_keys") and not GameState.pharmacy_unlocked and GameState.loop < 2:
				ui.show_toast("আগে আলী চাচা বা জব্বারের কাছ থেকে সূত্র/চাবি সংগ্রহ করো!")
				return
			player.teleport_to("balcony")
		"radio", "pharmacy":
			ui.open_radio_puzzle()
		"darkroom":
			if not GameState.pharmacy_unlocked:
				ui.show_toast("আগে মায়া ফার্মেসি থেকে লেন্স ও লগবুক উদ্ধার করো।")
				return
			ui.open_darkroom_puzzle()
		"control_room":
			if not GameState.ali_key_given and GameState.ali_trust < 75:
				ui.show_toast("তালাবদ্ধ! আগে ডার্করুম ছবি বের করে আলী চাচার কাছ থেকে মাস্টার চাবি নাও।")
				return
			if GameState.cctv_solved:
				ui.start_dialogue([{"speaker": "rafsan", "voice": "rafsan_ctrl_ready", "text": GameData.VOICE_TEXTS["rafsan_ctrl_ready"], "choices": [
					{"tag": "True Ending", "label": "মেইন লাইট চালু রেখে পুলিশে প্রমাণ পাঠাও", "effect": func(): _finish_ending("true")},
					{"tag": "Continue", "label": "এখনো বাকি সূত্র সংগ্রহ করতে চাই"},
				]}])
			else:
				ui.open_breaker_puzzle()
		"noor_elec":
			GameState.add_clue("noor_dvr_log")
			ui.start_dialogue([{"speaker": "vendor", "voice": "vendor_noor_01", "text": GameData.VOICE_TEXTS["vendor_noor_01"]}])
		"fuchka":
			GameState.add_clue("fuchka_witness")
			GameState.ali_trust = mini(100, GameState.ali_trust + 6)
			ui.start_dialogue([{"speaker": "vendor", "voice": "vendor_fuchka_01", "text": GameData.VOICE_TEXTS["vendor_fuchka_01"]}])
		"fashion_house":
			GameState.add_clue("fashion_jacket"); GameState.add_item("jacket_receipt")
			ui.start_dialogue([{"speaker": "rafsan", "voice": "rafsan_fashion_01", "text": GameData.VOICE_TEXTS["rafsan_fashion_01"]}])
		"mama_sweets":
			GameState.add_clue("mama_ledger")
			ui.start_dialogue([{"speaker": "vendor", "voice": "vendor_mama_01", "text": GameData.VOICE_TEXTS["vendor_mama_01"]}])
		"jilapi":
			GameState.add_clue("jilapi_receipt"); GameState.add_item("jilapi_packet")
			ui.start_dialogue([{"speaker": "rafsan", "voice": "rafsan_jilapi_01", "text": GameData.VOICE_TEXTS["rafsan_jilapi_01"]}])
		"kebab":
			GameState.push_sms("Unknown (N)", "সাবধান! ৪০০ নম্বর গলির পর ৪০১ নম্বর গলিটাও আজ রাত ১০টায় জেগে উঠবে।")
			ui.start_dialogue([{"speaker": "majhi", "voice": "vendor_kebab_01", "text": GameData.VOICE_TEXTS["vendor_kebab_01"]}])
		"diary":
			GameState.add_clue("burned_diary")
			ui.start_dialogue([{"speaker": "rafsan", "voice": "rafsan_diary_01", "text": GameData.VOICE_TEXTS["rafsan_diary_01"]}])
		"ali":
			GameState.ali_spoken = true
			if GameState.darkroom_solved and not GameState.ali_key_given:
				AudioManager.play_sfx("glass")
				ui.start_dialogue([
					{"speaker": "rafsan", "voice": "rafsan_l4_ali", "text": GameData.VOICE_TEXTS["rafsan_l4_ali"]},
					{"speaker": "ali", "voice": "ali_l4_confess", "text": GameData.VOICE_TEXTS["ali_l4_confess"], "on_enter": func(): GameState.ali_key_given = true; GameState.ali_trust = 100; GameState.add_item("switch_key")},
				])
				return
			AudioManager.play_sfx("clink")
			var ch := []
			if GameState.deductions.has("ded_ali_innocent"):
				ch.append({"tag": "সত্য", "label": "[Deduction] ইমরানের রিপোর্ট বাঁচাতেই দৌড়েছিলেন!", "effect": func(): GameState.ali_trust = 100; GameState.ali_key_given = true; GameState.add_item("switch_key"), "next": [{"speaker": "ali", "voice": "ali_l4_confess", "text": GameData.VOICE_TEXTS["ali_l4_confess"]}]})
			if GameState.deductions.has("ded_imran_medicine"):
				ch.append({"tag": "গভীর সত্য", "label": "[Deduction] গোডাউনের নকল ওষুধ খেয়েই ইমরান অসুস্থ হয়েছিল!", "effect": func(): GameState.ali_trust = 100; GameState.ali_key_given = true; GameState.add_item("switch_key"); GameState.add_clue("burned_diary"), "next": [{"speaker": "ali", "voice": "ali_ded_imran", "text": GameData.VOICE_TEXTS["ali_ded_imran"]}]})
			ch.append({"tag": "আস্থা", "label": "গ্যাস সিলিন্ডারটা ঠিক আছে তো চাচা?", "effect": func(): GameState.ali_trust = mini(100, GameState.ali_trust + 10); GameState.add_item("pharmacy_note"), "next": [{"speaker": "ali", "voice": "ali_l2_gas", "text": GameData.VOICE_TEXTS["ali_l2_gas"]}]})
			ch.append({"tag": "টাইম-লুপ", "label": "ঠিক ১০:৪৪-এ গলির সব লাইট নিভে যাবে।", "effect": func(): GameState.ali_trust = mini(100, GameState.ali_trust + 18); GameState.add_item("pharmacy_note"); GameState.advance_loop_if_needed(2), "next": [{"speaker": "ali", "voice": "ali_l2_shock", "text": GameData.VOICE_TEXTS["ali_l2_shock"]}]})
			ch.append({"tag": "পাজল ১", "label": "আলী চাচার রেডিওটা পরীক্ষা করো", "effect": func(): ui.open_radio_puzzle()})
			ui.start_dialogue([{"speaker": "ali", "voice": "ali_l1_01", "text": GameData.VOICE_TEXTS["ali_l1_01"], "choices": ch}])
		"jabbar":
			var ch := []
			if GameState.deductions.has("ded_jabbar_witness"):
				ch.append({"tag": "Alliance", "label": "[Deduction] সোহেল তোকেও ফাঁসাবে—সাক্ষী হ!", "effect": func(): GameState.jabbar_ally = true; GameState.jabbar_suspicion = 10; GameState.add_item("brass_keys"), "next": [{"speaker": "jabbar", "voice": "jabbar_l4_flip", "text": GameData.VOICE_TEXTS["jabbar_l4_flip"]}]})
			ch.append({"tag": "QTE", "label": "পকেটের চাবির গোছাটা কার, জব্বার ভাই?", "effect": func(): ui.open_qte_modal()})
			ch.append({"tag": "Stealth Follow", "label": "দূর থেকে জব্বারকে অনুসরণ করো", "effect": func(): GameState.add_item("cigarette_sim"); GameState.add_clue("jabbar_sim_drop"); GameState.advance_loop_if_needed(2)})
			ch.append({"tag": "Protect Neela", "label": "নীলাকে মেইন রোডের বাইরে পাঠাও", "effect": func(): GameState.neela_protected = true; GameState.neela_trust = mini(100, GameState.neela_trust + 15); GameState.add_clue("secret_polaroid")})
			ui.start_dialogue([{"speaker": "jabbar", "voice": "jabbar_l4_standoff" if GameState.cctv_solved else "jabbar_l1_01", "text": GameData.VOICE_TEXTS["jabbar_l4_standoff" if GameState.cctv_solved else "jabbar_l1_01"], "choices": ch}])
		"neela":
			var ch := []
			if GameState.deductions.has("ded_double_explosion"):
				ch.append({"tag": "সত্য", "label": "[Deduction] ১০:১৫-তে আগুন, ১০:৪৪-এ দ্বিতীয় বিস্ফোরণ!", "effect": func(): GameState.neela_trust = 100; GameState.add_item("pocket_watch"); GameState.add_clue("neela_watch_clue"); GameState.advance_loop_if_needed(3), "next": [{"speaker": "neela", "voice": "neela_ded_blast", "text": GameData.VOICE_TEXTS["neela_ded_blast"]}]})
			ch.append({"tag": "Evidence", "label": "ভাঙা ক্যামেরা লেন্সটা দেখাও", "effect": func(): GameState.neela_trust = mini(100, GameState.neela_trust + 28); GameState.add_item("pocket_watch"); GameState.add_clue("neela_watch_clue"); GameState.advance_loop_if_needed(3), "next": [{"speaker": "neela", "voice": "neela_l3_lens", "text": GameData.VOICE_TEXTS["neela_l3_lens"]}]})
			ch.append({"tag": "Empathy", "label": "আমাকে মাফ কর নীলা।", "effect": func(): GameState.neela_trust = mini(100, GameState.neela_trust + 22); GameState.add_item("pocket_watch"); GameState.add_clue("neela_watch_clue")})
			ch.append({"tag": "Confront", "label": "ছায়া মানবটা কি তুই?", "next": [{"speaker": "neela", "voice": "neela_l3_angry", "text": GameData.VOICE_TEXTS["neela_l3_angry"]}]})
			ui.start_dialogue([{"speaker": "neela", "voice": "neela_l3_01" if GameState.loop >= 3 else "neela_l1_01", "text": GameData.VOICE_TEXTS["neela_l3_01" if GameState.loop >= 3 else "neela_l1_01"], "choices": ch}])
		"newspaper":
			GameState.add_clue("old_newspaper"); GameState.add_item("torn_newspaper")
			var miss := []
			if not GameState.darkroom_solved: miss.append("ডার্করুমের ৩টি ছবি")
			if not GameState.clues.has("jilapi_receipt"): miss.append("জিলাপি স্টলের ঠোঙার রসিদ")
			var ch := []
			if miss.is_empty():
				ch.append({"tag": "Press Ending", "label": "সব ছবি ও রসিদ সকালের প্রেসে ছাপাতে দাও!", "effect": func(): _finish_ending("press_expose")})
			else:
				ch.append({"tag": "লকড: Press", "label": "প্রেসে ছাপাতে আরও দরকার: " + " + ".join(miss), "locked": true, "lock_hint": "Press Ending আনলক করতে দরকার: " + ", ".join(miss)})
			ch.append({"tag": "Keep", "label": "পত্রিকাটা ব্যাগে রাখো"})
			ui.start_dialogue([{"speaker": "rafsan", "voice": "rafsan_news_clue", "text": GameData.VOICE_TEXTS["rafsan_news_clue"], "choices": ch}])
		"majhi":
			GameState.add_clue("majhi_testimony"); GameState.add_item("ghat_lantern")
			GameState.ali_trust = mini(100, GameState.ali_trust + 8)
			var miss := []
			if not GameState.clues.has("old_newspaper"): miss.append("চকবাজারের পুরোনো পত্রিকা")
			if GameState.neela_trust < 55: miss.append("নীলার আস্থা ৫৫% (এখন %s%%)" % GameData.to_bn(GameState.neela_trust))
			var has_ded := GameState.deductions.has("ded_river_smuggling")
			var ch := []
			if has_ded:
				ch.append({"tag": "Boat Escape", "label": "[Deduction] জিলাপি রসিদ ও মাঝির সাক্ষ্যে নৌকায় পালাও!", "effect": func(): _finish_ending("boat_escape")})
			elif miss.is_empty():
				ch.append({"tag": "Boat Ending", "label": "নীলাকে নিয়ে বুড়িগঙ্গার ওপারে পালিয়ে যাও!", "effect": func(): _finish_ending("boat_escape")})
			else:
				ch.append({"tag": "লকড: Boat", "label": "নৌকায় পালাতে আরও দরকার: " + " + ".join(miss) + " (অথবা জিলাপি+মাঝি ডিডাকশন)", "locked": true, "lock_hint": "Boat Ending-এর জন্য দরকার: " + " + ".join(miss)})
			ch.append({"tag": "Continue", "label": "সাক্ষ্য নিয়ে শহরে ফিরে যাও"})
			ui.start_dialogue([{"speaker": "majhi", "voice": "majhi_ghat_01", "text": GameData.VOICE_TEXTS["majhi_ghat_01"], "choices": ch}])
		"sohel":
			if not GameState.pharmacy_unlocked or not GameState.darkroom_solved or not GameState.cctv_solved:
				ui.show_toast("আগে ফার্মেসি, ডার্করুম ও কন্ট্রোল রুম শেষ করো!")
				return
			_open_final_confrontation()

func _open_final_confrontation() -> void:
	GameState.minutes = 43.0
	GameState.clock_paused = true
	AudioManager.play_sfx("thunder")
	var can_true := GameState.darkroom_solved and GameState.cctv_solved and GameState.ali_trust >= 60 and GameState.neela_trust >= 55
	var miss_s := []
	if not can_true: miss_s.append("আলী ৬০%+ ও নীলা ৫৫%+")
	if not GameState.clues.has("secret_polaroid"): miss_s.append("পোলারয়েড-৪০১")
	if not GameState.items.has("secret_sim"): miss_s.append("গোপন সিম")
	if not GameState.clues.has("fashion_jacket"): miss_s.append("জ্যাকেট বিল")
	if not GameState.clues.has("majhi_testimony"): miss_s.append("মাঝির সাক্ষ্য")
	var ch := []
	if GameState.deductions.has("ded_sohel_mastermind") or GameState.deductions.has("ded_twin_jacket") or GameState.deductions.has("ded_double_explosion"):
		ch.append({"tag": "True+ Ending", "label": "[Deduction] ডুপ্লিকেট জ্যাকেট ও ব্রেসলেট প্রমাণ ফাঁস করো!", "effect": func(): _finish_ending("true")})
	if can_true:
		ch.append({"tag": "True Ending", "label": "সব প্রমাণ লাইভ/পুলিশে পাঠাও", "effect": func(): _finish_ending("true")})
	else:
		ch.append({"tag": "লকড: True", "label": "True Ending-এর জন্য দরকার: আলী ৬০%+ ও নীলা ৫৫%+", "locked": true, "lock_hint": "আলী চাচা ও নীলার আস্থা বাড়াও।"})
	if miss_s.is_empty():
		ch.append({"tag": "Secret Ending", "label": "গোপন সিম ও পোলারয়েড-৪০১ ডিকোড করো", "effect": func(): _finish_ending("secret")})
	else:
		ch.append({"tag": "লকড: Secret", "label": "Secret Ending-এর জন্য দরকার: " + ", ".join(miss_s), "locked": true, "lock_hint": "সংগ্রহ করো: " + ", ".join(miss_s)})
	ch.append({"tag": "Anti-Hero Ending", "label": "সোহেলকে গোডাউনে তালা মারো", "effect": func(): _finish_ending("antihero")})
	ch.append({"tag": "Bad Ending", "label": "ভয়ে সোহেলের সাথে দরকষাকষি করো", "effect": func(): _finish_ending("bad")})
	ui.start_dialogue([
		{"speaker": "sohel", "voice": "sohel_l5_reveal", "text": GameData.VOICE_TEXTS["sohel_l5_reveal"]},
		{"speaker": "ali", "voice": "ali_l5_brave", "text": GameData.VOICE_TEXTS["ali_l5_brave"]},
		{"speaker": "neela", "voice": "neela_l5_brave", "text": GameData.VOICE_TEXTS["neela_l5_brave"], "choices": ch},
	])
