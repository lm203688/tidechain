#!/usr/bin/env python3
"""Build docs/web_facts.json from data/levels.json using the Tide Chain rules."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data", "levels.json")
OUT = os.path.join(ROOT, "docs", "web_facts.json")


def candidate_edges(lv):
    cols = lv["cols"]
    isl = lv["islands"]
    n = len(isl)
    out = []
    for r in range(lv["rows"]):
        ids = [i for i in range(n) if isl[i] // cols == r]
        for k in range(len(ids) - 1):
            out.append((ids[k], ids[k + 1]))
    for c in range(cols):
        ids = [i for i in range(n) if isl[i] % cols == c]
        for k in range(len(ids) - 1):
            out.append((ids[k], ids[k + 1]))
    return out


def hint_at_open(lv):
    cols = lv["cols"]
    isl = lv["islands"]
    sol = {}
    for item in lv["solution"]:
        key = tuple(sorted((int(item["a"]), int(item["b"]))))
        sol[key] = int(item["mult"])
    for a, b in candidate_edges(lv):
        if sol.get(tuple(sorted((a, b))), 0) > 0:
            ar, ac = divmod(isl[a], cols)
            br, bc = divmod(isl[b], cols)
            if br > ar:
                direction = "DOWN"
            elif br < ar:
                direction = "UP"
            elif bc < ac:
                direction = "LEFT"
            else:
                direction = "RIGHT"
            return "ROW %d COL %d: ADD A LINE %s." % (ar + 1, ac + 1, direction)
    return ""


def puzzle_fact(lv):
    return {
        "rows": lv["rows"],
        "cols": lv["cols"],
        "island_count": len(lv["islands"]),
        "clue_sum": sum(int(x) for x in lv["clues"]),
        "par": lv["par"],
        "budget": lv["budget"],
        "hint_message": hint_at_open(lv),
        "solution_edges": len(lv["solution"]),
    }


def main():
    d = json.load(open(DATA, encoding="utf-8"))
    levels = d["campaign"]
    daily = {x["date"]: x for x in d["daily"]}
    unlocked = {}
    for lv in levels:
        if lv.get("note"):
            unlocked[lv["note"]] = lv["index"]
    facts = {
        "title": d["meta"]["title"],
        "series": d["meta"]["series"],
        "book": d["meta"]["book"],
        "campaign_count": len(levels),
        "chapter_count": len(d["chapters"]),
        "daily_count": len(d["daily"]),
        "daily_start": d["meta"]["daily_start"],
        "daily_end": d["meta"]["daily_end"],
        "note_count": len(d["notes"]),
        "tiers": d["meta"]["tiers"],
        "chapters": d["chapters"],
        "notes": [{"id": n["id"], "kicker": n["kicker"], "title": n["title"], "unlock_crossing": unlocked.get(n["id"], 0)} for n in d["notes"]],
        "crossing1": puzzle_fact(levels[0]),
        "crossing2": puzzle_fact(levels[1]),
        "crossing8": puzzle_fact(levels[7]),
        "crossing16": puzzle_fact(levels[15]),
        "crossing46": puzzle_fact(levels[45]),
        "crossing61": puzzle_fact(levels[60]),
        "crossing90": puzzle_fact(levels[89]),
        "daily20270101": puzzle_fact(daily["2027-01-01"]),
        "daily20280101": puzzle_fact(daily["2028-01-01"]),
    }
    facts["daily20270101"]["date"] = "2027-01-01"
    facts["daily20280101"]["date"] = "2028-01-01"
    facts["par_range_campaign"] = [min(x["par"] for x in levels), max(x["par"] for x in levels)]
    facts["par_range_daily"] = [min(x["par"] for x in d["daily"]), max(x["par"] for x in d["daily"])]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="ascii") as fh:
        json.dump(facts, fh, indent=2, sort_keys=True)
        fh.write("\n")
    print("wrote", OUT)
    print(json.dumps({k: facts[k] for k in ("crossing1", "crossing2", "crossing8", "crossing16", "crossing46", "crossing61", "crossing90", "daily20270101", "daily20280101")}, indent=2))


if __name__ == "__main__":
    main()
