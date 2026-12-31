extends SceneTree
## Deterministic screenshot driver for Compile Errors: The Tide Chain (Book 18).
## Run: TC_SHOT_DIR=shots TC_SHOT_TAG=std godot --path . --resolution 360x640 --script scripts/capture_shots.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""


func _initialize() -> void:
	out_dir = OS.get_environment("TC_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("TC_SHOT_TAG")
	if tag == "":
		tag = "std"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(file_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", file_name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _reset_progress(sound_on: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "taps": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _settle() -> void:
	main.tap_pulse_t = 0.0
	main.tap_pulse_island = -1
	main.solved_pulse_t = 0.0
	await _frames(2)


func _clear_selection() -> void:
	if main.eng != null and main.eng.selected >= 0:
		main._tap_sea()


func _edge_crosses(e: E, ei: int, other: int) -> bool:
	if int(ei) == int(other):
		return false
	var a: Array = e.edges[ei]["cross"]
	var b: Array = e.edges[other]["cross"]
	return a.has(other) or b.has(ei)


func _find_bad_clue_one(e: E) -> int:
	for ei in range(e.edges.size()):
		if int(e.solution_links[ei]) != 0:
			continue
		var ed: Dictionary = e.edges[ei]
		var a: int = int(ed["a"])
		var b: int = int(ed["b"])
		if int(e.clues[a]) == 1 or int(e.clues[b]) == 1:
			return ei
	return -1


func _place_solution_edge(ei: int, sol_val: int, ed: Dictionary) -> void:
	_clear_selection()
	var a: int = int(ed["a"])
	var b: int = int(ed["b"])
	main._tap_island(a)
	for k in range(sol_val):
		main._tap_island(b)


func _solve_pointer() -> void:
	var e: E = main.eng
	var sol: Array = e.solution_links.duplicate()
	var edges_copy: Array = e.edges.duplicate(true)
	for ei in range(edges_copy.size()):
		var mult: int = int(sol[ei])
		if mult <= 0:
			continue
		var ed: Dictionary = edges_copy[ei]
		_place_solution_edge(ei, mult, ed)


func _partial_plain(level_idx: int, edges_want: int, file_name: String) -> void:
	main._start_level(level_idx, true)
	await _frames(3)
	var e: E = main.eng
	var sol: Array = e.solution_links.duplicate()
	var edges_copy: Array = e.edges.duplicate(true)
	var placed: int = 0
	for ei in range(edges_copy.size()):
		if placed >= edges_want:
			break
		var mult: int = int(sol[ei])
		if mult <= 0:
			continue
		var ed: Dictionary = edges_copy[ei]
		_place_solution_edge(ei, mult, ed)
		placed += 1
	_clear_selection()
	main.message = "BRIDGES LAID.  TAPS %d." % main.eng.taps
	main.message_kind = "info"
	await _settle()
	await _shot(file_name)


func _partial_overfull(level_idx: int, file_name: String) -> void:
	main._start_level(level_idx, true)
	await _frames(3)
	var e: E = main.eng
	var bad: int = _find_bad_clue_one(e)
	if bad < 0:
		print("SHOT OVERFULL SKIP no bad clue-1 edge on level ", level_idx + 1)
		await _shot(file_name)
		return
	var sol: Array = e.solution_links.duplicate()
	var edges_copy: Array = e.edges.duplicate(true)
	var placed: int = 0
	for ei in range(edges_copy.size()):
		if placed >= 4:
			break
		var mult: int = int(sol[ei])
		if mult <= 0:
			continue
		if _edge_crosses(e, ei, bad):
			continue
		var ed: Dictionary = edges_copy[ei]
		_place_solution_edge(ei, mult, ed)
		placed += 1
	_clear_selection()
	var bad_data: Dictionary = e.edges[bad]
	main._tap_island(int(bad_data["a"]))
	main._tap_island(int(bad_data["b"]))
	main._tap_island(int(bad_data["b"]))
	main.message = main.eng.overfull_message()
	main.message_kind = "warn"
	if main.message == "":
		main.message = main.eng.status_message()
	print("SHOT OVERFULL ", tag, " bad_edge=", bad, " placed_solution=", placed, " taps=", main.eng.taps, " msg=", main.message)
	await _settle()
	await _shot(file_name)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2027-01-01"

	_reset_progress(false, true)
	for i in range(42):
		if i % 5 == 4:
			continue
		var key: String = "crossing_%02d" % (i + 1)
		main.progress["solved"][key] = true
		if i % 7 == 2:
			main.progress["ratings"][key] = E.STRAINED_RATING
		elif i % 3 == 1:
			main.progress["ratings"][key] = E.STEADY_RATING
		else:
			main.progress["ratings"][key] = E.TRUE_RATING
	for nid in ["n01", "n02", "n03", "n04", "n05"]:
		main.progress["seen"][nid] = true
	main.progress["daily"]["2027-01-01"] = E.TRUE_RATING
	main._go_title()
	main.clock_t = 0.85
	await _frames(3)
	await _shot("01_title.png")

	_reset_progress(false, false)
	main._go_coach()
	main.clock_t = 0.85
	await _frames(3)
	await _shot("02_coach.png")

	_reset_progress(false, true)
	main._start_level(0, true)
	await _frames(3)
	await _settle()
	await _shot("03_crossing_01_fresh.png")

	_reset_progress(false, true)
	await _partial_overfull(1, "04_crossing_02_mid.png")

	_reset_progress(false, true)
	main._start_level(1, true)
	await _frames(3)
	_solve_pointer()
	await _settle()
	await _shot("05_crossing_02_solved.png")

	_reset_progress(false, true)
	await _partial_plain(15, 6, "06_crossing_16_6x6.png")

	_reset_progress(false, true)
	await _partial_plain(45, 8, "07_crossing_46_7x7.png")

	_reset_progress(false, true)
	await _partial_plain(89, 10, "08_crossing_90_final.png")

	_reset_progress(false, true)
	for i in range(0, 76):
		if i % 4 == 3:
			continue
		var key2: String = "crossing_%02d" % (i + 1)
		main.progress["solved"][key2] = true
		if i % 7 == 2:
			main.progress["ratings"][key2] = E.STRAINED_RATING
		elif i % 3 == 1:
			main.progress["ratings"][key2] = E.STEADY_RATING
		else:
			main.progress["ratings"][key2] = E.TRUE_RATING
	main._go_index(4)
	await _frames(3)
	await _shot("09_crossing_index.png")

	_reset_progress(false, true)
	for nid2 in ["n01", "n02", "n03", "n04", "n05"]:
		main.progress["seen"][nid2] = true
	main._go_notes(0)
	await _frames(3)
	await _shot("10_notes_p1.png")

	main._go_detail(4)
	await _frames(3)
	await _shot("11_note_detail.png")

	_reset_progress(false, true)
	main._go_manual("title")
	await _frames(3)
	await _shot("12_manual.png")

	_reset_progress(false, true)
	main._start_daily(true)
	await _frames(3)
	await _shot("13_daily.png")

	_reset_progress(false, true)
	main._go_settings()
	await _frames(3)
	await _shot("14_settings.png")

	print("CAPTURE DONE ", tag)
	main.queue_free()
	await _frames(1)
	quit(0)
