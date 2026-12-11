#!/usr/bin/env bash
# Benchmarks review engines with the debug CLI hook. Prints medians and writes a CSV.
# Usage: scripts/bench-engines.sh [apple|opencode|all]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
bin="work/Entrelinha.app/Contents/MacOS/Entrelinha"
if [[ ! -x "$bin" ]]; then
    scripts/bundle.sh debug >/dev/null
fi

engine="${1:-all}"
csv="${BENCH_CSV:-/tmp/entrelinha-bench.csv}"
echo "engine,part,chars,seconds" > "$csv"

texts=(
    "wrng messag tody"
    "I has finished teh first version and we can discuss about it."
    "Ele vai na casa dela amanha pra ver o negocio."
)

for name in apple opencode; do
    [[ "$engine" != "all" && "$engine" != "$name" ]] && continue
    for part in issues rewrites; do
        for text in "${texts[@]}"; do
            for run in 1 2 3; do
                line="$("$bin" --review-once "$part" "$text" --engine "$name" 2>/dev/null | head -1 || true)"
                seconds="$(sed -n 's/.*seconds=\([0-9.]*\).*/\1/p' <<<"$line")"
                if [[ -n "$seconds" ]]; then
                    echo "$name,$part,${#text},$seconds" >> "$csv"
                fi
            done
        done
    done
done

python3 - "$csv" <<'PY'
import csv, statistics, sys
rows = list(csv.DictReader(open(sys.argv[1])))
groups = {}
for row in rows:
    groups.setdefault((row["engine"], row["part"]), []).append(float(row["seconds"]))
print(f"{'engine':10} {'part':10} {'runs':>4} {'median s':>9}")
for (engine, part), values in sorted(groups.items()):
    print(f"{engine:10} {part:10} {len(values):>4} {statistics.median(values):>9.2f}")
print(f"\nCSV: {sys.argv[1]}")
PY
