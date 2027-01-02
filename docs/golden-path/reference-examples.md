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
two timings below share checkout, history checks and the same quality gate.
Keep any existing required names and additional suites. The examples assume
GitHub CLI on the runner with read access to repository contents.

### Validate on every dev push

Use the canonical file as written for full validation without listing changed
files. A PR verifies both parents of the integration commit and records the
target base and tested SHA. A `dev` push checks ancestry and linear history
from the fetched remote `main` through the landed SHA and records that range.
Keep any other history checks over all those commits. The job compares both
remote tips before and after validation. Preserve any work required even on
superseded commits independently of those freshness checks.

On a `main` push, the summary identifies the verified SHA and the full suite
required for it. The distinct `Main quality` result shows whether that suite
passed. No impact diff is needed.

Set the timeout from actual clean runs. Use the example's cache writes only when
both push branches have trusted producers. Otherwise disable writes and review
the [cache contract](../standards/developer-tooling/build-hygiene.md#cache-contract).
Do not let a release depend on a parallel workflow finishing first.

For PRs opened against another branch, check the
[security PR routing case](#security-pr-routing) before requiring `PR quality`.

### Validate during promotion preparation

During registration keep both existing triggers and the full suite. Add
this entry under `on` together with the result routing below.

```yaml
workflow_dispatch:
  inputs:
    expected_main:
      description: Current remote main commit SHA
      required: true
      type: string
    expected_dev:
      description: Current remote dev commit SHA
      required: true
      type: string
```

[Actions string comparisons](https://docs.github.com/en/actions/reference/workflows-and-actions/expressions#operators)
ignore case. A dispatch can target a branch such as `DEV`. Use Bash to
distinguish the exact ref before assigning a required name. Give `jobs.check`
the internal name `CI validation` and add this output to it.

```yaml
name: CI validation
outputs:
  context: ${{ steps.route.outputs.context }}
```

Prepend this step to `check` before checkout. Keep the range and tip checks.
A dispatch outside `refs/heads/dev` fails under a non-required name. A valid
`dev` request retains `Promotion CI` even if its SHA or history check fails.

```yaml
- id: route
  shell: bash
  env:
    PR_NUMBER: ${{ github.event.number }}
    DEV_PUSH_CONTEXT: Promotion CI
  run: |
    set -eu
    case "$GITHUB_EVENT_NAME/$GITHUB_REF" in
      pull_request/refs/pull/"$PR_NUMBER"/merge) context='PR quality' ;;
      push/refs/heads/main) context='Main quality' ;;
      push/refs/heads/dev) context=$DEV_PUSH_CONTEXT ;;
      workflow_dispatch/refs/heads/dev) context='Promotion CI' ;;
      *) exit 1 ;;
    esac
    echo "context=$context" >> "$GITHUB_OUTPUT"
```

Add this final job alongside `check`. It runs once per event, even after
failure, and adds one job to the single-job example. Keep both
`CI validation` and `Invalid CI request` outside the required names.
Never conditionally skip the verdict. A [skipped job](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-jobs-with-conditions)
can satisfy a required check.

```yaml
verdict:
  name: ${{ needs.check.outputs.context || 'Invalid CI request' }}
  needs: check
  if: ${{ always() }}
  permissions: {}
  runs-on: ubuntu-24.04
  timeout-minutes: 2
  steps:
    - shell: bash
      env:
        CONTEXT: ${{ needs.check.outputs.context }}
        RESULT: ${{ needs.check.result }}
      run: |
        set -eu
        test -n "$CONTEXT"
        test "$RESULT" = success
```

Follow the [trigger change procedure](../standards/developer-tooling/ci-workflows.md#changing-the-trigger).
Once registered on the default branch, an authorized preparer can request
`workflow_dispatch` with `ref=dev` and both full SHAs from fresh remote reads.
Verify the exact dispatch run and required check independently of push
results. Hold the switch on ambiguity or a failed negative test.

Only after proof, change this one entry in the `route` step's `env`.

```yaml
DEV_PUSH_CONTEXT: Dev integration
```

In the same change replace the full-suite step with this one. Keep the
final remote recheck. Here `scripts/verified-pr-integration` represents a
repository-owned evidence check. Allow the fast path only for verified,
successful PR integration covering **all** commits in the push with equivalent
inputs. A PR association or tree match alone is insufficient. Without such
a check, retain full CI. Grant any needed read access only to the evidence
check. Compose `dev-integration` from existing checks for landed changes
and retain any other required per-push work.

```yaml
- name: Validate the landed change or run canonical CI
  shell: bash
  run: |
    set -euo pipefail
    if [[ "$GITHUB_EVENT_NAME/$GITHUB_REF" == push/refs/heads/dev ]] &&
       scripts/verified-pr-integration "$GITHUB_EVENT_PATH" "$GITHUB_SHA"; then
      just dev-integration
    else
      just ci
    fi
```

Both lightweight and full fallback pushes report `Dev integration`.
Each valid dispatch runs the full gate under `Promotion CI`. Neither example
approves or performs a promotion. Immediately before the approved fast-forward,
[verify the source, range and results](../standards/developer-tooling/ci-workflows.md#validate-the-promotion-candidate)
against both live tips. Keep automatic and manual release prerequisites on
the delivery path, independently of the parallel `Main quality` result.

### Selecting affected products

The following split uses the every-push example. Keep full validation for
pushes without verified PR evidence. Consider a repository with independent
web and server builds. The web app consumes server contracts and embeds some
documentation. Only guide Markdown is plain prose here. CI and common build
inputs live outside the listed directories. Adapt the [example selector](./examples/ci-impact.py)
to actual inputs and consumers in the owning repository.

| Change in the compared trees | Checks in addition to common checks | Excluded |
| --- | --- | --- |
| Ordinary prose in `docs/guides/*.md` | Docs | Web, server |
| `web/src/` alone | Web | Docs, server |
| `server/src/` alone | Server | Docs, web |
| Unpromoted server change followed by prose on `dev` | Server and docs | Web |
| Unpromoted server change followed by web work on `dev` | Server and web | Docs |
| `server/contracts/` or `shared/` | Server and web | Docs |
| Markdown in `docs/embedded/` | Docs and web | Server |
| Delete a server source file and move a web Markdown file to the guides | Server, web and docs | None |
| CI definition, common build environment, unknown path or incomplete list | All | None |

To select checks, append this command after the `Range` summary in the
canonical verification step. It uses the verified PR or promotion endpoints.
The `main` case exits before this command.

```bash
git diff --name-only --no-renames --ignore-submodules=none -z \
  "$base" "$GITHUB_SHA" -- > "$RUNNER_TEMP/ci-changes"
```

The NUL-delimited list includes both sides of moves and changes to submodule
pointers. A truncated API response can end at a valid path boundary, so
never feed a capped list to this selector. Select everything if completeness
is uncertain. Here an empty input, including on `main`, selects everything.
A range or selector step failure fails the job.

### When there are several required jobs

Rename the canonical job to `quality` with a distinct display name. In that
job, after range verification and Python setup, run the owned copy and expose
its decisions as job outputs. The step logs why each suite runs or is excluded.

```yaml
outputs:
  docs: ${{ steps.impact.outputs.docs }}
  web: ${{ steps.impact.outputs.web }}
  server: ${{ steps.impact.outputs.server }}
  base: ${{ steps.range.outputs.base }}
steps:
  # Keep checkout, range verification and tool setup above this step.
  - id: impact
    shell: bash
    run: |
      changes="$RUNNER_TEMP/ci-changes"
      if [[ "$GITHUB_REF" == refs/heads/main ||
            ( "$GITHUB_EVENT_NAME" == push && "${PR_COVERED:-}" != true ) ]]; then
        changes=/dev/null
      fi
      python3 scripts/ci-impact.py < "$changes" >> "$GITHUB_OUTPUT"
  # Keep the locked install and run the common checks unconditionally.
  - run: just ci
    env:
      CI_PART: common
```

Set `PR_COVERED=true` on the impact step only from verified coverage of
the entire landed push. The default on pushes is the full suite.

For example, implement a repository-local `CI_PART` choice in root `just ci`.
Run the full suite by default and reject unknown parts.
Use the same locked setup and checkout SHA for `docs`, `web` and `server`.
Each job needs `quality` and runs its part only when selected, for example
`if: needs.quality.outputs.web == 'true'` with `CI_PART=web`. Together these
jobs run the gate once. Keep each selected product's full profile checks.

Move the stable required name to the [verdict job](./examples/ci-verdict.yml).
Move the final remote recheck there too, after the result checks. Give that
job `contents: read` and use `BASE: ${{ needs.quality.outputs.base }}`.
Use the fragment's name expression only before adding dispatch. With dispatch,
use this verdict instead of the single-suite verdict. Keep the `route` step
and its `context` output on `quality`. Use the dispatch verdict's name and
nonempty context check with `needs.quality.outputs.context`, retaining every
suite check and `always()`. Keep ordinary integration separate from promotion.

The verdict requires a successful `quality`, an explicit decision per suite and the
matching result. A failed, cancelled or absent selection cannot authorize
skips. Test the combined candidate even if an earlier server run passed.
A single unconditional job needs no aggregator.

For example, if a run tested `M..D` and remote `main` advances to `N`, even a
successful result on `D` cannot establish `N..D`. The same applies if `dev`
moves. Never substitute the last push, a previously green `dev` or the PR
result for the new range.

### Reusing a task result

Suppose a trusted runner executed server unit tests before a server change
was pushed. The PR base has since gained only a web edit. The tests are
deterministic and read no Git metadata. CI can prove that both revisions supply
the same complete test inputs, including shared contracts and fixtures.
It can [reuse that task](../standards/developer-tooling/ci-workflows.md#reuse-validation-results)
inside `just ci` while still running the integration scenarios on the PR
merge commit. A build that embeds the commit SHA has different inputs.

CI independently derives `target` from the verified integration checkout and
native build. Compare the candidate's execution definition with the original
even when the task name and product sources are unchanged. Include the exact
executable and ordered arguments as a list (`command`) and a digest of the
recipes, scripts and configuration that define the task (`definition`).
Set `head` to the verified PR head and take the expected executor and trust
boundary from repository policy.

Use existing run history for `read_original`. Supply only authenticated
records with a verified source revision and attempt link. Return `None`
for unavailable or unverified evidence. Pass no reader if reuse is disabled.
Never take these values from a submitter's log or cache.

```python
import subprocess


def server_tests(target, read_original):
    fields = ("head", "task", "command", "definition", "scope", "inputs",
              "dependencies", "tools", "flags", "platform", "environment",
              "executor", "trust")
    prior = read_original() if read_original else None
    if (prior and prior.get("attempt_url") and prior.get("result") == "success"
            and all(target.get(k) and target[k] == prior.get(k) for k in fields)):
        print("Reused server tests with equivalent inputs and execution",
              prior["attempt_url"])
        return
    subprocess.run(target["command"], check=True)
```

Run the candidate's command on any mismatch or missing evidence. Keep the
server job required in either case. A failed rerun or missing server result
blocks the verdict. If the repository cannot verify original attempts, keep
the ordinary test command.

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
