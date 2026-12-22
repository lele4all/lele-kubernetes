# Challenge: keep the catalog available when a node fails

Nodes go away all the time: upgrades drain them, hardware fails, and cloud providers reclaim them. The LeLe Shop
catalog must keep answering while that happens. Today, whether it does is a matter of luck.

Start from the end of the [guided project](../guided-project/README.md). Use the three-node cluster from
[`kind/multi-node.yaml`](../../../kind/multi-node.yaml); it needs more memory, so delete the single-node cluster
first.

## See the problem

```bash
kind create cluster --config kind/multi-node.yaml
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl get nodes
helm install shop 05-packaging-and-delivery/02-intermediate/guided-project/charts/lele-shop-catalog --wait --timeout 5m
kubectl get pods -l app.kubernetes.io/instance=shop -o wide
```

```text
NAME                       STATUS   ROLES           AGE   VERSION
lele-multi-control-plane   Ready    control-plane   24s   v1.37.0
lele-multi-worker          Ready    <none>          14s   v1.37.0
lele-multi-worker2         Ready    <none>          14s   v1.37.0
NAME                            READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
shop-catalog-5d8f5d99c5-85q6k   1/1     Running   0          17s   10.244.2.2   lele-multi-worker2   <none>           <none>
shop-catalog-5d8f5d99c5-r9wf7   1/1     Running   0          17s   10.244.1.2   lele-multi-worker    <none>           <none>
shop-catalog-db-0               1/1     Running   0          17s   10.244.2.4   lele-multi-worker2   <none>           <none>
```

The outputs of `kind create cluster`, `kubectl wait`, and `helm install` are left out. Start the traffic checker,
[`survive-a-node-failure/traffic.yaml`](survive-a-node-failure/traffic.yaml): a Pod on the control-plane node that
calls `/products` through the Service twice a second and counts failures.

```bash
kubectl apply -f 05-packaging-and-delivery/02-intermediate/challenges/survive-a-node-failure/traffic.yaml
kubectl wait --for=condition=Ready pod/traffic --timeout=120s; sleep 5; kubectl get pod traffic -o wide; kubectl logs traffic --tail=2
```

```text
pod/traffic created
pod/traffic condition met
NAME      READY   STATUS    RESTARTS   AGE   IP           NODE                       NOMINATED NODE   READINESS GATES
traffic   1/1     Running   0          6s    10.244.0.5   lele-multi-control-plane   <none>           <none>
10:25:48 OK ok=9 failed=0
10:25:49 OK ok=10 failed=0
```

Now drain the worker that does **not** run PostgreSQL (here `lele-multi-worker`; check yours):

```bash
kubectl drain lele-multi-worker --ignore-daemonsets --delete-emptydir-data --timeout=120s
sleep 20; kubectl get nodes; kubectl get pods -l app.kubernetes.io/instance=shop -o wide
kubectl logs traffic --tail=1
```

```text
node/lele-multi-worker cordoned
Warning: ignoring DaemonSet-managed Pods: kube-system/kindnet-lthn2, kube-system/kube-proxy-c4m4v
evicting pod default/shop-catalog-5d8f5d99c5-r9wf7
pod/shop-catalog-5d8f5d99c5-r9wf7 evicted
node/lele-multi-worker drained
NAME                       STATUS                     ROLES           AGE   VERSION
lele-multi-control-plane   Ready                      control-plane   71s   v1.37.0
lele-multi-worker          Ready,SchedulingDisabled   <none>          61s   v1.37.0
lele-multi-worker2         Ready                      <none>          61s   v1.37.0
NAME                            READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
shop-catalog-5d8f5d99c5-85q6k   1/1     Running   0          47s   10.244.2.2   lele-multi-worker2   <none>           <none>
shop-catalog-5d8f5d99c5-xdrqt   1/1     Running   0          23s   10.244.2.5   lele-multi-worker2   <none>           <none>
shop-catalog-db-0               1/1     Running   0          47s   10.244.2.4   lele-multi-worker2   <none>           <none>
10:26:13 OK ok=56 failed=0
```

No request failed this time, but only by luck. Nothing in the chart forced the two catalog Pods onto different nodes,
and nothing stopped a drain from evicting both at once. After `kubectl uncordon lele-multi-worker`, every Pod of the
shop still runs on one node, and the next drain of that node takes the whole shop down.

## Requirements

1. Change the chart (templates, values, and schema), not the running objects. Bump the chart `version`.
2. The catalog runs at least 2 replicas, and the scheduler must never put two of them on the same node while another
   node can take one.
3. A voluntary disruption (a drain, an upgrade of the node) must never take away all ready catalog Pods at once.
4. A catalog Pod that is being stopped must stop receiving new requests before its process exits.
5. Make the new settings configurable with values, with defaults that work on the single-node lesson cluster too, and
   keep the guided project's CI job green.

## Acceptance criteria

- On a fresh multi-node cluster, `helm install` places the catalog Pods on different worker nodes, every time you try
  (install and uninstall at least three times).
- With the traffic checker running, draining the worker that does not run PostgreSQL ends with `failed=0`.
- `kubectl get pdb` shows a budget for the catalog, and a drain that would break it waits instead of evicting.
- `helm test shop --logs` passes before and after the drain.
- You can explain, in a few sentences, what happens when you drain the worker that **does** run PostgreSQL, and why the
  database Pod cannot move to the other worker on Kind (hint: look at the `nodeAffinity` of its PersistentVolume).
  Say what a production setup would do instead.

Hints: `topologySpreadConstraints`, `PodDisruptionBudget`, and a `preStop` hook. Read about what
`whenUnsatisfiable` changes on a cluster with a cordoned node.

No solution is provided. Share your solution and your explanation in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.

Clean up when you are done:

```bash
kubectl delete pod traffic
helm uninstall shop
kubectl delete pvc -l app.kubernetes.io/instance=shop
kind delete cluster --name lele-multi
```
