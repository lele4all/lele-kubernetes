# 03 — Advanced

A hardened Pod protects the node. It does not stop a colleague, or an attacker with a colleague's credentials, from
deleting the Deployment or reading the database password. In this level you control who may do what in a namespace,
and you learn where those controls end.

## Learning objectives

By the end of the lessons published so far you will be able to:

- Follow an API request through authentication, authorization, and admission, and tell which check refused it.
- Give each application its own ServiceAccount, and remove tokens that nobody uses.
- Write least-privilege Roles for people and applications, and test them before anyone depends on them.
- Recognize permissions that lead to more permissions, and find who holds them.

## Expected outcome

You can write the roles of a small team, prove what they allow and refuse, and explain in a review why someone who may
create Pods can read the Secrets next to them.

## Prerequisites

- [Namespaces](../../01-cluster-basics/01-beginner/04-namespaces.md), [Deployments](../../02-workloads/01-beginner/02-deployments.md), and
  [Secrets](../../04-configuration-and-storage/01-beginner/02-secrets.md).
- `jq` for the end of lesson 3.

## Estimated time

3–4 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Who is calling the API?](01-who-is-calling-the-api.md) | 75 min |
| 2 | [Least privilege with RBAC](02-least-privilege-with-rbac.md) | 75 min |
| 3 | [When RBAC is not enough](03-when-rbac-is-not-enough.md) | 60 min |

Do the lessons in order: they share the `team-catalog` namespace. Exercises for every lesson, with solutions, are in
[exercises/](exercises/README.md).

Planned next: Pod Security Standards, quotas and default limits, and admission policies.

Images used in this level: `alpine:3.25`, `curlimages/curl:8.24.0`, and `nginxinc/nginx-unprivileged` 1.30 and 1.31. Commands
were run with Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux.
