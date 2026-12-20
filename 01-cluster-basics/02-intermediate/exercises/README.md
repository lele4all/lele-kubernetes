# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. Work on the cluster `kind-lele`, in the
`default` namespace, and clean up at the end of each exercise.

## Exercise 1 — Labels and selectors

Lesson: [Labels and selectors](../01-labels-and-selectors.md)

1. Apply [`examples/labels/pods.yaml`](../examples/labels/pods.yaml) again.
2. With one selector, list the Pods whose `app` is `web` or `catalog` **and** whose `env` is `dev`.
3. Print only the names of the backend Pods, in the form `pod/<name>`.
4. Delete every `dev` Pod with one command, check what is left, and clean up.

<details>
<summary>Solution</summary>

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/labels/pods.yaml
kubectl wait --for=condition=Ready pod --all --timeout=120s
kubectl get pods -l 'app in (web,catalog),env=dev'
```

```text
NAME          READY   STATUS    RESTARTS   AGE
catalog-dev   1/1     Running   0          2s
web-dev       1/1     Running   0          2s
```

```bash
kubectl get pods -l tier=backend -o name
```

```text
pod/catalog-dev
```

`-o name` is handy in scripts: its output can be passed to other `kubectl` commands.

```bash
kubectl delete pods -l env=dev
kubectl get pods --show-labels
```

```text
pod "catalog-dev" deleted from default namespace
pod "web-dev" deleted from default namespace
NAME       READY   STATUS    RESTARTS   AGE   LABELS
web-prod   1/1     Running   0          35s   app=web,env=prod,tier=frontend
```

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/labels/pods.yaml --ignore-not-found
```

</details>

## Exercise 2 — Declarative configuration

Lesson: [Declarative configuration with apply, diff, and delete](../02-declarative-configuration.md)

1. Apply [`examples/declarative/catalog-pod.yaml`](../examples/declarative/catalog-pod.yaml) and wait until the Pod is ready.
2. Change the image in the file from `nginxinc/nginx-unprivileged:1.30-alpine` to `nginxinc/nginx-unprivileged:1.31-alpine`.
   Preview the change with `kubectl diff`.
3. Apply it. The image is one of the few Pod fields that can change: what happens to the container? Check the nginx
   version and the `RESTARTS` column.
4. Delete the Pod and put the file back as it was (`git checkout -- <file>` or `git restore <file>`).

<details>
<summary>Solution</summary>

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl wait --for=condition=Ready pod/catalog --timeout=120s
```

After editing the file:

```bash
kubectl diff -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml | grep -E '^[-+] '
```

```text
-  generation: 1
+  generation: 2
-  - image: nginxinc/nginx-unprivileged:1.30-alpine
+  - image: nginxinc/nginx-unprivileged:1.31-alpine
```

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
kubectl wait --for=condition=Ready pod/catalog --timeout=120s
kubectl get pod catalog
kubectl exec catalog -- nginx -v
```

```text
pod/catalog configured
pod/catalog condition met
NAME      READY   STATUS    RESTARTS     AGE
catalog   1/1     Running   1 (5s ago)   6s
nginx version: nginx/1.31.7
```

Same Pod, same name and IP, but the kubelet stopped the old container and started a new one from the new image, which
counts as a restart. Any other change to the container needs a new Pod. Clean up:

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
git restore 01-cluster-basics/02-intermediate/examples/declarative/catalog-pod.yaml
```

</details>

## Exercise 3 — Contexts and kubeconfig

Lesson: [Contexts and kubeconfig](../03-contexts-and-kubeconfig.md)

A context is only a name for a cluster, a user, and a namespace. You can create your own.

1. Create a context named `lele-system` that uses the cluster and user `kind-lele`, with `kube-system` as its namespace.
2. List the Pods of `kube-system` **without** `-n` and without switching contexts.
3. List all context names only.
4. Delete the context `lele-system`. Does that delete the cluster?

<details>
<summary>Solution</summary>

```bash
kubectl config set-context lele-system --cluster=kind-lele --user=kind-lele --namespace=kube-system
kubectl get pods --context lele-system | head -n 3
kubectl config get-contexts -o name
```

```text
Context "lele-system" created.
NAME                                         READY   STATUS    RESTARTS   AGE
coredns-559f6c778d-7b6tp                     1/1     Running   0          71s
coredns-559f6c778d-nxtvs                     1/1     Running   0          71s
kind-lele
lele-system
```

```bash
kubectl config delete-context lele-system
kubectl get nodes
```

```text
deleted context lele-system from /home/runner/.kube/config
NAME                 STATUS   ROLES           AGE   VERSION
lele-control-plane   Ready    control-plane   81s   v1.37.0
```

Deleting a context only removes its entry from your kubeconfig; the cluster keeps running. Teams often create one
context per cluster and namespace they work in, with names that make the environment obvious.

</details>

## Exercise 4 — Debugging a Pod that will not start

Lesson: [Debugging a Pod that will not start](../04-debugging-pods.md)

1. Run this Pod, which prints a line and exits with code 3 after three seconds:
   `kubectl run sleeper --image=alpine:3.25 --command -- sh -c "echo starting; sleep 3; exit 3"`.
2. Wait until its status is `CrashLoopBackOff`. Hint: `kubectl wait` can wait for any field with
   `--for=jsonpath='{...}'=<value>`.
3. Find its last exit code with JSONPath, and read what it printed before it died.
4. Delete it.

<details>
<summary>Solution</summary>

```bash
kubectl run sleeper --image=alpine:3.25 --command -- sh -c "echo starting; sleep 3; exit 3"
kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CrashLoopBackOff pod/sleeper --timeout=120s
kubectl get pod sleeper
```

```text
pod/sleeper created
pod/sleeper condition met
NAME      READY   STATUS             RESTARTS      AGE
sleeper   0/1     CrashLoopBackOff   1 (13s ago)   20s
```

```bash
kubectl get pod sleeper -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}{"\n"}'
kubectl logs sleeper --previous
kubectl delete pod sleeper
```

```text
3
starting
pod "sleeper" deleted from default namespace
```

`--command` makes everything after `--` the container's command, instead of arguments to the image's default command.

</details>

## Exercise 5 — Multi-container Pods and init containers

Lesson: [Multi-container Pods and init containers](../05-multi-container-pods.md)

1. Copy [`examples/multi-container/init-container.yaml`](../examples/multi-container/init-container.yaml) to
   `/tmp/init-broken.yaml`, and in the copy, make the init container wait for the name `catalog-db` instead of
   `kubernetes.default.svc.cluster.local`.
2. Apply the copy. What does `kubectl get pod welcome` show after 20 seconds, and why?
3. Find out what the init container is doing, without `describe`.
4. Delete the Pod.

<details>
<summary>Solution</summary>

```bash
sed 's/kubernetes.default.svc.cluster.local/catalog-db/' \
  01-cluster-basics/02-intermediate/examples/multi-container/init-container.yaml > /tmp/init-broken.yaml
kubectl apply -f /tmp/init-broken.yaml
sleep 20
kubectl get pod welcome
```

```text
pod/welcome created
NAME      READY   STATUS     RESTARTS   AGE
welcome   0/1     Init:0/1   0          20s
```

`Init:0/1` forever: the init container never finishes, because no service called `catalog-db` exists, so nginx never
starts. It is not an error, so the Pod does not show `Init:Error`; it just waits.

```bash
kubectl logs welcome -c prepare --tail=3
kubectl delete -f /tmp/init-broken.yaml
```

```text
Waiting for the cluster DNS...
Waiting for the cluster DNS...
Waiting for the cluster DNS...
pod "welcome" deleted from default namespace
```

This is the common "wait for the database" pattern, and its common failure: when a dependency's name is wrong, the
application never starts and no error is reported. You create Services, which give such names, in `03-networking`.

</details>
