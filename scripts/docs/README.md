# Governance repository checks

This directory contains repository-owned, dependency-light checks for this
`.github` governance repository and the organization arc42 scaffold.

## Canonical documentation gate

Run:

```bash
mise exec just@1.57.0 actionlint@1.7.12 -- scripts/docs/check-repository.sh
```

The gate checks required sources, including the Golden Path journeys and
reference examples, local Markdown links, trailing whitespace, JSON syntax,
YAML syntax through Ruby's standard parser, TOML syntax through Python
`tomllib`, Just example syntax through Just itself, shell syntax, and the
engineering-documentation scaffold. It also lints the workflow and both CI
timings with actionlint and checks the disabled ruleset examples. It exercises
event routing, range checks, optional product selection, task reuse and
the final verdict with temporary Git history, simulated remote tips,
synthetic run records and a local test command that can pass or fail.
Use Git, the pinned tools above and compatible `python3` and `ruby` commands.

The gate does not execute a Golden Path binary or any reference-example recipe,
validate consumer repositories, call live GitHub APIs, replay another
repository's `just ci`, or implement package publication admission. Package
release workflows remain repository-owned under the
[Release and Versioning Standard](../../docs/standards/release-versioning/README.md).

The [documentation governance workflow](../../.github/workflows/docs.yml) runs
this gate for pull requests and pushes to `main`.

## Engineering documentation scaffold

```bash
scripts/docs/scaffold-arc42.sh \
  --target /path/to/repository \
  --system-name "Example System" \
  --scope "Repository-wide engineering system"
```

Use `--dry-run` to inspect destinations. The scaffold refuses to overwrite an
existing generated tree.

Validate an adopted documentation tree with:

```bash
scripts/docs/check-contract.sh --target /path/to/repository
```

This checker belongs to the engineering-documentation standard. It is not a
Developer Tooling conformance checker or a package publication workflow.
