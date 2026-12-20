# Challenge: fix three broken Pods

Three teammates each wrote a Pod for the LeLe Shop, and each one is stuck. They only tell you what they see.
The manifests are in [`broken-pods/`](broken-pods/). Apply them to your cluster:

```bash
kubectl apply -f 01-cluster-basics/02-intermediate/challenges/broken-pods/
```

| Pod | What the teammate says |
| --- | --- |
| `shop-web` | "It never starts. `kubectl get pods` shows `CreateContainerConfigError`, and the image is the official nginx one, so it cannot be the image." |
| `catalog-import` | "It starts, prints `Importing products...`, and dies a second later. The restart count keeps growing." |
| `nightly-report` | "It has been `Pending` for an hour. The cluster is almost empty, so it cannot be a lack of resources." |

## Requirements

1. Find the cause of **each** failure with the commands from levels `01` and `02` only: `get`, `describe`, `logs`,
   events, and `-o jsonpath`. Do not search the internet for the error first.
2. Fix each manifest so that the Pod reaches `Running` and stays there, **without weakening its security settings**:
   every Pod must still run as non-root, with a read-only root file system and all capabilities dropped.
3. Write a short note (5–10 lines) for each teammate: the evidence you found (an event, a reason, an exit code),
   the cause, your fix, and what they could check next time.

## Acceptance criteria

- `kubectl get pods` shows all three Pods `Running`, `READY 1/1`, with `RESTARTS` staying at `0` for five minutes.
- `kubectl exec shop-web -- id` does not print `uid=0(root)`.
- For `catalog-import`, your note explains the exit code and how you chose a new value.
- For `nightly-report`, your note gives **two** possible fixes, and why you chose one.
- `kubectl delete -f 01-cluster-basics/02-intermediate/challenges/broken-pods/` leaves nothing behind.

No solution is provided. Share your notes in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.
