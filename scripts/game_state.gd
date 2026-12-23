extends Node
# Persistent Game State & Time-Loop Logic (Godot 4.8 Port, v5.0)

signal state_changed
signal toast_requested(msg: String)

const SAVE_PATH := "user://lane400_godot_save.json"

var started := false
var ending_active := false
var clock_paused := false
var active_ending := "true"

var loop := 1
var act := 1
var minutes := 0.0
var ali_trust := 45
var neela_trust := 40
var jabbar_suspicion := 35

var clues: Array = ["sms_n"]
var deductions: Array = []
var items: Array = []
var messages: Array = []
var unread_sms := 1
var logs: Array = []
var unlocked_voices: Array = []
var discovered_endings: Array = []
var photo_paths: Array = []

var radio_solved := false
var pharmacy_unlocked := false
var darkroom_solved := false
var cctv_solved := false
var jabbar_ally := false
var ali_key_given := false
var neela_protected := false
var recovered_chat_unlocked := false
var ali_spoken := false

func _ready() -> void:
	reset_run(true)

func reset_run(preserve_trophies: bool = true) -> void:
	var keep_endings: Array = discovered_endings.duplicate() if preserve_trophies else []
	var keep_photos: Array = photo_paths.duplicate() if preserve_trophies else []
	loop = 1
	act = 1
	minutes = 0.0
	ali_trust = 45
	neela_trust = 40
	jabbar_suspicion = 35
	clues = ["sms_n"]
	deductions = []
	items = []
	messages = GameData.INITIAL_SMS.duplicate(true)
	unread_sms = 1
	logs = [{"loop": 1, "time": "১০:০০ PM", "text": "পুরান ঢাকার ৪০০ নম্বর গলিতে প্রবেশ।"}]
	unlocked_voices = []
	discovered_endings = keep_endings
	photo_paths = keep_photos
	radio_solved = false
	pharmacy_unlocked = false
	darkroom_solved = false
	cctv_solved = false
	jabbar_ally = false
	ali_key_given = false
	neela_protected = false
	recovered_chat_unlocked = false
	ali_spoken = false
	ending_active = false
	clock_paused = false
	emit_signal("state_changed")

func compute_act() -> int:
	if cctv_solved:
		return 4
	if pharmacy_unlocked:
		return 3
	if clues.has("fuchka_witness"):
		return 2
	return 1

func add_log(text: String) -> void:
	logs.append({"loop": loop, "time": GameData.format_clock(minutes), "text": text})
	save_game()

func add_clue(clue_id: String) -> void:
	if not clues.has(clue_id) and GameData.CLUES.has(clue_id):
		clues.append(clue_id)
		AudioManager.play_sfx("clue")
		emit_signal("toast_requested", "নতুন ক্লু: " + GameData.CLUES[clue_id]["title"])
		emit_signal("state_changed")
		save_game()

func add_item(item_id: String) -> void:
	if not items.has(item_id) and GameData.ITEMS.has(item_id):
		items.append(item_id)
		emit_signal("toast_requested", "সংগৃহীত: " + GameData.ITEMS[item_id]["name"])
		emit_signal("state_changed")
		save_game()

func push_sms(sender: String, text: String) -> void:
	messages.append({"sender": sender, "time": GameData.format_clock(minutes), "text": text})
	unread_sms += 1
	AudioManager.play_sfx("notify")
	emit_signal("toast_requested", "নতুন মেসেজ: " + sender)
	emit_signal("state_changed")
	save_game()

func unlock_voice(voice_id: String, speaker_name: String) -> void:
	for u in unlocked_voices:
		if u["id"] == voice_id:
			return
	var txt: String = GameData.VOICE_TEXTS.get(voice_id, "")
	if txt != "":
		unlocked_voices.append({"id": voice_id, "speaker": speaker_name, "text": txt})
		save_game()

func advance_loop_if_needed(target_loop: int) -> void:
	if loop < target_loop:
		loop = target_loop
		if loop >= 5:
			emit_signal("toast_requested", "শেষ লুপ (লুপ ৫)! ১০:৪৪-এর আগে গোডাউন, চকবাজার প্রেস বা বুড়িগঙ্গা ঘাটে সিদ্ধান্ত নাও!")
		else:
			emit_signal("toast_requested", "লুপ %s আনলক হয়েছে।" % GameData.to_bn(loop))
		save_game()
	if loop >= 3 and not recovered_chat_unlocked:
		recovered_chat_unlocked = true
		for m in GameData.RECOVERED_CHAT_L3:
			messages.append(m.duplicate(true))
		unread_sms += GameData.RECOVERED_CHAT_L3.size()
		emit_signal("toast_requested", "ফোনে ৩ বছর আগের (১৪ নভেম্বর, ২০২৩) চ্যাট হিস্ট্রি রিকভার হয়েছে!")
		add_log("ফোনে ১৪ নভেম্বর, ২০২৩-এর পুরোনো চ্যাট হিস্ট্রি রিকভার হয়েছে।")
		save_game()
	emit_signal("state_changed")

func get_active_objective() -> Dictionary:
	if not ali_spoken:
		return {"target_id": "ali", "label": "আলী চাচা", "text": "চা স্টলে আলী চাচার সাথে কথা বলো"}
	if not clues.has("fuchka_witness"):
		return {"target_id": "fuchka", "label": "রহিমের ফুচকা", "text": "ফুচকা স্টলে রাতের সাক্ষ্য নাও"}
	if not clues.has("fashion_jacket"):
		return {"target_id": "fashion_house", "label": "নিউ ফ্যাশন হাউস", "text": "নিউ ফ্যাশন হাউসে জ্যাকেট বিল খোঁজো"}
	if not pharmacy_unlocked:
		return {"target_id": "pharmacy", "label": "মায়া ফার্মেসি", "text": "রেডিওর মর্স কোড ডিকোড করে মায়া ফার্মেসি খোলো"}
	if not darkroom_solved:
		return {"target_id": "darkroom", "label": "ডার্করুম", "text": "তিনতলা বাড়িতে নীলার কথা শুনে ডার্করুম ছবি ডেভেলপ করো"}
	if not ali_key_given:
		return {"target_id": "ali", "label": "আলী চাচা", "text": "আলী চাচার কাছ থেকে মেইন সুইচ চাবি নাও"}
	if not cctv_solved:
		return {"target_id": "control_room", "label": "কন্ট্রোল রুম", "text": "ব্রেকার সুইচ ও সিসিটিভি ডিভিআর চালু করো"}
	return {"target_id": "sohel", "label": "সোহেল / ঘাট / প্রেস", "text": "শেষ সিদ্ধান্ত: গোডাউন (সোহেল), চকবাজার প্রেস, নাকি বুড়িগঙ্গা ঘাট!"}

func apply_loop_reset(target_loop: int = -1) -> Dictionary:
	loop = maxi(loop, target_loop) if target_loop > 0 else mini(5, loop + 1)
	minutes = 0.0
	jabbar_suspicion = maxi(25, jabbar_suspicion - 20)
	if not items.has("pocket_watch"):
		var kept := []
		for i in items:
			if i in ["pharmacy_note", "switch_key", "darkroom_prints", "secret_sim"]:
				kept.append(i)
		items = kept
		emit_signal("toast_requested", "সময় রিসেট হয়েছে—সাধারণ জিনিসপত্র হারিয়ে গেছে, কিন্তু সব ক্লু ও জ্ঞান মনে আছে!")
	add_log("টাইম-লুপ রিসেট! আবার রাত ১০:০০ PM।")
	save_game()
	emit_signal("state_changed")
	match loop:
		2:
			return {"voice": "rafsan_l2_wake", "text": "অসম্ভব! আমি তো এখনই মারা গেলাম! ঘড়িটা আবার ঠিক রাত ১০:০০ PM!"}
		3:
			return {"voice": "rafsan_l3_wake", "text": "এই মেয়েটা... আমি তো ওকে চিনি! কিন্তু ওর নাম ভুলে গেলাম কেমনে?"}
		4:
			return {"voice": "rafsan_l4_wake", "text": "আবার ১০:০০ PM... আলী চাচার ছেলে ইমরান, আসল ক্ষত সেখানেই।"}
		_:
			return {"voice": "rafsan_l5_wake", "text": "এটাই শেষ লুপ! সব সূত্র এখন আমার হাতে, ১০:৪৪-এর আগেই সোহেলের খেলা শেষ করতে হবে!"}

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> void:
	var data := {
		"loop": loop, "minutes": minutes, "ali_trust": ali_trust, "neela_trust": neela_trust,
		"jabbar_suspicion": jabbar_suspicion, "clues": clues, "deductions": deductions, "items": items,
		"messages": messages, "logs": logs, "unlocked_voices": unlocked_voices,
		"discovered_endings": discovered_endings, "photo_paths": photo_paths,
		"radio_solved": radio_solved, "pharmacy_unlocked": pharmacy_unlocked,
		"darkroom_solved": darkroom_solved, "cctv_solved": cctv_solved,
		"jabbar_ally": jabbar_ally, "ali_key_given": ali_key_given,
		"neela_protected": neela_protected, "recovered_chat_unlocked": recovered_chat_unlocked,
		"ali_spoken": ali_spoken,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	loop = int(parsed.get("loop", 1))
	minutes = float(parsed.get("minutes", 0.0))
	ali_trust = int(parsed.get("ali_trust", 45))
	neela_trust = int(parsed.get("neela_trust", 40))
	jabbar_suspicion = int(parsed.get("jabbar_suspicion", 35))
	clues = parsed.get("clues", ["sms_n"])
	deductions = parsed.get("deductions", [])
	items = parsed.get("items", [])
	messages = parsed.get("messages", GameData.INITIAL_SMS.duplicate(true))
	logs = parsed.get("logs", [])
	unlocked_voices = parsed.get("unlocked_voices", [])
	discovered_endings = parsed.get("discovered_endings", [])
	photo_paths = parsed.get("photo_paths", [])
	radio_solved = bool(parsed.get("radio_solved", false))
	pharmacy_unlocked = bool(parsed.get("pharmacy_unlocked", false))
	darkroom_solved = bool(parsed.get("darkroom_solved", false))
	cctv_solved = bool(parsed.get("cctv_solved", false))
	jabbar_ally = bool(parsed.get("jabbar_ally", false))
	ali_key_given = bool(parsed.get("ali_key_given", false))
	neela_protected = bool(parsed.get("neela_protected", false))
	recovered_chat_unlocked = bool(parsed.get("recovered_chat_unlocked", false))
	ali_spoken = bool(parsed.get("ali_spoken", false))
	emit_signal("state_changed")
	return true

func wipe_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	reset_run(false)
