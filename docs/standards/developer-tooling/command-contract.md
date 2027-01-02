# Developer tooling command contract

- Status: Accepted
- Standard version: `2026.12`
- Contract version: `golden-path/v1`

This contract defines the stable commands that developers and CI use. Native
package managers, build systems, test runners, and repository-local scripts
remain implementation owners; the root Justfile composes them.

## Base commands

Every applicable repository MUST provide a discoverable root `justfile` with:

| Command | Requirement | Semantics |
| --- | --- | --- |
| `just init` | MUST | Repeatedly prepares repository-local dependencies, declared development tools, and hooks. It MUST NOT mutate production/shared state or require production secrets. |
| `just check` | MUST | Runs the canonical local, non-mutating quality gate. It MAY write ignored caches and isolated test artifacts, but MUST NOT modify tracked source or shared external state. |
| `just ci` | MUST | Runs the `check` implementation for the [required scope](#check-and-ci) and adds applicable clean build, package, generated-artifact, or other deterministic CI validation. It MUST NOT deploy, release, or mutate production. |

The following commands become MUST requirements when their capability exists or
the selected profile requires them:

| Command | Required semantics |
| --- | --- |
| `just format` | The explicit source-writing formatter command |
| `just format-check` | Read-only formatting drift detection |
| `just lint` | Read-only lint; automatic fixes use a separate command |
| `just typecheck` | Non-mutating language or project static analysis |
| `just test` | Deterministic default automated test suite |
| `just build` | Local build using the declared toolchain and locked dependencies |

A repository MUST NOT add a successful no-op recipe for a capability it does
not implement.

## `check` and `ci`

- `just check` MUST remain complete for normal local iteration. Pair it
  with focused tests.
  Follow the [risk and coverage criteria](./ci-workflows.md#local-and-hosted-validation)
  for additional checks before submission. Without an explicit CI selection,
  `just ci` MUST run the full gate. Use that default for full local validation
  and for landed changes without verified PR coverage.
- For [lightweight dev integration](./ci-workflows.md#choose-when-to-validate-on-dev),
  repositories MAY compose existing checks in a separate local recipe. Keep
  it non-mutating and fail on missing or failed required work. It establishes
  only integration evidence. Do not narrow `check` or the default `ci` for it.
- `ci` MUST call `check` or the same underlying implementation for the required
  scope. Under the [CI selection rules](./ci-workflows.md#keep-required-results-meaningful),
  a repository MAY omit unaffected products from both the `check` and added CI
  work. Keep common checks and every applicable check, build and matrix for
  selected products. Preserve locked inputs and mandatory release checks.
- Both commands MUST be non-interactive and MUST fail when a required gate is
  not established.
- Formatting, lint fixes, code generation, migrations, deployment, publication,
  destructive integration tests, production smoke tests, and notification are
  separate explicit commands or workflows.
- Quality CI and deployment orchestration MUST remain logically separate so
  their permission, credential, and mutation boundaries are independently
  reviewable. Separate workflow files are the default, but equivalent explicit
  job or reusable-workflow boundaries MAY satisfy this requirement.
- Quality CI SHOULD be thin orchestration that prepares the exact environment
  and calls `just ci`; workflow YAML SHOULD NOT reimplement the quality graph.
- Each canonical quality validation (including PR and promotion) MUST run
  root `just ci` or its exact implementation once, including prose-only
  changes. Execute each required task or [verify a reusable result](./ci-workflows.md#reuse-validation-results)
  within the gate. Reuse changes neither selection nor the required verdict.
- Disjoint parts MAY run in parallel. Use the same implementation and
  combine all parts into one result that requires every selected task and
  matrix leg to succeed. A path match MUST NOT skip the gate.
- External, credentialed, long-running, or destructive suites MUST use
  separately named commands such as `test-e2e` or a namespaced command.

## Command behavior

Applicable commands MUST:

- use repository-local native manifests, locks, and exact toolchain selectors;
- run from a documented working-directory boundary;
- propagate failure without converting missing evidence into success;
- avoid printing secrets, credentials, or personal absolute paths;
- bound polling, retry, and temporary-resource cleanup; and
- remain callable without an editor or developer-specific global configuration.

Commands MAY create ignored caches, virtual environments, build output, coverage
reports, or isolated local test resources when their cleanup and authority
boundaries are explicit.

## Extension commands

Profiles MAY require commands such as `package-check`, `test-race`,
`test-features`, `test-msrv`, `coverage`, or `generate-check`. These are stable
capability interfaces only when the corresponding profile declares them.

Deployment-related `preview`, `deploy`, `destroy`, `drift`, or state-repair
commands are not universal base commands. If provided, they MUST remain
separate from `check` and `ci` and follow the owning deployment contract.
An IaC-native `validate` operation belongs inside the selected profile's
`check`/`ci` implementation unless the repository exposes an additional
diagnostic alias; `just validate` is not a universal façade command.

## Review expectations

Repository review and canonical CI verify:

- the root Justfile and base recipe presence;
- profile-required command presence without successful no-ops;
- non-mutating `check`, `ci`, format-check, lint, and typecheck paths;
- `ci` composition through `check` or its implementation for the required scope;
- separation of deployment/release mutation;
- deterministic repository-local imports, modules, and scripts;
- quality caller workflows' use of `just ci` without a second central quality
  execution.

Rule IDs: `DT-CMD-*`.
