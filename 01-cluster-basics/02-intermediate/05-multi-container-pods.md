# Multi-container Pods and init containers

Most Pods have one container. Sometimes a helper must live right next to the application: on the same node, sharing
files and the network, starting and stopping with it. This lesson shows the two patterns for that: a **sidecar**
container that runs alongside the main one, and an **init container** that runs to completion before it.

## Learning objectives

- Explain what containers in one Pod share, and when to use more than one container.
- Run a Pod with a sidecar that shares a volume with nginx, and target each container with `-c`.
- Use an init container to prepare work before the main container starts, and read its status and logs.

## Explanation

Containers in the same Pod:

- share the **network**: one IP address, and they reach each other on `localhost`. Two containers cannot listen on the
  same port;
- can share **volumes**: an `emptyDir` volume is an empty folder created with the Pod and deleted with it;
- are scheduled, started, and deleted **together**.

| Pattern | Runs | Typical use |
| --- | --- | --- |
| **Sidecar** | Alongside the main container, for the Pod's whole life | Ship logs, refresh certificates or content, proxy traffic |
| **Init container** | Before the main containers, one after another, each to completion | Wait for a dependency, prepare files, run a database migration |

Put two containers in one Pod only when they cannot work apart. A web application and its database belong in
**separate** Pods: they scale, update, and fail independently.

## Example

### A sidecar

[`examples/multi-container/sidecar.yaml`](examples/multi-container/sidecar.yaml) runs nginx and a `writer` container.
The writer rewrites a status page every five seconds into a shared `emptyDir` volume; nginx serves it (security
settings shortened here with `...`):

```yaml
spec:
  containers:
    - name: nginx
      image: nginxinc/nginx-unprivileged:1.30-alpine
      ...
      volumeMounts:
        - name: html
          mountPath: /usr/share/nginx/html
          readOnly: true
        - name: tmp
          mountPath: /tmp
    - name: writer
      image: alpine:3.25
      command:
        - sh
        - -c
        - |
          while true; do
            echo "LeLe Shop is up. Last check: $(date -u +%H:%M:%S) UTC" > /html/index.html
            sleep 5
          done
      ...
      volumeMounts:
        - name: html
          mountPath: /html
  volumes:
    - name: html
      emptyDir: {}
    - name: tmp
      emptyDir: {}
```

The same volume is mounted at a different path in each container. nginx mounts it read-only: it only needs to read.

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/multi-container/sidecar.yaml
kubectl wait --for=condition=Ready pod/status-page --timeout=120s
kubectl get pod status-page
```

```text
pod/status-page created
pod/status-page condition met
NAME          READY   STATUS    RESTARTS   AGE
status-page   2/2     Running   0          2s
```

`READY 2/2`: both containers run. Commands that act on one container need to know which one:

```bash
kubectl get pod status-page -o jsonpath='{.spec.containers[*].name}{"\n"}'
kubectl logs status-page | head -n 1
```

```text
nginx writer
Defaulted container "nginx" out of: nginx, writer
/docker-entrypoint.sh: /docker-entrypoint.d/ is not empty, will attempt to perform configuration
```

Without `-c`, `kubectl` picks the first container and tells you so. Be explicit:

```bash
kubectl exec status-page -c writer -- cat /html/index.html
```

```text
LeLe Shop is up. Last check: 21:23:34 UTC
```

Now ask nginx, from the **writer** container, over `localhost`:

```bash
kubectl exec status-page -c writer -- wget -qO- http://127.0.0.1:8080
```

```text
LeLe Shop is up. Last check: 21:23:34 UTC
```

The writer reached nginx on `127.0.0.1` because they share the Pod's network, and nginx served the file the writer
wrote because they share the volume. Run the command again after a few seconds: the time changes, for example to `21:23:39 UTC`.

Use `127.0.0.1`, not `localhost`, here: the start script of this nginx image could not enable IPv6 on the read-only
file system (you saw that message in the logs in level 01), and `wget` tries the IPv6 address `::1` for `localhost`.

### An init container

[`examples/multi-container/init-container.yaml`](examples/multi-container/init-container.yaml) adds an
`initContainers` section. The `prepare` container waits until the cluster DNS answers, writes a page, and exits.
Only then does nginx start:

```yaml
spec:
  initContainers:
    - name: prepare
      image: alpine:3.25
      command:
        - sh
        - -c
        - |
          until nslookup kubernetes.default.svc.cluster.local > /dev/null 2>&1; do
            echo "Waiting for the cluster DNS..."
            sleep 2
          done
          echo "<h1>Welcome to the LeLe Shop</h1>" > /html/index.html
          echo "Page ready."
```

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/multi-container/init-container.yaml
kubectl get pod welcome
```

```text
pod/welcome created
NAME      READY   STATUS     RESTARTS   AGE
welcome   0/1     Init:0/1   0          0s
```

`Init:0/1`: zero of one init containers have finished. Then:

```bash
kubectl wait --for=condition=Ready pod/welcome --timeout=120s
kubectl get pod welcome
kubectl logs welcome -c prepare
```

```text
pod/welcome condition met
NAME      READY   STATUS    RESTARTS   AGE
welcome   1/1     Running   0          2s
Page ready.
```

`READY 1/1`: init containers are not counted once they are done. The DNS was already up, so `prepare` did not have to
wait. Its logs stay readable after it finished. `describe` shows it under `Init Containers`, in the state
`Terminated`, reason `Completed`, exit code `0`.

```bash
kubectl exec welcome -c nginx -- wget -qO- http://127.0.0.1:8080
```

```text
<h1>Welcome to the LeLe Shop</h1>
```

If an init container fails, it is retried and the main containers never start: the Pod shows `Init:Error` or
`Init:CrashLoopBackOff`, and you debug it with `kubectl logs <pod> -c <init container>`, as in the previous lesson.

Clean up:

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/multi-container/
```

```text
pod "welcome" deleted from default namespace
pod "status-page" deleted from default namespace
```

> **Native sidecars:** since Kubernetes 1.33, an init container with `restartPolicy: Always` is a sidecar that starts
> **before** the main containers and stops **after** them, which fixes ordering problems of the plain pattern above.
> See [Sidecar containers](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/).

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--multi-container-pods-and-init-containers).

## Further reading

- [Sidecar containers](https://kubernetes.io/docs/concepts/workloads/pods/sidecar-containers/), from the official documentation.
- [Init containers](https://kubernetes.io/docs/concepts/workloads/pods/init-containers/).
