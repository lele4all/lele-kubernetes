# Contexts and kubeconfig

Sooner or later you work with more than one cluster: your local one, a shared test cluster, production. `kubectl`
talks to exactly one of them at a time, chosen by the current **context**. Knowing which one you are pointing at is
the most important safety habit in Kubernetes.

## Learning objectives

- Explain what the kubeconfig file holds: clusters, users, and contexts.
- List, check, and switch contexts, and run one command against another cluster with `--context`.
- Set a default namespace for a context, and protect your kubeconfig file.

## Explanation

`kubectl` reads its configuration from `~/.kube/config`, the **kubeconfig** file (or from the files listed in the
`KUBECONFIG` environment variable). It holds three lists:

| Entry | Holds | Example |
| --- | --- | --- |
| `clusters` | The API server address and its certificate authority | `kind-lele` at `https://127.0.0.1:38497` |
| `users` | Credentials: a client certificate, a token, or a command that gets one | `kind-lele` |
| `contexts` | A name for a **cluster + user + default namespace** combination | `kind-lele` |

`current-context` names the context every command uses. Kind writes all three entries when it creates a cluster,
names them `kind-<cluster name>`, and switches the current context to the new cluster.

> **Your kubeconfig is a key.** It contains credentials that give full control of your clusters. Never commit it to
> Git, never paste it into a chat or an issue, and keep its permissions at `600` (only you can read it).

## Example

Create a second cluster from the same definition with another name. Close other heavy applications first: two clusters
need about twice the memory.

```bash
kind create cluster --config kind/single-node.yaml --name lele-2
kubectl wait --for=condition=Ready nodes --all --timeout=120s --context kind-lele-2
kind get clusters
```

```text
...
Set kubectl context to "kind-lele-2"
...
node/lele-2-control-plane condition met
lele
lele-2
```

### Which cluster am I using?

```bash
kubectl config get-contexts
kubectl config current-context
```

```text
CURRENT   NAME          CLUSTER       AUTHINFO      NAMESPACE
          kind-lele     kind-lele     kind-lele
*         kind-lele-2   kind-lele-2   kind-lele-2
kind-lele-2
```

The `*` marks the current context. Creating `lele-2` silently moved you to it: a command you meant for `lele` would now
run against `lele-2`. On real clusters, this is how people delete things in the wrong environment.

### Switch, or target one command

```bash
kubectl config use-context kind-lele
kubectl get nodes
```

```text
Switched to context "kind-lele".
NAME                 STATUS   ROLES           AGE     VERSION
lele-control-plane   Ready    control-plane   3m22s   v1.37.0
```

`--context` runs a single command against another cluster without switching, which is safer in scripts:

```bash
kubectl get nodes --context kind-lele-2
```

```text
NAME                   STATUS   ROLES           AGE   VERSION
lele-2-control-plane   Ready    control-plane   21s   v1.37.0
```

### A default namespace per context

Typing `-n kube-system` every time gets old. Set it on the context instead:

```bash
kubectl config set-context --current --namespace=kube-system
kubectl get pods | head -n 3
```

```text
Context "kind-lele" modified.
NAME                                         READY   STATUS    RESTARTS   AGE
coredns-559f6c778d-gr27q                     1/1     Running   0          3m13s
coredns-559f6c778d-pmtq9                     1/1     Running   0          3m13s
```

Set it back, or you will look for your own Pods in the wrong place later:

```bash
kubectl config set-context --current --namespace=default
```

```text
Context "kind-lele" modified.
```

### Look at the configuration

`view --minify` shows only the current context, with secrets hidden:

```bash
kubectl config view --minify
```

```text
apiVersion: v1
clusters:
- cluster:
    certificate-authority-data: DATA+OMITTED
    server: https://127.0.0.1:38497
  name: kind-lele
contexts:
- context:
    cluster: kind-lele
    namespace: default
    user: kind-lele
  name: kind-lele
current-context: kind-lele
kind: Config
users:
- name: kind-lele
  user:
    client-certificate-data: DATA+OMITTED
    client-key-data: DATA+OMITTED
```

```bash
ls -l ~/.kube/config
```

```text
-rw------- 1 runner runner 11115 Dec 20 21:09 /home/runner/.kube/config
```

`-rw-------` is mode `600`: only the owner can read and write it.

### Clean up

Deleting a Kind cluster also removes its entries from your kubeconfig:

```bash
kind delete cluster --name lele-2
kubectl config get-contexts
```

```text
Deleting cluster "lele-2" ...
Deleted nodes: ["lele-2-control-plane"]
CURRENT   NAME        CLUSTER     AUTHINFO    NAMESPACE
*         kind-lele   kind-lele   kind-lele   default
```

> **Habit:** before any command that changes or deletes something on a shared cluster, run
> `kubectl config current-context`. Many people also show the current context in their shell prompt.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--contexts-and-kubeconfig).

## Further reading

- [Organizing cluster access using kubeconfig files](https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/).
- [`kubectl config` reference](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_config/).
