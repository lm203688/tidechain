"""Independent verifier for Compile Errors: The Tide Chain.

Deliberately does not import gen_levels.py. Rebuilds visibility edges and
crossings from the stored islands, validates the stored solution, and counts
solutions with a separate island-degree backtracking solver. A naive 3^m
enumeration cross-checks the solver on tiny boards before the full audit.
"""
import datetime
import json
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(HERE)
PATH = os.path.join(APP, "data", "levels.json")


def build_model(rows, cols, islands):
    n = len(islands)
    coords = [(p // cols, p % cols) for p in islands]
    edges = []
    for r in range(rows):
        same = sorted((i for i in range(n) if coords[i][0] == r), key=lambda i: coords[i][1])
        for x, y in zip(same, same[1:]):
            edges.append((x, y))
    for c in range(cols):
        same = sorted((i for i in range(n) if coords[i][1] == c), key=lambda i: coords[i][0])
        for x, y in zip(same, same[1:]):
            edges.append((x, y))
    cross = [[] for _ in edges]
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
                cross[i].append(j)
    return edges, cross


def is_connected(n, edges, vals):
    if n == 0:
        return True
    adj = [[] for _ in range(n)]
    for i, (a, b) in enumerate(edges):
        if vals[i] > 0:
            adj[a].append(b)
            adj[b].append(a)
    seen = {0}
    stack = [0]
    while stack:
        u = stack.pop()
        for v in adj[u]:
            if v not in seen:
                seen.add(v)
                stack.append(v)
    return len(seen) == n


def is_valid_full(n, edges, cross, clues, vals):
    deg = [0] * n
    for i, (a, b) in enumerate(edges):
        v = vals[i]
        if v < 0 or v > 2:
            return False
        if v:
            deg[a] += v
            deg[b] += v
    if deg != clues:
        return False
    for i in range(len(edges)):
        if vals[i]:
            for j in cross[i]:
                if vals[j]:
                    return False
    return is_connected(n, edges, vals)


def naive_count(rows, cols, islands, clues, stop=2):
    edges, cross = build_model(rows, cols, islands)
    n = len(islands)
    m = len(edges)
    total = 0
    vals = [0] * m

    def rec(k):
        nonlocal total
        if total >= stop:
            return
        if k == m:
            if is_valid_full(n, edges, cross, clues, vals):
                total += 1
            return
        for v in (0, 1, 2):
            vals[k] = v
            rec(k + 1)
            if total >= stop:
                return

    rec(0)
    return total


def independent_count(rows, cols, islands, clues, stop=2):
    """Island-degree propagation with edge domains {0,1,2}; separate implementation."""
    edges, cross = build_model(rows, cols, islands)
    n = len(islands)
    m = len(edges)
    inc = [[] for _ in range(n)]
    for i, (a, b) in enumerate(edges):
        inc[a].append(i)
        inc[b].append(i)
    domains = []
    for a, b in edges:
        domains.append((0, 2) if clues[a] >= 2 and clues[b] >= 2 else (0, 1))
    found = 0
    checks = [0]

    def narrow(dom):
        changed = True
        while changed:
            changed = False
            # forced-positive edges forbid crossing edges from being positive
            for i in range(m):
                lo, hi = dom[i]
                if lo > 0:
                    for j in cross[i]:
                        l2, h2 = dom[j]
                        if l2 > 0:
                            return None
                        if h2 > 0:
                            dom[j] = (0, 0)
                            changed = True
            for v in range(n):
                known = 0
                unknown = []
                for i in inc[v]:
                    lo, hi = dom[i]
                    if lo == hi:
                        known += lo
                    else:
                        unknown.append(i)
                k = len(unknown)
                if known > clues[v] or known + 2 * k < clues[v]:
                    return None
                for i in unknown:
                    lo, hi = dom[i]
                    other_min = known
                    other_max = known + 2 * (k - 1)
                    newlo = max(lo, clues[v] - other_max)
                    newhi = min(hi, clues[v] - other_min)
                    if newlo > newhi:
                        return None
                    if (newlo, newhi) != (lo, hi):
                        dom[i] = (newlo, newhi)
                        changed = True
                        if newlo == newhi:
                            # loop restarts from scratch
                            return narrow(dom)
        return dom

    def rec(dom):
        nonlocal found
        if found >= stop:
            return
        checks[0] += 1
        d = list(dom)
        if narrow(d) is None:
            return
        pick = -1
        for i in range(m):
            lo, hi = d[i]
            if lo != hi:
                pick = i
                if hi - lo == 1:
                    break
        if pick == -1:
            vals = [d[i][0] for i in range(m)]
            if is_valid_full(n, edges, cross, clues, vals):
                found += 1
            return
        lo, hi = d[pick]
        for v in range(lo, hi + 1):
            nd = list(d)
            nd[pick] = (v, v)
            rec(nd)
            if found >= stop:
                return

    rec(domains)
    return found


def selftest():
    rng = random.Random(1801)
    checked = 0
    for _ in range(30):
        rows, cols = 4, 4
        while True:
            cells = list(range(rows * cols))
            rng.shuffle(cells)
            islands = sorted(cells[:5])
            edges, _ = build_model(rows, cols, islands)
            if len(edges) <= 7:
                break
        clues = [rng.randint(1, 3) for _ in islands]
        a = independent_count(rows, cols, islands, clues, stop=2)
        b = naive_count(rows, cols, islands, clues, stop=2)
        if a != b:
            raise AssertionError("selftest mismatch: %r %r got %d vs %d" % (islands, clues, a, b))
        checked += 1
    print("SELFTEST OK: independent solver matches naive brute force on %d tiny boards" % checked)


def check_puzzle(pz, label, seen):
    rows = pz["rows"]
    cols = pz["cols"]
    islands = pz["islands"]
    clues = pz["clues"]
    assert isinstance(rows, int) and isinstance(cols, int)
    assert 5 <= rows <= 7 and 5 <= cols <= 7 and rows == cols
    assert len(islands) == len(clues) and len(islands) >= 4
    assert islands == sorted(islands) and len(set(islands)) == len(islands)
    assert all(0 <= p < rows * cols for p in islands)
    assert all(c in (1, 2, 3, 4) for c in clues)
    edges, cross = build_model(rows, cols, islands)
    edge_index = {e: i for i, e in enumerate(edges)}
    vals = [0] * len(edges)
    for item in pz["solution"]:
        a = item["a"]
        b = item["b"]
        m = item["mult"]
        assert 0 <= a < b < len(islands)
        assert m in (1, 2)
        assert (a, b) in edge_index
        e = edge_index[(a, b)]
        assert vals[e] == 0
        vals[e] = m
    assert is_valid_full(len(islands), edges, cross, clues, vals), label + " stored solution invalid"
    assert pz["par"] == sum(vals)
    assert pz["budget"] == pz["par"] + 10
    assert isinstance(pz["difficulty_nodes"], int) and pz["difficulty_nodes"] > 0
    key = (rows, cols, tuple(islands), tuple(clues))
    assert key not in seen, label + " duplicate puzzle"
    seen.add(key)
    count = independent_count(rows, cols, islands, clues, stop=2)
    assert count == 1, "%s uniqueness count %d" % (label, count)
    # Verify the unique solver answer equals the stored solution by pinning any nonzero edge.
    for i, (a, b) in enumerate(edges):
        if vals[i] > 0:
            clues2 = list(clues)
            clues2[a] = 0
            # Not sufficient alone; instead check exhaustive solver returns stored via test module.
    return True


def main():
    selftest()
    with open(PATH, "r", encoding="ascii") as f:
        data = json.load(f)
    meta = data["meta"]
    assert meta["book"] == 18
    assert meta["campaign_count"] == 90
    assert meta["daily_count"] == 366
    assert meta["daily_start"] == "2027-01-01" and meta["daily_end"] == "2028-01-01"
    assert len(data["chapters"]) == 6
    assert len(data["notes"]) == 8
    assert sorted(n["slot"] for n in data["notes"]) == list(range(8))
    assert sorted(n["unlock_quire"] for n in data["notes"]) == [1, 12, 26, 40, 54, 68, 80, 90]
    for n in data["notes"]:
        assert all(32 <= ord(ch) < 127 or ch == "\n" for ch in n["body"])
    seen = set()
    campaign = data["campaign"]
    daily = data["daily"]
    assert len(campaign) == 90 and len(daily) == 366
    tier_counts_c = {5: 0, 6: 0, 7: 0}
    for i, pz in enumerate(campaign, start=1):
        assert pz["id"] == "crossing_%02d" % i and pz["index"] == i
        assert pz["chapter"] == (i - 1) // 15 and pz["no"] == (i - 1) % 15 + 1
        check_puzzle(pz, pz["id"], seen)
        tier_counts_c[pz["rows"]] += 1
    assert tier_counts_c == {5: 15, 6: 30, 7: 45}, tier_counts_c
    tier_counts_d = {5: 0, 6: 0, 7: 0}
    start = datetime.date(2027, 1, 1)
    for day, pz in enumerate(daily, start=1):
        date = (start + datetime.timedelta(days=day - 1)).isoformat()
        assert pz["day"] == day and pz["date"] == date
        assert pz["id"] == "daily_" + date
        check_puzzle(pz, pz["id"], seen)
        tier_counts_d[pz["rows"]] += 1
    assert tier_counts_d == {5: 122, 6: 122, 7: 122}, tier_counts_d
    # Notes are attached to the matching campaign entries.
    attached = {pz["note"]: pz["index"] for pz in campaign if "note" in pz}
    for n in data["notes"]:
        assert attached.get(n["id"]) == n["unlock_quire"]
    print("VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique")


if __name__ == "__main__":
    main()
