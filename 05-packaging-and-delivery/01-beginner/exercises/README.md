# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution. Run the commands from the root of your clone, on
the cluster from [`kind/single-node.yaml`](../../../kind/single-node.yaml), with Helm 4 installed.

## Exercise 1 — Why package manifests

Lesson: [Why package manifests](../01-why-package-manifests.md)

Without running anything, answer these questions:

1. A security fix adds `readOnlyRootFilesystem: true` to the dev copy only. Six months later, which copy is right?
   What would have prevented the problem?
2. Your team moves `dev` and `prod` into separate namespaces. Which of the four problems from the lesson does that
   solve, and which remain?
3. After `kubectl apply`, how do you find out which version of the files is running and go back to the previous one?

<details>
<summary>Solution</summary>

1. Nobody knows: the difference could be a fix or a deliberate exception. With one source (a chart, or a Kustomize
   base) and small per-environment files, the fix is made once and every environment gets it on its next deployment.
2. Separate namespaces solve the **name clash** only. Drift, hidden differences, and the missing history remain.
3. `kubectl` cannot tell you: it keeps only the last applied configuration of each object, not which files belonged
   together or what ran before. You need Git history plus discipline, or a tool with releases such as Helm
   (`helm history`, `helm rollback`). `kubectl rollout undo` only rolls back a Deployment's Pod template, not
   its ConfigMap or Service.

</details>

## Exercise 2 — Your first Helm chart

Lesson: [Your first Helm chart](../02-your-first-helm-chart.md)

1. Install the `shop-web` chart twice, as releases `blue` and `green`, with the message `Green is here` for
   `green`. List the releases and their Deployments and Services.
2. Try to install `blue` a second time. What happens?
3. Which part of the chart makes it possible to run both releases in the same namespace?
4. Uninstall both releases with one command.

<details>
<summary>Solution</summary>

```bash
helm install blue 05-packaging-and-delivery/01-beginner/examples/charts/shop-web
helm install green 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --set message='Green is here'
helm list
kubectl get deployments,services -l app.kubernetes.io/name=shop-web
```

```text
NAME: blue
LAST DEPLOYED: Tue Dec 22 09:10:49 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE: None
NOTES:
shop-web is installed as release blue with 1 replica(s).

Open the page:
  kubectl port-forward service/blue-shop-web 8080:80
  curl http://localhost:8080
NAME: green
LAST DEPLOYED: Tue Dec 22 09:10:49 2026
NAMESPACE: default
STATUS: deployed
REVISION: 1
DESCRIPTION: Install complete
TEST SUITE: None
NOTES:
shop-web is installed as release green with 1 replica(s).

Open the page:
  kubectl port-forward service/green-shop-web 8080:80
  curl http://localhost:8080
NAME     NAMESPACE    REVISION    UPDATED                                    STATUS      CHART             APP VERSION
blue     default      1           2026-12-22 09:10:49.843213644 +0000 UTC    deployed    shop-web-0.1.0    1.30
green    default      1           2026-12-22 09:10:49.998930036 +0000 UTC    deployed    shop-web-0.1.0    1.30
NAME                             READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/blue-shop-web    0/1     1            0           1s
deployment.apps/green-shop-web   0/1     1            0           0s

NAME                     TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)   AGE
service/blue-shop-web    ClusterIP   10.96.96.22     <none>        80/TCP    1s
service/green-shop-web   ClusterIP   10.96.245.253   <none>        80/TCP    0s
```

The Deployments show `0/1` because `helm install` returned before the Pods were ready; they become `1/1` a few
seconds later.

```bash
helm install blue 05-packaging-and-delivery/01-beginner/examples/charts/shop-web
```

```text
level=ERROR msg="release name check failed" error="cannot reuse a name that is still in use"
Error: INSTALLATION FAILED: release name check failed: cannot reuse a name that is still in use
```

A release name is unique in its namespace. Use `helm upgrade` to change an existing release.

Question 3: `_helpers.tpl` builds every object name from the release name (`blue-shop-web`, `green-shop-web`),
and the selector includes `app.kubernetes.io/instance`, so each Service only selects the Pods of its own release.
A chart with fixed names could only be installed once per namespace.

```bash
helm uninstall blue green
```

```text
release "blue" uninstalled
release "green" uninstalled
```

</details>

## Exercise 3 — Values and templates

Lesson: [Values and templates](../03-values-and-templates.md)

Read [`_helpers.tpl`](../examples/charts/shop-web/templates/_helpers.tpl) and
[`service.yaml`](../examples/charts/shop-web/templates/service.yaml), then answer without running anything:

1. In `_helpers.tpl`, someone removes `| quote` after `.Chart.AppVersion`, and the quotes around `"1.30"` in
   `Chart.yaml`. What does the `app.kubernetes.io/version` label become?
2. In `service.yaml`, someone changes `nindent 4` to `nindent 2` under `labels:`. Does `helm template` fail?
   Does `kubectl apply` accept the result?
3. You install with `-f values-prod.yaml -f values-sale.yaml --set replicaCount=2`, and both files set
   `replicaCount` and `message`. Which values win?
4. Why does `deployment.yaml` contain a `checksum/config` annotation, when nothing reads it?

<details>
<summary>Solution</summary>

1. `1.3`. Unquoted, YAML reads `1.30` as a number, and the trailing zero is lost. Always `quote` values that look
   like numbers but are strings: versions, ports in annotations, `"true"`.
2. `helm template` does **not** fail: it only produces text. The labels end up at the level of `metadata`, which
   is still valid YAML but not a valid Service, so the API server (or `kubeconform`) rejects it, and the
   `labels` key is empty. This is why level 02 validates the rendered output.
3. `replicaCount` is 2 (`--set` wins over every file). `message` comes from `values-sale.yaml`, the **last**
   `-f` file that sets it.
4. It is a hash of the rendered ConfigMap. When the message changes, the hash changes, so the Pod template changes and
   the Deployment rolls out new Pods. Without it, the Pods would keep serving the old page until they restart.

</details>

## Exercise 4 — Install, upgrade, and roll back

Lesson: [Install, upgrade, and roll back a release](../04-install-upgrade-rollback.md)

1. Install the release `lele` with [`values-prod.yaml`](../examples/values-prod.yaml) and check its values and
   replicas.
2. A teammate changes only the message: `helm upgrade lele <chart> --set message='Summer sale!'`. Check the values
   and the replicas again. What happened?
3. Try `--reuse-values --set message='Summer sale, all week!'`. Why does it fail?
4. Go back to revision 1, then change the message without losing the production values. Uninstall at the end.

<details>
<summary>Solution</summary>

```bash
helm install lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web -f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --wait --timeout 2m
helm get values lele
kubectl get deployment lele-shop-web
```

```text
USER-SUPPLIED VALUES:
message: Welcome to the LeLe Shop! Free shipping this week.
replicaCount: 3
resources:
  limits:
    cpu: 200m
    memory: 128Mi
  requests:
    cpu: 50m
    memory: 32Mi
NAME            READY   UP-TO-DATE   AVAILABLE   AGE
lele-shop-web   3/3     3            3           4s
```

The outputs of `helm install` and `helm upgrade` are left out in this solution.

```bash
helm upgrade lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --set message='Summer sale!' --wait --timeout 2m
helm get values lele
kubectl get deployment lele-shop-web
```

```text
USER-SUPPLIED VALUES:
message: Summer sale!
NAME            READY   UP-TO-DATE   AVAILABLE   AGE
lele-shop-web   1/1     1            1           7s
```

Production just went from 3 replicas to 1. `helm upgrade` renders the chart with the values given **in this
command** plus the chart's defaults; the values of the previous revision are forgotten.

```bash
helm upgrade lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --reuse-values --set message='Summer sale, all week!'
```

```text
Error: failed parsing --set data: key " all week!" has no value
```

`--set` splits on commas, so it reads two keys. Escape the comma (`\,`), use `--set-literal`, which takes the
value as it is, or, better, put the value in a file.

```bash
helm rollback lele 1 --wait --timeout 2m
helm upgrade lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web --reuse-values --set message='Summer sale - all week!' --wait --timeout 2m
helm get values lele
kubectl get deployment lele-shop-web
helm history lele
```

```text
Rollback was a success! Happy Helming!
USER-SUPPLIED VALUES:
message: Summer sale - all week!
replicaCount: 3
resources:
  limits:
    cpu: 200m
    memory: 128Mi
  requests:
    cpu: 50m
    memory: 32Mi
NAME            READY   UP-TO-DATE   AVAILABLE   AGE
lele-shop-web   3/3     3            3           24s
REVISION    UPDATED                     STATUS        CHART             APP VERSION    DESCRIPTION
1           Tue Dec 22 09:12:54 2026    superseded    shop-web-0.1.0    1.30           Install complete
2           Tue Dec 22 09:12:58 2026    superseded    shop-web-0.1.0    1.30           Upgrade complete
3           Tue Dec 22 09:13:01 2026    superseded    shop-web-0.1.0    1.30           Rollback to 1
4           Tue Dec 22 09:13:05 2026    deployed      shop-web-0.1.0    1.30           Upgrade complete
```

`--reuse-values` starts from the previous revision's values. It is
handy by hand but risky in automation: it also keeps old values that a new chart version may have renamed. The safest
habit is to always pass the full set of files, for example `-f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --set message=...`. The failed command did not
create a revision.

```bash
helm uninstall lele
```

```text
release "lele" uninstalled
```

</details>
