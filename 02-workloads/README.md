# 02 — Workloads

Run applications the way production clusters do: keep the right number of copies running, update them without
downtime, tell Kubernetes when they are healthy, and give them the CPU and memory they need.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Check that you have what this topic needs | 15 min |
| [01 — Beginner](01-beginner/README.md) | Run an application as a Deployment and scale it | 3–4 h |
| [02 — Intermediate](02-intermediate/README.md) | Roll out and roll back versions, add probes, set requests and limits, and run batch and per-node work | 5–6 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about workloads | 1–2 h |

Levels `03-advanced` (autoscaling, disruption budgets, scheduling rules, observability basics) and `04-expert` (custom
controllers and operators) are planned after the first milestone.

## How to work through this topic

1. Do the levels in order. Level 00 is a self-check that tells you what to revisit first.
2. Run every command yourself, from the root of your clone of this repository, on the cluster from
   [`kind/single-node.yaml`](../kind/single-node.yaml). The DaemonSets lesson also uses the three-node cluster from
   [`kind/multi-node.yaml`](../kind/multi-node.yaml).
3. Do the exercises before you open their solutions, then try the
   [challenge](02-intermediate/challenges/01-release-without-errors.md) at the end of level 02.
4. Practice answering the [interview questions](interview/README.md) out loud.

Every example manifest is validated in CI against Kubernetes 1.37 and applied to a Kind cluster with a server-side dry run.
