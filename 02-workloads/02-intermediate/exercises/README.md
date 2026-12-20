# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution, and clean up at the end of each exercise. All
of them use the `kind-lele` cluster, except exercise 5.

## Exercise 1 — Rolling updates and rollbacks

Lesson: [Rolling updates and rollbacks](../01-rolling-updates-and-rollbacks.md)

Release the way a team does, through the file instead of `kubectl set image`:

1. Copy [`examples/rollouts/shop-web.yaml`](../examples/rollouts/shop-web.yaml) to `/tmp/shop-web.yaml`, apply the
   copy, and wait for the rollout.
2. In the copy, change the image to `nginxinc/nginx-unprivileged:1.31-alpine` and add the annotation
   `kubernetes.io/change-cause: Upgrade nginx to 1.31` to the Deployment's `metadata`. Preview the change with
   `kubectl diff`, then apply it and show the rollout history.
3. "Revert the commit": apply the original file from the repository again. Look at the history once more. Which
   revision number does version 1.30 have now, and why is revision 1 gone?

<details>
<summary>Solution</summary>

```bash
cp 02-workloads/02-intermediate/examples/rollouts/shop-web.yaml /tmp/shop-web.yaml
kubectl apply -f /tmp/shop-web.yaml
kubectl rollout status deployment/shop-web
```

Edit `/tmp/shop-web.yaml`:

```yaml
metadata:
  name: shop-web
  annotations:
    kubernetes.io/change-cause: Upgrade nginx to 1.31
...
          image: nginxinc/nginx-unprivileged:1.31-alpine
```

```bash
kubectl diff -f /tmp/shop-web.yaml | grep "^[-+] "
```

```text
+    kubernetes.io/change-cause: Upgrade nginx to 1.31
-  generation: 1
+  generation: 2
-      - image: nginxinc/nginx-unprivileged:1.30-alpine
+      - image: nginxinc/nginx-unprivileged:1.31-alpine
```

`kubectl diff` shows what the API server would change, before you change it. Apply and look at the history:

```bash
kubectl apply -f /tmp/shop-web.yaml
kubectl rollout status deployment/shop-web
kubectl rollout history deployment/shop-web
```

```text
deployment.apps/shop-web configured
...
deployment "shop-web" successfully rolled out
deployment.apps/shop-web
REVISION  CHANGE-CAUSE
1         <none>
2         Upgrade nginx to 1.31
```

The reason comes from the file, so it is reviewed in the pull request with the change itself. Now revert:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/rollouts/shop-web.yaml
kubectl rollout status deployment/shop-web
kubectl rollout history deployment/shop-web
kubectl get deployment shop-web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

```text
deployment.apps/shop-web configured
...
deployment "shop-web" successfully rolled out
deployment.apps/shop-web
REVISION  CHANGE-CAUSE
2         Upgrade nginx to 1.31
3         <none>

nginxinc/nginx-unprivileged:1.30-alpine
```

Question 3: the Pod template is the same as revision 1's, so the Deployment reuses that old ReplicaSet and gives it the
next number, 3. A revision number is "when it was last used", not "which version". The change cause is `<none>`
because the original file has no annotation, and `kubectl apply` removed it. In a team, the revert commit would set
its own annotation.

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/rollouts/shop-web.yaml
```

</details>

## Exercise 2 — Startup, readiness, and liveness probes

Lesson: [Startup, readiness, and liveness probes](../02-probes.md)

1. Apply [`examples/probes/catalog-web.yaml`](../examples/probes/catalog-web.yaml), wait for the rollout, and scale it
   to three replicas.
2. Make **every** Pod report "not ready" by deleting `/tmp/ready` in each container. What do the Pods and the
   Deployment show after a few seconds? Are any containers restarted?
3. Create the file again in every Pod. How long does recovery take, and which probe setting decides it?

<details>
<summary>Solution</summary>

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/probes/catalog-web.yaml
kubectl rollout status deployment/catalog-web
kubectl scale deployment catalog-web --replicas=3
kubectl rollout status deployment/catalog-web
for p in $(kubectl get pods -l app=catalog-web -o name); do kubectl exec $p -- rm /tmp/ready; done
sleep 8
kubectl get pods -l app=catalog-web
kubectl get deployment catalog-web
```

```text
NAME                           READY   STATUS    RESTARTS   AGE
catalog-web-85fd56d854-8ndjz   0/1     Running   0          14s
catalog-web-85fd56d854-v7v9x   0/1     Running   0          11s
catalog-web-85fd56d854-w8z52   0/1     Running   0          14s
NAME          READY   UP-TO-DATE   AVAILABLE   AGE
catalog-web   0/3     3            0           14s
```

All three Pods are `Running` but `0/1` ready, and the Deployment has **0 available** replicas: a Service in front
of them would have no endpoints, and every request would fail. No container restarts, because the liveness probe
still passes: readiness takes a Pod out of traffic, liveness restarts it. This is why a readiness probe must check
only the Pod itself. If it checked a shared dependency, such as the database, one database outage would take every
Pod out of traffic at once.

```bash
for p in $(kubectl get pods -l app=catalog-web -o name); do kubectl exec $p -- touch /tmp/ready; done
sleep 8
kubectl get deployment catalog-web
```

```text
NAME          READY   UP-TO-DATE   AVAILABLE   AGE
catalog-web   3/3     3            3           23s
```

Question 3: within one `periodSeconds` of the readiness probe (5 s), plus the default `successThreshold` of 1.

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/probes/catalog-web.yaml
```

</details>

## Exercise 3 — Requests, limits, and quality-of-service classes

Lesson: [Requests, limits, and quality-of-service classes](../03-requests-and-limits.md)

1. Without running anything: which QoS class does [`examples/resources/memory-hog.yaml`](../examples/resources/memory-hog.yaml)
   get, and why?
2. Copy it to `/tmp/memory-ok.yaml` and raise only the memory limit to `64Mi`. Apply it and measure how long the Pod
   takes to log `Loaded.`. Check its QoS class and restart count.
3. Delete it, then raise the CPU limit of the copy to `500m` as well, and measure again. What explains the
   difference?

<details>
<summary>Solution</summary>

Question 1: **Burstable**. It sets requests and limits, but the requests (`10m`, `16Mi`) are lower than the limits.

```bash
sed 's/memory: 32Mi/memory: 64Mi/' 02-workloads/02-intermediate/examples/resources/memory-hog.yaml > /tmp/memory-ok.yaml
kubectl apply -f /tmp/memory-ok.yaml
kubectl wait --for=condition=Ready pod/memory-hog --timeout=120s
time (until kubectl logs memory-hog | grep -q Loaded; do sleep 2; done)
kubectl logs memory-hog
kubectl get pod memory-hog -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass,RESTARTS:.status.containerStatuses[0].restartCount
```

```text
pod/memory-hog created
pod/memory-hog condition met

real    0m14.353s
...
Loading 48 MB...
Loaded.
NAME         QOS         RESTARTS
memory-hog   Burstable   0
```

With 64 MiB the 48 MB fit, so the container is not killed. Now give it more CPU:

```bash
kubectl delete -f /tmp/memory-ok.yaml
sed -i 's/cpu: 50m/cpu: 500m/' /tmp/memory-ok.yaml
kubectl apply -f /tmp/memory-ok.yaml
kubectl wait --for=condition=Ready pod/memory-hog --timeout=120s
time (until kubectl logs memory-hog | grep -q Loaded; do sleep 1; done)
```

```text
pod/memory-hog created
pod/memory-hog condition met

real    0m1.095s
...
```

Question 3: about 14 seconds with a CPU limit of `50m`, about 1 second with `500m`. A CPU limit is never a reason to
kill a container: the kernel **throttles** it instead, so the work just takes longer. Memory over the limit kills;
CPU over the limit slows down. A slow application with low CPU use on its node is often a throttled one.

```bash
kubectl delete -f /tmp/memory-ok.yaml
```

</details>

## Exercise 4 — Jobs and CronJobs

Lesson: [Jobs and CronJobs](../04-jobs-and-cronjobs.md)

The catalog export of the lesson took 20 seconds for three parts, two at a time.

1. Write `/tmp/export-5.yaml`: a copy of [`examples/jobs/catalog-export.yaml`](../examples/jobs/catalog-export.yaml)
   named `catalog-export-fast`, with five parts that all run at the same time.
2. Apply it, list its Pods right away, wait for it to complete, and compare its duration with the lesson's.
3. Why is a higher `parallelism` not always better in a real cluster?

<details>
<summary>Solution</summary>

Change three fields in the copy:

```yaml
metadata:
  name: catalog-export-fast
spec:
  completions: 5
  parallelism: 5
```

```bash
kubectl apply -f /tmp/export-5.yaml
kubectl get pods -l job-name=catalog-export-fast
kubectl wait --for=condition=Complete job/catalog-export-fast --timeout=120s
kubectl get job catalog-export-fast
```

```text
job.batch/catalog-export-fast created
NAME                        READY   STATUS              RESTARTS   AGE
catalog-export-fast-5wp9l   0/1     Pending             0          0s
catalog-export-fast-9pz8b   0/1     ContainerCreating   0          0s
catalog-export-fast-c4fkq   0/1     Pending             0          0s
catalog-export-fast-ctg6d   0/1     Pending             0          0s
catalog-export-fast-z5znc   0/1     Pending             0          0s
job.batch/catalog-export-fast condition met
NAME                  STATUS     COMPLETIONS   DURATION   AGE
catalog-export-fast   Complete   5/5           9s         9s
```

Five Pods at once, and 9 seconds instead of 20 for more work.

Question 3: every parallel Pod needs its requests on some node, so a large `parallelism` can leave Pods `Pending` or
crowd out other workloads. The work itself may not scale either: five export Pods may overload the database they read
from. Choose `parallelism` from what the slowest dependency can take.

```bash
kubectl delete -f /tmp/export-5.yaml
```

</details>

## Exercise 5 — DaemonSets: one Pod per node

Lesson: [DaemonSets: one Pod per node](../05-daemonsets.md)

Start from the end of the lesson: the `lele-multi` cluster runs `node-agent` on its two workers.

1. Copy [`examples/daemonsets/node-agent.yaml`](../examples/daemonsets/node-agent.yaml) to `/tmp/node-agent.yaml` and
   add a toleration so that the agent also runs on the control-plane node. Apply it to `lele-multi`.
2. How many Pods does the DaemonSet want now, and were the old Pods replaced at the same time?
3. Delete the `lele-multi` cluster and check which cluster `kubectl` talks to now. Fix it.

<details>
<summary>Solution</summary>

The toleration goes into the Pod template's `spec`, next to `securityContext`:

```yaml
  template:
    ...
    spec:
      tolerations:
        - key: node-role.kubernetes.io/control-plane
          operator: Exists
          effect: NoSchedule
      securityContext:
```

```bash
kubectl apply -f /tmp/node-agent.yaml --context kind-lele-multi
kubectl rollout status daemonset/node-agent --context kind-lele-multi
kubectl get daemonset node-agent --context kind-lele-multi
kubectl get pods -l app=node-agent -o wide --context kind-lele-multi
```

```text
daemonset.apps/node-agent configured
Waiting for daemon set "node-agent" rollout to finish: 1 out of 3 new pods have been updated...
Waiting for daemon set "node-agent" rollout to finish: 2 out of 3 new pods have been updated...
Waiting for daemon set "node-agent" rollout to finish: 2 of 3 updated pods are available...
daemon set "node-agent" successfully rolled out
NAME         DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR   AGE
node-agent   3         3         3       3            3           <none>          69s
NAME               READY   STATUS    RESTARTS   AGE   IP           NODE                       NOMINATED NODE   READINESS GATES
node-agent-9hpdd   1/1     Running   0          2s    10.244.2.3   lele-multi-worker          <none>           <none>
node-agent-g2pkj   1/1     Running   0          66s   10.244.0.5   lele-multi-control-plane   <none>           <none>
node-agent-g7bjh   1/1     Running   0          33s   10.244.1.3   lele-multi-worker2         <none>           <none>
```

Question 2: `DESIRED` is 3, one per node. The ages (66 s, 33 s, 2 s) show the rolling update: the new Pod on the
control plane first, then one worker at a time, because the default `maxUnavailable` is 1.

```bash
kind delete cluster --name lele-multi
kubectl config current-context
kubectl config use-context kind-lele
kubectl get nodes
```

```text
Deleting cluster "lele-multi" ...
Deleted nodes: ["lele-multi-worker" "lele-multi-worker2" "lele-multi-control-plane"]
error: current-context is not set
Switched to context "kind-lele".
NAME                 STATUS   ROLES           AGE     VERSION
lele-control-plane   Ready    control-plane   3m56s   v1.37.0
```

Question 3: deleting a Kind cluster removes its context and leaves **no** current context, so every `kubectl` command
fails until you choose one. Always check the context after you add or remove a cluster.

</details>
