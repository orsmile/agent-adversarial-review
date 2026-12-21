# Codex reviewer

## Model selection

List the runtime model catalog as slugs only:

```sh
command codex debug models | jq -r '.models[].slug'
```

If `jq` is unavailable, use another local JSON parser but keep only the model slugs.

## Run Codex

Launch Codex with `hc run --bg` (herdr-core), whatever harness you run in.
Start one interactive agent per change under review and keep it for every
later round. A one-shot `codex exec` rereads the repository and the diff each
round, so it costs more tokens. Run `hc` outside any sandbox, because it
writes its core lock.

1. Write the review request to a file outside the repository, for example
   under `mktemp -d`. The request must ask for the full findings in the final
   answer, and for a last line of `AGREE` or `OBJECT`. A read-only Codex cannot
   write a findings file or run `hc send`.
2. Launch from the repository being reviewed, with a name that identifies the
   change:

   ```sh
   hc run --bg --name review-<topic> --cwd <repo> codex \
     --sandbox read-only \
     --config 'model_reasoning_effort="<effort>"' \
     "Read <request-file> and do the review it asks for. Do not modify files or start agents."
   ```

   Check `first_message.sent` in the output. If it is false, read the screen
   (`hc read review-<topic>`) before you send again: a trust dialog may need
   `hc keys review-<topic> down enter`.
3. Collect the result: `hc wait review-<topic>`, again after each
   `reason: timeout`, then `hc read --lines 400 review-<topic>`. Do not sleep or
   poll.
4. For the next round, send to the same terminal:
   `hc send review-<topic> "<what changed, what to recheck>"`, then wait and
   read again. Do not launch a second agent for the same change.
5. When the review is done, end the agent with `hc kill review-<topic>`.

Do not pass `--ephemeral`: it skips writing the session file under `~/.codex/sessions/`, which is what usage trackers such as ccusage read.

When the user specifies a verified model, add:

```sh
--model "<model>"
```

Otherwise inherit the user's Codex model.

If Codex reports that its quota ran out, stop and tell the user. Send the next
round only at the time the user names.
