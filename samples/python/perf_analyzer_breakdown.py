"""
Per-visual timing breakdown from a Power BI Performance Analyzer export.

Performance Analyzer exports a flat list of events. This script links each
event to its parent (parentId) to rebuild the tree for every visual:

    Visual Container Lifecycle
      -> Query
        -> Execute Semantic Query
          -> Execute DAX Query        (time seen by the report)
            -> Execute Query          (time inside the engine)
      -> Render

The key output is ENGINE time vs WAIT time. A visual can look slow because
its query is queued behind another one, not because its own DAX is costly.

Usage:
    python perf_analyzer_breakdown.py PowerBIPerformanceData.json
"""

import json
import sys
from collections import defaultdict
from datetime import datetime


def parse_time(value):
    """Parse ISO timestamps such as 2026-01-15T03:12:45.123Z."""
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def duration_ms(event):
    start, end = event.get("start"), event.get("end")
    if not start or not end:
        return 0.0
    return (parse_time(end) - parse_time(start)).total_seconds() * 1000


def load_events(path):
    with open(path, encoding="utf-8-sig") as fh:
        data = json.load(fh)
    return data.get("events", data)


def build_tree(events):
    by_id = {e["id"]: e for e in events if "id" in e}
    children = defaultdict(list)
    for e in events:
        if e.get("parentId"):
            children[e["parentId"]].append(e)
    return by_id, children


def descendants(event_id, children):
    stack, out = [event_id], []
    while stack:
        for child in children.get(stack.pop(), []):
            out.append(child)
            stack.append(child["id"])
    return out


def summarise(events):
    by_id, children = build_tree(events)
    rows = []
    for e in events:
        if e.get("name") != "Visual Container Lifecycle":
            continue
        desc = descendants(e["id"], children)
        dax = sum(duration_ms(d) for d in desc if d.get("name") == "Execute DAX Query")
        engine = sum(duration_ms(d) for d in desc if d.get("name") == "Execute Query")
        render = sum(duration_ms(d) for d in desc if d.get("name") == "Render")
        query_text = next(
            (d.get("metrics", {}).get("QueryText") for d in desc
             if d.get("metrics", {}).get("QueryText")),
            None,
        )
        metrics = e.get("metrics", {})
        rows.append({
            "visual": metrics.get("visualTitle") or metrics.get("visualId", "?"),
            "total_ms": round(duration_ms(e)),
            "dax_ms": round(dax),
            "engine_ms": round(engine),
            "wait_ms": round(max(dax - engine, 0)),
            "render_ms": round(render),
            "sends_dax": query_text is not None,
        })
    return sorted(rows, key=lambda r: r["total_ms"], reverse=True)


def main(path):
    rows = summarise(load_events(path))
    header = f"{'Visual':40} {'Total':>7} {'DAX':>7} {'Engine':>7} {'Wait':>7} {'Render':>7}  DAX?"
    print(header)
    print("-" * len(header))
    for r in rows:
        print(f"{str(r['visual'])[:40]:40} {r['total_ms']:>7} {r['dax_ms']:>7} "
              f"{r['engine_ms']:>7} {r['wait_ms']:>7} {r['render_ms']:>7}  "
              f"{'yes' if r['sends_dax'] else 'no'}")
    print("\nHigh 'Wait' with low 'Engine' usually means queueing behind another visual.")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
