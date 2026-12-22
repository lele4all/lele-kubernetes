# Install, upgrade, and roll back a release

A **release** is one installation of a chart. Every install, upgrade, and rollback creates a new **revision**, and
Helm keeps them all, so going back to a version that worked is one command. In this lesson you upgrade the `lele`
release to production values, break it with a bad image, and recover.

## Learning objectives

- Upgrade a release with new values and wait until it is ready.
- Read a release's history and roll back to an earlier revision.
- Let Helm roll back by itself when an upgrade fails.
- Uninstall a release.

## Explanation

| Command | What it does |
| --- | --- |
| `helm install <release> <chart>` | Creates revision 1 |
| `helm upgrade <release> <chart>` | Renders the chart again with the values you give **now**, and applies the difference |
| `helm upgrade --install` | Installs if the release does not exist, upgrades otherwise: the usual form in CI |
| `helm history <release>` | Lists the revisions and their status: `deployed`, `superseded`, or `failed` |
| `helm rollback <release> <revision>` | Applies an old revision again, as a **new** revision |
| `helm uninstall <release>` | Deletes the objects and the release history |

By default Helm returns as soon as the API server accepts the objects. With `--wait`, Helm 4 watches the objects
until they are ready (for a Deployment: all new Pods ready, as `kubectl rollout status` does) or until `--timeout`,
5 minutes by default. Only then is the upgrade `deployed`; otherwise it is `failed`.

`--rollback-on-failure` (called `--atomic` in Helm 3) goes one step further: if the upgrade fails, Helm rolls back to
the previous revision by itself. It implies `--wait`.

## Example

### Upgrade

Upgrade the release from lesson 2 with the production values:

```bash
helm upgrade lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web -f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --wait --timeout 2m
kubectl get pods -l app.kubernetes.io/instance=lele
```

```text
Release "lele" has been upgraded. Happy Helming!
NAME: lele
LAST DEPLOYED: Tue Dec 22 09:08:35 2026
NAMESPACE: default
STATUS: deployed
REVISION: 2
DESCRIPTION: Upgrade complete
TEST SUITE: None
NOTES:
shop-web is installed as release lele with 3 replica(s).

Open the page:
  kubectl port-forward service/lele-shop-web 8080:80
  curl http://localhost:8080
NAME                             READY   STATUS        RESTARTS   AGE
lele-shop-web-85bfb4b547-5qm47   1/1     Running       0          2s
lele-shop-web-85bfb4b547-q6phf   1/1     Running       0          1s
lele-shop-web-85bfb4b547-tlwl2   1/1     Running       0          4s
lele-shop-web-bb7bb67fb-5btqj    1/1     Terminating   0          9s
lele-shop-web-bb7bb67fb-5wtks    0/1     Completed     0          4s
lele-shop-web-bb7bb67fb-72xmt    0/1     Completed     0          4s
```

The new message changed the `checksum/config` annotation, so the Deployment rolled out three new Pods (template hash
`85bfb4b547`) and is removing the old ones. The old ReplicaSet (`bb7bb67fb`) briefly grew to the new replica count too; its stopped Pods show `Completed` because
NGINX exits cleanly when it is stopped.
With `kubectl port-forward service/lele-shop-web 8080:80` running in a second terminal, the page shows the production
message:

```bash
curl -s http://localhost:8080
```

```text
<h1>Welcome to the LeLe Shop! Free shipping this week.</h1>
<p>Served by the lele release.</p>
```

```bash
helm history lele
```

```text
REVISION    UPDATED                     STATUS        CHART             APP VERSION    DESCRIPTION
1           Tue Dec 22 09:08:30 2026    superseded    shop-web-0.1.0    1.30           Install complete
2           Tue Dec 22 09:08:35 2026    deployed      shop-web-0.1.0    1.30           Upgrade complete
```

### Break an upgrade

Upgrade to an image tag that does not exist, and give Helm one minute:

```bash
helm upgrade lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web -f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --set image.tag=1.30-does-not-exist --wait --timeout 60s
```

```text
level=WARN msg="upgrade failed" name=lele error="resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: 1/3\ncontext deadline exceeded"
Error: UPGRADE FAILED: resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: 1/3
context deadline exceeded
```

```bash
kubectl get pods -l app.kubernetes.io/instance=lele
helm history lele
```

```text
NAME                             READY   STATUS         RESTARTS   AGE
lele-shop-web-6df75cdd99-2qrq8   0/1     ErrImagePull   0          60s
lele-shop-web-85bfb4b547-5qm47   1/1     Running        0          65s
lele-shop-web-85bfb4b547-q6phf   1/1     Running        0          64s
lele-shop-web-85bfb4b547-tlwl2   1/1     Running        0          67s
REVISION    UPDATED                     STATUS        CHART             APP VERSION    DESCRIPTION
1           Tue Dec 22 09:08:30 2026    superseded    shop-web-0.1.0    1.30           Install complete
2           Tue Dec 22 09:08:35 2026    deployed      shop-web-0.1.0    1.30           Upgrade complete
3           Tue Dec 22 09:08:42 2026    failed        shop-web-0.1.0    1.30           Upgrade "lele" failed: resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: ...
```

The shop is still up: the rolling update and the readiness probe (topic `02`) kept the three old Pods, and only one
new Pod fails. But the Deployment now holds the broken template, and revision 3 is `failed`.

### Roll back

```bash
helm rollback lele 2 --wait --timeout 2m
helm history lele
```

```text
Rollback was a success! Happy Helming!
REVISION    UPDATED                     STATUS        CHART             APP VERSION    DESCRIPTION
1           Tue Dec 22 09:08:30 2026    superseded    shop-web-0.1.0    1.30           Install complete
2           Tue Dec 22 09:08:35 2026    superseded    shop-web-0.1.0    1.30           Upgrade complete
3           Tue Dec 22 09:08:42 2026    failed        shop-web-0.1.0    1.30           Upgrade "lele" failed: resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: ...
4           Tue Dec 22 09:09:42 2026    deployed      shop-web-0.1.0    1.30           Rollback to 2
```

The rollback is **revision 4**, a copy of revision 2: history only grows, which keeps an audit trail. The broken Pod is
gone:

```bash
kubectl get pods -l app.kubernetes.io/instance=lele
```

```text
NAME                             READY   STATUS        RESTARTS   AGE
lele-shop-web-6df75cdd99-2qrq8   0/1     Terminating   0          60s
lele-shop-web-85bfb4b547-5qm47   1/1     Running       0          65s
lele-shop-web-85bfb4b547-q6phf   1/1     Running       0          64s
lele-shop-web-85bfb4b547-tlwl2   1/1     Running       0          67s
```

### Roll back automatically

Try the same broken upgrade with `--rollback-on-failure`:

```bash
helm upgrade lele 05-packaging-and-delivery/01-beginner/examples/charts/shop-web -f 05-packaging-and-delivery/01-beginner/examples/values-prod.yaml --set image.tag=1.30-does-not-exist --rollback-on-failure --timeout 60s
helm history lele
```

```text
level=WARN msg="upgrade failed" name=lele error="resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: 1/3\ncontext deadline exceeded"
Error: UPGRADE FAILED: release lele failed, and has been rolled back due to rollback-on-failure being set: resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: 1/3
context deadline exceeded
REVISION    UPDATED                     STATUS        CHART             APP VERSION    DESCRIPTION
1           Tue Dec 22 09:08:30 2026    superseded    shop-web-0.1.0    1.30           Install complete
2           Tue Dec 22 09:08:35 2026    superseded    shop-web-0.1.0    1.30           Upgrade complete
3           Tue Dec 22 09:08:42 2026    failed        shop-web-0.1.0    1.30           Upgrade "lele" failed: resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: ...
4           Tue Dec 22 09:09:42 2026    superseded    shop-web-0.1.0    1.30           Rollback to 2
5           Tue Dec 22 09:09:42 2026    failed        shop-web-0.1.0    1.30           Upgrade "lele" failed: resource Deployment/default/lele-shop-web not ready. status: InProgress, message: Updated: ...
6           Tue Dec 22 09:10:43 2026    deployed      shop-web-0.1.0    1.30           Rollback to 4
```

The command still exits with an error, so a CI pipeline stops, but the release is already back on a working revision.
Use `--rollback-on-failure` (with a sensible `--timeout`) for automated deployments.

### Uninstall

Uninstall the release. Exercise 4 installs it again.

```bash
helm uninstall lele
```

```text
release "lele" uninstalled
```

`helm uninstall` deletes every object of the release and its history. There is no `helm rollback` after it.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--install-upgrade-and-roll-back).

## Further reading

- [`helm upgrade`](https://helm.sh/docs/helm/helm_upgrade/) and [`helm rollback`](https://helm.sh/docs/helm/helm_rollback/),
  from the official documentation.
- [Helm 4 overview](https://helm.sh/docs/overview), what changed from Helm 3, such as server-side apply.
