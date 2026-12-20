# Optional: the same cluster with Minikube

[Minikube](https://minikube.sigs.k8s.io/) is another popular local Kubernetes. Use this lesson only if you already
use Minikube or Kind does not work on your machine. LeLe supports Minikube on a **best-effort** basis: the lessons are
tested on Kind, and differences, for example in storage or load balancers, are fixed through issues
([ADR-0003](../../docs/adr/0003-supported-learner-environments.md)).

## Learning objectives

- Install Minikube at a pinned version and verify its checksum.
- Start a Kubernetes 1.37 cluster with the Docker driver, check it, stop it, and delete it.
- Know what to change in later lessons when you use Minikube instead of Kind.

**Self-check:** if you are happy with Kind from the [previous lesson](03-install-kubectl-and-kind.md), skip this
lesson and go to level [01 — Beginner](../01-beginner/README.md).

## Explanation

| | Kind | Minikube |
| --- | --- | --- |
| Nodes run as | Docker containers | Docker containers (Docker driver), or virtual machines with other drivers |
| Cluster definition | A YAML file in [`kind/`](../../kind/README.md) | Command-line flags |
| `kubectl` context name | `kind-lele` | `minikube` |
| Extras | Minimal on purpose | Add-ons such as a dashboard and an ingress controller |
| Status in LeLe | Supported and tested in CI | Best effort |

## Example

Commands were run with Minikube 1.39.0 on Linux.

### Install

```bash
curl -LO "https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-linux-amd64"
curl -LO "https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-linux-amd64.sha256"
echo "$(cat minikube-linux-amd64.sha256)  minikube-linux-amd64" | sha256sum --check
```

```text
minikube-linux-amd64: OK
```

```bash
sudo install minikube-linux-amd64 /usr/local/bin/minikube
minikube version
```

```text
minikube version: v1.39.0
```

### Start a cluster

Pin the Kubernetes version so it matches the lessons, and give the node enough memory:

```bash
minikube start --driver=docker --kubernetes-version=v1.37.0 --memory=4096 --cpus=2
```

```text
* minikube v1.39.0 on Ubuntu 26.04
* Using the docker driver based on user configuration
* Starting "minikube" primary control-plane node in "minikube" cluster
* Pulling base image v0.0.51 ...
* Downloading Kubernetes v1.37.0 preload ...
* Configuring CNI (Container Networking Interface) ...
* Verifying Kubernetes components...
  - Using image gcr.io/k8s-minikube/storage-provisioner:v5
* Enabled addons: storage-provisioner, default-storageclass
* Done! kubectl is now configured to use "minikube" cluster and "default" namespace by default
```

```bash
kubectl wait --for=condition=Ready nodes --all --timeout=120s
kubectl config current-context
kubectl get nodes
```

```text
node/minikube condition met
minikube
NAME       STATUS   ROLES           AGE   VERSION
minikube   Ready    control-plane   21s   v1.37.0
```

```bash
minikube status
```

```text
minikube
type: Control Plane
host: Running
kubelet: Running
apiserver: Running
kubeconfig: Configured
```

### Stop and delete

`stop` keeps the cluster for later; `delete` removes it completely:

```bash
minikube stop
minikube delete
```

```text
* Stopping node "minikube"  ...
* Powering off "minikube" via SSH ...
* 1 node stopped.
* Deleting "minikube" in docker ...
* Deleting container "minikube" ...
* Removing /home/runner/.minikube/machines/minikube ...
* Removed all traces of the "minikube" cluster.
```

### Using Minikube in later lessons

- Where a lesson runs `kind create cluster --config kind/single-node.yaml`, run the `minikube start` command above.
- Where a lesson names the node `lele-control-plane`, your node is called `minikube`.
- Lessons that use a `kind` command, such as the optional multi-node exercises, are written for Kind only. Check the
  [Minikube documentation](https://minikube.sigs.k8s.io/docs/) for the equivalent, or use Kind for those lessons.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--optional-minikube).

## Further reading

- [Minikube start guide](https://minikube.sigs.k8s.io/docs/start/).
