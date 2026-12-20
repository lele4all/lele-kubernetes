# 01 — Cluster basics

Create a Kubernetes cluster on your own computer, run your first Pods, and learn the `kubectl` commands you will use
every day. You bring the containers from [`lele-docker`](https://github.com/lele4all/lele-docker); Kubernetes decides
where and how they run.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Read and write Kubernetes YAML, install `kubectl` and Kind, and create your first cluster | 1–2 h |
| [01 — Beginner](01-beginner/README.md) | Explain what a cluster is made of, run Pods, and inspect them with `kubectl` | 4–5 h |
| [02 — Intermediate](02-intermediate/README.md) | Manage resources declaratively, switch between clusters, and debug a Pod that will not start | 5–6 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about clusters, Pods, and `kubectl` | 1–2 h |

Levels `03-advanced` (control plane components, API objects and controllers) and `04-expert` (the scheduler, etcd,
reconciliation loops) are planned after the first milestone.

## How to work through this topic

1. Do the levels in order. Each one starts with a self-check, so you can skip what you already know.
2. Run every command yourself, from the root of your clone of this repository, on the cluster from
   [`kind/single-node.yaml`](../kind/single-node.yaml).
3. Do the exercises before you open their solutions, then try the
   [challenge](02-intermediate/challenges/01-fix-three-broken-pods.md) at the end of level 02.
4. Practice answering the [interview questions](interview/README.md) out loud.

Every example manifest is validated in CI against Kubernetes 1.37 and applied to a Kind cluster with a server-side dry run.
