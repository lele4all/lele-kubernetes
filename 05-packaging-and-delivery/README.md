# 05 — Packaging and delivery

Package everything you deployed by hand into something you can install, upgrade, and roll back with one command:
Helm charts and Kustomize overlays. This topic ends with the guided project, which deploys the LeLe Shop catalog
service from `lele-docker` to your Kind cluster.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Install Helm 4 and check that you have what this topic needs | 30 min |
| [01 — Beginner](01-beginner/README.md) | Write a Helm chart, then install, upgrade, and roll back a release | 3–4 h |
| [02 — Intermediate](02-intermediate/README.md) | Use Kustomize overlays, test and lint charts, and choose between Helm and Kustomize | 3–4 h, plus the guided project |
| [Interview preparation](interview/README.md) | Answer common interview questions about Helm and Kustomize | 1–2 h |

The guided project of level 02, **the LeLe Shop catalog on Kind**, is the next step
([ADR-0004](../docs/adr/0004-guided-project-deployment.md)). Step by step, the catalog service and PostgreSQL go from
plain manifests to a Helm chart with a Gateway route, probes, a StatefulSet, and a Helm test, installed and tested in
CI on a Kind cluster. Its challenge is to keep the catalog available when a node fails, on the three-node cluster. It
needs the catalog service image published by `lele-docker`, so it comes in its own pull request.

Level `03-advanced` (charts in OCI registries, a first look at GitOps) and `05-real-world-projects` (the full LeLe Shop
on Kind) are planned after the first milestone.

## How to work through this topic

1. Do the levels in order. Level 00 installs Helm 4 and is a self-check that tells you what to revisit first.
2. Run every command yourself, from the root of your clone of this repository, on the cluster from
   [`kind/single-node.yaml`](../kind/single-node.yaml). Kustomize needs no installation: it is part of `kubectl`.
3. Do the exercises before you open their solutions.
4. Practice answering the [interview questions](interview/README.md) out loud.

Every chart in this topic is linted, rendered, and validated in CI against Kubernetes 1.37, and every Kustomize overlay
is built and validated the same way. Both are also applied to a Kind cluster with a server-side dry run.
