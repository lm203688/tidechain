extends SceneTree
## Rule regression for Compile Errors: The Tide Chain (Book 18).

var checks := 0
var failures := 0
var shown := 0


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		if shown < 30:
			shown += 1
			push_error("FAIL: " + msg)


func load_data() -> Dictionary:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	if f == null:
		push_error("cannot open levels.json")
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary


func solve_clean(eng, puzzle: Dictionary) -> void:
	if int(eng.selected) >= 0:
		eng.tap_island(int(eng.selected))
	for item in puzzle["solution"]:
		var a := int(item["a"])
		var b := int(item["b"])
		var mult := int(item["mult"])
		var e := int(eng.edge_between(a, b))
		ok(e >= 0, "solution edge exists")
		ok(int(eng.links[e]) == 0, "solution edge starts empty")
		var sel_before := int(eng.selected)
		ok(sel_before == -1, "selection cleared before edge")
		var taps_before := int(eng.taps)
		ok(eng.tap_island(a), "select source island")
		ok(int(eng.selected) == a, "source island selected")
		ok(int(eng.taps) == taps_before, "selection is free")
		for k in range(mult):
			var before := int(eng.taps)
			ok(eng.tap_island(b), "tap target adds line")
			ok(int(eng.links[e]) == k + 1, "edge multiplicity increments")
			ok(int(eng.taps) == before + 1, "line increment costs one tap")
			if not eng.is_solved():
				ok(int(eng.selected) == a, "source stays selected after link change")
			else:
				ok(int(eng.selected) == -1, "solved clears selection")
		if int(eng.selected) >= 0:
			ok(eng.tap_island(int(eng.selected)), "clear selection after edge")
			ok(int(eng.selected) == -1, "selection cleared")
			ok(int(eng.taps) == taps_before + mult, "clearing selection is free")


func test_dataset(data: Dictionary) -> void:
	var meta: Dictionary = data["meta"]
	ok("Tide Chain" in str(meta["title"]), "title")
	ok(int(meta["book"]) == 18, "book 18")
	ok(int(meta["campaign_count"]) == 90, "campaign count 90")
	ok(int(meta["daily_count"]) == 366, "daily count 366")
	ok(str(meta["daily_start"]) == "2027-01-01", "daily start")
	ok(str(meta["daily_end"]) == "2028-01-01", "daily end")
	ok((data["chapters"] as Array).size() == 6, "six chapters")
	ok((data["notes"] as Array).size() == 8, "eight notes")
	ok((data["campaign"] as Array).size() == 90, "campaign array size")
	ok((data["daily"] as Array).size() == 366, "daily array size")
	var titles: Array = meta["chapter_titles"]
	ok(titles.size() == 6, "chapter titles")
	for t in titles:
		ok(str(t).length() > 0, "chapter title nonempty")
	for i in range(1, 367):
		var dm: Dictionary = data["daily"][i - 1]
		ok(int(dm["day"]) == i, "daily day index")
		ok(str(dm["id"]) == "daily_" + str(dm["date"]), "daily id/date")


func test_puzzle(data: Dictionary, eng_script, label: String, is_campaign: bool) -> void:
	var eng = eng_script.new(data)
	ok(int(eng.rows) == int(data["rows"]), label + " rows")
	ok(int(eng.cols) == int(data["cols"]), label + " cols")
	ok(int(eng.n) == (data["islands"] as Array).size(), label + " island count")
	ok(int(eng.n) == (data["clues"] as Array).size(), label + " clue count")
	ok(int(eng.n) >= 4 and int(eng.n) <= 20, label + " island range")
	ok(int(eng.par) == int(data["par"]), label + " par")
	ok(int(eng.budget) == int(eng.par) + 10, label + " budget")
	ok(int(eng.solution_links.size()) == int(eng.edges.size()), label + " solution edge shape")
	var sol_units := 0
	var sol_edges := 0
	for i in range(eng.solution_links.size()):
		var s := int(eng.solution_links[i])
		ok(s >= 0 and s <= 2, label + " solution mult range")
		if s > 0:
			sol_edges += 1
			sol_units += s
	ok(sol_units == int(eng.par), label + " par equals solution units")
	ok(sol_edges >= 3, label + " solution has edges")
	# Solution edges never cross.
	for i in range(eng.edges.size()):
		if int(eng.solution_links[i]) > 0:
			for f in eng.edges[i]["cross"]:
				var fi := int(f)
				if fi > i:
					ok(int(eng.solution_links[fi]) == 0, label + " solution has no crossing")
	# Initial state.
	ok(not eng.is_solved(), label + " initial not solved")
	ok(int(eng.taps) == 0 and int(eng.bridge_units()) == 0, label + " initial zero")
	ok(int(eng.marks_met()) == 0, label + " initial no marks met")
	ok(int(eng.selected) == -1, label + " initial selection")
	ok(not bool(eng.locked), label + " initial unlocked")
	ok(int(eng.active_edge_count()) == 0, label + " initial active edges")
	ok(not eng.connected(), label + " initial disconnected")
	var first_hint := str(eng.hint())
	ok(first_hint.begins_with("ROW "), label + " initial hint coordinate")
	ok(first_hint.contains("ADD A LINE "), label + " initial hint adds a line")
	ok(int(eng.taps) == 0, label + " hint is free")
	ok(str(eng.overfull_message()) == "", label + " initial no overfull")
	# Clean solve at par.
	solve_clean(eng, data)
	ok(eng.is_solved(), label + " clean solved")
	ok(int(eng.taps) == int(eng.par), label + " exact par")
	ok(int(eng.marks_met()) == int(eng.n), label + " all marks met")
	ok(eng.all_marks_met(), label + " all marks boolean")
	ok(eng.connected(), label + " connected")
	ok(int(eng.bridge_units()) == int(eng.par), label + " bridge units par")
	ok(str(eng.rating()) == "TRUE CHAIN", label + " true rating")
	ok(str(eng.status_message()) == "CHAIN COMPLETE.", label + " solved status")
	ok(str(eng.hint()) == "CHAIN COMPLETE.", label + " solved hint")
	ok((eng.overfull_islands() as Array).is_empty(), label + " solved no overfull")
	ok((eng.history as Array).size() == int(eng.par), label + " history length par")
	# Tapping after solve is refused and changes nothing.
	var tb := int(eng.taps)
	ok(not eng.tap_island(0), label + " post-solve tap refused")
	ok(int(eng.taps) == tb, label + " post-solve taps unchanged")
	# Restart resets everything.
	eng.restart()
	ok(int(eng.taps) == 0 and int(eng.bridge_units()) == 0, label + " restart zero")
	ok(not eng.is_solved() and int(eng.selected) == -1 and not bool(eng.locked), label + " restart state")
	ok((eng.history as Array).is_empty(), label + " restart history")
	if is_campaign:
		ok(int(data["index"]) >= 1 and int(data["index"]) <= 90, label + " campaign index")
		ok(int(data["chapter"]) == (int(data["index"]) - 1) / 15, label + " chapter index")
	else:
		ok(str(data["id"]).begins_with("daily_"), label + " daily id prefix")


func test_synthetic(eng_script) -> void:
	# 2x2 ring: four islands, clues 2, single ring is unique.
	var ring := {
		"rows": 2, "cols": 2, "islands": [0, 1, 2, 3],
		"clues": [2, 2, 2, 2], "par": 4, "budget": 14,
		"solution": [
			{"a": 0, "b": 1, "mult": 1},
			{"a": 0, "b": 2, "mult": 1},
			{"a": 1, "b": 3, "mult": 1},
			{"a": 2, "b": 3, "mult": 1},
		],
	}
	var e = eng_script.new(ring)
	ok(int(e.n) == 4 and int(e.edges.size()) == 4, "ring shape")
	# Selection and free moves.
	var t0 := int(e.taps)
	ok(e.tap_island(0), "select 0")
	ok(int(e.selected) == 0 and int(e.taps) == t0, "selected free")
	ok(str(e.status_message()) == "SELECT A LINKED MARKER.", "select prompt")
	ok(e.tap_island(0), "tap selected clears")
	ok(int(e.selected) == -1 and int(e.taps) == t0, "clear free")
	ok(str(e.status_message()) == "SELECTION CLEARED.", "clear prompt")
	ok(not e.tap_island(99), "out of range rejected")
	ok(not e.undo(), "empty undo refused")
	# Wrong link hint precedence and double cycling.
	ok(e.tap_island(0) and e.tap_island(1), "ring add one")
	ok(int(e.edge_between(0, 1)) == 0 and int(e.links[0]) == 1, "ring edge 0 single")
	ok(int(e.taps) == 1, "ring one tap")
	ok(str(e.hint()) == "ROW 2 COL 1: ADD A LINE RIGHT.", "ring next hint")
	ok(e.tap_island(1), "same pair second line")
	ok(int(e.links[0]) == 2 and int(e.taps) == 2, "ring edge 0 double")
	ok(str(e.hint()) == "ROW 1 COL 1: LIFT THE LINES RIGHT." or str(e.hint()) == "ROW 1 COL 1: LIFT THE LINES DOWN.", "ring lift-double hint")
	ok(e.tap_island(1), "ring cycle double off")
	ok(int(e.links[0]) == 0 and int(e.taps) == 3, "ring edge cleared")
	# Undo exact restore.
	ok(e.undo(), "undo cycle")
	ok(int(e.links[0]) == 2 and int(e.taps) == 2 and int(e.selected) == 0, "undo restores double")
	ok(str(e.status_message()).contains("LAST MOVE UNDONE"), "undo message")
	e.restart()
	ok(int(e.taps) == 0 and int(e.bridge_units()) == 0 and (e.history as Array).is_empty(), "ring restart")
	# Overfull conflict and recovery on a small clues-1 board.
	var ov := {
		"rows": 2, "cols": 2, "islands": [0, 1, 2, 3],
		"clues": [1, 1, 1, 1], "par": 2, "budget": 12,
		"solution": [{"a": 0, "b": 1, "mult": 1}, {"a": 2, "b": 3, "mult": 1}],
	}
	var oe = eng_script.new(ov)
	ok(oe.tap_island(0) and oe.tap_island(1), "overfull single link")
	ok(oe.tap_island(1) and int(oe.links[0]) == 2, "overfull double link")
	ok((oe.overfull_islands() as Array).size() == 2, "overfull list count")
	ok(str(oe.status_message()) == "ROW 1 COL 1 OVERFULL. LIFT A LINE.", "overfull status")
	ok(str(oe.overfull_message()) == "ROW 1 COL 1 OVERFULL. LIFT A LINE.", "overfull message method")
	ok(oe.tap_island(1) and int(oe.links[0]) == 0, "overfull cycle clear")
	ok(str(oe.overfull_message()) == "", "overfull resolved")
	# Clean solve and ratings at extra tap counts.
	solve_clean(e, ring)
	ok(e.is_solved() and str(e.rating()) == "TRUE CHAIN", "ring true chain")
	# Steady boundary: waste 3 taps via a full cycle, then solve.
	e.restart()
	for _i in range(3):
		e.tap_island(0)
		e.tap_island(1)
		if int(e.selected) >= 0:
			e.tap_island(int(e.selected))
	ok(int(e.taps) == 3 and int(e.links[0]) == 0, "waste cycle three taps")
	solve_clean(e, ring)
	ok(e.is_solved() and int(e.taps) == 7 and str(e.rating()) == "STEADY CHAIN", "ring steady chain")
	# Strained boundary: waste 9 taps then solve at par+9.
	e.restart()
	for _i in range(9):
		e.tap_island(0)
		e.tap_island(1)
		if int(e.selected) >= 0:
			e.tap_island(int(e.selected))
	ok(int(e.taps) == 9 and int(e.links[0]) == 0, "waste nine taps")
	solve_clean(e, ring)
	ok(e.is_solved() and int(e.taps) == 13 and str(e.rating()) == "STRAINED CHAIN", "ring strained chain")
	# TORN defensive branch.
	e.taps = int(e.budget) + 1
	ok(str(e.rating()) == "TORN CHAIN", "defensive torn rating")
	# Budget lock and Undo rescue.
	e.restart()
	for i in range(12):
		e.tap_island(0)
		e.tap_island(1)
		if int(e.selected) >= 0:
			e.tap_island(int(e.selected))
	ok(int(e.taps) == 12 and int(e.links[0]) == 0, "pre-budget state")
	e.tap_island(0)
	ok(e.tap_island(1) and int(e.taps) == 13 and not bool(e.locked), "tap 13 unlocked")
	ok(e.tap_island(1) and int(e.taps) == 14 and bool(e.locked), "tap 14 locks")
	ok(str(e.status_message()) == "TAPS SPENT. UNDO A TAP OR RESTART.", "locked message")
	var tb := int(e.taps)
	ok(not e.tap_island(1), "locked tap refused")
	ok(int(e.taps) == tb and int(e.links[0]) == 2, "locked tap no change")
	ok(e.undo(), "undo budget tap")
	ok(int(e.taps) == 13 and int(e.links[0]) == 1 and not bool(e.locked), "undo unlocks")
	ok(str(e.status_message()).contains("LAST MOVE UNDONE"), "unlock undo message")
	e.restart()
	ok(int(e.taps) == 0 and not bool(e.locked), "restart unlocks")

	# 3-island L shape: nonaligned tap moves selection for free.
	var ell := {
		"rows": 3, "cols": 3, "islands": [0, 2, 5],
		"clues": [1, 2, 1], "par": 2, "budget": 12,
		"solution": [{"a": 0, "b": 1, "mult": 1}, {"a": 1, "b": 2, "mult": 1}],
	}
	var l = eng_script.new(ell)
	ok(l.tap_island(0), "ell select 0")
	ok(l.tap_island(2), "ell tap nonaligned")
	ok(int(l.taps) == 0 and int(l.selected) == 2, "nonaligned moves selection free")
	ok(str(l.status_message()) == "NOT IN LINE. SELECT A LINKED MARKER.", "nonaligned message")
	solve_clean(l, ell)
	ok(l.is_solved() and int(l.taps) == 2, "ell solved")

	# Crossing rejection: horizontal edge row 1 col 0-2 crosses vertical edge col 1 row 0-2.
	var cross_p := {
		"rows": 4, "cols": 4, "islands": [1, 4, 6, 9],
		"clues": [2, 2, 2, 2], "par": 4, "budget": 14,
		"solution": [{"a": 1, "b": 2, "mult": 2}, {"a": 0, "b": 3, "mult": 2}],
	}
	var c = eng_script.new(cross_p)
	var eh := int(c.edge_between(1, 2))
	var ev := int(c.edge_between(0, 3))
	ok(eh >= 0 and ev >= 0, "cross edges exist")
	ok(eh in c.edges[ev]["cross"], "cross relation recorded")
	ok(c.tap_island(1) and c.tap_island(2), "place horizontal edge")
	ok(int(c.links[eh]) == 1 and int(c.taps) == 1, "horizontal one line")
	ok(c.tap_island(0), "select vertical source")
	ok(not c.tap_island(3), "crossing rejected")
	ok(int(c.links[ev]) == 0, "crossing not placed")
	ok(int(c.taps) == 1, "rejected crossing costs no tap")
	ok(str(c.status_message()) == "LINES CROSS. LIFT THE CROSSING LINK.", "crossing message")
	ok(int(c.last_blocked_edge) == eh, "blocked edge recorded")
	c.restart()
	ok(c.tap_island(1) and c.tap_island(2), "cross rebuild horizontal")
	ok(c.tap_island(2) and int(c.links[eh]) == 2, "cross double horizontal")
	ok(c.tap_island(2) and int(c.links[eh]) == 0, "cross double removed")
	ok(c.tap_island(0) and c.tap_island(3), "vertical can now place")
	ok(int(c.links[ev]) == 1 and int(c.links[eh]) == 0, "vertical placed without crossing")
	ok(c.tap_island(3) and int(c.links[ev]) == 2, "vertical double placed")
	# Disconnected-but-marks-met guidance on 3-island line clues [1,2,1] wrong third? use two-pair puzzle.
	var split_p := {
		"rows": 2, "cols": 4, "islands": [0, 1, 4, 5],
		"clues": [1, 1, 1, 1], "par": 2, "budget": 12,
		"solution": [{"a": 0, "b": 1, "mult": 1}, {"a": 2, "b": 3, "mult": 1}],
	}
	var sp = eng_script.new(split_p)
	ok(sp.tap_island(0) and sp.tap_island(1), "split top pair")
	ok(sp.tap_island(0) and int(sp.selected) == -1, "split clear selection")
	ok(sp.tap_island(2) and sp.tap_island(3), "split bottom pair")
	ok(int(sp.marks_met()) == 4 and sp.all_marks_met(), "split all marks met")
	ok(not sp.connected() and not sp.is_solved(), "split disconnected unsolved")
	ok(str(sp.status_message()) == "ALL MARKS MET. LINK THE GROUPS.", "disconnected guidance")
	# Hint precedence: wrong extra line on ring.
	var h = eng_script.new(ring)
	h.tap_island(0)
	h.tap_island(1)
	h.tap_island(1)  # double on solution single -> wrong
	ok(str(h.hint()).begins_with("ROW 1 COL 1: LIFT THE LINES"), "hint lifts extra link first")
	h.undo()
	h.undo()
	ok(str(h.hint()).begins_with("ROW 1 COL 1: ADD A LINE"), "hint returns to add after undo")


func _init() -> void:
	var data := load_data()
	var eng_script = load("res://scripts/engine.gd")
	if data.is_empty() or eng_script == null:
		push_error("load failure")
		quit(1)
		return
	test_dataset(data)
	for pz in data["campaign"]:
		test_puzzle(pz, eng_script, str(pz["id"]), true)
	for pz in data["daily"]:
		test_puzzle(pz, eng_script, str(pz["id"]), false)
	test_synthetic(eng_script)
	print("RULE CHECKS: %d assertions, %d failures" % [checks, failures])
	if failures == 0:
		print("RULE TEST PASS")
		quit(0)
	else:
		quit(1)
