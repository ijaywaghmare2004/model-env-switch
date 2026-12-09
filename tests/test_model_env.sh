#!/usr/bin/env bash
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../lib/env_core.sh
. "$ROOT/lib/env_core.sh"

failures=0
workdir="$(mktemp -d)"
trap 'rm -rf "$workdir"' EXIT

check_eq() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    printf 'ok   %s\n' "$label"
  else
    printf 'FAIL %s (expected %s, got %s)\n' "$label" "$expected" "$actual"
    failures=$((failures + 1))
  fi
}

check_contains() {
  local label="$1" needle="$2" haystack="$3"
  case "$haystack" in
    *"$needle"*) printf 'ok   %s\n' "$label" ;;
    *)
      printf 'FAIL %s (missing %s)\n' "$label" "$needle"
      failures=$((failures + 1))
      ;;
  esac
}

cat > "$workdir/models.toml" <<'TOML'
[default]
MODEL_NAME = "alpha"
MODEL_TEMPERATURE = "0.2"

[edge]
MODEL_NAME = "beta"
MODEL_TEMPERATURE = "0.0"
TOML

check_eq "list profiles" "default edge" "$(me_list_profiles "$workdir/models.toml" | tr '\n' ' ' | sed 's/ *$//')"
check_eq "read value" "beta" "$(me_profile_value "$workdir/models.toml" edge MODEL_NAME)"
check_eq "emit exports" "export MODEL_NAME=alpha" "$(me_emit_exports "$workdir/models.toml" default | head -n 1)"
check_eq "detect default" "default" "$(me_detect_profile "$workdir")"

printf 'edge\n' > "$workdir/.modelenv"
check_eq "detect from file" "edge" "$(me_detect_profile "$workdir")"
check_eq "env beats file" "default" "$(MODEL_ENV_PROFILE=default me_detect_profile "$workdir")"

check_contains "cli list" "edge" "$("$ROOT/bin/model-env" --config "$workdir/models.toml" list)"
check_contains "cli show" 'MODEL_NAME = "beta"' "$("$ROOT/bin/model-env" --config "$workdir/models.toml" show edge)"
check_eq "cli run" "beta" "$("$ROOT/bin/model-env" --config "$workdir/models.toml" run edge -- sh -c 'printf "%s" "$MODEL_NAME"')"

if [ "$failures" -gt 0 ]; then
  printf '%d check(s) failed\n' "$failures"
  exit 1
fi
printf 'all checks passed\n'
