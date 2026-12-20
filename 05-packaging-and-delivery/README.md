# 05 — Packaging and delivery

Package everything you deployed by hand into something you can install, upgrade, and roll back with one command:
Helm charts and Kustomize overlays. This topic ends with the guided project, which deploys the LeLe Shop catalog
service from `lele-docker` to your Kind cluster.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Check that you have what this topic needs | 15 min |
| 01 — Beginner | Write a Helm chart, then install, upgrade, and roll back a release | 3–4 h |
| 02 — Intermediate | Use Kustomize overlays, test and lint charts, and complete the guided project | 8–10 h |
| Interview preparation | Answer common interview questions about Helm and Kustomize | 1–2 h |

Level `03-advanced` (charts in OCI registries, a first look at GitOps) and `05-real-world-projects` (the full LeLe Shop
on Kind) are planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

Links to topics [01](../01-cluster-basics/README.md) to [04](../04-configuration-and-storage/README.md), levels `00` to `02`,
and installing Helm 4.

### 01 — Beginner

1. Why package manifests: the problems of copying YAML between environments.
2. Your first Helm chart.
3. Values and templates.
4. Install, upgrade, and roll back a release.

### 02 — Intermediate

1. Kustomize overlays for environments.
2. Linting and testing charts.
3. Helm or Kustomize: how to choose.

**Guided project: the LeLe Shop catalog on Kind** ([ADR-0004](../docs/adr/0004-guided-project-deployment.md)).
Step by step, the catalog service and PostgreSQL go from plain manifests to a Helm chart with a Gateway route, probes,
a StatefulSet, and a Helm test, installed and tested in CI on a Kind cluster.

Challenge: keep the catalog available when a node fails, on the three-node cluster.
