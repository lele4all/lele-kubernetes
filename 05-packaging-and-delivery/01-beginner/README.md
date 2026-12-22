# 01 — Beginner

Stop copying YAML between environments: package the LeLe Shop welcome page as a Helm chart, configure it with values,
and install, upgrade, and roll it back as one release.

## Learning objectives

By the end of this level you will be able to:

- Explain the problems of copying manifests between environments.
- Read and write a small Helm chart: `Chart.yaml`, `values.yaml`, and templates.
- Override values with `--set` and `-f`, and see the result before installing.
- Install, upgrade, roll back, and uninstall a release, and read its history.

## Expected outcome

You can install the same chart as several releases with different values, break an upgrade on purpose, and bring the
release back to its last good revision in one command.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md), with Helm 4 installed.

## Estimated time

3–4 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Why package manifests](01-why-package-manifests.md) | 30 min |
| 2 | [Your first Helm chart](02-your-first-helm-chart.md) | 1 h |
| 3 | [Values and templates](03-values-and-templates.md) | 1 h |
| 4 | [Install, upgrade, and roll back a release](04-install-upgrade-rollback.md) | 1 h |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine`. Commands were run with Kind 0.33.0,
Kubernetes 1.37.0, `kubectl` 1.37.4, and Helm 4.3.3 on Linux.
