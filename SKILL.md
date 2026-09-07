---
name: codex-adversarial-review
description: Run Codex as a lightweight adversarial second-opinion reviewer for code changes, with configurable reasoning effort and model.
---

# Codex Adversarial Review

Use Codex CLI to challenge whether a code change is safe to ship.

Default to the user's configured Codex model and `medium` reasoning effort. Accept explicit overrides for model, effort, base ref, and review focus.

Review the current working-tree changes unless a base ref is specified. For a base ref, review `<base>...HEAD`.

Ask Codex to look for material risks in:

- correctness and violated invariants
- concurrency, ordering, lifetime, and ownership
- retries, partial failure, rollback, and idempotency
- malformed or degraded states, timeouts, and dependency failures
- compatibility, migrations, ABI/API changes, and version skew
- hidden assumptions and realistic production failure modes

Inspect surrounding code when it materially affects a finding.

Ground every finding in repository evidence and a concrete failure scenario. Explain the likely impact and practical fix. Report only material findings; omit style-only and speculative comments. Prefer fewer high-confidence findings.

If the user provides a focus, give it additional priority without excluding other material issues.

Run Codex from the repository being reviewed:

```sh
codex exec \
  --sandbox read-only \
  --ephemeral \
  --config 'model_reasoning_effort="<effort>"' \
  -
```

Send the review request through stdin.

When the user specifies a model, add:

```sh
--model "<model>"
```

Otherwise inherit the user's Codex model.

Do not change the user's Codex configuration. Do not silently substitute a different model or effort.

Review only; do not modify the repository.

Return Codex's findings as the result.
