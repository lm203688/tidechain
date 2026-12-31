extends Control
## Compile Errors: The Tide Chain (Book 18) - a calm Hashiwokakero bridge puzzle.
## All artwork is drawn in code and all audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://tide_chain_save.json"
const COACH_RULE := "Tap two linked markers to lay a bridge. Give each marker its number and join all markers."
const NOTE_CROSSINGS := [1, 12, 26, 40, 54, 68, 80, 90]
const ROMANS := ["I", "II", "III", "IV", "V", "VI"]

const BG := Color("122428")
const BG2 := Color("183136")
const PANEL := Color("1b3539")
const PANEL_HI := Color("24464a")
const LINE := Color("4e6f6b")
const BRASS := Color("d2a24c")
const BRASS_DK := Color("6b4f21")
const SAGE := Color("7fa596")
const SAGE_BRIGHT := Color("a8c9b8")
const CORAL := Color("e28169")
const PAPER := Color("e8dfc9")
const PAPER_HI := Color("f2ead8")
const INK := Color("1d2b2b")
const INK_SOFT := Color("405350")
const TEXT := Color("f2ead8")
const MUTED := Color("c3d0c4")
const DIM := Color("9fb3ad")
const SUCCESS := Color("a8c9b8")
const WARNING := Color("f0b6a3")

var data: Dictionary = {}
var notes: Array = []
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var eng: E = null
var solved := false
var failed := false
var run_rating := ""
var stored_rating := ""
var message := ""
var message_kind := "hint"
var hint_edge := -1
var notes_page := 0
var note_detail := -1
var manual_from := "title"
var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var island_hits: Array = []
var board_rect := Rect2()
var board_origin := Vector2.ZERO
var board_cell := 0.0
var tap_pulse_t := 0.0
var tap_pulse_island := -1
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var clock_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	if not bool(progress.get("coach_seen", false)):
		_go_coach()
	else:
		_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f: FileAccess = FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		notes = data.get("notes", [])
		chapters = data.get("chapters", [])
		levels = data.get("campaign", [])
		daily = data.get("daily", [])
		for d in daily:
			var dd: Dictionary = d
			daily_by_key[str(dd.get("date", ""))] = dd


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "taps", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	var std: Dictionary = st
	if typeof(std.get("sound")) != TYPE_BOOL:
		std["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0
	if typeof(progress.get("coach_seen")) != TYPE_BOOL:
		progress["coach_seen"] = false


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "TideTones"
	add_child(audio_player)
	streams["buoy"] = _make_wav([440.0, 523.25], 0.03, 0.12, "soft")
	streams["wood"] = _make_wav([233.08, 277.18], 0.055, 0.20, "reed")
	streams["knock"] = _make_wav([130.81, 110.0], 0.11, 0.22, "soft")
	streams["bell"] = _make_wav([293.66, 369.99, 440.0, 587.33, 739.99], 0.08, 0.22, "bell")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t: float = float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f: float = float(freqs[idx])
		var local: float = fmod(t, step) / step
		var env: float = (1.0 - local) * 0.8 + 0.06
		var s: float = sin(TAU * f * t)
		if timbre == "bell":
			s = s * 0.70 + sin(TAU * f * 2.0 * t) * 0.20 + sin(TAU * f * 3.0 * t) * 0.08
		elif timbre == "reed":
			s = s * 0.80 + sin(TAU * f * 2.0 * t) * 0.16
		else:
			s = s * 0.86 + sin(TAU * f * 2.0 * t) * 0.09
		var v: int = int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _pretty_date(t: String) -> String:
	if t.length() < 10:
		return t
	var months: Array = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s %s" % [t.substr(8, 2), months[mi], t.substr(0, 4)]


func _today_pretty() -> String:
	return _pretty_date(daily_date if is_daily and daily_date != "" else _today())


func _process(delta: float) -> void:
	clock_t += delta
	tap_pulse_t = maxf(0.0, tap_pulse_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


func _go_coach() -> void:
	screen = "coach"
	queue_redraw()


func _go_title() -> void:
	screen = "title"
	message = ""
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	message = ""
	queue_redraw()


func _go_index(chapter: int = -1) -> void:
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	else:
		var cur: int = clampi(int(level.get("chapter", level_index / 15)), 0, maxi(0, chapters.size() - 1))
		chapter_view = cur
	screen = "index"
	message = ""
	queue_redraw()


func _go_notes(page: int = 0) -> void:
	notes_page = clampi(page, 0, 1)
	screen = "notes"
	message = ""
	queue_redraw()


func _go_detail(idx: int) -> void:
	note_detail = idx
	screen = "detail"
	message = ""
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	message = ""
	queue_redraw()


func _first_unsolved() -> int:
	for i in range(levels.size()):
		var k: String = str(levels[i].get("id", "crossing_%02d" % (i + 1)))
		if not bool(progress["solved"].get(k, false)):
			return i
	return 0


func _open_first() -> void:
	progress["coach_seen"] = true
	_write_save()
	_start_level(_first_unsolved(), true)


func _clear_ui_state() -> void:
	hint_edge = -1
	tap_pulse_t = 0.0
	tap_pulse_island = -1
	solved_pulse_t = 0.0


func _set_fresh() -> void:
	eng = E.new(level)
	solved = false
	failed = false
	run_rating = ""
	message = ""
	message_kind = "hint"
	_clear_ui_state()


func _load_solved_view() -> void:
	eng = E.new(level)
	for e in range(eng.links.size()):
		eng.links[e] = int(eng.solution_links[e])
	var par_v: int = int(level.get("par", eng.par))
	if stored_rating == E.TRUE_RATING:
		eng.taps = par_v
	elif stored_rating == E.STEADY_RATING:
		eng.taps = par_v + 2
	elif stored_rating == E.STRAINED_RATING:
		eng.taps = par_v + 5
	else:
		eng.taps = par_v
	eng.locked = true
	eng.selected = -1
	eng.event_message = "CHAIN COMPLETE."
	solved = true
	failed = false
	run_rating = stored_rating
	message = ""
	_clear_ui_state()


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	daily_date = ""
	chapter_view = clampi(int(level.get("chapter", 0)), 0, maxi(0, chapters.size() - 1))
	_set_fresh()
	stored_rating = ""
	if not fresh:
		var key: String = str(level.get("id", "crossing_%02d" % (level_index + 1)))
		if bool(progress["solved"].get(key, false)):
			stored_rating = str(progress["ratings"].get(key, ""))
			_load_solved_view()
	if not solved:
		message = "LINK EVERY MARKER INTO ONE CHAIN."
		message_kind = "hint"
	progress["current"] = level_index
	_write_save()
	screen = "game"
	_play("buoy")
	queue_redraw()


func _start_daily(fresh: bool = false) -> void:
	var wanted: String = _today()
	if daily_by_key.has(wanted):
		daily_date = wanted
	elif daily.size() > 0:
		var d0: Dictionary = daily[0]
		daily_date = str(d0.get("date", "2027-01-01"))
	else:
		return
	var src: Dictionary = daily_by_key[daily_date]
	level = src.duplicate(true)
	level["name"] = "Daily Chain"
	level["chapter"] = 0
	is_daily = true
	level_index = -1
	stored_rating = ""
	_set_fresh()
	if not fresh and str(progress["daily"].get(daily_date, "")) != "":
		stored_rating = str(progress["daily"].get(daily_date, ""))
		_load_solved_view()
	if not solved:
		message = "TODAY'S CHAIN. LINK EVERY MARKER."
		message_kind = "hint"
	screen = "game"
	_play("buoy")
	queue_redraw()


func _message_kind_for(text: String, fallback: String = "info") -> String:
	if text.begins_with("TAPS SPENT") or text.contains("OVERFULL") or text.begins_with("LINES CROSS") or text.begins_with("NOT IN LINE") or text.begins_with("ALL MARKS MET"):
		return "warn"
	if text.begins_with("CHAIN COMPLETE"):
		return "success"
	if text == "SELECTION CLEARED." or text.begins_with("SELECT ") or text.begins_with("LAST MOVE UNDONE"):
		return "hint"
	return fallback


func _tap_island(v: int) -> void:
	if eng == null or solved:
		return
	var old_taps: int = eng.taps
	var ok: bool = eng.tap_island(v)
	tap_pulse_island = v
	tap_pulse_t = 0.28
	hint_edge = -1
	if eng.taps > old_taps:
		if eng.is_solved():
			_on_solved()
			return
		message = eng.status_message()
		if eng.locked:
			failed = true
			message = "TAPS SPENT. UNDO A TAP OR RESTART."
		message_kind = _message_kind_for(message, "info")
		if eng.last_blocked_edge >= 0 or message.contains("OVERFULL") or failed:
			_play("knock")
		else:
			_play("wood")
	else:
		message = eng.status_message()
		if eng.locked:
			failed = true
			message = "TAPS SPENT. UNDO A TAP OR RESTART."
		message_kind = _message_kind_for(message, "info")
		if eng.last_blocked_edge >= 0 or message.contains("OVERFULL") or failed:
			_play("knock")
		else:
			_play("buoy")
		if not ok and eng.last_blocked_edge < 0 and not failed:
			message = eng.status_message()
	queue_redraw()


func _tap_sea() -> void:
	if eng == null or solved or failed:
		return
	if eng.selected < 0:
		return
	eng.selected = -1
	eng.event_message = "SELECTION CLEARED."
	hint_edge = -1
	message = "SELECTION CLEARED."
	message_kind = "hint"
	_play("buoy")
	queue_redraw()


func _on_solved() -> void:
	solved = true
	failed = false
	hint_edge = -1
	eng.selected = -1
	var r: String = eng.rating()
	run_rating = r
	if is_daily:
		var old_d: String = str(progress["daily"].get(daily_date, ""))
		if _rating_rank(r) >= _rating_rank(old_d):
			progress["daily"][daily_date] = r
			stored_rating = r
		else:
			stored_rating = old_d
	else:
		var key: String = str(level.get("id", "crossing_%02d" % (level_index + 1)))
		progress["solved"][key] = true
		var old: String = str(progress["ratings"].get(key, ""))
		if _rating_rank(r) >= _rating_rank(old):
			progress["ratings"][key] = r
			stored_rating = r
		else:
			stored_rating = old
		var oldt: int = int(progress["taps"].get(key, 99999))
		if eng.taps < oldt:
			progress["taps"][key] = eng.taps
		var lid: String = str(level.get("note", ""))
		if lid != "":
			progress["seen"][lid] = true
	_write_save()
	message = "CHAIN COMPLETE."
	message_kind = "success"
	solved_pulse_t = 0.9
	_play("bell")
	queue_redraw()


func _rating_rank(r: String) -> int:
	if r == E.TRUE_RATING:
		return 3
	if r == E.STEADY_RATING:
		return 2
	if r == E.STRAINED_RATING:
		return 1
	if r == E.TORN_RATING:
		return 0
	return -1


func _undo() -> void:
	if eng == null or solved:
		return
	if not eng.undo():
		message = "NOTHING TO UNDO."
		message_kind = "hint"
		_play("knock")
		queue_redraw()
		return
	failed = eng.locked
	hint_edge = -1
	run_rating = ""
	tap_pulse_t = 0.0
	tap_pulse_island = -1
	message = eng.status_message()
	message_kind = _message_kind_for(message, "hint")
	_play("buoy")
	queue_redraw()


func _restart() -> void:
	if eng == null or solved:
		return
	eng.restart()
	failed = false
	run_rating = ""
	hint_edge = -1
	message = "FRESH CHART. TAPS 0."
	message_kind = "hint"
	_play("buoy")
	queue_redraw()


func _hint_edge_calc() -> int:
	if eng == null:
		return -1
	for e in range(eng.edges.size()):
		if int(eng.links[e]) > int(eng.solution_links[e]):
			return e
	for e in range(eng.edges.size()):
		if int(eng.links[e]) < int(eng.solution_links[e]):
			return e
	return -1


func _hint() -> void:
	if eng == null or solved or failed:
		return
	hint_edge = _hint_edge_calc()
	message = eng.hint()
	message_kind = "hint"
	_play("buoy")
	queue_redraw()


func _on_button(id: String) -> void:
	if id == "coach_start" or id == "begin" or id == "manual_start":
		_open_first()
	elif id == "daily":
		_start_daily()
	elif id == "index" or id == "to_index" or id == "pages":
		_go_index()
	elif id == "notes":
		_go_notes(0)
	elif id == "manual":
		_go_manual("title")
	elif id == "manual_game":
		_go_manual("game")
	elif id == "manual_back":
		if manual_from == "game" and not level.is_empty():
			screen = "game"
		else:
			_go_title()
	elif id == "settings":
		_go_settings()
	elif id == "ch_prev" or id == "index_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("buoy")
	elif id == "ch_next" or id == "index_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("buoy")
	elif id.begins_with("ch:"):
		chapter_view = clampi(int(id.substr(3)), 0, chapters.size() - 1)
		_play("buoy")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id.begins_with("island:"):
		_tap_island(int(id.substr(7)))
	elif id == "undo":
		_undo()
	elif id == "restart":
		_restart()
	elif id == "hint":
		_hint()
	elif id == "replay":
		if is_daily:
			_start_daily(true)
		else:
			_start_level(level_index, true)
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_index()
	elif id == "notes_prev":
		notes_page = clampi(notes_page - 1, 0, 1)
		_play("buoy")
	elif id == "notes_next":
		notes_page = clampi(notes_page + 1, 0, 1)
		_play("buoy")
	elif id == "notes_back":
		_go_title()
	elif id.begins_with("note:"):
		var ni: int = int(id.substr(5))
		if ni >= 0 and ni < notes.size():
			var nd: Dictionary = notes[ni]
			var lid: String = str(nd.get("id", ""))
			if bool(progress["seen"].get(lid, false)):
				_go_detail(ni)
			else:
				var fl: int = int(NOTE_CROSSINGS[clampi(ni, 0, NOTE_CROSSINGS.size() - 1)])
				message = "SEALED. RESTORE CROSSING %02d TO OPEN." % fl
				message_kind = "warn"
				_play("knock")
	elif id == "detail_back" or id == "detail_pages":
		_go_notes(notes_page)
	elif id == "back_title" or id == "back_settings" or id == "index_back":
		_go_title()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		_play("buoy")
	elif id == "erase":
		if reset_armed_t > 0.0:
			var keep_sound: bool = _sound_on()
			progress = {"solved": {}, "ratings": {}, "taps": {}, "daily": {}, "seen": {}, "settings": {"sound": keep_sound}, "current": 0, "coach_seen": true}
			_write_save()
			reset_armed_t = 0.0
			message = "PROGRESS ERASED."
			_play("buoy")
		else:
			reset_armed_t = 3.0
			message = "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS."
			_play("knock")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	for hitv in island_hits:
		var h: Dictionary = hitv
		var hr: Rect2 = h.get("rect", Rect2())
		if hr.has_point(pos):
			_on_button("island:%d" % int(h.get("idx", -1)))
			return
	if screen == "game" and not solved and not failed and board_rect.has_point(pos):
		_tap_sea()


func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 10) -> void:
	buttons[id] = rect
	var fill: Color = PANEL_HI
	var border: Color = LINE
	var fg: Color = TEXT
	if style == "primary":
		fill = SAGE
		border = PAPER_HI
		fg = INK
	elif style == "secondary":
		fill = PANEL_HI
		border = LINE
		fg = TEXT
	elif style == "ghost":
		fill = PANEL
		border = LINE
		fg = MUTED
	elif style == "danger":
		fill = BRASS_DK
		border = BRASS
		fg = PAPER_HI
	elif style == "tab":
		fill = PANEL
		border = LINE
		fg = MUTED
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.28), true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 1.2)
	if label != "":
		draw_string(font_mono, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	var y: float = 22.0
	while y < h:
		draw_line(Vector2(0, y), Vector2(w, y), Color(BG2, 0.85), 1.0)
		y += 34.0
	var x: float = 18.0
	while x < w:
		draw_circle(Vector2(x, 14.0), 1.2, Color(BRASS, 0.16))
		x += 42.0
	draw_circle(Vector2(w * 0.5, h * 0.40), minf(w, h) * 0.52, Color(SAGE, 0.055))
	draw_arc(Vector2(w * 0.5, h * 0.40), minf(w, h) * 0.46, 0.0, TAU, 64, Color(SAGE, 0.08), 1.2, true)


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var out: Array = []
	var words: PackedStringArray = text.split(" ")
	var line := ""
	for word in words:
		var trial: String = word if line == "" else line + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and line != "":
			out.append(line)
			line = word
		else:
			line = trial
	if line != "":
		out.append(line)
	return out


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	var y: float = pos.y
	for line in lines:
		draw_string(font, Vector2(pos.x, y), str(line), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
		y += line_h
	return y - pos.y


func _draw_header(w: float, title: String, sub: String = "", fsize: int = 21) -> void:
	draw_string(font_display, Vector2(0, 38.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, BRASS)
	if sub != "":
		draw_string(font_mono, Vector2(0, 56.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)


func _rating_short(r: String) -> String:
	if r == E.TRUE_RATING:
		return "T"
	if r == E.STEADY_RATING:
		return "S"
	if r == E.STRAINED_RATING:
		return "R"
	return ""


func _island_point(v: int, start_x: float, start_y: float, cell: float) -> Vector2:
	var flat: int = int(eng.islands[v])
	var r: int = flat / eng.cols
	var c: int = flat % eng.cols
	return Vector2(start_x + (float(c) + 0.5) * cell, start_y + (float(r) + 0.5) * cell)


func _draw_bridge_segment(pa: Vector2, pb: Vector2, mult: int, offset: float, core: float, outline: float, alpha: float = 1.0) -> void:
	var dir: Vector2 = pb - pa
	var n: Vector2 = Vector2(-dir.y, dir.x).normalized()
	var offs: Array = [0.0] if mult == 1 else [-offset, offset]
	for ov in offs:
		var o: float = float(ov)
		var a: Vector2 = pa + n * o
		var b: Vector2 = pb + n * o
		draw_line(a, b, Color(BRASS_DK, 0.95 * alpha), outline, true)
		draw_line(a, b, Color(BRASS, 0.98 * alpha), core, true)


func _draw_mini_chain(x: float, y: float, mw: float, mh: float, p: Dictionary, show_solution: bool) -> void:
	draw_rect(Rect2(x + 2.0, y + 3.0, mw, mh), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(x, y, mw, mh), PANEL, true)
	draw_rect(Rect2(x, y, mw, mh), BRASS, false, 1.2)
	var rows: int = int(p.get("rows", 2))
	var cols: int = int(p.get("cols", 2))
	var islands_arr: Array = p.get("islands", [])
	var clues_arr: Array = p.get("clues", [])
	var pad: float = 6.0
	var cell: float = minf((mw - pad * 2.0) / float(cols), (mh - pad * 2.0) / float(rows))
	var gx: float = x + (mw - cell * float(cols)) * 0.5
	var gy: float = y + (mh - cell * float(rows)) * 0.5
	for rr in range(rows):
		for cc in range(cols):
			draw_circle(Vector2(gx + (float(cc) + 0.5) * cell, gy + (float(rr) + 0.5) * cell), 1.0, Color(SAGE, 0.24))
	if show_solution:
		for item in p.get("solution", []):
			var it: Dictionary = item
			var a: int = int(it.get("a", 0))
			var b: int = int(it.get("b", 0))
			var mult: int = int(it.get("mult", 1))
			if a < 0 or b < 0 or a >= islands_arr.size() or b >= islands_arr.size():
				continue
			var fa: int = int(islands_arr[a])
			var fb: int = int(islands_arr[b])
			var pa: Vector2 = Vector2(gx + (float(fa % cols) + 0.5) * cell, gy + (float(fa / cols) + 0.5) * cell)
			var pb: Vector2 = Vector2(gx + (float(fb % cols) + 0.5) * cell, gy + (float(fb / cols) + 0.5) * cell)
			var dir: Vector2 = pb - pa
			var n: Vector2 = Vector2(-dir.y, dir.x).normalized()
			var offs: Array = [0.0] if mult == 1 else [-cell * 0.075, cell * 0.075]
			for ov in offs:
				var o: float = float(ov)
				draw_line(pa + n * o, pb + n * o, BRASS, maxf(1.8, cell * (0.10 if mult == 1 else 0.075)), true)
	for i in range(islands_arr.size()):
		var flat: int = int(islands_arr[i])
		var cx: float = gx + (float(flat % cols) + 0.5) * cell
		var cy: float = gy + (float(flat / cols) + 0.5) * cell
		var ir: float = maxf(3.4, cell * 0.30)
		draw_circle(Vector2(cx, cy), ir, PAPER_HI)
		draw_arc(Vector2(cx, cy), ir, 0.0, TAU, 24, BRASS, maxf(1.0, cell * 0.045), true)
		var fs: int = maxi(7, int(cell * 0.42))
		draw_string(font_bold, Vector2(cx - cell * 0.5, cy + float(fs) * 0.36), str(int(clues_arr[i])) if i < clues_arr.size() else "", HORIZONTAL_ALIGNMENT_CENTER, cell, fs, INK)


func _draw() -> void:
	buttons.clear()
	island_hits.clear()
	var w: float = size.x
	var h: float = size.y
	if screen == "coach":
		_draw_coach(w, h)
	elif screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "index":
		_draw_index(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "notes":
		_draw_notes_screen(w, h)
	elif screen == "detail":
		_draw_detail(w, h)
	elif screen == "settings":
		_draw_settings(w, h)


# ------------------------------------------------------------------ coach
func _draw_coach(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.26)
	var cw: float = minf(332.0, w - 28.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 42.0 + oy
	var ch: float = 520.0
	_panel(Rect2(cx, cy, cw, ch), PANEL, SAGE, 1.6)
	draw_rect(Rect2(cx + 7.0, cy + 7.0, cw - 14.0, ch - 14.0), Color(LINE, 0.9), false, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 30.0), "FIRST VISIT  /  SALTWAKE FERRY OFFICE", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, BRASS)
	draw_string(font_display, Vector2(cx, cy + 68.0), "LINK THE SEA MARKS.", HORIZONTAL_ALIGNMENT_CENTER, cw, 24, TEXT)
	draw_string(font_display, Vector2(cx, cy + 98.0), "ONE TIDE CHAIN.", HORIZONTAL_ALIGNMENT_CENTER, cw, 21, SAGE)
	var demo: Dictionary = {
		"rows": 2, "cols": 2, "islands": [0, 1, 2, 3], "clues": [2, 2, 2, 2],
		"solution": [
			{"a": 0, "b": 1, "mult": 1}, {"a": 1, "b": 3, "mult": 1},
			{"a": 2, "b": 3, "mult": 1}, {"a": 0, "b": 2, "mult": 1}
		]
	}
	_draw_mini_chain(cx + (cw - 148.0) * 0.5, cy + 122.0, 148.0, 108.0, demo, true)
	draw_string(font_mono, Vector2(cx, cy + 254.0), "A 2x2 RING: EVERY MARKER JOINS THE CHAIN", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, MUTED)
	_draw_wrapped(COACH_RULE, Vector2(cx + 22.0, cy + 292.0), font_body, 13, TEXT, cw - 44.0, 20.0)
	draw_string(font_body, Vector2(cx + 17.0, cy + 378.0), "Tap two markers in one row or column. Each bridge", HORIZONTAL_ALIGNMENT_CENTER, cw - 34.0, 9, MUTED)
	draw_string(font_body, Vector2(cx + 17.0, cy + 394.0), "counts toward both markers.", HORIZONTAL_ALIGNMENT_CENTER, cw - 34.0, 9, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 454.0), "UNDO ANY TAP.  NO TIMER.  NO GUESSING.", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, SAGE)
	_button("coach_start", Rect2((w - 272.0) * 0.5, cy + ch + 12.0, 272.0, 50.0), "OPEN THE FIRST CROSSING", "primary", 10)


# ------------------------------------------------------------------ title
func _draw_title_emblem(cx: float, cy: float, s: float) -> void:
	draw_circle(Vector2(cx, cy), 62.0 * s, Color(SAGE, 0.08))
	draw_circle(Vector2(cx, cy), 52.0 * s, Color(BRASS, 0.07))
	if levels.is_empty():
		return
	_draw_mini_chain(cx - 70.0 * s, cy - 62.0 * s, 140.0 * s, 124.0 * s, levels[0], true)


func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.30)
	var solved_n: int = progress["solved"].size()
	var seen_n: int = progress["seen"].size()
	draw_string(font_mono, Vector2(0, 27.0), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 8, BRASS)
	draw_string(font_display, Vector2(0, 94.0), "THE TIDE", HORIZONTAL_ALIGNMENT_CENTER, w, 46, TEXT)
	draw_string(font_display, Vector2(0, 142.0), "CHAIN", HORIZONTAL_ALIGNMENT_CENTER, w, 50, BRASS)
	draw_line(Vector2(w * 0.34, 155.0), Vector2(w * 0.66, 155.0), BRASS, 1.5)
	draw_circle(Vector2(w * 0.5, 155.0), 3.0, PAPER_HI)
	draw_string(font_mono, Vector2(0, 174.0), "AN ISLAND BRIDGE PUZZLE", HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	_draw_title_emblem(w * 0.5, 232.0 + oy, 0.86)
	var cw: float = minf(304.0, w - 40.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 298.0 + oy
	_panel(Rect2(cx, cy, cw, 48.0), PANEL, LINE, 1.0)
	draw_line(Vector2(cx + cw * 0.5, cy + 7.0), Vector2(cx + cw * 0.5, cy + 41.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 23.0), "CROSSINGS  %d / 90" % solved_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 9, SAGE)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 23.0), "NOTES  %d / 8" % seen_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 9, SAGE)
	draw_string(font_mono, Vector2(cx, cy + 38.0), "CROSSINGS BOUND", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 38.0), "PRESS NOTES OPENED", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	var bx: float = (w - 276.0) * 0.5
	var by: float = 356.0 + oy
	var done_today: bool = str(progress["daily"].get(_today(), "")) != ""
	_button("begin", Rect2(bx, by, 276.0, 50.0), "OPEN THE ESTUARY", "primary", 11)
	_button("daily", Rect2(bx, by + 58.0, 276.0, 48.0), "DAILY CHAIN" + ("  /  RESTORED" if done_today else ""), "secondary", 10)
	var hw: float = 124.0
	var gap: float = 12.0
	var rx: float = (w - (hw * 2.0 + gap)) * 0.5
	_button("index", Rect2(rx, by + 114.0, hw, 46.0), "CROSSING INDEX", "secondary", 9)
	_button("notes", Rect2(rx + hw + gap, by + 114.0, hw, 46.0), "PRESS NOTES", "secondary", 9)
	_button("manual", Rect2(rx, by + 168.0, hw, 46.0), "HOW TO PLAY", "secondary", 9)
	_button("settings", Rect2(rx + hw + gap, by + 168.0, hw, 46.0), "SETTINGS", "secondary", 9)
	draw_string(font_mono, Vector2(0, minf(h - 14.0, 598.0 + oy)), "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP", HORIZONTAL_ALIGNMENT_CENTER, w, 7, DIM)


# ------------------------------------------------------------------ manual
func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.25)
	_draw_header(w, "HOW TO PLAY THE TIDE CHAIN", "FIVE THINGS TO KNOW", 17)
	var cw: float = minf(328.0, w - 32.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 74.0 + oy
	var ch: float = 456.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), BRASS_DK, false, 1.4)
	draw_line(Vector2(cx + 34.0, cy + 10.0), Vector2(cx + 34.0, cy + ch - 10.0), Color(BRASS_DK, 0.65), 1.0)
	var tx: float = cx + 46.0
	var tw: float = cw - 62.0
	var y: float = cy + 26.0
	var items: Array = [
		["1  TAP TWO LINKED MARKERS", "Tap a marker, then tap another marker in its row or column with no marker between. A second visit cycles 0, 1, 2, 0."],
		["2  MATCH EVERY NUMBER", "A marker's number is the total bridge units touching it. A coral ring means too many lines; lift one."],
		["3  NO CROSSINGS, ONE CHAIN", "A new bridge may not cross an active link. Lift the crossing link first. When every number matches, join all groups."],
		["4  HINT AND TAPS", "HINT names a link to lift or add without touching the board. Par is the clean solution count; ten extra taps are allowed."],
		["5  RATINGS AND LIMITS", "True Chain meets par, Steady is within par + 6, Strained fits the budget. At the limit, UNDO or RESTART."],
	]
	for it in items:
		var pair: Array = it
		draw_string(font_mono, Vector2(tx, y), str(pair[0]), HORIZONTAL_ALIGNMENT_LEFT, tw, 9, BRASS_DK)
		y += 16.0
		var used: float = _draw_wrapped(str(pair[1]), Vector2(tx, y), font_body, 10, INK, tw, 13.2)
		y += used + 8.0
	draw_string(font_mono, Vector2(tx, cy + ch - 15.0), "ONE UNIQUE CHAIN PER CROSSING.  NO TIMER.", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("manual_back", Rect2(18.0, cy + ch + 12.0, 116.0, 46.0), "BACK", "secondary", 10)
	_button("manual_start", Rect2(w - 190.0, cy + ch + 12.0, 172.0, 46.0), "OPEN THE ESTUARY", "primary", 8)


# ------------------------------------------------------------------ index
func _draw_index(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.28)
	var solved_n: int = progress["solved"].size()
	_draw_header(w, "CROSSING INDEX", "%d OF 90 CROSSINGS BOUND  /  SIX CHAPTERS" % solved_n, 21)
	var gap: float = 7.0
	var tw: float = minf(104.0, (w - 24.0 - gap * 2.0) / 3.0)
	var total_w: float = tw * 3.0 + gap * 2.0
	var tx0: float = (w - total_w) * 0.5
	var ty0: float = 72.0 + oy
	for i in range(6):
		var col: int = i % 3
		var row: int = int(i / 3)
		var selected: bool = i == chapter_view
		var label: String = str(ROMANS[clampi(i, 0, ROMANS.size() - 1)])
		var st: String = "primary" if selected else "tab"
		_button("ch:%d" % i, Rect2(tx0 + float(col) * (tw + gap), ty0 + float(row) * 52.0, tw, 46.0), label, st, 11)
	var chd: Dictionary = chapters[clampi(chapter_view, 0, maxi(0, chapters.size() - 1))]
	var head_y: float = ty0 + 124.0
	draw_string(font_bold, Vector2(0, head_y), str(chd.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 18, SAGE)
	draw_string(font_mono, Vector2(0, head_y + 17.0), "%s  /  15 CROSSINGS" % str(ROMANS[clampi(chapter_view, 0, ROMANS.size() - 1)]), HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	var grid_top: float = head_y + 30.0
	var gw: float = minf(100.0, (w - 24.0 - 12.0) / 3.0)
	var gh: float = 44.0
	var gx0: float = (w - (gw * 3.0 + 12.0)) * 0.5
	for slot in range(15):
		var idx: int = chapter_view * 15 + slot
		if idx >= levels.size():
			continue
		var lv: Dictionary = levels[idx]
		var key: String = str(lv.get("id", "crossing_%02d" % (idx + 1)))
		var is_s: bool = bool(progress["solved"].get(key, false))
		var rating: String = str(progress["ratings"].get(key, ""))
		var style: String = "primary" if is_s else "secondary"
		var col2: int = slot % 3
		var row2: int = int(slot / 3)
		var x: float = gx0 + float(col2) * (gw + 6.0)
		var y2: float = grid_top + float(row2) * (gh + 6.0)
		_button("lvl:%d" % idx, Rect2(x, y2, gw, gh), "CROSSING %02d" % (slot + 1), style, 9)
		if is_s:
			var rs: String = _rating_short(rating)
			if rs != "":
				draw_circle(Vector2(x + gw - 13.0, y2 + 22.0), 7.0, INK)
				draw_string(font_mono, Vector2(x + gw - 20.0, y2 + 26.0), rs, HORIZONTAL_ALIGNMENT_CENTER, 14.0, 8, SAGE)
	var by: float = maxf(grid_top + 5.0 * 50.0 + 10.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("index_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9)
	_button("index_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9)
	_button("index_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9)


# ------------------------------------------------------------------ press notes
func _draw_notes_screen(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.28)
	var seen_n: int = progress["seen"].size()
	_draw_header(w, "PRESS NOTES", "%d OF 8 NOTES FILED  /  PAGE %d OF 2" % [seen_n, notes_page + 1], 21)
	var margin: float = 16.0
	var gap: float = 12.0
	var cw: float = (w - margin * 2.0 - gap) * 0.5
	var ch: float = 142.0
	var top: float = 80.0 + oy
	for k in range(4):
		var idx: int = notes_page * 4 + k
		if idx >= notes.size():
			continue
		var nd: Dictionary = notes[idx]
		var lid: String = str(nd.get("id", ""))
		var opened: bool = bool(progress["seen"].get(lid, false))
		var col: int = k % 2
		var row: int = int(k / 2)
		var x: float = margin + float(col) * (cw + gap)
		var y: float = top + float(row) * (ch + gap)
		_button("note:%d" % idx, Rect2(x, y, cw, ch), "", "secondary" if opened else "ghost", 10)
		draw_rect(Rect2(x, y, cw, ch), SAGE if opened else LINE, false, 1.0)
		var ecx: float = x + cw * 0.5
		var ecy: float = y + 42.0
		if opened:
			draw_circle(Vector2(ecx, ecy), 18.0, Color(SAGE, 0.12))
			draw_line(Vector2(ecx - 9.0, ecy + 8.0), Vector2(ecx + 8.0, ecy - 8.0), PAPER_HI, 3.0, true)
			draw_circle(Vector2(ecx - 9.0, ecy + 8.0), 2.4, PAPER_HI)
			draw_circle(Vector2(ecx + 8.0, ecy - 8.0), 2.4, PAPER_HI)
		else:
			draw_arc(Vector2(ecx, ecy + 3.0), 13.0, 0.0, TAU, 28, DIM, 1.4, true)
			draw_rect(Rect2(ecx - 9.0, ecy + 1.0, 18.0, 14.0), PANEL_HI, true)
			draw_rect(Rect2(ecx - 9.0, ecy + 1.0, 18.0, 14.0), DIM, false, 1.0)
			draw_arc(Vector2(ecx, ecy - 4.0), 6.0, PI, TAU, 16, DIM, 1.4, true)
		draw_string(font_mono, Vector2(x, y + 78.0), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, cw, 7, SAGE if opened else DIM)
		if opened:
			var lines: Array = _wrap_lines(str(nd.get("title", "")), font_bold, 11, cw - 18.0)
			for li in range(mini(2, lines.size())):
				draw_string(font_bold, Vector2(x, y + 98.0 + float(li) * 15.0), str(lines[li]), HORIZONTAL_ALIGNMENT_CENTER, cw, 11, TEXT)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, PAPER_HI)
		else:
			draw_string(font_bold, Vector2(x, y + 100.0), "SEALED", HORIZONTAL_ALIGNMENT_CENTER, cw, 12, MUTED)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "RESTORE CROSSING %02d" % int(NOTE_CROSSINGS[clampi(idx, 0, NOTE_CROSSINGS.size() - 1)]), HORIZONTAL_ALIGNMENT_CENTER, cw, 6, DIM)
	if message != "":
		draw_string(font_mono, Vector2(0, top + ch * 2.0 + gap + 24.0), message, HORIZONTAL_ALIGNMENT_CENTER, w, 7, BRASS)
	var by: float = maxf(top + ch * 2.0 + gap + 44.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("notes_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9)
	_button("notes_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9)
	_button("notes_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9)


func _draw_detail(w: float, h: float) -> void:
	_draw_bg(w, h)
	var nd: Dictionary = notes[clampi(note_detail, 0, notes.size() - 1)]
	var oy: float = maxf(0.0, (h - 640.0) * 0.22)
	draw_string(font_mono, Vector2(0, 24.0 + oy), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, w, 8, BRASS)
	draw_string(font_display, Vector2(0, 50.0 + oy), str(nd.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 20, SAGE)
	draw_line(Vector2(w * 0.36, 63.0 + oy), Vector2(w * 0.64, 63.0 + oy), SAGE, 1.2)
	var cw: float = minf(328.0, w - 32.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 78.0 + oy
	var ch: float = 446.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.34), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), BRASS_DK, false, 1.4)
	draw_line(Vector2(cx + 30.0, cy + 10.0), Vector2(cx + 30.0, cy + ch - 10.0), Color(BRASS_DK, 0.62), 1.0)
	var tx: float = cx + 44.0
	var tw: float = cw - 62.0
	var ty: float = cy + 30.0
	var paras: PackedStringArray = str(nd.get("body", "")).split("\n\n")
	for para in paras:
		if ty > cy + ch - 24.0:
			break
		ty += _draw_wrapped(str(para), Vector2(tx, ty), font_body, 11, INK, tw, 17.0)
		ty += 10.0
	draw_string(font_mono, Vector2(tx, cy + ch - 14.0), "THE TIDE CHAIN  /  PRESS NOTES", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("detail_back", Rect2(18.0, cy + ch + 12.0, 126.0, 46.0), "ALL NOTES", "secondary", 9)
	_button("detail_pages", Rect2(w - 144.0, cy + ch + 12.0, 126.0, 46.0), "RETURN TO NOTES", "primary", 8)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.30)
	_draw_header(w, "SETTINGS", "SALTWAKE KEEPS ITS OWN HOURS", 22)
	var cw: float = minf(316.0, w - 40.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 90.0 + oy
	_panel(Rect2(cx, cy, cw, 286.0), PANEL, LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 27.0), "TIDE CHAIN SOUND", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, BRASS)
	draw_string(font_body, Vector2(cx + 20.0, cy + 45.0), "Soft buoy ticks and wooden bridge taps, synthesized on device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("sound", Rect2(cx + 20.0, cy + 58.0, cw - 40.0, 48.0), "SOUND: " + ("ON" if _sound_on() else "OFF"), "secondary", 11)
	draw_line(Vector2(cx + 18.0, cy + 122.0), Vector2(cx + cw - 18.0, cy + 122.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 146.0), "PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, BRASS)
	draw_string(font_body, Vector2(cx + 20.0, cy + 164.0), "Crossings, ratings, daily chains and notes stay on this device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("erase", Rect2(cx + 20.0, cy + 178.0, cw - 40.0, 48.0), "ERASE PROGRESS", "danger", 10)
	if reset_armed_t > 0.0:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS.", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, PAPER_HI)
	else:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "OFFLINE  /  NO ACCOUNT  /  NO TRACKING", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 266.0), "NO ADS  /  NO IN-APP PURCHASES", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	_button("back_settings", Rect2((w - 170.0) * 0.5, cy + 310.0, 170.0, 46.0), "BACK TO TITLE", "primary", 9)


# ------------------------------------------------------------------ game board
func _draw_board(w: float, h: float, card_top: float, card_bottom: float, interactive: bool, dim: bool = false) -> void:
	var card_x: float = 2.0
	var card_w: float = w - 4.0
	var card_right: float = card_x + card_w
	board_rect = Rect2(card_x, card_top, card_w, card_bottom - card_top)
	draw_rect(Rect2(card_x + 3.0, card_top + 5.0, card_w, card_bottom - card_top), Color(0, 0, 0, 0.36), true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), PANEL, true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), BRASS, false, 1.5)
	draw_rect(Rect2(card_x + 4.0, card_top + 4.0, card_w - 8.0, card_bottom - card_top - 8.0), Color(LINE, 0.65), false, 1.0)
	var edges_total: int = eng.edges.size() if eng != null else 1
	var marks_n: int = eng.marks_met() if eng != null else 0
	var islands_n: int = eng.n if eng != null else 1
	var links_n: int = eng.active_edge_count() if eng != null else 0
	draw_string(font_mono, Vector2(card_x + 12.0, card_top + 22.0), "MARKS %02d/%02d   LINKS %02d/%02d" % [marks_n, islands_n, links_n, edges_total], HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.78, 8, SAGE)
	draw_string(font_mono, Vector2(card_right - 104.0, card_top + 22.0), "PAR %02d" % int(level.get("par", 0)), HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 8, TEXT)
	draw_line(Vector2(card_x + 10.0, card_top + 30.0), Vector2(card_right - 10.0, card_top + 30.0), Color(LINE, 0.8), 1.0)
	if eng == null:
		return
	var rows: int = eng.rows
	var cols: int = eng.cols
	var area_top: float = card_top + 40.0
	var area_bottom: float = card_bottom - 30.0
	var avail_h: float = maxf(10.0, area_bottom - area_top)
	var cell_w: float = (w - 8.0) / float(cols)
	var cell_h_lim: float = avail_h / float(rows)
	var cell: float = minf(54.0, minf(cell_w, cell_h_lim))
	var grid_w: float = float(cols) * cell
	var grid_h: float = float(rows) * cell
	var start_x: float = (w - grid_w) * 0.5
	var start_y: float = area_top + maxf(0.0, (avail_h - grid_h) * 0.45)
	board_origin = Vector2(start_x, start_y)
	board_cell = cell

	# Sea-chart lattice dots.
	for rr in range(rows):
		for cc in range(cols):
			draw_circle(Vector2(start_x + (float(cc) + 0.5) * cell, start_y + (float(rr) + 0.5) * cell), 1.15, Color(SAGE, 0.22))

	# Touch zones for every island.
	if interactive:
		for v in range(eng.n):
			var flat: int = int(eng.islands[v])
			var ir: int = flat / cols
			var ic: int = flat % cols
			island_hits.append({"idx": v, "rect": Rect2(start_x + float(ic) * cell, start_y + float(ir) * cell, cell, cell)})

	# Hint halo under the bridge bars.
	if interactive and hint_edge >= 0 and hint_edge < eng.edges.size():
		var he: Dictionary = eng.edges[hint_edge]
		var hpa: Vector2 = _island_point(int(he["a"]), start_x, start_y, cell)
		var hpb: Vector2 = _island_point(int(he["b"]), start_x, start_y, cell)
		var hpulse: float = 0.45 + 0.30 * sin(clock_t * 7.0)
		draw_line(hpa, hpb, Color(PAPER_HI, hpulse), maxf(7.0, cell * 0.18), true)

	# Bridges.
	var core_single: float = maxf(4.5, cell * 0.13)
	var core_double: float = maxf(3.2, cell * 0.075)
	var outline_w: float = maxf(1.0, cell * 0.032) * 2.0
	var dbl_offset: float = maxf(4.2, cell * 0.09)
	var blocker: int = eng.last_blocked_edge
	for e in range(eng.edges.size()):
		var mult: int = int(eng.links[e])
		if mult <= 0:
			continue
		var ed: Dictionary = eng.edges[e]
		var pa: Vector2 = _island_point(int(ed["a"]), start_x, start_y, cell)
		var pb: Vector2 = _island_point(int(ed["b"]), start_x, start_y, cell)
		var alpha: float = 1.0 if not dim else 0.68
		if mult == 1:
			_draw_bridge_segment(pa, pb, 1, 0.0, core_single, core_single + outline_w, alpha)
		else:
			_draw_bridge_segment(pa, pb, 2, dbl_offset, core_double, core_double + outline_w, alpha)
		if interactive and e == blocker:
			var mid: Vector2 = (pa + pb) * 0.5
			var cap1: Vector2 = pa.lerp(pb, 0.22)
			var cap2: Vector2 = pa.lerp(pb, 0.78)
			draw_circle(mid, maxf(3.0, cell * 0.085), CORAL)
			draw_circle(cap1, maxf(2.6, cell * 0.07), CORAL)
			draw_circle(cap2, maxf(2.6, cell * 0.07), CORAL)

	# Islands, numerals, selection rings, overfull rings.
	var over: Array = eng.overfull_islands()
	var ir_base: float = maxf(12.0, cell * 0.30)
	for v in range(eng.n):
		var p: Vector2 = _island_point(v, start_x, start_y, cell)
		var bad: bool = over.has(v)
		var fill_col: Color = PAPER_HI
		if dim:
			fill_col = Color(PAPER_HI, 0.72)
		draw_circle(p + Vector2(1.5, 2.5), ir_base, Color(0, 0, 0, 0.35))
		draw_circle(p, ir_base, fill_col)
		var rim_col: Color = CORAL if bad else BRASS
		if dim:
			rim_col = Color(rim_col, 0.72)
		draw_arc(p, ir_base, 0.0, TAU, 32, rim_col, maxf(2.0, cell * 0.045), true)
		if bad:
			draw_arc(p, ir_base + 3.0, 0.0, TAU, 32, Color(CORAL, 0.90), 1.8, true)
		if interactive and eng.selected >= 0:
			if eng.selected == v:
				draw_arc(p, ir_base + 3.0, 0.0, TAU, 32, BRASS, 2.2, true)
				draw_arc(p, ir_base + 6.2, 0.0, TAU, 32, Color(BRASS, 0.75), 1.4, true)
			elif eng.edge_between(eng.selected, v) >= 0:
				draw_arc(p, ir_base + 2.6, 0.0, TAU, 28, Color(SAGE_BRIGHT, 0.82), 1.6, true)
		var fs: int = maxi(10, int(cell * 0.38))
		var num_col: Color = CORAL if bad else INK
		if dim:
			num_col = Color(num_col, 0.72)
		draw_string(font_display, Vector2(p.x - cell * 0.5, p.y + float(fs) * 0.36), str(eng.clues[v]), HORIZONTAL_ALIGNMENT_CENTER, cell, fs, num_col)

	# Hint endpoint rings and tap pulse.
	if interactive and hint_edge >= 0 and hint_edge < eng.edges.size():
		var he2: Dictionary = eng.edges[hint_edge]
		var hp2: float = 0.55 + 0.35 * sin(clock_t * 7.0)
		for hv in [int(he2["a"]), int(he2["b"])]:
			var hp: Vector2 = _island_point(int(hv), start_x, start_y, cell)
			draw_arc(hp, ir_base + 5.0, 0.0, TAU, 28, Color(PAPER_HI, hp2), 2.0, true)
	if tap_pulse_island >= 0 and tap_pulse_t > 0.0:
		var tp: Vector2 = _island_point(tap_pulse_island, start_x, start_y, cell)
		draw_arc(tp, ir_base + 7.0, 0.0, TAU, 28, Color(PAPER_HI, tap_pulse_t / 0.28 * 0.75), 2.0, true)

	var leg_y: float = card_bottom - 18.0
	draw_line(Vector2(card_x + 10.0, leg_y - 8.0), Vector2(card_right - 10.0, leg_y - 8.0), Color(LINE, 0.65), 1.0)
	draw_string(font_mono, Vector2(card_x + 12.0, leg_y + 4.0), "TAP TWO LINKED MARKERS  /  TAP AGAIN TO CYCLE", HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.74, 6, MUTED)
	draw_string(font_mono, Vector2(card_right - 98.0, leg_y + 4.0), "1 LINE / 2 LINES", HORIZONTAL_ALIGNMENT_RIGHT, 86.0, 6, MUTED)


func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	var ctrl_y: float = h - 56.0
	var msg_y: float = ctrl_y - 34.0
	var card_top: float = 64.0
	var card_bottom: float = msg_y - 6.0
	if is_daily:
		_button("back_title", Rect2(12.0, 10.0, 82.0, 46.0), "TITLE", "secondary", 8)
		draw_string(font_mono, Vector2(100.0, 24.0), "DAILY CHAIN  /  %s" % _today_pretty(), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, BRASS)
		draw_string(font_bold, Vector2(100.0, 46.0), "TODAY'S CHAIN", HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 18, SAGE)
	else:
		_button("to_index", Rect2(12.0, 10.0, 82.0, 46.0), "INDEX", "secondary", 8)
		var ci: int = clampi(int(level.get("chapter", 0)), 0, ROMANS.size() - 1)
		draw_string(font_mono, Vector2(100.0, 24.0), "CHAPTER %s  /  CROSSING %02d / 90" % [str(ROMANS[ci]), level_index + 1], HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, BRASS)
		draw_string(font_bold, Vector2(100.0, 46.0), str(level.get("name", "Crossing")), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 17, SAGE)
	var interactive: bool = not solved and not failed
	_draw_board(w, h, card_top, card_bottom, interactive, failed)
	if message != "" and not solved and not failed:
		var mcol: Color = MUTED
		if message_kind == "warn":
			mcol = WARNING
		elif message_kind == "success":
			mcol = SUCCESS
		elif message_kind == "info":
			mcol = TEXT
		draw_string(font_mono, Vector2(12.0, msg_y + 19.0), message, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, 7, mcol)
	if solved:
		buttons.clear()
		island_hits.clear()
		var pw: float = minf(304.0, w - 32.0)
		var px: float = (w - pw) * 0.5
		var ph: float = minf(360.0, card_bottom - card_top - 20.0)
		var py: float = card_top + maxf(10.0, (card_bottom - card_top - ph) * 0.5)
		draw_rect(Rect2(px + 4.0, py + 6.0, pw, ph), Color(0, 0, 0, 0.44), true)
		draw_rect(Rect2(px, py, pw, ph), PANEL, true)
		draw_rect(Rect2(px, py, pw, ph), SAGE, false, 1.8)
		draw_rect(Rect2(px + 7.0, py + 7.0, pw - 14.0, ph - 14.0), Color(LINE, 0.95), false, 1.0)
		var scx: float = w * 0.5
		var scy: float = py + 60.0
		draw_circle(Vector2(scx, scy), 31.0, Color(SAGE, 0.13))
		draw_arc(Vector2(scx, scy), 32.0, 0.0, TAU, 40, SAGE, 1.8, true)
		draw_line(Vector2(scx - 15.0, scy + 14.0), Vector2(scx + 14.0, scy - 14.0), PAPER_HI, 4.4, true)
		draw_circle(Vector2(scx - 15.0, scy + 14.0), 3.2, PAPER_HI)
		draw_circle(Vector2(scx + 14.0, scy - 14.0), 3.2, PAPER_HI)
		draw_string(font_display, Vector2(px, py + 122.0), "CHAIN COMPLETE", HORIZONTAL_ALIGNMENT_CENTER, pw, 23, SAGE)
		draw_string(font_mono, Vector2(px, py + 145.0), "EVERY MARKER JOINS ONE NETWORK", HORIZONTAL_ALIGNMENT_CENTER, pw, 8, TEXT)
		draw_string(font_mono, Vector2(px, py + 172.0), run_rating, HORIZONTAL_ALIGNMENT_CENTER, pw, 11, SUCCESS if run_rating == E.TRUE_RATING else BRASS)
		draw_string(font_mono, Vector2(px, py + 194.0), "TAPS %d  /  PAR %d" % [eng.taps, int(level.get("par", 1))], HORIZONTAL_ALIGNMENT_CENTER, pw, 8, MUTED)
		draw_string(font_body, Vector2(px + 18.0, py + 220.0), "One unbroken chain now crosses the estuary.", HORIZONTAL_ALIGNMENT_CENTER, pw - 36.0, 9, MUTED)
		var by: float = py + ph - 64.0
		if is_daily:
			_button("next", Rect2(px + 22.0, by, 116.0, 46.0), "DONE", "primary", 10)
			_button("replay", Rect2(px + pw - 138.0, by, 116.0, 46.0), "AGAIN", "secondary", 10)
		else:
			_button("next", Rect2(px + 18.0, by, 82.0, 46.0), "NEXT", "primary", 9)
			_button("replay", Rect2(px + 109.0, by, 82.0, 46.0), "AGAIN", "secondary", 8)
			_button("pages", Rect2(px + 200.0, by, 82.0, 46.0), "INDEX", "secondary", 8)
		return
	if failed:
		buttons.clear()
		island_hits.clear()
		var fw: float = minf(300.0, w - 40.0)
		var fx: float = (w - fw) * 0.5
		var fh: float = 244.0
		var fy: float = card_top + maxf(30.0, (card_bottom - card_top - fh) * 0.5)
		draw_rect(Rect2(fx + 4.0, fy + 6.0, fw, fh), Color(0, 0, 0, 0.44), true)
		draw_rect(Rect2(fx, fy, fw, fh), PANEL, true)
		draw_rect(Rect2(fx, fy, fw, fh), BRASS, false, 1.8)
		draw_string(font_display, Vector2(fx, fy + 58.0), "TAPS SPENT", HORIZONTAL_ALIGNMENT_CENTER, fw, 26, SAGE)
		draw_string(font_mono, Vector2(fx, fy + 84.0), "THE CHANNEL WAITS FOR A CLEANER LINE", HORIZONTAL_ALIGNMENT_CENTER, fw, 8, MUTED)
		draw_string(font_body, Vector2(fx + 24.0, fy + 122.0), "UNDO restores the last bridge and exact taps, or RESTART clears the crossing.", HORIZONTAL_ALIGNMENT_CENTER, fw - 48.0, 10, TEXT)
		_button("undo", Rect2(fx + 20.0, fy + 170.0, 120.0, 46.0), "UNDO", "primary", 10)
		_button("restart", Rect2(fx + fw - 140.0, fy + 170.0, 120.0, 46.0), "RESTART", "secondary", 10)
		return
	var bw: float = minf(102.0, (w - 36.0 - 18.0) / 3.0)
	var bgap: float = 9.0
	var bx: float = (w - (bw * 3.0 + bgap * 2.0)) * 0.5
	_button("undo", Rect2(bx, ctrl_y, bw, 46.0), "UNDO", "secondary", 10)
	_button("hint", Rect2(bx + bw + bgap, ctrl_y, bw, 46.0), "HINT", "secondary", 10)
	_button("restart", Rect2(bx + (bw + bgap) * 2.0, ctrl_y, bw, 46.0), "RESTART", "secondary", 10)
