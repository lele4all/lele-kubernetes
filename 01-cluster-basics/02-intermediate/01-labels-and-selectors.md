# Labels and selectors

A cluster can hold thousands of objects. **Labels** are how you, and Kubernetes itself, find the ones you mean:
key-value pairs on an object, queried with **selectors**. Services, Deployments, and NetworkPolicies all find their
Pods this way, so labels are the glue of Kubernetes.

## Learning objectives

- Add labels in a manifest and with `kubectl label`, change them, and remove them.
- Filter objects with equality and set-based selectors, and show labels as columns.
- Tell labels from annotations, and choose a consistent labeling scheme.

## Explanation

```yaml
metadata:
  name: web-prod
  labels:
    app: web          # what it is
    tier: frontend    # which part of the system
    env: prod         # which environment
```

| Selector | Matches |
| --- | --- |
| `-l app=web` | `app` equals `web` |
| `-l app=web,env=prod` | Both conditions (a comma means AND) |
| `-l 'env in (dev,test)'` | `env` is one of the values |
| `-l 'tier!=frontend'` | `tier` is not `frontend`, or the label is missing |
| `-l env` / `-l '!env'` | The label exists / does not exist |

Quote set-based selectors so that your shell does not interpret the parentheses and the `!`.

**Labels** identify and select. **Annotations** hold other information about an object, such as a ticket number, a
contact, or a tool's settings. You cannot select by annotation. Keep labels short and stable; put everything else in
annotations.

Kubernetes [recommends](https://kubernetes.io/docs/concepts/overview/working-with-objects/common-labels/) a shared
set of keys, such as `app.kubernetes.io/name` and `app.kubernetes.io/version`. This level uses short keys (`app`,
`env`) so the commands stay readable. The guided project in `05-packaging-and-delivery` uses the recommended ones.

## Example

[`examples/labels/pods.yaml`](examples/labels/pods.yaml) creates three small Pods, each running `sleep`, with
different labels:

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/labels/pods.yaml
kubectl wait --for=condition=Ready pod --all --timeout=120s
kubectl get pods --show-labels
```

```text
pod/web-dev created
pod/web-prod created
pod/catalog-dev created
pod/catalog-dev condition met
pod/web-dev condition met
pod/web-prod condition met
NAME          READY   STATUS    RESTARTS   AGE   LABELS
catalog-dev   1/1     Running   0          2s    app=catalog,env=dev,tier=backend
web-dev       1/1     Running   0          2s    app=web,env=dev,tier=frontend
web-prod      1/1     Running   0          2s    app=web,env=prod,tier=frontend
```

### Select

```bash
kubectl get pods -l app=web
```

```text
NAME       READY   STATUS    RESTARTS   AGE
web-dev    1/1     Running   0          2s
web-prod   1/1     Running   0          2s
```

```bash
kubectl get pods -l app=web,env=prod
```

```text
NAME       READY   STATUS    RESTARTS   AGE
web-prod   1/1     Running   0          2s
```

```bash
kubectl get pods -l 'env in (dev,test)'
```

```text
NAME          READY   STATUS    RESTARTS   AGE
catalog-dev   1/1     Running   0          2s
web-dev       1/1     Running   0          2s
```

```bash
kubectl get pods -l 'tier!=frontend'
```

```text
NAME          READY   STATUS    RESTARTS   AGE
catalog-dev   1/1     Running   0          2s
```

`-L` shows chosen labels as columns, which is easier to read than `--show-labels`:

```bash
kubectl get pods -L app,env
```

```text
NAME          READY   STATUS    RESTARTS   AGE   APP       ENV
catalog-dev   1/1     Running   0          2s    catalog   dev
web-dev       1/1     Running   0          2s    web       dev
web-prod      1/1     Running   0          2s    web       prod
```

### Change labels on a live object

```bash
kubectl label pod web-dev owner=shop-team
kubectl label pod web-dev env=test
```

```text
pod/web-dev labeled
error: 'env' already has a value (dev), and --overwrite is false
```

Changing an existing label needs `--overwrite`, a small safety net, because changing a label can change what selects
the object. A trailing `-` removes a label:

```bash
kubectl label pod web-dev env=test --overwrite
kubectl label pod web-dev owner-
kubectl get pods -L app,env,owner
```

```text
pod/web-dev labeled
pod/web-dev unlabeled
NAME          READY   STATUS    RESTARTS   AGE   APP       ENV    OWNER
catalog-dev   1/1     Running   0          2s    catalog   dev
web-dev       1/1     Running   0          2s    web       test
web-prod      1/1     Running   0          2s    web       prod
```

`kubectl label` changes only the live object, not your file: the next `kubectl apply` of the file sets the labels from
the file again. Use it for experiments and debugging; change the manifest for anything that must last.

### Annotations

```bash
kubectl annotate pod web-dev lele4all.github.io/ticket="SHOP-42"
kubectl get pod web-dev -o jsonpath='{.metadata.annotations.lele4all\.github\.io/ticket}{"\n"}'
```

```text
pod/web-dev annotated
SHOP-42
```

Dots inside a key must be escaped with `\.` in JSONPath. A prefix such as `lele4all.github.io/` shows who owns the key.

### Act on many objects at once

Selectors work with most commands, including `delete`:

```bash
kubectl delete pods -l app=web
kubectl get pods
```

```text
pod "web-dev" deleted from default namespace
pod "web-prod" deleted from default namespace
NAME          READY   STATUS    RESTARTS   AGE
catalog-dev   1/1     Running   0          36s
```

Before you delete by selector, run `get` with the same selector and check the list. Clean up:

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/labels/pods.yaml --ignore-not-found
```

```text
pod "catalog-dev" deleted from default namespace
```

`--ignore-not-found` skips the two Pods that are already gone instead of reporting an error.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--labels-and-selectors).

## Further reading

- [Labels and selectors](https://kubernetes.io/docs/concepts/overview/working-with-objects/labels/), from the official documentation.
- [Annotations](https://kubernetes.io/docs/concepts/overview/working-with-objects/annotations/).
