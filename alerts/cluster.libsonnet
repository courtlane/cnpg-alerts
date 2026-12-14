{
  prometheusAlerts+:: {
    groups+: [
      {
        name: 'cloudnative-pg/cnpg-cluster',
        rules: [
          {
            alert: 'CNPGClusterHACritical',
            expr: |||
              max by (job) (cnpg_pg_replication_streaming_replicas - cnpg_pg_replication_is_wal_receiver_up) < 1
                and on (job)
              (max by (job) (cnpg_collector_replica_mode) == 0)
            |||,
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Cluster has no standby replicas!',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" has no ready standby replicas. Your cluster at a severe
                risk of data loss and downtime if the primary instance fails.

                The primary instance is still online and able to serve queries, although connections to the `-ro` endpoint
                will fail. The `-r` endpoint os operating at reduced capacity and all traffic is being served by the main.

                This can happen during a normal fail-over or automated minor version upgrades in a cluster with 2 or less
                instances. The replaced instance may need some time to catch-up with the cluster primary instance.

                This alarm will be always trigger if your cluster is configured to run with only 1 instance. In this
                case you may want to silence it.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterHACritical.md',
            },
          },
          {
            alert: 'CNPGClusterHAWarning',
            expr: |||
              max by (job) (cnpg_pg_replication_streaming_replicas - cnpg_pg_replication_is_wal_receiver_up) < 2
                and on (job)
              (max by (job) (cnpg_collector_replica_mode) == 0)
            |||,
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster less than 2 standby replicas.',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" has only {{ $value }} standby replicas, putting
                your cluster at risk if another instance fails. The cluster is still able to operate normally, although
                the `-ro` and `-r` endpoints operate at reduced capacity.

                This can happen during a normal fail-over or automated minor version upgrades. The replaced instance may
                need some time to catch-up with the cluster primary instance.

                This alarm will be constantly triggered if your cluster is configured to run with less than 3 instances.
                In this case you may want to silence it.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterHAWarning.md',
            },
          },
          {
            alert: 'CNPGClusterHighConnectionsCritical',
            expr: 'sum by (job, pod) (cnpg_backends_total) / max by (job, pod) (cnpg_pg_settings_setting{name="max_connections"}) * 100 > 95',
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Instance maximum number of connections critical!',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" instance {{ $labels.pod }} is using {{ $value }}% of
                the maximum number of connections.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterHighConnectionsCritical.md',
            },
          },
          {
            alert: 'CNPGClusterHighConnectionsWarning',
            expr: 'sum by (job, pod) (cnpg_backends_total) / max by (job, pod) (cnpg_pg_settings_setting{name="max_connections"}) * 100 > 80',
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Instance is approaching the maximum number of connections.',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" instance {{ $labels.pod }} is using {{ $value }}% of
                the maximum number of connections.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterHighConnectionsWarning.md',
            },
          },
          {
            alert: 'CNPGClusterHighReplicationLag',
            expr: 'max by (job) (cnpg_pg_replication_lag) > 1',
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster high replication lag',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" is experiencing a high replication lag of
                {{ $value }}s.

                High replication lag indicates network issues, busy instances, slow queries or suboptimal configuration.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterHighReplicationLag.md',
            },
          },
          {
            alert: 'CNPGInstanceMetricsAbsent',
            expr: 'up == 0 and on (job) last_over_time(cnpg_collector_up[7d])',
            'for': '10m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG instance metrics exporter is hung',
              description: |||
                CloudNativePG instance "{{ $labels.namespace }}/{{ $labels.pod }}" has had an unreachable metrics endpoint for 10 minutes, so its metrics exporter is hung.

                The lag, HA and replication alerts all read from this exporter and will not fire while it is down. A hung exporter has previously coincided with a frozen standby, so physical replication may be stuck and unmonitored. Check the instance directly.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGInstanceMetricsAbsent.md',
            },
          },
          {
            alert: 'CNPGClusterInstancesOnSameNode',
            expr: |||
              count by (namespace, created_by_name, node) (
                kube_pod_info{created_by_kind="Cluster"}
                and on (namespace, pod)
                last_over_time(cnpg_collector_up[1d])
              ) > 1
            |||,
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster instances are located on the same node.',
              description: |||
                CloudNativePG Cluster "{{ $labels.namespace }}/{{ $labels.created_by_name }}" has {{ $value }}
                instances on the same node {{ $labels.node }}.

                A failure or scheduled downtime of a single node will lead to a potential service disruption and/or data loss.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterInstancesOnSameNode.md',
            },
          },
          {
            alert: 'CNPGClusterLowDiskSpaceCritical',
            expr: |||
              max by (namespace, pod, persistentvolumeclaim) (
                (1 - kubelet_volume_stats_available_bytes / kubelet_volume_stats_capacity_bytes)
                * on (namespace, persistentvolumeclaim) group_left (pod)
                (
                  kube_pod_spec_volumes_persistentvolumeclaims_info
                  and on (namespace, pod)
                  last_over_time(cnpg_collector_up[1d])
                )
              ) * 100 > 90
            |||,
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Instance is running out of disk space!',
              description: 'CloudNativePG instance "{{ $labels.namespace }}/{{ $labels.pod }}" volume "{{ $labels.persistentvolumeclaim }}" is running extremely low on disk space. Check attached PVCs!',
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLowDiskSpaceCritical.md',
            },
          },
          {
            alert: 'CNPGClusterLowDiskSpaceWarning',
            expr: |||
              max by (namespace, pod, persistentvolumeclaim) (
                (1 - kubelet_volume_stats_available_bytes / kubelet_volume_stats_capacity_bytes)
                * on (namespace, persistentvolumeclaim) group_left (pod)
                (
                  kube_pod_spec_volumes_persistentvolumeclaims_info
                  and on (namespace, pod)
                  last_over_time(cnpg_collector_up[1d])
                )
              ) * 100 > 70
            |||,
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Instance is running out of disk space.',
              description: 'CloudNativePG instance "{{ $labels.namespace }}/{{ $labels.pod }}" volume "{{ $labels.persistentvolumeclaim }}" is running low on disk space. Check attached PVCs.',
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLowDiskSpaceWarning.md',
            },
          },
          {
            alert: 'CNPGClusterPhysicalReplicationLagCritical',
            expr: 'max by (job) (cnpg_pg_replication_lag) > 15',
            'for': '5m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Cluster very high physical replication lag',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" is experiencing a very high physical replication lag of {{ $value }}ms.

                High replication lag indicates network issues, busy instances, slow queries or suboptimal configuration.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterPhysicalReplicationLag.md',
            },
          },
          {
            alert: 'CNPGClusterPhysicalReplicationLagWarning',
            expr: 'max by (job) (cnpg_pg_replication_lag) > 1',
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster high physical replication lag',
              description: |||
                CloudNativePG Cluster "{{ $labels.job }}" is experiencing a high physical replication lag of {{ $value }}ms.

                High replication lag indicates network issues, busy instances, slow queries or suboptimal configuration.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterPhysicalReplicationLag.md',
            },
          },
        ],
      },
    ],
  },
}
