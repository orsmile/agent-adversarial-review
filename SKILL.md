---
name: agent-adversarial-review
description: Run Codex or Antigravity CLI (agy) as a lightweight adversarial second-opinion reviewer for code changes, with configurable reasoning effort and model. Use when the user asks for an adversarial review, a second opinion, or a Codex or agy review of a change.
---

# Adversarial Review

Use an external coding agent to challenge whether a code change is safe to ship.

Default to `medium` reasoning effort. Accept explicit overrides for reviewer, model, effort, base ref, and review focus.

Review the current working-tree changes unless a base ref is specified. For a base ref, review `<base>...HEAD`.

Ask the reviewer to look for material risks in:

- correctness and violated invariants
- concurrency, ordering, lifetime, and ownership
- retries, partial failure, rollback, and idempotency
- malformed or degraded states, timeouts, and dependency failures
- compatibility, migrations, ABI/API changes, and version skew
- hidden assumptions and realistic production failure modes

Inspect surrounding code when it materially affects a finding.

Ground every finding in repository evidence and a concrete failure scenario. Explain the likely impact and practical fix. Report only material findings; omit style-only and speculative comments. Prefer fewer high-confidence findings.

If the user provides a focus, give it additional priority without excluding other material issues.

## Choose the reviewer

- **Codex** (default): follow [references/codex.md](references/codex.md).
- **agy** (Antigravity CLI): use it when the user asks for agy or Antigravity. Follow [references/agy.md](references/agy.md).

Do not switch reviewers on your own. If the requested reviewer is not installed or fails, report that instead of running the other one.

## Rules for every reviewer

Launch every reviewer with `hc run --bg` (herdr-core), whatever harness you run in. Do not start it as a foreground command, a shell `&`, `nohup`, or your harness's own background task. The reference for each reviewer gives the command.

When the user specifies a model, verify it against the reviewer's model catalog before starting the review. Match the requested model exactly. If it is unavailable, return the available models instead of starting trial review runs with guessed alternatives.

When no model is specified, inherit the user's configured model for that reviewer.

Do not change the reviewer's configuration. Do not silently substitute a different model or effort.

Review only; do not modify the repository.

Return the reviewer's findings as the result.
