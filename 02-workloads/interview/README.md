# Interview preparation — Workloads

Ten questions interviewers ask about Deployments, rollouts, probes, resources, and batch work, from junior to senior
roles. For each one: the reasoning a good answer shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read. Interviewers care more about **why** than about command flags.

| # | Question | Level |
| --- | --- | --- |
| 1 | [Deployment, ReplicaSet, and Pod](#1-how-do-a-deployment-a-replicaset-and-a-pod-relate) | 01 |
| 2 | [A deleted Pod comes back](#2-you-delete-a-pod-and-a-new-one-appears-why) | 01 |
| 3 | [Scaling and Git](#3-someone-ran-kubectl-scale-in-production-what-is-the-problem) | 01 |
| 4 | [How a rolling update works](#4-how-does-a-rolling-update-work-and-how-do-you-make-it-safe) | 02 |
| 5 | [A rollout went wrong](#5-a-new-version-is-failing-in-production-what-do-you-do) | 02 |
| 6 | [Readiness versus liveness](#6-what-is-the-difference-between-readiness-and-liveness-probes) | 02 |
| 7 | [Requests versus limits](#7-what-is-the-difference-between-requests-and-limits) | 02 |
| 8 | [Quality-of-service classes](#8-what-are-quality-of-service-classes-and-why-do-they-matter) | 02 |
| 9 | [Deployment, Job, or CronJob](#9-when-do-you-use-a-job-or-a-cronjob-instead-of-a-deployment) | 02 |
| 10 | [DaemonSets](#10-when-would-you-use-a-daemonset) | 02 |

## 1. How do a Deployment, a ReplicaSet, and a Pod relate?

**A good answer:** a **Deployment** manages **ReplicaSets**, and each ReplicaSet manages identical **Pods**. The
ReplicaSet's only job is to keep N copies of one Pod template running. The Deployment adds versions: when the template
changes, it creates a new ReplicaSet and moves Pods from the old one to the new one, keeping old ReplicaSets for
rollback. Owner references link them, so deleting the Deployment deletes everything below it.

**Common wrong answer:** "A Deployment runs the Pods directly." It never touches Pods; it scales ReplicaSets, and that
indirection is what makes rollbacks cheap.

**Follow-ups:** Why not create ReplicaSets yourself? (No rolling updates or history.) What does the
`pod-template-hash` label do? (It keeps the Pods of different ReplicaSets of one Deployment apart.)

## 2. You delete a Pod and a new one appears. Why?

**A good answer:** the Pod belongs to a ReplicaSet (usually through a Deployment). Its controller watches the API
server, sees fewer Pods matching its selector than desired, and creates a replacement, with a new name and a new IP.
This is the reconciliation loop: desired state versus actual state. To get rid of the Pods, scale the Deployment or
delete it.

**Common wrong answer:** "Kubernetes restarted the Pod." A Pod is never restarted or moved; it is **replaced**.
Containers inside a Pod are restarted, which is a different thing.

**Follow-ups:** What happens if you change a Pod's labels so it no longer matches? (The ReplicaSet releases it, keeps
it running, and creates a replacement: a debugging trick to take a Pod out of rotation.)

## 3. Someone ran `kubectl scale` in production. What is the problem?

**A good answer:** the live state no longer matches the manifests in Git, so the next `kubectl apply`, Helm upgrade,
or GitOps sync silently changes the replica count back. Manual scaling is fine in an emergency, but the change must be
made in Git right after, or the replica count should be owned by an autoscaler instead of the manifest.

**Common wrong answer:** "Nothing, scaling is safe." Scaling itself is safe; drift between Git and the cluster is not.

**Follow-ups:** How do you scale automatically? (A HorizontalPodAutoscaler, in `03-advanced`.) Who owns the field
then? (The autoscaler; remove `replicas` from the manifest so they do not fight.)

## 4. How does a rolling update work, and how do you make it safe?

**A good answer:** changing the Pod template creates a new ReplicaSet. The Deployment scales it up and the old one down
step by step, within `maxSurge` (extra Pods allowed) and `maxUnavailable` (Pods allowed to be missing). A new Pod
counts as available only when its **readiness probe** passes, so without probes the rollout trusts any running
container. For zero downtime: a readiness probe, `maxUnavailable: 0`, enough resources for the surge Pods, and a
graceful shutdown (a `preStop` delay so traffic stops before the process does).

**Common wrong answer:** "Kubernetes updates the Pods one by one in place." Pods are replaced, never updated, and the
pace is set by readiness, not by a timer.

**Follow-ups:** When would you use `Recreate`? (When two versions must never run together, for example an incompatible
database migration, and you accept downtime.) What are blue-green and canary releases? (Two strategies above
Deployments, usually with a service mesh, the Gateway API, or Argo Rollouts.)

## 5. A new version is failing in production. What do you do?

**A good answer:** first stop the damage: `kubectl rollout undo` scales the previous ReplicaSet back up in seconds,
because it still exists. A rollout with a bad image usually stalls on its own, since the new Pods never become ready
and `maxUnavailable` protects the old ones. Then find the cause (`rollout status`, events, logs), and fix it in Git, so
that the next deploy does not bring the bug back.

**Common wrong answer:** "Fix the code and deploy forward." Sometimes right, but while you fix it, users are failing;
roll back first unless the fix is trivial or a data change makes rolling back unsafe.

**Follow-ups:** How does `rollout undo` interact with GitOps? (The sync reverts it unless you revert in Git: roll back
in Git.) What is `progressDeadlineSeconds`? (How long a rollout may make no progress before it is marked failed.)

## 6. What is the difference between readiness and liveness probes?

**A good answer:** **readiness** decides whether a Pod receives traffic: when it fails, the Pod is removed from its
Services but keeps running. **Liveness** decides whether the container is restarted: when it fails, the kubelet kills
and restarts it. A **startup** probe holds the other two off until a slow application has started. Readiness should
reflect "can I serve now?" Liveness should only catch a deadlocked process, so it must be cheap and must not depend on
other services.

**Common wrong answer:** using the same deep health check, one that also checks the database, for both. When the
database is slow, liveness restarts every Pod at once and turns a slowdown into an outage.

**Follow-ups:** What happens without a readiness probe? (The Pod is ready as soon as its containers run, even if the
application is still starting.) Why not a very long `initialDelaySeconds` instead of a startup probe? (It delays
detection of real hangs for every restart.)

## 7. What is the difference between requests and limits?

**A good answer:** **requests** are what the scheduler reserves on a node: a Pod is placed only where its requests fit,
and under contention CPU is shared in proportion to requests. **Limits** are a ceiling enforced at runtime: above its
CPU limit a container is throttled; above its memory limit it is killed (OOMKilled, exit code 137). CPU is compressible
(slower), memory is not (killed).

**Common wrong answer:** "Requests are the minimum and limits are the maximum the app will use." Requests are a
reservation for scheduling, not a guarantee that the app uses them; the actual usage can be far below or above.

**Follow-ups:** Should you set CPU limits? (A debated point: many teams set CPU requests and memory limits but no CPU
limits, to avoid throttling.) How do you choose values? (Measure real usage, for example with metrics-server or
Prometheus, then add headroom.)

## 8. What are quality-of-service classes, and why do they matter?

**A good answer:** Kubernetes derives a class from requests and limits. **Guaranteed**: every container has requests
equal to limits for CPU and memory. **Burstable**: some requests or limits, but not equal. **BestEffort**: none. When a
node runs out of memory, the kubelet evicts BestEffort Pods first, then Burstable Pods that use more than they
requested, and Guaranteed Pods last. Critical workloads should be Guaranteed, or at least have realistic requests.

**Common wrong answer:** "It is a priority you set in the manifest." You cannot set the class; it follows from the
resources. Scheduling priority is a separate feature, PriorityClass.

**Follow-ups:** How do you make sure nobody deploys BestEffort Pods? (A LimitRange with defaults per namespace, or a
policy engine, in `06-cluster-security`.)

## 9. When do you use a Job or a CronJob instead of a Deployment?

**A good answer:** a Deployment runs processes that should **never** stop, such as servers. A **Job** runs work that
**finishes**: it retries failed Pods up to `backoffLimit` and is complete when enough Pods succeed (`completions`,
optionally in parallel). A **CronJob** creates a Job on a schedule. Jobs should be idempotent, because a Pod can run
twice after a node failure or a retry.

**Common wrong answer:** "Run the batch script in a Deployment with a sleep loop." The Deployment restarts it forever,
nothing records success or failure, and retries are uncontrolled.

**Follow-ups:** What does `concurrencyPolicy: Forbid` do? (Skips a run while the previous one is still running.) What
happens to finished Jobs? (They stay until deleted; `ttlSecondsAfterFinished` and the CronJob history limits clean them
up.)

## 10. When would you use a DaemonSet?

**A good answer:** when exactly one copy must run on every node, or on every node of a group: log collectors, metrics
agents, network plugins (Kind's own `kindnet` and `kube-proxy` are DaemonSets), storage drivers, security agents. New
nodes get the Pod automatically. Control-plane nodes are usually tainted, so the DaemonSet needs a toleration to run
there.

**Common wrong answer:** "To run an application on several nodes for high availability." That is a Deployment with
enough replicas and spreading rules; a DaemonSet ties the number of copies to the number of nodes, not to the load.

**Follow-ups:** How do you run it on only some nodes? (A `nodeSelector` or node affinity.) How is it updated? (Rolling
update, one node at a time by default.)
