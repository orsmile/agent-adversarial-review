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

Launch it with `hc run --bg` (herdr-core), whatever harness you run in, from
inside the repository being reviewed. Run `hc` outside any sandbox, because
it writes its core lock:

```sh
hc run --bg --name review-<topic> --cwd <repo> -- \
  sh <skill-dir>/scripts/agy-review.sh [--base <ref>] [--model <model>] [--effort <effort>] <prompt-file>
```

A review can take several minutes. Wait with `hc wait review-<topic>` (again
after each `reason: timeout`; the script is a plain program, so the wait ends
when it exits), then read its output with `hc read --lines 400 review-<topic>`.
Do not pass a short time limit, and do not sleep or poll. The script is
headless, so each round is a new run.

## Read the result

The script prints agy's JSON envelope on stdout.

| Result | Meaning | Do |
|---|---|---|
| exit 0, `status` is `SUCCESS`, `response` not empty, no `denied_actions` | review finished | return `response` as the findings |
| `response` empty or `denied_actions` present | agy hit a permission prompt it cannot show in headless mode, and stopped (an MCP tool call is the usual cause; the script allows only agy-fast's read-only tools) | report that the review did not complete; do not present it as "no findings" |
| `status` is `ERROR` | e.g. quota exhausted, unknown model | report `error` verbatim; do not retry with another model |
| exit 3 | the original checkout changed during the run | tell the user at once and show `git status`; do not revert anything |
| exit 2 | bad arguments or unknown base ref | fix the call or report the ref |

## Scope notes

- Working-tree reviews include staged, unstaged, and untracked files that are
  not ignored. Ignored files such as `.env` are not copied.
- Submodules are not checked out in the clone.
- The clone copies the full object store, so it takes longer on large
  repositories.
- agy stores the conversation under `~/.gemini/antigravity-cli/conversations/`,
  where `ccusage antigravity` can count it.
