# What Kubernetes does, and what a cluster is made of

Before you run anything, look at what you created in level 00. Your Kind cluster has the same parts as a production
cluster with hundreds of nodes, so you can explore all of them on your own computer.

## Learning objectives

- Explain the problem Kubernetes solves, and the idea of **desired state** that every part of it follows.
- Name the parts of a cluster: the control plane (API server, etcd, scheduler, controller manager) and the nodes
  (kubelet, container runtime, kube-proxy).
- Find each part running in your own cluster.

## Explanation

### The problem

Running one container on one machine is easy: `docker run`. Running fifty services, three copies each, on twenty
machines is not. Somebody has to decide which machine runs what, restart what crashes, move work away from a machine
that dies, roll out new versions without downtime, and let services find each other. Kubernetes does that work.

You do not tell Kubernetes **what to do**. You tell it **what you want**, the desired state: "one Pod running
`nginx-unprivileged:1.30-alpine`". Kubernetes stores that wish and then works, continuously, to make the real state
of the cluster match it.

### The parts of a cluster

```mermaid
flowchart LR
    you["You<br/>kubectl"] --> api
    subgraph cp["Control plane"]
        api["API server"] <--> etcd[("etcd")]
        sched["Scheduler"] --> api
        cm["Controller manager"] --> api
    end
    subgraph node["Node"]
        kubelet["kubelet"] --> runtime["Container runtime<br/>(containerd)"]
        runtime --> pods["Pods"]
        proxy["kube-proxy"]
    end
    kubelet --> api
    proxy --> api
```

| Part | Where | What it does |
| --- | --- | --- |
| **API server** | Control plane | The front door. Every command and every component goes through it |
| **etcd** | Control plane | The database that stores the desired and actual state of every object |
| **Scheduler** | Control plane | Chooses a node for each new Pod |
| **Controller manager** | Control plane | Runs control loops that compare desired and actual state and act on the difference |
| **kubelet** | Every node | Starts the Pods assigned to its node and reports their status |
| **Container runtime** | Every node | Runs the containers. Kind uses containerd, not Docker |
| **kube-proxy** | Every node | Programs the network rules behind Services (topic `03-networking`) |

Nobody talks to etcd except the API server, and components never call each other directly: they all **watch** the
API server for changes. That is why Kubernetes can be extended so easily, and why it keeps working when one
component restarts.

In your Kind cluster, one node, `lele-control-plane`, plays both roles. In production, the control plane usually runs
on dedicated machines, or is managed for you by a cloud provider.

## Example

Run these against the cluster you created in level 00. If you deleted it, create it again with
`kind create cluster --config kind/single-node.yaml`.

### The node

```bash
kubectl get nodes -o wide
```

```text
NAME                 STATUS   ROLES           AGE   VERSION   INTERNAL-IP   EXTERNAL-IP   OS-IMAGE                       KERNEL-VERSION             CONTAINER-RUNTIME
lele-control-plane   Ready    control-plane   20s   v1.37.0   172.18.0.2    <none>        Debian GNU/Linux 13 (trixie)   7.0.0-1024-azure (amd64)   containerd://2.3.4
```

`-o wide` adds columns: the node's IP, its operating system, its kernel (your host's kernel, because the node is a
container), and its container runtime, containerd.

### The control plane is made of Pods

The cluster's own components run as Pods in the `kube-system` namespace:

```bash
kubectl get pods -n kube-system
```

```text
NAME                                         READY   STATUS              RESTARTS   AGE
coredns-559f6c778d-gr27q                     0/1     ContainerCreating   0          11s
coredns-559f6c778d-pmtq9                     0/1     ContainerCreating   0          11s
etcd-lele-control-plane                      1/1     Running             0          18s
kindnet-fd2px                                1/1     Running             0          11s
kube-apiserver-lele-control-plane            1/1     Running             0          18s
kube-controller-manager-lele-control-plane   1/1     Running             0          18s
kube-proxy-qdnd5                             1/1     Running             0          11s
kube-scheduler-lele-control-plane            1/1     Running             0          18s
```

You can see every part from the table: `etcd`, `kube-apiserver`, `kube-scheduler`, `kube-controller-manager`, and
`kube-proxy`. Two more are add-ons: `coredns` is the cluster DNS, still starting in this output, and `kindnet` is Kind's
Pod network. The kubelet is missing because it is not a Pod: it is a normal program on the node that starts the Pods.

### Look inside the node

The node is a Docker container, so you can open it. `crictl` lists the containers that containerd runs for the kubelet:

```bash
docker exec lele-control-plane crictl ps
```

```text
CONTAINER           IMAGE               CREATED             STATE               NAME                      ATTEMPT             POD ID              POD                                          NAMESPACE
1f10674a7a2ef       4626fe10df5b9       10 seconds ago      Running             kindnet-cni               0                   02f6cb506808a       kindnet-fd2px                                kube-system
a907404c13d11       d6a28daf3e6b0       10 seconds ago      Running             kube-proxy                0                   168bde9758dbc       kube-proxy-qdnd5                             kube-system
4715436b280f9       270fbeb697171       21 seconds ago      Running             etcd                      0                   6ad1385173712       etcd-lele-control-plane                      kube-system
c4c6ad02aeeee       bec5f0e1e2eeb       21 seconds ago      Running             kube-apiserver            0                   d30c39e1d36e0       kube-apiserver-lele-control-plane            kube-system
fab990ebfb81b       364b3c3d9ec19       21 seconds ago      Running             kube-controller-manager   0                   acbca6cd38539       kube-controller-manager-lele-control-plane   kube-system
285a50c92d46e       1fabf80a1273a       21 seconds ago      Running             kube-scheduler            0                   613179454683b       kube-scheduler-lele-control-plane            kube-system
```

You will never need this on a real cluster, but it shows that there is no magic: Pods are containers on a machine.

### What the API knows about

Everything in Kubernetes is an object of some **kind**, served by the API server:

```bash
kubectl api-resources | head -n 15
```

```text
NAME                                SHORTNAMES   APIVERSION                        NAMESPACED   KIND
bindings                                         v1                                true         Binding
componentstatuses                   cs           v1                                false        ComponentStatus
configmaps                          cm           v1                                true         ConfigMap
endpoints                           ep           v1                                true         Endpoints
events                              ev           v1                                true         Event
limitranges                         limits       v1                                true         LimitRange
namespaces                          ns           v1                                false        Namespace
nodes                               no           v1                                false        Node
persistentvolumeclaims              pvc          v1                                true         PersistentVolumeClaim
persistentvolumes                   pv           v1                                false        PersistentVolume
pods                                po           v1                                true         Pod
podtemplates                                     v1                                true         PodTemplate
replicationcontrollers              rc           v1                                true         ReplicationController
resourcequotas                      quota        v1                                true         ResourceQuota
```

The `SHORTNAMES` column gives shortcuts: `kubectl get po` is the same as `kubectl get pods`. This repository writes
the full names so that commands are easy to read.

### Is the API server healthy?

```bash
kubectl get --raw '/readyz?verbose' | tail -n 5
```

```text
[+]autoregister-completion ok
[+]poststarthook/apiservice-openapi-controller ok
[+]poststarthook/apiservice-openapiv3-controller ok
[+]shutdown ok
readyz check passed
```

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--what-kubernetes-does).

## Further reading

- [Cluster architecture](https://kubernetes.io/docs/concepts/architecture/), from the official documentation.
- [Kubernetes components](https://kubernetes.io/docs/concepts/overview/components/).
