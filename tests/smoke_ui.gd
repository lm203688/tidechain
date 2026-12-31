extends SceneTree
## Headless full-flow UI smoke test for Compile Errors: The Tide Chain (Book 18).
## Run: godot --headless --path . --quit-after 300000 --script tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 100:
			print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "taps": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _buttons_ok(label: String) -> void:
	_ck(main.buttons.size() > 0, label + " has registered buttons")
	var w: float = main.size.x
	var h: float = main.size.y
	var ids: Array = main.buttons.keys()
	for id in ids:
		var r: Rect2 = main.buttons[id]
		_ck(r.size.y >= 43.95, "%s button %s height %.1f >= 44" % [label, str(id), r.size.y])
		_ck(r.size.x >= 43.95, "%s button %s width %.1f >= 44" % [label, str(id), r.size.x])
		_ck(r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= w + 0.5 and r.end.y <= h + 0.5,
			"%s button %s inside viewport %s: %s" % [label, str(id), str(main.size), str(r)])
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Rect2 = main.buttons[ids[i]]
			var b: Rect2 = main.buttons[ids[j]]
			_ck(not a.grow(-0.5).intersects(b.grow(-0.5)),
				"%s buttons %s and %s do not overlap" % [label, str(ids[i]), str(ids[j])])
	for hit in main.island_hits:
		var cr: Rect2 = hit["rect"]
		_ck(cr.size.x >= 43.95 and cr.size.y >= 43.95, "%s island %d >= 44 (%.1f x %.1f)" % [label, int(hit["idx"]), cr.size.x, cr.size.y])
		_ck(cr.position.x >= 0.0 and cr.end.x <= w and cr.position.y >= 0.0 and cr.end.y <= h, "%s island %d inside viewport %s" % [label, int(hit["idx"]), str(main.size)])
	for i in range(main.island_hits.size()):
		for j in range(i + 1, main.island_hits.size()):
			var ca: Rect2 = main.island_hits[i]["rect"]
			var cb: Rect2 = main.island_hits[j]["rect"]
			_ck(not ca.grow(-0.5).intersects(cb.grow(-0.5)), "%s islands %d and %d do not overlap" % [label, int(main.island_hits[i]["idx"]), int(main.island_hits[j]["idx"])])


func _tap_button(id: String) -> void:
	_ck(main.buttons.has(id), "button exists: " + id)
	if main.buttons.has(id):
		main._pointer_down((main.buttons[id] as Rect2).get_center())


func _tap_island(idx: int) -> void:
	for hit in main.island_hits:
		var h: Dictionary = hit
		if int(h["idx"]) == idx:
			var r: Rect2 = h["rect"]
			main._pointer_down(r.get_center())
			return
	_ck(false, "island hit exists: %d" % idx)


func _tap_empty_sea() -> void:
	var e: E = main.eng
	if e == null:
		_ck(false, "engine exists for sea tap")
		return
	for rr in range(e.rows):
		for cc in range(e.cols):
			var flat: int = rr * e.cols + cc
			if not e.islands.has(flat):
				var pos: Vector2 = main.board_origin + Vector2((float(cc) + 0.5) * main.board_cell, (float(rr) + 0.5) * main.board_cell)
				main._pointer_down(pos)
				return
	_ck(false, "empty sea cell exists")


func _clear_selection_pointer() -> void:
	_tap_empty_sea()


func _solve_pointer() -> void:
	var e: E = main.eng
	var sol: Array = e.solution_links.duplicate()
	var edges_copy: Array = e.edges.duplicate(true)
	for ei in range(edges_copy.size()):
		var mult: int = int(sol[ei])
		if mult <= 0:
			continue
		_clear_selection_pointer()
		var ed: Dictionary = edges_copy[ei]
		var a: int = int(ed["a"])
		var b: int = int(ed["b"])
		_tap_island(a)
		for k in range(mult):
			_tap_island(b)
	_ck(e.is_solved(), "engine solved after pointer walk")
	_ck(e.links == e.solution_links, "pointer solve matches stored solution")


func _find_overfull_edge(e: E) -> Array:
	for ei in range(e.edges.size()):
		if int(e.solution_links[ei]) != 0:
			continue
		var ed: Dictionary = e.edges[ei]
		var a: int = int(ed["a"])
		var b: int = int(ed["b"])
		if int(e.clues[a]) == 1 or int(e.clues[b]) == 1:
			return [ei, a, b]
	return []


func _find_cross_pair(e: E) -> Array:
	for i in range(e.edges.size()):
		var cross: Array = e.edges[i]["cross"]
		for j in cross:
			if int(j) != i:
				return [i, int(j)]
	return []


func _find_nonaligned(e: E, src: int) -> int:
	for v in range(e.n):
		if v != src and e.edge_between(src, v) < 0:
			return v
	return -1


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2027-01-01"

	_ck(main.font_display != null and main.font_bold != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.font_display.resource_path.ends_with("Lato-Black.ttf") and main.font_bold.resource_path.ends_with("Lato-Bold.ttf") and main.font_body.resource_path.ends_with("Lato-Regular.ttf") and main.font_mono.resource_path.ends_with("ShareTechMono-Regular.ttf"), "bundled OFL fonts active")
	_ck(main.levels.size() == 90 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.notes.size() == 8 and main.chapters.size() == 6, "notes and chapters loaded")
	_ck(str(main.COACH_RULE).length() <= 120, "coach rule <= 120 characters")
	print("viewport size: ", main.size)

	# First-run coach.
	_reset(false, false)
	main._go_coach()
	await _frames(2)
	_ck(main.screen == "coach", "coach screen shown")
	_buttons_ok("coach")
	_tap_button("coach_start")
	await _frames(3)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "coach opens first crossing")
	_ck(bool(main.progress["coach_seen"]), "coach seen flag saved")
	_ck(not main.solved and main.eng.taps == 0, "crossing 1 starts fresh")
	_buttons_ok("game crossing 1")
	_ck(main.island_hits.size() == main.eng.n, "crossing 1 exposes every island hit zone")
	_ck(main.board_cell >= 44.0, "crossing 1 island cells >= 44 logical pixels")

	# Free selection, non-aligned move, deselect, empty-sea clear.
	_tap_island(0)
	await _frames(1)
	_ck(main.eng.selected == 0 and main.eng.taps == 0, "first tap selects a marker without charging a tap")
	_ck(main.message.begins_with("SELECT "), "first selection prompts for a linked marker")
	var nonal: int = _find_nonaligned(main.eng, 0)
	_ck(nonal >= 0, "found a non-aligned marker")
	if nonal >= 0:
		_tap_island(nonal)
		await _frames(1)
		_ck(main.eng.selected == nonal and main.eng.taps == 0, "non-aligned tap moves selection for free")
		_ck(main.message.begins_with("NOT IN LINE"), "non-aligned tap explains the line rule")
		_tap_island(nonal)
		await _frames(1)
		_ck(main.eng.selected == -1 and main.eng.taps == 0, "tapping the selected marker clears selection")
	_ck(main.eng.selected == -1, "no marker selected before sea test")
	_tap_island(0)
	await _frames(1)
	_clear_selection_pointer()
	await _frames(1)
	_ck(main.eng.selected == -1 and main.eng.taps == 0, "tapping empty sea clears selection for free")

	# First meaningful move within two taps: cycle one aligned edge 0->1->2->0, undo exact.
	var e0: E = main.eng
	var ed0: Dictionary = e0.edges[0]
	var sa: int = int(ed0["a"])
	var sb: int = int(ed0["b"])
	_tap_island(sa)
	_tap_island(sb)
	await _frames(1)
	_ck(int(main.eng.links[0]) == 1 and main.eng.taps == 1 and main.eng.selected == sa, "second tap adds one line and keeps the source selected")
	_tap_island(sb)
	await _frames(1)
	_ck(int(main.eng.links[0]) == 2 and main.eng.taps == 2, "third tap cycles the edge to a double line")
	_tap_island(sb)
	await _frames(1)
	_ck(int(main.eng.links[0]) == 0 and main.eng.taps == 3, "fourth tap cycles the edge back to empty")
	_tap_button("undo")
	await _frames(1)
	_ck(int(main.eng.links[0]) == 2 and main.eng.taps == 2 and main.eng.selected == sa, "undo restores the double line, taps and selection")
	_tap_button("restart")
	await _frames(1)
	_ck(main.eng.taps == 0 and main.eng.active_edge_count() == 0, "restart clears the board")
	_tap_button("undo")
	await _frames(1)
	_ck(main.message == "NOTHING TO UNDO." and main.eng.taps == 0, "empty undo refuses cleanly")

	# Overfull warning and lift recovery.
	_tap_button("restart")
	await _frames(1)
	var of_edge: Array = _find_overfull_edge(main.eng)
	_ck(of_edge.size() == 3, "found a wrong edge touching a clue-1 island")
	if of_edge.size() == 3:
		var oi: int = int(of_edge[0])
		var oa: int = int(of_edge[1])
		var ob: int = int(of_edge[2])
		_tap_island(oa)
		_tap_island(ob)
		_tap_island(ob)
		await _frames(1)
		_ck(int(main.eng.links[oi]) == 2 and main.eng.overfull_islands().size() >= 1, "two lines on the edge overfill the island")
		_ck(main.message.contains("OVERFULL") and main.message_kind == "warn", "overfull message shown")
		_ck(not main.failed and not main.solved, "overfull board remains editable")
		_buttons_ok("overfull state")
		_tap_island(ob)
		await _frames(1)
		_ck(int(main.eng.links[oi]) == 0 and main.eng.overfull_islands().is_empty(), "cycling to empty clears the overfull warning")
		_ck(main.eng.taps == 3, "lift costs the third cycle tap")
		_tap_button("restart")
		await _frames(1)

	# Hint precedence: extra line first, free, and points at that edge.
	_tap_button("hint")
	await _frames(1)
	_ck(main.hint_edge >= 0 and main.hint_edge < main.eng.edges.size(), "hint highlights an edge")
	_ck(main.message.begins_with("ROW "), "hint names a row and column")
	_ck(main.eng.taps == 0, "hint never changes taps or state")
	if of_edge.size() == 3:
		var oi2: int = int(of_edge[0])
		var oa2: int = int(of_edge[1])
		var ob2: int = int(of_edge[2])
		_clear_selection_pointer()
		_tap_island(oa2)
		_tap_island(ob2)
		await _frames(1)
		var taps_before_hint: int = main.eng.taps
		_tap_button("hint")
		await _frames(1)
		_ck(main.hint_edge == oi2, "hint prefers lifting an extra line")
		_ck(main.message.contains("LIFT THE LINE"), "extra-line hint says to lift")
		_ck(main.eng.taps == taps_before_hint and int(main.eng.links[oi2]) == 1, "lift hint leaves the extra line and taps untouched")
		_tap_button("restart")
		await _frames(1)

	# Crossing refusal costs no tap and highlights the blocking edge.
	var cp: Array = _find_cross_pair(main.eng)
	_ck(cp.size() == 2, "found crossing pair on crossing 1")
	if cp.size() == 2:
		var ha: int = int(cp[0])
		var va: int = int(cp[1])
		var hd: Dictionary = main.eng.edges[ha]
		var vd: Dictionary = main.eng.edges[va]
		_tap_island(int(hd["a"]))
		_tap_island(int(hd["b"]))
		await _frames(1)
		_ck(int(main.eng.links[ha]) == 1 and main.eng.taps == 1, "blocking edge placed with one tap")
		_clear_selection_pointer()
		_tap_island(int(vd["a"]))
		_tap_island(int(vd["b"]))
		await _frames(1)
		_ck(int(main.eng.links[va]) == 0 and main.eng.taps == 1, "crossing refusal costs no tap")
		_ck(main.eng.last_blocked_edge == ha, "blocking edge is exposed for highlight")
		_ck(main.message.contains("LINES CROSS") and main.message_kind == "warn", "crossing warning shown")
		_buttons_ok("crossing refusal")
		_clear_selection_pointer()
		_tap_island(int(hd["a"]))
		_tap_island(int(hd["b"]))
		_tap_island(int(hd["b"]))
		await _frames(1)
		_ck(int(main.eng.links[ha]) == 0 and main.eng.taps == 3, "cycling the blocking edge empty clears the conflict")
		_ck(main.eng.last_blocked_edge == -1, "blocked highlight clears after lifting")
		_tap_button("restart")
		await _frames(1)

	# Exact-budget lock, undo rescue and restart.
	var budget: int = int(main.level["budget"])
	var b_a: int = int(main.eng.edges[0]["a"])
	var b_b: int = int(main.eng.edges[0]["b"])
	_tap_island(b_a)
	while main.eng.taps < budget and not main.failed:
		_tap_island(b_b)
	await _frames(2)
	_ck(main.eng.taps == budget, "taps reach the exact budget")
	_ck(main.failed and not main.solved, "spending the budget locks the board")
	_ck(main.message.begins_with("TAPS SPENT"), "budget lock message shown")
	_buttons_ok("budget locked")
	_tap_button("undo")
	await _frames(2)
	_ck(not main.failed and main.eng.taps == budget - 1, "undo rescues the board and restores prior taps")
	_tap_button("restart")
	await _frames(1)
	_ck(main.eng.taps == 0 and not main.failed and main.eng.active_edge_count() == 0, "restart clears the lock and board")

	# Solve crossing 1 by real pointer taps at par.
	main._start_level(0, true)
	await _frames(2)
	_solve_pointer()
	await _frames(3)
	_ck(main.solved, "crossing 1 solved by pointer taps")
	_ck(main.eng.taps == int(main.level["par"]), "crossing 1 clean at par")
	_ck(main.run_rating == E.TRUE_RATING, "crossing 1 TRUE CHAIN")
	_ck(main.eng.is_solved() and main.eng.connected(), "rule engine agrees the chain is complete")
	_ck(bool(main.progress["solved"].get("crossing_01", false)), "crossing 1 progress saved")
	_ck(main.progress["taps"].get("crossing_01", -1) == int(main.level["par"]), "best taps saved")
	_buttons_ok("crossing 1 solved")
	_ck(bool(main.progress["seen"].get("n01", false)), "crossing 1 opens press note 1")
	main._start_level(0, false)
	await _frames(2)
	_ck(main.solved and main.run_rating == E.TRUE_RATING, "reopening a solved crossing restores the solved overlay")
	_tap_button("replay")
	await _frames(2)
	_ck(main.screen == "game" and not main.solved and main.eng.taps == 0 and main.level_index == 0, "replay resets the current crossing")
	_solve_pointer()
	await _frames(2)
	_tap_button("next")
	await _frames(2)
	_ck(main.screen == "game" and main.level_index == 1 and not main.solved, "next advances to crossing 2")

	# Title, index, manual, press notes, detail and settings.
	main._go_title()
	await _frames(2)
	_buttons_ok("title")
	_tap_button("index")
	await _frames(2)
	_ck(main.screen == "index", "crossing index opens")
	_buttons_ok("index")
	_tap_button("ch:1")
	await _frames(2)
	_ck(main.chapter_view == 1, "chapter tab switches")
	_buttons_ok("index chapter 2")
	_tap_button("index_prev")
	await _frames(2)
	_ck(main.chapter_view == 0, "index prev works")
	_tap_button("index_next")
	await _frames(2)
	_ck(main.chapter_view == 1, "index next works")
	_tap_button("index_back")
	await _frames(2)
	_ck(main.screen == "title", "index back returns title")
	_tap_button("manual")
	await _frames(2)
	_ck(main.screen == "manual", "manual opens")
	_buttons_ok("manual")
	_tap_button("manual_back")
	await _frames(2)
	_ck(main.screen == "title", "manual back returns title")
	_tap_button("notes")
	await _frames(2)
	_ck(main.screen == "notes", "press notes open")
	_buttons_ok("notes page 1")
	_tap_button("note:1")
	await _frames(2)
	_ck(main.screen == "notes" and main.message.contains("SEALED"), "sealed note refuses open")
	_tap_button("note:0")
	await _frames(2)
	_ck(main.screen == "detail", "open note opens detail")
	_buttons_ok("note detail")
	_tap_button("detail_back")
	await _frames(2)
	_ck(main.screen == "notes", "detail back returns notes")
	_tap_button("notes_next")
	await _frames(2)
	_ck(main.notes_page == 1, "notes next page")
	_buttons_ok("notes page 2")
	_tap_button("notes_back")
	await _frames(2)
	_ck(main.screen == "title", "notes back returns title")
	_tap_button("settings")
	await _frames(2)
	_ck(main.screen == "settings", "settings open")
	_buttons_ok("settings")
	var old_sound: bool = main._sound_on()
	_tap_button("sound")
	await _frames(2)
	_ck(main._sound_on() != old_sound, "sound toggle flips")
	_tap_button("back_settings")
	await _frames(2)
	_ck(main.screen == "title", "settings back returns title")

	# Daily chain: today, solve, range fallback and end date.
	_tap_button("daily")
	await _frames(2)
	_ck(main.screen == "game" and main.is_daily, "daily chain opens")
	_buttons_ok("daily chain")
	_ck(main.daily_date == "2027-01-01", "daily uses today's date")
	_ck(main.island_hits.size() == main.eng.n, "daily exposes every island")
	_solve_pointer()
	await _frames(3)
	_ck(main.solved, "daily solved by pointer")
	_ck(str(main.progress["daily"].get("2027-01-01", "")) != "", "daily rating saved")
	_buttons_ok("daily solved")
	_tap_button("next")
	await _frames(2)
	_ck(main.screen == "title", "daily done returns title")
	main.today_override = "2030-01-01"
	main._start_daily(true)
	await _frames(2)
	_ck(main.daily_date == "2027-01-01", "out-of-range date falls back to first daily")
	main.today_override = "2028-01-01"
	main._start_daily(true)
	await _frames(2)
	_ck(main.daily_date == "2028-01-01", "end date daily is reachable")
	_ck(not main.eng.is_solved() and main.eng.n == int((main.daily_by_key["2028-01-01"]["islands"] as Array).size()), "end-date board loaded unsolved with its islands")
	main.today_override = "2027-01-01"
	main._go_title()
	await _frames(2)

	# Responsive geometry across three viewports.
	for sz in [Vector2i(360, 640), Vector2i(360, 780), Vector2i(480, 640)]:
		get_root().size = sz
		await _frames(3)
		main.today_override = "2027-01-01"
		main._go_coach()
		await _frames(2)
		_buttons_ok("layout %s screen coach" % str(sz))
		for idx in [0, 15, 45, 89]:
			main._start_level(idx, true)
			await _frames(2)
			_buttons_ok("layout %s crossing %d" % [str(sz), idx + 1])
			_ck(main.buttons.size() >= 4 and main.island_hits.size() == main.eng.n, "layout %s crossing %d exposes all controls" % [str(sz), idx + 1])
		for scr in ["title", "index", "notes", "settings", "manual"]:
			if scr == "title":
				main._go_title()
			elif scr == "index":
				main._go_index(0)
			elif scr == "notes":
				main._go_notes(0)
			elif scr == "settings":
				main._go_settings()
			else:
				main._go_manual("title")
			await _frames(2)
			_buttons_ok("layout %s screen %s" % [str(sz), scr])
		main._start_level(0, true)
		await _frames(2)
		_solve_pointer()
		await _frames(3)
		_ck(main.solved, "layout %s crossing 1 pointer solved" % str(sz))
		_buttons_ok("layout %s solved overlay" % str(sz))
		main._start_level(1, true)
		await _frames(2)
		main.failed = true
		await _frames(2)
		_buttons_ok("layout %s failed overlay" % str(sz))
	get_root().size = Vector2i(360, 640)
	await _frames(3)
	print("after resize: ", main.size)

	# Entire campaign: every crossing opens, lays out and is pointer-solvable at par.
	for idx in range(90):
		main._start_level(idx, true)
		await _frames(2)
		if idx in [0, 15, 30, 45, 60, 75, 89]:
			_buttons_ok("campaign layout %d" % (idx + 1))
		_solve_pointer()
		await _frames(1)
		_ck(main.solved, "campaign crossing %d solved by pointer" % (idx + 1))
		_ck(main.run_rating == E.TRUE_RATING, "campaign crossing %d clean at par" % (idx + 1))
		_ck(main.eng.taps == int(main.level["par"]), "campaign crossing %d taps equal par" % (idx + 1))
	_ck(main.progress["solved"].size() == 90, "all 90 campaign crossings recorded")
	var save_ok: bool = FileAccess.file_exists(main.SAVE_PATH)
	_ck(save_ok, "local save file exists")
	if save_ok:
		var sf: FileAccess = FileAccess.open(main.SAVE_PATH, FileAccess.READ)
		if sf != null:
			var parsed = JSON.parse_string(sf.get_as_text())
			_ck(typeof(parsed) == TYPE_DICTIONARY and int((parsed as Dictionary).get("solved", {}).size()) == 90, "local save contains all 90 solved crossings")

	# Erase progress requires a second tap within three seconds.
	main._go_title()
	await _frames(2)
	_tap_button("settings")
	await _frames(2)
	_tap_button("erase")
	await _frames(1)
	_ck(int(main.progress["solved"].size()) == 90 and main.reset_armed_t > 0.0, "first erase tap only arms")
	_tap_button("erase")
	await _frames(2)
	_ck(int(main.progress["solved"].size()) == 0 and int(main.progress["ratings"].size()) == 0 and int(main.progress["taps"].size()) == 0 and int(main.progress["daily"].size()) == 0 and int(main.progress["seen"].size()) == 0, "second erase tap clears progress")
	_ck(main.message == "PROGRESS ERASED.", "erase confirmation message")

	main.queue_free()
	await _frames(1)
	print("UI CHECKS: %d assertions, %d failures" % [checks, fails])
	if fails > 0:
		print("UI TEST FAIL")
		quit(1)
	else:
		print("UI TEST PASS")
		quit(0)
