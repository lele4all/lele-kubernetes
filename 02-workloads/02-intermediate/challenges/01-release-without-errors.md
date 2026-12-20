# Challenge: release without errors

The LeLe Shop front end runs as the Deployment in [`zero-downtime/shop-web.yaml`](zero-downtime/shop-web.yaml).
Every time the team releases a new version, users see errors for a while. The team lead wants releases to be
invisible to users.

[`zero-downtime/traffic.yaml`](zero-downtime/traffic.yaml) gives you a way to measure it: a Service in front of the
`shop-web` Pods (Services are explained in `03-networking`) and a `traffic` Pod that calls it five times a second and
logs `OK` or `FAIL` for every request. Do not change `traffic.yaml`.

```bash
kubectl apply -f 02-workloads/02-intermediate/challenges/zero-downtime/
kubectl rollout status deployment/shop-web
kubectl logs traffic --tail=3
```

Then release version 1.31 the way the team does, and count the failed requests:

```bash
kubectl logs traffic | grep -c FAIL
kubectl set image deployment/shop-web nginx=nginxinc/nginx-unprivileged:1.31-alpine
kubectl rollout status deployment/shop-web
kubectl logs traffic | grep -c FAIL
```

The second count is higher than the first. Note the application needs about 10 seconds to warm up after it starts:
that is part of the problem, and you may not remove it.

## Requirements

1. Explain, from what you observe, **why** requests fail during the release. There is more than one reason.
2. Change only `shop-web.yaml` so that a release causes **zero** failed requests. Keep the warm-up, the security
   settings, and three replicas.
3. Do it with the tools from this topic: the update strategy, probes, and the Pod lifecycle.

## Acceptance criteria

- Starting from your fixed `shop-web.yaml` at version 1.30, `kubectl set image` to 1.31 completes, and the `FAIL` count
  in the `traffic` logs does not change during and right after the release.
- It still holds when you release again, from 1.31 back to 1.30.
- At no moment during the release are fewer than three Pods ready (watch `kubectl get deployment shop-web -w`).
- You can explain each line you changed in one sentence.

Hint for one of the reasons: when a Pod is deleted, it is removed from the Service and sent a stop signal at about
the same time, not one after the other. Look up `lifecycle.preStop`.

No solution is provided. Share your solution and your explanation in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.
