#!/usr/bin/env bash
# Example pre hook: announce the profile before it is exported.
set -euo pipefail
printf 'hook: activating model profile %s\n' "${MODEL_ENV_PROFILE:-unknown}" >&2
