# agent-adversarial-review

Formerly `codex-adversarial-review`.

A lightweight adversarial code-review skill that runs Codex, Antigravity CLI (`agy`) or Claude Code as the reviewer, with configurable reasoning effort and model selection.

Use it as a cheap second opinion when you want another coding agent to challenge a change for correctness, hidden assumptions, failure modes, and production risks without running a heavy multi-agent review workflow.

## Install

```sh
npx skills add orsmile/agent-adversarial-review
```

[herdr-core](https://github.com/herdrdev/herdr-core) (`hc`) is recommended, not
required. With `hc` on `PATH`, the reviewer runs in a terminal that you can
watch and steer. Without it, the skill runs the reviewer's non-interactive
command and shows the findings at the end.

### Upgrading from codex-adversarial-review

`npx skills update` cannot follow the rename and fails with
`No matching skills found`. Remove the old skill and install the new one:

```sh
npx skills remove codex-adversarial-review -g
npx skills add orsmile/agent-adversarial-review -g
```

For a project-level install, drop `-g` from both commands.

## Usage

Examples:

```text
Run agent-adversarial-review using gpt-5.6-luna with medium effort.
```

```text
Run agent-adversarial-review using gpt-5.6-terra with high effort.
```

```text
Run agent-adversarial-review against main, focusing on concurrency and lifetime.
```

```text
Run agent-adversarial-review with agy using gemini-4-neon with high effort.
```

```text
Run agent-adversarial-review with Claude Code using opus with high effort.
```

## Model validation

When a model is explicitly requested, the skill checks the reviewer's model catalog before starting the review.

For Codex it uses a compact slug-only listing:

```sh
codex debug models | jq -r '.models[].slug'
```

For agy it uses `agy models 2>/dev/null | cut -f1`. Claude Code has no such
listing, so the skill checks a full model name with one tiny request.

This avoids wasting review attempts on unavailable model names.

## Defaults

- reviewer: Codex (agy or Claude Code when you ask for it)
- launch: `hc run --bg` when `hc` is installed; the reviewer stays one
  interactive agent for all rounds of a review. Without `hc`, Codex and Claude
  Code resume their session for a later round, and agy starts a new run
- reasoning effort: `medium`
- target: current working-tree changes
- sandbox: read-only (Codex); disposable clone (agy, see below); no edit tools
  and a sandbox that cannot write to the repository (Claude Code)
- session: persisted (so ccusage can count usage)
- behavior: review only

If no model is explicitly specified, the reviewer's configured model is used.

## agy reviewer

agy has no read-only mode, so `scripts/agy-review.sh` runs it in a throwaway
clone of the repository that contains the change under review. agy's
file-write tool is denied on the original checkout, shell commands run inside
agy's terminal sandbox, and the script fails with exit code 3 if the original
checkout changed during the run. Model slugs come from `agy models`; see
[references/agy.md](references/agy.md).

The script needs a POSIX shell, `git`, and `tar` (Git Bash on Windows).

The skill deliberately stays small: the reviewer handles repository exploration and review; the skill supplies the adversarial review lens and per-run configuration.
