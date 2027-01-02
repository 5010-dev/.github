# CI and promotion checks

- Standard version: `2026.12`
- Scope: active buildable repositories using the standard branch model

The organization sets the required outcomes. Each repository owns the commands,
workflow and release decisions that establish them. Follow an accepted
[branch exception](../../../CONTRIBUTING.md#branch-roles) for other topologies.
The [hosting profile](../../guides/github-hosting-capabilities.md) maps these
outcomes to GitHub controls.

## Local and hosted validation

Developers and agents SHOULD iterate locally with focused tests and `just check`.
Before submitting, they MUST review the final revision and complete the relevant
tests, required static checks, integration and regression work. Authors and
reviewers can use equivalent local results and fill specific gaps, such as a
missing package check. Identify hosted-only work separately. Group related
fixes before pushing.

Run full local `just ci` when changing shared contracts, permissions or core
data processing, when impact is uncertain or when focused tests cannot close
a coverage gap. The number of components touched alone does not require a
full run. Always follow stricter repository requirements.

PR automation MUST verify the target base, test the actual integration of the
PR head with that base and record both base and integration SHAs. Run common
static and contract checks, affected product checks, core integration scenarios
and required platform-only checks. Repositories MUST avoid duplicating these
suites on work-branch pushes. A title or body edit alone needs no rerun and
MUST NOT replace or cancel required evidence. A base change requires fresh
integration validation. Keep existing required names (such as `PR quality`),
approvals and independent review.

- Cancel superseded quality runs for the same PR. A newer `dev` run MAY replace
  an earlier one only if it covers the full outstanding change and no
  per-commit result is needed. Do not cancel required `main` checks, publication,
  deployment or prerelease authorization this way.
- When investigating failures, preserve the original result. Retry only the
  affected checks for a transient failure after confirming the input and lack
  of side effects. Follow the owning release procedure for publication recovery.

## Choose when to validate on dev

`dev` accumulates unreleased work. For each push verify the landed SHA and
history, check for integration errors specific to the landed result and retain
required cache, package and other per-commit work. Choose one timing for the
[same promotion requirements](#validate-the-promotion-candidate).

| Timing | Ordinary `dev` push | When to use it |
| --- | --- | --- |
| Every push | Run promotion validation on the actual commit, including direct commits and rebase merges. | Keep this path for inexpensive checks, rapid releases or early regression detection. |
| During promotion preparation | Run distinct integration checks. Request promotion validation on the chosen `dev` tip before promotion. | Consider this when integrations outnumber promotions and the saved work warrants later feedback and a possible release wait. |

For lightweight integration, compare the actual landed result and every
change in the push with successful PR integration checks and verify
[equivalence](#reuse-validation-results). Run the full suite on the push
for direct commits, missing or partial coverage or uncertain equivalence.
In preparation mode an ordinary push MUST NOT emit the promotion result,
even as a skipped job or after a full fallback run. Keep
all stricter repository checks. If these cannot coexist with lighter integration,
keep validating on every push.

## Validate the promotion candidate

Every repository in scope MUST provide a distinct promotion check. New
repositories need it for their first promotion. Existing repositories MUST
include it in their [CI adoption](../../guides/adopting-developer-tooling.md#4-own-ci-release-and-security-behavior)
change. Validate that change on its first `dev` push and for its own promotion.
Until then, keep every existing gate and verify successful validation of the
landed candidate and full range against both remote tips during promotion
review. Missing evidence still blocks promotion. Publishing this standard
does not activate branch rules.

Both timings MUST establish the following evidence.

1. Before testing, resolve and record current remote `main` and `dev`. Match the
   event, ref, run SHA and checkout to the authorized path and actual `dev` tip.
   For a requested run, require both expected full SHAs and reject either
   mismatch. On GitHub dispatch with `ref=dev`. Checking out `dev` from a run
   attached to another ref cannot establish the result.
2. Verify that `main` is an ancestor and that every intervening commit satisfies
   history rules. Validate the complete unpromoted range on the landed SHA.
   Run the [canonical gate](command-contract.md#check-and-ci) once and all
   other required checks. Record scope and results. Preserve cache trust.
   Neither the last push nor a previous green `dev` defines the base. A server
   change still awaiting promotion requires server checks even after a web edit.
3. After all checks, re-read both remote tips before reporting success on the
   candidate. Fail the check if either tip changed. Keep the existing unique
   required context and issuer (for example, `Promotion CI` from GitHub
   Actions). Missing, ambiguous or stale evidence MUST block promotion.
4. Preparing or passing validation grants no approval or update authority.
   Immediately before [fast-forward promotion](../../../CONTRIBUTING.md#promoting-dev-to-main),
   the authorized promoter MUST match the approved candidate and range to
   both fresh remote tips and verify the originating repository, workflow,
   event, ref, app, run attempt and actual success of all required work.
   If either tip moved during or since validation, stop and establish evidence
   and approval for the new range. Never synthesize a pass, bypass protection
   or add an empty commit to work around unavailable CI.

### Changing the trigger

Keep the existing push path and protections until the new path is proven.
For [GitHub dispatch](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#workflow_dispatch),
first add the trigger alongside full push validation and register it on the
default branch through normal approved integration and promotion. Prove the
requested run on a real `dev` SHA satisfies the effective required check.
Distinguish it from any push result on that SHA. Verify rejection of wrong
refs or SHAs, moving tips and failed, cancelled, missing or skipped required
work. Only then may a reviewed change switch ordinary pushes to integration
alone. Keep the old path if the evidence is inconclusive.

## Reuse validation results

For each event it gates, remote CI MUST establish the candidate and required
scope and issue its own verdict. Within that gate a repository MAY allow
reuse of individual task results, including work done before push in a trusted
environment. For each reused task CI MUST independently establish equivalence
against the repository's requirements.

- Verify the original successful run and attempt, authorized executor and
  trust boundary using records the submitter cannot forge or alter.
- Compare the task definition, tested revision and scope with the current
  target, including any commit, base or event identity the task depends on.
- Check all effective inputs, including shared and generated sources,
  fixtures, resolved dependencies, tools, flags, platform and environment.

Link the original evidence and record why the result applies in the current
run. A personal success report, a matching tree or a
[cache hit](build-hygiene.md#cache-contract) cannot establish this. If reuse
is disallowed or equivalence is uncertain, CI MUST execute the task.
If the current SHA, required scope decision or a required result is missing,
invalid or ambiguous, [block success](#keep-required-results-meaningful).
Never substitute a PR verdict for promotion or skip a required job to reuse
its work. See the [server test example](../../golden-path/reference-examples.md#reusing-a-task-result).

## Keep tests effective as the suite grows

Exercise combinations at the lowest level that can detect the fault. For
example, test permission rules with unit tests and keep representative
allowed and denied requests through the real integration. Remove duplicate
cases only when the remaining tests catch the same failures. Keep required
profile, integration and platform coverage in regular CI. Promotion adds
checks specific to the candidate, such as verifying the unpromoted history.
Do not defer PR checks to promotion or add a second copy of the regular suite.

## Keep required results meaningful

A required workflow MUST start for every event it gates. Each PR and promotion
validation MUST run the [canonical gate](./command-contract.md#check-and-ci)
and report the final result. The full suite is the default. Timing and product
selection are independent.

When paths do not determine which checks run, CI needs no tree comparison,
changed-file list, diff statistics or product impact analysis. Record the
verified base and candidate SHAs and full suite result. A full `main` run
needs only the verified candidate SHA and full suite result for quality
evidence. [Release prerequisites](#protect-the-update-and-the-release) still apply.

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

On `main`, match the actual SHA to the approved promotion and confirm its
required evidence remains valid. Keep release-only validation and verify the
actual artifact, version and deployment target. Reuse promotion results only
for the same SHA under the [reuse rules](#reuse-validation-results). Deploy
the verified artifact and check operational health after deployment.

Retain change evidence for path-based publication or deployment decisions
even when CI runs the full suite.
A parallel workflow triggered by the same push provides no ordering. Put
mandatory release checks on the dependency path before version reservation,
publication or deployment, including manual entry points. Use explicit job
dependencies such as `needs` and separate permissions. A single check on that
path MAY satisfy both quality and release requirements for the same candidate
and scope. Follow the [publication sequence](../release-versioning/automation.md#required-publication-sequence)
for the exact source and artifact. Do not replay the quality suite solely to
report conformance.

## Adoption evidence

Aim for a required verdict within ten minutes of a typical PR update,
including queue time. Missing this goal MUST NOT waive or cancel required
checks. Remove redundant triggers and measure the slowest dependency path.
Compare like changes by runner and cache conditions (cold, partial or warm).
Separate PR wait, workflow elapsed time and total runner minutes summed
across jobs and attempts, including cancellations. Parallelism can reduce
wait and increase cost. Identify exclusions and reuse. Separate estimates
from measured runs and [gross cost from net charges](ci-runners.md#cost-and-review).
Compare integration and promotion frequency, time to detect regressions and
release wait. Include abandoned work and repeated checks of long-lived branches.
Confirm that failures still block the relevant action. Keep billing data private.

Record the scope of adoption and any [exceptions](exceptions.md) in the owning
repository. Links to the standard, local workflow and original CI or PR records
can show local choices and evidence without copying policy or run history.
