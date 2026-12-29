# Golden Path Agent-assisted application

- Status: Supported
- Package: `@5010-dev/golden-path-agent@1.1.2`
- Visibility: Private
- Owner: `5010-dev/tooling` maintainers
- Last reviewed: 2026-12-29
- General support: [create an Engineering issue in Linear](https://linear.new?team=ENG) for triage by the `tooling` maintainers
- Sensitive security reports: [follow the private tooling repository security policy](https://github.com/5010-dev/tooling/blob/main/SECURITY.md)

Linear is the support intake and work-tracking system. Reviewed source at
`5010-dev/.github@main` remains the policy and Golden Path authority.

This journey is an optional developer-host aid for applying the
[Developer Tooling Standard](../standards/developer-tooling/README.md). It does
not change the standard's normative meaning, become repository or CI authority,
or replace the manual bootstrap, adoption, and retirement journeys.

## Exact installation and invocation

First follow the [central private-package installation guide](../guides/install-private-packages.md).
Reuse an approved GitHub CLI browser/OAuth login and establish package-read scope,
required organization approval, and package Read access. In the guide's scoped
installation example, set `package_spec` to the exact coordinate for your task
and run the whole example to check access and install that version.

| Task | `package_spec` | Expected version |
| --- | --- | --- |
| Install or update to the current release | `@5010-dev/golden-path-agent@1.1.2` | `1.1.2` |
| Roll back to the previous release | `@5010-dev/golden-path-agent@1.1.1` | `1.1.1` |

After the scoped process exits, run these commands without registry credentials
in their environment. Confirm that `--version` reports the expected version
before installing and checking the Skill on both hosts.

```bash
golden-path-agent --version
golden-path-agent --help
golden-path-agent skill install --host all
golden-path-agent skill check --host all
```

Start a new Codex or Claude Code session after installing the Skill so that the
host loads the newly installed version.

Confirm the package's supported tools and pnpm global bin directory on `PATH`.
The Agent's runtime `gh` access to `5010-dev/.github` and package download access
are separate permissions even when the same approved login can satisfy both.
Missing package grants go to the package administrator; missing login or scope
requires developer login or consent. Do not direct the user to create a PAT.
The [owning package guide](https://github.com/5010-dev/tooling/tree/main/packages/golden-path-agent)
owns exact tool prerequisites and package commands. Follow the central
installation process above if an older packaged README or source snapshot gives
different authentication instructions. Published versions remain immutable;
corrections to a source installation guide do not imply a new package release.
The owning repository records installation and host-acceptance evidence
separately. The historical source and release identities below remain intact.

Invocation is always explicit:

| Host | Invocation |
| --- | --- |
| Codex | `$golden-path` |
| Claude Code | `/golden-path` |

Implicit invocation is disabled. Installing the host integration does not add
the package to a consumer manifest or lock, pin a consumer version, or install a
repository-managed runtime.

Do not use `latest`, a range, or another moving selector. Installation does not
automatically regenerate repository files or open consumer upgrade pull
requests.

## Authority binding and write boundary

At execution time, the Agent resolves the current `5010-dev/.github` `main`
authority read-only. It binds the resulting plan to the exact authority commit
SHA and the SHA-256 digest of each authority document it used. A branch name
by itself is not a sufficient binding for a later write.

`plan` does not write to the repository. Only an `apply` that follows the plan
and receives explicit approval may write repository files. If the authority
binding can no longer be reproduced, the Agent must resolve and plan again
before an `apply`.

For a `canonical-ci` copy, `1.1.2` binds the [CI and promotion standard](../standards/developer-tooling/ci-workflows.md)
alongside the command and conformance contracts. If you roll back to `1.1.1`,
review the CI standard separately at the recorded commit. That version does
not include it in the plan.

Every file created or changed by an approved `apply` is immediately owned by
the repository. The Agent retains no managed-file boundary or ongoing ownership
and provides no automatic regeneration or upgrade pull requests.

`check` is report-only. It does not execute or replace the repository-owned
`just ci`; the owning repository runs that canonical gate through its normal
local and CI paths.

## IaC and deployment boundary work

For an IaC or deployment-boundary change, such as an engine migration or a
multi-program Pulumi workspace, explicitly invoke the Skill and keep the
output of these read-only commands with the change's review evidence:

```bash
golden-path-agent info --root . --json
golden-path-agent doctor --root .
golden-path-agent check --root . --json
```

They record the exact authority commit, package and Skill identity, observed
native roots and profiles, and unresolved observations. From `1.1.0`, these
reports bind the same core documents and profile set that `plan` binds: the
SHA-256 of each observed or declared native profile document, such as the
infrastructure profile for a Pulumi program, is listed under the authority
files. If the authority cannot be read, `info` fails and `doctor`/`check` mark
it unavailable. The Skill also carries an
IaC and delivery-boundary reference for programs, stacks, native roots, engine
migration and deployment workflows. The owning repository's
[IaC check guide](https://github.com/5010-dev/tooling/blob/main/docs/guides/check-iac-workspace.md)
covers these commands. Several roots of one
profile remain `pending-classification` until the repository declares them, as
shown in the [IaC stack defaults](./stack-defaults.md#infrastructure-as-code).
Repeat the commands when central policy or the inspected configuration changes.

When the change affects shared ECS services, also read the
[ECS deployment contract](../platform/ecs-deployment-contract.md) and
[delivery workflow standard](../platform/ecs-service-delivery-workflow-standard.md)
at the same authority commit. The Agent does not detect ECS topology. It does
not run preview, import, or apply, and its report does not replace the
repository's `just ci`, stateful delivery evidence, or deployment acceptance.

## Control-plane exclusions

This supported journey does not add a locator, central checker,
generator/upgrader, approval queue, organization registry, or shared workflow.
It creates no consumer dependency or version pin, owns no managed runtime, and
does not make the Agent or its package a source of normative policy.

## Release identity

**Current release (`1.1.2`)**

The [Golden Path Agent `1.1.2` release record](https://github.com/5010-dev/tooling/releases/tag/golden-path-agent-v1.1.2)
identifies the source, tarball digest, registry integrity and publication
workflow. Viewing the record requires repository access.

**Previous release (`1.1.1`)**

| Evidence | Identity |
| --- | --- |
| Source commit | [`9db601546d5d376112e1d3dfca8ee1c917f707ce`](https://github.com/5010-dev/engineering-tooling/commit/9db601546d5d376112e1d3dfca8ee1c917f707ce) |
| Source tag | [`golden-path-agent-v1.1.1`](https://github.com/5010-dev/engineering-tooling/releases/tag/golden-path-agent-v1.1.1) |
| Publication workflow | [`51541923295`](https://github.com/5010-dev/engineering-tooling/actions/runs/51541923295) |
| Package visibility | Private |
| Package SHA-256 | `346d81957cc1e0933007ea9cffcc89ac510166d89f488abcd146abfd871c28f7` |
| Registry SRI | `sha512-g6KZBTCBRjtnc9zZwHNY70TP/Jkg16aafLCO4cIhg5iVFh1IjiVHmcC418o4hh5vujKA3YcUMRcLWkrEQvz61g==` |

**Historical release (`1.1.0`)**

| Evidence | Identity |
| --- | --- |
| Source commit | [`6689d2ba49e27c91ec41e6928d981f6150bc0ab7`](https://github.com/5010-dev/engineering-tooling/commit/6689d2ba49e27c91ec41e6928d981f6150bc0ab7) |
| Source tag | [`golden-path-agent-v1.1.0`](https://github.com/5010-dev/engineering-tooling/releases/tag/golden-path-agent-v1.1.0) |
| Publication workflow | [`39122697144`](https://github.com/5010-dev/engineering-tooling/actions/runs/39122697144) |
| Package visibility | Private |
| Package SHA-256 | `99736cbb711eb2824e52028863e0d229efbb03b4c8d664806532c7026bc038b9` |
| Registry SRI | `sha512-iNOJxpFbEwD+uvmNH1sRB3pxzI5yugPJ7j4U832sXUk3gCChyQdgNF+9Tr4SFu0GW+dD9ds0ayilcE7+1ccOCw==` |

The owning repository's
[`1.1.0` release acceptance record](https://github.com/5010-dev/engineering-tooling/blob/main/docs/releases/golden-path-agent-1.1.0-2026-10-18.md)
is the canonical record of its candidate, registry and host-acceptance evidence
and remaining limits.

**Historical release (`1.0.1`)**

| Evidence | Identity |
| --- | --- |
| Source commit | [`8dfdac46dc9886e69dc4f33cf0a658c86353d3a3`](https://github.com/5010-dev/engineering-tooling/commit/8dfdac46dc9886e69dc4f33cf0a658c86353d3a3) |
| Source tag | [`golden-path-agent-v1.0.1`](https://github.com/5010-dev/engineering-tooling/tree/golden-path-agent-v1.0.1) |
| Publication workflow | [`31758196133`](https://github.com/5010-dev/engineering-tooling/actions/runs/31758196133) |
| Package visibility | Private |
| Package SHA-256 | `580422f5fd827e0b43f216e82cb36560951d1e97f2c037cd7c415b778ffcb8db` |
| Registry SRI | `sha512-nrvyu5OC4k4wZN6W9Gnis3T5v4JdTx3PiRjDjvrC1gFFnasMD2PmbeJ1bG4AzQUOJKpQhwfBN6TLm079gPT6jA==` |

These identities document the published releases; they are not a machine
locator or an automatic update instruction. Historical Go `engineering-tooling`
releases `v0.1.0` through `v1.6.1` remain immutable audit history for the
retired Go executable line; this package is not a version of, locator for, or
compatibility bridge to that line. General questions use the
[Engineering Linear intake](https://linear.new?team=ENG) for triage by the
`tooling` maintainers. Never include credentials in support reports. Vulnerability details must use
the private security-reporting route instead of a general support issue or pull
request.

The implementation repository is private; source evidence links require
authorized repository access. `.github` remains public authority. Package
download access is separately granted, and the exact published `1.0.1` version
and source record above remain unchanged by the repository layout refactor.
