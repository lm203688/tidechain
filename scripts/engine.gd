extends RefCounted
## Pure rules for Compile Errors: The Tide Chain (Book 18).
## Puzzle family: Hashiwokakero. Islands sit on a lattice; consecutive islands
## in one row or column can be joined by 0, 1 or 2 bridge units. Every island
## needs exactly its clue number of bridge units and all islands must form one
## connected network without crossings.

const TRUE_RATING := "TRUE CHAIN"
const STEADY_RATING := "STEADY CHAIN"
const STRAINED_RATING := "STRAINED CHAIN"
const TORN_RATING := "TORN CHAIN"

var rows := 0
var cols := 0
var n := 0
var islands: Array = []
var clues: Array = []
var edges: Array = []
var incident: Array = []
var links: Array = []
var solution_links: Array = []
var taps := 0
var par := 0
var budget := 0
var locked := false
var history: Array = []
var selected := -1
var event_message := ""
var last_blocked_edge := -1


func _init(p: Dictionary = {}) -> void:
	if not p.is_empty():
		load_puzzle(p)


func _edge_key(a: int, b: int) -> int:
	if a > b:
		var t := a
		a = b
		b = t
	return a * 1000 + b


func load_puzzle(p: Dictionary) -> void:
	rows = int(p["rows"])
	cols = int(p["cols"])
	islands = []
	for x in p["islands"]:
		islands.append(int(x))
	n = islands.size()
	clues = []
	for x in p["clues"]:
		clues.append(int(x))
	par = int(p.get("par", 0))
	budget = int(p.get("budget", par + 10))
	_build_edges()
	links = []
	solution_links = []
	for i in range(edges.size()):
		links.append(0)
		solution_links.append(0)
	for item in p["solution"]:
		var a := int(item["a"])
		var b := int(item["b"])
		var e := _find_edge(a, b)
		if e >= 0:
			solution_links[e] = int(item["mult"])
	_reset_state()


func _build_edges() -> void:
	edges = []
	incident = []
	for i in range(n):
		incident.append([])
	# Horizontal consecutive islands in each row.
	for r in range(rows):
		var row_ids := []
		for i in range(n):
			if int(islands[i]) / cols == r:
				row_ids.append(i)
		for k in range(row_ids.size() - 1):
			_add_edge(int(row_ids[k]), int(row_ids[k + 1]))
	# Vertical consecutive islands in each column.
	for c in range(cols):
		var col_ids := []
		for i in range(n):
			if int(islands[i]) % cols == c:
				col_ids.append(i)
		for k in range(col_ids.size() - 1):
			_add_edge(int(col_ids[k]), int(col_ids[k + 1]))
	# Crossing relationships between horizontal and vertical spans.
	for i in range(edges.size()):
		var ei: Dictionary = edges[i]
		var a := int(ei["a"])
		var b := int(ei["b"])
		var ar := int(islands[a]) / cols
		var ac := int(islands[a]) % cols
		var br := int(islands[b]) / cols
		var bc := int(islands[b]) % cols
		var cross: Array = ei["cross"]
		if ar == br:
			var c1 := int(min(ac, bc))
			var c2 := int(max(ac, bc))
			for j in range(edges.size()):
				if i == j:
					continue
				var ej: Dictionary = edges[j]
				var u := int(ej["a"])
				var v := int(ej["b"])
				var ur := int(islands[u]) / cols
				var uc := int(islands[u]) % cols
				var vr := int(islands[v]) / cols
				var vc := int(islands[v]) % cols
				if uc != vc:
					continue
				var r1 := int(min(ur, vr))
				var r2 := int(max(ur, vr))
				if r1 < ar and ar < r2 and c1 < uc and uc < c2:
					cross.append(j)
					edges[j]["cross"].append(i)


func _add_edge(a: int, b: int) -> void:
	if a > b:
		var t := a
		a = b
		b = t
	var ar := int(islands[a]) / cols
	var ac := int(islands[a]) % cols
	var br := int(islands[b]) / cols
	var bc := int(islands[b]) % cols
	var e := edges.size()
	edges.append({"a": a, "b": b, "horizontal": ar == br, "cross": []})
	incident[a].append(e)
	incident[b].append(e)


func _find_edge(a: int, b: int) -> int:
	var key := _edge_key(a, b)
	for i in range(edges.size()):
		var e: Dictionary = edges[i]
		if _edge_key(int(e["a"]), int(e["b"])) == key:
			return i
	return -1


func _reset_state() -> void:
	for i in range(links.size()):
		links[i] = 0
	taps = 0
	locked = false
	history = []
	selected = -1
	event_message = ""
	last_blocked_edge = -1


func in_bounds(v: int) -> bool:
	return v >= 0 and v < n


func island_row(v: int) -> int:
	return int(islands[v]) / cols


func island_col(v: int) -> int:
	return int(islands[v]) % cols


func edge_between(a: int, b: int) -> int:
	if not in_bounds(a) or not in_bounds(b) or a == b:
		return -1
	return _find_edge(a, b)


func degree(v: int) -> int:
	if not in_bounds(v):
		return 0
	var total := 0
	for e in incident[v]:
		total += int(links[int(e)])
	return total


func marks_met() -> int:
	var c := 0
	for v in range(n):
		if degree(v) == int(clues[v]):
			c += 1
	return c


func overfull_islands() -> Array:
	var out := []
	for v in range(n):
		if degree(v) > int(clues[v]):
			out.append(v)
	return out


func all_marks_met() -> bool:
	for v in range(n):
		if degree(v) != int(clues[v]):
			return false
	return true


func active_edge_count() -> int:
	var c := 0
	for e in range(edges.size()):
		if int(links[e]) > 0:
			c += 1
	return c


func bridge_units() -> int:
	var c := 0
	for e in range(edges.size()):
		c += int(links[e])
	return c


func connected() -> bool:
	if n == 0:
		return false
	var seen := [0]
	var stack := [0]
	while not stack.is_empty():
		var u := int(stack.pop_back())
		for e in incident[u]:
			var ei := int(e)
			if int(links[ei]) <= 0:
				continue
			var ed: Dictionary = edges[ei]
			var w := int(ed["b"]) if int(ed["a"]) == u else int(ed["a"])
			if not seen.has(w):
				seen.append(w)
				stack.append(w)
	return seen.size() == n


func is_solved() -> bool:
	if n == 0:
		return false
	return all_marks_met() and connected()


func rating() -> String:
	if not is_solved():
		return ""
	if taps <= par:
		return TRUE_RATING
	if taps <= par + 6:
		return STEADY_RATING
	if taps <= budget:
		return STRAINED_RATING
	return TORN_RATING


func direction_text(a: int, b: int) -> String:
	var ar := island_row(a)
	var ac := island_col(a)
	var br := island_row(b)
	var bc := island_col(b)
	if br < ar:
		return "UP"
	if br > ar:
		return "DOWN"
	if bc < ac:
		return "LEFT"
	return "RIGHT"


func _crossing_active_edge(e: int) -> int:
	for f in edges[e]["cross"]:
		var fi := int(f)
		if fi != e and int(links[fi]) > 0:
			return fi
	return -1


func tap_island(v: int) -> bool:
	last_blocked_edge = -1
	if not in_bounds(v):
		return false
	if is_solved():
		selected = -1
		event_message = "CHAIN COMPLETE."
		return false
	if selected < 0:
		selected = v
		event_message = "SELECT A LINKED MARKER."
		return true
	if selected == v:
		selected = -1
		event_message = "SELECTION CLEARED."
		return true
	var e := _find_edge(selected, v)
	if e < 0:
		selected = v
		event_message = "NOT IN LINE. SELECT A LINKED MARKER."
		return true
	if locked or taps + 1 > budget:
		locked = true
		event_message = "TAPS SPENT. UNDO A TAP OR RESTART."
		return false
	var cur := int(links[e])
	if cur < 2:
		var blocker := _crossing_active_edge(e)
		if blocker >= 0:
			last_blocked_edge = blocker
			event_message = "LINES CROSS. LIFT THE CROSSING LINK."
			return false
	var new_val := (cur + 1) % 3
	history.append({"edge": e, "old": cur, "taps": taps, "selected": selected})
	links[e] = new_val
	taps += 1
	locked = taps >= budget
	last_blocked_edge = -1
	if new_val == 1:
		event_message = "LINE ADDED. TAPS %d." % taps
	elif new_val == 2:
		event_message = "DOUBLE LINE ADDED. TAPS %d." % taps
	else:
		event_message = "LINES LIFTED. TAPS %d." % taps
	if is_solved():
		event_message = "CHAIN COMPLETE."
		selected = -1
	return true


func undo() -> bool:
	if history.is_empty():
		return false
	var entry: Dictionary = history.pop_back()
	var e := int(entry["edge"])
	links[e] = int(entry["old"])
	taps = int(entry["taps"])
	selected = int(entry["selected"])
	locked = false
	last_blocked_edge = -1
	event_message = "LAST MOVE UNDONE. TAPS %d." % taps
	return true


func restart() -> void:
	_reset_state()


func hint() -> String:
	if is_solved():
		return "CHAIN COMPLETE."
	# Extra or excessive links can block or overfill, so name them first.
	for e in range(edges.size()):
		if int(links[e]) > int(solution_links[e]):
			var ed: Dictionary = edges[e]
			var a := int(ed["a"])
			var b := int(ed["b"])
			var dirtxt := direction_text(a, b)
			if int(links[e]) == 2:
				return "ROW %d COL %d: LIFT THE LINES %s." % [island_row(a) + 1, island_col(a) + 1, dirtxt]
			return "ROW %d COL %d: LIFT THE LINE %s." % [island_row(a) + 1, island_col(a) + 1, dirtxt]
	for e in range(edges.size()):
		if int(links[e]) < int(solution_links[e]):
			var ed2: Dictionary = edges[e]
			var a2 := int(ed2["a"])
			var b2 := int(ed2["b"])
			return "ROW %d COL %d: ADD A LINE %s." % [island_row(a2) + 1, island_col(a2) + 1, direction_text(a2, b2)]
	return "CHECK THE CROSSINGS."


func overfull_message() -> String:
	var over := overfull_islands()
	if over.is_empty():
		return ""
	var v := int(over[0])
	return "ROW %d COL %d OVERFULL. LIFT A LINE." % [island_row(v) + 1, island_col(v) + 1]


func status_message() -> String:
	if is_solved():
		return "CHAIN COMPLETE."
	if locked:
		return "TAPS SPENT. UNDO A TAP OR RESTART."
	var over := overfull_message()
	if over != "":
		return over
	if all_marks_met() and not connected():
		return "ALL MARKS MET. LINK THE GROUPS."
	return event_message
