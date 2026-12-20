# Rolling updates and rollbacks

Releasing a new version is the most frequent change you make to an application, and the riskiest. A Deployment
releases it as a **rolling update**: it starts Pods of the new version and stops Pods of the old one a few at a time,
so the application keeps serving. If the new version is broken, it stops, and you roll back in seconds.

## Learning objectives

- Release a new image and follow the rollout with `kubectl rollout status` and the ReplicaSets it creates.
- Control the pace with `maxSurge` and `maxUnavailable`, and record why each revision was made.
- Recognize a stuck rollout, roll back to the previous or any earlier revision, and restart a Deployment.

## Explanation

Any change to the Pod **template** (`spec.template`), such as a new image, creates a new **revision**: a new
ReplicaSet. Changing `replicas` is not a new revision. The Deployment then moves Pods from the old ReplicaSet to the
new one, within two limits:

| Setting | Meaning | In this lesson (4 replicas) |
| --- | --- | --- |
| `maxSurge` | How many Pods may exist **above** `replicas` during the update | `1`: at most 5 Pods |
| `maxUnavailable` | How many Pods may be **missing** (not available) during the update | `1`: at least 3 available |

Both accept a number or a percentage; the default is `25%` each. The other strategy, `Recreate`, stops every old Pod
before it starts the new ones: downtime, but never two versions at once.

Old ReplicaSets are kept, scaled to zero, up to `revisionHistoryLimit` (default 10). That is what makes a rollback fast:
the old version only has to be scaled up again.

A new Pod counts as **available** once it is ready. Without readiness probes (next lesson), "ready" only means "the
container started", so a rollout trusts any running container.

## Example

[`examples/rollouts/shop-web.yaml`](examples/rollouts/shop-web.yaml) runs version 1.30 of the shop front end with four
replicas, `maxSurge: 1`, and `maxUnavailable: 1`:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/rollouts/shop-web.yaml
kubectl rollout status deployment/shop-web
kubectl get replicaset -l app=shop-web
```

```text
deployment.apps/shop-web created
Waiting for deployment "shop-web" rollout to finish: 0 of 4 updated replicas are available...
Waiting for deployment "shop-web" rollout to finish: 1 of 4 updated replicas are available...
Waiting for deployment "shop-web" rollout to finish: 2 of 4 updated replicas are available...
Waiting for deployment "shop-web" rollout to finish: 3 of 4 updated replicas are available...
deployment "shop-web" successfully rolled out
NAME                  DESIRED   CURRENT   READY   AGE
shop-web-74cd5f7499   4         4         4       1s
```

### Release version 1.31

Open a second terminal and watch the Pods while the release runs:

```bash
kubectl get pods -l app=shop-web -w --output-watch-events
```

In the first terminal, change the image. `kubectl set image` takes the **container** name, `nginx`, and the new image:

```bash
kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine
kubectl rollout status deployment/shop-web
```

```text
deployment.apps/shop-web image updated
Waiting for deployment "shop-web" rollout to finish: 1 out of 4 new replicas have been updated...
Waiting for deployment "shop-web" rollout to finish: 2 out of 4 new replicas have been updated...
Waiting for deployment "shop-web" rollout to finish: 3 out of 4 new replicas have been updated...
Waiting for deployment "shop-web" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "shop-web" rollout to finish: 3 of 4 updated replicas are available...
deployment "shop-web" successfully rolled out
```

(Repeated lines are removed here.) The second terminal shows the dance, shortened:

```text
EVENT      NAME                        READY   STATUS    RESTARTS   AGE
ADDED      shop-web-74cd5f7499-5vw96   1/1     Running   0          1s
ADDED      shop-web-74cd5f7499-ccqdq   1/1     Running   0          1s
ADDED      shop-web-74cd5f7499-gf9pm   1/1     Running   0          1s
ADDED      shop-web-74cd5f7499-slzkc   1/1     Running   0          1s
ADDED      shop-web-59688876bb-ppjpd   0/1     Pending   0          0s
MODIFIED   shop-web-74cd5f7499-slzkc   1/1     Terminating   0          1s
ADDED      shop-web-59688876bb-6s56w   0/1     Pending       0          0s
...
MODIFIED   shop-web-59688876bb-ppjpd   1/1     Running             0          2s
MODIFIED   shop-web-74cd5f7499-ccqdq   1/1     Terminating         0          3s
ADDED      shop-web-59688876bb-sgxxl   0/1     Pending             0          0s
...
```

One new Pod (the surge) and one old Pod stopping (the unavailable one), then one more of each every time a new Pod
becomes ready. Press `Ctrl+C` in the second terminal. The events tell the same story from the Deployment's side:

```bash
kubectl describe deployment shop-web | sed -n '/^Events:/,$p'
```

```text
Events:
  Type    Reason             Age   From                   Message
  ----    ------             ----  ----                   -------
  Normal  ScalingReplicaSet  4s    deployment-controller  Scaled up replica set shop-web-74cd5f7499 from 0 to 4
  Normal  ScalingReplicaSet  3s    deployment-controller  Scaled up replica set shop-web-59688876bb from 0 to 1
  Normal  ScalingReplicaSet  3s    deployment-controller  Scaled down replica set shop-web-74cd5f7499 from 4 to 3
  Normal  ScalingReplicaSet  3s    deployment-controller  Scaled up replica set shop-web-59688876bb from 1 to 2
  Normal  ScalingReplicaSet  1s    deployment-controller  Scaled down replica set shop-web-74cd5f7499 from 3 to 2
  Normal  ScalingReplicaSet  1s    deployment-controller  Scaled up replica set shop-web-59688876bb from 2 to 3
  Normal  ScalingReplicaSet  1s    deployment-controller  Scaled down replica set shop-web-74cd5f7499 from 2 to 1
  Normal  ScalingReplicaSet  1s    deployment-controller  Scaled up replica set shop-web-59688876bb from 3 to 4
  Normal  ScalingReplicaSet  0s    deployment-controller  Scaled down replica set shop-web-74cd5f7499 from 1 to 0
```

```bash
kubectl get replicaset -l app=shop-web
```

```text
NAME                  DESIRED   CURRENT   READY   AGE
shop-web-59688876bb   4         4         4       3s
shop-web-74cd5f7499   0         0         0       4s
```

The old ReplicaSet is kept at zero, ready for a rollback.

### Record why

Each revision can carry a reason in the annotation `kubernetes.io/change-cause`:

```bash
kubectl annotate deployment/shop-web kubernetes.io/change-cause='Upgrade nginx to 1.31'
kubectl rollout history deployment/shop-web
```

```text
deployment.apps/shop-web annotated
deployment.apps/shop-web
REVISION  CHANGE-CAUSE
1         <none>
2         Upgrade nginx to 1.31
```

`kubectl rollout history deployment/shop-web --revision=2` prints the full Pod template of a revision.

### A release that fails

Release an image tag with a typo:

```bash
kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpnie
kubectl rollout status deployment/shop-web --timeout=60s
```

```text
deployment.apps/shop-web image updated
Waiting for deployment "shop-web" rollout to finish: 2 out of 4 new replicas have been updated...
error: timed out waiting for the condition
```

```bash
kubectl get pods -l app=shop-web
kubectl get deployment shop-web
```

```text
NAME                        READY   STATUS         RESTARTS   AGE
shop-web-59688876bb-6s56w   1/1     Running        0          64s
shop-web-59688876bb-9mnpl   1/1     Running        0          62s
shop-web-59688876bb-ppjpd   1/1     Running        0          64s
shop-web-794d98d4d4-hstcf   0/1     ErrImagePull   0          61s
shop-web-794d98d4d4-scjc2   0/1     ErrImagePull   0          61s
NAME       READY   UP-TO-DATE   AVAILABLE   AGE
shop-web   3/4     2            3           65s
```

The rollout is **stuck, not broken**: it started two new Pods (one surge, one replacing the unavailable old Pod), they
never became ready, so it stopped there. Three old Pods still serve, exactly what `maxUnavailable: 1` promised.
`rollout status` in CI catches it with a non-zero exit code. After `progressDeadlineSeconds` (10 minutes by default),
the Deployment also reports the condition `Progressing=False`.

### Roll back

```bash
kubectl rollout undo deployment/shop-web
kubectl rollout status deployment/shop-web
kubectl get deployment shop-web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

```text
Warning: resource deployments/shop-web was previously managed with 'kubectl apply'. Rolling back will not update the kubectl.kubernetes.io/last-applied-configuration annotation, which may cause unexpected behavior on future 'kubectl apply' operations. Consider using 'kubectl apply' with your previous configuration file instead.
deployment.apps/shop-web rolled back
Waiting for deployment "shop-web" rollout to finish: 3 of 4 updated replicas are available...
deployment "shop-web" successfully rolled out
nginxinc/nginx-unprivileged:1.31-alpine
```

Back on 1.31. The warning matters: your file still says 1.30, and the cluster is on 1.31. Fix the file next, or the
next `apply` will surprise you. You can also go back further, to any revision in the history:

```bash
kubectl rollout history deployment/shop-web
```

```text
deployment.apps/shop-web
REVISION  CHANGE-CAUSE
1         <none>
3         Upgrade nginx to 1.31
4         Upgrade nginx to 1.31
```

Revision 2 became revision 4: a rollback creates a new revision from the old template. Revision 3 is the broken one;
it inherited the change cause because the annotation was still on the Deployment. Write the cause with every change.

```bash
kubectl rollout undo deployment/shop-web --to-revision=1
kubectl rollout status deployment/shop-web
kubectl get deployment shop-web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

```text
deployment.apps/shop-web rolled back
deployment "shop-web" successfully rolled out
nginxinc/nginx-unprivileged:1.30-alpine
```

### Restart

To replace every Pod without changing anything, for example to pick up a changed ConfigMap, use a rolling restart.
It adds a timestamp annotation to the template, so it is a new revision too:

```bash
kubectl rollout restart deployment/shop-web
kubectl rollout status deployment/shop-web
```

```text
deployment.apps/shop-web restarted
deployment "shop-web" successfully rolled out
```

Clean up:

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/rollouts/shop-web.yaml
```

> **In a team:** `kubectl set image` and `rollout undo` are for learning and emergencies. Normally a pipeline changes
> the image tag **in Git** and applies the manifest, and a rollback is a revert commit, so Git always says what runs.
> Exercise 1 does the release that way.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--rolling-updates-and-rollbacks).

## Further reading

- [Updating a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#updating-a-deployment).
- [Rolling back a Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/#rolling-back-a-deployment).
