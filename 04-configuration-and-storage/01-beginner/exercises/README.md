# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution, and clean up at the end of each exercise.

## Exercise 1 — ConfigMaps

Lesson: [ConfigMaps](../01-configmaps.md)

1. Apply [`examples/shop-settings.yaml`](../examples/shop-settings.yaml).
2. Write `/tmp/envfrom-demo.yaml`: a Pod named `envfrom-demo` with `restartPolicy: Never` that loads **every** key of
   `shop-settings` as environment variables, with the prefix `CONFIG_`, and runs
   `env | sort | grep -iE 'shop|page|banner'` once. Keep the usual security settings and resources.
3. Read its output. What happened to the key `banner.txt`, which is not a usual variable name?

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: envfrom-demo
spec:
  restartPolicy: Never
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    runAsGroup: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: app
      image: alpine:3.25
      command: ["sh", "-c", "env | sort | grep -iE 'shop|page|banner'"]
      envFrom:
        - configMapRef:
            name: shop-settings
          prefix: CONFIG_
      resources:
        requests:
          cpu: 10m
          memory: 16Mi
        limits:
          cpu: 100m
          memory: 32Mi
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: ["ALL"]
```

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/shop-settings.yaml
kubectl apply -f /tmp/envfrom-demo.yaml
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/envfrom-demo --timeout=120s
kubectl logs envfrom-demo
```

```text
configmap/shop-settings created
pod/envfrom-demo created
pod/envfrom-demo condition met
CONFIG_PAGE_SIZE=20
CONFIG_SHOP_CURRENCY=EUR
CONFIG_banner.txt=Welcome to the LeLe Shop!
```

Question 3: recent Kubernetes versions, including the 1.37 used here, accept almost any printable character in
variable names, so `CONFIG_banner.txt` is set. Older clusters skipped such keys with a warning event. Most shells and programs cannot read a variable with a
dot in its name, so keep file-like keys for volumes, and use `envFrom` only for ConfigMaps made of variable-style keys.

```bash
kubectl delete -f /tmp/envfrom-demo.yaml -f 04-configuration-and-storage/01-beginner/examples/shop-settings.yaml
```

</details>

## Exercise 2 — Secrets

Lesson: [Secrets](../02-secrets.md)

1. Apply [`examples/secret-demo.yaml`](../examples/secret-demo.yaml) **before** the Secret exists. What state is the
   Pod in after ten seconds, and which event explains it?
2. Apply [`examples/shop-db-secret.yaml`](../examples/shop-db-secret.yaml). Do you need to recreate the Pod?
3. A teammate asks for the database password "from the cluster". Which single permission would let them read it,
   and why is that a reason to keep each application's Secrets in its own namespace?

<details>
<summary>Solution</summary>

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/secret-demo.yaml
sleep 10
kubectl get pod secret-demo
kubectl describe pod secret-demo | grep -A2 -E "^Events|Warning" | tail -n 4
```

```text
pod/secret-demo created
NAME          READY   STATUS              RESTARTS   AGE
secret-demo   0/1     ContainerCreating   0          10s
  Type     Reason       Age               From               Message
  ----     ------       ----              ----               -------
--
  Warning  FailedMount  3s (x5 over 10s)  kubelet            MountVolume.SetUp failed for volume "db-credentials" : secret "shop-db" not found
```

The Pod waits in `ContainerCreating`: the kubelet cannot mount a volume from a Secret that does not exist, and keeps
retrying. (A missing Secret used only for an environment variable shows `CreateContainerConfigError` instead.)

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/shop-db-secret.yaml
kubectl wait --for=condition=Ready pod/secret-demo --timeout=120s
kubectl get pod secret-demo
```

```text
secret/shop-db created
pod/secret-demo condition met
NAME          READY   STATUS    RESTARTS   AGE
secret-demo   1/1     Running   0          16s
```

No: the kubelet's next retry finds the Secret and the Pod starts on its own.

Question 3: `get` on `secrets` in that namespace (granted by a Role and a RoleBinding). It returns every Secret of the
namespace, base64-encoded, so namespaces become the boundary of who can read which credentials.

```bash
kubectl delete -f 04-configuration-and-storage/01-beginner/examples/secret-demo.yaml -f 04-configuration-and-storage/01-beginner/examples/shop-db-secret.yaml
```

</details>
