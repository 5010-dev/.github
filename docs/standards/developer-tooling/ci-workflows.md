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
  push and its PR. Prefer the PR's integration result. If CI checks the head
  alone, the repository MUST still verify the integrated change.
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
review. Missing evidence still blocks promotion. Record adoption in the
owning repository. Publishing this standard does not activate branch rules.

The check MUST run on `dev` pushes for the actual landed commit, including
direct commits and rebase merges. Record the current remote `main` SHA,
candidate SHA and tested scope in the run. Run the
[canonical gate](command-contract.md#check-and-ci) once per validation.
Preserve required commit-range checks and trusted cache boundaries.

For checks that depend on the change, use the entire range from that `main` to
the candidate. Require `main` to be an ancestor. Compare the two trees for file
impact and inspect all intervening commits for history rules. The previous
push, a PR head, or a matching tree alone is insufficient. For example, if a
browser change fails and the next push edits prose, browser tests still have
to pass on the combined candidate.

Before [fast-forward promotion](../../../CONTRIBUTING.md#promoting-dev-to-main),
the promoter MUST verify the successful run and its scope against both current
remote tips. If either moved, re-establish the result for the new range.
Missing ancestry, commit coverage or required evidence blocks promotion.
Never synthesize a passing check, bypass a protection or add an empty commit to
work around unavailable CI.

## Keep required results meaningful

Keep `just ci` even for a prose-only change. A repository MAY select separately
named expensive suites with its existing build tools or path rules. Include
both sides of moves, deletions, shared dependencies, toolchain and workflow
changes, executable or generated inputs and contract consumers. A Markdown
file can be a build input. If a file list is incomplete or impact is uncertain,
run the full suite. Do not add a second dependency graph for CI.

A required workflow MUST start for every event it gates. Put selection inside
the workflow. Use a single unconditional job when possible. For multiple jobs,
the final check MUST run even on dependency failure, require successful
classification and compare every expected result with the selection. Only
explicitly excluded jobs may be skipped. Missing, cancelled, neutral or skipped
required work cannot count as success. Require every selected matrix leg to
pass. Do not mask failures with `continue-on-error`.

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

Keep release validation on `main`. A parallel workflow triggered by the same
push provides no ordering. Put mandatory release checks on the dependency
path before version reservation, publication or deployment, including manual
entry points. Use explicit job dependencies such as `needs` and separate
permissions. Follow the [publication sequence](../release-versioning/automation.md#required-publication-sequence)
for the exact source and artifact. Do not replay the quality suite solely to
report conformance.

## Adoption evidence

First remove redundant triggers. Compare [gross job cost and net charges](ci-runners.md#cost-and-review),
attempts, cancellations and time to a PR result by change type and runner.
Include abandoned work and repeated checks of long-lived branches. Confirm
that failures still block the relevant action. Record scope and any
[exceptions](exceptions.md) in the owning repository. Keep billing data private.
