"""Deterministic generator for Compile Errors: The Tide Chain (Book 18).

Puzzle family: Hashiwokakero (Bridges). Islands sit on a rows x cols lattice.
Consecutive islands in the same row or column are joined by 0, 1 or 2 bridge
lines. Every island needs exactly its clue number of incident bridge units,
bridges may not cross, and all islands must form one connected network.

The generator plants a random crossing-free connected graph, derives the clues
from its degrees, then runs an exact solver capped at two solutions. Only
puzzles with exactly one valid solution are accepted, and the unique solver
solution must equal the planted graph.
"""
import json
import os
import random
import sys
import time
from collections import deque

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
OUT = os.path.join(APP, "data", "levels.json")

CAMPAIGN_SEED = 20270121
DAILY_SEED = 20270122

CHAPTERS = [
    "Low Water",
    "First Ferry",
    "Fog Bell",
    "Ebb Channel",
    "Outer Shoal",
    "Last Landing",
]

TIERS = [
    {"rows": 5, "cols": 5, "campaign": 15, "daily": 122, "daily_islands": 10},
    {"rows": 6, "cols": 6, "campaign": 30, "daily": 122, "daily_islands": 13},
    {"rows": 7, "cols": 7, "campaign": 45, "daily": 122, "daily_islands": 16},
]

# Campaign island counts per tier: mild to dense within each size group.
CAMPAIGN_TARGETS = [
    [8] * 3 + [9] * 4 + [10] * 4 + [11] * 4,
    [11] * 4 + [12] * 7 + [13] * 9 + [14] * 10,
    [14] * 5 + [15] * 10 + [16] * 15 + [17] * 15,
]

NOTES = [
    {
        "id": "n01", "slot": 0, "unlock_quire": 1, "kicker": "LOW WATER",
        "title": "The First Marker",
        "body": "Mara Venn opened the Saltwake Ferry Office before the gulls woke. On the counter lay a ring of brass sea-markers, each stamped with a number from one to four. The night dispatcher had left one instruction on the slate: tie the markers into a single chain before the first boat calls. Mara lifted the first marker and began to count.",
    },
    {
        "id": "n02", "slot": 1, "unlock_quire": 12, "kicker": "FIRST FERRY",
        "title": "Double Line",
        "body": "A single line carries one crossing. Two lines carry a heavier load. The old pilots said a double line should never look like an accident, so Mara learned to place one strand at a time and check every marker after each tap. When a marker showed more lines than its stamp, she lifted the newest strand before the fog could hide the mistake.",
    },
    {
        "id": "n03", "slot": 2, "unlock_quire": 26, "kicker": "FOG BELL",
        "title": "Across the Channel",
        "body": "Fog rolled in from the estuary and the bell at the end of the pier sounded twice. Mara saw that two islands could only meet if they shared a row or a column with no other marker between them. A line that crossed another was a warning, not a shortcut. She cleared one crossing and the whole northern channel settled into place.",
    },
    {
        "id": "n04", "slot": 3, "unlock_quire": 40, "kicker": "EBB CHANNEL",
        "title": "The Ledger of Degrees",
        "body": "By the ebb, Mara had filled a page with small sums. Every tap added one strand, every lift took one away. The ledger did not care how pretty the web looked; it cared only that each stamped number matched the lines touching its marker. She turned the page and found three islands already satisfied, waiting for the last ferry to link them.",
    },
    {
        "id": "n05", "slot": 4, "unlock_quire": 54, "kicker": "OUTER SHOAL",
        "title": "Two Groups",
        "body": "All the stamps were satisfied, yet the map was not finished. Two neat groups floated apart in the middle of the outer shoal. Mara tapped a pilot's marker and then its neighbor across the gap. One line joined them and the ledger gave a quiet tick of approval. A chain is not a chain until every marker can reach every other.",
    },
    {
        "id": "n06", "slot": 5, "unlock_quire": 68, "kicker": "NIGHT SHIFT",
        "title": "The Missing Pier",
        "body": "The harbor master's old chart showed a pier that no longer stood. Mara did not need it. The markers carried all the memory the channel required: a four in the corner, a pair of threes along the quay, and a single lonely one at the edge. She trusted the numbers, lifted a line that belonged to no solution, and watched the true shape appear.",
    },
    {
        "id": "n07", "slot": 6, "unlock_quire": 80, "kicker": "LAST LIGHT",
        "title": "One Network",
        "body": "Above the office door the lamp turned from amber to steady cream. Mara checked the last large board with the tips of two fingers, counting lines without touching a single link. Every stamp was exact, every pair of islands found a path to every other, and no two lines crossed in open water. She marked the crossing complete.",
    },
    {
        "id": "n08", "slot": 7, "unlock_quire": 90, "kicker": "LAST LANDING",
        "title": "The Tide Chain",
        "body": "When the final marker was tied, the whole estuary seemed to breathe out. From the low-water stones to the outer landing, one continuous chain of brass numbers held the channel together. Mara set the slate by the door for the morning crew. The first ferry sounded its horn, and the Saltwake ledger closed before sunrise.",
    },
]


def visibility_graph(rows, cols, pos):
    n = len(pos)
    coords = [divmod(p, cols) for p in pos]
    edges = []
    for r in range(rows):
        row = sorted((i for i in range(n) if coords[i][0] == r), key=lambda i: coords[i][1])
        for a, b in zip(row, row[1:]):
            edges.append((a, b))
    for c in range(cols):
        col = sorted((i for i in range(n) if coords[i][1] == c), key=lambda i: coords[i][0])
        for a, b in zip(col, col[1:]):
            edges.append((a, b))
    crossing = [[] for _ in edges]
    for i, (a, b) in enumerate(edges):
        ra, ca = coords[a]
        rb, cb = coords[b]
        if ra != rb:
            continue
        r = ra
        c1, c2 = sorted((ca, cb))
        for j, (u, v) in enumerate(edges):
            if i == j:
                continue
            ru, cu = coords[u]
            rv, cv = coords[v]
            if cu != cv:
                continue
            c = cu
            r1, r2 = sorted((ru, rv))
            if r1 < r < r2 and c1 < c < c2:
                crossing[i].append(j)
    return coords, edges, crossing


def placement_connected(edges, n):
    if n == 0:
        return False
    adj = [[] for _ in range(n)]
    for a, b in edges:
        adj[a].append(b)
        adj[b].append(a)
    seen = {0}
    dq = deque([0])
    while dq:
        u = dq.popleft()
        for v in adj[u]:
            if v not in seen:
                seen.add(v)
                dq.append(v)
    return len(seen) == n


def solve_count(rows, cols, pos, clues, stop=2):
    """Exact edge-domain propagation and backtracking; returns (count, nodes, solution)."""
    n = len(pos)
    _, edges, crossing = visibility_graph(rows, cols, pos)
    m = len(edges)
    inc = [[] for _ in range(n)]
    for e, (a, b) in enumerate(edges):
        inc[a].append(e)
        inc[b].append(e)
    dom = [0b111] * m
    for e, (a, b) in enumerate(edges):
        if clues[a] < 2 or clues[b] < 2:
            dom[e] = 0b011
    nodes = 0
    found = []

    def propagate(d):
        changed = True
        while changed:
            changed = False
            for e in range(m):
                if (d[e] & 0b110) and not (d[e] & 1):
                    for f in crossing[e]:
                        if d[f] & 0b110:
                            d[f] &= 1
                            if d[f] == 0:
                                return False
                            changed = True
            for v in range(n):
                mn = 0
                mx = 0
                unknown = []
                for e in inc[v]:
                    x = d[e]
                    if x == 0:
                        return False
                    if x & 1:
                        minv = 0
                    elif x & 2:
                        minv = 1
                    else:
                        minv = 2
                    if x & 4:
                        maxv = 2
                    elif x & 2:
                        maxv = 1
                    else:
                        maxv = 0
                    mn += minv
                    mx += maxv
                    if minv != maxv:
                        unknown.append(e)
                if mn > clues[v] or mx < clues[v]:
                    return False
                if unknown:
                    if mn == clues[v]:
                        for e in unknown:
                            if d[e] != 1:
                                d[e] &= 1
                                if d[e] == 0:
                                    return False
                                changed = True
                    elif mx == clues[v]:
                        for e in unknown:
                            x = d[e]
                            if x == 0b111:
                                nd = 0b100
                            elif x == 0b011:
                                nd = 0b010
                            else:
                                nd = x
                            if nd != x:
                                d[e] = nd
                                changed = True
        return True

    def connected_full(d):
        adj = [[] for _ in range(n)]
        for e, (a, b) in enumerate(edges):
            if d[e] & 0b110:
                adj[a].append(b)
                adj[b].append(a)
        seen = {0}
        dq = deque([0])
        while dq:
            u = dq.popleft()
            for v in adj[u]:
                if v not in seen:
                    seen.add(v)
                    dq.append(v)
        return len(seen) == n

    def rec(d):
        nonlocal nodes
        if len(found) >= stop:
            return
        nodes += 1
        d = list(d)
        if not propagate(d):
            return
        best = -1
        best_c = 9
        for e in range(m):
            c = (1 if (d[e] & 1) else 0) + (1 if (d[e] & 2) else 0) + (1 if (d[e] & 4) else 0)
            if 1 < c < best_c:
                best_c = c
                best = e
                if c == 2:
                    break
        if best == -1:
            if connected_full(d):
                vals = []
                for x in d:
                    if x == 1:
                        vals.append(0)
                    elif x == 2:
                        vals.append(1)
                    elif x == 4:
                        vals.append(2)
                    else:
                        vals.append(-1)
                found.append(vals)
            return
        for bit in (1, 2, 4):
            if d[best] & bit:
                nd = list(d)
                nd[best] = bit
                rec(nd)
                if len(found) >= stop:
                    return

    rec(dom)
    sol = found[0] if found else None
    return len(found), nodes, sol


def gen_trial(rows, cols, target, rng):
    cells = list(range(rows * cols))
    rng.shuffle(cells)
    pos = sorted(cells[:target])
    coords, edges, crossing = visibility_graph(rows, cols, pos)
    n = len(pos)
    if not placement_connected(edges, n):
        return None
    # Build a random crossing-free spanning tree.
    order = list(range(len(edges)))
    rng.shuffle(order)
    parent = list(range(n))
    size = [1] * n

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x

    vals = [0] * len(edges)
    deg = [0] * n
    forbidden = [False] * len(edges)
    tree = []
    for e in order:
        if forbidden[e]:
            continue
        a, b = edges[e]
        ra, rb = find(a), find(b)
        if ra == rb:
            continue
        parent[ra] = rb
        v = 2 if (rng.random() < 0.15 and deg[a] + 2 <= 4 and deg[b] + 2 <= 4) else 1
        vals[e] = v
        deg[a] += v
        deg[b] += v
        tree.append(e)
        for f in crossing[e]:
            forbidden[f] = True
        if len(tree) == n - 1:
            break
    if len(tree) != n - 1:
        return None
    extra = rng.randint(0, 2)
    order2 = [e for e in range(len(edges)) if vals[e] == 0 and not forbidden[e]]
    rng.shuffle(order2)
    added = 0
    for e in order2:
        if added >= extra:
            break
        a, b = edges[e]
        v = 2 if (rng.random() < 0.10 and deg[a] + 2 <= 4 and deg[b] + 2 <= 4) else 1
        if deg[a] + v > 4 or deg[b] + v > 4:
            continue
        vals[e] = v
        deg[a] += v
        deg[b] += v
        added += 1
        for f in crossing[e]:
            forbidden[f] = True
    if any(c < 1 or c > 4 for c in deg):
        return None
    return pos, deg[:], vals, edges


def make_puzzle(rows, cols, target, rng, seen, label):
    trials = 0
    while True:
        trials += 1
        res = gen_trial(rows, cols, target, rng)
        if res is None:
            continue
        pos, clues, planted, edges = res
        key = (rows, cols, tuple(pos), tuple(clues))
        if key in seen:
            continue
        count, nodes, sol = solve_count(rows, cols, pos, clues, stop=2)
        if count != 1 or sol is None:
            continue
        if sol != planted:
            continue
        seen.add(key)
        solution = []
        for e, v in enumerate(sol):
            if v > 0:
                a, b = edges[e]
                solution.append({"a": a, "b": b, "mult": v})
        par = sum(v for v in sol)
        return {
            "rows": rows,
            "cols": cols,
            "islands": pos,
            "clues": clues,
            "par": par,
            "budget": par + 10,
            "solution": solution,
            "difficulty_nodes": nodes,
        }, trials


def main():
    t0 = time.time()
    rng_c = random.Random(CAMPAIGN_SEED)
    rng_d = random.Random(DAILY_SEED)
    seen = set()
    campaign_by_tier = []
    daily_by_tier = []
    trial_lines = []
    ranges = {}
    for ti, tier in enumerate(TIERS):
        rows = tier["rows"]
        cols = tier["cols"]
        accepted = []
        trials_total = 0
        per_target = []
        for target in CAMPAIGN_TARGETS[ti]:
            pz, tr = make_puzzle(rows, cols, target, rng_c, seen, "c")
            trials_total += tr
            per_target.append(pz)
            accepted.append(pz)
        accepted.sort(key=lambda p: (p["difficulty_nodes"], p["islands"], p["clues"]))
        campaign_by_tier.append(accepted)
        trial_lines.append(
            "campaign tier %dx%d: %d puzzles, %d trials -> %d accepted; nodes %d-%d"
            % (rows, cols, len(accepted), trials_total, len(accepted),
               min(p["difficulty_nodes"] for p in accepted),
               max(p["difficulty_nodes"] for p in accepted))
        )
        daily = []
        trials_d = 0
        for _ in range(tier["daily"]):
            pz, tr = make_puzzle(rows, cols, tier["daily_islands"], rng_d, seen, "d")
            trials_d += tr
            daily.append(pz)
        daily.sort(key=lambda p: (p["difficulty_nodes"], p["islands"], p["clues"]))
        daily_by_tier.append(daily)
        trial_lines.append(
            "daily tier %dx%d: %d puzzles, %d trials -> %d accepted; nodes %d-%d"
            % (rows, cols, len(daily), trials_d, len(daily),
               min(p["difficulty_nodes"] for p in daily),
               max(p["difficulty_nodes"] for p in daily))
        )

    campaigns = []
    idx = 1
    note_by_quire = {n["unlock_quire"]: n["id"] for n in NOTES}
    for ti, lst in enumerate(campaign_by_tier):
        for pz in lst:
            chapter = (idx - 1) // 15
            item = {
                "id": "crossing_%02d" % idx,
                "index": idx,
                "chapter": chapter,
                "no": (idx - 1) % 15 + 1,
                "name": "Crossing %02d" % idx,
            }
            if idx in note_by_quire:
                item["note"] = note_by_quire[idx]
            item.update(pz)
            campaigns.append(item)
            idx += 1
    assert len(campaigns) == 90

    dailies = []
    day_index = 0
    import datetime
    start = datetime.date(2027, 1, 1)
    tier_pos = [0, 0, 0]
    for day in range(1, 367):
        date = start + datetime.timedelta(days=day - 1)
        ti = (day - 1) % 3
        pz = daily_by_tier[ti][tier_pos[ti]]
        tier_pos[ti] += 1
        item = {
            "id": "daily_%s" % date.isoformat(),
            "date": date.isoformat(),
            "day": day,
        }
        item.update(pz)
        dailies.append(item)
    assert len(dailies) == 366
    assert dailies[-1]["date"] == "2028-01-01"
    assert tier_pos == [122, 122, 122]

    chapters = [{"index": i, "title": t} for i, t in enumerate(CHAPTERS)]
    meta = {
        "title": "Compile Errors: The Tide Chain",
        "series": "Compile Errors: Volume II",
        "book": 18,
        "campaign_count": 90,
        "daily_count": 366,
        "daily_start": "2027-01-01",
        "daily_end": "2028-01-01",
        "chapter_titles": CHAPTERS,
        "tiers": [
            {"rows": t["rows"], "cols": t["cols"], "campaign": t["campaign"], "daily": t["daily"],
             "daily_islands": t["daily_islands"]}
            for t in TIERS
        ],
        "seeds": {"campaign": CAMPAIGN_SEED, "daily": DAILY_SEED},
    }
    data = {
        "meta": meta,
        "chapters": chapters,
        "notes": NOTES,
        "campaign": campaigns,
        "daily": dailies,
    }
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", encoding="ascii", newline="\n") as f:
        json.dump(data, f, ensure_ascii=True, separators=(",", ":"))
        f.write("\n")
    elapsed = time.time() - t0
    print("GEN OK: campaign 90, daily 366, total 456 unique")
    for line in trial_lines:
        print(line)
    print("wrote %s (%d bytes) in %.2fs" % (OUT, os.path.getsize(OUT), elapsed))


if __name__ == "__main__":
    main()
