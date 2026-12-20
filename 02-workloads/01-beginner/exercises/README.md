# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution, and clean up at the end of each exercise.

## Exercise 1 — ReplicaSets

Lesson: [Why a Pod is not enough: ReplicaSets](../01-replicasets.md)

1. Apply [`examples/replicaset-web.yaml`](../examples/replicaset-web.yaml) and wait for its Pods.
2. Delete **all** its Pods with one command. What do you see right after?
3. Scale the ReplicaSet to one Pod. Which Pods are deleted?
4. Delete the ReplicaSet.

<details>
<summary>Solution</summary>

```bash
kubectl apply -f 02-workloads/01-beginner/examples/replicaset-web.yaml
kubectl wait --for=condition=Ready pod -l app=web --timeout=120s
kubectl delete pods -l app=web
kubectl get pods -l app=web
```

```text
replicaset.apps/web created
pod/web-4spqd condition met
pod/web-btdc8 condition met
pod/web-mp2pv condition met
pod "web-4spqd" deleted from default namespace
pod "web-btdc8" deleted from default namespace
pod "web-mp2pv" deleted from default namespace
NAME        READY   STATUS    RESTARTS   AGE
web-8bhm4   1/1     Running   0          1s
web-g7pcx   1/1     Running   0          1s
web-vkz2k   1/1     Running   0          1s
```

Three new Pods, one second old: the ReplicaSet replaced all of them while the old ones were stopping.

```bash
kubectl scale replicaset web --replicas=1
kubectl get pods -l app=web
```

```text
replicaset.apps/web scaled
NAME        READY   STATUS    RESTARTS   AGE
web-vkz2k   1/1     Running   0          4s
```

The ReplicaSet chose which two to delete. It prefers Pods that are not yet scheduled or ready, then the newest ones;
you cannot pick. Clean up with `kubectl delete -f 02-workloads/01-beginner/examples/replicaset-web.yaml`.

</details>

## Exercise 2 — Deployments

Lesson: [Deployments](../02-deployments.md)

1. Create a Deployment named `hello` with two Pods running `sleep 3600` in `alpine:3.25`, with one `kubectl create`
   command and no file.
2. List the Deployment, its ReplicaSet, and its Pods with one command.
3. Delete the Deployment. What happens to the ReplicaSet and the Pods?

<details>
<summary>Solution</summary>

Everything after `--` becomes the container's command:

```bash
kubectl create deployment hello --image=alpine:3.25 --replicas=2 -- sleep 3600
kubectl rollout status deployment/hello
kubectl get deployment,replicaset,pods -l app=hello
```

```text
deployment.apps/hello created
Waiting for deployment "hello" rollout to finish: 0 of 2 updated replicas are available...
Waiting for deployment "hello" rollout to finish: 1 of 2 updated replicas are available...
deployment "hello" successfully rolled out
NAME                    READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/hello   2/2     2            2           2s

NAME                               DESIRED   CURRENT   READY   AGE
replicaset.apps/hello-5bb48c9545   2         2         2       2s

NAME                         READY   STATUS    RESTARTS   AGE
pod/hello-5bb48c9545-c96kl   1/1     Running   0          2s
pod/hello-5bb48c9545-g84mq   1/1     Running   0          2s
```

`kubectl create deployment` labels everything `app=<name>`, which is why `-l app=hello` finds all three kinds.

```bash
kubectl delete deployment hello
kubectl get replicaset,pods -l app=hello
```

```text
deployment.apps "hello" deleted from default namespace
NAME                         READY   STATUS        RESTARTS   AGE
pod/hello-5bb48c9545-c96kl   1/1     Terminating   0          7s
pod/hello-5bb48c9545-g84mq   1/1     Terminating   0          7s
```

The ReplicaSet is already gone and the Pods are stopping: deleting an owner deletes its dependents (cascading
deletion). `sleep` ignores the stop signal, so these Pods wait for the 30-second grace period before they are killed.
You met the same behavior in `lele-docker` with `docker stop`.

</details>

## Exercise 3 — Scaling a Deployment

Lesson: [Scaling a Deployment](../03-scaling.md)

1. Apply [`examples/deployment-web.yaml`](../examples/deployment-web.yaml) and scale it to six Pods.
2. On which node does each Pod run, and does each one have its own IP address?
3. Apply the manifest again. How many Pods are left, and why?
4. Delete the Deployment.

<details>
<summary>Solution</summary>

```bash
kubectl apply -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl scale deployment web --replicas=6
kubectl rollout status deployment/web
kubectl get pods -l app=web -o wide
```

```text
NAME                   READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
web-6675fd6f4d-6t9gv   1/1     Running   0          1s    10.244.0.31   lele-control-plane   <none>           <none>
web-6675fd6f4d-dfkst   1/1     Running   0          1s    10.244.0.28   lele-control-plane   <none>           <none>
web-6675fd6f4d-hgqpc   1/1     Running   0          1s    10.244.0.32   lele-control-plane   <none>           <none>
web-6675fd6f4d-p4jl7   1/1     Running   0          1s    10.244.0.33   lele-control-plane   <none>           <none>
web-6675fd6f4d-vtchh   1/1     Running   0          1s    10.244.0.29   lele-control-plane   <none>           <none>
web-6675fd6f4d-xpcxz   1/1     Running   0          1s    10.244.0.30   lele-control-plane   <none>           <none>
```

All six run on the only node, each with its own IP. On a cluster with more nodes, the scheduler spreads them.
Connecting to six changing IPs is the problem Services solve in `03-networking`.

```bash
kubectl apply -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl get deployment web
```

```text
deployment.apps/web configured
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    3/3     3            3           5s
```

Three: the manifest says `replicas: 3`, and `apply` makes the cluster match the manifest. Clean up with
`kubectl delete -f 02-workloads/01-beginner/examples/deployment-web.yaml`.

</details>
