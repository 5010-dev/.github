# ADR-0035: Separate public security principles from private security operations

- Status: Accepted
- Date: 2026-12-14
- Owners: `5010-dev` organization maintainers

## Context

This repository is public so that it can serve organization community health
defaults. The organization adopted a security baseline on 2026-12-13. Part of
that baseline is safe to publish. Other parts, such as stop and restart
procedures, authority holders, alert routing, cloud access structure, network
allowlists, and trading limits, would map the attack surface if published.

ADR-0030 already allows public policy to link to private material that requires
repository access.

## Decision

Keep security principles and their `Planned` or `Applied` status in the public
[Security Standard](../standards/security/README.md). Keep operating details in
the private `5010-dev/security-internal` repository, readable by organization
members only. Public documents link to that repository's root only, never to
individual files. Target dates and gaps are recorded only in the private
repository.

Add an organization `SECURITY.md` so that repositories without their own policy
inherit one private reporting route.

## Consequences

### Positive

- The public repository states the rules without describing the systems they
  protect.
- Every repository inherits one reporting route.

### Negative

- Two places to keep in step when a rule changes.
- The private repository name is visible in public documents.

## Alternatives considered

### Keep everything in this repository

Rejected. Operating details would become public.

### Use `.github-private`

Rejected. GitHub reserves that repository for the member-only organization
profile README.

## Adoption or implementation status

Accepted. Principle status is tracked in the Security Standard.
