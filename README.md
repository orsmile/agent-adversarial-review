# codex-adversarial-review

A lightweight Codex adversarial code-review skill with configurable reasoning effort.

Use it as a cheap second opinion from Codex when you want a coding agent to challenge a change for correctness, hidden assumptions, failure modes, and production risks without running a heavy multi-agent review workflow.

## Install

```sh
npx skills add orsmile/codex-adversarial-review
```

## Usage

Examples:

```text
Run codex-adversarial-review.
```

```text
Run codex-adversarial-review with high effort.
```

```text
Run codex-adversarial-review against main, focusing on concurrency and lifetime.
```

```text
Run codex-adversarial-review using <model> with medium effort.
```

## Defaults

- Codex model: inherit the user's configured model
- reasoning effort: `medium`
- target: current working-tree changes
- sandbox: read-only
- session: ephemeral
- behavior: review only

The skill deliberately stays small: Codex handles repository exploration and review; the skill supplies the adversarial review lens and per-run configuration.
