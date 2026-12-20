# Scaling a Deployment

Changing the number of copies of an application is one command, or one line in a manifest. This lesson does both,
watches what happens to the Pods, and explains why your team should agree on **one** owner of that number.

## Learning objectives

- Scale a Deployment up, down, and to zero with `kubectl scale`, and follow the result.
- Scale declaratively by changing `replicas` in the manifest, and preview it with `kubectl diff`.
- Explain why imperative scaling drifts from Git, and read scaling events.

## Explanation

| Way | Command | When |
| --- | --- | --- |
| Imperative | `kubectl scale deployment web --replicas=5` | A quick test, or an emergency |
| Declarative | Change `replicas:` in the manifest, then `kubectl apply` | Every change you want to keep |
| Automatic | A HorizontalPodAutoscaler changes it from CPU or other metrics | Production load that varies (level `03-advanced`) |

Scaling changes only the ReplicaSet's `replicas`; the Pod template stays the same, so no new version is created.
Scaling to zero keeps the Deployment and its ReplicaSet, ready to come back, but runs no Pods.

## Example

The `web` Deployment from the [previous lesson](02-deployments.md) runs three Pods. If you deleted it, apply
`02-workloads/01-beginner/examples/deployment-web.yaml` again.

### Up

```bash
kubectl scale deployment web --replicas=5
kubectl get pods -l app=web
```

```text
deployment.apps/web scaled
NAME                   READY   STATUS              RESTARTS   AGE
web-6675fd6f4d-9vw2p   0/1     ContainerCreating   0          0s
web-6675fd6f4d-pxhln   1/1     Running             0          3s
web-6675fd6f4d-sgp9m   1/1     Running             0          4s
web-6675fd6f4d-txnlt   1/1     Running             0          4s
web-6675fd6f4d-wk594   0/1     ContainerCreating   0          0s
```

```bash
kubectl rollout status deployment/web
kubectl get deployment web
```

```text
Waiting for deployment "web" rollout to finish: 3 of 5 updated replicas are available...
Waiting for deployment "web" rollout to finish: 4 of 5 updated replicas are available...
deployment "web" successfully rolled out
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    5/5     5            5           5s
```

### Down to zero

```bash
kubectl scale deployment web --replicas=0
kubectl get pods -l app=web
kubectl get deployment,replicaset -l app=web
```

```text
deployment.apps/web scaled
No resources found in default namespace.
NAME                  READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/web   0/0     0            0           8s

NAME                             DESIRED   CURRENT   READY   AGE
replicaset.apps/web-6675fd6f4d   0         0         0       8s
```

Pods take a few seconds to stop. The Deployment and its ReplicaSet are still there, at zero: a cheap way to pause an
application without losing its configuration.

### The manifest wins

Now apply the manifest again, which says `replicas: 3`:

```bash
kubectl apply -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl rollout status deployment/web
kubectl get deployment web
```

```text
deployment.apps/web configured
Waiting for deployment "web" rollout to finish: 0 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 1 of 3 updated replicas are available...
Waiting for deployment "web" rollout to finish: 2 of 3 updated replicas are available...
deployment "web" successfully rolled out
NAME   READY   UP-TO-DATE   AVAILABLE   AGE
web    3/3     3            3           9s
```

Your `kubectl scale` was silently undone. In a team, the same thing happens when someone scales by hand during an
incident and the next deploy resets it. Change the file instead.

### Scale declaratively

Edit `deployment-web.yaml`: change `replicas: 3` to `replicas: 2`. Preview, then apply:

```bash
kubectl diff -f 02-workloads/01-beginner/examples/deployment-web.yaml | grep -E '^[-+] '
```

```text
-  generation: 4
+  generation: 5
-  replicas: 3
+  replicas: 2
```

`generation` counts changes to the Deployment's `spec`; Kubernetes increases it for you.

```bash
kubectl apply -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl get pods -l app=web
```

```text
deployment.apps/web configured
NAME                   READY   STATUS    RESTARTS   AGE
web-6675fd6f4d-5qwvg   1/1     Running   0          4s
web-6675fd6f4d-trwlh   1/1     Running   0          4s
```

### The history of a Deployment's size

```bash
kubectl describe deployment web | sed -n '/^Events:/,$p'
```

```text
Events:
  Type    Reason             Age               From                   Message
  ----    ------             ----              ----                   -------
  Normal  ScalingReplicaSet  8s                deployment-controller  Scaled up replica set web-6675fd6f4d from 3 to 5
  Normal  ScalingReplicaSet  7s                deployment-controller  Scaled down replica set web-6675fd6f4d from 5 to 0
  Normal  ScalingReplicaSet  4s (x2 over 12s)  deployment-controller  Scaled up replica set web-6675fd6f4d from 0 to 3
  Normal  ScalingReplicaSet  3s                deployment-controller  Scaled down replica set web-6675fd6f4d from 3 to 2
```

Put `replicas: 3` back in the file, and clean up. Deleting the Deployment deletes its ReplicaSets and Pods:

```bash
kubectl delete -f 02-workloads/01-beginner/examples/deployment-web.yaml
kubectl get deployment,replicaset,pods -l app=web
```

```text
deployment.apps "web" deleted from default namespace
No resources found in default namespace.
```

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--scaling-a-deployment).

## Further reading

- [Scaling a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#scaling-a-deployment).
- [Horizontal Pod autoscaling](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/), a preview of level `03-advanced`.
