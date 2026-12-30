#!/usr/bin/env bash
# Waits for the new version to go live, then uploads and deletes a small file.
# The upload only works if the app could read the storage key from Key Vault.
set -euo pipefail

SITE_URL="${SITE_URL:-https://$(az webapp show --name "$WEB_APP" --resource-group "$RESOURCE_GROUP" --query defaultHostName --output tsv)}"
NAME="pipeline-check-${GITHUB_RUN_ID:-local}"

echo "Waiting for version $GITHUB_SHA at $SITE_URL"
for attempt in $(seq 1 40); do
  live=$(curl -s --max-time 10 -o /dev/null -D - "$SITE_URL/" | tr -d '\r' | awk 'tolower($1) == "x-app-version:" {print $2}' || true)
  [ "$live" = "$GITHUB_SHA" ] && break
  if [ "$attempt" = 40 ]; then
    echo "::error::The new version did not start in time (last seen: ${live:-no response})"
    exit 1
  fi
  sleep 10
done
echo "The new version is live"

file=$(mktemp)
echo "Checked by the pipeline" > "$file"
if ! curl -s --fail --max-time 60 --retry 5 --retry-delay 15 --retry-all-errors -o /dev/null \
  -F "note=$NAME" -F "file=@$file" "$SITE_URL/upload"; then
  echo "::error::The site is up, but uploads fail. Check the storage key in Key Vault"
  exit 1
fi

curl -s --fail "$SITE_URL/files" | jq -r --arg name "$NAME" '.[] | select(.name == $name) | .key' |
  while read -r key; do curl -s --fail -X DELETE -o /dev/null "$SITE_URL/files/$key"; done
echo "Upload and delete both work"
