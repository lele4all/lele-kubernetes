# 02 — Intermediate

Manage environments without templates using Kustomize overlays, catch chart mistakes before they reach the cluster,
and choose between Helm and Kustomize for a real project.

## Learning objectives

By the end of this level you will be able to:

- Build per-environment manifests from a shared base with Kustomize overlays, generators, and patches.
- Validate chart values with a JSON schema, lint and render charts in CI, and write a Helm test.
- Explain how Helm and Kustomize differ, and choose one (or both) for a given team.

## Expected outcome

You can deploy the LeLe Shop page to `dev` and `prod` with Kustomize, prove with `helm test` that a release works, and
defend your choice of tool in a design review.

## Prerequisites

[01 — Beginner](../01-beginner/README.md).

## Estimated time

3–4 hours for the lessons. The guided project, which deploys the LeLe Shop catalog service with its own Helm chart,
will add about 5–6 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Kustomize overlays for environments](01-kustomize-overlays.md) | 1 h 30 min |
| 2 | [Linting and testing charts](02-linting-and-testing-charts.md) | 1 h 15 min |
| 3 | [Helm or Kustomize: how to choose](03-helm-or-kustomize.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

**Guided project: the LeLe Shop catalog on Kind.** Coming next, in its own pull request: it needs the catalog service
image published by `lele-docker` ([ADR-0004](../../docs/adr/0004-guided-project-deployment.md)). Its challenge, keeping
the catalog available when a node fails, comes with it.

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine` and `alpine:3.25`. Commands were run with Kind
0.33.0, Kubernetes 1.37.0, `kubectl` 1.37.4 (Kustomize 5.8.1), Helm 4.3.3, and kubeconform 0.8.0 on Linux.
