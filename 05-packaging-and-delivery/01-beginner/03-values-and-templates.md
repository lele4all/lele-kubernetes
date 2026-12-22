# Values and templates

A chart is only useful if each environment can change it without editing it. **Values** are the chart's parameters;
**templates** use them to build the YAML. In this lesson you override values in three ways and read the template
language that uses them.

## Learning objectives

- Override values with `--set` and with a values file, and predict which one wins.
- Read the template functions used in most charts: `include`, `nindent`, `toYaml`, `quote`, and `sha256sum`.
- See which values a release was installed with.

## Explanation

Helm merges values from several places. Later sources win:

1. `values.yaml` in the chart: the defaults.
2. Each `-f <file>` (or `--values`), in the order given.
3. Each `--set key=value`, in the order given.

A values file for an environment only contains what differs from the defaults.
[`examples/values-prod.yaml`](examples/values-prod.yaml) is the production version of lesson 1's copy in 10 lines
instead of 80.

Templates use [Go templates](https://pkg.go.dev/text/template) plus the functions of the Sprig library. The
chart in this level uses these:

| In the template | What it does |
| --- | --- |
| `{{ .Values.replicaCount }}` | Inserts a value. `.Release.Name`, `.Chart.Name`, and `.Chart.AppVersion` work the same way |
| `{{ include "shop-web.labels" . \| nindent 4 }}` | Inserts a named snippet from `_helpers.tpl`, on a new line, indented by 4 spaces |
| `{{ toYaml .Values.resources \| nindent 12 }}` | Turns a whole block of values into YAML, indented to fit |
| `{{ .Chart.AppVersion \| quote }}` | Adds quotes, so `1.30` stays a string and does not become the number `1.3` |
| `{{- ... }}` | Removes the whitespace and newline before the tag, to keep the YAML tidy |
| `checksum/config: {{ include (print $.Template.BasePath "/configmap.yaml") . \| sha256sum }}` | A hash of the rendered ConfigMap, in the Pod template |

The last one solves a problem from topic `04`: a changed ConfigMap does not restart the Pods that use it. With the
hash in the Pod template, a new message changes the template, so the Deployment rolls out new Pods.

## Example

### See the defaults

```bash
helm show values 05-packaging-and-delivery/01-beginner/examples/charts/shop-web
```

```text
# Default values for shop-web. Override them with --set or with -f <file>.

# Number of NGINX Pods.
replicaCount: 1

image:
  repository: nginxinc/nginx-unprivileged
  tag: "1.30-alpine"
  pullPolicy: IfNotPresent

# Text shown on the welcome page.
message: Welcome to the LeLe Shop!

service:
  port: 80

resources:
  requests:
    cpu: 10m
    memory: 16Mi
  limits:
    cpu: 100m
    memory: 64Mi
```

### Override values

`--show-only` renders one template, which keeps the output short:

```bash
helm template lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --set message='Hello from --set' --show-only templates/configmap.yaml
```

```text
---
# Source: shop-web/templates/configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: lele-shop-web
  labels:
    app.kubernetes.io/name: shop-web
    app.kubernetes.io/instance: lele
    app.kubernetes.io/version: "1.30"
    app.kubernetes.io/managed-by: Helm
    helm.sh/chart: shop-web-0.1.0
data:
  index.html: |
    <h1>Hello from --set</h1>
    <p>Served by the lele release.</p>
```

A values file changes several values at once, and `--set` still wins over it:

```bash
helm template lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web -f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --show-only templates/deployment.yaml | grep -E 'replicas:|cpu:|memory:'
helm template lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web -f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --set replicaCount=5 --show-only templates/deployment.yaml | grep 'replicas:'
```

```text
  replicas: 3
              cpu: 200m
              memory: 128Mi
              cpu: 50m
              memory: 32Mi
  replicas: 5
```

Prefer values files: they are reviewed in Git, while `--set` lives only in someone's shell history.

### Which values does a release use?

The `lele` release from lesson 2 was installed without any override:

```bash
helm get values lele
helm get values lele --all
```

```text
USER-SUPPLIED VALUES:
null
COMPUTED VALUES:
image:
  pullPolicy: IfNotPresent
  repository: nginxinc/nginx-unprivileged
  tag: 1.30-alpine
message: Welcome to the LeLe Shop!
replicaCount: 1
resources:
  limits:
    cpu: 100m
    memory: 64Mi
  requests:
    cpu: 10m
    memory: 16Mi
service:
  port: 80
```

`USER-SUPPLIED` shows only your overrides (none, so `null`); `--all` shows the merged result.

### Values are not validated

Nothing stops a value that makes no sense:

```bash
helm template lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --set replicaCount=0 --show-only templates/deployment.yaml | grep 'replicas:'
```

```text
  replicas: 0
```

The chart happily renders a shop with no Pods. Level 02 adds a schema that rejects such values.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--values-and-templates).

## Further reading

- [Values files](https://helm.sh/docs/chart_template_guide/values_files/), from the official documentation.
- [Template function list](https://helm.sh/docs/chart_template_guide/function_list/).
- [Named templates](https://helm.sh/docs/chart_template_guide/named_templates/), `define` and `include`.
