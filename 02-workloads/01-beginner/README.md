# 01 — Beginner

Stop running bare Pods. Learn the controllers that keep copies of your application running for you: ReplicaSets and,
on top of them, Deployments, and scale them up and down.

## Learning objectives

By the end of this level you will be able to:

- Explain why a bare Pod is not enough, and how a ReplicaSet uses a selector and a template to keep copies running.
- Run an application as a Deployment, and trace the chain from Deployment to ReplicaSet to Pod.
- Scale a Deployment imperatively and declaratively, and explain why the manifest should own the replica count.

## Expected outcome

You can run the `web` application as a Deployment with three copies, delete Pods and watch them come back, scale it
to five and to zero, and explain each object `kubectl get deployment,replicaset,pods` shows.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md).

## Estimated time

3–4 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Why a Pod is not enough: ReplicaSets](01-replicasets.md) | 1 h |
| 2 | [Deployments](02-deployments.md) | 1 h 15 min |
| 3 | [Scaling a Deployment](03-scaling.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine` and `alpine:3.25`. Commands were run with
Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux.
