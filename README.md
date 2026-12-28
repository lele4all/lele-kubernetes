# lele-kubernetes

<p align="center">
  <img src="docs/assets/lele-kubernetes-logo.png" alt="LeLe logo: an open book drawn as a network of nodes above a control node connected to three worker nodes, with the text lele, Let's Learn!" width="320">
</p>

**lele-kubernetes = Let's Learn Kubernetes.**

lele-kubernetes helps students and technology professionals learn Kubernetes through practice and walk into technical
interviews with confidence. You will create a cluster on your own computer, run and update applications, connect them,
give them configuration and storage, and package them with Helm, step by step, until you deploy a real service from
the LeLe Shop. Every topic includes hands-on exercises, challenges, and interview questions that focus on understanding
*why*, not memorizing commands.

*Learn by doing. Build by practicing. Grow by sharing.*

Part of [LeLe (Let's Learn)](https://github.com/lele4all/lele-playground). Start at the playground if you are new to LeLe.

## Who is it for

- **Developers** who already run containers and want to deploy them to Kubernetes.
- **Students and career changers** who finished [`lele-docker`](https://github.com/lele4all/lele-docker) and want the next step.
- **Professionals preparing for interviews** who need to explain Pods, Services, Deployments, and Helm with confidence.

You need the basics of containers and images. If you do not have them yet, start with
[`lele-docker`](https://github.com/lele4all/lele-docker): everything there is free and local too.

## Topics

Work through the topics in order. Each topic has its own levels, from `00-prerequisites` to `05-real-world-projects`,
and skips the levels that do not apply ([ADR-0001](docs/adr/0001-topics-levels-and-the-kind-folder.md)).

| Topic | What you will learn |
| --- | --- |
| [`01-cluster-basics`](01-cluster-basics/README.md) | YAML, `kubectl`, Kind, Pods, namespaces, and debugging |
| [`02-workloads`](02-workloads/README.md) | Deployments, rollouts, probes, requests and limits, Jobs |
| [`03-networking`](03-networking/README.md) | Services, cluster DNS, the Gateway API, NetworkPolicies |
| [`04-configuration-and-storage`](04-configuration-and-storage/README.md) | ConfigMaps, Secrets, persistent volumes, StatefulSets, PostgreSQL |
| [`05-packaging-and-delivery`](05-packaging-and-delivery/README.md) | Helm 4, Kustomize, and the guided project |
| [`06-cluster-security`](06-cluster-security/README.md) | RBAC, Pod Security Standards, and policies (advanced and expert levels) |

Start with [`01-cluster-basics`](01-cluster-basics/README.md), then [`02-workloads`](02-workloads/README.md),
[`03-networking`](03-networking/README.md), [`04-configuration-and-storage`](04-configuration-and-storage/README.md), and
[`05-packaging-and-delivery`](05-packaging-and-delivery/README.md).
[`06-cluster-security`](06-cluster-security/README.md) starts at level `03`: do it after the other topics.
Progress is shown by level, not by maturity labels:

| Topic | 00 | 01 | 02 | 03 | 04 | 05 |
| --- | :-: | :-: | :-: | :-: | :-: | :-: |
| `01-cluster-basics` | ✅ | ✅ | ✅ | | | |
| `02-workloads` | ✅ | ✅ | ✅ | | | |
| `03-networking` | ✅ | ✅ | ✅ | | | |
| `04-configuration-and-storage` | ✅ | ✅ | ✅ | | | |
| `05-packaging-and-delivery` | ✅ | ✅ | ✅ | | | |
| `06-cluster-security` | | | | 🚧 | | |

Levels: `00` prerequisites · `01` beginner · `02` intermediate · `03` advanced · `04` expert · `05` real-world projects.
See [what you achieve at each level](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/repository-layout.md#levels-are-applied-per-topic).

Status: ✅ available · 🚧 in progress · blank: not started.

## Learning environment

Everything runs locally and for free on a [Kind](https://kind.sigs.k8s.io/) cluster. No cloud account is needed.

| What | Supported setup |
| --- | --- |
| Cluster | Kind (tested in CI). Minikube is best effort |
| Container runtime | Docker, set up as in [`lele-docker`](https://github.com/lele4all/lele-docker#learning-environment) |
| Platform | Linux and Windows with WSL2 (tested), macOS (best effort) |
| Memory | 8 GB of RAM for the single-node cluster; more for the optional multi-node exercises |

The shared cluster configurations are in [`kind/`](kind/README.md). Examples target Kubernetes 1.37, Kind 0.33,
`kubectl` 1.37, and Helm 4.3, and every command is run by the author before publication. Details are in
[ADR-0003](docs/adr/0003-supported-learner-environments.md) and [ADR-0005](docs/adr/0005-kubernetes-ci-checks-and-version-policy.md).

## Interview preparation

Each topic has an `interview/` folder with questions, the reasoning behind good answers, and likely follow-up questions.

## Decisions

Decisions specific to this repository are recorded in [docs/adr/](docs/adr/README.md).
Ecosystem-wide decisions live in [lele-playground](https://github.com/lele4all/lele-playground/tree/main/docs/adr).

## Contributing

Questions and ideas are welcome in [Discussions](https://github.com/lele4all/lele-playground/discussions), and problems in issues.
Pull requests are welcome too: fix a typo or a broken command directly, and open an issue first for a new lesson or exercise.
See the [contribution guide](https://github.com/lele4all/.github/blob/main/CONTRIBUTING.md).
AI coding agents should read [AGENTS.md](AGENTS.md).

## License

- Code: [MIT License](LICENSE)
- Educational content and documentation: [Creative Commons Attribution 4.0 International](LICENSE-DOCS)

## Trademarks

lele-kubernetes is an independent, open-source learning project. It is not affiliated with, sponsored by, or endorsed by The Linux
Foundation or the Cloud Native Computing Foundation.
Kubernetes is a registered trademark of The Linux Foundation in the United States and other countries. The name is used here
only to describe the technology the lessons teach.
