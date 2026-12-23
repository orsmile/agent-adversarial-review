# Claude Code reviewer

## Model selection

Claude Code has no command that lists its models. The aliases `opus`, `sonnet`
and `haiku` always name the latest model of that family. Check a full model
name with one tiny request before the review:

```sh
claude -p --model "<model>" --tools= "Reply OK" < /dev/null
```

If it answers that there is an issue with the selected model, report that
instead of guessing another name.

## Write the review request

Write the request to a file outside the repository, for example under
`mktemp -d`. The request must ask for the full findings in the final answer,
and for a last line of `AGREE` or `OBJECT`.

Beside it, write `settings.json` with the absolute path of the repository. It
makes the repository read-only for shell commands, whatever commands the
user's own settings allow. In a git worktree, also list the path that
`git rev-parse --path-format=absolute --git-common-dir` prints:

```json
{
  "sandbox": {
    "enabled": true,
    "failIfUnavailable": true,
    "autoAllowBashIfSandboxed": true,
    "allowUnsandboxedCommands": false,
    "filesystem": { "denyWrite": ["<repo>"] }
  }
}
```

If Claude Code reports that its sandbox cannot start on this machine, tell the
user. Do not drop the setting: without it, a shell command can change the
repository.

Both modes below use these options. Keep the `=` in `--tools=`, or the option
takes the prompt as a tool name:

```sh
--effort <effort> --permission-mode dontAsk --tools=Bash,Read,Grep,Glob \
  --strict-mcp-config --settings <dir>/settings.json
```

Add `--model "<model>"` when the user specifies one. Otherwise inherit the
user's Claude Code model.

## With hc

Start one interactive agent per change under review and keep it for every
later round. Run `hc` outside any sandbox, because it writes its core lock.

1. Launch from the repository being reviewed:

   ```sh
   hc run --bg --name review-<topic> --cwd <repo> claude <options> "$(cat <request-file>)"
   ```

2. `hc wait review-<topic>`. If `status` is `blocked`, read the screen: in a
   folder Claude Code has not seen, it asks whether to trust the folder. If it
   names the repository under review, press `hc keys review-<topic> down enter`.
3. `hc wait` again until `status` is `done`: after each `reason: timeout`, and
   after an `idle` that comes before the review started. Do not sleep or poll.
4. Read the findings with `hc read --lines 400 review-<topic>`.
5. For the next round, send to the same agent, then read again:
   `hc send --wait review-<topic> "<what changed, what to recheck>"`.
6. When the review is done, end the agent with `hc kill review-<topic>`.

## Without hc

Choose the session ID, so that a later round can resume the session instead of
rereading the repository:

```sh
id=$(uuidgen)
claude -p --session-id "$id" <options> "$(cat <request-file>)" < /dev/null
# next round
claude -p --resume "$id" <options> "<what changed, what to recheck>" < /dev/null
```

Run it from the repository being reviewed. It prints the findings when it
ends; a non-zero exit status or an empty answer means that the review did not
complete.

If Claude Code reports that a usage limit is reached, stop and tell the user.
