#!/usr/bin/env bash
# Hook discovery and execution for model-env.

me_hook_path() {
  local root="$1" profile="$2" stage="$3"
  printf '%s/hooks/%s/%s.sh' "$root" "$profile" "$stage"
}

me_run_hook() {
  local root="$1" profile="$2" stage="$3" hook
  hook="$(me_hook_path "$root" "$profile" "$stage")"
  if [ ! -f "$hook" ]; then
    return 0
  fi
  if [ ! -x "$hook" ]; then
    printf 'model-env: hook %s is not executable, skipping\n' "$hook" >&2
    return 0
  fi
  printf 'model-env: %s hook for %s\n' "$stage" "$profile" >&2
  ( cd "$root" && MODEL_ENV_PROFILE="$profile" "$hook" )
}
