# 02 — Intermediate

Run applications the way production teams do: release new versions without downtime and roll them back, tell
Kubernetes when your application is healthy, give it the right CPU and memory, and run batch and per-node work.

## Learning objectives

By the end of this level you will be able to:

- Roll out a new version, follow its progress, read its history, and roll back a failed release.
- Add startup, readiness, and liveness probes, and explain what each one does when it fails.
- Set requests and limits, explain quality-of-service classes, and recognize an OOM kill.
- Run finite work with Jobs and scheduled work with CronJobs.
- Run one Pod per node with a DaemonSet, including on tainted control-plane nodes.

## Expected outcome

You can release a new version of a Deployment while it keeps serving, stop and undo a release that fails, and choose
the right workload type and resource settings for a server, a batch job, a scheduled report, and a node agent.

## Prerequisites

[01 — Beginner](../01-beginner/README.md).

## Estimated time

5–6 hours, plus 1–2 hours for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Rolling updates and rollbacks](01-rolling-updates-and-rollbacks.md) | 1 h 15 min |
| 2 | [Startup, readiness, and liveness probes](02-probes.md) | 1 h 15 min |
| 3 | [Requests, limits, and quality-of-service classes](03-requests-and-limits.md) | 1 h |
| 4 | [Jobs and CronJobs](04-jobs-and-cronjobs.md) | 1 h |
| 5 | [DaemonSets: one Pod per node](05-daemonsets.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Challenge

[Release without errors](challenges/01-release-without-errors.md): a release of the shop front end makes users see
errors. Make it invisible to them.

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine`, `nginxinc/nginx-unprivileged:1.31-alpine`,
and `alpine:3.25`. Commands were run with Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux. Lesson 5 also
uses the three-node cluster from [`kind/multi-node.yaml`](../../kind/multi-node.yaml).
