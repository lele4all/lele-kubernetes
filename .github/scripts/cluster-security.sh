#!/usr/bin/env bash
# Checks the 06-cluster-security examples on a running Kind cluster: what must be allowed is allowed, and what must be
# refused is refused. A dry run only proves that a manifest is valid, not that it protects anything.
set -euo pipefail

examples=06-cluster-security/03-advanced/examples
ns=team-catalog
ana=(--as=ana --as-group=catalog-developers)
app=(--as=system:serviceaccount:${ns}:api-client)
failed=0

# expect <yes|no> <description> <kubectl auth can-i arguments...>
expect() {
  local want=$1 description=$2 got
  shift 2
  got=$(kubectl auth can-i "$@" 2>/dev/null || true)
  if [ "${got}" = "${want}" ]; then
    echo "ok    ${description}: ${got}"
  else
    echo "FAIL  ${description}: expected ${want}, got '${got}'"
    failed=1
  fi
}

kubectl create namespace "${ns}"
kubectl apply -n "${ns}" -f "${examples}/identity/" -f "${examples}/rbac/"
kubectl wait -n "${ns}" --for=condition=Ready pod --all --timeout=180s

echo "--- Developers"
expect yes "create Deployments" create deployments -n "${ns}" "${ana[@]}"
expect yes "read logs" get pods/log -n "${ns}" "${ana[@]}"
expect no "read Secrets" get secrets -n "${ns}" "${ana[@]}"
expect no "list Secrets" list secrets -n "${ns}" "${ana[@]}"
expect no "open a shell in a Pod" create pods/exec -n "${ns}" "${ana[@]}"
expect no "change roles" create roles -n "${ns}" "${ana[@]}"
expect no "work in another namespace" create deployments -n default "${ana[@]}"

echo "--- The api-client application"
expect yes "read its ConfigMap" get configmaps/shop-settings -n "${ns}" "${app[@]}"
expect no "read another ConfigMap" get configmaps/kube-root-ca.crt -n "${ns}" "${app[@]}"
expect no "list ConfigMaps" list configmaps -n "${ns}" "${app[@]}"
expect no "read Secrets" get secrets -n "${ns}" "${app[@]}"

echo "--- Tokens"
token=/var/run/secrets/kubernetes.io/serviceaccount/token
if kubectl exec -n "${ns}" api-client -- test -s "${token}"; then
  echo "ok    api-client has a token"
else
  echo "FAIL  api-client has no token"
  failed=1
fi
if kubectl exec -n "${ns}" web-no-token -- test ! -e "${token}"; then
  echo "ok    web-no-token has no token"
else
  echo "FAIL  web-no-token has a token, or could not be checked"
  failed=1
fi

exit "${failed}"
