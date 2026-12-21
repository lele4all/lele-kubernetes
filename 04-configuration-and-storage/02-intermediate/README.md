# 02 — Intermediate

Keep data when Pods come and go: request storage with PersistentVolumeClaims, understand how Kind provisions it, give
each replica its own name and volume with a StatefulSet, and run the shop's PostgreSQL database in the cluster.

## Learning objectives

By the end of this level you will be able to:

- Explain why data in a container or an `emptyDir` is lost, and keep it with a PersistentVolumeClaim.
- Read a StorageClass, and explain dynamic provisioning, binding modes, and reclaim policies.
- Run a StatefulSet, and explain its stable names, ordered start, and per-Pod volumes.
- Run PostgreSQL with the official image as a StatefulSet, and prove that its data survives a new Pod.

## Expected outcome

You can run the shop database in the cluster, delete its Pod or even its StatefulSet without losing a row, and
explain which command **would** delete the data.

## Prerequisites

[01 — Beginner](../01-beginner/README.md).

## Estimated time

5–6 hours, plus 1–2 hours for the [challenge](challenges/01-keep-the-data.md).

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Volumes, PersistentVolumes, and PersistentVolumeClaims](01-persistent-volumes.md) | 1 h 15 min |
| 2 | [StorageClasses and dynamic provisioning on Kind](02-storage-classes.md) | 1 h |
| 3 | [StatefulSets: stable names and storage for each Pod](03-statefulsets.md) | 1 h 30 min |
| 4 | [PostgreSQL in the cluster](04-postgresql.md) | 1 h 30 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `alpine:3.25`, `nginxinc/nginx-unprivileged:1.30-alpine`, and `postgres:18-alpine`, the
same database image as `lele-docker`. Commands were run with Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on
Linux.
