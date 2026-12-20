# Deployments

A **Deployment** is the object you will use for almost every application that should keep running: web servers,
APIs, workers. It manages ReplicaSets for you and adds what they lack: versions. Changing a Deployment creates a new
ReplicaSet and moves your Pods to it step by step, which is how you release without downtime (level 02).

## Learning objectives

- Write a Deployment manifest, and generate a starting point with `kubectl create deployment --dry-run=client`.
- Follow a Deployment from creation to "successfully rolled out", and read its status.
- Trace the chain Deployment → ReplicaSet → Pod with labels and owner references.

## Explanation

A Deployment manifest looks like a ReplicaSet with a different `kind`:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  labels:
    app: web
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      ...                 # The same Pod spec as before
```

```mermaid
flowchart LR
    d["Deployment web<br/>replicas: 3"] --> rs["ReplicaSet web-6675fd6f4d<br/>one per version of the template"]
    rs --> p1["Pod"]
    rs --> p2["Pod"]
    rs --> p3["Pod"]
```

The Deployment controller creates one ReplicaSet **per version of the Pod template**, and names it after a hash of
the template. The ReplicaSet controller then creates the Pods, as in the previous lesson.

## Example

### Generate a starting point

You rarely write a manifest from nothing. `kubectl create` with `--dry-run=client -o yaml` prints one without creating
anything:

```bash
kubectl create deployment web --image=nginxinc/nginx-unprivileged:1.30-alpine --replicas=3 --dry-run=client -o yaml
```

```text
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app: web
  name: web
spec:
  replicas: 3
  selector:
    matchLabels:
      app: web
  strategy: {}
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
      - image: nginxinc/nginx-unprivileged:1.30-alpine
        name: nginx-unprivileged
        resources: {}
status: {}
```

It is a good skeleton, but it has no security settings and no resources. [`examples/deployment-web.yaml`](examples/deployment-web.yaml)
is this skeleton plus the Pod spec you already know. Use it:

```bash
kubectl apply -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl rollout status deployment/web
```

```text
deployment.apps/web created
Waiting for deployment "web" rollout to finish: 0 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 1 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 2 of 3 updated replicas are available...
deployment "web" successfully rolled out
```

`kubectl rollout status` waits until every Pod of the current version is available, and exits with an error if the
rollout fails. Use it instead of `kubectl wait` for Deployments, and in CI pipelines after every deploy.

### Read the chain

```bash
kubectl get deployment web
kubectl get replicaset -l app=web
kubectl get pods -l app=web --show-labels
```

```text
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    3/3     3            3           1s
NAME             DESIRED   CURRENT   READY   AGE
web-6675fd6f4d   3         3         3       1s
NAME                   READY   STATUS    RESTARTS   AGE   LABELS
web-6675fd6f4d-8wf9t   1/1     Running   0          1s    app=web,pod-template-hash=6675fd6f4d
web-6675fd6f4d-sgp9m   1/1     Running   0          1s    app=web,pod-template-hash=6675fd6f4d
web-6675fd6f4d-txnlt   1/1     Running   0          1s    app=web,pod-template-hash=6675fd6f4d
```

| Column | Meaning |
| --- | --- |
| `READY` | Ready Pods / wanted Pods |
| `UP-TO-DATE` | Pods running the current version of the template |
| `AVAILABLE` | Pods ready for at least `minReadySeconds` (0 by default): the number that matters for users |

The Deployment added a `pod-template-hash` label to the Pods and to the ReplicaSet's selector, so the Pods of different
versions never get mixed up. Follow the owner references up the chain:

```bash
kubectl get pod web-6675fd6f4d-8wf9t -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
kubectl get replicaset web-6675fd6f4d -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
```

```text
ReplicaSet/web-6675fd6f4d
Deployment/web
```

### Describe it

```bash
kubectl describe deployment web
```

The parts to read first (shortened with `...`):

```text
Name:                   web
Namespace:              default
Labels:                 app=web
Annotations:            deployment.kubernetes.io/revision: 1
Selector:               app=web
Replicas:               3 desired | 3 updated | 3 total | 3 available | 0 unavailable
StrategyType:           RollingUpdate
MinReadySeconds:        0
RollingUpdateStrategy:  25% max unavailable, 25% max surge
Pod Template:
  Labels:  app=web
  Containers:
   nginx:
    Image:      nginxinc/nginx-unprivileged:1.30-alpine
...
Conditions:
  Type           Status  Reason
  ----           ------  ------
  Available      True    MinimumReplicasAvailable
  Progressing    True    NewReplicaSetAvailable
OldReplicaSets:  <none>
NewReplicaSet:   web-6675fd6f4d (3/3 replicas created)
Events:
  Type    Reason             Age   From                   Message
  ----    ------             ----  ----                   -------
  Normal  ScalingReplicaSet  1s    deployment-controller  Scaled up replica set web-6675fd6f4d from 0 to 3
```

`revision: 1`, `StrategyType`, `OldReplicaSets`, and `NewReplicaSet` are about versions and rollouts, the topic of
level 02. The event shows the Deployment's only action: it scaled a ReplicaSet. It never creates Pods itself.

### Self-healing, again

```bash
kubectl delete pod web-6675fd6f4d-8wf9t
kubectl get pods -l app=web
```

```text
pod "web-6675fd6f4d-8wf9t" deleted from default namespace
NAME                   READY   STATUS    RESTARTS   AGE
web-6675fd6f4d-pxhln   1/1     Running   0          3s
web-6675fd6f4d-sgp9m   1/1     Running   0          4s
web-6675fd6f4d-txnlt   1/1     Running   0          4s
```

Keep the Deployment running for the next lesson.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--deployments).

## Further reading

- [Deployments](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/), from the official documentation.
