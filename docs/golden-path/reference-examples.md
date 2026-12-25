# Golden Path reference examples

These examples are deliberately small. Copy only the applicable file or part,
replace the named choices, and commit the result as repository-owned source.
They are not generated assets and are not updated by a central release. The
governance repository parses the linked YAML and TOML files with standard
language parsers and the Just files with Just itself; it does not execute their
recipes or validate a consumer repository.

## Exact toolchain selector

Choose exact versions from the applicable profile and runtime-support catalog.
Do not paste the angle-bracket tokens unchanged.

Start from the syntax-checked
[Node toolchain selector](./examples/toolchain-node.toml).

Replace `node` with or add `go`, `uv`, Rust support tools, IaC CLIs, and workflow
linters only when the repository uses them. The native runtime declaration must
agree with this selector.

## Root Just façade

Use native commands rather than copying their semantics into a central wrapper.
These compact examples show the command shape, not a universal build graph.

Start from the syntax-checked [Node.js/TypeScript](./examples/node.just),
[Go](./examples/go.just), or [Python](./examples/python.just) Just example.

Here `scripts/pnpm` is a repository-owned, reviewed userland bootstrap that
derives the exact pnpm version from `package.json#packageManager` and verifies
what it executes. Keep an equivalent mechanism if the repository uses another
path; do not assume bundled Corepack or add pnpm as an independent mise pin.

Adjust source paths, artifact builds, supported-runtime matrices, race or native
extension lanes, and credentialed tests to the real repository. Never represent
an unavailable capability with a successful no-op.

For a polyglot repository, keep those recipes in repository-local modules and
let the root `check` and `ci` call each applicable module. Do not merge native
locks or make one package manager authoritative over another.

## Repository-owned canonical CI

Pin reviewed actions to immutable commit SHAs. This example runs the canonical
gate exactly once; add repository-specific permissions, auth, service, matrix,
and release steps only when required.

Start from the syntax-checked
[repository-owned canonical CI example](./examples/canonical-ci.yml).

Replace `<EXACT_MISE_VERSION>` in `with.version` with a repository-validated,
exact mise release that satisfies the root `mise.toml` `min_version`. Confirm
that its release asset is available for the CI runner platform. The action SHA
pins the installer code; `with.version` pins the mise executable it installs.
Omitting `with.version` makes that executable follow the latest release even
when the action SHA and `mise.lock` are fixed.

Review action and mise version pins at adoption time and update them through
reviewable repository changes. A central conformance workflow must not call
this workflow or run `just ci` again.

Use the [CI and promotion checks](../standards/developer-tooling/ci-workflows.md)
and [hosting profile](../guides/github-hosting-capabilities.md) together. The
example uses one job per event. A PR tests the default integration ref. A
`dev` push loads history, checks ancestry, records the full range and runs
`Promotion CI` on the actual candidate. `Main quality` is a distinct result.
Keep repository-specific checks over the full commit range where applicable.
Set the timeout from actual clean runs. Use the example's cache writes only when
both push branches have trusted producers. Otherwise disable writes and review
the [cache contract](../standards/developer-tooling/build-hygiene.md#cache-contract).
Do not let a release depend on a parallel workflow finishing first.

For PRs opened against another branch, check the
[security PR routing case](#security-pr-routing) before requiring `PR quality`.

### When there are several required jobs

Move the stable required name to a final job. Give the canonical job its own
distinct name. For example, `quality` runs `just ci` and emits a conservative
`browser` selection of `true` or `false`. Its `browser` dependent runs the
separately named suite only for `true`. Add the
[verdict job](./examples/ci-verdict.yml) under `jobs` and include every
required dependency. No duplicate quality run is necessary.

Test the combined candidate when a failed code change is followed by prose.
Ensure selected but skipped jobs, missing selection and upstream cancellation
cannot produce a successful verdict. A single required job needs no aggregator.

## Dependabot starting point

Dependabot is the default adapter when a repository chooses an automated
dependency adapter. Enumerate actual native roots and ecosystems; do not add
entries for absent manifests. The example disables routine version-update pull
requests with `open-pull-requests-limit: 0` while preserving Dependabot security
updates. Its required `schedule` field is not an organization routine cadence
because the example has no positive routine pull-request budget.

Start from the syntax-checked [Dependabot example](./examples/dependabot.yml).

Replace `npm` and `/` with the actual ecosystem and native root. Use one
operational bot owner per dependency surface. Renovate may replace Dependabot
for a documented need; it must not duplicate the same surface.

Automated routine version-update pull requests are a repository opt-in. To
enable them, deliberately choose a positive per-entry limit and a cadence that
fits repository activity, release and deployment effects, test confidence, and
review capacity, then add the repository's routine target branch. Define
compatible groups where they reduce review load, and keep runtime, major,
pre-1.0, base-image, IaC, and release-impacting changes reviewable. The Golden
Path does not prescribe a weekly cadence or numeric budget.

### Security PR routing

Dependabot security-update pull requests are based on the repository's default
branch. The security-only example therefore omits `target-branch`; GitHub states
that an entry with a non-default `target-branch` applies only to version updates.
Preserve alerts and security updates even when routine updates target `dev`. If
the repository's accepted branch model requires retargeting a security pull
request to `dev`, keep that workflow repository-owned, give it only
`pull-requests: write`, authenticate the Dependabot head repository and branch,
and verify final alert closure only after the fixed lock reaches the default
branch. Security work never waits for routine grouping.

The CI example listens for PRs targeting `dev`. Opening against `main` and
changing only the base to `dev` leaves the PR without that check. A base edit
is outside the [default PR events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#pull_request).
Even an explicit `edited` trigger cannot cover a change made with
[`GITHUB_TOKEN`](https://docs.github.com/en/actions/concepts/security/github_token#when-github_token-triggers-workflow-runs).

Before enabling a required PR check, verify that the repository's routing
produces an eligible event on `dev`, such as `synchronize` on a head update
or `reopened`. Complete any required run approval. Confirm the check passed
on the current `dev` integration result. A
[manual dispatch on the head](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks)
cannot satisfy a PR ruleset. If the check is missing, fix the routing before
activation. If already required, hold the merge until it passes.

## Ambiguous native roots

Use this file only when manifests and native workspace files do not make the
roots unambiguous:

Start from the syntax-checked
[ambiguous native-roots example](./examples/native-roots.yml). For several
Pulumi programs in one workspace, see the
[IaC stack defaults](./stack-defaults.md#infrastructure-as-code).

Validate the owned copy against the
[native-root schema](../standards/developer-tooling/schemas/golden-path-native-roots-v1.schema.json).

## Bounded exception record

Keep an exception in repository canonical documentation or an ADR:

```markdown
### Developer Tooling exception: <short name>

- Requirement: <document and section>
- Scope: <exact repository surface>
- Reason and risk: <why and what can fail>
- Compensating control: <current protection>
- Owner: <accountable person or team>
- Approved by: <authority and date>
- Expires: <date>
- Exit condition: <observable condition that removes the exception>
```

An exception is not a central queue item. Its owner closes, renews, or removes it
through the repository's normal review process.
