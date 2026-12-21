# ConfigMaps: settings as environment variables and files

The same image must run in development, testing, and production, with a different currency, page size, or banner in
each. Building one image per environment defeats the purpose of images. A **ConfigMap** holds non-secret settings in
the cluster, and Pods read them at start time.

## Learning objectives

- Create a ConfigMap with single values and a whole file.
- Give a ConfigMap to a container as environment variables and as files in a volume.
- Explain why a file updates in a running Pod and an environment variable does not.

## Explanation

[`examples/shop-settings.yaml`](examples/shop-settings.yaml) holds three keys: two short values and `banner.txt`, a
whole file. [`examples/settings-demo.yaml`](examples/settings-demo.yaml) uses it in both ways:

| Way | In the Pod spec | Updated in a running Pod? |
| --- | --- | --- |
| One key as one environment variable | `env[].valueFrom.configMapKeyRef` | No: environment variables are set when the container starts |
| All keys as environment variables | `envFrom[].configMapRef` | No |
| Every key as a file | A `configMap` volume, mounted with `volumeMounts` | Yes, after a short delay, unless mounted with `subPath` |

ConfigMaps are limited to 1 MiB, are stored unencrypted, and are readable by anyone allowed to read the namespace.
Never put passwords in them; that is what lesson 2 is about.

## Example

### Use a ConfigMap

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/shop-settings.yaml
kubectl get configmap shop-settings
kubectl describe configmap shop-settings
```

```text
configmap/shop-settings created
NAME            DATA   AGE
shop-settings   3      0s
Name:         shop-settings
Namespace:    default
Labels:       app=shop
Annotations:  <none>

Data
====
PAGE_SIZE:
----
20

SHOP_CURRENCY:
----
EUR

banner.txt:
----
Welcome to the LeLe Shop!



BinaryData
====

Events:  <none>
```

The demo Pod prints what it sees every ten seconds:

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/settings-demo.yaml
kubectl wait --for=condition=Ready pod/settings-demo --timeout=120s
kubectl logs settings-demo
```

```text
pod/settings-demo created
pod/settings-demo condition met
currency=EUR page_size=20 banner=Welcome to the LeLe Shop!
```

Look at the mounted folder:

```bash
kubectl exec settings-demo -- ls -la /etc/shop
```

```text
total 12
drwxrwxrwx    3 root     root          4096 Dec 21 21:13 .
drwxr-xr-x    1 root     root          4096 Dec 21 21:13 ..
drwxr-xr-x    2 root     root          4096 Dec 21 21:13 ..2026_12_21_21_13_40.4104627128
lrwxrwxrwx    1 root     root            32 Dec 21 21:13 ..data -> ..2026_12_21_21_13_40.4104627128
lrwxrwxrwx    1 root     root            16 Dec 21 21:13 PAGE_SIZE -> ..data/PAGE_SIZE
lrwxrwxrwx    1 root     root            20 Dec 21 21:13 SHOP_CURRENCY -> ..data/SHOP_CURRENCY
lrwxrwxrwx    1 root     root            17 Dec 21 21:13 banner.txt -> ..data/banner.txt
```

One file per key. The files are links through `..data` to a timestamped folder: to update them, the kubelet writes a
new folder and switches the `..data` link in one step, so an application never reads a half-written file.

### Change a setting

Change the currency and the banner in the cluster, and measure how long the file takes to change:

```bash
kubectl patch configmap shop-settings --type merge -p '{"data":{"SHOP_CURRENCY":"BRL","banner.txt":"Black Friday at the LeLe Shop!\n"}}'
time (until kubectl exec settings-demo -- cat /etc/shop/banner.txt | grep -q Black; do sleep 5; done)
sleep 10
kubectl logs settings-demo --tail=1
```

```text
configmap/shop-settings patched

real    0m5.634s
...
currency=EUR page_size=20 banner=Black Friday at the LeLe Shop!
```

The banner file changed after a few seconds (it can take up to about a minute), but the currency is still `EUR`: the
environment variable was fixed when the container started. Replace the Pod and look again:

```bash
kubectl delete pod settings-demo
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/settings-demo.yaml
kubectl wait --for=condition=Ready pod/settings-demo --timeout=120s
kubectl logs settings-demo
```

```text
pod "settings-demo" deleted from default namespace
pod/settings-demo created
pod/settings-demo condition met
currency=BRL page_size=20 banner=Black Friday at the LeLe Shop!
```

For a Deployment, `kubectl rollout restart` replaces the Pods without downtime. Many teams put a hash of the
configuration in the Pod template instead, so that every configuration change is a normal rollout.

### Write ConfigMaps without typing YAML

`kubectl create` can generate the manifest for you to save in Git:

```bash
kubectl create configmap feature-flags --from-literal=NEW_SEARCH=true --from-literal=DARK_MODE=false --dry-run=client -o yaml
```

```text
apiVersion: v1
data:
  DARK_MODE: "false"
  NEW_SEARCH: "true"
kind: ConfigMap
metadata:
  name: feature-flags
```

Values are always strings: `"true"`, not `true`. Clean up:

```bash
kubectl delete -f 04-configuration-and-storage/01-beginner/examples/settings-demo.yaml -f 04-configuration-and-storage/01-beginner/examples/shop-settings.yaml
```

```text
pod "settings-demo" deleted from default namespace
configmap "shop-settings" deleted from default namespace
```

> **In production:** keep ConfigMaps in Git next to the Deployment that uses them, and decide per setting whether a
> change may reach running Pods (a file) or must go through a rollout (an environment variable, or a new ConfigMap
> name). Set `immutable: true` on ConfigMaps that must never change after creation.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--configmaps).

## Further reading

- [ConfigMaps](https://kubernetes.io/docs/concepts/configuration/configmap/), from the official documentation.
- [Configure a Pod to use a ConfigMap](https://kubernetes.io/docs/tasks/configure-pod-container/configure-pod-configmap/).
