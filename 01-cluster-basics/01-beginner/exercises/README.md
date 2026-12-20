# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution. Your cluster from level 00 must be running:
`kind create cluster --config kind/single-node.yaml` if you deleted it.

## Exercise 1 — What Kubernetes does

Lesson: [What Kubernetes does, and what a cluster is made of](../01-what-is-kubernetes.md)

1. List the Pods in `kube-system` with only two columns: the Pod name and the node it runs on.
2. For each Pod, say which part of the cluster it is (API server, etcd, scheduler, controller manager, kube-proxy, DNS,
   or network).
3. Which part of a node does **not** appear in that list, and why?

<details>
<summary>Solution</summary>

```bash
kubectl get pods -n kube-system -o custom-columns=NAME:.metadata.name,NODE:.spec.nodeName
```

```text
NAME                                         NODE
coredns-559f6c778d-gr27q                     lele-control-plane
coredns-559f6c778d-pmtq9                     lele-control-plane
etcd-lele-control-plane                      lele-control-plane
kindnet-fd2px                                lele-control-plane
kube-apiserver-lele-control-plane            lele-control-plane
kube-controller-manager-lele-control-plane   lele-control-plane
kube-proxy-qdnd5                             lele-control-plane
kube-scheduler-lele-control-plane            lele-control-plane
```

Question 2: `coredns` is the cluster DNS (two copies). `etcd`: the database. `kindnet`: Kind's Pod network. `kube-apiserver`,
`kube-controller-manager`, `kube-scheduler`: the rest of the control plane. `kube-proxy`: Service networking on the node.
Question 3: the **kubelet**. It is the program that starts Pods, so it cannot be a Pod itself: it runs directly on the node.
The container runtime, containerd, is not a Pod either.

</details>

## Exercise 2 — Your first Pod

Lesson: [Your first Pod](../02-your-first-pod.md)

1. Run a Pod named `hello` from `alpine:3.25` that runs `sleep 3600`, using `kubectl run`.
2. Wait until it is ready, then find out on which node it runs and which IP address it has.
3. Print the Alpine version from inside the Pod, then delete the Pod.
4. Run a Pod named `oops` from `nginx:1.30-alpine` with `kubectl run`. Which user does it run as? Compare it with the
   `web` Pod from the lesson and explain the difference. Delete it.

<details>
<summary>Solution</summary>

Everything after `--` is the container's command and arguments:

```bash
kubectl run hello --image=alpine:3.25 -- sleep 3600
kubectl wait --for=condition=Ready pod/hello --timeout=120s
kubectl get pod hello -o wide
```

```text
pod/hello created
pod/hello condition met
NAME    READY   STATUS    RESTARTS   AGE   IP           NODE                 NOMINATED NODE   READINESS GATES
hello   1/1     Running   0          1s    10.244.0.9   lele-control-plane   <none>           <none>
```

```bash
kubectl exec hello -- cat /etc/alpine-release
kubectl delete pod hello
```

```text
3.25.1
pod "hello" deleted from default namespace
```

```bash
kubectl run oops --image=nginx:1.30-alpine
kubectl wait --for=condition=Ready pod/oops --timeout=120s
kubectl exec oops -- id
kubectl delete pod oops
```

```text
pod/oops created
pod/oops condition met
uid=0(root) gid=0(root) groups=0(root),1(bin),2(daemon),3(sys),4(adm),6(disk),10(wheel),11(floppy),20(dialout),26(tape),27(video)
pod "oops" deleted from default namespace
```

`oops` runs as **root**: `kubectl run` adds no security settings, and the official nginx image starts as root. The
`web` Pod runs as user 101 because its manifest says so and its image supports it. Kubernetes does not make Pods
secure by default; your manifests do.

</details>

## Exercise 3 — Everyday kubectl

Lesson: [Everyday kubectl](../03-everyday-kubectl.md)

1. Print only the image of the first CoreDNS Pod in `kube-system`. CoreDNS Pods have the label `k8s-app=kube-dns`.
2. Start the `web` Pod from the lesson again. Print its IP address with JSONPath, and its last three log lines.
3. Which command tells you what the field `spec.containers.ports.containerPort` means?
4. Delete the Pod.

<details>
<summary>Solution</summary>

```bash
kubectl get pods -n kube-system -l k8s-app=kube-dns -o jsonpath='{.items[0].spec.containers[0].image}{"\n"}'
```

```text
registry.k8s.io/coredns/coredns:v1.14.6
```

With `-l`, `get` returns a **list**, so the path starts with `.items[0]`. Labels are the topic of level 02.

```bash
kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml
kubectl wait --for=condition=Ready pod/web --timeout=120s
kubectl get pod web -o jsonpath='{.status.podIP}{"\n"}'
kubectl logs web --tail=3
```

The IP is different on every run. The last lines are nginx starting its worker processes.

```bash
kubectl explain pod.spec.containers.ports.containerPort
kubectl delete pod web
```

</details>

## Exercise 4 — Namespaces

Lesson: [Namespaces](../04-namespaces.md)

1. Create a namespace named `practice` with one command.
2. Run the `web` Pod from the lesson in it, wait until it is ready, and print its last three log lines.
3. Delete the namespace with one command. What happens to the Pod?

<details>
<summary>Solution</summary>

```bash
kubectl create namespace practice
kubectl apply -f 01-cluster-basics/01-beginner/examples/pod-web.yaml -n practice
kubectl wait --for=condition=Ready pod/web -n practice --timeout=120s
kubectl logs web -n practice | tail -n 3
```

```text
namespace/practice created
pod/web created
pod/web condition met
/docker-entrypoint.sh: Launching /docker-entrypoint.d/20-envsubst-on-templates.sh
/docker-entrypoint.sh: Launching /docker-entrypoint.d/30-tune-worker-processes.sh
/docker-entrypoint.sh: Configuration complete; ready for start up
```

Every command needs `-n practice`; without it, `kubectl` looks in `default` and finds nothing.

```bash
kubectl delete namespace practice
```

```text
namespace "practice" deleted
```

The Pod is deleted with the namespace. `kubectl create namespace` is fine for a quick experiment; for anything you
keep, write a manifest as in the lesson.

</details>
