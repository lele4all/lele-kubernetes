# Your first Pod

A **Pod** is the smallest thing Kubernetes runs: one or more containers that are always scheduled together, on the
same node, and share an IP address. Most Pods have exactly one container. In this lesson you run a Pod twice: first
with one command, then from a manifest, the way you will do it from now on.

## Learning objectives

- Run a Pod with `kubectl run`, reach it with `kubectl port-forward`, and delete it.
- Write the same Pod as a manifest and create it with `kubectl apply -f`.
- Explain the security settings that every LeLe Pod manifest contains.

## Explanation

| Docker | Kubernetes |
| --- | --- |
| `docker run -d --name web nginx:1.30-alpine` | `kubectl run web --image=nginxinc/nginx-unprivileged:1.30-alpine` |
| The container runs on **your** machine | The scheduler picks a **node**; the kubelet there starts the container |
| `-p 8080:80` publishes a port | `kubectl port-forward` opens a temporary tunnel; Services come in `03-networking` |

This repository uses [`nginxinc/nginx-unprivileged`](https://hub.docker.com/r/nginxinc/nginx-unprivileged), the
nginx image maintained by the nginx team that runs **without root** and listens on port **8080**. You built the same
idea yourself in [`lele-docker`](https://github.com/lele4all/lele-docker/blob/main/02-images/02-intermediate/04-non-root-user.md).

A Pod on its own is not repaired when its node fails, and nothing recreates it if you delete it. Real applications
use Deployments, which create Pods for you (topic `02-workloads`). Pods are still the right place to start: every
other workload is built from them.

## Example

### One command

```bash
kubectl run web --image=nginxinc/nginx-unprivileged:1.30-alpine --port=8080
kubectl get pods
```

```text
pod/web created
NAME   READY   STATUS              RESTARTS   AGE
web    0/1     ContainerCreating   0          0s
```

`kubectl run` returns at once: it only **stored your wish** in the API server. The scheduler and the kubelet then do
the work, and the image is pulled. Wait for the Pod instead of running `get` again and again:

```bash
kubectl wait --for=condition=Ready pod/web --timeout=120s
kubectl get pods
```

```text
pod/web condition met
NAME   READY   STATUS    RESTARTS   AGE
web    1/1     Running   0          2s
```

`READY 1/1` means one of one containers is ready.

### Reach it

The Pod has an IP address inside the cluster, which your computer cannot reach. `port-forward` opens a tunnel from a
port on your computer to a port of the Pod, for as long as the command runs:

```bash
kubectl port-forward pod/web 8080:8080
```

```text
Forwarding from 127.0.0.1:8080 -> 8080
Forwarding from [::1]:8080 -> 8080
```

Leave it running, and in a second terminal:

```bash
curl -s http://localhost:8080 | head -n 4
```

```text
<!DOCTYPE html>
<html>
<head>
<title>Welcome to nginx!</title>
```

Go back to the first terminal and press `Ctrl+C` to stop the tunnel. `port-forward` is a debugging tool for you, not a
way to publish an application.

### Delete it

```bash
kubectl delete pod web
kubectl get pods
```

```text
pod "web" deleted from default namespace
No resources found in default namespace.
```

Nothing brings it back: a bare Pod is not managed by anything.

### The same Pod as a manifest

[`examples/pod-web.yaml`](examples/pod-web.yaml) describes the same Pod, plus everything a Pod should have:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web
  labels:
    app: web
spec:
  # Run as an unprivileged user, with the default seccomp profile.
  securityContext:
    runAsNonRoot: true
    runAsUser: 101
    runAsGroup: 101
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: nginx
      # nginx built to run without root, listening on port 8080.
      image: nginxinc/nginx-unprivileged:1.30-alpine
      ports:
        - containerPort: 8080
      resources:
        requests:
          cpu: 50m
          memory: 32Mi
        limits:
          cpu: 200m
          memory: 64Mi
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: ["ALL"]
      # The root file system is read-only: nginx writes its temporary files here.
      volumeMounts:
        - name: tmp
          mountPath: /tmp
  volumes:
    - name: tmp
      emptyDir: {}
```

The lines that `kubectl run` did not have are there on purpose. Every Pod in this repository has them:

| Setting | Why | Learn more |
| --- | --- | --- |
| `runAsNonRoot`, `runAsUser`, `runAsGroup` | The container never runs as root; Kubernetes refuses to start it if it would | `06-cluster-security` |
| `seccompProfile: RuntimeDefault` | Blocks system calls a normal application never needs | [lele-docker: seccomp](https://github.com/lele4all/lele-docker/blob/main/05-container-security/03-advanced/03-seccomp-apparmor-and-selinux.md) |
| `resources.requests` | What the scheduler reserves on a node for this container: 50 millicores (5% of a CPU) and 32 MiB | `02-workloads` |
| `resources.limits` | The most it may use. Above the memory limit the container is killed | `02-workloads` |
| `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]` | No way to gain more privileges than it starts with | [lele-docker: capabilities](https://github.com/lele4all/lele-docker/blob/main/05-container-security/03-advanced/02-linux-capabilities.md) |
| `readOnlyRootFilesystem: true` | An attacker cannot change the application's files. `/tmp` is a writable `emptyDir` volume instead | `04-configuration-and-storage` |

You do not need to understand each one yet. Copy them into every Pod you write; later topics explain them in depth.

```bash
kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml
kubectl wait --for=condition=Ready pod/web --timeout=120s
kubectl get pods
```

```text
pod/web created
pod/web condition met
NAME   READY   STATUS    RESTARTS   AGE
web    1/1     Running   0          1s
```

Keep this Pod running: the next lesson inspects it.

`kubectl run` is fine for a quick test. A manifest can be reviewed, versioned in Git, and applied again to get exactly
the same result, so manifests are what you use for everything you keep.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--your-first-pod).

## Further reading

- [Pods](https://kubernetes.io/docs/concepts/workloads/pods/), from the official documentation.
- [Use port forwarding to access applications in a cluster](https://kubernetes.io/docs/tasks/access-application-cluster/port-forward-access-application-cluster/).
