# 02 — Intermediate

Bring HTTP traffic into the cluster the way production teams do, with the Gateway API, understand the Ingress
resources you will still meet in older clusters, and control which Pods may talk to each other.

## Learning objectives

By the end of this level you will be able to:

- Install a Gateway API implementation, and route HTTP requests by host name and path with a Gateway and HTTPRoutes.
- Read an Ingress, explain why it does nothing without a controller, and translate it into Gateway API resources.
- Deny traffic by default with NetworkPolicies, then allow only what each application needs.

## Expected outcome

You can serve the `web` application at `http://shop.local` through a Gateway, explain who owns each Gateway API
resource, and lock the namespace down so that only the Gateway and chosen Pods reach `web`.

## Prerequisites

[01 — Beginner](../01-beginner/README.md).

## Estimated time

5–6 hours, plus 1–2 hours for the [challenge](challenges/01-two-apps-one-host.md).

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [The Gateway API: Gateways and HTTPRoutes](01-gateway-api.md) | 2 h |
| 2 | [The Ingress resource, and why the ecosystem is moving on](02-ingress.md) | 45 min |
| 3 | [NetworkPolicies: deny by default, then allow](03-network-policies.md) | 1 h 30 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Images used in this level: `nginxinc/nginx-unprivileged:1.30-alpine` and `alpine:3.25`, plus the images installed by
Envoy Gateway 1.10.1 ([ADR-0006](../../docs/adr/0006-gateway-api-implementation-for-kind.md)). Commands were run with
Kind 0.33.0, Kubernetes 1.37.0, and `kubectl` 1.37.4 on Linux.
