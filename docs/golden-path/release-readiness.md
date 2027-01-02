# Golden Path release-readiness checklist

Use this checklist before the repository's real merge, release, promotion, or
deployment boundary. Mark only applicable items and keep evidence in the
repository's normal pull request, release, deployment, or security records. The
checklist is guidance, not a central approval queue.

## Repository contract

- [ ] The applicable standard profiles match real source and native manifests.
- [ ] Exact toolchains, native manifests, locks or integrity records, and
      private-registry boundaries are committed and agree.
- [ ] Private GitHub npm installation links the
      [authentication contract](../standards/release-versioning/package-authentication.md)
      and distinguishes user login/scope fixes from administrator access grants;
      no PAT fallback is offered. New or changed installation paths have fresh
      context evidence for their documented prerequisites and exact version.
- [ ] Root `just init`, `just check`, and `just ci` are truthful; no required
      capability is a successful no-op.
- [ ] Ambiguous native roots are classified without package mappings,
      release-unit inference, or dummy manifests.
- [ ] Every deviation records its exact requirement, scope, risk, owner,
      approval, expiry, and exit condition.

## Validation and review

- [ ] The owning repository's canonical CI prepares locked dependencies and
      runs the [`just ci` gate](../standards/developer-tooling/command-contract.md#check-and-ci)
      once. When split across jobs, the final result covers all selected work
      and the run explains every exclusion.
- [ ] For a standard promotion, the current remote base, landed candidate
      and full change range match the [required validation evidence](../standards/developer-tooling/ci-workflows.md#validate-the-promotion-candidate).
      Confirm the authorized run and all required successes independently of
      approval. Recheck both tips immediately before the fast-forward.
      Release-specific checks precede automatic and manual publication or deployment.
- [ ] Generated output, artifact builds, package checks, supported-runtime
      matrices, and deployment smoke tests run only where the repository's
      declared boundaries require them.
- [ ] The pull request follows the organization contribution policy and the
      repository template.
- [ ] A change to a released or cross-component contract states its real
      compatibility boundary; unreleased intermediates are corrected in place.

## Dependency and security state

- [ ] If dependency automation is used, one automation owner manages each
      surface; Dependabot and Renovate do not overlap.
- [ ] If routine automation is enabled, its cadence, grouping, and per-entry
      pull-request limits fit repository review and release capacity.
- [ ] Security alerts, routing failures, suppressed findings, and unresolved
      security updates remain visible to an accountable owner.
- [ ] Security updates are not delayed, closed, or discarded for routine
      regrouping.
- [ ] A default-branch alert is called closed only after the fixed native lock
      is on the default branch and current alert state confirms closure.

## Release or promotion

- [ ] Repository-owned release units, version intent, source SHA, artifact
      identities, and publication workflow agree where a release exists.
- [ ] Production services and applications use
      [numbered releases](../standards/release-versioning/profiles.md#numbered-service-release)
      by default. For an unnumbered unit, explain in `.github/release-units.json`
      why numbering adds nothing. This profile choice needs no exception.
- [ ] Promotion follows the repository's accepted branch model; a green
      development branch is not reported as production.
- [ ] ECS delivery boundary changes follow the
      [workflow checklist](../platform/ecs-service-delivery-workflow-standard.md#pull-request-conformance-checklist)
      for the applicable outcomes.
- [ ] Release, deployment, and post-merge workflows have reached a terminal
      result before their outcome is claimed.
- [ ] The handoff distinguishes local tests, synthetic fixtures, CI, release,
      deployment, and live security evidence.

### Numbered service releases

- [ ] The unit's paths in `.github/release-units.json` drive both
      [automatic publication](../standards/release-versioning/automation.md#numbered-service-release-publication)
      from validated `main` and the unit's change summary.
- [ ] Reserve `<unit>-YYYY.MM.DD.N` in a draft before building, starting at
      1 per unit and UTC date. Embed the number and source SHA in the artifact.
      Retries for that unit and SHA reuse the number and verified artifacts
      even across UTC midnight.
- [ ] Enable [release immutability](../standards/release-versioning/release-evidence.md#immutable-release-and-research-records).
      Verify the [GitHub Release](../standards/release-versioning/release-evidence.md#numbered-service-release-record)
      tag points to the source SHA and matches the number. Include the unit
      summary and, for static web apps, the exact archive. Verify each digest
      in `release.json` against the registry or archive. Publication neither
      deploys the release nor changes shared deployment state.
- [ ] Deployment uses the selected published number and recorded digests.
      Every path, including emergencies, rejects
      [withdrawn numbers](../standards/release-versioning/lifecycle.md#withdrawn-service-releases)
      immediately before mutation. Use a durable mark for later operator
      selection. Only units deploying every number immediately may omit it,
      and only if they reject older numbers as withdrawn as soon as a newer
      number for the same unit is published.
- [ ] Record each production deployment's number, target, and outcome in a
      GitHub Deployment. Keep history separate from approval. Compare the
      running image digest or deployed archive checksum with `release.json`.
      At intentional zero scale, verify the selected digest and report no
      running release.
- [ ] Database and contract changes support every running or still deployable
      number, including withdrawn numbers still in use. Withdraw defective
      releases and deploy a new number. Failed rollouts follow the platform's
      rollback policy.

Completing this list does not prove platform enforcement, production health, or
security closure without the corresponding current source evidence.
