# 03 — Networking

Connect Pods to each other and to the outside world: give a set of Pods one stable address, find services by name,
expose HTTP applications through a Gateway, and limit who can talk to whom.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Check that you have what this topic needs | 15 min |
| 01 — Beginner | Expose Pods with Services and reach them by DNS name | 3–4 h |
| 02 — Intermediate | Route HTTP traffic with the Gateway API, read Ingress resources, and write basic NetworkPolicies | 5–6 h |
| Interview preparation | Answer common interview questions about Kubernetes networking | 1–2 h |

Levels `03-advanced` (TLS, traffic splitting, multi-tenant policies) and `04-expert` (CNI and kube-proxy internals) are
planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

Links to [01 — Cluster basics](../01-cluster-basics/README.md) and [02 — Workloads](../02-workloads/README.md), levels `00`
to `02`, and to the networking topic of `lele-docker`.

### 01 — Beginner

1. Services and ClusterIP: one stable address for many Pods.
2. Cluster DNS: find a Service by its name.
3. Reaching the cluster from your computer: `kubectl port-forward` and NodePort.

### 02 — Intermediate

1. The Gateway API: Gateways and HTTPRoutes ([ADR-0004](../docs/adr/0004-guided-project-deployment.md)).
2. The Ingress resource, and why the ecosystem is moving to the Gateway API.
3. NetworkPolicies: deny by default, then allow what is needed.

Challenge: serve two applications on one host name, routed by path.
