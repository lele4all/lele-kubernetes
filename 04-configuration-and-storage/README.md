# 04 — Configuration and storage

Keep configuration and secrets out of your images, and keep data when Pods come and go: from ConfigMaps and Secrets
to persistent volumes and a PostgreSQL database running inside the cluster.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Check that you have what this topic needs | 15 min |
| 01 — Beginner | Configure applications with ConfigMaps and Secrets | 2–3 h |
| 02 — Intermediate | Store data in persistent volumes and run PostgreSQL as a StatefulSet | 5–6 h |
| Interview preparation | Answer common interview questions about configuration, secrets, and storage | 1–2 h |

Level `03-advanced` (secret management, backups, database operators) is planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

Links to [02 — Workloads](../02-workloads/README.md), levels `00` to `02`, and to the storage topic of `lele-docker`.

### 01 — Beginner

1. ConfigMaps: settings as environment variables and files.
2. Secrets, and why base64 is not encryption.

### 02 — Intermediate

1. Volumes, PersistentVolumes, and PersistentVolumeClaims.
2. StorageClasses and dynamic provisioning on Kind.
3. StatefulSets: stable names and storage for each Pod.
4. PostgreSQL in the cluster with the official image ([ADR-0004](../docs/adr/0004-guided-project-deployment.md)).

Challenge: delete the database Pod and prove that no data is lost.
