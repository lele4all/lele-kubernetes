# Interview preparation — Configuration and storage

Ten questions interviewers ask about ConfigMaps, Secrets, volumes, StatefulSets, and databases in Kubernetes, from
junior to senior roles. For each one: the reasoning a good answer shows, a common wrong answer, and the follow-up you
are likely to get.

Try to answer out loud before you read. Interviewers care more about **why** than about command flags.

| # | Question | Level |
| --- | --- | --- |
| 1 | [Configuration outside the image](#1-why-should-configuration-live-outside-the-container-image) | 01 |
| 2 | [ConfigMaps versus Secrets](#2-what-is-the-difference-between-a-configmap-and-a-secret) | 01 |
| 3 | [Are Secrets secret?](#3-are-kubernetes-secrets-secure-by-default) | 01 |
| 4 | [Environment variables or files](#4-should-an-application-read-its-settings-from-environment-variables-or-from-files) | 01 |
| 5 | [Changing a setting](#5-you-changed-a-configmap-and-the-application-still-uses-the-old-value-why) | 01 |
| 6 | [PV, PVC, and StorageClass](#6-how-do-persistentvolumes-persistentvolumeclaims-and-storageclasses-fit-together) | 02 |
| 7 | [Access modes](#7-what-does-readwriteonce-really-mean) | 02 |
| 8 | [Reclaim policies](#8-which-command-deletes-the-data-of-a-database-running-in-kubernetes) | 02 |
| 9 | [StatefulSet versus Deployment](#9-when-do-you-use-a-statefulset-instead-of-a-deployment) | 02 |
| 10 | [Databases in the cluster](#10-should-you-run-your-production-database-in-kubernetes) | 02 |

## 1. Why should configuration live outside the container image?

**A good answer:** the same image should run unchanged in every environment, so that what you tested is what you ship.
Settings that change between environments (URLs, feature flags, page sizes) go into ConfigMaps, and credentials go
into Secrets. Changing a setting then needs no new build, and an image never carries a password that anyone who can
pull it could read.

**Common wrong answer:** "So that the image is smaller." Size has nothing to do with it; the point is one immutable
artifact and a clear split between code, configuration, and credentials.

**Follow-ups:** What belongs in the image, then? (Defaults that are the same everywhere, and the code. The Twelve-Factor
App's "config" factor is the usual reference.)

## 2. What is the difference between a ConfigMap and a Secret?

**A good answer:** both hold key-value data that Pods consume as environment variables or files. A Secret is meant for
sensitive data: its values are base64-encoded in the API, it is mounted on `tmpfs` so it never touches the node's disk,
it can be encrypted at rest in etcd when the cluster is configured for it, and RBAC usually grants access to Secrets
much more narrowly than to ConfigMaps.

**Common wrong answer:** "A Secret is encrypted and a ConfigMap is not." Encryption at rest is an option the cluster
administrator must enable; base64 is only an encoding.

**Follow-ups:** How large can a ConfigMap be? (About 1 MiB, the etcd object limit. Bigger content belongs in a volume
or an image.)

## 3. Are Kubernetes Secrets secure by default?

**A good answer:** not by themselves. Anyone who can read a Secret through the API, or create a Pod that mounts it in
its namespace, can decode it in one command. Making them safer takes several layers: encryption at rest for etcd, RBAC
that limits `get`, `list`, and `watch` on Secrets, separate namespaces, and, for important credentials, an external
secret manager (such as AWS Secrets Manager or Vault) synced into the cluster. Secrets also must never be committed to
Git in plain form.

**Common wrong answer:** "Yes, because you cannot see them in `kubectl get secrets`." The values are one
`kubectl get secret -o yaml` and one `base64 -d` away.

**Follow-ups:** How would you keep Secrets in a GitOps repository? (Encrypt them, for example with Sealed Secrets or
SOPS, or keep only a reference and let an operator fetch the value.)

## 4. Should an application read its settings from environment variables or from files?

**A good answer:** both work, and the choice depends on the setting. Environment variables are simple and every
language reads them, but they are fixed when the container starts, and they can leak into logs, crash reports, and
child processes. Files can hold structured content (a whole config file, a certificate), are updated in the running
container when the ConfigMap or Secret changes, and can have strict file permissions. Many teams use variables for
simple settings and files for credentials and certificates.

**Common wrong answer:** "Environment variables are more secure because they are only in memory." They are visible to
anything that can inspect the process and are often printed when an application dumps its environment.

**Follow-ups:** What happens to a volume mounted with `subPath` when the ConfigMap changes? (It is **not** updated.)

## 5. You changed a ConfigMap and the application still uses the old value. Why?

**A good answer:** environment variables are read once, when the container starts; changing the ConfigMap does not
change them. Mounted files are updated by the kubelet after a short delay, but the application must read the file
again to notice. The usual fix is to roll out new Pods, either with `kubectl rollout restart` or by putting a hash of
the configuration in a Pod template annotation so that a change triggers a rollout. Immutable ConfigMaps with a new
name per version make this explicit and safe to roll back.

**Common wrong answer:** "The ConfigMap needs a restart." ConfigMaps are only data; it is the Pods that need to be
replaced or to reread the file.

**Follow-ups:** Why might you mark a ConfigMap as `immutable`? (Protection from accidental changes, and less load on
the API server because the kubelet stops watching it.)

## 6. How do PersistentVolumes, PersistentVolumeClaims, and StorageClasses fit together?

**A good answer:** a PersistentVolumeClaim is a request from an application: "I need 1Gi I can read and write". A
PersistentVolume is a piece of real storage in the cluster. A StorageClass describes a kind of storage and names the
provisioner that creates volumes of that kind. With dynamic provisioning, a claim that names a class (or uses the
default one) makes the provisioner create a volume, and Kubernetes binds the two one-to-one. Developers write claims;
platform teams own the classes.

**Common wrong answer:** "You create a PersistentVolume for each application." That is static provisioning, which
almost nobody does on a modern cluster.

**Follow-ups:** What does `volumeBindingMode: WaitForFirstConsumer` change? (The volume is created only when a Pod uses
the claim, in the zone or on the node where that Pod is scheduled.)

## 7. What does ReadWriteOnce really mean?

**A good answer:** the volume can be mounted read-write by **one node** at a time. Several Pods on that node can all
use it, which can surprise people. `ReadWriteOncePod` restricts it to a single Pod in the whole cluster, which is what
most databases need. `ReadWriteMany` needs storage that supports shared access, such as a network file system; block
storage like Amazon EBS does not.

**Common wrong answer:** "Only one Pod can use it." That is `ReadWriteOncePod`, not `ReadWriteOnce`.

**Follow-ups:** Your Deployment with an RWO claim got stuck during a rolling update. Why? (The new Pod was scheduled on
another node and cannot attach the volume until the old Pod is gone. Use the `Recreate` strategy or a StatefulSet.)

## 8. Which command deletes the data of a database running in Kubernetes?

**A good answer:** deleting the Pod or even the StatefulSet does not: the claims stay. Deleting the
PersistentVolumeClaim does, when the volume's reclaim policy is `Delete`, which is the default for dynamically
provisioned volumes: the volume and the disk behind it are removed. With `Retain`, the volume and the data stay and an
administrator must clean them up or reuse them by hand. Namespace deletion deletes every claim in it, so it is the most
dangerous command of all.

**Common wrong answer:** "`kubectl delete statefulset`." The StatefulSet controller never deletes claims unless you set
a `persistentVolumeClaimRetentionPolicy` that asks for it.

**Follow-ups:** How would you protect a production database from that? (`Retain` on its StorageClass, RBAC that denies
deleting claims and namespaces, and backups stored outside the cluster.)

## 9. When do you use a StatefulSet instead of a Deployment?

**A good answer:** when each replica needs its own identity. A StatefulSet gives Pods stable names (`postgres-0`), a
stable DNS name through a headless Service, ordered start and stop, and its own volume per Pod through
`volumeClaimTemplates` that follows the Pod when it is replaced. Databases, message brokers, and anything that elects
a leader need that. Stateless web applications are better as Deployments: faster, parallel rollouts, and any Pod can
replace any other.

**Common wrong answer:** "Use a StatefulSet whenever the application has a volume." A single-replica application can
use a claim from a Deployment; the reason for a StatefulSet is per-replica identity and storage.

**Follow-ups:** Does a StatefulSet make PostgreSQL highly available? (No. It gives stable names and volumes; replication
and failover are the database's job, or an operator's.)

## 10. Should you run your production database in Kubernetes?

**A good answer:** it depends on the team. A managed database (Amazon RDS, Cloud SQL) gives backups, patching,
failover, and monitoring as a service, at a price, and is usually the right default for a small team. Running it in the
cluster can make sense with a mature operator (such as CloudNativePG), good storage, tested backups that leave the
cluster, and people who know how to operate it. A hand-written StatefulSet is fine for development, tests, and
learning, but it lacks failover, upgrades, and point-in-time recovery.

**Common wrong answer:** "Never: Kubernetes is only for stateless applications." Stateful workloads have been
supported for years; the question is operational maturity, not technical possibility.

**Follow-ups:** How do you know your backups work? (Restore them regularly into a fresh environment and check the data,
as in exercise 4 of level 02.)
