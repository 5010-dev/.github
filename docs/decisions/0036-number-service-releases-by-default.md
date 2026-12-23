# ADR-0036: Number service releases by default

- Status: Accepted
- Date: 2026-12-23
- Owners: `5010-dev/.github` maintainers
- Supersedes in part: ADR-0007 decisions 2 and 10, for deployed services only
- Refines: ADR-0007

## Context

[ADR-0007](./0007-adopt-release-and-versioning-standard.md) identifies a
deployed service by source revision, exact artifact digest, and deployment
evidence, and leaves any human-readable release name to each repository. Those
identities are exact, but people cannot use them to answer everyday questions:
which release runs in production, what changed since the previous one, which
release was accepted after observation, and which one must not be deployed again.

Without a shared answer, services tie a release to whatever `main` or an
environment currently holds. A release that waits for deployment then blocks
later work, because the next change replaces the only name it had. A release
known to be defective has no durable mark that stops a later deployment from
selecting it.

SemVer does not solve this. A service has no consumers that select it by version
range, so a major, minor, or patch digit would state a compatibility promise
that nobody makes or checks.

## Decision

1. A service or application deployed to production is published by default as a
   numbered release, `<unit>-YYYY.MM.DD.N`, dated in UTC. The number expresses
   order and identity, not compatibility. A repository that does not adopt it
   records the reason in `.github/release-units.json`.
2. The number is reserved before the build, embedded in the artifact, and
   recorded with the source revision and exact digests. The digest remains the
   artifact identity; the number is the name people and workflows use to select
   it.
3. The canonical release record is an immutable GitHub Release with a
   machine-readable manifest and the unit's change summary. For this profile
   only, the tag and GitHub Release become the default, which replaces the
   corresponding part of ADR-0007 decisions 2 and 10.
4. Publication and deployment are separate events. A deployment selects a
   published number and is recorded as history. The running release is read from
   the runtime, not inferred from the latest deployment record.
5. A published number with a known defect is withdrawn. Every deployment
   workflow refuses a withdrawn number, and a stated reason does not override
   the refusal. The correction is a new number.
6. Repositories keep ownership of release units, workflows, rollout, acceptance
   criteria, and rollback. A shared workflow is considered only under the
   existing admission criteria.

The normative requirements are maintained in the
[numbered service release](../standards/release-versioning/profiles.md#numbered-service-release)
profile and the evidence, automation, and lifecycle documents of the
[Release and Versioning Standard](../standards/release-versioning/README.md),
version `2026.12`.

## Consequences

### Positive

- Operators, change summaries, deployments, and running services refer to one
  short name that resolves to exact bytes.
- An accepted release stays deployable after newer releases are published, so
  development does not stop while a deployment waits.
- A defective release cannot be selected again by mistake.

### Negative

- Repositories must implement reservation, publication, and withdrawal checks
  before a service conforms.
- Interrupted publications leave unused numbers, so a gap in the sequence is
  normal.
- Database changes must consider every release that may still be deployed, not
  only the running one.

## Alternatives considered

### Keep the source SHA or image digest as the only name

Rejected because neither expresses order or is practical to say, compare, or
read on a screen. Both remain part of the record.

### Use SemVer for services

Rejected because no consumer selects a service by compatibility range. SemVer
stays with the profiles that already use it.

### Use the CI run number

Rejected because it belongs to one workflow, carries no date, and changes
meaning when the workflow is renamed or replaced.

### Keep numbering optional

Rejected because the same operational questions exist for every deployed service,
and separate local schemes would each need their own explanation and tooling.
The recorded reason covers services for which a number adds nothing.

### Provide a shared release workflow now

Rejected because the admission criteria require at least two stable
implementations first.

## Adoption status

This decision and the standard change are As-built in this governance
repository. No service repository is changed here. Existing services adopt
through repository-owned work from their next safe release and do not renumber
or rewrite earlier releases. ADR-0007 keeps its original text.
