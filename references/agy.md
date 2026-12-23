# agy reviewer (Antigravity CLI)

agy has no read-only sandbox, so the review runs through
[scripts/agy-review.sh](../scripts/agy-review.sh). The script:

- copies the change under review into a throwaway clone and runs agy there;
- denies agy's file-write tool on the original checkout, and lets shell
  commands run only inside agy's terminal sandbox;
- fingerprints the original checkout before and after the run;
- deletes the clone when it exits.

Prerequisite: `agy` is on `PATH` and the user has signed in once interactively.

## Model selection

List the model slugs:

```sh
agy models 2>/dev/null | cut -f1
```

Slugs carry the effort as a suffix, for example `gemini-4-neon-high`. Resolve
the request into `--model` and `--effort`:

| User gives | Check that the list contains | Pass |
|---|---|---|
| full slug, e.g. `claude-sonnet-5-5-high` | that slug | `--model <slug>` only |
| base name and effort, e.g. `gemini-4-neon`, `low` | `<base>-<effort>` | `--model <base> --effort <effort>` |
| base name only | `<base>-medium` | `--model <base> --effort medium` |
| no model | nothing | `--effort <effort>` (default `medium`) |

If the user gives a full slug and a different effort, report the conflict
instead of picking one. If the check fails, return the matching slugs, or the
whole list, instead of guessing.

## Write the review request

agy does not read the prompt from stdin, so write it to a file outside the
repository, for example under `mktemp -d`. Besides the review lens from
SKILL.md, state:

- the target: "Review the uncommitted changes: run `git status` and
  `git diff HEAD`, and treat untracked files as new files", or "Review
  `git diff <base>...HEAD`";
- that this is a disposable copy of the repository and the task is review
  only: do not modify files;
- that the reply must contain the findings only, citing files by
  repository-relative path (the clone's absolute path is deleted after the
  run).

If the response still links into the temporary clone, rewrite those links as
repository-relative paths before returning the findings.

## Run

The script picks the mode from where it runs:

| Where | Mode |
|---|---|
| in an `hc` (herdr-core) terminal | interactive: the review shows on screen, the user can steer it, and later rounds go to the same agent |
| anywhere else, for example when `hc` is not installed | headless: prints one JSON envelope at the end |

Use `hc` whenever it is available. Run `hc` outside any sandbox, because it
writes its core lock.

### Interactive, with hc

1. Launch it from inside the repository being reviewed:

   ```sh
   hc run --bg --name review-<topic> --cwd <repo> -- \
     sh <skill-dir>/scripts/agy-review.sh [--base <ref>] [--model <model>] [--effort <effort>] <prompt-file>
   ```

2. `hc wait review-<topic>`. The first stop is normally `status: blocked` on
   agy's question whether to trust the folder. Read the screen; if it asks that
   about the temporary clone, press `hc keys review-<topic> enter`.
3. `hc wait` again until `status` is `done`: after each `reason: timeout`, and
   after an `idle` that comes before the prompt is on screen. Do not sleep or
   poll. A later `blocked` is a permission question: read it and ask the user.
4. Read the findings with `hc read --lines 400 review-<topic>`.
5. For the next round, bring the clone up to date, then send to the same agent.
   `hc get review-<topic>` gives the clone's path in the label `hc_resume.cwd`:

   ```sh
   git -C <clone> fetch <repo> HEAD && git -C <clone> checkout --detach FETCH_HEAD
   hc send --wait review-<topic> "<what changed, what to recheck>"
   ```

   For uncommitted changes, reset the clone with `git -C <clone> checkout -- .`
   and apply the output of `git diff HEAD --binary` there instead.
6. When the review is done, type `/exit` as keys. `hc send` adds a sender tag,
   so agy would take it as a message:

   ```sh
   hc keys review-<topic> / e x i t enter
   hc wait review-<topic>
   ```

   The script then checks the original checkout and deletes the clone. `hc kill`
   also deletes the clone, but skips that check.

### Headless, without hc

Run the script itself with the same arguments, in the harness's background if
it has one. A review can take several minutes, so do not pass a short time
limit. Each round is a new run.

## Read the result

| Mode | Result | Meaning | Do |
|---|---|---|---|
| both | exit 3 | the original checkout changed during the run | if you edited it yourself between rounds, check that `git status` and the diff show only your edits; otherwise tell the user at once. Do not revert anything |
| both | exit 2 | bad arguments or unknown base ref | fix the call or report the ref |
| interactive | `status: done` and findings on screen | round finished | return the findings |
| interactive | `status: error` | e.g. quota exhausted, unknown model | report the screen's error verbatim; do not retry with another model |
| headless | exit 0, `status` is `SUCCESS`, `response` not empty, no `denied_actions` | review finished | return `response` as the findings |
| headless | `response` empty or `denied_actions` present | agy hit a permission prompt it cannot show, and stopped (an MCP tool call is the usual cause; the script allows only agy-fast's read-only tools) | report that the review did not complete; do not present it as "no findings" |
| headless | `status` is `ERROR` | e.g. quota exhausted, unknown model | report `error` verbatim; do not retry with another model |

## Scope notes

- Working-tree reviews include staged, unstaged, and untracked files that are
  not ignored. Ignored files such as `.env` are not copied.
- Submodules are not checked out in the clone.
- The clone copies the full object store, so it takes longer on large
  repositories.
- agy stores the conversation under `~/.gemini/antigravity-cli/conversations/`,
  where `ccusage antigravity` can count it.
