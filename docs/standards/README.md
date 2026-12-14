# Organization engineering standards

Organization standards define reusable requirements across `5010-dev`
repositories and engineering-system boundaries.

- [Developer Tooling](./developer-tooling/README.md) defines repository-owned
  command, toolchain, dependency, profile, runtime-support, build-hygiene, and
  exception contracts. It has no central executable control plane.
- [Release and Versioning](./release-versioning/README.md) defines release and
  record identity, compatibility lifecycle, evidence, automation boundaries,
  and exceptions.
- [Protected package-tag publication](./release-versioning/protected-package-tag.md)
  defines the opt-in package-only authority for mixed package/service monorepos.
- [Engineering documentation](./engineering-documentation/README.md) defines
  the organization arc42 documentation system.
- [Security](./security/README.md) states the public security principles and
  their status.

Platform-specific requirements remain under the
[platform contract index](../platform/README.md). Guides and templates are
supporting material, not normative authority.
