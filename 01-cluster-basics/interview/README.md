# Interview preparation — Cluster basics

Ten questions interviewers ask about clusters, Pods, and `kubectl`, from junior to senior roles. For each one: the
reasoning a good answer shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read. Interviewers care more about **why** than about command flags.

| # | Question | Level |
| --- | --- | --- |
| 1 | [What Kubernetes is for](#1-what-problem-does-kubernetes-solve) | 01 |
| 2 | [What a cluster is made of](#2-what-are-the-main-parts-of-a-kubernetes-cluster) | 01 |
| 3 | [Pod versus container](#3-what-is-a-pod-and-why-not-just-run-containers) | 01 |
| 4 | [Namespaces](#4-what-are-namespaces-for-and-what-do-they-not-do) | 01 |
| 5 | [Desired state](#5-what-does-declarative-mean-in-kubernetes) | 01 |
| 6 | [Labels and selectors](#6-what-are-labels-and-selectors-used-for) | 02 |
| 7 | [`apply` versus `create`](#7-what-is-the-difference-between-kubectl-create-and-kubectl-apply) | 02 |
| 8 | [A Pod stuck in `Pending`](#8-a-pod-is-stuck-in-pending-how-do-you-find-out-why) | 02 |
| 9 | [`CrashLoopBackOff`](#9-a-pod-is-in-crashloopbackoff-what-do-you-do) | 02 |
| 10 | [Sidecars and init containers](#10-when-would-you-put-two-containers-in-one-pod) | 02 |

## 1. What problem does Kubernetes solve?

**A good answer:** running containers on **many machines** reliably. Kubernetes decides where each container runs,
restarts or replaces it when it or its node fails, scales it, connects it to other services, and rolls out new versions
without downtime. You describe the desired state in manifests; controllers keep the cluster in that state.
Mention the cost too: it is a complex system, and a single small service may not need it.

**Common wrong answer:** "It is a tool to run Docker containers." Kubernetes uses a container runtime such as
containerd, not Docker, and running one container is the easy part. The value is in scheduling, self-healing, and
a common API for everything around the container.

**Follow-ups:** When would you **not** use Kubernetes? (One small application, a team without operations experience,
or when a managed platform such as a serverless service is simpler.) What runs the containers on each node?
(The kubelet, through a container runtime such as containerd.)

## 2. What are the main parts of a Kubernetes cluster?

**A good answer:** a **control plane** and **nodes**. The control plane has the **API server** (the only component
everyone talks to), **etcd** (the database of desired and actual state), the **scheduler** (picks a node for each new
Pod), and the **controller manager** (loops that make actual state match desired state). Each node runs the
**kubelet** (starts and watches the node's Pods), a **container runtime**, and usually **kube-proxy** (Service networking).

**Common wrong answer:** "The master node runs the containers and the workers copy it." The control plane decides;
nodes run the workloads. And components never talk to etcd directly, except the API server.

**Follow-ups:** What happens to running Pods if the API server goes down? (They keep running; nothing new is scheduled
or repaired until it is back.) Why is etcd backed up? (It **is** the cluster's state.)

## 3. What is a Pod, and why not just run containers?

**A good answer:** a Pod is the smallest unit Kubernetes schedules: one or more containers that always run on the
same node and share a network namespace (one IP, `localhost` between them) and volumes. Most Pods have one container.
The Pod gives Kubernetes one thing to schedule, restart, and give an IP to, and lets tightly coupled helpers, such as
a log shipper, live next to the main container.

**Common wrong answer:** "A Pod is a container." A Pod wraps containers; two containers in one Pod cannot use the same
port, because they share the network.

**Follow-ups:** Is a Pod's IP stable? (No: a replaced Pod gets a new IP, which is why Services exist.) Do you usually
create Pods directly? (No: Deployments, Jobs, and StatefulSets create them, in `02-workloads`.)

## 4. What are namespaces for, and what do they not do?

**A good answer:** namespaces divide one cluster into named groups for **organization and access control**: names
only need to be unique inside a namespace, and RBAC rules, resource quotas, and limit ranges apply per namespace.
Teams or environments (dev, test) commonly get their own. Some objects, such as nodes and namespaces themselves, are
cluster-wide.

**Common wrong answer:** "Namespaces isolate workloads, so dev cannot reach prod." By default Pods in different
namespaces can talk to each other over the network. Isolation needs NetworkPolicies (`03-networking`), RBAC, and
often separate clusters for production.

**Follow-ups:** What happens when you delete a namespace? (Everything in it is deleted.) How do you reach a Service in
another namespace? (`<service>.<namespace>.svc.cluster.local`, in `03-networking`.)

## 5. What does "declarative" mean in Kubernetes?

**A good answer:** you describe the **desired state** ("three replicas of this image") in a manifest and submit it;
controllers compare it with the **actual state** and act until they match, again and again, forever. That is why a
deleted Pod of a Deployment comes back. Manifests in Git become the source of truth that can be reviewed, versioned,
and applied the same way in every environment.

**Common wrong answer:** "Declarative means using YAML instead of commands." `kubectl run` and `kubectl apply` both
end up as objects in the API. The difference is whether you describe the end state and let the system converge, or
issue one-off steps.

**Follow-ups:** What is a reconciliation loop? (Observe, compare, act, repeat: the controller pattern, in `03-advanced`.)
What is GitOps? (An agent applies what is in Git, continuously.)

## 6. What are labels and selectors used for?

**A good answer:** labels are key-value pairs on objects; selectors are queries over labels. Kubernetes uses them to
connect objects: a Service finds its Pods by selector, a Deployment owns the Pods that match its selector, and a
NetworkPolicy targets Pods by label. People use them to filter (`kubectl get pods -l app=web,env=prod`) and to bulk
operate. Recommended keys include `app.kubernetes.io/name` and `app.kubernetes.io/version`.

**Common wrong answer:** "Labels are comments." Those are **annotations**: non-identifying data that selectors
cannot query, such as a ticket number or a tool's configuration.

**Follow-ups:** What happens if you remove the label a Service selects on from one Pod? (It stops receiving traffic but
keeps running, a common debugging trick.)

## 7. What is the difference between `kubectl create` and `kubectl apply`?

**A good answer:** `create` is **imperative**: make this object; it fails with `AlreadyExists` if it exists.
`apply` is **declarative**: make the cluster match this file; it creates, updates, or does nothing. `apply` records
what you applied, so a later apply can work out what you removed from the file. With `kubectl diff` you see the change
before you make it, which is how changes are reviewed in CI.

**Common wrong answer:** "They are the same; apply is newer." They behave differently on the second run, and mixing
them (create, then edit live, then apply) is how clusters drift from Git.

**Follow-ups:** What is server-side apply? (`kubectl apply --server-side`: the API server tracks which manager owns each
field, so several tools can share an object without overwriting each other.) Why does changing a Pod's memory limit
with `apply` fail? (Most Pod fields are immutable; you replace the Pod, or let a Deployment do it.)

## 8. A Pod is stuck in `Pending`. How do you find out why?

**A good answer:** `Pending` means the Pod is accepted but not running, usually because the **scheduler** cannot place
it. Read the events with `kubectl describe pod`: `FailedScheduling` says why, for example insufficient CPU or memory
for the **requests**, a `nodeSelector` or affinity that no node matches, taints without tolerations, or an unbound
PersistentVolumeClaim. Then compare the request with `kubectl describe node` (allocatable and allocated resources).

**Common wrong answer:** "Restart the Pod" or "add more memory to the limit." Scheduling looks at **requests**, not
limits, and a restart does not change the reason.

**Follow-ups:** What is the difference between `Pending` and `ContainerCreating`? (Scheduled to a node, but the image
pull or volume mount is still in progress.) How would the cluster fix itself? (A cluster autoscaler adds a node.)

## 9. A Pod is in `CrashLoopBackOff`. What do you do?

**A good answer:** the container starts and exits, again and again, and the kubelet waits longer between restarts.
The problem is usually inside the container, so: `kubectl logs <pod> --previous` for the output of the crashed run,
`kubectl describe pod` for the exit code and the reason (`Error`, `OOMKilled`), and the events. Common causes: missing
configuration, a wrong command, a dependency that is not ready, an OOM kill, or a liveness probe that kills a slow
start. Fix the cause in the manifest; restarting does not help.

**Common wrong answer:** "Delete the Pod so it starts fresh." The new Pod crashes the same way, and if the Pod is not
managed by a controller you lose it.

**Follow-ups:** Why `--previous`? (Without it you read the new, possibly empty run.) What does exit code 137 mean?
(Killed by signal 9, often by the out-of-memory killer.) What if the image has no shell to debug with?
(`kubectl debug` with an ephemeral container, in `02-workloads`.)

## 10. When would you put two containers in one Pod?

**A good answer:** only when they must share the Pod's lifecycle, node, network, or volumes: a helper that is part of
the application. Examples: a **sidecar** that ships logs, refreshes certificates, or proxies traffic; an **init
container** that must finish before the app starts, such as waiting for a dependency or running a schema migration.
Two services that scale separately, such as a web app and its database, belong in separate Pods.

**Common wrong answer:** "Put the app and the database in one Pod so they can use `localhost`." They could not scale,
update, or fail separately, and deleting the Pod would delete both.

**Follow-ups:** What are native sidecars? (Init containers with `restartPolicy: Always`, stable since Kubernetes 1.33:
they start before the main containers and stop after them.) What happens if an init container fails? (It is retried,
and the main containers never start, so the Pod shows `Init:Error` or `Init:CrashLoopBackOff`.)
