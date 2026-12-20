#!/usr/bin/env bash
# TEMPORARY: runs every command of 02-workloads levels 00-02 and prints a transcript. Removed before merge.
set -u
run() { echo; echo "\$ $*"; bash -c "$*" 2>&1; echo "[exit $?]"; }
section() { echo; echo "################ $* ################"; }
cd "$GITHUB_WORKSPACE" || exit 1
curl -sSfLo /tmp/kind "https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64"
curl -sSfLo /tmp/kubectl "https://dl.k8s.io/release/v1.37.4/bin/linux/amd64/kubectl"
sudo install -m 0755 /tmp/kind /usr/local/bin/kind; sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
B=02-workloads
P1=01-cluster-basics/01-beginner/examples/pod-web.yaml
kind create cluster --config kind/single-node.yaml > /dev/null 2>&1
kubectl wait --for=condition=Ready nodes --all --timeout=120s > /dev/null
podname() { kubectl get pods -l "$1" -o jsonpath='{.items[0].metadata.name}'; }

I=$B/02-intermediate/examples
S=$I/rollouts/shop-web.yaml; C=$I/probes/catalog-web.yaml; J=$I/jobs; DS=$I/daemonsets/node-agent.yaml
M=$I/resources/memory-hog.yaml

section "00 exercise"
python3 - <<'PY'
import re
s=open('02-workloads/00-prerequisites/exercises/README.md').read()
open('/tmp/toolbox.yaml','w').write(re.search(r"```yaml\n(.*?)```", s, re.S).group(1))
PY
run 'kubectl apply -f /tmp/toolbox.yaml'
run 'kubectl wait --for=condition=Ready pod/toolbox --timeout=120s'
run 'kubectl exec toolbox -- id'
run 'kubectl get pods -l app=toolbox'
run 'kubectl delete -f /tmp/toolbox.yaml'

section "02 ex1 release via file"
run "cp $S /tmp/shop-web.yaml"
run "kubectl apply -f /tmp/shop-web.yaml"
run 'kubectl rollout status deployment/shop-web'
python3 - <<'PY'
p='/tmp/shop-web.yaml'; s=open(p).read()
s=s.replace("nginx-unprivileged:1.30-alpine","nginx-unprivileged:1.31-alpine")
s=s.replace("metadata:\n  name: shop-web\n","metadata:\n  name: shop-web\n  annotations:\n    kubernetes.io/change-cause: Upgrade nginx to 1.31\n",1)
open(p,'w').write(s)
PY
run "diff $S /tmp/shop-web.yaml"
run 'kubectl diff -f /tmp/shop-web.yaml | grep "^[-+] "'
run 'kubectl apply -f /tmp/shop-web.yaml'
run 'kubectl rollout status deployment/shop-web'
run 'kubectl rollout history deployment/shop-web'
run "kubectl apply -f $S"
run 'kubectl rollout status deployment/shop-web'
run 'kubectl rollout history deployment/shop-web'
run "kubectl get deployment shop-web -o jsonpath='{.spec.template.spec.containers[0].image}{\"\\n\"}'"
run "kubectl delete -f $S"

section "02 ex2 probes"
run "kubectl apply -f $C"
run 'kubectl rollout status deployment/catalog-web'
run 'kubectl scale deployment catalog-web --replicas=3'
run 'kubectl rollout status deployment/catalog-web'
run "for p in \$(kubectl get pods -l app=catalog-web -o name); do kubectl exec \$p -- rm /tmp/ready; done"
run 'sleep 8; kubectl get pods -l app=catalog-web; kubectl get deployment catalog-web'
run "for p in \$(kubectl get pods -l app=catalog-web -o name); do kubectl exec \$p -- touch /tmp/ready; done"
run 'sleep 8; kubectl get deployment catalog-web'
run "kubectl delete -f $C"

section "02 ex3 resources"
sed 's/memory: 32Mi/memory: 64Mi/' $M > /tmp/memory-ok.yaml
run 'grep -B1 -A2 "limits:" /tmp/memory-ok.yaml'
run 'kubectl apply -f /tmp/memory-ok.yaml'
run 'kubectl wait --for=condition=Ready pod/memory-hog --timeout=120s'
run 'sleep 3; kubectl logs memory-hog'
run "kubectl get pod memory-hog -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass,RESTARTS:.status.containerStatuses[0].restartCount"
run 'kubectl delete -f /tmp/memory-ok.yaml'

section "02 ex4 jobs"
sed -e 's/completions: 3/completions: 5/' -e 's/parallelism: 2/parallelism: 5/' -e 's/name: catalog-export$/name: catalog-export-fast/' $J/catalog-export.yaml > /tmp/export-5.yaml
run 'grep -E "^  name:|completions:|parallelism:" /tmp/export-5.yaml'
run 'kubectl apply -f /tmp/export-5.yaml'
run 'kubectl get pods -l job-name=catalog-export-fast'
run 'kubectl wait --for=condition=Complete job/catalog-export-fast --timeout=120s'
run 'kubectl get job catalog-export-fast'
run 'kubectl delete -f /tmp/export-5.yaml'

section "02 ex5 daemonset"
run 'kind create cluster --config kind/multi-node.yaml > /dev/null 2>&1; echo created'
run 'kubectl wait --for=condition=Ready nodes --all --timeout=180s --context kind-lele-multi'
run "kubectl apply -f $DS --context kind-lele-multi"
run 'kubectl rollout status daemonset/node-agent --context kind-lele-multi'
run "cp $DS /tmp/node-agent.yaml"
sed -i '/^    spec:$/a\      tolerations:\n        - key: node-role.kubernetes.io/control-plane\n          operator: Exists\n          effect: NoSchedule' /tmp/node-agent.yaml
run 'grep -B1 -A4 "tolerations:" /tmp/node-agent.yaml'
run 'kubectl apply -f /tmp/node-agent.yaml --context kind-lele-multi'
run 'kubectl rollout status daemonset/node-agent --context kind-lele-multi'
run 'kubectl get daemonset node-agent --context kind-lele-multi'
run 'kubectl get pods -l app=node-agent -o wide --context kind-lele-multi'
run 'kind delete cluster --name lele-multi'
run 'kubectl config current-context'
run 'kubectl config use-context kind-lele'
run 'kubectl get nodes'

section "challenge broken"
Z=$B/02-intermediate/challenges/zero-downtime
run "kubectl apply -f $Z/"
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'kubectl wait --for=condition=Ready pod/traffic --timeout=120s'
run 'sleep 5; kubectl logs traffic | tail -n 3'
B0=$(kubectl logs traffic | grep -c FAIL)
run 'kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine'
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'sleep 5; kubectl get pods'
B1=$(kubectl logs traffic | grep -c FAIL)
echo "FAIL during broken rollout: $((B1-B0))"
run 'kubectl logs traffic | grep FAIL | head -n 3'
run 'kubectl logs traffic | grep FAIL | tail -n 1'
run "kubectl delete -f $Z/"
section "challenge fixed (verification only)"
python3 - "$Z/shop-web.yaml" <<'PY'
import sys
s=open(sys.argv[1]).read()
s=s.replace("""  strategy:
    type: Recreate
""","""  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
""")
s=s.replace("""          resources:""","""          readinessProbe:
            httpGet:
              path: /
              port: 8080
            periodSeconds: 2
          lifecycle:
            preStop:
              exec:
                command: ["sleep", "5"]
          resources:""",1)
open('/tmp/fixed-shop-web.yaml','w').write(s)
PY
run 'kubectl apply -f /tmp/fixed-shop-web.yaml'
run "kubectl apply -f $Z/traffic.yaml"
run 'kubectl rollout status deployment/shop-web --timeout=120s'
run 'kubectl wait --for=condition=Ready pod/traffic --timeout=120s'
run 'sleep 5'
F0=$(kubectl logs traffic | grep -c FAIL)
run 'kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine'
run 'kubectl rollout status deployment/shop-web --timeout=180s'
run 'sleep 5'
F1=$(kubectl logs traffic | grep -c FAIL)
echo "FAIL during fixed rollout: $((F1-F0)); OK lines: $(kubectl logs traffic | grep -c OK)"
run 'kubectl delete -f /tmp/fixed-shop-web.yaml'
run "kubectl delete -f $Z/traffic.yaml"
run 'kind delete cluster --name lele'
