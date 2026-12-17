"""Recompute medians from exported Onbox measurements with Python 3."""
import csv
from pathlib import Path
from statistics import median

with Path(__file__).with_name("trials.csv").open(newline="") as stream:
    trials = list(csv.DictReader(stream))

for scenario in ("short", "code", "limit"):
    for startup in ("cold", "warm"):
        rates = {}
        for path in ("direct", "swift"):
            rows = [r for r in trials if (r["scenario"], r["startup"], r["path"])
                    == (scenario, startup, path)]
            if len(rows) != 3:
                raise ValueError(f"Expected three trials for {scenario}, {startup}, {path}")
            rates[path] = median(float(r["generationRate"]) for r in rows)
            first = median(float(r["firstTokenMS"]) for r in rows)
            print(f"{scenario:5} {startup} {path:6}  {rates[path]:.2f} tok/s  TTFT {first:.2f} ms")
        print(f"Swift throughput vs direct: {(rates['swift']/rates['direct']-1):+.2%}\n")
