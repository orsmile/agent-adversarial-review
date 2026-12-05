# Codex reviewer

## Model selection

List the runtime model catalog as slugs only:

```sh
codex debug models | jq -r '.models[].slug'
```

If `jq` is unavailable, use another local JSON parser but keep only the model slugs.

## Run Codex

Run Codex from the repository being reviewed:

```sh
codex exec \
  --sandbox read-only \
  --config 'model_reasoning_effort="<effort>"' \
  -
```

Send the review request through stdin.

Do not pass `--ephemeral`: it skips writing the session file under `~/.codex/sessions/`, which is what usage trackers such as ccusage read.

When the user specifies a verified model, add:

```sh
--model "<model>"
```

Otherwise inherit the user's Codex model.
