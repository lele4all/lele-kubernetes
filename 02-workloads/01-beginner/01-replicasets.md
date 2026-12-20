# Why a Pod is not enough: ReplicaSets

In `01-cluster-basics` you deleted a Pod and nothing brought it back. A real application needs the opposite: if a Pod
dies, or the node under it dies, a new one should take its place, without anybody watching. A **ReplicaSet** does
exactly that, and it is the first **controller** you meet: a loop that keeps the cluster in the state you asked for.

## Learning objectives

- Explain what a controller does, and why bare Pods are not used for real applications.
- Create a ReplicaSet from a selector and a Pod template, and watch it replace a deleted Pod.
- Explain how a ReplicaSet decides which Pods it owns, and what happens when a Pod's labels change.

## Explanation

A ReplicaSet has three important fields:

```yaml
spec:
  replicas: 3            # How many copies you want
  selector:              # Which Pods count as copies: every Pod with these labels
    matchLabels:
      app: web
  template:              # What to create when there are too few
    metadata:
      labels:
        app: web         # Must match the selector
    spec:
      containers: ...    # A normal Pod spec, as in 01-cluster-basics
```

Its controller, inside the controller manager, runs a loop forever: count the Pods that match the selector, compare
with `replicas`, then create Pods from the template or delete extra ones. That is the **reconciliation loop** from
`01-cluster-basics`, now running for you.

Every Pod a ReplicaSet creates gets an **owner reference** pointing back to it. Deleting the ReplicaSet deletes the
Pods it owns.

You will rarely create ReplicaSets yourself: the next lesson's Deployments create them for you. But every Deployment
works through ReplicaSets, so understanding them first makes Deployments easy to debug.

## Example

[`examples/replicaset-web.yaml`](examples/replicaset-web.yaml) asks for three copies of the `web` Pod from
`01-cluster-basics`, with the same security settings:

```bash
kubectl apply -f 02-workloads/01-beginner/examples/replicaset-web.yaml
kubectl get replicaset web
```

```text
replicaset.apps/web created
NAME   DESIRED   CURRENT   READY   AGE
web    3         3         0       0s
```

`DESIRED` is what you asked for, `CURRENT` how many Pods exist, and `READY` how many of them are ready. Wait for the
Pods and look again:

```bash
kubectl wait --for=condition=Ready pod -l app=web --timeout=120s
kubectl get replicaset web
kubectl get pods -l app=web
```

```text
pod/web-8wzns condition met
pod/web-qscqh condition met
pod/web-tc84m condition met
NAME   DESIRED   CURRENT   READY   AGE
web    3         3         3       1s
NAME        READY   STATUS    RESTARTS   AGE
web-8wzns   1/1     Running   0          1s
web-qscqh   1/1     Running   0          1s
web-tc84m   1/1     Running   0          1s
```

Each Pod is named after its ReplicaSet with a random suffix, and records its owner:

```bash
kubectl get pod web-8wzns -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
```

```text
ReplicaSet/web
```

Your Pod names will differ: copy one from your own `kubectl get pods` output.

### Delete a Pod

```bash
kubectl delete pod web-8wzns
kubectl get pods -l app=web
```

```text
pod "web-8wzns" deleted from default namespace
NAME        READY   STATUS    RESTARTS   AGE
web-59gcc   1/1     Running   0          3s
web-qscqh   1/1     Running   0          4s
web-tc84m   1/1     Running   0          4s
```

`web-59gcc` is new. The ReplicaSet saw two Pods where it wanted three and created one. The deleted Pod was not
restarted or moved: it was **replaced** by a new Pod, with a new name and a new IP address.

### Labels decide ownership

The ReplicaSet counts Pods by label, not by name. Change the label of one Pod:

```bash
kubectl label pod web-59gcc app=debug --overwrite
kubectl get pods -L app
```

```text
pod/web-59gcc labeled
NAME        READY   STATUS    RESTARTS   AGE   APP
web-59gcc   1/1     Running   0          5s    debug
web-fvnk7   1/1     Running   0          2s    web
web-qscqh   1/1     Running   0          6s    web
web-tc84m   1/1     Running   0          6s    web
```

`web-59gcc` no longer matches the selector, so the ReplicaSet created `web-fvnk7` to get back to three, and released
`web-59gcc`: it has no owner anymore and nothing will replace it. This is a real debugging trick: take a misbehaving
Pod out of a group to investigate it, while a fresh Pod takes its place.

```bash
kubectl get pod web-59gcc -o jsonpath='{.metadata.ownerReferences}{"\n"}'
```

The output is empty: no owner. Delete it yourself, then the ReplicaSet with its Pods:

```bash
kubectl delete pod web-59gcc
kubectl delete -f 02-workloads/01-beginner/examples/replicaset-web.yaml
kubectl get pods -l app=web
```

```text
pod "web-59gcc" deleted from default namespace
replicaset.apps "web" deleted from default namespace
No resources found in default namespace.
```

> **Selectors must be specific.** A ReplicaSet also adopts any **existing** Pod without an owner that matches its
> selector, and deletes it if there are too many. Two workloads with the same selector fight over each other's Pods.
> Give every workload its own labels.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--replicasets).

## Further reading

- [ReplicaSet](https://kubernetes.io/docs/concepts/workloads/controllers/replicaset/), from the official documentation.
- [Owners and dependents](https://kubernetes.io/docs/concepts/overview/working-with-objects/owners-dependents/).
