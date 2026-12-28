# AGENTS.md

Instructions for AI coding agents (any provider) working in `lele-kubernetes`.
The ecosystem-wide rules in [lele-playground/AGENTS.md](https://github.com/lele4all/lele-playground/blob/main/AGENTS.md) also apply.

## Project context

- `lele-kubernetes` teaches Kubernetes and Helm on local Kind clusters. Docker, application code, managed clusters (EKS, AKS, GKE),
  Terraform, and Argo CD belong to other repositories: link to them, never copy them here.
- Topics are ordered folders (`01-cluster-basics` to `06-cluster-security`). Levels `00`–`05` live **inside each topic**
  ([ADR-0001](docs/adr/0001-topics-levels-and-the-kind-folder.md)).
- Cluster definitions live only in [`kind/`](kind/README.md). Lessons reference them; they never define their own.
- The guided project deploys the LeLe Shop catalog service image from `lele-docker` ([ADR-0004](docs/adr/0004-guided-project-deployment.md)).

## Rules

1. Write all repository content in English.
2. Do not change accepted ADRs silently. If a task conflicts with one, stop and explain the conflict.
3. Do not create empty level folders or placeholder lesson files. Topic READMEs list the planned lessons instead.
4. Pin every image by version tag (`postgres:18-alpine`, never `latest`), the Kind node image by digest, and every GitHub Action by commit SHA.
5. Every command in a lesson must have been executed on the pinned Kind cluster. Never claim a command ran if it did not.
6. Never include real secrets. Use obviously fake values, and say in the lesson that Secrets are only base64-encoded.
7. Every container in an example runs as non-root and sets resource requests and limits, unless the lesson is about what goes
   wrong without them. Such deliberate bad examples are listed in `.trivyignore` with the reason.
8. Teach the Gateway API for HTTP exposure. Do not use the retired Ingress NGINX controller or Bitnami images.
9. Do not add maturity labels (Planning, Beta, Stable, Deprecated).

## Content conventions

- [Repository layout](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/repository-layout.md)
- [Content style guide](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/content-style-guide.md)
- [Naming conventions](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/naming.md)
- When a level is completed, update the progress table in [README.md](README.md) and ask the maintainer to update the playground catalog.

## Checks in this repository

```bash
npx markdownlint-cli2 "**/*.md"
lychee --config lychee.toml --offline .
git ls-files '*.yaml' '*.yml' | grep -v -E '^(\.github/|kind/)|/(charts|kustomize)/|/values[^/]*\.yaml$' | xargs -r kubeconform -strict -summary -kubernetes-version 1.37.0 \
  -schema-location default -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/6e41066928e40c53fca051e347546547ec96bb43/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
for c in $(git ls-files '*/Chart.yaml' | xargs -n1 dirname); do helm lint --strict "$c" && helm template ci "$c" | kubeconform -strict -summary -kubernetes-version 1.37.0 -; done
for k in $(git ls-files '*/kustomization.yaml' | xargs -n1 dirname); do kubectl kustomize "$k" | kubeconform -strict -summary -kubernetes-version 1.37.0 -; done
trivy config --skip-dirs .github --skip-dirs kind --severity CRITICAL,HIGH --exit-code 1 .
kind create cluster --config kind/single-node.yaml && kind delete cluster --name lele
```

`.github/scripts/cluster-security.sh` checks, on a fresh Kind cluster, what the `06-cluster-security` examples must allow and must refuse.
Add a case to it with every new example of that topic.

The `docs-quality` and `kubernetes` GitHub Actions workflows run the same checks. The CRDs catalog commit must match
`CRDS_CATALOG_SHA` in `.github/workflows/kubernetes.yml`.

## Workflow

- Trunk-based development: short-lived branches from `main`, one pull request per lesson group.
- Commit messages follow Conventional Commits (`docs:`, `feat:`, `fix:`, `ci:`, `chore:`).
- Report what changed, why, the files touched, the checks run with their results, known limitations, and next steps.
