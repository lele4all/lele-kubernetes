# Why package manifests

Until now, every lesson applied YAML files by hand. That works for one environment. With two, such as `dev` and
`prod`, the usual first step is to copy the files and change a few lines, and that is where the trouble starts.

## Learning objectives

- Name the problems of copying manifests for each environment.
- Explain what a package manager such as Helm adds on top of `kubectl apply`.

## Explanation

[`examples/plain/shop-web-dev.yaml`](examples/plain/shop-web-dev.yaml) runs the LeLe Shop welcome page: a ConfigMap
with the page, a Service, and an NGINX Deployment that mounts the page. A teammate copied it to
[`examples/plain/shop-web-prod.yaml`](examples/plain/shop-web-prod.yaml) for production and changed a few lines.

Copies cause four kinds of problems:

| Problem | What happens |
| --- | --- |
| Drift | A fix made in one copy is forgotten in the other. After a few months nobody knows which differences are on purpose. |
| Hidden differences | The interesting part (3 replicas, more memory) is buried in 80 lines that are the same. |
| Name clashes | Both copies use the same names. Applied to one namespace, the second overwrites the first. |
| No history | `kubectl apply` does not know which files belong together, which version is running, or how to go back. |

Two tools solve this in different ways, and this topic teaches both:

- **Helm** treats the application as a **package** (a *chart*) of templates with parameters (*values*). Installing
  a chart creates a **release**, with a revision history you can roll back.
- **Kustomize** keeps plain YAML and applies **patches** per environment on top of a shared base. It is built into
  `kubectl`. Level 02 covers it.

## Example

Compare the two copies:

```bash
diff 05-packaging-and-delivery/01-beginner/examples/plain/shop-web-dev.yaml 05-packaging-and-delivery/01-beginner/examples/plain/shop-web-prod.yaml
```

```text
1c1
< # The LeLe Shop page for the dev environment, written by hand (lesson 01-1).
---
> # The same page for production: a copy of shop-web-dev.yaml with a few values changed (lesson 01-1).
11c11
<     <h1>Welcome to the LeLe Shop!</h1>
---
>     <h1>Welcome to the LeLe Shop! Free shipping this week.</h1>
37c37
<   replicas: 1
---
>   replicas: 3
65,66c65,66
<               cpu: 100m
<               memory: 64Mi
---
>               cpu: 200m
>               memory: 128Mi
68,69c68,69
<               cpu: 10m
<               memory: 16Mi
---
>               cpu: 50m
>               memory: 32Mi
```

Five values differ in about 80 lines. Now apply the dev copy, then the prod copy, to the same namespace:

```bash
kubectl apply -f 05-packaging-and-delivery/01-beginner/examples/plain/shop-web-dev.yaml
kubectl rollout status deployment/shop-web --timeout=120s
kubectl get deployments,services,configmaps -l app.kubernetes.io/name=shop-web
```

```text
configmap/shop-web created
service/shop-web created
deployment.apps/shop-web created
Waiting for deployment "shop-web" rollout to finish: 0 out of 1 new replicas have been updated...
Waiting for deployment "shop-web" rollout to finish: 0 of 1 updated replicas are available...
deployment "shop-web" successfully rolled out
NAME                       READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/shop-web   1/1     1            1           3s

NAME               TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
service/shop-web   ClusterIP   10.96.218.175   <none>        80/TCP    3s

NAME                 DATA   AGE
configmap/shop-web   1      3s
```

```bash
kubectl apply -f 05-packaging-and-delivery/01-beginner/examples/plain/shop-web-prod.yaml
kubectl rollout status deployment/shop-web --timeout=120s
kubectl get deployment shop-web
```

```text
configmap/shop-web configured
service/shop-web unchanged
deployment.apps/shop-web configured
deployment "shop-web" successfully rolled out
NAME       READY   UP-TO-DATE   AVAILABLE   AGE
shop-web   3/3     3            3           19s
```

The progress lines of `rollout status` are left out. Look at `configured`, not `created`: the prod copy **replaced** the dev objects, because they have the same names. There is
still only one `shop-web`, now with 3 replicas, and nothing records that it was ever the dev version. Clean up:

```bash
kubectl delete -f 05-packaging-and-delivery/01-beginner/examples/plain/shop-web-prod.yaml
```

```text
configmap "shop-web" deleted from default namespace
service "shop-web" deleted from default namespace
deployment.apps "shop-web" deleted from default namespace
```

In real teams, environments usually live in separate namespaces or clusters, which avoids the clash but not the drift.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--why-package-manifests).

## Further reading

- [Managing Kubernetes objects](https://kubernetes.io/docs/concepts/overview/working-with-objects/object-management/).
- [Helm: the chart best practices guide](https://helm.sh/docs/chart_best_practices/).
