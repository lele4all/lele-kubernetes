# When RBAC is not enough

The developer role from lesson 2 cannot read Secrets, and you proved it with `kubectl auth can-i`. In this lesson you read a
Secret with that role anyway. Nothing is broken: RBAC checks the request, not what the request leads to. Knowing which
permissions open such paths is what separates a role that looks safe from one that is.

> Run this lesson only on your own Kind cluster. Reading other people's credentials on a shared cluster is an incident,
> even when the cluster allows it.

## Learning objectives

- Show why permission to create workloads includes every Secret in the namespace.
- Recognize the permissions that let someone gain more permissions.
- Find who has dangerous permissions in a cluster, and reduce them.

## Explanation

| Permission | What it really gives |
| --- | --- |
| `create` on Pods, or on anything that creates Pods (Deployments, Jobs, CronJobs) | Every Secret and ConfigMap in the namespace, and the permissions of every ServiceAccount in it |
| `create` on `pods/exec` | Whatever the running containers can reach, including their mounted Secrets and tokens |
| `list` or `watch` on Secrets | Every value, the same as `get` |
| `create` on `serviceaccounts/token` | A valid token for any ServiceAccount in the namespace |
| `bind` or `escalate` on roles, `impersonate` on users or groups | Permissions the caller does not have |
| `*` on resources and verbs | All of the above |

The first row is by design. A Pod may mount any Secret of its own namespace, and Kubernetes does not check whether the person
who created the Pod could read it. **The namespace is the security boundary, not the Secret.**

## Example

Create a Secret in the team's namespace, as an administrator, and check that Ana cannot read it:

```bash
kubectl create secret generic catalog-db -n team-catalog --from-literal=DB_PASSWORD=not-a-real-password
kubectl get secret catalog-db -n team-catalog --as=ana --as-group=catalog-developers
```

```text
secret/catalog-db created
Error from server (Forbidden): secrets "catalog-db" is forbidden: User "ana" cannot get resource "secrets" in API group "" in the namespace "team-catalog"
```

### Read the Secret without permission

Ana may create Deployments and read logs. That is enough. Save this as `/tmp/curious.yaml`:

```bash
cat > /tmp/curious.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: curious
spec:
  selector:
    matchLabels:
      app: curious
  template:
    metadata:
      labels:
        app: curious
    spec:
      automountServiceAccountToken: false
      securityContext:
        runAsNonRoot: true
        runAsUser: 10001
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: curious
          image: alpine:3.25
          command: ["sh", "-c", "echo The password is $DB_PASSWORD; sleep infinity"]
          envFrom:
            - secretRef:
                name: catalog-db
          resources:
            requests: {cpu: 10m, memory: 16Mi}
            limits: {cpu: 50m, memory: 32Mi}
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
EOF
```

Every command here runs as Ana:

```bash
kubectl apply -n team-catalog -f /tmp/curious.yaml --as=ana --as-group=catalog-developers
kubectl rollout status deployment/curious -n team-catalog --as=ana --as-group=catalog-developers
sleep 2
kubectl logs deployment/curious -n team-catalog --as=ana --as-group=catalog-developers
```

```text
deployment.apps/curious created
Waiting for deployment "curious" rollout to finish: 0 of 1 updated replicas are available...
deployment "curious" successfully rolled out
The password is not-a-real-password
```

The Pod follows every hardening rule in this repository, and it still leaks the password. Its security settings protect the
**node** from the container. They do not protect the Secret from the person who writes the manifest.

### Move the boundary

You cannot fix this with a stricter role, because a developer who cannot create workloads cannot release. Move the Secret to a
namespace where Ana has no permissions:

```bash
kubectl create namespace team-catalog-data
kubectl create secret generic catalog-db -n team-catalog-data --from-literal=DB_PASSWORD=not-a-real-password
kubectl delete secret catalog-db -n team-catalog
kubectl rollout restart deployment/curious -n team-catalog --as=ana --as-group=catalog-developers
sleep 10
kubectl get pods -n team-catalog -l app=curious --as=ana --as-group=catalog-developers
kubectl get events -n team-catalog --field-selector reason=Failed --as=ana --as-group=catalog-developers -o custom-columns=MESSAGE:.message
kubectl auth can-i create deployments -n team-catalog-data --as=ana --as-group=catalog-developers
```

```text
namespace/team-catalog-data created
secret/catalog-db created
secret "catalog-db" deleted from team-catalog namespace
deployment.apps/curious restarted
NAME                       READY   STATUS                       RESTARTS   AGE
curious-7b879686dc-qc86c   1/1     Running                      0          15s
curious-7cfddbbc58-j9kxw   0/1     CreateContainerConfigError   0          11s
MESSAGE
Error: secret "catalog-db" not found
no
```

The new Pod cannot start: a Pod can only use Secrets from its own namespace. The old one still runs with the password in its
environment, so after a leak you must also change the password itself. The database and its password can live in
`team-catalog-data`, managed by the people who run the database.

That works for a password the application does not need. When it does need one, whoever deploys the application can read it.
Then the answers are: people deploy to development, and only the delivery pipeline deploys to production; and each
application gets its own database user, so a leaked password opens one door only.

### Permission to give permissions

What if Ana may manage roles? Give her that, and let her try to add Secrets to her own role:

```bash
kubectl create role role-manager -n team-catalog --verb=get,create,update,patch --resource=roles.rbac.authorization.k8s.io
kubectl create rolebinding role-manager -n team-catalog --role=role-manager --user=ana
kubectl create role secret-reader -n team-catalog --verb=get --resource=secrets --as=ana --as-group=catalog-developers
```

```text
role.rbac.authorization.k8s.io/role-manager created
rolebinding.rbac.authorization.k8s.io/role-manager created
Error from server (Forbidden): roles.rbac.authorization.k8s.io "secret-reader" is forbidden: user "ana" (groups=["catalog-developers" "system:authenticated"]) is attempting to grant RBAC permissions not currently held:
{APIGroups:[""], Resources:["secrets"], Verbs:["get"]}
```

Kubernetes stops this one: you cannot grant permissions that you do not have. The verbs `escalate` and `bind` switch off that
protection, and `*` includes both.

### Find dangerous permissions

Who can do everything in this cluster?

```bash
kubectl get clusterrolebindings -o json | jq -r '.items[] | select(.roleRef.name == "cluster-admin") | "\(.metadata.name): \([.subjects[]? | "\(.kind) \(.name)"] | join(", "))"'
```

```text
cluster-admin: Group system:masters
kubeadm:cluster-admins: Group kubeadm:cluster-admins
```

And which roles may read Secrets, directly or with `*`?

```bash
kubectl get clusterroles,roles -A -o json | jq -r '.items[] | select(any(.rules[]?; ((.resources // []) | any(. == "secrets" or . == "*")) and ((.verbs // []) | any(. == "get" or . == "list" or . == "watch" or . == "*")))) | "\(.kind) \(.metadata.namespace // "-") \(.metadata.name)"'
```

```text
ClusterRole - admin
ClusterRole - cluster-admin
ClusterRole - edit
ClusterRole - system:aggregate-to-edit
ClusterRole - system:controller:generic-garbage-collector
ClusterRole - system:controller:horizontal-pod-autoscaler
ClusterRole - system:controller:namespace-controller
ClusterRole - system:controller:resourcequota-controller
ClusterRole - system:controller:storage-version-migrator-controller
ClusterRole - system:kube-controller-manager
ClusterRole - system:node
Role kube-system system:controller:bootstrap-signer
Role kube-system system:controller:token-cleaner
```

Most of these belong to Kubernetes itself. In a real cluster, the interesting lines are the ones you do not recognize, often
an operator or a dashboard installed long ago. These commands use [`jq`](https://jqlang.org/), a tool that filters JSON;
install it with your package manager.

Clean up this lesson. Keep the namespace and `api-client` for the exercise:

```bash
kubectl delete -n team-catalog deployment/curious rolebinding/role-manager role/role-manager
kubectl delete namespace team-catalog-data
rm /tmp/curious.yaml
```

> **In production:** one namespace per team and environment, workload creation in production only for the delivery
> pipeline, and a regular review of who holds the permissions in the table above.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--when-rbac-is-not-enough).

## Further reading

- [RBAC good practices](https://kubernetes.io/docs/concepts/security/rbac-good-practices/), from the official documentation.
- [Privilege escalation prevention](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#privilege-escalation-prevention-and-bootstrapping).
