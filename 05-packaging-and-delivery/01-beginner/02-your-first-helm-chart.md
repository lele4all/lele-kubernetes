# Your first Helm chart

A Helm **chart** is a folder with a description of the package, default settings, and templates that produce
Kubernetes YAML. In this lesson you read a small chart for the LeLe Shop welcome page, render it, and install it.

## Learning objectives

- Name the files of a chart and what each one does.
- Render a chart with `helm template` before installing it.
- Install a chart as a release and find the objects it created.

## Explanation

`helm create` generates a starter chart with many features. Look at it once, then delete it:

```bash
helm create demo
find demo -type f | sort
rm -rf demo
```

```text
Creating demo
demo/.helmignore
demo/Chart.yaml
demo/templates/NOTES.txt
demo/templates/_helpers.tpl
demo/templates/deployment.yaml
demo/templates/hpa.yaml
demo/templates/httproute.yaml
demo/templates/ingress.yaml
demo/templates/service.yaml
demo/templates/serviceaccount.yaml
demo/templates/tests/test-connection.yaml
demo/values.yaml
```

The starter is a good reference, but too big to learn from. This level uses a smaller chart,
[`examples/charts/shop-web`](examples/charts/shop-web/), with the same objects as the plain YAML of lesson 1:

| File | Purpose |
| --- | --- |
| [`Chart.yaml`](examples/charts/shop-web/Chart.yaml) | Name, description, chart `version`, and `appVersion` |
| [`values.yaml`](examples/charts/shop-web/values.yaml) | Default values: replicas, image, message, port, resources |
| [`templates/_helpers.tpl`](examples/charts/shop-web/templates/_helpers.tpl) | Named snippets reused by the templates: the object name and the labels |
| [`templates/configmap.yaml`](examples/charts/shop-web/templates/configmap.yaml) | The page, built from the `message` value |
| [`templates/deployment.yaml`](examples/charts/shop-web/templates/deployment.yaml) | NGINX, with the security context and probes from earlier topics |
| [`templates/service.yaml`](examples/charts/shop-web/templates/service.yaml) | The Service in front of the Pods |
| [`templates/NOTES.txt`](examples/charts/shop-web/templates/NOTES.txt) | Text printed after install and upgrade |
| [`.helmignore`](examples/charts/shop-web/.helmignore) | Files left out when the chart is packaged |

Two versions live in `Chart.yaml`. `version` is the version of the **chart** and must change whenever the chart
changes. `appVersion` is the version of the **application** it deploys, here NGINX 1.30, and is only informative.

Every object is named `<release>-shop-web`, so the same chart can be installed several times in one namespace. The
labels follow the [recommended labels](https://kubernetes.io/docs/concepts/overview/working-with-objects/common-labels/):
`app.kubernetes.io/instance` holds the release name, which keeps the Services of two releases apart.

## Example

### Lint and render

`helm lint` checks the chart's structure and that its templates render. `helm template` renders the YAML locally,
without touching the cluster: use it to see exactly what Helm will send.

```bash
helm lint 05-packaging-and-delivery/01-beginner/examples/charts/shop-web
helm template lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --show-only templates/service.yaml
```

```text
==> Linting 05-packaging-and-delivery/01-beginner/examples/charts/shop-web
[INFO] Chart.yaml: icon is recommended

1 chart(s) linted, 0 chart(s) failed
---
# Source: shop-web/templates/service.yaml
apiVersion: v1
kind: Service
metadata:
  name: lele-shop-web
  labels:
    app.kubernetes.io/name: shop-web
    app.kubernetes.io/instance: lele
    app.kubernetes.io/version: "1.30"
    app.kubernetes.io/managed-by: Helm
    helm.sh/chart: shop-web-0.1.0
spec:
  selector:
    app.kubernetes.io/name: shop-web
    app.kubernetes.io/instance: lele
  ports:
    - name: http
      port: 80
      targetPort: http
```

`lele` is the release name. Compare the rendered Service with
[its template](examples/charts/shop-web/templates/service.yaml): every `{{ ... }}` was replaced by a value.

### Install

```bash
helm install lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web
```

```text
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:08:30 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE: None
NOTES:
shop-web is installed as release lele with 1 replica(s).

Open the page:
  kubectl port-forward service/lele-shop-web 8080:80
  curl http://localhost:8080
```

Helm sent the objects and returned at once: without `--wait`, `deployed` means "accepted by the API server", not
"running". Wait for the rollout and look at the release:

```bash
kubectl rollout status deployment/lele-shop-web --timeout=120s
helm list
kubectl get deployments,services,configmaps -l app.kubernetes.io/instance=lele
```

```text
Waiting for deployment "lele-shop-web" rollout to finish: 0 of 1 updated replicas are available...
deployment "lele-shop-web" successfully rolled out
NAME    NAMESPACE    REVISION    UPDATED                                    STATUS      CHART             APP VERSION
lele    default      1           2026-12-22 09:08:30.341014719 +0000 UTC    deployed    shop-web-0.1.0    1.30
NAME                            READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/lele-shop-web   1/1     1            1           2s

NAME                    TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
service/lele-shop-web   ClusterIP   10.96.200.255   <none>        80/TCP    2s

NAME                      DATA   AGE
configmap/lele-shop-web   1      2s
```

`helm list` separates its columns with tabs; they are shown as spaces here. Follow the notes to open the page, in a
second terminal for the port-forward:

```bash
kubectl port-forward service/lele-shop-web 8080:80
```

```bash
curl -s http://localhost:8080
```

```text
<h1>Welcome to the LeLe Shop!</h1>
<p>Served by the lele release.</p>
```

Stop the port-forward with `Ctrl+C`. `helm status` shows the release and its objects again at any time:

```bash
helm status lele
```

```text
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:08:30 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
RESOURCES:
==> v1/ConfigMap
NAME            DATA   AGE
lele-shop-web   1      5s

==> v1/Service
NAME            TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
lele-shop-web   ClusterIP   10.96.200.255   <none>        80/TCP    5s

==> v1/Deployment
NAME            READY   UP-TO-DATE   AVAILABLE   AGE
lele-shop-web   1/1     1            1           5s

==> v1/Pod(related)
NAME                            READY   STATUS    RESTARTS   AGE
lele-shop-web-bb7bb67fb-5btqj   1/1     Running   0          5s


TEST SUITE: None
NOTES:
shop-web is installed as release lele with 1 replica(s).

Open the page:
  kubectl port-forward service/lele-shop-web 8080:80
  curl http://localhost:8080
```

Keep the release: lessons 3 and 4 use it.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--your-first-helm-chart).

## Further reading

- [Charts](https://helm.sh/docs/topics/charts/), the chart format, from the official documentation.
- [Getting started with chart templates](https://helm.sh/docs/chart_template_guide/getting_started/).
