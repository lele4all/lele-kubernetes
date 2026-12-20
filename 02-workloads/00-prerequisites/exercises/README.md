# Exercises — 00 Prerequisites

One exercise per lesson. Try each one before you open the solution.

## Exercise 1 — Check your setup and skills

Lesson: [Check your setup and skills](../01-check-your-setup.md)

Without looking at any example from `01-cluster-basics`:

1. Write a manifest `/tmp/toolbox.yaml` for a Pod named `toolbox` with the label `app: toolbox`. It runs
   `alpine:3.25` with the command `sleep 3600`, as user and group `10001`, with a read-only root filesystem, no
   privilege escalation, all capabilities dropped, the `RuntimeDefault` seccomp profile, and small requests and
   limits.
2. Apply it, wait until it is ready, and print `id` from inside the container.
3. List Pods with the label `app=toolbox`, then delete the Pod with the same file.

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: toolbox
  labels:
    app: toolbox
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    runAsGroup: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: toolbox
      image: alpine:3.25
      command: ["sleep", "3600"]
      resources:
        requests:
          cpu: 10m
          memory: 16Mi
        limits:
          cpu: 50m
          memory: 32Mi
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: ["ALL"]
```

```bash
kubectl apply -f /tmp/toolbox.yaml
kubectl wait --for=condition=Ready pod/toolbox --timeout=120s
kubectl exec toolbox -- id
kubectl get pods -l app=toolbox
kubectl delete -f /tmp/toolbox.yaml
```

`id` prints `uid=10001 gid=10001 groups=10001`. If the Pod did not start, `kubectl describe pod toolbox` and the
[debugging lesson](../../../01-cluster-basics/02-intermediate/04-debugging-pods.md) tell you why. If you needed to
look up more than one or two fields, do levels 01 and 02 of `01-cluster-basics` again before you go on.

</details>
