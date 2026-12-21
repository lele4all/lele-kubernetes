# 04 — Configuration and storage

Keep configuration and secrets out of your images, and keep data when Pods come and go: from ConfigMaps and Secrets
to persistent volumes and a PostgreSQL database running inside the cluster.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Check that you have what this topic needs | 15 min |
| [01 — Beginner](01-beginner/README.md) | Configure applications with ConfigMaps and Secrets | 2–3 h |
| [02 — Intermediate](02-intermediate/README.md) | Store data in persistent volumes and run PostgreSQL as a StatefulSet | 5–6 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about configuration, secrets, and storage | 1–2 h |

Level `03-advanced` (secret management, backups, database operators) is planned after the first milestone.

## How to work through this topic

1. Do the levels in order. Level 00 is a self-check that tells you what to revisit first.
2. Run every command yourself, from the root of your clone of this repository, on the cluster from
   [`kind/single-node.yaml`](../kind/single-node.yaml). Its default StorageClass provisions volumes as folders on the
   node, so you need no cloud account and no extra installation.
3. Do the exercises before you open their solutions, then try the
   [challenge](02-intermediate/challenges/01-keep-the-data.md) at the end of level 02.
4. Practice answering the [interview questions](interview/README.md) out loud.

Every example manifest is validated in CI against Kubernetes 1.37 and applied to a Kind cluster with a server-side dry
run. The Secrets in the examples hold obviously fake values: Secrets are only base64-encoded, never put a real
credential in a manifest.
