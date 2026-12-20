#!/bin/bash
# Check a project's dependencies with Trivy and write a clean report.
# Usage: trivy/scan.sh <project-dir> <output-dir>
# Only reports: vulnerabilities do not make it fail, scan errors do.
set -euo pipefail

if [ $# -ne 2 ]; then
    echo "Usage: $0 <project-dir> <output-dir>"
    exit 1
fi

# Pinned by digest: Trivy 0.69.4 to 0.69.6 were compromised (CVE-2026-33634).
IMAGE="aquasec/trivy:0.69.3@sha256:bcc376de8d77cfe086a917230e818dc9f8528e3c852f7b1aff648949b6258d1c"
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="$(cd "$1" && pwd)"
mkdir -p "$2"
OUT="$(cd "$2" && pwd)"
rm -f "$OUT/trivy.json" "$OUT/index.html" "$OUT/summary.txt"

# Scan once, then build every report from the same JSON.
docker run --rm -v trivy-cache:/root/.cache/trivy -v "$SRC:/src:ro" "$IMAGE" \
    fs --scanners vuln --quiet --format json /src > "$OUT/trivy.json"

docker run --rm -v "$OUT:/out:ro" -v "$HERE:/tpl:ro" "$IMAGE" \
    convert --quiet --format template --template "@/tpl/report.tpl" /out/trivy.json > "$OUT/index.html"

# Short text version for the build log.
docker run --rm -v "$OUT:/out:ro" -v "$HERE:/tpl:ro" "$IMAGE" \
    convert --quiet --format template --template "@/tpl/summary.tpl" /out/trivy.json > "$OUT/summary.txt"

cp "$HERE/report.css" "$OUT/report.css"
cat "$OUT/summary.txt"
