---
status: proposed
date: 2026-12-20
decision-makers: LeLe maintainer
---

# 0006 — Gateway API implementation for Kind

## Context and Problem Statement

[ADR-0004](0004-guided-project-deployment.md) chose the Gateway API to expose HTTP applications, and left the choice of
implementation to topic `03-networking`. A Gateway does nothing on its own: a controller must watch it and run a proxy.
Kind ships no such controller. Which implementation do the lessons and the guided project use?

## Decision Drivers

- A maintained CNCF or Kubernetes project, with official support for the pinned Kubernetes version (1.37).
- Works the same way on every supported learner environment ([ADR-0003](0003-supported-learner-environments.md)):
  Linux, macOS, and Windows with WSL2, without administrator rights.
- Teaches what learners will meet in real clusters, not a Kind-only shortcut.
- Few moving parts, installable with `kubectl` only (Helm arrives in topic `05`).

## Considered Options

| Option | For | Against |
| --- | --- | --- |
| **Envoy Gateway 1.10** | Envoy project (CNCF graduated); built for the Gateway API; supports Kubernetes 1.34–1.37 until 2027-05-05; one `kubectl apply` | Runs a controller and a proxy in the cluster (about 200 MiB); its LoadBalancer Service has no address on Kind |
| **cloud-provider-kind 0.12** | Kubernetes SIG project; no in-cluster install; also gives LoadBalancer Services an address | A process outside the cluster with the Docker socket; needs `sudo` on macOS and WSL2 and an administrator shell on Windows; "not for production" |
| **Cilium** | Gateway API, NetworkPolicy, and observability in one | Replaces Kind's CNI, so every Kind configuration changes; heaviest option |
| **Ingress NGINX** | Familiar | Retired in March 2026; implements Ingress, not the Gateway API |

## Decision Outcome

Chosen option: **Envoy Gateway 1.10**, installed from its release `install.yaml` with
`kubectl apply --server-side`, and reached from the host with `kubectl port-forward` to the Envoy Service.

- The GatewayClass is named `eg`, as in the Envoy Gateway documentation.
- The Gateway API CRDs are the version bundled with Envoy Gateway (v1.6.1). CI installs the same version, checked by
  SHA-256, before it dry-runs the lesson examples, and kubeconform validates Gateway API objects against JSON schemas
  pinned to a commit of the [CRDs catalog](https://github.com/datreeio/CRDs-catalog).
- Lessons explain that the Envoy LoadBalancer Service stays `<pending>` on Kind, and that a cloud load balancer gives it
  an address in a managed cluster. `cloud-provider-kind` is mentioned as an optional extra for learners who want one.
- The Envoy Gateway version is reviewed with the other tools, quarterly (ADR-0005), and moved before its end of life.

### Consequences

- Good, because the same `kubectl apply` and `port-forward` steps work on every supported environment, without `sudo`.
- Good, because learners use a production-grade implementation and standard Gateway API resources, which carry over to
  any other implementation.
- Bad, because the Gateway's `Programmed` condition is `False` on Kind (no address), which lessons must explain.
- Bad, because Envoy Gateway adds a version to track, with a support window of about six months per minor release.

## More Information

- [Envoy Gateway compatibility matrix](https://gateway.envoyproxy.io/news/releases/matrix/)
- [cloud-provider-kind](https://github.com/kubernetes-sigs/cloud-provider-kind)
- [Gateway API implementations](https://gateway-api.sigs.k8s.io/implementations/)
