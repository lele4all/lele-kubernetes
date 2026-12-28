# Everyday kubectl

Most of your time with Kubernetes is spent asking questions: is it running, where, why not, what did it print?
This lesson covers the `kubectl` commands that answer them. They mirror the `docker ps`, `logs`, `exec`, and
`inspect` commands you know from `lele-docker`.

## Learning objectives

- List objects with `kubectl get`, and choose the output: wide, YAML, JSONPath, or custom columns.
- Read the full story of an object with `kubectl describe`, including its events.
- Read logs with `kubectl logs`, run commands in a container with `kubectl exec`, and look up any field with
  `kubectl explain`.

## Explanation

| Question | Command | Docker equivalent |
| --- | --- | --- |
| What is running? | `kubectl get pods` | `docker ps` |
| Everything about one object | `kubectl describe pod <name>` | `docker inspect` (but readable) |
| The raw object | `kubectl get pod <name> -o yaml` | `docker inspect` |
| What did it print? | `kubectl logs <pod>` | `docker logs` |
| Run a command inside | `kubectl exec <pod> -- <command>` | `docker exec` |
| What does this field mean? | `kubectl explain <kind>.<field>` | The documentation |
| What happened recently? | `kubectl get events` | `docker events` |

The `--` in `kubectl exec web -- nginx -v` separates `kubectl`'s own options from the command to run in the container.

## Example

The `web` Pod from the [previous lesson](02-your-first-pod.md) must be running. If it is not:
`kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml`.

### `get` and its output formats

```bash
kubectl get pod web -o wide
```

```text
NAME   READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
web    1/1     Running   0          1s    10.244.0.6   lele-control-plane   <none>           <none>
```

`-o yaml` prints the whole object as the API server stores it: your manifest, plus every default Kubernetes filled in,
plus `status`:

```bash
kubectl get pod web -o yaml | head -n 25
```

```text
apiVersion: v1
kind: Pod
metadata:
  annotations:
    kubectl.kubernetes.io/last-applied-configuration: |
      {"apiVersion":"v1","kind":"Pod","metadata":{"annotations":{},"labels":{"app":"web"},"name":"web","namespace":"default"},...}
  creationTimestamp: "2026-12-20T21:06:45Z"
  generation: 1
  labels:
    app: web
  name: web
  namespace: default
  resourceVersion: "567"
  uid: efdb925e-5985-4bef-97fa-12442e0132e1
spec:
  containers:
  - image: nginxinc/nginx-unprivileged:1.30-alpine
    imagePullPolicy: IfNotPresent
    name: nginx
    ports:
    - containerPort: 8080
      protocol: TCP
    resources:
      limits:
        cpu: 200m
```

You did not write `imagePullPolicy` or `protocol`: the API server added defaults. `-o yaml` is the best way to see
what is really in the cluster.

To pick single values, use **JSONPath**, a path through the object:

```bash
kubectl get pod web -o jsonpath='{.status.podIP}{"\n"}'
kubectl get pod web -o jsonpath='{.spec.containers[0].image}{"\n"}'
```

```text
10.244.0.6
nginxinc/nginx-unprivileged:1.30-alpine
```

Or build your own table with **custom columns**:

```bash
kubectl get pods -o custom-columns=NAME:.metadata.name,IMAGE:.spec.containers[0].image,NODE:.spec.nodeName
```

```text
NAME   IMAGE                                     NODE
web    nginxinc/nginx-unprivileged:1.30-alpine   lele-control-plane
```

### `describe`: the first command when something is wrong

```bash
kubectl describe pod web
```

The output is long. These are the parts you will read most (shortened here with `...`):

```text
Name:             web
Namespace:        default
Node:             lele-control-plane/172.18.0.2
Labels:           app=web
Status:           Running
IP:               10.244.0.6
Containers:
  nginx:
    Image:          nginxinc/nginx-unprivileged:1.30-alpine
    Port:           8080/TCP
    State:          Running
      Started:      Sun, 20 Dec 2026 21:06:46 +0000
    Ready:          True
    Restart Count:  0
    Limits:
      cpu:     200m
      memory:  64Mi
    Requests:
      cpu:        50m
      memory:     32Mi
    Mounts:
      /tmp from tmp (rw)
      /var/run/secrets/kubernetes.io/serviceaccount from kube-api-access-522pn (ro)
...
QoS Class:                   Burstable
...
Events:
  Type    Reason     Age   From               Message
  ----    ------     ----  ----               -------
  Normal  Scheduled  1s    default-scheduler  Successfully assigned default/web to lele-control-plane
  Normal  Pulled     0s    kubelet            spec.containers{nginx}: Container image "nginxinc/nginx-unprivileged:1.30-alpine" already present on machine and can be accessed by the pod
  Normal  Created    0s    kubelet            spec.containers{nginx}: Container created
  Normal  Started    0s    kubelet            spec.containers{nginx}: Container started
```

**Events** tell the story: the scheduler assigned the Pod to a node, then the kubelet on that node pulled the image
and started the container. When a Pod does not start, the reason is almost always in the events. Level 02 practices that.

Kubernetes also mounted a volume you did not ask for, `kube-api-access-...`: a token the Pod could use to call the
API server. [Who is calling the API?](../../06-cluster-security/03-advanced/01-who-is-calling-the-api.md) shows how to turn it off
for Pods that do not need it.

### `logs`

```bash
kubectl logs web --tail=2
```

```text
2026/12/20 21:06:46 [notice] 1#1: start worker process 30
2026/12/20 21:06:46 [notice] 1#1: start worker process 31
```

Without `--tail`, you get everything the container wrote to standard output and standard error, as with `docker logs`.
Among the first lines is this one:

```text
10-listen-on-ipv6-by-default.sh: info: can not modify /etc/nginx/conf.d/default.conf (read-only file system?)
```

It is harmless, and it is your read-only root file system at work: the image's start script tries to edit its own
configuration and is not allowed to. Add `-f` to follow the logs live, and `--previous` to read the logs of the
container that ran before a restart (level 02).

### `exec`

```bash
kubectl exec web -- nginx -v
kubectl exec web -- id
```

```text
nginx version: nginx/1.30.6
uid=101(nginx) gid=101(nginx) groups=101(nginx)
```

The container runs as user 101, not root, as the manifest asked. The root file system is read-only, but `/tmp` is not:

```bash
kubectl exec web -- touch /test.txt
```

```text
touch: /test.txt: Read-only file system
command terminated with exit code 1
```

```bash
kubectl exec web -- sh -c "echo hello > /tmp/test.txt && cat /tmp/test.txt"
```

```text
hello
```

For an interactive shell, add `-it`, as with Docker: `kubectl exec -it web -- sh`. Type `exit` to leave.

### `explain`: documentation in your terminal

```bash
kubectl explain pod.spec.containers.resources | head -n 9
```

```text
KIND:       Pod
VERSION:    v1

FIELD: resources <ResourceRequirements>


DESCRIPTION:
    Compute Resources required by this container. Cannot be updated. More info:
    https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/
```

`explain` reads the schema from **your** cluster, so it always matches your Kubernetes version. Use it whenever you are
not sure how to spell a field.

### `events`

Events are objects too. List the recent ones, oldest first:

```bash
kubectl get events --sort-by=.lastTimestamp | tail -n 4
```

```text
2s          Normal   Scheduled                 pod/web                   Successfully assigned default/web to lele-control-plane
1s          Normal   Pulled                    pod/web                   Container image "nginxinc/nginx-unprivileged:1.30-alpine" already present on machine and can be accessed by the pod
1s          Normal   Created                   pod/web                   Container created
1s          Normal   Started                   pod/web                   Container started
```

Events are kept for one hour by default, so they explain what happened recently, not last week.

Clean up:

```bash
kubectl delete -f 01-cluster-basics/01-beginner/examples/pod-web.yaml
```

```text
pod "web" deleted from default namespace
```

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--everyday-kubectl).

## Further reading

- [`kubectl` quick reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/).
- [JSONPath support in `kubectl`](https://kubernetes.io/docs/reference/kubectl/jsonpath/).
