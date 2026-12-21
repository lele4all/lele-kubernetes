# StatefulSets: stable names and storage for each Pod

A Deployment's Pods are interchangeable: random names, shared claims, any order. A database cluster is not like that:
each member has an identity, its own data, and often a role (primary or replica). A **StatefulSet** gives each Pod a
stable name, a stable DNS name, and its own claim, and starts and stops them in order.

## Learning objectives

- Run a StatefulSet with a headless Service and a volume claim template.
- Reach each Pod by its own DNS name, and show that a replaced Pod keeps its name and data.
- Explain what happens to claims when a StatefulSet scales down or is deleted.

## Explanation

| | Deployment | StatefulSet |
| --- | --- | --- |
| Pod names | `web-56876695fb-2gxxd`, random | `web-0`, `web-1`, `web-2`, stable |
| DNS name per Pod | No | `web-0.web` through the headless Service in `serviceName` |
| Storage | Every Pod shares the claims in the template | `volumeClaimTemplates`: one claim per Pod, `html-web-0`, `html-web-1`, … |
| Start and stop | All at once | In order: `web-0` ready before `web-1` starts; scale down from the highest number |
| A Pod is replaced | New name, new IP | Same name, same claim, new IP |

Claims created from `volumeClaimTemplates` are **not** deleted when the StatefulSet scales down or is deleted. That
protects data, and means you clean them up yourself.

[`examples/statefulsets/web-statefulset.yaml`](examples/statefulsets/web-statefulset.yaml) runs three nginx Pods.
Each one writes "`<name>` first started at `<time>`" to its own volume, but only if the page does not exist yet, so
the page shows when that identity first started.

## Example

```bash
kubectl apply -f 04-configuration-and-storage/02-intermediate/examples/statefulsets/web-statefulset.yaml
kubectl rollout status statefulset/web --timeout=180s
kubectl get pods -l app=web -o wide
kubectl get pvc
```

```text
service/web created
statefulset.apps/web created
Waiting for 3 pods to be ready...
Waiting for 2 pods to be ready...
Waiting for 2 pods to be ready...
Waiting for 1 pods to be ready...
Waiting for 1 pods to be ready...
partitioned roll out complete: 3 new pods have been updated...
NAME    READY   STATUS    RESTARTS   AGE   IP            NODE                 NOMINATED NODE   READINESS GATES
web-0   1/1     Running   0          15s   10.244.0.24   lele-control-plane   <none>           <none>
web-1   1/1     Running   0          8s    10.244.0.26   lele-control-plane   <none>           <none>
web-2   1/1     Running   0          4s    10.244.0.28   lele-control-plane   <none>           <none>
NAME         STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
html-web-0   Bound    pvc-0b2a15c2-ae9f-42cb-a766-7e541ebdd989   50Mi       RWO            standard       <unset>                 16s
html-web-1   Bound    pvc-54b9f707-d8e2-4595-a63d-cdff0aa1438f   50Mi       RWO            standard       <unset>                 9s
html-web-2   Bound    pvc-19d9567e-cb7e-4d6d-9f05-de9eb416eaf8   50Mi       RWO            standard       <unset>                 5s
```

The ages show the order: `web-0` first, then `web-1`, then `web-2`, each with its own claim. Call each Pod by name
from `web-0` (the nginx image includes BusyBox `wget`), and look up the headless Service:

```bash
kubectl exec web-0 -- sh -c 'for i in 0 1 2; do wget -qO- http://web-$i.web:8080; done'
kubectl exec web-0 -- nslookup web.default.svc.cluster.local
```

```text
web-0 first started at 21:20:01
web-1 first started at 21:20:05
web-2 first started at 21:20:09
Server:  10.96.0.10
Address: 10.96.0.10:53

Name: web.default.svc.cluster.local
Address: 10.244.0.24
Name: web.default.svc.cluster.local
Address: 10.244.0.28
Name: web.default.svc.cluster.local
Address: 10.244.0.26
```

### A replaced Pod keeps its identity

```bash
kubectl delete pod web-1
kubectl wait --for=condition=Ready pod/web-1 --timeout=120s
kubectl get pods -l app=web
kubectl exec web-0 -- wget -qO- http://web-1.web:8080
```

```text
pod "web-1" deleted from default namespace
pod/web-1 condition met
NAME    READY   STATUS    RESTARTS   AGE
web-0   1/1     Running   0          18s
web-1   1/1     Running   0          1s
web-2   1/1     Running   0          7s
web-1 first started at 21:20:05
```

A new Pod, one second old, with the same name and the page from its first start: it got `html-web-1` back.

### Scaling keeps the claims

```bash
kubectl scale statefulset web --replicas=1
sleep 5; kubectl get pods -l app=web; kubectl get pvc
```

```text
statefulset.apps/web scaled
NAME    READY   STATUS    RESTARTS   AGE
web-0   1/1     Running   0          23s
NAME         STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
html-web-0   Bound    pvc-0b2a15c2-ae9f-42cb-a766-7e541ebdd989   50Mi       RWO            standard       <unset>                 23s
html-web-1   Bound    pvc-54b9f707-d8e2-4595-a63d-cdff0aa1438f   50Mi       RWO            standard       <unset>                 16s
html-web-2   Bound    pvc-19d9567e-cb7e-4d6d-9f05-de9eb416eaf8   50Mi       RWO            standard       <unset>                 12s
```

`web-1` and `web-2` are gone, their claims are not. Scale back up:

```bash
kubectl scale statefulset web --replicas=3
kubectl rollout status statefulset/web --timeout=180s
kubectl exec web-0 -- sh -c 'for i in 0 1 2; do wget -qO- http://web-$i.web:8080; done'
```

```text
statefulset.apps/web scaled
...
partitioned roll out complete: 3 new pods have been updated...
web-0 first started at 21:20:01
web-1 first started at 21:20:05
web-2 first started at 21:20:09
```

The new `web-1` and `web-2` reattached to their old claims. Keep the StatefulSet for exercise 3, which also cleans it
up.

> **In production:** a StatefulSet gives you identity and storage, not replication or failover: the database itself
> must do that. For PostgreSQL, operators such as CloudNativePG manage replicas, failover, and backups on top of
> StatefulSet-like building blocks (level 03).

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--statefulsets).

## Further reading

- [StatefulSets](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/), from the official
  documentation.
- [StatefulSet basics](https://kubernetes.io/docs/tutorials/stateful-application/basic-stateful-set/), a tutorial.
