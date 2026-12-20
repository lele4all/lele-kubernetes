---
status: accepted
date: 2026-12-20
decision-makers: LeLe maintainer
---

# 0003 — Supported learner environments

## Context and Problem Statement

Learners need a Kubernetes cluster on their own computer, for free. Several local tools exist (Kind, Minikube, k3d,
the Kubernetes built into Docker Desktop and Rancher Desktop). Supporting all of them would multiply testing effort for
one maintainer, and laptops differ in memory and CPU architecture.

## Decision Drivers

- Free and local first: no cloud account in any lesson.
- Reuse the Docker setup from `lele-docker` ([its ADR-0003](https://github.com/lele4all/lele-docker/blob/main/docs/adr/0003-supported-learner-environments.md)).
- The same cluster must run in CI and on the learner's computer.

## Considered Options

1. Kind supported and tested in CI; Minikube best effort.
2. Kind and Minikube supported equally.
3. Any conformant local distribution.

## Decision Outcome

Chosen option: **1**, because Kind runs nodes as Docker containers that learners already have, creates multi-node
clusters from one file, and is what CI runs.

| Tool | Status | Tested |
| --- | --- | --- |
| Kind | Supported | Yes, in CI and by the maintainer, on Linux and WSL2 |
| Minikube | Best effort: one setup page in `01-cluster-basics/00-prerequisites` | No |
| k3d, Docker Desktop Kubernetes, Rancher Desktop | May work, not supported | No |

- Platforms follow `lele-docker`: Linux and Windows with WSL2 are tested, macOS is best effort.
- The Docker host must use **cgroup v2**. Kubernetes 1.35 and later refuse to start on cgroup v1, so Kind fails on older hosts.
  `01-cluster-basics/00-prerequisites` shows how to check it before creating the first cluster.
- Lessons use the single-node cluster from `kind/single-node.yaml`. A computer with **8 GB of RAM** is enough for it and
  the guided project.
- Exercises that need `kind/multi-node.yaml` are marked optional and state their memory needs.
- Images used in lessons must publish both `linux/amd64` and `linux/arm64` variants.
- No lesson needs a cloud account. Managed clusters (EKS, AKS, GKE) belong to the cloud repositories.

### Consequences

- Good, because every learner has a free path that matches CI.
- Good, because testing stays within one maintainer's time.
- Bad, because Minikube users may hit differences first, for example in storage or load balancers. They are fixed through issues.
