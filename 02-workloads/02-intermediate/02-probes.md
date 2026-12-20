# Startup, readiness, and liveness probes

A running container is not the same as a working application. It may still be starting, it may be too busy to take
more work, or it may be stuck. **Probes** are checks the kubelet runs against each container, so that Kubernetes
knows the difference and acts on it.

## Learning objectives

- Explain what startup, readiness, and liveness probes do, and what happens when each one fails.
- Add the three probes to a Deployment with HTTP and command checks, and read their settings and results.
- Recognize a liveness probe that restarts a healthy application, and avoid the common probe mistakes.

## Explanation

| Probe | Question | When it fails |
| --- | --- | --- |
| **Startup** | Has the application finished starting? | Keeps checking up to `failureThreshold` times, then restarts the container. Liveness and readiness wait until it succeeds |
| **Readiness** | Can it take traffic **now**? | The Pod becomes not ready: no traffic from Services, and it does not count as available in a rollout. **No restart** |
| **Liveness** | Is it still alive, or stuck? | After `failureThreshold` failures in a row, the kubelet **restarts the container** |

A probe is one of:

- `httpGet`: an HTTP request; any status from 200 to 399 is a success.
- `tcpSocket`: a TCP connection opens.
- `exec`: a command in the container exits with code 0.
- `grpc`: a gRPC health check.

The timing fields: `periodSeconds` (how often), `timeoutSeconds` (how long to wait for an answer), `failureThreshold`
(how many failures in a row count), and `initialDelaySeconds` (wait before the first check; a startup probe is usually
better).

Rules of thumb:

- **Readiness**: check what the Pod needs to serve. Use it on everything that receives traffic.
- **Liveness**: check only that the process itself is not stuck. Never check other services, such as the database:
  when the database is slow, every Pod would be restarted at once.
- **Startup**: use it for applications that start slowly, instead of a long `initialDelaySeconds`.

## Example

[`examples/probes/catalog-web.yaml`](examples/probes/catalog-web.yaml) adds all three to nginx. Liveness and startup ask
for the home page; readiness checks that the file `/tmp/ready` exists, a switch you can flip to see readiness change:

```yaml
          command: ["/bin/sh", "-c", "touch /tmp/ready; exec /docker-entrypoint.sh nginx -g 'daemon off;'"]
          ...
          startupProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 2
            failureThreshold: 30
          readinessProbe:
            exec:
              command: ["cat", "/tmp/ready"]
            periodSeconds: 5
            failureThreshold: 1
          livenessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 10
            timeoutSeconds: 1
            failureThreshold: 3
```

The startup probe allows 30 × 2 = 60 seconds to start. Real applications often have a separate readiness endpoint,
such as `/ready`, that reports `503` while they warm up or drain; the file plays that role here.

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/probes/catalog-web.yaml
kubectl get pods -l app=catalog-web
```

```text
deployment.apps/catalog-web created
NAME                           READY   STATUS              RESTARTS   AGE
catalog-web-85fd56d854-lkzwp   0/1     ContainerCreating   0          0s
catalog-web-85fd56d854-xtt8q   0/1     Pending             0          0s
```

```bash
kubectl rollout status deployment/catalog-web
kubectl get pods -l app=catalog-web
```

```text
Waiting for deployment "catalog-web" rollout to finish: 0 of 2 updated replicas are available...
Waiting for deployment "catalog-web" rollout to finish: 1 of 2 updated replicas are available...
deployment "catalog-web" successfully rolled out
NAME                           READY   STATUS    RESTARTS   AGE
catalog-web-85fd56d854-lkzwp   1/1     Running   0          3s
catalog-web-85fd56d854-xtt8q   1/1     Running   0          3s
```

`describe` shows each probe with its settings, including the defaults you did not write:

```bash
kubectl describe pod catalog-web-85fd56d854-lkzwp | grep -E 'Liveness|Readiness|Startup'
```

```text
    Liveness:     http-get http://:8080/ delay=0s timeout=1s period=10s successThreshold=1 failureThreshold=3
    Readiness:    exec [cat /tmp/ready] delay=0s timeout=1s period=5s successThreshold=1 failureThreshold=1
    Startup:      http-get http://:8080/ delay=0s timeout=1s period=2s successThreshold=1 failureThreshold=30
```

### Readiness fails: no restart

Flip the switch off in one Pod (use a Pod name from your own output):

```bash
kubectl exec catalog-web-85fd56d854-lkzwp -- rm /tmp/ready
kubectl get pods -l app=catalog-web
```

After a few seconds:

```text
NAME                           READY   STATUS    RESTARTS   AGE
catalog-web-85fd56d854-lkzwp   0/1     Running   0          12s
catalog-web-85fd56d854-xtt8q   1/1     Running   0          12s
```

`READY 0/1`, but `Running` and no restart: the Pod is taken out of rotation and left alone.

```bash
kubectl describe pod catalog-web-85fd56d854-lkzwp | sed -n '/^Events:/,$p' | tail -n 1
kubectl get deployment catalog-web
```

```text
  Warning  Unhealthy  4s (x2 over 4s)  kubelet            spec.containers{nginx}: Readiness probe failed: cat: can't open '/tmp/ready': No such file or directory
NAME          READY   UP-TO-DATE   AVAILABLE   AGE
catalog-web   1/2     2            1           12s
```

The Deployment counts only one available Pod. Flip the switch back on, and the Pod returns on its own:

```bash
kubectl exec catalog-web-85fd56d854-lkzwp -- touch /tmp/ready
kubectl get pods -l app=catalog-web
```

```text
NAME                           READY   STATUS    RESTARTS   AGE
catalog-web-85fd56d854-lkzwp   1/1     Running   0          20s
catalog-web-85fd56d854-xtt8q   1/1     Running   0          20s
```

### Liveness fails: restart

[`examples/probes/broken-liveness.yaml`](examples/probes/broken-liveness.yaml) has a common mistake: a liveness probe on
`/healthz`, a path this image does not have. nginx is perfectly healthy, but every check gets `404`:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/probes/broken-liveness.yaml
```

Wait about a minute:

```bash
kubectl get pods -l app=broken-liveness
```

```text
NAME                               READY   STATUS             RESTARTS     AGE
broken-liveness-64945ccd55-86j4k   0/1     CrashLoopBackOff   3 (9s ago)   50s
```

```bash
kubectl describe pod broken-liveness-64945ccd55-86j4k | sed -n '/^Events:/,$p'
```

```text
Events:
  Type     Reason     Age                From               Message
  ----     ------     ----               ----               -------
  Normal   Scheduled  50s                default-scheduler  Successfully assigned default/broken-liveness-64945ccd55-86j4k to lele-control-plane
  Normal   Pulled     19s (x4 over 49s)  kubelet            spec.containers{nginx}: Container image "nginxinc/nginx-unprivileged:1.30-alpine" already present on machine and can be accessed by the pod
  Normal   Created    19s (x4 over 49s)  kubelet            spec.containers{nginx}: Container created
  Normal   Started    19s (x4 over 49s)  kubelet            spec.containers{nginx}: Container started
  Warning  Unhealthy  9s (x8 over 44s)   kubelet            spec.containers{nginx}: Liveness probe failed: HTTP probe failed with statuscode: 404
  Normal   Killing    9s (x4 over 39s)   kubelet            spec.containers{nginx}: Container nginx failed liveness probe, will be restarted
  Warning  BackOff    9s (x2 over 9s)    kubelet            spec.containers{nginx}: Back-off restarting failed container nginx in pod broken-liveness-64945ccd55-86j4k_default(5cd9cbe8-c064-4367-a25e-83e9339abc87)
```

`Killing ... failed liveness probe, will be restarted`, four times in under a minute, and then `CrashLoopBackOff`,
the same status as a crashing application. The logs look clean, because nginx did nothing wrong; it was stopped
from outside:

```bash
kubectl logs broken-liveness-64945ccd55-86j4k | tail -n 3
```

```text
2026/12/20 22:00:44 [notice] 1#1: worker process 29 exited with code 0
2026/12/20 22:00:44 [notice] 1#1: worker process 30 exited with code 0
2026/12/20 22:00:44 [notice] 1#1: exit
```

When a Pod restarts but its logs show a clean shutdown, read the events for `Liveness probe failed`. Clean up:

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/probes/catalog-web.yaml -f 02-workloads/02-intermediate/examples/probes/broken-liveness.yaml
```

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--startup-readiness-and-liveness-probes).

## Further reading

- [Liveness, readiness, and startup probes](https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/), from the official documentation.
- [Configure liveness, readiness, and startup probes](https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/).
