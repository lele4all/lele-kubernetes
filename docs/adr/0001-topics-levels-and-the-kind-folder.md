---
status: accepted
date: 2026-12-20
decision-makers: LeLe maintainer
---

# 0001 — Topics, levels per topic, and the shared `kind/` folder

## Context and Problem Statement

`lele-kubernetes` is the second technology repository. Levels `00`–`05` are applied per topic
([ADR-0005](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0005-learning-content-structure.md)), and the
scaffold must list the planned lessons of levels `00`–`02`
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).
Kubernetes has more core concepts than Docker, so the topic list must stay small enough for one maintainer.

## Decision Drivers

- Learners meet Kubernetes at work in a predictable order: the cluster, workloads, networking, configuration and data, then packaging.
- The layout convention must stay the same across repositories.
- Every lesson needs a cluster, and cluster definitions must not be repeated in every lesson.

## Considered Options

1. Six topics in the order learners meet them, plus a shared `kind/` folder at the repository root.
2. Topics that follow a certification curriculum (for example CKAD domains).
3. One topic per Kubernetes object family (Pods, Services, Volumes, and so on).

## Decision Outcome

Chosen option: **1**, because it follows how a developer deploys an application, and option 3 would create
more than ten thin topics. Certification topics are covered by the interview folders instead.

| Topic | Levels planned |
| --- | --- |
| `01-cluster-basics` | 00–04 |
| `02-workloads` | 00–04 |
| `03-networking` | 00–04 |
| `04-configuration-and-storage` | 00–03 |
| `05-packaging-and-delivery` | 00–03 and 05 |
| `06-cluster-security` | 03–04 |

- `01-cluster-basics/00-prerequisites/` covers YAML, installing `kubectl` and Kind, and an optional Minikube page.
  It links to `lele-docker` for containers and Git instead of repeating them.
- Later topics' `00-prerequisites` only link back to the topics they need.
- Security basics (non-root containers, resource limits, no secrets in manifests, least-privilege service accounts) are
  taught from level `01` in every topic. `06-cluster-security` adds only the advanced and expert depth.
- The guided project lives in `05-packaging-and-delivery/02-intermediate/guided-project/` ([ADR-0004](0004-guided-project-deployment.md)).
- A root `kind/` folder holds the shared Kind cluster configurations. It is the only addition to the
  [repository layout convention](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/repository-layout.md).
- Each topic README lists the planned lessons of levels `00`–`02`. Level folders appear with their first lesson;
  empty lesson files are never committed.

### Consequences

- Good, because every lesson creates the same cluster with one command, and a version bump touches one folder.
- Good, because the topic order matches the guided project's steps.
- Bad, because `kind/` is a root folder other repositories do not have. It is documented here and in `kind/README.md`.
- Revisit if observability (metrics, logs, tracing) outgrows level `03` of `02-workloads`: that is the trigger to propose a separate topic.
