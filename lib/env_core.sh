#!/usr/bin/env bash
# Helpers for reading flat TOML model profiles.
# The parser supports one level of sections with KEY = "value" pairs, which
# keeps the config readable without pulling in a TOML library.

ME_CONFIG="${MODEL_ENV_CONFIG:-}"

me_trim() {
  local text="$1"
  text="${text#"${text%%[![:space:]]*}"}"
  text="${text%"${text##*[![:space:]]}"}"
  printf '%s' "$text"
}

me_strip_comment() {
  local line="$1"
  printf '%s' "${line%%#*}"
}

me_config_path() {
  local root="$1"
  if [ -n "$ME_CONFIG" ]; then
    printf '%s' "$ME_CONFIG"
    return 0
  fi
  printf '%s/conf/models.toml' "$root"
}

me_list_profiles() {
  local cfg="$1" line section
  while IFS= read -r line || [ -n "$line" ]; do
    line="$(me_strip_comment "$line")"
    line="$(me_trim "$line")"
    if [ -z "$line" ]; then
      continue
    fi
    case "$line" in
      \[*\])
        section="${line#\[}"
        section="${section%\]}"
        printf '%s\n' "$(me_trim "$section")"
        ;;
    esac
  done < "$cfg"
}

me_profile_keys() {
  local cfg="$1" want="$2" line section
  section=""
  while IFS= read -r line || [ -n "$line" ]; do
    line="$(me_strip_comment "$line")"
    line="$(me_trim "$line")"
    if [ -z "$line" ]; then
      continue
    fi
    case "$line" in
      \[*\])
        section="${line#\[}"
        section="${section%\]}"
        section="$(me_trim "$section")"
        continue
        ;;
    esac
    if [ "$section" = "$want" ]; then
      printf '%s\n' "$line"
    fi
  done < "$cfg"
}

me_profile_exists() {
  local cfg="$1" profile="$2" name
  while IFS= read -r name; do
    if [ "$name" = "$profile" ]; then
      return 0
    fi
  done <<< "$(me_list_profiles "$cfg")"
  return 1
}

me_profile_value() {
  local cfg="$1" profile="$2" key="$3" line name value
  while IFS= read -r line; do
    if [ -z "$line" ]; then
      continue
    fi
    name="$(me_trim "${line%%=*}")"
    if [ "$name" != "$key" ]; then
      continue
    fi
    value="$(me_trim "${line#*=}")"
    value="${value%\"}"
    value="${value#\"}"
    printf '%s' "$value"
    return 0
  done <<< "$(me_profile_keys "$cfg" "$profile")"
  return 1
}

me_emit_exports() {
  local cfg="$1" profile="$2" line name value
  while IFS= read -r line; do
    if [ -z "$line" ]; then
      continue
    fi
    name="$(me_trim "${line%%=*}")"
    value="$(me_trim "${line#*=}")"
    value="${value%\"}"
    value="${value#\"}"
    printf 'export %s=%s\n' "$name" "$value"
  done <<< "$(me_profile_keys "$cfg" "$profile")"
}

me_detect_profile() {
  local dir="$1" file value
  if [ -n "${MODEL_ENV_PROFILE:-}" ]; then
    printf '%s' "$MODEL_ENV_PROFILE"
    return 0
  fi
  file="$dir/.modelenv"
  if [ -f "$file" ]; then
    value=""
    IFS= read -r value < "$file" || value=""
    value="$(me_trim "$value")"
    if [ -n "$value" ]; then
      printf '%s' "$value"
      return 0
    fi
  fi
  printf 'default'
}
