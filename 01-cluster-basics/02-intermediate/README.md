# 02 — Intermediate

Manage a cluster the way teams do: find objects with labels, keep manifests as the source of truth, switch safely
between clusters, debug Pods that will not start, and combine containers in one Pod.

## Learning objectives

By the end of this level you will be able to:

- Label objects and select them with equality and set-based selectors.
- Manage objects declaratively with `kubectl apply`, `diff`, and `delete -f`, and explain why most Pod fields cannot change.
- Work with several clusters through contexts, and keep your kubeconfig safe.
- Find the cause of `Pending`, `ImagePullBackOff`, and `CrashLoopBackOff` with a repeatable method.
- Run sidecar and init containers, and say when two containers belong in one Pod.

## Expected outcome

Given a broken Pod and nothing else, you find the cause from its status, events, and logs, fix its manifest, and
preview the fix with `kubectl diff` before you apply it, on the cluster you meant to use.

## Prerequisites

[01 — Beginner](../01-beginner/README.md), and the cluster from `kind/single-node.yaml` running.

## Estimated time

5–6 hours, plus 1–2 hours for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Labels and selectors](01-labels-and-selectors.md) | 45 min |
| 2 | [Declarative configuration with apply, diff, and delete](02-declarative-configuration.md) | 1 h |
| 3 | [Contexts and kubeconfig](03-contexts-and-kubeconfig.md) | 45 min |
| 4 | [Debugging a Pod that will not start](04-debugging-pods.md) | 1 h 15 min |
| 5 | [Multi-container Pods and init containers](05-multi-container-pods.md) | 1 h |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Challenge

[Fix three broken Pods](challenges/01-fix-three-broken-pods.md), given only what their owners see.

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine`, `nginxinc/nginx-unprivileged:1.31-alpine`
(exercise 2), `alpine:3.25`, and `nginx:1.30-alpine` (challenge). Commands were run with Kind 0.33.0,
Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux.
