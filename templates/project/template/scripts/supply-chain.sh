#!/usr/bin/env bash
# Software bill of materials (SBOM) and licence check for built images.
#
#   scripts/supply-chain.sh <image> [<image> ...]     (make sbom builds the images first)
#
# For each image: writes sbom/<image>.cdx.json (CycloneDX) and checks the licences of the
# application's own libraries (Python packages). Operating-system packages are left out on
# purpose: every Debian or Alpine base is full of GPL, and a check that always fails is ignored.
#
#   CRITICAL ("forbidden", for example AGPL): fails. Remove the dependency, or record a written
#       exception in docs/DEPENDENCIES.md and rerun with LICENSE_FAIL_ON= (empty) for that run.
#   HIGH ("restricted", for example LGPL, GPL): listed, does not fail. Decide, then record the
#       decision in docs/DEPENDENCIES.md.
#
# Not covered: npm packages (the production frontend image holds only built files), and legal
# advice. The licence names come from package metadata, which is sometimes wrong or missing.
set -euo pipefail

TRIVY="aquasec/trivy:0.58.1"
FAIL_ON="${LICENSE_FAIL_ON-CRITICAL}"
OUT="${SBOM_DIR:-sbom}"
(( $# )) || { echo "usage: $0 <image> [<image> ...]" >&2; exit 2; }
mkdir -p "$OUT"
trivy() { docker run --rm -v /var/run/docker.sock:/var/run/docker.sock "$TRIVY" "$@"; }

status=0
for image in "$@"; do
  name="${image##*/}"; name="${name%%:*}"
  echo "== $image"
  trivy image --quiet --format cyclonedx "$image" > "$OUT/$name.cdx.json"
  echo "SBOM: $OUT/$name.cdx.json"
  # Restricted licences: show them, never fail.
  trivy image --quiet --scanners license --pkg-types library --severity HIGH,CRITICAL "$image" || true
  if [[ -n "$FAIL_ON" ]]; then
    trivy image --quiet --scanners license --pkg-types library --severity "$FAIL_ON" \
      --exit-code 1 "$image" >/dev/null || { echo "licence check FAILED for $image (severity $FAIL_ON)" >&2; status=1; }
  fi
done
exit $status
