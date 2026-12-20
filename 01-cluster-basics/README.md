# 01 — Cluster basics

Create a Kubernetes cluster on your own computer, run your first Pods, and learn the `kubectl` commands you will use
every day. You bring the containers from [`lele-docker`](https://github.com/lele4all/lele-docker); Kubernetes decides
where and how they run.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Read and write Kubernetes YAML, install `kubectl` and Kind, and create your first cluster | 1–2 h |
| 01 — Beginner | Explain what a cluster is made of, run Pods, and inspect them with `kubectl` | 4–5 h |
| 02 — Intermediate | Manage resources declaratively, switch between clusters, and debug a Pod that will not start | 5–6 h |
| Interview preparation | Answer common interview questions about clusters, Pods, and `kubectl` | 1–2 h |

Levels `03-advanced` (control plane components, API objects and controllers) and `04-expert` (the scheduler, etcd,
reconciliation loops) are planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

1. What you need from `lele-docker`: containers, images, the terminal, and Git, with links to each lesson.
2. YAML for Kubernetes: maps, lists, multi-line strings, and multiple documents in one file.
3. Check that Docker uses cgroup v2, install `kubectl` and Kind, and create your first cluster from [`kind/single-node.yaml`](../kind/single-node.yaml).
4. Optional: the same cluster with Minikube (best effort, [ADR-0003](../docs/adr/0003-supported-learner-environments.md)).

### 01 — Beginner

1. What Kubernetes does, and what a cluster is made of: control plane, nodes, and the API server.
2. Your first Pod: run it, read it, delete it.
3. Everyday `kubectl`: `get`, `describe`, `logs`, `exec`, and output formats.
4. Namespaces: separate work in one cluster.

### 02 — Intermediate

1. Labels and selectors: how Kubernetes finds things.
2. Declarative configuration with `kubectl apply`, `diff`, and `delete -f`.
3. Contexts and kubeconfig: work with more than one cluster.
4. Debugging a Pod that will not start: events, `ImagePullBackOff`, `CrashLoopBackOff`, and `Pending`.
5. Multi-container Pods and init containers.

Challenge: fix three broken Pods, given only their symptoms.
