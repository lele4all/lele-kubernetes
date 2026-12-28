# Namespaces

One cluster usually serves many teams, applications, and environments. **Namespaces** divide it into named groups,
so that two teams can both have a Pod called `web`, and so that rules and quotas can apply to one group at a time.

## Learning objectives

- List the namespaces of a cluster and explain what the built-in ones are for.
- Create namespaces from a manifest, and run objects in them with `-n`.
- Explain what deleting a namespace does, and what namespaces do **not** isolate.

## Explanation

| Namespace | Contains |
| --- | --- |
| `default` | Objects you create without choosing a namespace |
| `kube-system` | The cluster's own components: API server, scheduler, DNS, network |
| `kube-public` | Data readable by everyone, rarely used |
| `kube-node-lease` | Heartbeats that tell the control plane each node is alive |
| `local-path-storage` | Kind's storage provisioner (Kind only, used in `04-configuration-and-storage`) |

- A name must be unique **inside** a namespace, not across the cluster.
- Every `kubectl` command works in one namespace: `default`, unless you add `-n <namespace>` (or `--namespace`).
  `-A` (`--all-namespaces`) lists across all of them.
- Some objects belong to no namespace: nodes, and namespaces themselves. The `NAMESPACED` column of
  `kubectl api-resources` tells you which.
- Deleting a namespace **deletes everything in it**.

Namespaces organize; they do not isolate. Pods in `shop-dev` can still reach Pods in `shop-test` over the network
until you add NetworkPolicies (`03-networking`), and anyone allowed to use the cluster can use every namespace until
you add access rules ([`06-cluster-security`](../../06-cluster-security/README.md)).

In the LeLe Shop, you will use one namespace per environment: `shop-dev` and `shop-test`.

## Example

### The built-in namespaces

```bash
kubectl get namespaces
```

```text
NAME                 STATUS   AGE
default              Active   34s
kube-node-lease      Active   34s
kube-public          Active   34s
kube-system          Active   34s
local-path-storage   Active   30s
```

### Create two namespaces

[`examples/namespaces.yaml`](examples/namespaces.yaml) holds two Namespace objects, each with an `env` label:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: shop-dev
  labels:
    env: dev
---
apiVersion: v1
kind: Namespace
metadata:
  name: shop-test
  labels:
    env: test
```

```bash
kubectl apply -f 01-cluster-basics/01-beginner/examples/namespaces.yaml
kubectl get namespaces --show-labels
```

```text
namespace/shop-dev created
namespace/shop-test created
NAME                 STATUS   AGE   LABELS
default              Active   34s   kubernetes.io/metadata.name=default
kube-node-lease      Active   34s   kubernetes.io/metadata.name=kube-node-lease
kube-public          Active   34s   kubernetes.io/metadata.name=kube-public
kube-system          Active   34s   kubernetes.io/metadata.name=kube-system
local-path-storage   Active   30s   kubernetes.io/metadata.name=local-path-storage
shop-dev             Active   0s    env=dev,kubernetes.io/metadata.name=shop-dev
shop-test            Active   0s    env=test,kubernetes.io/metadata.name=shop-test
```

Kubernetes adds the label `kubernetes.io/metadata.name` to every namespace by itself.

### The same Pod in two namespaces

The manifest from lesson 2 does not name a namespace, so `-n` decides where it goes:

```bash
kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml -n shop-dev
kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml -n shop-test
```

```text
pod/web created
pod/web created
```

Two Pods named `web`, no conflict. Now look for them:

```bash
kubectl get pods
```

```text
No resources found in default namespace.
```

This message surprises everybody once: `kubectl` looked in `default`. Ask the right namespace, or all of them:

```bash
kubectl get pods -n shop-dev
```

```text
NAME   READY   STATUS    RESTARTS   AGE
web    1/1     Running   0          1s
```

```bash
kubectl get pods --all-namespaces | grep -E "NAMESPACE|shop-"
```

```text
NAMESPACE            NAME                                         READY   STATUS    RESTARTS   AGE
shop-dev             web                                          1/1     Running   0          1s
shop-test            web                                          1/1     Running   0          0s
```

### Delete a namespace, and everything in it

```bash
kubectl delete -f 01-cluster-basics/01-beginner/examples/namespaces.yaml
kubectl get pods -A | grep shop- || echo "no shop Pods left"
```

```text
namespace "shop-dev" deleted
namespace "shop-test" deleted
no shop Pods left
```

Both Pods went with their namespaces. This is a convenient way to clean up after an experiment, and a dangerous
command on a shared cluster: always check which namespace and which cluster you are pointing at. Level 02 shows how.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--namespaces).

## Further reading

- [Namespaces](https://kubernetes.io/docs/concepts/overview/working-with-objects/namespaces/), from the official documentation.
