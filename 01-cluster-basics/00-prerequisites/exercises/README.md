# Exercises — 00 Prerequisites

One exercise per lesson. Try each one before you open the solution.

## Exercise 1 — What you need from lele-docker

Lesson: [What you need from lele-docker](../01-what-you-need-from-lele-docker.md)

1. Run `nginx:1.30-alpine` in the background, named `check`, on host port 8080. Open `http://localhost:8080`.
2. Print the nginx version from inside the running container, then remove the container.
3. In one sentence each: what is the difference between an image and a container, and what does Kubernetes add
   on top of running containers with Docker?

<details>
<summary>Solution</summary>

```bash
docker run -d --name check -p 8080:80 nginx:1.30-alpine
curl -I http://localhost:8080        # HTTP/1.1 200 OK
docker exec check nginx -v           # nginx version: nginx/1.30.9
docker rm -f check
```

Question 3: an image is a read-only template; a container is a running instance of it with its own writable layer.
Kubernetes runs containers across many machines and keeps them in the state you describe: it places them, restarts
or replaces them when they fail, and connects them.

If any step was hard, revisit the matching `lele-docker` lesson from the table in lesson 1 before you go on.

</details>

## Exercise 2 — YAML for Kubernetes

Lesson: [YAML for Kubernetes](../02-yaml-for-kubernetes.md)

Read this manifest without running it:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: catalog-settings
  labels:
    app: catalog
data:
  PAGE_SIZE: 50
  greeting: >
    Hello
    and welcome
  banner.txt: |
    LeLe Shop
    Catalog
```

1. What are `apiVersion`, `kind`, and `metadata.name` here?
2. One value will be rejected by the API server. Which one, and how do you fix it?
3. What is the exact text stored in `greeting`, and in `banner.txt`?
4. Add a second ConfigMap named `catalog-flags` to the same file, with one key `NEW_SEARCH` set to `false`.

<details>
<summary>Solution</summary>

1. `v1`, `ConfigMap`, and `catalog-settings`.
2. `PAGE_SIZE: 50` is a number, but ConfigMap values must be strings. Write `PAGE_SIZE: "50"`.
3. `greeting` is `Hello and welcome` followed by one line break: `>` folds lines into one. `banner.txt` is two lines,
   `LeLe Shop` and `Catalog`, each followed by a line break: `|` keeps them.
4. Add a document separator and the new object. `false` must be quoted for the same reason as `50`:

```yaml
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: catalog-flags
data:
  NEW_SEARCH: "false"
```

You can check your file once you have a cluster (lesson 3) with `kubectl apply --dry-run=server -f <file>`.

</details>

## Exercise 3 — Install kubectl and Kind

Lesson: [Install `kubectl` and Kind, and create your first cluster](../03-install-kubectl-and-kind.md)

1. Print the client versions of `kubectl` and Kind. Do they match the versions in the lesson?
2. Create the cluster from `kind/single-node.yaml`, wait for the node, and print the server version.
3. Find the Docker container that is your cluster node. What is its image?
4. Validate your file from exercise 2 with a server dry run.
5. Delete the cluster, and check with `kind get clusters` that it is gone. Create it again for the next level.

<details>
<summary>Solution</summary>

```bash
kubectl version --client        # Client Version: v1.37.4
kind version                    # kind v0.33.0 ...

kind create cluster --config kind/single-node.yaml
kubectl wait --for=condition=Ready nodes --all --timeout=120s
kubectl version                 # ... Server Version: v1.37.0

docker ps --format "table {{.Names}}\t{{.Image}}"    # lele-control-plane   kindest/node:v1.37.0

kubectl apply --dry-run=server -f catalog-settings.yaml
```

The dry run prints `configmap/catalog-settings created (server dry run)` and the same for `catalog-flags`. If it prints
`cannot unmarshal number`, a value is still unquoted.

```bash
kind delete cluster --name lele
kind get clusters               # No kind clusters found.
kind create cluster --config kind/single-node.yaml
```

</details>

## Exercise 4 — Optional: Minikube

Lesson: [Optional: the same cluster with Minikube](../04-optional-minikube.md)

Only if you installed Minikube: start a cluster, switch `kubectl` between it and your Kind cluster, and delete the
Minikube cluster.

<details>
<summary>Solution</summary>

```bash
minikube start --driver=docker --kubernetes-version=v1.37.0
kubectl config current-context          # minikube
kubectl config use-context kind-lele    # back to Kind
kubectl get nodes                       # lele-control-plane
minikube delete
```

Contexts are explained in level 02. For now, remember that `kubectl` talks to one cluster at a time.

</details>
