---
status: accepted
date: 2026-12-20
decision-makers: LeLe maintainer
---

# 0004 — Guided project: deploying the LeLe Shop catalog service

## Context and Problem Statement

The first guided project deploys an application to Kubernetes step by step. Writing a new application would move the
learning away from Kubernetes, and the ecosystem already has one: the LeLe Shop catalog service from
[`lele-docker`](https://github.com/lele4all/lele-docker/tree/main/04-docker-compose/02-intermediate/guided-project).
Since 2025 several common building blocks changed: the community Ingress NGINX controller was retired in March 2026, Helm 4
replaced Helm 3, and Bitnami moved its free images to an unmaintained legacy repository.

## Decision Drivers

- Reuse the shared e-commerce domain instead of creating a second application.
- Teach upstream Kubernetes APIs and maintained tools only.
- Keep the project runnable on a single-node Kind cluster with 8 GB of RAM.

## Considered Options for the main choices

| Choice | Considered | Chosen |
| --- | --- | --- |
| Application | New application; the `lele-docker` catalog service | The catalog service, image reused unchanged |
| Exposing HTTP | Ingress with Ingress NGINX; Gateway API | Gateway API, plus one lesson on the Ingress resource |
| Database | Community Helm chart; operator; hand-written StatefulSet | Hand-written StatefulSet with the official `postgres` image |
| Packaging | Helm only; Kustomize only; both | Helm 4 chart for the project, one Kustomize lesson for comparison |

## Decision Outcome

- **Location:** `05-packaging-and-delivery/02-intermediate/guided-project/`.
- **Image:** the catalog service image published by `lele-docker`, pinned by version and digest, as
  [ADR-0012](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0012-sharing-application-images-between-repositories.md)
  in `lele-playground` describes. Until the first release exists, learners build it from `lele-docker` and run `kind load docker-image`,
  which also teaches how nodes get images.
- **Lessons before the project** (topics `01` to `04`) use small public images such as `nginx` and `postgres`, so they do
  not depend on the catalog image.
- **Exposure:** a Gateway and an `HTTPRoute`. The Gateway API implementation for Kind is chosen in topic `03`, among
  maintained CNCF projects, and recorded in a new ADR.
- **Database:** PostgreSQL as a StatefulSet with a PersistentVolumeClaim, using the same official image version as `lele-docker`.
  Database operators such as CloudNativePG are a level `03` topic.
- **Packaging:** a Helm 4 chart with values for `dev` and `ci`, and a Helm test that calls `/health`.
- **Deliverables:** problem statement, how to run, expected results, Engineering Decisions, C4 context and container diagrams
  plus a deployment diagram in Mermaid, and Interview Talking Points.

### Consequences

- Good, because the same service travels from Compose to Kubernetes, which is how real teams work.
- Good, because no lesson teaches a retired controller or an unmaintained image.
- Bad, because `lele-kubernetes` depends on a release from another repository. ADR-0012 limits the risk with immutable versions and digests.
- Bad, because a hand-written StatefulSet is not how most teams run production databases. The project says so and links to operators.
