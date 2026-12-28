# Secrets, and why base64 is not encryption

The catalog service needs a database password. It must not be in the image, and it should not sit in a ConfigMap
that everyone reads. A **Secret** stores it separately, so that access can be limited, and gives it to the containers
that need it. But a Secret is not a safe: you will see how easily it is read.

## Learning objectives

- Create a Secret and use it as an environment variable and as read-only files.
- Decode a Secret, and explain what protects it and what does not.
- Choose between environment variables and files for secrets.

## Explanation

A Secret looks like a ConfigMap, with one difference in the manifest: values under `data` are **base64-encoded**.
[`examples/shop-db-secret.yaml`](examples/shop-db-secret.yaml) uses `stringData` instead, which takes plain text and
lets the API server encode it. Base64 is an encoding, like writing a word in another alphabet: anyone can turn it back.

What actually protects a Secret:

| Protection | Who sets it up |
| --- | --- |
| RBAC: only some users and ServiceAccounts may read Secrets in a namespace | Cluster administrators ([`06-cluster-security`](../../06-cluster-security/03-advanced/02-least-privilege-with-rbac.md)) |
| Encryption at rest: Secrets are encrypted in etcd | Cluster administrators; managed clusters often do it for you |
| Secrets live in memory (`tmpfs`) on the node, and only on nodes that run a Pod using them | Kubernetes, automatically |
| Real values never enter Git: an external secret manager or encrypted files provide them | You (`03-advanced`) |

The values in LeLe examples are obviously fake. Never commit a real Secret manifest: base64 in Git is a leaked password.

Files are usually better than environment variables for secrets: environment variables are inherited by child
processes, often end up in crash reports and logs, and never update. [`examples/secret-demo.yaml`](examples/secret-demo.yaml)
uses one value as an environment variable and mounts the Secret as files with mode `0440`.

## Example

### Create and read a Secret

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/shop-db-secret.yaml
kubectl get secret shop-db
kubectl describe secret shop-db
```

```text
secret/shop-db created
NAME      TYPE     DATA   AGE
shop-db   Opaque   2      0s
Name:         shop-db
Namespace:    default
Labels:       app=shop
Annotations:  <none>

Type:  Opaque

Data
====
DB_PASSWORD:  19 bytes
DB_USER:      4 bytes
```

`describe` shows only sizes. That is a display choice, not a protection:

```bash
kubectl get secret shop-db -o jsonpath='{.data.DB_PASSWORD}'; echo
kubectl get secret shop-db -o jsonpath='{.data.DB_PASSWORD}' | base64 -d; echo
```

```text
bm90LWEtcmVhbC1wYXNzd29yZA==
not-a-real-password
```

Anyone who may `get` Secrets in this namespace has every password in it. Generate Secret manifests the same way as
ConfigMaps, and notice the base64 values:

```bash
kubectl create secret generic payment-api --from-literal=API_KEY=not-a-real-key --dry-run=client -o yaml
```

```text
apiVersion: v1
data:
  API_KEY: bm90LWEtcmVhbC1rZXk=
kind: Secret
metadata:
  name: payment-api
```

### Use a Secret in a Pod

```bash
kubectl apply -f 04-configuration-and-storage/01-beginner/examples/secret-demo.yaml
kubectl wait --for=condition=Ready pod/secret-demo --timeout=120s
kubectl exec secret-demo -- sh -c "env | grep DB_"
kubectl exec secret-demo -- ls -lL /etc/shop-db/
kubectl exec secret-demo -- cat /etc/shop-db/DB_PASSWORD; echo
```

```text
pod/secret-demo created
pod/secret-demo condition met
DB_USER=shop
-r--r-----    1 root     10001           19 Dec 21 21:15 DB_PASSWORD
-r--r-----    1 root     10001            4 Dec 21 21:15 DB_USER
not-a-real-password
```

Only `DB_USER` is an environment variable, as the manifest asks. The files are readable by their owner and by group
`10001`, the Pod's `fsGroup`, and by nobody else. Even the application cannot change them:

```bash
kubectl exec secret-demo -- sh -c "echo hacked > /etc/shop-db/DB_PASSWORD"
```

```text
sh: line 0: can't create /etc/shop-db/DB_PASSWORD: Read-only file system
command terminated with exit code 1
```

Clean up:

```bash
kubectl delete -f 04-configuration-and-storage/01-beginner/examples/secret-demo.yaml -f 04-configuration-and-storage/01-beginner/examples/shop-db-secret.yaml
```

```text
pod "secret-demo" deleted from default namespace
secret "shop-db" deleted from default namespace
```

> **In production:** keep real Secret values out of Git, give each application its own ServiceAccount with read
> access to its own Secrets only, enable encryption at rest, and rotate credentials. Tools such as External Secrets
> Operator or Sealed Secrets, covered at level 03, make this manageable.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--secrets).

## Further reading

- [Secrets](https://kubernetes.io/docs/concepts/configuration/secret/), from the official documentation.
- [Good practices for Kubernetes Secrets](https://kubernetes.io/docs/concepts/security/secrets-good-practices/).
- [Encrypting confidential data at rest](https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/).
