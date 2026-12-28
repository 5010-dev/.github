# CI and promotion checks

- Standard version: `2026.12`
- Scope: active buildable repositories using the standard branch model

The organization sets the required outcomes. Each repository owns the commands,
workflow and release decisions that establish them. Follow an accepted
[branch exception](../../../CONTRIBUTING.md#branch-roles) for other topologies.
The [hosting profile](../../guides/github-hosting-capabilities.md) maps these
outcomes to GitHub controls.

## Local and hosted validation

- Developers and agents SHOULD iterate locally with targeted tests and
  `just check`, group related fixes and push a reviewable change. Preserve tests
  that depend on the hosted environment. A local pass cannot substitute for
  a required remote result.
- A repository MUST avoid running the same quality suite on both a work-branch
  push and its PR. PR validation MUST verify the target base, test the
  integration of the PR head with that base and record the base and
  integration SHAs. A head-only result is insufficient.
- Cancel superseded quality runs for the same PR. A newer `dev` run MAY replace
  an earlier one only if it covers the full outstanding change and no
  per-commit result is needed. Do not cancel required `main` checks, publication,
  deployment or prerelease authorization this way.
- When investigating failures, preserve the original result. Retry only the
  affected checks for a transient failure after confirming the input and lack
  of side effects. Follow the owning release procedure for publication recovery.

## Validate the promotion candidate

Every repository in scope MUST provide a distinct promotion check. New
repositories need it for their first promotion. Existing repositories MUST
include it in their [CI adoption](../../guides/adopting-developer-tooling.md#4-own-ci-release-and-security-behavior)
change. The check applies from that `dev` push, including its own promotion.
Until then, keep every existing gate and verify successful validation of the
landed candidate and full range against both remote tips during promotion
review. Missing evidence still blocks promotion. Publishing this standard
does not activate branch rules.

The check MUST run on `dev` pushes for the actual landed commit, including
direct commits and rebase merges. It MUST verify and record the current
remote `main` SHA, landed `dev` SHA and tested scope in the run. Run the
[canonical gate](command-contract.md#check-and-ci) once per validation.
Preserve required commit-range checks and trusted cache boundaries.

Require that `main` is an ancestor of the candidate. Check every intervening
commit for history rules. The last push and the last successful `dev` commit
MUST NOT replace the remote `main` base. Run all required checks for this
range on the landed SHA. Never credit a previous success from another
validation, even for an identical tree.
If a server change remains unpromoted, a subsequent web or prose edit still
requires server checks on the combined candidate.

Before [fast-forward promotion](../../../CONTRIBUTING.md#promoting-dev-to-main),
the promoter MUST verify the successful run and its scope against both current
remote tips. If either moved, re-establish the result for the new range.
Missing ancestry, commit coverage or required evidence blocks promotion.
Never synthesize a passing check, bypass a protection or add an empty commit to
work around unavailable CI.

## Keep required results meaningful

A required workflow MUST start for every event it gates. Always run the
[canonical gate](./command-contract.md#check-and-ci) and report the final
result. The full suite is the default.

When paths do not determine which checks run, CI needs no tree comparison,
changed-file list, diff statistics or product impact analysis. Existing CI
records of the verified base and candidate SHAs and the full suite result
suffice. A `main` push that always runs the full suite needs only the
verified candidate SHA and full suite result.

Repositories MAY select product checks inside `just ci` and separately named
suites using their existing build tools or reviewed path rules. Keep selection
inside the workflow. Do not create a second dependency graph for CI.

- For selection, verify the range and compare its endpoint trees. Include
  all changes from the target base to the PR integration commit or from
  the current remote `main` to the landed `dev` commit.
- Always run repository-wide checks. Add documentation checks for prose and
  all applicable profile checks for each affected product. Ordinary prose
  alone needs no product checks. An isolated web or server change needs only
  that product and the common checks. Keep any stricter repository requirements.
- Take the union across all changed paths, including deletions and both sides
  of moves. Follow shared contracts, fixtures, dependencies, generated and
  executable inputs through to all affected consumers. Markdown embedded in
  a product build counts as a build input.
- Run the full suite for changes to CI definitions (including selection
  logic) or the common build environment. Do the same for an incomplete
  change list or uncertain impact.
- When selecting by impact, record the verified base and candidate SHAs,
  selected checks and reasons for exclusions or full coverage in the run. See the
  [worked examples](../../golden-path/reference-examples.md#selecting-affected-products).

CI MUST fail if a required revision is missing or mismatched or the required
history is incomplete, even if tests pass. When selecting checks, a failed
comparison, failed selector or missing decision MUST also block success.

Use a single unconditional job when possible. With multiple jobs the final
check MUST run even on dependency failure and verify every expected result
and any selection. Require success for common work and each selected check,
including every selected matrix leg. Only explicitly excluded jobs may be
skipped. Failed, cancelled, missing, neutral or skipped required work MUST
block success. Do not mask failures with `continue-on-error`.

## Protect the update and the release

On GitHub where supported, maintainers MUST protect `dev` and `main` against
deletion, force pushes and merge commits. Restrict `main` updates to authorized
promoters. Require the promotion result on the exact SHA once the repository
emits it and the [hosting checks](../../guides/github-hosting-capabilities.md#github-branch-rules-for-standard-repositories)
confirm the rule works. Keep update permission separate from checks and
history protection, with no bypass for
the latter. Use distinct, stable check names and bind the expected app.
A matching check name and app cannot prove workflow contents, range or branch
origin. Review changes to these controls and verify the promotion source.

Keep permitted direct `dev` commits. For PR-only integration require rebase
merge and a successful PR result. Require an up-to-date branch when that result
is the sole integration proof or authorizes publication. Preserve the
[protected package-tag profile](../release-versioning/protected-package-tag.md)
where selected. Only an eligible checked PR merge into protected `dev` can
authorize its prerelease.

Keep release validation on `main`. Retain change evidence for path-based
publication or deployment decisions even when CI runs the full suite.
A parallel workflow triggered by the same push provides no ordering. Put
mandatory release checks on the dependency path before version reservation,
publication or deployment, including manual entry points. Use explicit job
dependencies such as `needs` and separate permissions. A single check on that
path MAY satisfy both quality and release requirements for the same candidate
and scope. Follow the [publication sequence](../release-versioning/automation.md#required-publication-sequence)
for the exact source and artifact. Do not replay the quality suite solely to
report conformance.

## Adoption evidence

First remove redundant triggers. Compare [gross job cost and net charges](ci-runners.md#cost-and-review),
attempts, cancellations and time to a PR result by change type and runner.
Report which checks were omitted, elapsed workflow time and the sum of job
durations separately. Parallel work can increase that sum without delaying the
result. Distinguish measured runs from simulations and billing evidence.
Include abandoned work and repeated checks of long-lived branches. Confirm
that failures still block the relevant action. Keep billing data private.

Record the scope of adoption and any [exceptions](exceptions.md) in the owning
repository. Links to the standard, local workflow and original CI or PR records
can show local choices and evidence without copying policy or run history.
