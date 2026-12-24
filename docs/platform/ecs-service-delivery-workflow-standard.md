# ECS service delivery workflow standard

- Status: Accepted
- Last updated: 2026-12-24
- Applies to: `5010-dev` service repositories that release application images
  to the shared AWS ECS platform, and the repository that executes the
  [common revision path](./ecs-deployment-contract.md#common-revision-path)
  for them

This standard defines the organization envelope for ECS service delivery
workflows. It complements the
[ECS deployment contract](./ecs-deployment-contract.md) and the
[ECS health and readiness profiles](./ecs-health-readiness-profiles.md).

The key words **MUST**, **MUST NOT**, **SHOULD**, **SHOULD NOT**, and **MAY** in
this document are to be interpreted as described in BCP 14.

## Scope and authority

This document owns stable cross-repository workflow invariants, required
evidence, allowed variation, and the exception process. Owning repositories
remain authoritative for exact:

- triggers, environment names, AWS accounts, roles, regions, and resource
  names;
- image repositories, SSM paths, task families, services, and container names;
- liveness commands, routing paths, readiness checks, and semantic evidence;
- rollout order for fleets, retry timing, rollback policy, and notifications;
- executable workflow and deployment-script implementation; and
- repository-local As-built, Target, Open, and conformance status.

Executable repository code is the current As-built authority. Acceptance of
this standard does not establish that any service workflow conforms.

This standard does not:

- apply Infrastructure IaC state when a service deployment requests the
  common revision path;
- require one universal reusable workflow, composite action, or programming
  language;
- require identical triggers, health endpoints, readiness gates, rollback
  behavior, or notification providers;
- change ECS task environment representation or application secret
  consumption; or
- maintain a central registry of repository revisions, pull requests, or
  implementation status.

## Documentation ownership and freshness

Organization documents define guidance and stable comparison dimensions. They
MUST NOT duplicate mutable repository implementation facts.

| Information                                                                                | Canonical owner                      | Organization document treatment                                                        |
| ------------------------------------------------------------------------------------------ | ------------------------------------ | -------------------------------------------------------------------------------------- |
| Cross-repository invariant, signal vocabulary, and exception rule                          | Organization platform contract       | Define normatively.                                                                    |
| Allowed workflow variation and required review evidence                                    | Organization workflow standard       | Define as guidance or a comparison matrix.                                             |
| Service and Infrastructure ownership                                                       | Owning repositories                  | Link through the non-authoritative ownership directory.                                |
| Canonical repository document location                                                     | Owning repository                    | Link for navigation; a branch-qualified link is not implementation-state evidence.     |
| Exact trigger, resource name, path, command, timeout, probe, and rollback behavior         | Owning repository                    | Do not copy; require repository-local documentation.                                   |
| Current workflow structure, implementation gap, profile assignment, and conformance status | Owning repository                    | Do not maintain a central status table.                                                |
| Pull request, commit, deployment run, and validation result                                | Owning repository or evidence system | Link only when needed by a durable decision; do not use as current organization state. |

An implementation inventory MAY inform an organization decision during
research, but the resulting normative document MUST retain only stable
invariants, variation axes, and ownership links. A service-only implementation
change MUST NOT require an organization-document update unless it also changes
an organization invariant, taxonomy, ownership boundary, or canonical document
location.

Examples and checklists in this standard MUST use placeholders or generic
shapes. Exact values and repository conformance evidence remain in the owning
repository so one implementation change has one canonical documentation update.

## Terms

- A **numbered service release** is the
  [default for production services](../standards/release-versioning/profiles.md#numbered-service-release).
  [Publication](../standards/release-versioning/automation.md#numbered-service-release-publication)
  leaves shared deployment state (including SSM and ECS) unchanged. Deployment
  selects a published number and uses its
  [recorded image digest](../standards/release-versioning/release-evidence.md#numbered-service-release-record).
  The deployment unit's
  [`Released` state](./ecs-deployment-contract.md#released) describes current
  inputs and can exist without a running service.
- **Workflow orchestration:** GitHub event handling, job permissions, AWS
  authentication, concurrency, invocation, summaries, and notifications.
- **Deployment implementation:** locally executable logic that validates,
  builds, publishes, transforms, mutates AWS state, polls, verifies, and emits
  bounded diagnostics.
- **Structural state:** Infrastructure-owned task and service configuration,
  including roles, networking, resources, volumes, sidecars, logging, platform
  settings, and deployment topology.
- **Release-owned state:** the fields the unit mapping assigns to a release
  slot: always its immutable image and, only where the mapping assigns
  behavior to the release, the command, entry point, and real-image liveness
  bound to that image, plus the explicitly documented runtime inputs a service
  deployment is authorized to update. An image-only slot, such as an auxiliary
  container image, leaves its behavior with Infrastructure.
- **Thin workflow:** a responsibility boundary, not a line-count target. GitHub
  Actions orchestrates while non-trivial deployment behavior is testable
  outside the workflow YAML.
- **Common revision path:** the single repository-owned implementation that
  both service and Infrastructure entry points use to synthesize, register,
  select, and apply task-definition revisions, as defined by the
  [ECS deployment contract](./ecs-deployment-contract.md#common-revision-path).

## Responsibility boundary

Non-trivial service delivery MUST separate GitHub-specific orchestration from
locally executable deployment implementation.

| GitHub Actions owns                   | Locally executable implementation owns                 |
| ------------------------------------- | ------------------------------------------------------ |
| event and ref inputs                  | input validation beyond GitHub expression syntax       |
| least-privilege job permissions       | image build and publication behavior                   |
| OIDC credential setup                 | AWS preflight and account assertions                   |
| environment and concurrency selection | shared-state reads and writes                          |
| invoking repository commands          | task-definition synthesis and registration             |
| GitHub step summary                   | service update, polling, verification, and diagnostics |
| notification integration              | deterministic transforms and test fixtures             |

The default location for the local implementation is `scripts/ci`. A repository
MAY use another documented location or tool when it provides the same review,
local execution, deterministic validation, and testability.

Inline YAML MAY contain simple environment assignment or direct invocation.
Loops, multi-step AWS mutation, task-definition JSON construction or
transformation, rollout polling, rollback, and failure classification SHOULD
NOT live only in YAML heredocs. If moving such logic out of YAML is not
practical, the repository MUST record an exception using the format below and
provide an equivalent deterministic validation path.

## Required delivery envelope

### Source, trigger, and environment guard

A deployment MUST bind the release to an identifiable source revision.

- The organization
  [`CONTRIBUTING.md`](../../CONTRIBUTING.md#branch-roles) owns branch roles and
  the integration flow: work branches start from `origin/dev`, normal pull
  requests target `dev`, and production promotion fast-forwards `dev` to `main`.
- A repository owns deployment triggers, path filters, and
  ref-to-environment mappings within that organization branch model.
- Automatic and manual entry points MUST derive an explicit target environment.
- A manual input MUST NOT silently deploy a different ref than the repository's
  documented environment policy permits.
- The workflow MUST fail before AWS mutation when the event, ref, and target
  environment combination is invalid or ambiguous.
- Whether `main` or `dev` deploys automatically, permits only manual deployment,
  or runs CI without deployment is repository-owned policy. That policy MUST NOT
  silently redefine the organization branch model.
- A repository that changes branch roles or the integration flow MUST record the
  organization-policy exception required by `CONTRIBUTING.md`, including scope,
  rationale, risks, approval, review conditions, and exit conditions.
- A `workflow_dispatch` run MAY select an environment only when the repository
  documents the allowed ref-to-environment relationship.

### Permissions and AWS identity

AWS access MUST use GitHub OIDC with a repository-scoped deployment role.
Long-lived AWS access keys MUST NOT be a normal deployment input.

- Workflow or job permissions MUST be explicit and least-privilege.
- A job that does not require a GitHub permission SHOULD declare no permission
  for it. Notification-only jobs SHOULD use `permissions: {}` when their action
  does not require repository access.
- The deployment implementation MUST call AWS STS before mutation and compare
  the observed account with the repository's expected target account.
- Region, partition, role, and account expectations MUST be repository-local
  configuration rather than inferred from a resource discovered by a broad
  list operation.
- Authentication, account validation, and preflight MUST complete before an ECR
  write or any shared-state, task-definition, or ECS service mutation.

Protected GitHub Environments MAY add approval or policy controls, but they are
not an organization-wide prerequisite.

### Concurrency and bounded execution

Two runs that can mutate the same deployment unit MUST share a concurrency
group. Service and Infrastructure entry points that can mutate the same runtime
target are serialized in the repository that executes the common revision
path. Independent environments or runtime targets MAY use different groups.

- A mutating deployment SHOULD use `cancel-in-progress: false` so a newer run
  does not interrupt an older run between shared-state and ECS mutations.
- A different cancellation policy requires evidence that interruption cannot
  leave ambiguous or regressing state.
- Every mutating job MUST declare an explicit timeout.
- Every poll and retry loop MUST have a bounded deadline, bounded interval, and
  non-zero exit when its required condition is not established.
- Timeouts and failed observations MUST NOT be reported as success merely
  because a running count happens to match a desired count.

Exact timeout and polling values are repository-owned.

### Immutable source and image identity

The workflow MUST preserve both source provenance and deployment identity.

- A published image MUST be traceable to the selected source revision.
- A mutable tag such as `latest` MAY be published for operator convenience but
  MUST NOT establish the released image identity.
- Before task-definition registration, the workflow MUST resolve and retain the
  immutable registry digest of the image it will deploy.
- A successful provisioned-service deployment MUST leave shared deployment
  state and the registered application container selecting the same
  policy-compliant immutable image identity.
- For a provisioned-service deployment, verification MUST compare the deployed
  named container with the expected digest. The presence of a source SHA in a
  mutable tag is provenance evidence, not a substitute for digest identity.

### Shared state and mutation safety

The workflow MUST use the environment-scoped shared deployment state defined by
the owning service and Infrastructure repositories.

Before the first mutation, it MUST capture enough non-sensitive rollback input
to identify:

- the previous shared image identity and observation or parameter version, or
  an explicit not-found result;
- the ECS service's previous task-definition revision and named
  application-container image, or an explicit `unprovisioned-service` observation
  permitted by the repository's missing-service policy; and
- the intended new source revision and digest.

Publishing the image, updating shared state, registering a revision, and
updating the service cannot be one AWS transaction. A workflow therefore MUST:

1. complete authentication, target validation, required reads, and image
   publication before mutating shared deployment state;
2. fail visibly when any required later phase is incomplete, while an allowed
   staged-image result explicitly reports the ECS phases excluded by policy;
3. emit the non-sensitive previous and intended identities needed for operator
   recovery; and
4. leave state in a form that the next valid Infrastructure or service deploy
   can classify and consume safely.

The exact order of the shared-state write and task-definition registration MAY
vary. The repository MUST document the partial-failure behavior. A workflow
MUST NOT claim rollback unless it verified the state restored. Automatic
rollback is optional and repository-owned.

### Task-definition synthesis

Service delivery requests the common revision path. It does not register,
select, or apply task-definition revisions through another writer. The path:

1. reads the applied Infrastructure structural spec for the unit's current
   state and the current shared inputs;
2. synthesizes the complete task definition by the explicit field ownership of
   the unit mapping, applying each release slot's image, the command, entry
   point, and liveness bound to that image's source only for slots whose
   behavior the mapping assigns to the release, and the declared runtime
   inputs;
3. selects each application container by stable name;
4. compares the synthesized task with the actual selected revision, and the
   related Service settings with the actual Service, on a stable service; and
5. acts on that comparison through one apply adapter:
   - task and related Service settings equal: a no-op, with no registration,
     service update, or forced deployment;
   - task equal and only Service settings changed: reuse the exact selected
     revision and apply only the Service delta, without registering a
     revision; or
   - task changed: register exactly one revision and apply that exact revision
     together with any coupled Service delta in one update.

A synthesis MUST fail before registration when an expected named container is
missing, duplicated, or ambiguous, when field ownership is unknown or
conflicting, or when the actual revision contains a field outside the owner's
modeled fields and verified defaults. It MUST NOT select
`containerDefinitions[0]`, infer containers from array order, blind-merge the
selected revision, or restore an entry its owner removed. It MUST NOT select a
newer unapplied ACTIVE revision of the family.

Unless a reviewed cross-owner change says otherwise, service delivery MUST
preserve Infrastructure-owned fields, including:

- task and execution roles, network mode, compatibilities, CPU, memory, runtime
  platform, and ephemeral storage;
- sidecars, volumes, mount points, dependencies, essentiality, and container
  ordering semantics;
- port mappings, logging, secret reference bindings, Linux parameters, user,
  and resource limits; and
- service-level networking, load balancers, discovery, placement, capacity,
  deployment controller, and desired-count policy.

A service deployment MUST NOT apply a pending structural spec. A mismatch
between the actual structure and the applied spec blocks deployment without
reverting the structure.

Service delivery MUST NOT create, repair, or broadly discover missing
Infrastructure resources as a substitute for an Infrastructure deployment.
Repository policy MAY define an explicit staged-image result for a deployment
unit whose service has an explicit `unprovisioned-service` observation. A
staged-image result is not an ECS service deployment. It MUST stop before
task-definition registration, ECS service update, and runtime health, routing,
readiness, or semantic verification, and it MUST report those phases as not
performed because the service was observed as unprovisioned.

The staged-image terminal outcome and the provisioning observation do not
determine the deployment unit's current-state classification. After the
shared-state mutation, the unit remains subject to the
[ECS deployment contract](./ecs-deployment-contract.md#current-state-classification):
it is `Released` only when all mapped required released image and runtime inputs
are complete and valid and optional inputs satisfy their policy, and is
`Invalid` when required state is partial or otherwise violates that contract.
ECS service absence alone does not change the classification.

Failed, in-progress, and unknown deployments, explicit retry, structural
publication recovery, and secret-version selection follow the
[ECS deployment contract](./ecs-deployment-contract.md#failed-in-progress-and-unknown-deployments).
A workflow MUST NOT retry a rollout in a loop within one run.

### Bootstrap-to-Released health promotion

When a real image replaces an approved placeholder, the registered revision
MUST replace bootstrap-only `CMD-SHELL exit 0` health with the exact
service-owned real-image liveness command and timing.

- The Released structural shape, not a clone of the placeholder revision,
  supplies real-only structure and references; bootstrap health is never
  retained.
- A subsequent service or Infrastructure deployment MUST preserve the same
  released-image liveness contract.
- Routing health, application readiness, and semantic correctness remain
  separately named signals.
- Exact commands, paths, timing, and failure semantics remain in the owning
  service repository.

### Rollout and evidence

A required deployment gate MUST exit non-zero when its evidence is absent or
contradictory. Each report MUST name the signal observed and MUST NOT collapse
the following into an unqualified "healthy" result.

Each report MUST keep these three axes separate:

- deployment-unit current-state classification: `Bootstrap`, `Released`, or
  `Invalid`;
- ECS provisioning observation: `provisioned-service` or
  `unprovisioned-service`; and
- workflow terminal outcome: one of the successful outcomes below, or a
  non-zero result.

Each successful terminal result MUST select and report exactly one of these
outcomes:

- a provisioned-service deployment;
- a no-op on a stable provisioned service whose synthesized task and related
  Service settings already equal the actual selection;
- an allowed staged-image result with an explicit `unprovisioned-service`
  observation; or
- for the Infrastructure entry point only, a verified structural spec
  publication without ECS mutation, such as a Bootstrap unit whose Released
  shape alone changed, or recovery of a pending spec whose mutation is
  verified as already applied.

A no-op records the source and immutable identity it compared, the retained
task-definition revision and deployment, and stable convergence. It performs
no registration, service update, or forced deployment.

A structural spec publication records the Infrastructure source identity of
the published spec, the previously applied spec it replaces, and the actual
selected revision, Service settings, and deployment that it verified against
that spec. It performs no registration, service update, or forced deployment,
and it MUST NOT claim a rollout, new convergence, or health evidence. When
current shared inputs differ from the actual selection, it reports that
desired is not current rather than a fully current result; any newer source is
evaluated afterward as a separate candidate.

Blocked, Invalid, superseded, and failed results are not success and exit
non-zero; they record their reason without claiming a deployment.

| Evidence                            | Provisioned-service deployment                                                                                                                                           | Allowed staged-image result                                                                                                                                                                                |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Source and image                    | Always record the source revision and expected immutable digest.                                                                                                         | Always record the source revision and expected immutable digest.                                                                                                                                           |
| Shared deployment state             | Record the selected image parameter path, parameter version or observation time, and expected identity.                                                                  | Record the staged image parameter path, resulting parameter version, and expected identity.                                                                                                                |
| Deployment-unit current state       | Record the `Released` classification required for a successful real-image service deployment.                                                                            | Record `Released` only when all mapped required released image and runtime inputs are complete and valid and optional inputs satisfy policy; otherwise record `Invalid` under the ECS deployment contract. |
| ECS provisioning observation        | Record the resolved service identity and explicit `provisioned-service` observation.                                                                                     | Record an explicit `unprovisioned-service` observation under the repository's accepted missing-service policy.                                                                                             |
| Task definition                     | Always prove the service selected the intended revision, the named application container selected the expected digest, and the revision renders released-image liveness. | Record that task-definition registration and ECS service update were not performed because the service was unprovisioned.                                                                                  |
| ECS rollout                         | Always report desired, running, and pending counts plus the primary rollout state within a bounded deadline.                                                             | Record that rollout verification was not performed; do not fabricate task revision, task counts, or rollout state.                                                                                         |
| Observed container liveness         | Required when desired capacity is non-zero and ECS exposes container health; do not reinterpret bootstrap health as real-image liveness.                                 | Record that runtime liveness verification was not performed.                                                                                                                                               |
| Routing health                      | Required for a deployed ALB application, control-plane, or health-only route at non-zero desired capacity; it is not implied by rollout convergence.                     | Record that routing verification was not performed.                                                                                                                                                        |
| Application readiness               | Required only when the service contract defines it as a deployment gate; it remains separate from liveness and routing.                                                  | Do not claim application readiness; record it as not performed when the provisioned-service path would otherwise require it.                                                                               |
| Semantic or operational correctness | Required only when repository policy selects it; state the exact observation and time window.                                                                            | Do not claim runtime semantic or operational correctness; record it as not performed when the provisioned-service path would otherwise require observation.                                                |

A staged-image result MUST NOT claim that the ECS service was deployed or rolled
out, or that it is converged, healthy, ready, or routed. Its success means only
that the source and immutable image identity were published to the recorded
shared-state version for later Infrastructure consumption. An `Invalid`
current-state classification remains operator-visible and fails closed under the
ECS deployment contract.

Profile modifiers govern legitimate outcomes. For example, `elastic-to-zero`
verification MUST accept an intended `0/0` service without scaling it up, and a
lease-fenced or operator-controlled process MUST NOT fail deployment only
because it is on standby.

An `internal-http-service` or `background-service` MUST NOT gain a public probe
only to satisfy delivery verification. An `alb-http-service`,
`alb-control-plane`, or `health-only-alb-route` report MUST name routing evidence
separately whenever the routed role has non-zero desired capacity.

### Sensitive values on the GitHub Actions surface

This section protects the GitHub Actions execution surface. It does not require
converting ECS task environment entries to Secrets Manager or SSM secret
references, changing application secret schemas, or changing runtime secret
consumption. Those are separate security-architecture decisions. Version
selection for existing late-bound secret references follows the
[ECS deployment contract](./ecs-deployment-contract.md#late-bound-secret-versions).

Decrypted or otherwise sensitive values MAY exist in runner memory or protected
temporary files when the current repository deployment contract requires them.
When they do:

- shell tracing MUST be disabled while the value is read or used;
- a materialized value and any sensitive derived value MUST be registered with
  GitHub masking immediately, before later commands can echo it;
- temporary files MUST be owner-readable only and removed by a cleanup trap,
  including on failure and cancellation where GitHub permits cleanup;
- commands SHOULD pass protected files or masked variables without placing
  values in command-line diagnostics; and
- logs MAY name validated keys only when key names are not themselves sensitive.

Sensitive values MUST NOT appear in:

- command echo, shell trace, visible AWS CLI output, or error diagnostics;
- `$GITHUB_OUTPUT`, `$GITHUB_ENV`, or `$GITHUB_STEP_SUMMARY`;
- uploaded artifacts, caches, build metadata, or notification payloads;
- complete task-definition environment maps or decrypted configuration dumps;
  or
- private health or semantic response bodies.

`add-mask` is defense in depth, not permission to print a value.

### Diagnostics, cleanup, and notifications

Failure diagnostics MUST be bounded and relevant to the selected deployment
unit. They SHOULD include:

- the intended and observed task-definition revision;
- the expected and observed named-container digest;
- rollout state and desired, running, and pending counts;
- recent deployment events within a documented count or time window; and
- target health or repository-selected readiness evidence when applicable.

Diagnostics MUST NOT dump all clusters, services, task definitions,
environment variables, SSM values, or secret payloads.

Cleanup steps that protect sensitive temporary state MUST run under `always()`
or an equivalent trap. Notification steps MAY run under `always()`, but they:

- MUST NOT obscure the deployment job result;
- MUST NOT include sensitive values;
- SHOULD link to the run instead of copying unbounded logs; and
- SHOULD use a separate no-permissions job when practical.

The notification provider and whether notification failure is fatal are
repository-owned policies.

## Allowed repository variation

The following choices remain repository-owned when the required envelope above
is satisfied.

| Concern               | Allowed variation                                                                       | Required local record                                                                                                         |
| --------------------- | --------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| Trigger               | automatic, manual, path-filtered, or a combination within the organization branch model | allowed deployment refs and environment mapping                                                                               |
| Deployment unit       | one service, several roles, or a dynamic fleet                                          | membership owner and mutation order                                                                                           |
| Fleet rollout         | serial, bounded parallel, canary, or staged                                             | failure aggregation and stop policy                                                                                           |
| Missing service       | fail, or stage immutable image state for later Infra creation                           | current-state classification, provisioning observation, shared-state version, skipped ECS phases, and operator-visible result |
| Readiness             | no deploy gate, endpoint gate, internal probe, or semantic gate                         | selected health profile and exact evidence                                                                                    |
| Zero scale or standby | accept intended `0/0`, standby, or operator-controlled state                            | applicable runtime modifiers                                                                                                  |
| Rollback              | restore the previous image and bound behavior through the normal path, or forward-fix  | inputs, trigger, verification, and partial-failure behavior                                                                   |
| Notification          | provider, audience, and failure policy                                                  | non-sensitive payload and job-result behavior                                                                                 |

Variation does not permit weakening immutable digest identity, named-container
selection, structural preservation, real-image liveness promotion,
least-privilege OIDC, bounded execution, or sensitive-value non-exposure.

## Exception record

A repository that cannot meet an invariant MUST keep a durable exception beside
its canonical deployment documentation or in a repository ADR. A Linear issue
or pull request alone is not a durable exception.

Use this minimum format:

```markdown
## ECS service delivery exception: <short name>

- Status: Proposed | Accepted | Expired | Superseded
- Owner: <repository or subsystem owner>
- Scope: <workflow and deployment units>
- Invariant: <section and requirement being varied>
- Rationale: <why the default cannot be used>
- Risks: <failure and security consequences>
- Compensating evidence: <equivalent deterministic checks>
- Reviewers: <service and Infrastructure owners as applicable>
- Accepted on: <YYYY-MM-DD>
- Review by: <YYYY-MM-DD or event>
- Exit conditions: <what removes the exception>
- Links: <canonical docs, ADR, validation, and implementation>
```

An accepted exception MUST:

- identify a bounded scope and owner;
- preserve the deployment and health contracts' safety outcomes;
- define deterministic compensating evidence;
- state review and exit conditions; and
- be linked from the affected workflow's canonical documentation.

An exception that changes a cross-repository invariant requires an organization
ADR and a change to this standard rather than a repository-only record.

## Pull request conformance checklist

Repositories MUST use this checklist when a pull request changes an ECS
delivery boundary: task-definition semantics, deployed image identity,
deployment workflow behavior, target environment or approval boundary,
rollback behavior, or health/readiness outcome. A dependency-only, tool-only,
action-SHA, or reusable-workflow pin update that preserves those semantics MAY
mark the checklist not applicable and does not require copying every item.

Use the common block and every outcome block supported by the changed workflow.
When the checklist evaluates a particular run, select exactly one outcome block.
For that run, the staged-image block replaces, rather than supplements, the
provisioned-service ECS block.

For [numbered services](../standards/release-versioning/profiles.md#numbered-service-release),
check the durable [withdrawal mark](../standards/release-versioning/lifecycle.md#withdrawn-service-releases).
Only units deploying every number immediately may replace the mark with
automatic refusal of older numbers as soon as the same unit publishes a
newer one. Correct a defect by publishing and deploying a new number.
[Failed rollout recovery](./ecs-deployment-contract.md#failed-in-progress-and-unknown-deployments)
still follows the normal ECS path.

```markdown
### ECS service delivery conformance — common

- [ ] Event, ref, and target environment are validated before AWS mutation.
- [ ] Permissions are explicit; OIDC and expected AWS account are verified.
- [ ] Mutating runs are collision-safe and all jobs and polls are bounded.
- [ ] Source provenance is recorded and the published or deployed image identity uses an immutable digest.
- [ ] For numbered services, publication leaves shared state and ECS unchanged. Deployment resolves the selected published number to the exact image digest in `release.json`.
- [ ] For numbered services, every deployment path, including emergencies, rejects withdrawn numbers immediately before mutation without override.
- [ ] For numbered production deployments, the GitHub Deployment records number, target, and outcome separately from approval and runtime verification.
- [ ] Previous shared-state identity and either previous task-definition and named-container identities or an explicit `unprovisioned-service` observation are captured.
- [ ] Deployment-unit current-state classification, ECS provisioning observation, and workflow terminal outcome are recorded separately.
- [ ] The terminal outcome is explicitly reported as exactly one successful outcome (provisioned-service deployment, no-op, allowed staged-image result, or Infrastructure-only structural spec publication) or as a non-zero result.
- [ ] Sensitive values cannot reach logs, outputs, summaries, artifacts, diagnostics, or notifications.
- [ ] Failure diagnostics are bounded and rollback inputs are operator-visible without secret material.
- [ ] Non-trivial delivery behavior is locally executable and deterministically tested.
- [ ] Canonical repository docs state As-built, Target, Open, and any accepted exception.

### Provisioned-service deployment

- [ ] The task definition is synthesized through the common revision path from the applied structural spec by explicit field ownership; unmodeled fields fail closed.
- [ ] Infrastructure-owned structure and sidecars are preserved; removed owned entries are not restored.
- [ ] Unchanged inputs on a stable service produce a no-op, a Service-only change reuses the selected revision, and unrelated units keep their selected revision.
- [ ] A real image receives service-owned liveness; bootstrap `exit 0` is not retained.
- [ ] Task revision, named-container digest, and ECS rollout convergence are verified.
- [ ] For numbered services, the running image digest matches `release.json`. At intended `0/0`, verify the selected digest and report no running release.
- [ ] Routing, readiness, semantic, zero-scale, and standby evidence follow the selected profile.

### Staged-image result

- [ ] Source revision, immutable digest, shared-state parameter path, resulting parameter version, and expected identity are recorded.
- [ ] ECS service absence is recorded as an explicit `unprovisioned-service` observation under the accepted missing-service policy.
- [ ] Current state is recorded separately as `Released` only when all required released image and runtime inputs are complete and valid and optional inputs satisfy policy, and as `Invalid` otherwise.
- [ ] Task-definition registration, ECS service update, rollout, liveness, routing, readiness, and semantic verification are recorded as not performed.
- [ ] The outcome does not claim ECS service deployment, rollout, convergence, health, readiness, or routing.
```

## Adoption and conformance

Organization acceptance establishes the Target contract. Each service
repository owns:

- its As-built inventory;
- its gap analysis and implementation plan;
- deterministic tests and deployment evidence;
- accepted repository exceptions; and
- the decision that a specific workflow conforms.

Do not add repository PRs, SHAs, mutable refs as implementation or conformance
evidence, or a service-by-service conformance table to this document or the
ownership directory. The ownership directory MAY use a branch-qualified URL
only to navigate to a canonical document maintained by its owning repository.

## Related documents

- [ECS deployment contract](./ecs-deployment-contract.md)
- [ECS health and readiness profiles](./ecs-health-readiness-profiles.md)
- [ECS service contract ownership directory](./ecs-service-health-matrix.md)
- [ADR-0001: Adopt a hybrid ECS deployment model](../decisions/0001-adopt-hybrid-ecs-deployment-model.md)
- [ADR-0005: Adopt an ECS service delivery workflow envelope](../decisions/0005-adopt-ecs-service-delivery-workflow-envelope.md)
- [ADR-0033: Adopt a common ECS task revision path](../decisions/0033-adopt-a-common-ecs-task-revision-path.md)
