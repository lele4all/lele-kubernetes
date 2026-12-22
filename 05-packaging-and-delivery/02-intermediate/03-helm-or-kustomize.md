# Helm or Kustomize: how to choose

You have now deployed the same page with plain YAML, a Helm chart, and Kustomize overlays. Teams argue about which
tool to use, and the honest answer is "it depends". This lesson gives you the criteria, and shows the biggest
technical difference: Helm keeps a record of each release in the cluster, Kustomize does not.

## Learning objectives

- Compare Helm and Kustomize on the criteria that matter for a team.
- Find where Helm stores its releases, and explain what that gives you.
- Recommend a tool, or a combination, for a given situation.

## Explanation

| Criterion | Helm | Kustomize |
| --- | --- | --- |
| Model | Templates plus values | Plain YAML plus patches |
| Learning curve | Template language, many functions, whitespace pitfalls | Only YAML, but patch rules take practice |
| Release history and rollback | Yes: revisions stored in the cluster | No: use Git history and `kubectl rollout undo` |
| Deletes objects removed from the package | Yes, on upgrade | No (`kubectl apply --prune` is still alpha) |
| Distribution | Charts are versioned packages, shared through OCI registries | Folders in Git, referenced by URL |
| Third-party software | Most projects ship an official chart | Rarely shipped; you write overlays |
| Input validation | `values.schema.json` | None beyond Kubernetes validation |
| Installation | One extra binary | Built into `kubectl` |
| GitOps tools (Argo CD, Flux) | Supported | Supported |

Typical choices:

- **Installing someone else's software** (Envoy Gateway, cert-manager, a database operator): Helm, because the
  project publishes and tests the chart.
- **Your own application, several environments, one team**: either works. Kustomize keeps the YAML readable for
  everyone; Helm gives rollbacks and validation. Pick one and be consistent across repositories.
- **Your own application, shared with other teams as a product**: Helm, because a chart is a versioned package with a
  documented interface (its values).
- **A chart you do not own, with one change it does not expose**: both together. Render the chart, then patch it with
  Kustomize, for example with the `helmCharts` field of `kustomization.yaml` (`kubectl kustomize --enable-helm`, which
  calls your `helm` binary) or a GitOps tool that supports the combination.

The guided project of this topic uses Helm ([ADR-0004](../../docs/adr/0004-guided-project-deployment.md)): it needs
a Helm test and one versioned package for several environments.

## Example

The `lele` release from lesson 2 is still installed. Helm stores each revision in a Secret in the release's
namespace:

```bash
kubectl get secrets -l owner=helm
kubectl get secret sh.helm.release.v1.lele.v1 -o jsonpath="{.metadata.labels}"; echo
```

```text
NAME                         TYPE                 DATA   AGE
sh.helm.release.v1.lele.v1   helm.sh/release.v1   1      23s
{"modifiedAt":"1797930665","name":"lele","owner":"helm","status":"deployed","version":"1"}
```

The Secret holds the chart, the values, and the rendered manifest of revision 1, compressed. That is how
`helm rollback` and `helm uninstall` know exactly what to restore or delete, and why anyone who can read Secrets in
the namespace can read your values.

Kustomize keeps nothing of its own. Apply the dev overlay and look at what is left on the Deployment:

```bash
kubectl apply -k 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/dev
kubectl get deployment dev-shop-web -o jsonpath="{.metadata.annotations}" | head -c 200; echo
```

```text
configmap/dev-shop-web-mmb6h8kfmf created
service/dev-shop-web created
deployment.apps/dev-shop-web created
{"deployment.kubernetes.io/revision":"1","kubectl.kubernetes.io/last-applied-configuration":"{\"apiVersion\":\"apps/v1\",\"kind\":\"Deployment\",\"metadata\":{\"annotations\":{},\"labels\":{\"app.kube
```

Only `kubectl apply`'s usual annotation, per object. Nothing groups the three objects, which is why `delete -k`
missed the old ConfigMap in lesson 1. Clean up both:

```bash
kubectl delete -k 05-packaging-and-delivery/02-intermediate/examples/kustomize/overlays/dev
helm uninstall lele
kubectl get secrets -l owner=helm
```

```text
configmap "dev-shop-web-mmb6h8kfmf" deleted from default namespace
service "dev-shop-web" deleted from default namespace
deployment.apps "dev-shop-web" deleted from default namespace
release "lele" uninstalled
No resources found in default namespace.
```

Uninstalling removed the release Secrets too.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--helm-or-kustomize).

## Further reading

- [Helm storage backends](https://helm.sh/docs/topics/advanced/#storage-backends), Secrets and the alternatives.
- [Kustomize `helmCharts`](https://kubectl.docs.kubernetes.io/references/kustomize/builtins/#_helmchartinflationgenerator_),
  rendering a chart inside a kustomization.
- [Argo CD: tools](https://argo-cd.readthedocs.io/en/stable/user-guide/application_sources/), Helm and Kustomize in
  GitOps, covered in level `03-advanced` of this topic.
