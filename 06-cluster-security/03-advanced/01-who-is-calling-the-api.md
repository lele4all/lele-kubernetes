# Who is calling the API?

Everything that happens in a cluster is a request to the API server: your `kubectl apply`, a controller creating a Pod,
an application reading a ConfigMap. Before you can limit what a caller may do, you must know **who** it is. In this
lesson you follow a request through its three checks, give an application its own identity, and take away the
credential that most Pods carry and never use.

## Learning objectives

- Name the three checks every API request passes, and tell which one refused a request from its error message.
- Give an application its own ServiceAccount, and call the API from a Pod with its token.
- Remove the token from Pods that do not call the API.

## Explanation

| Check | Question | When it says no |
| --- | --- | --- |
| **Authentication** | Who are you? | `401 Unauthorized` |
| **Authorization** | May you do this action on this resource? | `403 Forbidden`: `User "..." cannot get resource "..."` |
| **Admission** | Is this object acceptable, and should it be changed first? Only for requests that write | Usually `403 Forbidden`, with the name of the rule that refused it |

This lesson is about the first check. Lessons 2 and 3 cover the second. Lessons 4 to 6, which are planned next, cover the third.

There are two kinds of callers:

| | People (users) | Applications (ServiceAccounts) |
| --- | --- | --- |
| Where they live | Outside Kubernetes. There is no User object: a certificate or an identity provider states the name and groups | An object in a namespace |
| Name seen by the API | Whatever the certificate or provider says, for example `ana` | `system:serviceaccount:<namespace>:<name>` |
| Credential | Client certificate, or a token from the identity provider | A short-lived token, signed by the cluster |

Every namespace has a ServiceAccount called `default`, and a Pod that names none uses it. Unless you say otherwise,
Kubernetes also mounts a token for that account in the Pod. If all your applications share `default`, any permission you
give to one of them is given to all of them.

## Example

Create the cluster if it is not running (`kind create cluster --config kind/single-node.yaml`). This level works in a
namespace for the team that runs the LeLe Shop catalog:

```bash
kubectl create namespace team-catalog
kubectl auth whoami
```

```text
namespace/team-catalog created
ATTRIBUTE                                           VALUE
Username                                            kubernetes-admin
Groups                                              [kubeadm:cluster-admins system:authenticated]
Extra: authentication.kubernetes.io/credential-id   [X509SHA256=8bb43a6d12b22df5d88409edfd79dcbbedf2f8a88fb2083683cc862a5beae96e]
```

On Kind you are `kubernetes-admin`, and the group `kubeadm:cluster-admins` may do anything. That is convenient for
learning, and it hides every permission problem. In the next lessons you will act as someone with less power.

### Call the API from a Pod

[`examples/identity/api-client.yaml`](examples/identity/api-client.yaml) creates a ServiceAccount and a Pod that uses it:

```bash
kubectl apply -n team-catalog -f 06-cluster-security/03-advanced/examples/identity/api-client.yaml
kubectl wait -n team-catalog --for=condition=Ready pod/api-client --timeout=120s
kubectl exec -n team-catalog api-client -- ls /var/run/secrets/kubernetes.io/serviceaccount
```

```text
serviceaccount/api-client created
pod/api-client created
pod/api-client condition met
ca.crt
namespace
token
```

`token` is the credential, `ca.crt` lets the Pod check that it is talking to the real API server, and `namespace` holds
the name of its namespace. First send a request with a token that is not valid:

```bash
kubectl exec -n team-catalog api-client -- sh -c '
  cd /var/run/secrets/kubernetes.io/serviceaccount
  curl -s --cacert ca.crt -H "Authorization: Bearer not-a-real-token" \
    https://kubernetes.default.svc/api/v1/namespaces/team-catalog/configmaps'
```

```text
{
  "kind": "Status",
  "apiVersion": "v1",
  "metadata": {},
  "status": "Failure",
  "message": "Unauthorized",
  "reason": "Unauthorized",
  "code": 401
}
```

`401`: the API server does not know who is calling. Now use the real token:

```bash
kubectl exec -n team-catalog api-client -- sh -c '
  cd /var/run/secrets/kubernetes.io/serviceaccount
  curl -s --cacert ca.crt -H "Authorization: Bearer $(cat token)" \
    https://kubernetes.default.svc/api/v1/namespaces/team-catalog/configmaps'
```

```text
{
  "kind": "Status",
  "apiVersion": "v1",
  "metadata": {},
  "status": "Failure",
  "message": "configmaps is forbidden: User \"system:serviceaccount:team-catalog:api-client\" cannot list resource \"configmaps\" in API group \"\" in the namespace \"team-catalog\"",
  "reason": "Forbidden",
  "details": {
    "kind": "configmaps"
  },
  "code": 403
}
```

`403`: now the API server knows exactly who is calling, and says that this account may not list ConfigMaps. A new
ServiceAccount has almost no permissions. You will give it one in lesson 2.

### What is in the token

The token is a JWT: three base64url parts separated by dots. The middle one holds the claims. Anyone who has the
token can read them:

```bash
kubectl exec -n team-catalog api-client -- cat /var/run/secrets/kubernetes.io/serviceaccount/token \
  | cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null | grep -oE '"(sub|aud|pod)":("[^"]*"|\[[^]]*\]|\{[^}]*\})'
```

```text
"aud":["https://kubernetes.default.svc.cluster.local"]
"pod":{"name":"api-client","uid":"d28c123d-9cd1-4459-89e2-fff6bc72aa68"}
"sub":"system:serviceaccount:team-catalog:api-client"
```

The token says who it belongs to (`sub`), which service should accept it (`aud`), and which Pod it was made for. When
that Pod is deleted, the token stops working. The kubelet also replaces the file before the token expires, so
applications must read it again instead of keeping it in memory. A copied token is still useful to an attacker until then.

### Remove the token where nobody needs it

A web server does not call the Kubernetes API. If an attacker takes it over, its token is a free gift.
[`examples/identity/web-no-token.yaml`](examples/identity/web-no-token.yaml) sets `automountServiceAccountToken: false`:

```bash
kubectl apply -n team-catalog -f 06-cluster-security/03-advanced/examples/identity/web-no-token.yaml
kubectl wait -n team-catalog --for=condition=Ready pod/web-no-token --timeout=120s
kubectl exec -n team-catalog web-no-token -- ls /var/run/secrets/kubernetes.io/serviceaccount
```

```text
pod/web-no-token created
pod/web-no-token condition met
ls: /var/run/secrets/kubernetes.io/serviceaccount: No such file or directory
command terminated with exit code 1
```

The setting exists in two places. On the **ServiceAccount** it is the default for every Pod that uses the account; on
the **Pod** it wins over the ServiceAccount. The `api-client` example uses both: the account says no, and the one Pod that
needs the token says yes.

Which Pods in the namespace still carry a token? Look for the volume Kubernetes adds:

```bash
kubectl get pods -n team-catalog -o custom-columns='POD:.metadata.name,ACCOUNT:.spec.serviceAccountName,TOKEN_VOLUME:.spec.volumes[*].projected.sources[*].serviceAccountToken.path'
```

```text
POD            ACCOUNT      TOKEN_VOLUME
api-client     api-client   token
web-no-token   default      <none>
```

You did not write that volume. An admission step added it when the Pod was created, which is why the third check can
also **change** an object, not only refuse it.

Delete the web server, and keep the namespace and `api-client` for the next lessons:

```bash
kubectl delete pod -n team-catalog web-no-token
```

> **In production:** one ServiceAccount per application, no token unless the application calls the API, and an identity
> provider (OIDC) for people instead of shared certificates. A client certificate cannot be revoked in Kubernetes: it
> works until it expires.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--who-is-calling-the-api).

## Further reading

- [Controlling access to the Kubernetes API](https://kubernetes.io/docs/concepts/security/controlling-access/), from the official documentation.
- [Service accounts](https://kubernetes.io/docs/concepts/security/service-accounts/).
- [Configure service accounts for Pods](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/).
