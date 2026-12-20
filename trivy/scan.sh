#!/bin/bash
# Scan a local Docker image with Trivy and write a clean report.
# Usage: trivy/scan.sh <image> <output-dir>
# Only reports: vulnerabilities do not make it fail, scan errors do.
set -euo pipefail

if [ $# -ne 2 ]; then
    echo "Usage: $0 <image> <output-dir>"
    exit 1
fi

# Pinned by digest: Trivy 0.69.4 to 0.69.6 were compromised (CVE-2026-33634).
TRIVY="aquasec/trivy:0.69.3@sha256:bcc376de8d77cfe086a917230e818dc9f8528e3c852f7b1aff648949b6258d1c"
IMAGE="$1"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$2"
OUT="$(cd "$2" && pwd)"
rm -f "$OUT/trivy.json" "$OUT/index.html" "$OUT/summary.txt"

# Scan a saved copy, so the Trivy container never needs access to Docker itself.
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
docker save "$IMAGE" -o "$TMP/image.tar"

# Scan once, then build every report from the same JSON.
docker run --rm -v trivy-cache:/root/.cache/trivy -v "$TMP:/scan:ro" "$TRIVY" \
    image --input /scan/image.tar --scanners vuln --quiet --format json > "$OUT/trivy.json"

docker run --rm -v "$OUT:/out:ro" -v "$HERE:/tpl:ro" "$TRIVY" \
    convert --quiet --format template --template "@/tpl/report.tpl" /out/trivy.json > "$OUT/index.html"
sed -i "s|@IMAGE@|$IMAGE|" "$OUT/index.html"

# Short text version for the build log.
docker run --rm -v "$OUT:/out:ro" -v "$HERE:/tpl:ro" "$TRIVY" \
    convert --quiet --format template --template "@/tpl/summary.tpl" /out/trivy.json > "$OUT/summary.txt"

cp "$HERE/report.css" "$OUT/report.css"
cat "$OUT/summary.txt"
