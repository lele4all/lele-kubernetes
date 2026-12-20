# Declarative configuration with apply, diff, and delete

In level 01 you used both styles of `kubectl`: `kubectl run` (do this now) and `kubectl apply -f` (make the cluster
look like this file). This lesson explains the difference and the workflow teams use every day: keep manifests in
Git, preview a change with `kubectl diff`, and apply it.

## Learning objectives

- Explain imperative and declarative management, and why teams prefer manifests in Git.
- Use `kubectl apply`, `kubectl diff`, and `kubectl delete -f` on files and folders.
- Recognize that most fields of a Pod cannot be changed, and what that means for real applications.

## Explanation

| | Imperative | Declarative |
| --- | --- | --- |
| Commands | `kubectl run`, `create`, `label`, `delete pod` | `kubectl apply -f`, `diff -f`, `delete -f` |
| You describe | The **steps** | The **end state** |
| Second run | Fails (`AlreadyExists`) or does it again | Changes nothing if nothing changed |
| Source of truth | The cluster, and your memory | The files, reviewed and versioned in Git |

`kubectl apply` compares three things: the file, the live object, and the file you applied last time. It stores that
last version in the annotation `kubectl.kubernetes.io/last-applied-configuration`. This is how `apply` knows that you
**removed** a field from the file and should remove it from the object too.

`kubectl diff` sends your file to the API server as a dry run and shows how the live object would change, like
`git diff` for the cluster. Its exit code is `0` when there is no difference and `1` when there is one, so scripts and
CI pipelines can use it.

## Example

[`examples/declarative/catalog-pod.yaml`](examples/declarative/catalog-pod.yaml) describes a Pod named `catalog`
with the labels `app: catalog` and `version: "1"`.

### `create` is imperative

```bash
kubectl create -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl create -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
```

```text
pod/catalog created
Error from server (AlreadyExists): error when creating "01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml": pods "catalog" already exists
```

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
```

```text
pod "catalog" deleted from default namespace
```

### `apply` is declarative

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
```

```text
pod/catalog created
pod/catalog configured
```

The second `apply` did not fail. It reports `configured` even though you changed nothing: Kubernetes added a volume
to the Pod (the API token you saw in `describe`), and `kubectl` sends a harmless patch about the order of the lists.
With most objects it prints `unchanged`, as with the namespaces from level 01:

```bash
kubectl apply -f 01-cluster-basics/01-beginner/examples/namespaces.yaml
kubectl apply -f 01-cluster-basics/01-beginner/examples/namespaces.yaml
```

```text
namespace/shop-dev created
namespace/shop-test created
namespace/shop-dev unchanged
namespace/shop-test unchanged
```

```bash
kubectl delete -f 01-cluster-basics/01-beginner/examples/namespaces.yaml
```

To know for sure whether anything would change, ask `diff`:

```bash
kubectl diff -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
echo "diff exit code: $?"
```

```text
diff exit code: 0
```

### Change, preview, apply

Edit `catalog-pod.yaml`: change `version: "1"` to `version: "2"`. Preview the change:

```bash
kubectl diff -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
echo "diff exit code: $?"
```

```text
diff -u -N /tmp/LIVE-3512856739/v1.Pod.default.catalog /tmp/MERGED-2687417305/v1.Pod.default.catalog
--- /tmp/LIVE-3512856739/v1.Pod.default.catalog 2026-12-20 20:58:15.740666160 +0000
+++ /tmp/MERGED-2687417305/v1.Pod.default.catalog 2026-12-20 20:58:15.742666151 +0000
@@ -9,7 +9,7 @@
   generation: 1
   labels:
     app: catalog
-    version: "1"
+    version: "2"
   name: catalog
   namespace: default
   resourceVersion: "967"
diff exit code: 1
```

Exactly one line changes. Apply it:

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl get pod catalog -L version
```

```text
pod/catalog configured
NAME      READY   STATUS    RESTARTS   AGE   VERSION
catalog   1/1     Running   0          1s    2
```

The Pod was updated in place: same Pod, new label.

### Most Pod fields cannot change

Now edit the memory limit in the file, from `64Mi` to `128Mi`, and apply again:

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
```

```text
The Pod "catalog" is invalid: spec: Forbidden: pod updates may not change fields other than `spec.containers[*].image`,`spec.initContainers[*].image`,`spec.activeDeadlineSeconds`,`spec.tolerations` (only additions to existing tolerations),...
@@ -151,7 +151,7 @@
    "Resources": {
     "Limits": {
      "cpu": "200m",
-     "memory": "64Mi"
+     "memory": "128Mi"
     },
     "Requests": {
      "cpu": "50m",
```

The API server refused: after a Pod is created, only a few fields, such as the image and the labels, can change.
(Resizing a running Pod's CPU and memory is possible through a separate `resize` operation, an advanced topic.)
To change anything else you must **replace** the Pod: delete it and create a new one. That is exactly what
Deployments do for you, one Pod at a time and without downtime, in `02-workloads`.

Change the limit back to `64Mi` before you go on.

### Apply and delete a whole folder

`-f` also accepts a folder. Every manifest in it is applied, which is how you manage an application of many files:

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/
```

```text
pod/catalog configured
```

`delete -f` deletes what the file describes. With `--ignore-not-found` it does not fail when the objects are already gone,
which makes clean-up scripts safe to run twice:

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl delete -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl delete -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml --ignore-not-found
```

```text
pod "catalog" deleted from default namespace
Error from server (NotFound): error when deleting "01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml": pods "catalog" not found
```

The third command prints nothing and succeeds.

> **One rule for teams:** once an object is managed with `apply`, change it only by changing its file. A quick
> `kubectl label` or `kubectl edit` on the live object is overwritten by the next `apply`, or, worse, silently drifts
> from what is in Git.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--declarative-configuration).

## Further reading

- [Declarative management of Kubernetes objects](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/declarative-config/).
- [Server-side apply](https://kubernetes.io/docs/reference/using-api/server-side-apply/), the newer way `apply` can work.
