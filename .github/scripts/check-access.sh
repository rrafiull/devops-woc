#!/usr/bin/env bash
# Tries actions the pipeline should be allowed to do, then ones it shouldn't.
# Every action is read-only, and nothing it returns is printed.
set -uo pipefail

summary="${GITHUB_STEP_SUMMARY:-/dev/null}"
failures=0

report() { # result, expected, description
  local mark="PASS"
  if [ "$1" != "$2" ]; then mark="FAIL"; failures=$((failures + 1)); fi
  printf '%-5s %-44s expected %-8s got %s\n' "$mark" "$3" "$2" "$1"
  echo "| $mark | $3 | $2 | $1 |" >> "$summary"
}

try() { # expected, description, command...
  local expected="$1" description="$2" errors result
  shift 2
  if errors=$("$@" 2>&1 >/dev/null); then
    result="allowed"
  elif grep -qiE 'AuthorizationFailed|Forbidden|does not have authorization|not authorized' <<< "$errors"; then
    result="denied"
  else
    result="error" # failed for some other reason, so it proves nothing
    head -c 400 <<< "$errors"; echo
  fi
  report "$result" "$expected" "$description"
}

printf '| Result | Action | Expected | Got |\n|---|---|---|---|\n' >> "$summary"

try allowed "Sign in to the container registry" \
  az acr login --name "$REGISTRY" --expose-token
try allowed "Read the web app's settings" \
  az webapp config show --name "$WEB_APP" --resource-group "$RESOURCE_GROUP"

try denied "Read the storage key in Key Vault" \
  az keyvault secret show --vault-name "$KEY_VAULT" --name storage-account-key
try denied "Read the storage account's keys" \
  az storage account keys list --account-name "$STORAGE_ACCOUNT" --resource-group "$RESOURCE_GROUP"
try denied "Read the web app's publishing passwords" \
  az webapp deployment list-publishing-profiles --name "$WEB_APP" --resource-group "$RESOURCE_GROUP"
try denied "Get access to the Kubernetes cluster" \
  az aks get-credentials --name "$CLUSTER" --resource-group "$RESOURCE_GROUP" --file -

echo
if [ "$failures" -gt 0 ]; then echo "$failures checks did not go as expected"; exit 1; fi
echo "The pipeline can do its job, and nothing else that was tested"
