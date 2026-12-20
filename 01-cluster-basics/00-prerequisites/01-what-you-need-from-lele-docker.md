# What you need from lele-docker

Kubernetes runs containers. It does not replace them, so every skill from
[`lele-docker`](https://github.com/lele4all/lele-docker) carries over. This lesson lists what you need, with a
self-check and a link for each item, so you can fill any gap before you start.

## Learning objectives

- Check that you have the container skills that Kubernetes builds on.
- Know which `lele-docker` lesson to revisit for each gap.
- See how the Docker ideas you know map to Kubernetes ideas you will meet in this repository.

**Self-check:** if you can run `nginx:1.30-alpine` in the background on port 8080, read its logs, open a shell in it,
and explain the difference between an image and a container, skip to the [next lesson](02-yaml-for-kubernetes.md).

## Explanation

### The skills you need

| You should be able to | Self-check | Revisit |
| --- | --- | --- |
| Use a terminal: folders, files, pipes, exit codes | What does `echo $?` print after a failed command? | [Terminal basics](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/01-terminal-basics.md) |
| Clone a repository and keep it up to date with Git | How do you get the latest `main` of a repository you cloned? | [Git: remotes and pull requests](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/04-git-remotes-and-pull-requests.md) |
| Run, inspect, and remove containers | What do `docker logs` and `docker exec` do? | [Looking inside: `ps`, `logs`, and `exec`](https://github.com/lele4all/lele-docker/blob/main/01-containers/01-beginner/03-ps-logs-and-exec.md) |
| Explain images, tags, and digests | Why does LeLe never use the `latest` tag? | [Pulling images](https://github.com/lele4all/lele-docker/blob/main/01-containers/01-beginner/05-pulling-images.md) |
| Set memory and CPU limits, and read exit code 137 | What happens to a container that uses more memory than its limit? | [Resource limits](https://github.com/lele4all/lele-docker/blob/main/01-containers/02-intermediate/03-resource-limits.md) |
| Run as a non-root user | Why should a web server not run as root inside its container? | [A non-root user](https://github.com/lele4all/lele-docker/blob/main/02-images/02-intermediate/04-non-root-user.md) |
| Write YAML | Why must `"20"` be quoted in an environment variable? | [YAML for Compose files](https://github.com/lele4all/lele-docker/blob/main/04-docker-compose/00-prerequisites/02-yaml-basics.md) |
| Connect containers by name | How does one Compose service reach another one? | [Service discovery](https://github.com/lele4all/lele-docker/blob/main/03-networking-and-storage/02-intermediate/02-service-discovery.md) |

You do not need to know Docker Compose in depth, or anything about the cloud.

### From Docker to Kubernetes

Most Kubernetes ideas have a Docker idea you already know behind them. The table is a map for the whole repository;
each row is explained in the topic named in the last column.

| In Docker you used | In Kubernetes you will use | Topic |
| --- | --- | --- |
| `docker run` | A **Pod**, the smallest thing Kubernetes runs | `01-cluster-basics` |
| `docker ps`, `logs`, `exec` | `kubectl get`, `logs`, `exec` | `01-cluster-basics` |
| `--restart unless-stopped`, replicas by hand | A **Deployment** keeps the right number of Pods running | `02-workloads` |
| `HEALTHCHECK` | Liveness, readiness, and startup **probes** | `02-workloads` |
| `--memory`, `--cpus` | Resource **requests and limits** | `02-workloads` |
| A user-defined network and service names | A **Service** and cluster DNS | `03-networking` |
| `-p 8080:80` | A Service, `kubectl port-forward`, and the **Gateway API** | `03-networking` |
| `--env-file` | **ConfigMaps** and **Secrets** | `04-configuration-and-storage` |
| Named volumes | **PersistentVolumeClaims** | `04-configuration-and-storage` |
| A `compose.yaml` for the whole application | **Helm** charts and **Kustomize** | `05-packaging-and-delivery` |

The biggest change is not a command. With Docker you tell the engine what to **do**: run this container now.
With Kubernetes you tell the cluster what you **want**: three copies of this container, always. The cluster then
works continuously to make reality match that description. You will see this idea, the **desired state**, in every lesson.

## Example

Run this on your machine. If every command works and you can explain its output, you are ready:

```bash
docker run -d --name check -p 8080:80 nginx:1.30-alpine
docker logs check
docker exec check nginx -v
docker rm -f check
```

If `docker` is not found, or the first command fails with a permission error, install or fix Docker with
[Install Docker](https://github.com/lele4all/lele-docker/blob/main/01-containers/00-prerequisites/07-install-docker.md) before you continue.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--what-you-need-from-lele-docker).

## Further reading

- [Kubernetes overview](https://kubernetes.io/docs/concepts/overview/), from the official documentation.
