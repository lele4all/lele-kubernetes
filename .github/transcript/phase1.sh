#!/usr/bin/env bash
# TEMPORARY: runs every command of 01-cluster-basics levels 00-02 and prints a transcript.
# Removed before the pull request is merged.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
B=01-cluster-basics

section "00-3 install"
run "docker info --format '{{.CgroupVersion}}'"
run "docker version --format '{{.Server.Version}}'"
mkdir -p /tmp/install && cd /tmp/install || exit 1
run 'curl -LO "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"'
run 'curl -LO "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl.sha256"'
run 'echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check'
run 'sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl'
run 'kubectl version --client'
run 'curl -Lo kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"'
run 'curl -Lo kind.sha256sum "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64.sha256sum"'
run 'cat kind.sha256sum'
run 'echo "$(cut -d " " -f 1 kind.sha256sum)  kind" | sha256sum --check'
run 'sudo install -o root -g root -m 0755 kind /usr/local/bin/kind'
run 'kind version'
cd "$GITHUB_WORKSPACE" || exit 1
run 'kind create cluster --config kind/single-node.yaml'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=120s'
run 'kubectl cluster-info'
run 'kubectl get nodes'
run 'docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"'
run "kubectl apply --dry-run=server -f $B/00-prerequisites/examples/shop-settings.yaml"
cat > /tmp/bad.yaml <<'YAML'
apiVersion: v1
kind: ConfigMap
metadata:
  name: bad-indentation
data:
  SHOP_NAME: LeLe Shop
   PAGE_SIZE: "20"
YAML
run 'cat /tmp/bad.yaml'
run 'kubectl apply --dry-run=server -f /tmp/bad.yaml'
cat > /tmp/number.yaml <<'YAML'
apiVersion: v1
kind: ConfigMap
metadata:
  name: unquoted-number
data:
  PAGE_SIZE: 20
YAML
run 'kubectl apply --dry-run=server -f /tmp/number.yaml'
run 'kind delete cluster --name lele'
run 'kind create cluster --config kind/single-node.yaml'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=120s'

section "01-1 what is kubernetes"
run 'kubectl get nodes -o wide'
run 'kubectl get pods -n kube-system'
run 'docker exec lele-control-plane crictl ps'
run 'kubectl api-resources | head -n 15'
run 'kubectl get --raw /readyz?verbose | tail -n 5'

section "01-2 first pod"
run 'kubectl run web --image=nginxinc/nginx-unprivileged:1.30-alpine --port=8080'
run 'kubectl get pods'
run 'kubectl wait --for=condition=Ready pod/web --timeout=120s'
run 'kubectl get pods'
run '(kubectl port-forward pod/web 8080:8080 > /tmp/pf.log 2>&1 &) ; sleep 3; curl -sI http://127.0.0.1:8080 | head -n 3; cat /tmp/pf.log; pkill -f "port-forward pod/web"'
run '(kubectl port-forward pod/web 8080:8080 > /tmp/pf2.log 2>&1 &) ; sleep 3; curl -s http://localhost:8080 | head -n 4; cat /tmp/pf2.log; pkill -f "port-forward pod/web"'
run 'kubectl delete pod web'
run 'kubectl get pods'
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml"
run 'kubectl wait --for=condition=Ready pod/web --timeout=120s'
run 'kubectl get pods'
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml"

section "01-3 everyday kubectl"
run 'kubectl get pod web -o wide'
run 'kubectl get pod web -o yaml | head -n 25'
run "kubectl get pod web -o jsonpath='{.status.podIP}{\"\\n\"}'"
run "kubectl get pod web -o jsonpath='{.spec.containers[0].image}{\"\\n\"}'"
run 'kubectl get pods -o custom-columns=NAME:.metadata.name,IMAGE:.spec.containers[0].image,NODE:.spec.nodeName'
run 'kubectl describe pod web'
run 'kubectl logs web'
run 'kubectl logs web --tail=2'
run 'kubectl exec web -- nginx -v'
run 'kubectl exec web -- id'
run 'kubectl exec web -- touch /test.txt'
run 'kubectl exec web -- sh -c "echo hello > /tmp/test.txt && cat /tmp/test.txt"'
run 'kubectl explain pod.spec.containers.resources | head -n 20'
run 'kubectl get events --sort-by=.lastTimestamp | tail -n 8'
run "kubectl delete -f $B/01-beginner/examples/pod-web.yaml"

section "01-4 namespaces"
run 'kubectl get namespaces'
run 'kubectl get pods -n kube-system | head -n 4'
run "kubectl apply -f $B/01-beginner/examples/namespaces.yaml"
run 'kubectl get namespaces --show-labels'
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml -n shop-dev"
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml -n shop-test"
kubectl wait --for=condition=Ready pod/web -n shop-dev --timeout=120s >/dev/null; kubectl wait --for=condition=Ready pod/web -n shop-test --timeout=120s >/dev/null
run 'kubectl get pods'
run 'kubectl get pods -n shop-dev'
run 'kubectl get pods --all-namespaces | grep -E "NAMESPACE|shop-"'
run 'kubectl create namespace shop-dev'
run "kubectl delete -f $B/01-beginner/examples/namespaces.yaml"
run 'kubectl get pods -A | grep shop- || echo "no shop Pods left"'

section "01 exercises"
run 'kubectl run hello --image=alpine:3.25 -- sleep 3600'
run 'kubectl wait --for=condition=Ready pod/hello --timeout=120s'
run 'kubectl get pod hello -o wide'
run 'kubectl exec hello -- cat /etc/alpine-release'
run 'kubectl delete pod hello'
run "kubectl get pods -n kube-system -l k8s-app=kube-dns -o jsonpath='{.items[0].spec.containers[0].image}{\"\\n\"}'"
run "kubectl get pods -n kube-system -o custom-columns=NAME:.metadata.name,NODE:.spec.nodeName"
run 'kubectl create namespace practice'
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml -n practice"
run 'kubectl wait --for=condition=Ready pod/web -n practice --timeout=120s'
run 'kubectl logs web -n practice | tail -n 3'
run 'kubectl delete namespace practice'
run 'kubectl run oops --image=nginx:1.30-alpine'
run 'sleep 10; kubectl get pod oops'
run 'kubectl delete pod oops'

section "02-1 labels"
run "kubectl apply -f $B/02-intermediate/examples/labels/pods.yaml"
run 'kubectl wait --for=condition=Ready pod --all --timeout=120s'
run 'kubectl get pods --show-labels'
run 'kubectl get pods -l app=web'
run 'kubectl get pods -l app=web,env=prod'
run "kubectl get pods -l 'env in (dev,test)'"
run "kubectl get pods -l 'tier!=frontend'"
run 'kubectl get pods -L app,env'
run 'kubectl label pod web-dev owner=shop-team'
run 'kubectl label pod web-dev env=test'
run 'kubectl label pod web-dev env=test --overwrite'
run 'kubectl label pod web-dev owner-'
run 'kubectl get pods -L app,env,owner'
run 'kubectl annotate pod web-dev lele4all.github.io/ticket="SHOP-42"'
run "kubectl get pod web-dev -o jsonpath='{.metadata.annotations}{\"\\n\"}'"
run 'kubectl delete pods -l app=web'
run 'kubectl get pods'
run "kubectl delete -f $B/02-intermediate/examples/labels/pods.yaml --ignore-not-found"

section "02-2 declarative"
F=$B/02-intermediate/examples/declarative/catalog-pod.yaml
run "kubectl create -f $F"
run "kubectl create -f $F"
run "kubectl delete -f $F"
run "kubectl apply -f $F"
run "kubectl apply -f $F"
run "kubectl diff -f $F; echo \"diff exit code: \$?\""
cp "$F" /tmp/catalog-pod.yaml.orig
sed -i 's/version: "1"/version: "2"/' "$F"
run "kubectl diff -f $F; echo \"diff exit code: \$?\""
run "kubectl apply -f $F"
run 'kubectl get pod catalog -L version'
sed -i 's/memory: 64Mi/memory: 128Mi/' "$F"
run "kubectl apply -f $F"
cp /tmp/catalog-pod.yaml.orig "$F"
run "kubectl get pod catalog -o jsonpath='{.metadata.annotations.kubectl\\.kubernetes\\.io/last-applied-configuration}' | head -c 200; echo"
run 'kubectl apply -f 01-cluster-basics/02-intermediate/examples/declarative/'
run "kubectl delete -f $F"
run "kubectl delete -f $F"
run "kubectl delete -f $F --ignore-not-found"

section "02-3 contexts"
run 'kind create cluster --config kind/single-node.yaml --name lele-2'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=120s --context kind-lele-2'
run 'kind get clusters'
run 'kubectl config get-contexts'
run 'kubectl config current-context'
run 'kubectl config use-context kind-lele'
run 'kubectl get nodes'
run 'kubectl get nodes --context kind-lele-2'
run 'kubectl config set-context --current --namespace=kube-system'
run 'kubectl get pods | head -n 3'
run 'kubectl config set-context --current --namespace=default'
run 'kubectl config view --minify'
run 'ls -l ~/.kube/config'
run 'kind delete cluster --name lele-2'
run 'kubectl config get-contexts'

section "02-4 debugging"
D=$B/02-intermediate/examples/debugging
run "kubectl apply -f $D/"
run 'sleep 45; kubectl get pods'
run 'kubectl describe pod web-typo | sed -n "/^Events:/,\$p"'
run 'kubectl describe pod crash | sed -n "/State:/,/Restart Count:/p"'
run "kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CrashLoopBackOff pod/crash --timeout=120s"
run 'kubectl get pod crash'
run 'kubectl logs crash --previous'
run 'kubectl logs crash'
run 'kubectl describe pod too-big | sed -n "/^Events:/,\$p"'
run "kubectl get pod crash -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}{\"\\n\"}'"
run 'kubectl get events --field-selector involvedObject.name=web-typo'
run 'kubectl describe node lele-control-plane | sed -n -e "/^Allocatable:/,/^System Info/p" -e "/^Allocated resources:/,/^Events:/p"'
run 'kubectl get pods -w --request-timeout=20s 2>&1 | head -n 8'
run "kubectl delete -f $D/"

section "02-5 multi-container"
M=$B/02-intermediate/examples/multi-container
run "kubectl apply -f $M/sidecar.yaml"
run 'kubectl wait --for=condition=Ready pod/status-page --timeout=120s'
run 'kubectl get pod status-page'
run "kubectl get pod status-page -o jsonpath='{.spec.containers[*].name}{\"\\n\"}'"
run 'kubectl logs status-page'
run 'kubectl logs status-page -c nginx | tail -n 3'
run 'kubectl exec status-page -c writer -- cat /html/index.html'
run 'kubectl exec status-page -c nginx -- wget -qO- http://127.0.0.1:8080'
run 'kubectl exec status-page -c writer -- wget -qO- http://127.0.0.1:8080'
run "kubectl apply -f $M/init-container.yaml"
run 'kubectl get pod welcome'
run 'kubectl wait --for=condition=Ready pod/welcome --timeout=120s'
run 'kubectl get pod welcome'
run 'kubectl logs welcome -c prepare'
run 'kubectl exec welcome -- wget -qO- http://127.0.0.1:8080'
run 'kubectl describe pod welcome | sed -n "/^Init Containers:/,/^Containers:/p" | head -n 20'
run "kubectl delete -f $M/"

section "02 exercises"
run "kubectl apply -f $B/02-intermediate/examples/labels/pods.yaml"
run 'kubectl wait --for=condition=Ready pod --all --timeout=120s'
run "kubectl get pods -l 'app in (web,catalog),env=dev'"
run "kubectl get pods -l tier=backend -o name"
run 'kubectl delete pods -l env=dev'
run 'kubectl get pods --show-labels'
run "kubectl delete -f $B/02-intermediate/examples/labels/pods.yaml --ignore-not-found"
run 'kubectl run sleeper --image=alpine:3.25 --command -- sh -c "echo starting; sleep 3; exit 3"'
run "kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CrashLoopBackOff pod/sleeper --timeout=120s"
run 'kubectl get pod sleeper'
run "kubectl get pod sleeper -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}{\"\\n\"}'"
run 'kubectl logs sleeper --previous'
run 'kubectl delete pod sleeper'

section "challenge"
C=$B/02-intermediate/challenges/broken-pods
run "kubectl apply -f $C/"
run 'sleep 60; kubectl get pods'
run 'kubectl describe pod shop-web | sed -n "/^Events:/,\$p"'
run 'kubectl describe pod catalog-import | sed -n "/State:/,/Restart Count:/p"'
run 'kubectl describe pod nightly-report | sed -n "/^Events:/,\$p"'
run "kubectl delete -f $C/"

section "debug apply configured"
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml"
run "kubectl wait --for=condition=Ready pod/web --timeout=120s"
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml -v=8 2>&1 | grep -i -E 'PATCH|Request Body|Response Status' | cut -c1-600"
run "kubectl apply -f $B/01-beginner/examples/pod-web.yaml"
run "kubectl apply -f $B/01-beginner/examples/namespaces.yaml"
run "kubectl apply -f $B/01-beginner/examples/namespaces.yaml"
run "kubectl apply --server-side -f $B/01-beginner/examples/pod-web.yaml --force-conflicts"
run "kubectl delete -f $B/01-beginner/examples/pod-web.yaml -f $B/01-beginner/examples/namespaces.yaml"

section "versions"
run 'kubectl version'
run 'kind delete cluster --name lele'
