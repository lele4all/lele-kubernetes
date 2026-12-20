# 02 — Workloads

Run applications the way production clusters do: keep the right number of copies running, update them without
downtime, tell Kubernetes when they are healthy, and give them the CPU and memory they need.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Check that you have what this topic needs | 15 min |
| 01 — Beginner | Run an application as a Deployment and scale it | 3–4 h |
| 02 — Intermediate | Roll out and roll back versions, add probes, set requests and limits, and run batch work | 5–6 h |
| Interview preparation | Answer common interview questions about workloads | 1–2 h |

Levels `03-advanced` (autoscaling, disruption budgets, scheduling rules, observability basics) and `04-expert` (custom
controllers and operators) are planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

Links to [01 — Cluster basics](../01-cluster-basics/README.md), levels `00` to `02`.

### 01 — Beginner

1. Why a Pod is not enough: ReplicaSets keep copies running.
2. Deployments: the object you will use for almost every application.
3. Scaling a Deployment up and down, and what happens to its Pods.

### 02 — Intermediate

1. Rolling updates and rollbacks.
2. Liveness, readiness, and startup probes.
3. Requests, limits, and quality-of-service classes.
4. Jobs and CronJobs for batch work.
5. DaemonSets: one Pod per node.

Challenge: roll out a new version with zero failed requests.
