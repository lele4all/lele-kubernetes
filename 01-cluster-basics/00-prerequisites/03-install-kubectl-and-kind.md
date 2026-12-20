# Install kubectl and Kind, and create your first cluster

A real Kubernetes cluster runs on several machines. [Kind](https://kind.sigs.k8s.io/) ("Kubernetes in Docker")
runs each cluster node as a Docker container instead, so a complete cluster fits on your computer, starts in about
a minute, and costs nothing. `kubectl` is the command-line tool you use to talk to any cluster, local or in the cloud.

## Learning objectives

- Check that your Docker host can run current Kubernetes versions (cgroup v2).
- Install `kubectl` and Kind at the versions this repository uses, and verify their checksums.
- Create a cluster from [`kind/single-node.yaml`](../../kind/single-node.yaml), check it, and delete it.

**Self-check:** if `kubectl version` prints a client and a server version of 1.37 and `kubectl get nodes` shows
`lele-control-plane` as `Ready`, skip to the [next lesson](04-optional-minikube.md) or to level
[01 — Beginner](../01-beginner/README.md).

## Explanation

| Tool | Version | What it does |
| --- | --- | --- |
| `kubectl` | 1.37.4 | Sends your commands and manifests to a cluster's API server |
| Kind | 0.33.0 | Creates and deletes clusters whose nodes are Docker containers |
| Kubernetes | 1.37.0 | The cluster itself, inside the `kindest/node` image pinned in [`kind/`](../../kind/README.md) |

`kubectl` works best within one minor version of the cluster, so this repository pins both to 1.37
([ADR-0005](../../docs/adr/0005-kubernetes-ci-checks-and-version-policy.md)).

### cgroup v2

Linux **cgroups** limit the CPU and memory of processes. You met them in `lele-docker` as `--memory` and `--cpus`.
Kubernetes 1.35 and later refuse to start on the old cgroup v1, so your Docker host must use cgroup v2. Current
Linux distributions, WSL2, and Docker Desktop do.

## Example

All commands run in your Linux or WSL2 terminal. On macOS, see the note at the end of this section.

### 1. Check Docker

```bash
docker info --format '{{.CgroupVersion}}'
```

```text
2
```

If you see `1`, update WSL2 (`wsl --update` in PowerShell) or your Linux distribution, or switch Docker Desktop to
its default settings. Kind will fail on cgroup v1 with Kubernetes 1.37.

### 2. Install `kubectl`

Download the binary and its checksum, check that they match, and install it:

```bash
curl -LO "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
curl -LO "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl.sha256"
echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
```

```text
kubectl: OK
```

```bash
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client
```

```text
Client Version: v1.37.4
Kustomize Version: v5.8.1
```

Never skip the checksum: it proves that the file you run is the file the Kubernetes project published.
On an ARM machine, replace `amd64` with `arm64` in both URLs.

### 3. Install Kind

```bash
curl -Lo kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -Lo kind.sha256sum "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64.sha256sum"
cat kind.sha256sum
```

```text
aee6151561422756b764a4ae28e7f44cda5af5a9eead3cc9985112b1de8d8e0d  kind-linux-amd64
```

The checksum file names the original file, so check it against the name you saved:

```bash
echo "$(cut -d " " -f 1 kind.sha256sum)  kind" | sha256sum --check
```

```text
kind: OK
```

```bash
sudo install -o root -g root -m 0755 kind /usr/local/bin/kind
kind version
```

```text
kind v0.33.0 go1.26.7 linux/amd64
```

You can now delete the downloaded files: `rm kubectl kubectl.sha256 kind kind.sha256sum`.

> **macOS (best effort):** install with [Homebrew](https://brew.sh/), `brew install kubectl kind`, and check that
> `kubectl version --client` and `kind version` print 1.37 and 0.33. Homebrew may install newer versions: they
> usually work, but the examples were run with the versions above.

### 4. Get this repository

The cluster definitions live in this repository. Clone it and run every command from its root folder:

```bash
git clone https://github.com/lele4all/lele-kubernetes.git
cd lele-kubernetes
```

### 5. Create the cluster

```bash
kind create cluster --config kind/single-node.yaml
```

```text
Creating cluster "lele" ...
 ✓ Ensuring node image (kindest/node:v1.37.0) 🖼
 ✓ Preparing nodes 📦
 ✓ Writing configuration 📜
 ✓ Starting control-plane 🕹️
 ✓ Installing CNI 🔌
 ✓ Installing StorageClass 💾
Set kubectl context to "kind-lele"
You can now use your cluster with:

kubectl cluster-info --context kind-lele

Thanks for using kind! 😊
```

The first run downloads the node image, about 400 MB, so it takes a few minutes. Kind also configures `kubectl` to
talk to the new cluster (`Set kubectl context`).

### 6. Check the cluster

```bash
kubectl cluster-info
```

```text
Kubernetes control plane is running at https://127.0.0.1:38821
CoreDNS is running at https://127.0.0.1:38821/api/v1/namespaces/kube-system/services/kube-dns:dns/proxy
```

Right after creation the node may still be starting:

```bash
kubectl get nodes
```

```text
NAME                 STATUS     ROLES           AGE   VERSION
lele-control-plane   NotReady   control-plane   4s    v1.37.0
```

Wait until it is ready instead of guessing:

```bash
kubectl wait --for=condition=Ready nodes --all --timeout=120s
kubectl get nodes
```

```text
node/lele-control-plane condition met
NAME                 STATUS   ROLES           AGE   VERSION
lele-control-plane   Ready    control-plane   21s   v1.37.0
```

Your whole cluster is one Docker container:

```bash
docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
```

```text
NAMES                IMAGE                  STATUS
lele-control-plane   kindest/node:v1.37.0   Up 9 seconds
```

### 7. Check a manifest against your cluster

`--dry-run=server` sends a manifest to the API server, which validates it completely but stores nothing. Try the file
from the [previous lesson](02-yaml-for-kubernetes.md):

```bash
kubectl apply --dry-run=server -f 01-cluster-basics/00-prerequisites/examples/shop-settings.yaml
```

```text
configmap/shop-settings created (server dry run)
configmap/shop-feature-flags created (server dry run)
```

Now two broken files. Create the first one, with a line indented by one space too many:

```bash
cat > /tmp/bad.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: bad-indentation
data:
  SHOP_NAME: LeLe Shop
   PAGE_SIZE: "20"
EOF
kubectl apply --dry-run=server -f /tmp/bad.yaml
```

```text
error: error parsing /tmp/bad.yaml: error converting YAML to JSON: yaml: line 7: mapping values are not allowed in this context
```

`kubectl` could not even read the file: a YAML error. The second file is valid YAML, but `20` is a number where the
API expects a string:

```bash
cat > /tmp/number.yaml <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: unquoted-number
data:
  PAGE_SIZE: 20
EOF
kubectl apply --dry-run=server -f /tmp/number.yaml
```

```text
Error from server (BadRequest): error when creating "/tmp/number.yaml": ConfigMap in version "v1" cannot be handled as a ConfigMap: json: cannot unmarshal number into Go struct field ConfigMap.data of type string
```

This time the **server** rejected it (`Error from server`). Learn to tell the two apart: the first is your file's
syntax, the second is your file's content.

### 8. Delete and recreate

A local cluster is disposable. Delete it whenever you want a clean start or need the memory back:

```bash
kind delete cluster --name lele
```

```text
Deleting cluster "lele" ...
Deleted nodes: ["lele-control-plane"]
```

Create it again before the next level: `kind create cluster --config kind/single-node.yaml`. The node image is
already downloaded, so it now takes less than a minute.

> **When you are not using it:** the cluster keeps running, and using memory, until you delete it or stop Docker.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--install-kubectl-and-kind).

## Further reading

- [Install and set up kubectl on Linux](https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/).
- [Kind quick start](https://kind.sigs.k8s.io/docs/user/quick-start/).
