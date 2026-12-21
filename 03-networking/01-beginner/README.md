# 01 — Beginner

Pods come and go, and so do their IP addresses. Learn how a Service gives a set of Pods one stable address and name,
how Pods find each other through cluster DNS, and how to reach your applications from your own computer.

## Learning objectives

By the end of this level you will be able to:

- Explain why Pod IP addresses are not enough, and expose a Deployment with a ClusterIP Service.
- Follow a Service to its endpoints, and debug a Service that sends traffic nowhere.
- Reach a Service by its DNS name, from the same namespace and from another one.
- Connect to a Service from your computer with `kubectl port-forward`, and explain what a NodePort Service does.

## Expected outcome

You can put a Service in front of the `web` Deployment, show which Pods it sends traffic to, call it by name from
another Pod, and open it from your own terminal.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md).

## Estimated time

3–4 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Services and ClusterIP: one stable address for many Pods](01-services.md) | 1 h 15 min |
| 2 | [Cluster DNS: find a Service by its name](02-cluster-dns.md) | 1 h |
| 3 | [Reaching the cluster from your computer: port-forward and NodePort](03-port-forward-and-nodeport.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine` and `alpine:3.25`. Commands were run with
Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux.
