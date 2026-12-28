# Exercises — 03 Advanced

One exercise per lesson. Try each one before you open the solution. All of them use the `kind-lele` cluster and the
`team-catalog` namespace from [lesson 1](../01-who-is-calling-the-api.md). Token values, ages, and Pod names will differ.

## Exercise 1 — Who is calling the API?

Lesson: [Who is calling the API?](../01-who-is-calling-the-api.md)

A nightly job will send reports to a partner. It runs outside the cluster and must prove who it is with a token.

1. Create a ServiceAccount called `reports` whose Pods get no token by default.
2. Run a Pod called `reports` with this account (`alpine:3.25`, `sleep 600`), and prove that it has no token.
3. Create a token for the account that lasts 10 minutes, without any Pod, and read from its claims who it belongs to and
   how many seconds it lives.
4. Ask for a token that lasts one minute. What happens?

<details>
<summary>Solution</summary>

```bash
kubectl apply -n team-catalog -f - <<'EOF'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: reports
automountServiceAccountToken: false
---
apiVersion: v1
kind: Pod
metadata:
  name: reports
spec:
  serviceAccountName: reports
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
    - name: reports
      image: alpine:3.25
      command: ["sleep", "600"]
      resources:
        requests: {cpu: 10m, memory: 16Mi}
        limits: {cpu: 50m, memory: 32Mi}
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities:
          drop: ["ALL"]
EOF
kubectl wait -n team-catalog --for=condition=Ready pod/reports --timeout=120s
kubectl exec -n team-catalog reports -- ls /var/run/secrets/kubernetes.io/serviceaccount
```

```text
serviceaccount/reports created
pod/reports created
pod/reports condition met
ls: /var/run/secrets/kubernetes.io/serviceaccount: No such file or directory
command terminated with exit code 1
```

The Pod says nothing about tokens, so the ServiceAccount's setting applies. Now a token without a Pod:

```bash
kubectl create token reports -n team-catalog --duration=10m \
  | cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null > /tmp/claims.json
grep -oE '"sub":"[^"]*"' /tmp/claims.json
echo "lives $(( $(grep -oE '"exp":[0-9]+' /tmp/claims.json | cut -d: -f2) - $(grep -oE '"iat":[0-9]+' /tmp/claims.json | cut -d: -f2) )) seconds"
kubectl create token reports -n team-catalog --duration=1m
```

```text
"sub":"system:serviceaccount:team-catalog:reports"
lives 600 seconds
error: failed to create token: TokenRequest.authentication.k8s.io "" is invalid: spec.expirationSeconds: Invalid value: 60: may not specify a duration less than 10 minutes
```

Ten minutes is the shortest life Kubernetes accepts. Nobody can take a token back before it expires, except by deleting the
ServiceAccount, so ask for the shortest one that works.

```bash
kubectl delete -n team-catalog pod/reports serviceaccount/reports
rm /tmp/claims.json
```

</details>

## Exercise 2 — Least privilege with RBAC

Lesson: [Least privilege with RBAC](../02-least-privilege-with-rbac.md)

The delivery pipeline of the catalog changes the image of one Deployment, `web`, and does nothing else.

1. Create the Deployment: `kubectl create deployment web -n team-catalog --image=nginxinc/nginx-unprivileged:1.30-alpine`.
2. Create a ServiceAccount `pipeline`, and the smallest Role that lets it run
   `kubectl set image deployment/web nginx-unprivileged=nginxinc/nginx-unprivileged:1.31-alpine`. Which verbs do you need?
3. Prove that it can change the image, and that it can neither delete `web`, nor change another Deployment, nor read
   Secrets.
4. Can the pipeline still do harm with this Role?

<details>
<summary>Solution</summary>

`kubectl set image` reads the Deployment and then patches it: `get` and `patch`.

```bash
kubectl create deployment web -n team-catalog --image=nginxinc/nginx-unprivileged:1.30-alpine
kubectl create serviceaccount pipeline -n team-catalog
kubectl create role pipeline -n team-catalog --verb=get,patch --resource=deployments.apps --resource-name=web
kubectl create rolebinding pipeline -n team-catalog --role=pipeline --serviceaccount=team-catalog:pipeline
```

```text
deployment.apps/web created
serviceaccount/pipeline created
role.rbac.authorization.k8s.io/pipeline created
rolebinding.rbac.authorization.k8s.io/pipeline created
```

```bash
PIPELINE=system:serviceaccount:team-catalog:pipeline
kubectl set image deployment/web nginx-unprivileged=nginxinc/nginx-unprivileged:1.31-alpine -n team-catalog --as=$PIPELINE
kubectl delete deployment web -n team-catalog --as=$PIPELINE
kubectl auth can-i patch deployment/other -n team-catalog --as=$PIPELINE
kubectl auth can-i get secrets -n team-catalog --as=$PIPELINE
```

```text
deployment.apps/web image updated
Error from server (Forbidden): deployments.apps "web" is forbidden: User "system:serviceaccount:team-catalog:pipeline" cannot delete resource "deployments" in API group "apps" in the namespace "team-catalog"
no
no
```

Question 4: yes. `patch` covers the whole Deployment, not only the image. The pipeline could set zero replicas, run any
image, or mount any Secret of the namespace. RBAC cannot look inside an object. Checking its content is the job of
admission policies.

```bash
kubectl delete -n team-catalog deployment/web rolebinding/pipeline role/pipeline serviceaccount/pipeline
```

</details>

## Exercise 3 — When RBAC is not enough

Lesson: [When RBAC is not enough](../03-when-rbac-is-not-enough.md)

Someone wrote this role for the support team, "so they can look at problems". Support says it works well.

```yaml
rules:
  - apiGroups: [""]
    resources: ["pods", "pods/log", "pods/exec"]
    verbs: ["*"]
```

1. Without running anything, list what a support engineer could do with it that has nothing to do with looking.
2. Create it as `support` for the group `shop-support`, and use it as `sam` to print the token of the `api-client` Pod's
   ServiceAccount (show only its first 10 characters).
3. Replace it with a role that lets support look at Pods, logs, and events. Prove that the attack no longer works.

<details>
<summary>Solution</summary>

1. Delete any Pod, create Pods that mount any Secret or use any ServiceAccount of the namespace, and run commands inside every
   container, with everything it can reach.

```bash
kubectl create role support -n team-catalog --verb='*' --resource=pods,pods/log,pods/exec
kubectl create rolebinding support -n team-catalog --role=support --group=shop-support
kubectl exec -n team-catalog api-client --as=sam --as-group=shop-support -- head -c 10 /var/run/secrets/kubernetes.io/serviceaccount/token; echo
```

```text
role.rbac.authorization.k8s.io/support created
rolebinding.rbac.authorization.k8s.io/support created
eyJhbGciOi
```

With the full token, Sam becomes `api-client` and gets every permission of that application.

```bash
kubectl delete role support -n team-catalog
kubectl create role support -n team-catalog --verb=get,list,watch --resource=pods,pods/log,events
kubectl exec -n team-catalog api-client --as=sam --as-group=shop-support -- head -c 10 /var/run/secrets/kubernetes.io/serviceaccount/token
kubectl get pod api-client -n team-catalog --as=sam --as-group=shop-support
```

```text
role.rbac.authorization.k8s.io "support" deleted from team-catalog namespace
role.rbac.authorization.k8s.io/support created
error: unable to upgrade connection: pods "api-client" is forbidden: User "sam" cannot create resource "pods/exec" in API group "" in the namespace "team-catalog"
NAME         READY   STATUS    RESTARTS   AGE
api-client   1/1     Running   0          66s
```

The binding still points to the name `support`, so the new Role takes effect at once. That is also a risk: whoever can edit
a Role changes the permissions of everyone bound to it.

Clean up the exercises and the namespace:

```bash
kubectl delete namespace team-catalog
```

</details>
