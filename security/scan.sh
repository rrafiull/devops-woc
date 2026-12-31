#!/usr/bin/env bash
# Scans FileVault with OWASP ZAP before and after the security fixes.
# Reports are saved in security/reports.
set -euo pipefail
cd "$(dirname "$0")"

docker compose up -d --build --wait before after

for version in before after; do
  echo "Scanning the version $version the fixes"
  docker compose run --rm -e NAME="$version" -e TARGET="http://$version:3000" zap
done

echo "Done. Open security/reports/zap-before.html and zap-after.html"
