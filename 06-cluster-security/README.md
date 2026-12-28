# 06 — Cluster security

Decide who can do what in your cluster, and what the cluster refuses to run. Earlier topics hardened each Pod; this one
protects the cluster around them, and shows how to prove that the protection works.

Security basics (non-root containers, resource limits, no secrets in manifests) are taught from level `01` in every topic
([ADR-0001](../docs/adr/0001-topics-levels-and-the-kind-folder.md)), so this topic starts at level `03`.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [03 — Advanced](03-advanced/README.md) | Give people and applications the least privilege they need, and find permissions that give away more than they seem to | 3–4 h so far |

Level 03 is in progress. Still planned: Pod Security Standards, quotas and default limits, admission policies, a challenge, and
interview questions. Level `04-expert` (audit logs, encryption at rest, signature checks, and a cluster threat model) comes later.

## Prerequisites

- Topics [`01-cluster-basics`](../01-cluster-basics/README.md) to [`04-configuration-and-storage`](../04-configuration-and-storage/README.md),
  levels `00` to `02`.
- Container hardening (capabilities, seccomp, read-only file systems) is taught in
  [`lele-docker/05-container-security`](https://github.com/lele4all/lele-docker/tree/main/05-container-security) and not repeated here.

## How to work through this topic

1. Run every command yourself, from the root of your clone of this repository, on the cluster from
   [`kind/single-node.yaml`](../kind/single-node.yaml). Some lessons show how permissions are abused: use only your own cluster.
2. Do the exercises before you open their solutions.

CI applies every example to a Kind cluster, and checks both what must be allowed and what must be refused.
