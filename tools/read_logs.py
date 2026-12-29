#!/usr/bin/env python3
"""Sums up testers' play logs per level: tools/read_logs.py log1.csv log2.csv ..."""
import csv, sys
from collections import Counter, defaultdict
from statistics import median

skipped = 0
tables = defaultdict(lambda: defaultdict(lambda: {"count": Counter(), "times": [], "causes": Counter()}))
for path in sys.argv[1:]:
    with open(path, newline="", errors="replace") as file:
        for row in csv.DictReader(file):
            try:
                number, seconds = int(row["level"]), float(row["seconds"])
            except (KeyError, TypeError, ValueError):
                skipped += 1
                continue
            # "adventure hard"; normal is left out.
            difficulty = ((row.get("mode") or "").split() + ["normal", "normal"])[1]
            level = tables[difficulty][number]
            level["count"][row["event"]] += 1
            if row["event"] == "clear":
                level["times"].append(seconds)
            if row["event"] == "death":
                level["causes"][row["detail"] or "unknown"] += 1

for difficulty, levels in tables.items():
    print(f"\n{difficulty.capitalize()}")
    print(f"{'Level':>6} {'Starts':>6} {'Clears':>6} {'Deaths':>6} {'Falls':>6} {'Median s':>8}  Main causes of death")
    for number, level in sorted(levels.items()):
        count = level["count"]
        time = f"{median(level['times']):.0f}" if level["times"] else "-"
        causes = ", ".join(f"{cause} {n}" for cause, n in level["causes"].most_common(3))
        print(f"{number or 'Garden':>6} {count['start']:>6} {count['clear']:>6} {count['death']:>6} {count['fall']:>6} {time:>8}  {causes}")
if skipped:
    print(f"Skipped {skipped} damaged lines")
