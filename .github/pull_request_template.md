<!--
Thanks for contributing to openshift_lab.assisted_installer.
Requirements and workflow: CONTRIBUTING.md. Scope and idempotency model: DESIGN.md.
CI already enforces sanity, unit tests, coverage >= 90%, lint, the collection
build, and secret scanning, so they are not repeated below.
-->

## What & why

<!-- What does this change and why? Link the issue: Closes #___ -->

## Checklist

- [ ] Changelog fragment added in `changelogs/fragments/` for user-facing changes
      (or N/A)

### Module PRs (delete this section if no module changed)

Module: ______  Idempotency class: info / state / action (DESIGN.md §4)

- [ ] Behaviour matches the idempotency class; state modules exclude write-only
      fields (e.g. `pull_secret`) from drift and fail on immutable-field changes
      before writing
- [ ] Parameters and response shapes verified against the OpenAPI spec
- [ ] Uses the shared `module_utils` client (no HTTP or auth code of its own);
      secret parameters are `no_log=True`
- [ ] Tests: idempotency runs the action twice (2nd run `changed=False`);
      check-mode asserts no write; guard tests hit the real error condition
- [ ] `EXAMPLES` are thorough for the module kind (info / state / action)
- [ ] If the ansible-core support matrix changed: `meta/runtime.yml`, the CI
      matrix, and `tests/sanity/ignore-*.txt` are in sync
