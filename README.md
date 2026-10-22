# codex-adversarial-review

A lightweight Codex adversarial code-review skill with configurable reasoning effort and model selection.

Use it as a cheap second opinion from Codex when you want a coding agent to challenge a change for correctness, hidden assumptions, failure modes, and production risks without running a heavy multi-agent review workflow.

## Install

```sh
npx skills add orsmile/codex-adversarial-review
```

## Usage

Examples:

```text
Run codex-adversarial-review using gpt-5.6-luna with medium effort.
```

```text
Run codex-adversarial-review using gpt-5.6-terra with high effort.
```

```text
Run codex-adversarial-review against main, focusing on concurrency and lifetime.
```

## Model validation

When a model is explicitly requested, the skill checks the current Codex runtime model catalog before starting the review.

It uses a compact slug-only listing:

```sh
codex debug models | jq -r '.models[].slug'
```

This avoids wasting review attempts on unavailable model names.

## Defaults

- reasoning effort: `medium`
- target: current working-tree changes
- sandbox: read-only
- session: persisted (so ccusage can count usage)
- behavior: review only

If no model is explicitly specified, the user's configured Codex model is used.

The skill deliberately stays small: Codex handles repository exploration and review; the skill supplies the adversarial review lens and per-run configuration.
