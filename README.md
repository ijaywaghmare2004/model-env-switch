# model-env-switch

Per-project model environment switching. `bin/model-env` reads a flat TOML
profile file, exports the matching keys, and fires optional hook scripts so
a checkout can pin its own endpoint, model name and sampling temperature.

## Quick start

```sh
git clone https://github.com/ijaywaghmare2004/model-env-switch
cd model-env-switch

bin/model-env list
eval "$(bin/model-env use edge)"
bin/model-env run backup-nightly -- python -m jobs.summarize
```

`use` prints `export` lines, so evaluate them in the current shell. Pass
`--write` to pin the chosen profile in `.modelenv` for later sessions.

## Commands

| Command | Arguments | Purpose |
| --- | --- | --- |
| `list` | none | print every profile in the config |
| `show` | `[profile]` | print raw `KEY = "value"` pairs |
| `use` | `[profile] [--write]` | emit exports, optionally pin the profile |
| `run` | `<profile> -- <cmd>` | apply the profile and run a command |
| `doctor` | none | report config path, profile count, hook directory |

Global option `--config <path>` goes before the command and replaces the
default `conf/models.toml` lookup. `MODEL_ENV_CONFIG` does the same from the
environment.

## Resolution order

1. explicit profile argument
2. `MODEL_ENV_PROFILE` environment variable
3. first line of `./.modelenv`
4. the `default` profile

## Sample session

```sh
$ bin/model-env show edge
MODEL_NAME = "llama3.1:8b"
MODEL_TEMPERATURE = "0.1"

$ eval "$(bin/model-env use edge)"
model-env: pre hook for edge
$ printf '%s\n' "$MODEL_NAME"
llama3.1:8b
```

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | command completed |
| `1` | config or profile not found |
| `2` | usage error, such as a missing command |

## Hooks

`hooks/<profile>/pre.sh` and `hooks/<profile>/post.sh` run around the profile
switch. Hooks must be executable; anything else is skipped with a warning on
stderr. Each hook sees `MODEL_ENV_PROFILE` in its environment.

## Tests

```sh
bash tests/test_model_env.sh
```
