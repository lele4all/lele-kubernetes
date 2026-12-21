# 03 — Networking

Connect Pods to each other and to the outside world: give a set of Pods one stable address, find services by name,
expose HTTP applications through a Gateway, and limit who can talk to whom.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Check that you have what this topic needs | 15 min |
| [01 — Beginner](01-beginner/README.md) | Expose Pods with Services, reach them by DNS name, and open them from your computer | 3–4 h |
| [02 — Intermediate](02-intermediate/README.md) | Route HTTP traffic with the Gateway API, read Ingress resources, and write basic NetworkPolicies | 5–6 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about Kubernetes networking | 1–2 h |

Levels `03-advanced` (TLS, traffic splitting, multi-tenant policies) and `04-expert` (CNI and kube-proxy internals) are
planned after the first milestone.

## How to work through this topic

1. Do the levels in order. Level 00 is a self-check that tells you what to revisit first.
2. Run every command yourself, from the root of your clone of this repository, on the cluster from
   [`kind/single-node.yaml`](../kind/single-node.yaml). Level 02 installs Envoy Gateway in that cluster
   ([ADR-0006](../docs/adr/0006-gateway-api-implementation-for-kind.md)).
3. Do the exercises before you open their solutions, then try the
   [challenge](02-intermediate/challenges/01-two-apps-one-host.md) at the end of level 02.
4. Practice answering the [interview questions](interview/README.md) out loud.

Every example manifest is validated in CI against Kubernetes 1.37 and the Gateway API CRDs, and applied to a Kind
cluster with a server-side dry run.
