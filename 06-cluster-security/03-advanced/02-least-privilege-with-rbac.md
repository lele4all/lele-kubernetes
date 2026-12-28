# Least privilege with RBAC

The API server knows who is calling. **Role-based access control (RBAC)** decides what that caller may do. In this lesson you
write the permissions of a developer and of an application, and you test them before anyone depends on them.

## Learning objectives

- Explain Role, ClusterRole, RoleBinding, and ClusterRoleBinding, and choose the right pair.
- Write a Role from the actions someone needs, including subresources such as `pods/log`.
- Test permissions with `kubectl auth can-i` and impersonation.

## Explanation

A **role** lists permissions. A **binding** gives a role to someone. Each comes in two sizes:

| Role | Binding | Result |
| --- | --- | --- |
| Role | RoleBinding | Permissions in **one namespace** |
| ClusterRole | RoleBinding | The same reusable list, but granted in **one namespace** only |
| ClusterRole | ClusterRoleBinding | Permissions in **every namespace**, and on cluster-wide resources such as nodes |

A rule combines API groups, resources, and verbs:

```yaml
- apiGroups: ["apps"]          # "" is the core group: pods, services, configmaps, secrets
  resources: ["deployments"]   # always plural; "pods/log" and "pods/exec" are separate resources
  verbs: ["get", "list", "watch", "patch"]
```

Three facts explain most surprises:

- **RBAC only allows.** There is no "deny" rule. Permissions from several bindings add up, so you cannot remove one with
  another role.
- **`list` and `watch` return whole objects.** Allowing `list` on Secrets shows every value, even without `get`.
- **A binding cannot change its role.** `roleRef` is immutable: delete the binding and create a new one.

To find the group and the verbs of a resource, ask the cluster:

```bash
kubectl api-resources --api-group=apps -o wide | cut -c1-150
```

```text
NAME                  SHORTNAMES   APIVERSION   NAMESPACED   KIND                 VERBS                                                        CATEGOR
controllerrevisions                apps/v1      true         ControllerRevision   create,delete,deletecollection,get,list,patch,update,watch
daemonsets            ds           apps/v1      true         DaemonSet            create,delete,deletecollection,get,list,patch,update,watch   all
deployments           deploy       apps/v1      true         Deployment           create,delete,deletecollection,get,list,patch,update,watch   all
replicasets           rs           apps/v1      true         ReplicaSet           create,delete,deletecollection,get,list,patch,update,watch   all
statefulsets          sts          apps/v1      true         StatefulSet          create,delete,deletecollection,get,list,patch,update,watch   all
```

## Example

This lesson continues in the `team-catalog` namespace, with the `api-client` Pod from [lesson 1](01-who-is-calling-the-api.md).

### A role for the developers

Start from what the team does: look at the application, read its logs, and release it.
[`examples/rbac/developer.yaml`](examples/rbac/developer.yaml) turns that into three rules, and binds them to the **group**
`catalog-developers`:

```bash
kubectl apply -n team-catalog -f 06-cluster-security/03-advanced/examples/rbac/developer.yaml
kubectl describe role developer -n team-catalog
```

```text
role.rbac.authorization.k8s.io/developer created
rolebinding.rbac.authorization.k8s.io/developer created
Name:         developer
Labels:       <none>
Annotations:  <none>
PolicyRule:
  Resources         Non-Resource URLs  Resource Names  Verbs
  ---------         -----------------  --------------  -----
  deployments.apps  []                 []              [get list watch create update patch delete]
  configmaps        []                 []              [get list watch]
  events            []                 []              [get list watch]
  pods/log          []                 []              [get list watch]
  pods              []                 []              [get list watch]
  services          []                 []              [get list watch]
  replicasets.apps  []                 []              [get list watch]
```

You have no user called Ana, but as an administrator you may **impersonate** one. `--as` and `--as-group` make the API server
check the request as if she had sent it:

```bash
kubectl auth can-i create deployments -n team-catalog --as=ana --as-group=catalog-developers
kubectl auth can-i get pods/log -n team-catalog --as=ana --as-group=catalog-developers
kubectl auth can-i get secrets -n team-catalog --as=ana --as-group=catalog-developers
kubectl auth can-i create pods/exec -n team-catalog --as=ana --as-group=catalog-developers
kubectl auth can-i create deployments -n default --as=ana --as-group=catalog-developers
```

```text
yes
yes
no
no
no
```

Two yes and three no. Test the **no** answers as carefully as the yes answers: a role that allows too much never
produces an error, so nobody reports it. Impersonation works for real commands too:

```bash
kubectl get pods -n team-catalog --as=ana --as-group=catalog-developers
kubectl get pods -n kube-system --as=ana --as-group=catalog-developers
```

```text
NAME         READY   STATUS    RESTARTS   AGE
api-client   1/1     Running   0          44s
Error from server (Forbidden): pods is forbidden: User "ana" cannot list resource "pods" in API group "" in the namespace "kube-system"
```

### A role for one application

The `api-client` application needs one ConfigMap. [`examples/rbac/api-client.yaml`](examples/rbac/api-client.yaml)
allows `get` on that name only:

```bash
kubectl apply -n team-catalog -f 06-cluster-security/03-advanced/examples/rbac/api-client.yaml
kubectl exec -n team-catalog api-client -- sh -c '
  cd /var/run/secrets/kubernetes.io/serviceaccount
  API=https://kubernetes.default.svc/api/v1/namespaces/team-catalog/configmaps
  for url in $API/shop-settings $API/kube-root-ca.crt $API; do
    curl -s -o /dev/null -w "%{http_code} $url\n" --cacert ca.crt -H "Authorization: Bearer $(cat token)" $url
  done'
```

```text
configmap/shop-settings created
role.rbac.authorization.k8s.io/read-shop-settings created
rolebinding.rbac.authorization.k8s.io/read-shop-settings created
200 https://kubernetes.default.svc/api/v1/namespaces/team-catalog/configmaps/shop-settings
403 https://kubernetes.default.svc/api/v1/namespaces/team-catalog/configmaps/kube-root-ca.crt
403 https://kubernetes.default.svc/api/v1/namespaces/team-catalog/configmaps
```

The same request that failed in lesson 1 now works for `shop-settings`, without restarting the Pod: permissions are
checked on every request. Listing is still refused, because `resourceNames` cannot limit a plain `list`.

### Reuse a ClusterRole in one namespace

Kubernetes ships ClusterRoles for common needs: `view`, `edit`, `admin`, and `cluster-admin`. Give the support team
read access to this namespace only:

```bash
kubectl create rolebinding support-view -n team-catalog --clusterrole=view --group=shop-support
kubectl auth can-i list pods -n team-catalog --as=sam --as-group=shop-support
kubectl auth can-i list pods -n default --as=sam --as-group=shop-support
kubectl auth can-i list secrets -n team-catalog --as=sam --as-group=shop-support
```

```text
rolebinding.rbac.authorization.k8s.io/support-view created
yes
no
no
```

`view` leaves Secrets out on purpose. `edit` includes them, which surprises many teams. If you had used
`kubectl create clusterrolebinding`, Sam could read every namespace.

Remove this binding, and keep the rest for lesson 3:

```bash
kubectl delete rolebinding support-view -n team-catalog
```

> **In production:** bind to groups instead of people, keep roles in Git next to the application, and avoid `*` in verbs
> and resources: it also allows whatever a future version or a new operator adds.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--least-privilege-with-rbac).

## Further reading

- [Using RBAC authorization](https://kubernetes.io/docs/reference/access-authn-authz/rbac/), from the official documentation.
- [Checking API access](https://kubernetes.io/docs/reference/access-authn-authz/authorization/#checking-api-access).
