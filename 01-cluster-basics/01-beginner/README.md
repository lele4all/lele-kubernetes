# 01 — Beginner

Understand what a Kubernetes cluster is made of, run your first Pods, and use the `kubectl` commands you will need
every day to inspect them and keep them organized in namespaces.

## Learning objectives

By the end of this level you will be able to:

- Explain the problem Kubernetes solves and the idea of desired state.
- Name the parts of a cluster and find each one running in your own cluster.
- Run a Pod with `kubectl run` and from a manifest, reach it with `kubectl port-forward`, and delete it.
- Inspect Pods with `get`, `describe`, `logs`, `exec`, and `explain`, and choose an output format.
- Use namespaces to separate environments, and explain what they do not isolate.

## Expected outcome

You can run an nginx Pod as a non-root user from a manifest, in the namespace you choose, open it in your browser
through `kubectl port-forward`, explain every section of `kubectl describe pod`, and clean everything up.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md): `kubectl` and Kind installed, and the cluster from
`kind/single-node.yaml` running.

## Estimated time

4–5 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [What Kubernetes does, and what a cluster is made of](01-what-is-kubernetes.md) | 1 h |
| 2 | [Your first Pod](02-your-first-pod.md) | 1 h |
| 3 | [Everyday kubectl](03-everyday-kubectl.md) | 1 h 15 min |
| 4 | [Namespaces](04-namespaces.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine`, `alpine:3.25`, and `nginx:1.30-alpine`.
Commands were run with Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux.
