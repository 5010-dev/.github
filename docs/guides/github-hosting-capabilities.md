# GitHub hosting capability profile

- Baseline: GitHub Free-compatible controls; the `5010-dev` organization is on
  GitHub Team, so protected branches and rulesets are available for its
  private repositories
- Standard: `2026.12`
- Status: Informative platform capability mapping

GitHub plan capabilities are not normative rule authority and can change.
Re-verify current GitHub documentation before changing hosting controls.

## Baseline

| Surface | Baseline use | Boundary |
| --- | --- | --- |
| GitHub Actions | Run one repository-owned [canonical validation](../standards/developer-tooling/command-contract.md#check-and-ci) through `just ci` | A passing job does not prove that the platform blocks merge. |
| Repository Actions secrets | Forward only explicitly named secrets | Never use `secrets: inherit` as a default. |
| OpenID Connect | Prefer short-lived credentials with exact repository, ref, and workflow claims | Cloud IAM and the repository workflow own authorization. |
| Dependency graph | Enable where supported | It is an input, not complete vulnerability or license evidence. |
| Dependabot alerts and security updates | Preserve repository alerts and security update routing | Repository owners still triage and validate remediation. |

## GitHub branch rules for standard repositories

Apply the [CI and promotion standard](../standards/developer-tooling/ci-workflows.md).
Use native [organization rulesets](https://docs.github.com/en/organizations/managing-organization-settings/creating-rulesets-for-repositories-in-your-organization)
for reviewed repositories sharing the same conditions. Check plan support and
existing effective rules first. Repository rules can enforce the same result
where organization targeting is unavailable. Rules accumulate. Preserve stronger
controls. Do not target this main-only governance repository or other exceptions
by default.

The following [organization API](https://docs.github.com/en/rest/orgs/rules)
examples are disabled and contain a placeholder repository name. Select only
approved repositories. Keep real access grants in the owning organization.
Reading or copying these examples does not configure GitHub.

| Target | Rule | Before activation |
| --- | --- | --- |
| `dev` and `main` | [Protect history](../golden-path/examples/branch-history.json) without bypass | Confirm both refs exist and repository settings permit rebase. Linear history alone also allows squash. |
| PR-only `dev` | Require a PR, rebase as the only allowed merge method and the `PR quality` check from GitHub Actions | Use strict status checks for sole integration evidence or publication. Loose requires a separate verification of the landed result. Do not require PRs on direct-commit repositories. |
| `main` | Separate **Restrict updates** rule | Only authorized promoters may bypass this update restriction. Select the actual actors before activation. No rule here grants write access. |
| `main` | [Require the promotion result](../golden-path/examples/main-promotion.json) without bypass | Confirm the authorized `dev` push or dispatch on `dev` produced `Promotion CI` on the exact candidate from GitHub Actions (app 15368 on GitHub.com). Use the actual unique context if different. |

The promotion rule allows direct fast-forward promotion. Its strict PR setting
is off because a standard promotion has no PR. Never require a post-push result
to admit that same push. GitHub matches a check name and app, not a particular
workflow file or the range it tested. Check for name collisions and preserve
control over workflow edits. When
[changing the trigger](../standards/developer-tooling/ci-workflows.md#changing-the-trigger),
keep the rule in force. Check the specific run and its actual conclusion.
An existing green push result on the same SHA cannot prove dispatch coverage.

Before activation, verify the complete path with existing evidence or a
non-production target. Check a successful fast-forward by an authorized
promoter, rejection of an unauthorized update, and rejection of missing or
failed results even for the promoter. Include automation-created PRs and
[retargeted security PRs](../golden-path/reference-examples.md#security-pr-routing)
where applicable. Confirm the effective rules and any bypass actors after activation.
Record owner, scope, evidence, review date and rollback condition locally.
Never grant a temporary bypass to simulate success.

[Required check behavior](https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/troubleshooting-required-status-checks)
matters here. A skipped or neutral check can satisfy GitHub. A filtered-out
workflow may leave the required result pending. Verify the real event, SHA,
app and job conclusion. If the runner budget is exhausted, restore capacity
before relying on new hosted results. Local success cannot unblock the rule.

Free private repositories without these controls retain policy review and
local evidence. Report platform enforcement only for the actions actually
blocked. Environments, Dependency Review and private attestations have
separate availability requirements.
