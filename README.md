# cnpg-alerts

Prometheus alerts for [CloudNativePG](https://cloudnative-pg.io), the PostgreSQL operator for Kubernetes.

The upstream [`cluster` Helm chart][upstream-chart] creates a separate `PrometheusRule` for every PostgreSQL cluster,
with its namespace and pod names hardcoded in the rules. This project drops those hardcoded labels and reworks the
rules, so you install them once and they cover all your clusters. It also adds a few opinionated alerts, such as
backup alerts.

[upstream-chart]: https://github.com/cloudnative-pg/charts/tree/main/charts/cluster/prometheus_rules

## Installation

Apply the manifests from the latest release, one `PrometheusRule` per alert group:

```sh
kubectl apply -n monitoring \
  -f https://github.com/courtlane/cnpg-alerts/releases/latest/download/cnpg-cluster-prometheusrule.yaml \
  -f https://github.com/courtlane/cnpg-alerts/releases/latest/download/cnpg-logical-replication-prometheusrule.yaml \
  -f https://github.com/courtlane/cnpg-alerts/releases/latest/download/cnpg-backup-prometheusrule.yaml
```

Leave out any group you do not need.

Or build it from source:

```sh
git clone https://github.com/courtlane/cnpg-alerts.git
cd cnpg-alerts
make build
```

This needs `jsonnet` and writes two files per alert group into `build/`: `<group>-prometheusrule.yaml` and
`<group>-rules.yaml` (a plain rule file).

To read the rules on GitHub, open [`build/`](build/). The files there are rendered from the current `main` and can
differ from the latest release.

## Requirements

| Alerts | Metrics from |
| --- | --- |
| all | CNPG instances, scraped through a `PodMonitor` |
| `CNPGClusterInstancesOnSameNode`, `CNPGClusterLowDiskSpace*` | kube-state-metrics |
| `CNPGClusterLowDiskSpace*` | kubelet volume stats |
| `CNPGClusterLogicalReplication*` | custom `pg_stat_subscription` query, see below |
| `CNPGBarman*` | [barman-cloud plugin](https://github.com/cloudnative-pg/plugin-barman-cloud) |

### Optional: Logical replication alerts

The alerts of the group `cloudnative-pg/cnpg-logical-replication` read `cnpg_pg_stat_subscription_*` metrics, which
CNPG does not export by default. Attach the custom `pg_stat_subscription` query from the upstream chart to each
PostgreSQL cluster with `spec.monitoring.customQueriesConfigMap`. Without the query, or without a logical replication
subscription, there is no data and these alerts never fire.

## Configuration

| Option | Default | Description |
| --- | --- | --- |
| `backupMaxAgeHours` | `28` | `CNPGBarmanBackupTooOld` fires when the newest backup is older than this many hours. |

The options live in `config.libsonnet`. Edit a value there and run `make build` again. The release files use the
defaults.

## Alerts

| Alert | Severity | For |
| --- | --- | --- |
| `CNPGClusterHACritical` | critical | 5m |
| `CNPGClusterHAWarning` | warning | 5m |
| `CNPGClusterHighConnectionsCritical` | critical | 5m |
| `CNPGClusterHighConnectionsWarning` | warning | 5m |
| `CNPGClusterHighReplicationLag` | warning | 5m |
| `CNPGInstanceMetricsAbsent` | critical | 10m |
| `CNPGClusterInstancesOnSameNode` | warning | 5m |
| `CNPGClusterLowDiskSpaceCritical` | critical | 5m |
| `CNPGClusterLowDiskSpaceWarning` | warning | 5m |
| `CNPGClusterPhysicalReplicationLagCritical` | critical | 5m |
| `CNPGClusterPhysicalReplicationLagWarning` | warning | 5m |
| `CNPGClusterLogicalReplicationErrorsCritical` | critical | 0m |
| `CNPGClusterLogicalReplicationErrors` | warning | 1m |
| `CNPGClusterLogicalReplicationLaggingCritical` | critical | 2m |
| `CNPGClusterLogicalReplicationLagging` | warning | 5m |
| `CNPGClusterLogicalReplicationStoppedCritical` | critical | 15m |
| `CNPGClusterLogicalReplicationStopped` | warning | 5m |
| `CNPGBarmanBackupTooOld` | critical | 10m |
| `CNPGBarmanRecentBackupFailed` | critical | 10m |

## Notes

- A CNPG cluster is identified by `job` (`<namespace>/<PodMonitor name>`), which is unique only inside one Kubernetes
  cluster.
- The HA alerts use absolute standby counts: fewer than 3 instances fires the warning permanently.

## Changes compared to upstream

### cloudnative-pg/cnpg-cluster

| Alert | Change | Why |
| --- | --- | --- |
| `CNPGClusterHACritical`, `CNPGClusterHAWarning` | Selectors removed. | Upstream already groups `by (job)`, one result per CNPG cluster. |
| `CNPGClusterHighConnectionsCritical`, `CNPGClusterHighConnectionsWarning` | Selectors removed; `by (pod)` → `by (job, pod)`. | Pod names can repeat across namespaces. |
| `CNPGClusterHighReplicationLag`, `CNPGClusterPhysicalReplicationLagCritical`, `CNPGClusterPhysicalReplicationLagWarning` | Selectors removed; `max(...)` → `max by (job) (...)`. | A bare `max` merges all CNPG clusters into one value. |
| `CNPGInstanceMetricsAbsent` | `up == 0` is limited to jobs that delivered CNPG metrics in the last 7 days. | The selector was the only thing marking a target as CNPG. Also fires when all instances are down. |
| `CNPGClusterInstancesOnSameNode` | Counts pods owned by a `Cluster` resource that reported CNPG metrics in the last day, per CNPG cluster and node. | `kube_pod_info` covers every pod; two CNPG clusters may share a node. |
| `CNPGClusterLowDiskSpaceCritical`, `CNPGClusterLowDiskSpaceWarning` | One expression over all volumes mounted by CNPG pods, per volume. | Upstream finds volumes by cluster name; the alert now names the full volume. |
| `CNPGClusterOffline` | Removed. | Needs a known cluster name; covered by `CNPGInstanceMetricsAbsent`. |
| `CNPGClusterZoneSpreadWarning` | Removed. | Needs node zone labels and the instance count, neither is available. |

### cloudnative-pg/cnpg-logical-replication

| Alert | Change | Why |
| --- | --- | --- |
| all six `CNPGClusterLogicalReplication*` | `label_replace` writes to `cnpg_cluster` instead of `cluster`; `{{ .subname }}` → `{{ $labels.subname }}`. | `cluster` is the Kubernetes cluster here; the subname reference was an upstream bug. |

### cloudnative-pg/cnpg-backup

This group is not part of the upstream chart. `CNPGBarmanBackupTooOld` and `CNPGBarmanRecentBackupFailed` were added
by this project and use the metrics of the barman-cloud plugin.

## License

[Apache License 2.0](LICENSE), the same as upstream. See [NOTICE](NOTICE) for attribution.
