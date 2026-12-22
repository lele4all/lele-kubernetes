# Install Helm 4

Helm is the package manager of Kubernetes: it installs a whole application, with all its objects, as one **release**
that you can upgrade and roll back. Helm 4, released in November 2025, replaced Helm 3, which gets its last
security fixes in February 2027. This repository uses Helm 4.3.3.

## Learning objectives

- Install a pinned version of Helm and verify its checksum.
- Know where Helm keeps its own files on your computer.

## Explanation

Helm is one binary. It talks to the cluster through the same kubeconfig file and current context as `kubectl`, so it
needs no server component in the cluster: Helm 2's Tiller is long gone. What Helm installs, and the history of each
release, is stored in the cluster as Secrets.

Kustomize, the other tool of this topic, needs no installation: it is built into `kubectl` (`kubectl kustomize` and
`kubectl apply -k`). `kubectl version --client` shows its version: Kustomize 5.8.1 with `kubectl` 1.37.4.

## Example

On Linux or in WSL2, download the archive and its checksum, check them, and install the binary. On an ARM machine,
replace `amd64` with `arm64`.

```bash
which helm
curl -fsSLO https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz
curl -fsSLO https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz.sha256sum
cat helm-v4.3.3-linux-amd64.tar.gz.sha256sum
sha256sum --check helm-v4.3.3-linux-amd64.tar.gz.sha256sum
```

```text
6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656  helm-v4.3.3-linux-amd64.tar.gz
helm-v4.3.3-linux-amd64.tar.gz: OK
```

`which helm` printed nothing: Helm was not installed yet. If it prints a path on your computer, check the version
with `helm version` before you replace it.

```bash
tar -xzf helm-v4.3.3-linux-amd64.tar.gz
sudo install -m 0755 linux-amd64/helm /usr/local/bin/helm
rm -rf linux-amd64 helm-v4.3.3-linux-amd64.tar.gz helm-v4.3.3-linux-amd64.tar.gz.sha256sum
helm version
helm version --short
```

```text
version.BuildInfo{Version:"v4.3.3", GitCommit:"cd79a8946f4c14b5c153fe988f14d0b2fe32f11c", GitTreeState:"clean", GoVersion:"go1.27.4", KubeClientVersion:"v1.37"}
v4.3.3+gcd79a89
```

`KubeClientVersion: v1.37` is the Kubernetes client library built into Helm; it matches the cluster version used in
this repository.

On macOS, `brew install helm` installs the latest Helm 4, which is fine for these lessons. Avoid `curl | bash`
installation scripts: they run code you have not read, with your permissions.

Helm keeps its cache, configuration, and data (such as chart repositories and plugins) in your home folder:

```bash
helm env | grep -E "HELM_(CACHE|CONFIG|DATA)_HOME"
```

```text
HELM_CACHE_HOME="/home/runner/.cache/helm"
HELM_CONFIG_HOME="/home/runner/.config/helm"
HELM_DATA_HOME="/home/runner/.local/share/helm"
```

The paths show the home folder of the machine where this lesson was recorded; yours will show your own.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--install-helm-4).

## Further reading

- [Installing Helm](https://helm.sh/docs/intro/install/), from the official documentation.
- [Helm 4 released](https://helm.sh/blog/helm-4-released), what changed from Helm 3.
