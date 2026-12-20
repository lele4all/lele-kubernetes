# Kind cluster configurations

Shared cluster definitions for every topic ([ADR-0001](../docs/adr/0001-topics-levels-and-the-kind-folder.md)).
Lessons tell you which one to use; you never need to edit them.

| File | Cluster name | Nodes | Used for |
| --- | --- | --- | --- |
| [`single-node.yaml`](single-node.yaml) | `lele` | 1 control plane | Almost every lesson and the guided project |
| [`multi-node.yaml`](multi-node.yaml) | `lele-multi` | 1 control plane, 2 workers | Optional exercises on scheduling and node failure |

Both run Kubernetes 1.37, pinned by image digest ([ADR-0005](../docs/adr/0005-kubernetes-ci-checks-and-version-policy.md)).
Installing Kind and creating your first cluster is covered in `01-cluster-basics/00-prerequisites`.
