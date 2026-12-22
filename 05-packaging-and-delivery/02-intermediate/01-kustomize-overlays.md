# Kustomize overlays for environments

Helm adds a template language on top of YAML. **Kustomize** takes the opposite approach: every file stays plain,
valid Kubernetes YAML, and each environment is a small **overlay** that patches a shared **base**. It is built into
`kubectl`, so there is nothing to install.

## Learning objectives

- Organize manifests as a base and one overlay per environment.
- Use `namePrefix`, `labels`, `replicas`, a ConfigMap generator, and a JSON patch.
- Preview, diff, apply, and delete an overlay with `kubectl`.

## Explanation

The example in [`examples/kustomize/`](examples/kustomize/) deploys the same welcome page as the Helm chart:

```text
kustomize/
├── base/
│   ├── kustomization.yaml   resources, a ConfigMap generator, common labels
│   ├── deployment.yaml      plain YAML, no selector: the labels transformer adds it
│   ├── service.yaml
│   └── index.html           the page, turned into a ConfigMap
└── overlays/
    ├── dev/kustomization.yaml    prefix dev-, label environment: dev, its own page
    └── prod/kustomization.yaml   prefix prod-, label environment: prod, 3 replicas, bigger resources
```

A `kustomization.yaml` lists **resources** (files or other kustomizations) and **transformers** that change them:

| Field | In this example |
| --- | --- |
| `resources` | The base lists its YAML files; each overlay lists `../../base` |
| `configMapGenerator` | Builds the `shop-web` ConfigMap from `index.html` (base) or from a literal (dev, `behavior: replace`) |
| `labels` | Adds labels to every object; with `includeSelectors`, also to Service selectors and Deployment selectors |
| `namePrefix` | Renames every object, **and every reference to it**, such as the ConfigMap volume |
| `replicas` | Sets the replica count of a Deployment by name |
| `patches` | Changes anything else. Prod uses a JSON patch (RFC 6902) to replace the container resources |

The generator adds a **hash of the content** to the ConfigMap name (`dev-shop-web-mmb6h8kfmf`) and updates every
reference to it. A new page means a new ConfigMap name, so the Pod template changes and the Deployment rolls out:
the same problem the Helm chart solves with a `checksum/config` annotation.

## Example

### Preview an overlay

`kubectl kustomize` prints the result without touching the cluster, like `helm template`:

```bash
kubectl kustomize 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/dev
```

```text
apiVersion: v1
data:
  index.html: <h1>LeLe Shop (dev)</h1>
kind: ConfigMap
metadata:
  labels:
    app.kubernetes.io/name: shop-web
    environment: dev
  name: dev-shop-web-mmb6h8kfmf
---
apiVersion: v1
kind: Service
metadata:
  labels:
    app.kubernetes.io/name: shop-web
    environment: dev
  name: dev-shop-web
spec:
  ports:
  - name: http
    port: 80
    targetPort: http
  selector:
    app.kubernetes.io/name: shop-web
    environment: dev
---
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    app.kubernetes.io/name: shop-web
    environment: dev
  name: dev-shop-web
spec:
  replicas: 1
  selector:
    matchLabels:
      app.kubernetes.io/name: shop-web
      environment: dev
  template:
    metadata:
      labels:
        app.kubernetes.io/name: shop-web
        environment: dev
    spec:
      containers:
      - image: nginxinc/nginx-unprivileged:1.30-alpine
        imagePullPolicy: IfNotPresent
        name: nginx
        ports:
        - containerPort: 8080
          name: http
        readinessProbe:
          httpGet:
            path: /
            port: http
        resources:
          limits:
            cpu: 100m
            memory: 64Mi
          requests:
            cpu: 10m
            memory: 16Mi
        securityContext:
          allowPrivilegeEscalation: false
          capabilities:
            drop:
            - ALL
          readOnlyRootFilesystem: true
        volumeMounts:
        - mountPath: /usr/share/nginx/html
          name: html
          readOnly: true
        - mountPath: /tmp
          name: tmp
      securityContext:
        runAsGroup: 101
        runAsNonRoot: true
        runAsUser: 101
        seccompProfile:
          type: RuntimeDefault
      volumes:
      - configMap:
          name: dev-shop-web-mmb6h8kfmf
        name: html
      - emptyDir: {}
        name: tmp
```

Kustomize sorts keys alphabetically, and the volume points to the generated name. For prod, only the interesting
lines:

```bash
kubectl kustomize 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/prod | grep -E '^  name:|replicas:|cpu:|memory:'
```

```text
  name: prod-shop-web-7kh92ft528
  name: prod-shop-web
  name: prod-shop-web
  replicas: 3
            cpu: 200m
            memory: 128Mi
            cpu: 50m
            memory: 32Mi
```

### Apply both environments

```bash
kubectl apply -k 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/dev
kubectl apply -k 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/prod
kubectl rollout status deployment/dev-shop-web --timeout=120s
kubectl rollout status deployment/prod-shop-web --timeout=120s
kubectl get deployments,services,configmaps -l app.kubernetes.io/name=shop-web
```

```text
configmap/dev-shop-web-mmb6h8kfmf created
service/dev-shop-web created
deployment.apps/dev-shop-web created
configmap/prod-shop-web-7kh92ft528 created
service/prod-shop-web created
deployment.apps/prod-shop-web created
deployment "dev-shop-web" successfully rolled out
deployment "prod-shop-web" successfully rolled out
NAME                            READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/dev-shop-web    1/1     1            1           2s
deployment.apps/prod-shop-web   3/3     3            3           2s

NAME                    TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
service/dev-shop-web    ClusterIP   10.96.158.106   <none>        80/TCP    2s
service/prod-shop-web   ClusterIP   10.96.24.166    <none>        80/TCP    2s

NAME                                 DATA   AGE
configmap/dev-shop-web-mmb6h8kfmf    1      2s
configmap/prod-shop-web-7kh92ft528   1      2s
```

The progress lines of `rollout status` are left out. Unlike lesson 1 of level 01, both environments live side by side
in one namespace, and the `environment` label in the selectors keeps each Service on its own Pods. With
`kubectl port-forward service/prod-shop-web 8080:80`, then `service/dev-shop-web`, in a second terminal:

```bash
curl -s http://localhost:8080
```

```text
<h1>Welcome to the LeLe Shop!</h1>
<p>Served by Kustomize.</p>
```

```text
<h1>LeLe Shop (dev)</h1>
```

### Change the page, see the diff, apply

Copy the example to `/tmp/kz` so the repository stays clean, and change the base page:

```bash
cp -r 05-packaging-and-delivery/02-intermediate/examples/kustomize /tmp/kz
sed -i 's/Served by Kustomize./Now with gift cards./' /tmp/kz/base/index.html
kubectl diff -k /tmp/kz/overlays/prod
```

```text
diff -u -N /tmp/LIVE-1563834140/apps.v1.Deployment.default.prod-shop-web /tmp/MERGED-1650833343/apps.v1.Deployment.default.prod-shop-web
--- /tmp/LIVE-1563834140/apps.v1.Deployment.default.prod-shop-web  2026-12-22 09:10:58.545553373 +0000
+++ /tmp/MERGED-1650833343/apps.v1.Deployment.default.prod-shop-web  2026-12-22 09:10:58.546553363 +0000
@@ -6,7 +6,7 @@
     kubectl.kubernetes.io/last-applied-configuration: |
       {"apiVersion":"apps/v1","kind":"Deployment",...}
   creationTimestamp: "2026-12-22T09:10:50Z"
-  generation: 1
+  generation: 2
   labels:
     app.kubernetes.io/name: shop-web
     environment: prod
@@ -84,7 +84,7 @@
       volumes:
       - configMap:
           defaultMode: 420
-          name: prod-shop-web-7kh92ft528
+          name: prod-shop-web-7kg7hbkmg2
         name: html
       - emptyDir: {}
         name: tmp
diff -u -N /tmp/LIVE-1563834140/v1.ConfigMap.default.prod-shop-web-7kg7hbkmg2 /tmp/MERGED-1650833343/v1.ConfigMap.default.prod-shop-web-7kg7hbkmg2
--- /tmp/LIVE-1563834140/v1.ConfigMap.default.prod-shop-web-7kg7hbkmg2  2026-12-22 09:10:58.472554154 +0000
+++ /tmp/MERGED-1650833343/v1.ConfigMap.default.prod-shop-web-7kg7hbkmg2  2026-12-22 09:10:58.472554154 +0000
@@ -0,0 +1,14 @@
+apiVersion: v1
+data:
+  index.html: |
+    <h1>Welcome to the LeLe Shop!</h1>
+    <p>Now with gift cards.</p>
+kind: ConfigMap
+metadata:
+  creationTimestamp: "2026-12-22T09:10:58Z"
+  labels:
+    app.kubernetes.io/name: shop-web
+    environment: prod
+  name: prod-shop-web-7kg7hbkmg2
+  namespace: default
+  uid: 43535ad6-af8b-4ddb-b31f-277d7498d9b6
```

The long `last-applied-configuration` line is shortened here. `kubectl diff` asks the API server what would
change, and exits with code 1 when something would: a new ConfigMap, and the Deployment pointing to it. Review a diff
like this in a pull request before every production change.

```bash
kubectl apply -k /tmp/kz/overlays/prod
kubectl rollout status deployment/prod-shop-web --timeout=120s
kubectl get configmaps -l environment=prod
```

```text
configmap/prod-shop-web-7kg7hbkmg2 created
service/prod-shop-web unchanged
deployment.apps/prod-shop-web configured
deployment "prod-shop-web" successfully rolled out
NAME                       DATA   AGE
prod-shop-web-7kg7hbkmg2   1      4s
prod-shop-web-7kh92ft528   1      12s
```

The old ConfigMap is still there. That is useful (`kubectl rollout undo` can go back to Pods that use it) but it
also piles up: `kubectl apply` never deletes what is no longer in your files.

### Clean up

```bash
kubectl delete -k 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/dev
kubectl delete -k /tmp/kz/overlays/prod
kubectl get configmaps -l app.kubernetes.io/name=shop-web
kubectl delete configmaps -l app.kubernetes.io/name=shop-web
```

```text
configmap "dev-shop-web-mmb6h8kfmf" deleted from default namespace
service "dev-shop-web" deleted from default namespace
deployment.apps "dev-shop-web" deleted from default namespace
configmap "prod-shop-web-7kg7hbkmg2" deleted from default namespace
service "prod-shop-web" deleted from default namespace
deployment.apps "prod-shop-web" deleted from default namespace
NAME                       DATA   AGE
prod-shop-web-7kh92ft528   1      12s
configmap "prod-shop-web-7kh92ft528" deleted from default namespace
```

`delete -k` only deletes what the overlay produces **now**, so the first prod ConfigMap was left behind. Helm does
not have this problem: it remembers every object of a release.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--kustomize-overlays).

## Further reading

- [Declarative management of Kubernetes objects using Kustomize](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/),
  from the official documentation.
- [The Kustomize reference](https://kubectl.docs.kubernetes.io/references/kustomize/kustomization/), every field of
  `kustomization.yaml`.
