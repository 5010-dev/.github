# Security Standard

- Status: Accepted
- Standard version: `2026.12`
- Last reviewed: 2026-12-14

This standard states the organization security principles that are safe to
publish. Operating procedures, authority holders, alert routing, access
structure, network allowlists, and limits are kept in the private
`5010-dev/security-internal` repository, readable by organization members only.

The key words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, and **MAY** in
this standard are to be interpreted as described in
[BCP 14](https://www.rfc-editor.org/info/bcp14) when, and only when, they appear
in all capitals.

## Principles

Status is `Planned` (decided, not yet in force) or `Applied` (in force).

| Principle | Status |
| --- | --- |
| Organization members and outside collaborators MUST use 2FA, with secure methods only. | Planned |
| The default workflow token permission MUST be read. A workflow MAY open write scopes only in its own `permissions` block. | Planned |
| Personal access tokens and third-party apps MUST be approved by an organization owner. | Planned |
| Production `main` branches MUST block force pushes and deletion, MUST require the canonical CI check, and MUST restrict who can update them. | Planned |
| New dependencies and lockfile changes MUST be flagged in review and confirmed again at promotion. | Planned |
| Repositories MUST commit lockfiles and install with them frozen. | Applied |
| Dependabot security update pull requests MUST stay enabled. | Applied |
| People MUST access cloud accounts with short-lived credentials and SHOULD sign in with passkeys. | Planned |
| The organization MUST maintain a security incident response procedure and a private reporting route. | Planned |

## Reporting

See [`SECURITY.md`](../../../SECURITY.md).

## Details

Operating details are in `5010-dev/security-internal` (organization members
only). The decision to split public principles from private details is
[ADR-0035](../../decisions/0035-separate-public-security-principles-from-private-security-operations.md).
