# YAML for Kubernetes

Everything you create in Kubernetes is described in a YAML file called a **manifest**. You already know the YAML
basics from `lele-docker`. This lesson adds what is specific to Kubernetes: the four fields every manifest has,
multi-line strings, and several objects in one file.

## Learning objectives

- Name the four top-level fields of every Kubernetes manifest and what each one is for.
- Read nested maps and lists in a manifest and say which level each line belongs to.
- Write multi-line strings with `|` and `>`, and put several objects in one file with `---`.

**Self-check:** if you can explain what `apiVersion`, `kind`, `metadata`, and `spec` are for, and what `---` does in a
YAML file, skip to the [next lesson](03-install-kubectl-and-kind.md).

## Explanation

### The four fields of every manifest

```yaml
apiVersion: v1          # Which version of the Kubernetes API defines this object
kind: Pod               # What type of object it is
metadata:               # Who it is: name, namespace, labels, annotations
  name: web
  labels:
    app: web
spec:                   # What you want: the desired state
  containers:
    - name: nginx
      image: nginxinc/nginx-unprivileged:1.30-alpine
```

| Field | Meaning |
| --- | --- |
| `apiVersion` | The API group and version, such as `v1` for core objects or `apps/v1` for Deployments |
| `kind` | The object type: `Pod`, `Namespace`, `ConfigMap`, `Deployment`, and so on |
| `metadata` | Identity: `name` is required; `labels` and `annotations` are optional |
| `spec` | The **desired state**. Some objects, such as ConfigMaps, use `data` instead |

When the object exists in the cluster, Kubernetes adds a fifth field, `status`: the **actual state**. You never write
`status`; the cluster does.

### Maps and lists, nested

A manifest is maps inside maps, with lists where there can be more than one of something:

```yaml
spec:                    # map
  containers:            # list: a Pod can have several containers
    - name: nginx        # first item of the list, itself a map
      image: nginxinc/nginx-unprivileged:1.30-alpine
      ports:             # list inside the item
        - containerPort: 8080
    - name: writer       # second item of the list
      image: alpine:3.25
      command: ["sh", "-c", "sleep 3600"]   # a list in flow style, on one line
```

Read a manifest by its indentation: `image` belongs to the container that starts with `- name: nginx`, because it is
indented under it. Two spaces per level, never tabs.

### Strings that look like other types

Some fields, such as the values of a ConfigMap, must be strings. YAML reads `20` as a number and `true` as a boolean,
so quote them: `PAGE_SIZE: "20"`. The API server rejects a number where it expects a string. You will see that error
at the end of the [next lesson](03-install-kubectl-and-kind.md#7-check-a-manifest-against-your-cluster).

### Multi-line strings

| Style | Keeps line breaks | Use it for |
| --- | --- | --- |
| `\|` (literal) | Yes | Scripts, configuration files, text where lines matter |
| `>` (folded) | No: lines are joined with spaces | Long descriptions |

### Several objects in one file

`---` on its own line starts a new YAML document. Kubernetes tools treat each document as a separate object, so one
file can hold everything that belongs together, such as a Namespace and the objects inside it.

## Example

[`examples/shop-settings.yaml`](examples/shop-settings.yaml) holds two ConfigMaps, objects that store configuration
as text. Read it and find each idea from this lesson:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: shop-settings
  labels:
    app: shop
    env: dev
data:
  SHOP_NAME: LeLe Shop
  # Values in a ConfigMap are strings: quote numbers and booleans.
  PAGE_SIZE: "20"
  SHOW_PRICES: "true"
  # A literal block (|) keeps every line break.
  welcome.txt: |
    Welcome to the LeLe Shop.
    Prices include taxes.
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: shop-feature-flags
data:
  # A folded block (>) joins lines with spaces.
  description: >
    Feature flags for the LeLe Shop.
    One flag per key.
  NEW_CHECKOUT: "false"
```

- Two documents, separated by `---`, so two objects.
- `metadata.labels` is a map inside a map.
- `welcome.txt` is stored as two lines; `description` as one line.

You will send this file to your cluster in the next lesson. ConfigMaps themselves are covered in
`04-configuration-and-storage`.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--yaml-for-kubernetes).

## Further reading

- [Objects in Kubernetes](https://kubernetes.io/docs/concepts/overview/working-with-objects/), from the official documentation.
- [YAML for Compose files](https://github.com/lele4all/lele-docker/blob/main/04-docker-compose/00-prerequisites/02-yaml-basics.md), the `lele-docker` lesson this one builds on.
