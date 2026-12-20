# Debugging a Pod that will not start

Every Kubernetes user meets the same few failures again and again. This lesson breaks three Pods on purpose, one for
each common failure, and walks through the method that finds the cause of each: **status, events, logs**.

## Learning objectives

- Read the `STATUS` column and know which part of the system each failure points to.
- Find the cause of `ImagePullBackOff`, `CrashLoopBackOff`, and `Pending` with `describe`, `logs --previous`, and events.
- Follow a repeatable debugging method instead of guessing.

## Explanation

A Pod goes through these steps. Each failure stops it at a different one:

| Step | Who | Typical failure | `STATUS` you see |
| --- | --- | --- | --- |
| 1. Pick a node | Scheduler | No node has enough CPU or memory for the **requests**, or none matches a `nodeSelector` | `Pending` |
| 2. Pull the image | kubelet | Wrong name or tag, private registry without credentials | `ErrImagePull`, then `ImagePullBackOff` |
| 3. Create the container | kubelet | Security settings the image cannot meet, a missing ConfigMap or Secret | `CreateContainerConfigError` |
| 4. Run | Your application | The process exits: bad configuration, missing dependency, out of memory | `Error`, `OOMKilled`, then `CrashLoopBackOff` |

`BackOff` means the kubelet keeps retrying, waiting longer each time, up to five minutes. Retrying will not fix
a wrong tag or a missing setting, so you must find and fix the cause.

The method:

1. `kubectl get pods`: which step failed?
2. `kubectl describe pod <name>`: read **State**, **Last State**, and **Events** at the bottom.
3. `kubectl logs <name> --previous`: for step 4, what did the application say before it died?
4. Fix the **manifest**, apply it, and watch.

## Example

[`examples/debugging/`](examples/debugging/) holds three broken Pods. Apply the whole folder, wait a little, and look:

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/examples/debugging/
```

```text
pod/crash created
pod/web-typo created
pod/too-big created
```

```bash
kubectl get pods
```

```text
NAME       READY   STATUS             RESTARTS      AGE
crash      1/1     Running            3 (23s ago)   45s
too-big    0/1     Pending            0             45s
web-typo   0/1     ImagePullBackOff   0             45s
```

`crash` looks fine in this snapshot, but it has already restarted three times. Always read `RESTARTS` as well as
`STATUS`. `--watch` (`-w`) prints every change as it happens; press `Ctrl+C` to stop:

```bash
kubectl get pods -w
```

```text
NAME       READY   STATUS             RESTARTS      AGE
crash      0/1     CrashLoopBackOff   3 (50s ago)   96s
too-big    0/1     Pending            0             96s
web-typo   0/1     ImagePullBackOff   0             96s
crash      1/1     Running            4 (51s ago)   97s
crash      0/1     Error              4 (54s ago)   100s
web-typo   0/1     ErrImagePull       0             105s
```

### `ImagePullBackOff`: the image cannot be pulled

```bash
kubectl describe pod web-typo
```

Only the events at the end matter here (long lines shortened with `...`):

```text
Events:
  Type     Reason     Age                From               Message
  ----     ------     ----               ----               -------
  Normal   Scheduled  45s                default-scheduler  Successfully assigned default/web-typo to lele-control-plane
  Normal   BackOff    19s (x2 over 44s)  kubelet            spec.containers{nginx}: Back-off pulling image "nginxinc/nginx-unprivileged:1.30-alpnie"
  Warning  Failed     19s (x2 over 44s)  kubelet            spec.containers{nginx}: Error: ImagePullBackOff
  Normal   Pulling    7s (x3 over 45s)   kubelet            spec.containers{nginx}: Pulling image "nginxinc/nginx-unprivileged:1.30-alpnie"
  Warning  Failed     7s (x3 over 44s)   kubelet            spec.containers{nginx}: Failed to pull image "nginxinc/nginx-unprivileged:1.30-alpnie": rpc error: code = NotFound desc = failed to pull and unpack image ...: not found
  Warning  Failed     7s (x3 over 44s)   kubelet            spec.containers{nginx}: Error: ErrImagePull
```

The scheduler did its job (`Scheduled`); the kubelet could not pull the image: `NotFound`. The tag is `1.30-alpnie`,
a typo for `1.30-alpine`. Other messages you may see here: `unauthorized` or `pull access denied` (a private image
without credentials) and `i/o timeout` (no network to the registry).

You can also list the events of one object without `describe`:

```bash
kubectl get events --field-selector involvedObject.name=web-typo
```

### `CrashLoopBackOff`: the container keeps exiting

`describe` shows the current state and the last one:

```bash
kubectl describe pod crash
```

```text
...
    State:          Running
      Started:      Sun, 20 Dec 2026 21:10:23 +0000
    Last State:     Terminated
      Reason:       Error
      Exit Code:    1
      Started:      Sun, 20 Dec 2026 21:09:59 +0000
      Finished:     Sun, 20 Dec 2026 21:10:01 +0000
    Ready:          True
    Restart Count:  3
...
```

The container ran for two seconds and exited with code 1, the application's own error. Kubernetes cannot know why;
the application can. While the Pod waits in `CrashLoopBackOff`, read the logs of the run that crashed:

```bash
kubectl get pod crash
kubectl logs crash --previous
```

```text
NAME    READY   STATUS             RESTARTS      AGE
crash   0/1     CrashLoopBackOff   3 (50s ago)   96s
Connecting to the database...
ERROR: DB_HOST is not set
```

The cause is a missing setting, which you would fix in the manifest (configuration is topic
`04-configuration-and-storage`). `--previous` matters: without it, you read the logs of the current run, which may
have just started and printed nothing yet.

To get just the exit code, for a script:

```bash
kubectl get pod crash -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}{"\n"}'
```

```text
1
```

Exit code `137` instead of `1` means the container was killed, usually for using more memory than its limit; the
reason then reads `OOMKilled`. You meet it in the challenge.

### `Pending`: no node can take the Pod

```bash
kubectl describe pod too-big
```

```text
...
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  96s   default-scheduler  0/1 nodes are available: 1 Insufficient cpu. preemption: 0/1 nodes are available: 1 Preemption is not helpful for scheduling.
```

No container was ever created, so there are no logs. The scheduler says `Insufficient cpu`: the Pod **requests** 64
CPUs. Compare with what the node offers:

```bash
kubectl describe node lele-control-plane
```

```text
...
Allocatable:
  cpu:                4
  ephemeral-storage:  154993672192
  hugepages-1Gi:      0
  hugepages-2Mi:      0
  memory:             16366600Ki
  pods:               110
...
Allocated resources:
  (Total limits may be over 100 percent, i.e., overcommitted.)
  Resource           Requests     Limits
  --------           --------     ------
  cpu                1010m (25%)  250m (6%)
  memory             338Mi (2%)   436Mi (2%)
...
```

This node can give Pods 4 CPUs in total, and 1.01 of them are already requested. Your numbers depend on your computer.
The scheduler uses **requests**, not limits and not actual usage, to decide whether a Pod fits.

Clean up:

```bash
kubectl delete -f 01-cluster-basics/02-intermediate/examples/debugging/
```

```text
pod "crash" deleted from default namespace
pod "web-typo" deleted from default namespace
pod "too-big" deleted from default namespace
```

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--debugging-a-pod-that-will-not-start).

## Further reading

- [Debug Pods](https://kubernetes.io/docs/tasks/debug/debug-application/debug-pods/), from the official documentation.
- [Pod lifecycle](https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/).
