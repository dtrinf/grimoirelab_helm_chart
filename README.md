# GrimoireLab Helm Chart

A Helm chart for deploying [GrimoireLab](https://chaoss.github.io/grimoirelab/) on Kubernetes and OpenShift clusters. GrimoireLab is an open-source platform for software development analytics, part of the [CHAOSS](https://chaoss.community/) community.

## Features

- **Public GitHub repos/orgs**: Collect analytics from any public repository or entire organization
- **Private GitHub repos/orgs**: Token-based authentication with rate-limit rotation via multiple tokens
- **Data resiliency**: Persistent storage, automated OpenSearch snapshots/backups, configurable index replicas
- **Kubernetes & OpenShift**: Full compatibility with both platforms (Routes, SCCs, dynamic UIDs)
- **Production-ready**: Resource limits, health probes, PDBs, network policies, anti-affinity rules

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        GrimoireLab                              │
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐  │
│  │  SirMordred  │───▶│  OpenSearch   │◀───│  OpenSearch      │  │
│  │ (Orchestrator)│   │  (Data Store) │    │  Dashboards (UI) │  │
│  └──────┬───────┘    └──────────────┘    └──────────────────┘  │
│         │                                                       │
│  ┌──────▼───────┐    ┌──────────────┐    ┌──────────────────┐  │
│  │  SortingHat  │───▶│   MariaDB    │    │      Redis       │  │
│  │  (Identities)│   │  (Database)  │    │  (Task Queue)    │  │
│  └──────────────┘    └──────────────┘    └──────────────────┘  │
│                                                                 │
│         │            GitHub API (public/private repos)          │
│         └──────────────────────────────────────────────────────▶│
└─────────────────────────────────────────────────────────────────┘
```

## Components

| Component                 | Description                                                  | Default Image                                    |
| ------------------------- | ------------------------------------------------------------ | ------------------------------------------------ |
| **SirMordred**            | Main orchestrator that drives data collection and enrichment | `grimoirelab/grimoirelab:0.22.0`                 |
| **OpenSearch**            | Stores raw and enriched data indices                         | `opensearchproject/opensearch:2.17.1`            |
| **OpenSearch Dashboards** | Web UI for visualizing analytics                             | `opensearchproject/opensearch-dashboards:2.17.1` |
| **MariaDB**               | Database for SortingHat identity management                  | `mariadb:10.11`                                  |
| **Redis**                 | Task queue for SortingHat background workers                 | `redis:7-alpine`                                 |
| **SortingHat**            | Identity management API and workers                          | `grimoirelab/sortinghat:0.22.0`                  |

## Prerequisites

- Kubernetes 1.23+ or OpenShift 4.x
- Helm 3.x
- PV provisioner (for persistent storage)
- Cluster admin access (for OpenShift SCC, if applicable)

## Quick Start

### Install with public repositories

```bash
helm install grimoirelab . \
  --set github.publicRepos.repositories[0]="chaoss/grimoirelab" \
  --set github.publicRepos.organizations[0]="chaoss" \
  --namespace grimoirelab --create-namespace
```

### Install with private repositories

```bash
helm install grimoirelab . \
  --set github.tokens[0]="ghp_your_token_here" \
  --set github.privateRepos.repositories[0]="mycompany/private-repo" \
  --set github.privateRepos.organizations[0]="mycompany" \
  --namespace grimoirelab --create-namespace
```

### Install with a values file

```bash
helm install grimoirelab . \
  -f examples/values-private-repos.yaml \
  --namespace grimoirelab --create-namespace
```

### Install on OpenShift

```bash
helm install grimoirelab . \
  -f examples/values-openshift.yaml \
  --namespace grimoirelab
```

## Configuration

### GitHub Repositories

#### Public Repositories

```yaml
github:
  publicRepos:
    repositories:
      - "chaoss/grimoirelab"
      - "kubernetes/kubernetes"
    organizations:
      - "chaoss" # collects ALL repos in this org
```

#### Private Repositories

Requires GitHub Personal Access Tokens with `repo` scope:

```yaml
github:
  tokens:
    - "ghp_token1"
    - "ghp_token2" # multiple tokens for rate-limit rotation
  privateRepos:
    repositories:
      - "mycompany/private-app"
    organizations:
      - "mycompany"
```

Or reference an existing Kubernetes secret:

```yaml
github:
  existingSecret: "my-github-tokens"
  existingSecretKey: "tokens"
```

Create the secret:

```bash
kubectl create secret generic my-github-tokens \
  --from-literal=tokens=$'ghp_token1\nghp_token2' \
  --namespace grimoirelab
```

#### Mixed Public and Private

```yaml
github:
  tokens:
    - "ghp_your_token"
  publicRepos:
    repositories:
      - "chaoss/grimoirelab"
    organizations:
      - "cncf"
  privateRepos:
    repositories:
      - "mycompany/internal-tool"
    organizations:
      - "mycompany"
```

### Data Resiliency

#### Persistent Storage (enabled by default)

All components use PersistentVolumeClaims:

```yaml
opensearch:
  persistence:
    enabled: true
    size: 50Gi
    storageClass: "gp3" # optional

mariadb:
  persistence:
    enabled: true
    size: 10Gi

grimoirelab:
  persistence:
    enabled: true
    size: 10Gi
```

#### Automated Backups

```yaml
dataResiliency:
  enabled: true
  indexReplicas: 1 # OpenSearch index replicas
  indexShards: 2 # OpenSearch index shards
  backup:
    enabled: true
    schedule: "0 2 * * *" # Daily at 2 AM
    repositoryType: "fs" # or "s3"
    retentionCount: 7 # Keep last 7 snapshots
    persistence:
      size: 100Gi
```

S3-based backups:

```yaml
dataResiliency:
  backup:
    enabled: true
    repositoryType: "s3"
    s3:
      bucket: "my-backup-bucket"
      region: "us-east-1"
      basePath: "grimoirelab"
```

### OpenShift Configuration

```yaml
openshift:
  enabled: true
  route:
    enabled: true
    host: "grimoirelab.apps.mycluster.example.com"
    tls:
      termination: edge

opensearch:
  sysctlInit:
    enabled: false # Requires privileged; disabled on OpenShift
```

### Security

#### Use existing secrets for credentials

```yaml
mariadb:
  auth:
    existingSecret: "mariadb-credentials"

github:
  existingSecret: "github-tokens"

sortinghat:
  existingSecretKey: "sortinghat-secret"
```

#### Network Policies

```yaml
networkPolicy:
  enabled: true
```

## Example Values Files

| File                                                                           | Description                          |
| ------------------------------------------------------------------------------ | ------------------------------------ |
| [`examples/values-public-repos.yaml`](examples/values-public-repos.yaml)       | Public GitHub repos only             |
| [`examples/values-private-repos.yaml`](examples/values-private-repos.yaml)     | Private repos with token auth        |
| [`examples/values-data-resiliency.yaml`](examples/values-data-resiliency.yaml) | Production setup with backups and HA |
| [`examples/values-openshift.yaml`](examples/values-openshift.yaml)             | OpenShift deployment with Routes     |

## Values Reference

### Global

| Parameter                 | Description                    | Default |
| ------------------------- | ------------------------------ | ------- |
| `global.imagePullSecrets` | Image pull secrets             | `[]`    |
| `global.storageClass`     | Global storage class           | `""`    |
| `openshift.enabled`       | Enable OpenShift compatibility | `false` |

### GitHub

| Parameter                           | Description                       | Default |
| ----------------------------------- | --------------------------------- | ------- |
| `github.tokens`                     | GitHub PATs for authentication    | `[]`    |
| `github.existingSecret`             | Existing secret with tokens       | `""`    |
| `github.publicRepos.repositories`   | List of public repos (owner/repo) | `[]`    |
| `github.publicRepos.organizations`  | List of public orgs               | `[]`    |
| `github.privateRepos.repositories`  | List of private repos             | `[]`    |
| `github.privateRepos.organizations` | List of private orgs              | `[]`    |
| `github.backends.git`               | Enable git backend                | `true`  |
| `github.backends.github`            | Enable GitHub issues/PRs          | `true`  |
| `github.backends.githubRepo`        | Enable GitHub repo metadata       | `true`  |

### Data Resiliency

| Parameter                              | Description               | Default       |
| -------------------------------------- | ------------------------- | ------------- |
| `dataResiliency.enabled`               | Enable data resiliency    | `true`        |
| `dataResiliency.backup.enabled`        | Enable automated backups  | `false`       |
| `dataResiliency.backup.schedule`       | Backup cron schedule      | `"0 2 * * *"` |
| `dataResiliency.backup.repositoryType` | Backup type: fs, s3       | `"fs"`        |
| `dataResiliency.backup.retentionCount` | Snapshots to keep         | `7`           |
| `dataResiliency.indexReplicas`         | OpenSearch index replicas | `1`           |
| `dataResiliency.indexShards`           | OpenSearch index shards   | `1`           |

### OpenSearch

| Parameter                     | Description        | Default |
| ----------------------------- | ------------------ | ------- |
| `opensearch.enabled`          | Deploy OpenSearch  | `true`  |
| `opensearch.replicas`         | Number of replicas | `1`     |
| `opensearch.heapSize`         | Java heap size     | `"1g"`  |
| `opensearch.persistence.size` | Storage size       | `50Gi`  |

### MariaDB

| Parameter                   | Description       | Default           |
| --------------------------- | ----------------- | ----------------- |
| `mariadb.enabled`           | Deploy MariaDB    | `true`            |
| `mariadb.auth.rootPassword` | Root password     | `"grimoirelab"`   |
| `mariadb.auth.database`     | Database name     | `"sortinghat_db"` |
| `mariadb.auth.username`     | Database user     | `"grimoirelab"`   |
| `mariadb.auth.password`     | Database password | `"grimoirelab"`   |
| `mariadb.persistence.size`  | Storage size      | `10Gi`            |

## Accessing the Dashboard

After installation, port-forward to the OpenSearch Dashboards service:

```bash
kubectl port-forward svc/<release>-dashboards 5601:5601 -n grimoirelab
```

Then open http://localhost:5601 in your browser.

## Troubleshooting

### Check pod status

```bash
kubectl get pods -n grimoirelab -l app.kubernetes.io/instance=grimoirelab
```

### View Mordred logs

```bash
kubectl logs -f deployment/<release>-mordred -n grimoirelab
```

### Check OpenSearch cluster health

```bash
kubectl exec -it <release>-opensearch-0 -n grimoirelab -- \
  curl -s localhost:9200/_cluster/health | python3 -m json.tool
```

### Common issues

1. **OpenSearch CrashLoopBackOff**: Check `vm.max_map_count`. On Kubernetes, the sysctl init container handles this. On OpenShift, set it on the node or use a MachineConfig.

2. **GitHub rate limits**: Add multiple tokens in `github.tokens` for automatic rotation.

3. **Private repos not collecting**: Ensure tokens have `repo` scope. Check Mordred logs for auth errors.

## Uninstalling

```bash
helm uninstall grimoirelab -n grimoirelab
```

> **Note**: PVCs are not deleted automatically. To remove all data:
>
> ```bash
> kubectl delete pvc -l app.kubernetes.io/instance=grimoirelab -n grimoirelab
> ```

## License

This Helm chart is provided under the Apache 2.0 License. GrimoireLab itself is licensed under the GPL-3.0 License.
