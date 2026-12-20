# Requests, limits, and quality-of-service classes

Every Pod in this repository sets `resources`. This lesson explains what the two halves do, which is one of the most
misunderstood parts of Kubernetes: **requests** decide where a Pod can run, **limits** decide what happens when it uses
too much. Together they also decide which Pods are evicted first when a node runs short of memory.

## Learning objectives

- Explain how the scheduler uses requests, and how the kubelet enforces CPU and memory limits.
- Name the three quality-of-service classes, and tell which one a Pod gets from its resources.
- Read a node's allocated resources, and recognize and fix an OOM kill.

## Explanation

```yaml
resources:
  requests:
    cpu: 50m        # 50 millicores = 5% of one CPU core
    memory: 32Mi    # 32 mebibytes
  limits:
    cpu: 200m
    memory: 64Mi
```

| | Requests | Limits |
| --- | --- | --- |
| Used by | The **scheduler**, when it places the Pod | The **kubelet** and the kernel, while the container runs |
| Meaning | Reserve this much on a node for me | Never let me use more than this |
| CPU above it | Allowed when the node has spare CPU | **Throttled**: the container runs slower |
| Memory above it | Allowed, but the Pod becomes a candidate for eviction when the node is short of memory | **OOM-killed**: exit code 137, reason `OOMKilled` |

CPU is *compressible*: using too much only slows you down. Memory is not: the only way to take memory back is to kill
the process. This is the cgroup mechanism you used with `docker run --memory` and `--cpus` in `lele-docker`.

### Quality-of-service classes

Kubernetes puts every Pod in a class, computed from its resources. You cannot set it directly.

| Class | Rule | Evicted when the node is short of memory |
| --- | --- | --- |
| **Guaranteed** | Every container sets CPU and memory requests **equal** to its limits | Last |
| **Burstable** | At least one request or limit, but not Guaranteed | After BestEffort, starting with Pods using most above their requests |
| **BestEffort** | No requests or limits at all | First |

Without requests, the scheduler thinks a Pod needs nothing, so it can pack too many Pods on one node. That is why every
LeLe example sets requests and limits, and why many clusters reject Pods without them (`06-cluster-security`).

## Example

### One Pod per class

[`examples/resources/qos-classes.yaml`](examples/resources/qos-classes.yaml) runs the same `sleep` container three
times, with equal requests and limits, with smaller requests than limits, and with nothing:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/resources/qos-classes.yaml
kubectl wait --for=condition=Ready pod -l app=qos-demo --timeout=120s
kubectl get pods -l app=qos-demo -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass,CPU_REQUEST:.spec.containers[0].resources.requests.cpu,MEMORY_LIMIT:.spec.containers[0].resources.limits.memory
```

```text
pod/guaranteed created
pod/burstable created
pod/best-effort created
pod/best-effort condition met
pod/burstable condition met
pod/guaranteed condition met
NAME          QOS          CPU_REQUEST   MEMORY_LIMIT
best-effort   BestEffort   <none>        <none>
burstable     Burstable    10m           32Mi
guaranteed    Guaranteed   50m           32Mi
```

### What the node has promised

The node keeps an account of the requests of every Pod on it:

```bash
kubectl describe node lele-control-plane | sed -n '/^Non-terminated Pods:/,/^Allocated resources:/p' | grep -E 'Namespace|default'
```

```text
  Namespace                   Name                                          CPU Requests  CPU Limits  Memory Requests  Memory Limits  Age
  default                     best-effort                                   0 (0%)        0 (0%)      0 (0%)           0 (0%)         2s
  default                     burstable                                     10m (0%)      50m (1%)    16Mi (0%)        32Mi (0%)      2s
  default                     guaranteed                                    50m (1%)      50m (1%)    32Mi (0%)        32Mi (0%)      2s
```

```bash
kubectl describe node lele-control-plane | sed -n '/^Allocated resources:/,/^Events:/p'
```

```text
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests     Limits
  --------           --------     ------
  cpu                1010m (25%)  100m (2%)
  memory             338Mi (2%)   404Mi (2%)
  ephemeral-storage  0 (0%)       0 (0%)
  hugepages-1Gi      0 (0%)       0 (0%)
  hugepages-2Mi      0 (0%)       0 (0%)
Events:
```

The `best-effort` Pod adds nothing to these totals, although it uses memory like the others. Most of the requested CPU
belongs to the cluster's own components in `kube-system`. Your numbers depend on your computer.

These are **promises**, not usage. To see actual usage you need the metrics-server add-on, which Kind does not install:

```bash
kubectl top pods
```

```text
error: Metrics API not available
```

It arrives with autoscaling in level `03-advanced`.

### Over the memory limit

[`examples/resources/memory-hog.yaml`](examples/resources/memory-hog.yaml) loads 48 MB into memory with a 32 MiB limit:

```bash
kubectl apply -f 02-workloads/02-intermediate/examples/resources/memory-hog.yaml
kubectl wait --for=jsonpath='{.status.containerStatuses[0].state.waiting.reason}'=CrashLoopBackOff pod/memory-hog --timeout=120s
kubectl get pod memory-hog
```

```text
pod/memory-hog created
pod/memory-hog condition met
NAME         READY   STATUS             RESTARTS      AGE
memory-hog   0/1     CrashLoopBackOff   1 (15s ago)   42s
```

```bash
kubectl describe pod memory-hog | sed -n '/State:/,/Restart Count:/p'
```

```text
    State:          Waiting
      Reason:       CrashLoopBackOff
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
      Started:      Sun, 20 Dec 2026 22:01:12 +0000
      Finished:     Sun, 20 Dec 2026 22:01:24 +0000
    Ready:          False
    Restart Count:  1
```

`OOMKilled` and exit code `137` (128 + signal 9) say it all: the kernel killed the container for crossing its memory
limit. The fix is either a higher limit, based on a measurement of what the application really needs, or an application
that needs less memory. Restarting does not help. Clean up:

```bash
kubectl delete -f 02-workloads/02-intermediate/examples/resources/qos-classes.yaml -f 02-workloads/02-intermediate/examples/resources/memory-hog.yaml
```

> **How to choose values:** start from measurements (load tests, metrics-server, or Prometheus), set the memory request
> near normal usage and the memory limit with headroom above the peak, and set a CPU request near normal usage. Many
> teams leave CPU limits out on purpose, to avoid throttling; the trade-off is discussed in the
> [interview questions](../interview/README.md#7-what-is-the-difference-between-requests-and-limits).

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--requests-limits-and-quality-of-service-classes).

## Further reading

- [Resource management for Pods and containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/).
- [Pod quality-of-service classes](https://kubernetes.io/docs/concepts/workloads/pods/pod-qos/).
