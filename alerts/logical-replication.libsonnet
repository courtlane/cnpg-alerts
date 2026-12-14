{
  prometheusAlerts+:: {
    groups+: [
      {
        name: 'cloudnative-pg/cnpg-logical-replication',
        rules: [
          {
            alert: 'CNPGClusterLogicalReplicationErrorsCritical',
            expr: 'label_replace(max by (namespace, job, subname) (increase(cnpg_pg_stat_subscription_apply_error_count[5m]) + increase(cnpg_pg_stat_subscription_sync_error_count[5m])), "cnpg_cluster", "$1", "job", ".+/(.+)") >= 5',
            'for': '0m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Cluster critical logical replication errors',
              description: |||
                CloudNativePG Cluster's "{{ $labels.namespace }}/{{ $labels.cnpg_cluster }}" "{{ $labels.subname }}" subscription has experienced {{ $value }} errors in the last 5 minutes.

                CRITICAL: High error rate indicates persistent replication issues requiring immediate attention. This could lead to significant data inconsistency or complete replication failure. Errors include both apply errors and sync errors. The subscription may stop working if errors continue.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLogicalReplicationErrors.md',
            },
          },
          {
            alert: 'CNPGClusterLogicalReplicationErrors',
            expr: 'label_replace(max by (namespace, job, subname) (increase(cnpg_pg_stat_subscription_apply_error_count[5m]) + increase(cnpg_pg_stat_subscription_sync_error_count[5m])), "cnpg_cluster", "$1", "job", ".+/(.+)") > 0',
            'for': '1m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster logical replication errors detected',
              description: |||
                CloudNativePG Cluster's "{{ $labels.namespace }}/{{ $labels.cnpg_cluster }}" "{{ $labels.subname }}" subscription has experienced {{ $value }} errors.

                This includes both apply errors (during normal replication) and sync errors (during initial table sync). Errors indicate data consistency issues that need immediate attention to prevent data divergence.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLogicalReplicationErrors.md',
            },
          },
          {
            alert: 'CNPGClusterLogicalReplicationLaggingCritical',
            expr: |||
              (
                # Receipt lag - not receiving WAL data
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_receipt_lag_seconds), "cnpg_cluster", "$1", "job", ".+/(.+)") > 300
              ) or (
                # Apply lag - not applying received data
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_apply_lag_seconds), "cnpg_cluster", "$1", "job", ".+/(.+)") > 300
              ) or (
                # LSN distance - large amount of pending data
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_buffered_lag_bytes), "cnpg_cluster", "$1", "job", ".+/(.+)") / 1024^3 > 4
              )
            |||,
            'for': '2m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Cluster critical logical replication lag',
              description: |||
                CloudNativePG Cluster's "{{ $labels.namespace }}/{{ $labels.cnpg_cluster }}" "{{ $labels.subname }}" subscription is experiencing critical replication lag!
                Current lag: {{ $value }}s

                CRITICAL: The subscriber is significantly behind the publisher. Immediate action required. This could lead to significant data inconsistency, disk space exhaustion on publisher, or extended recovery time.
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLogicalReplicationLagging.md',
            },
          },
          {
            alert: 'CNPGClusterLogicalReplicationLagging',
            expr: |||
              (
                # Receipt lag - time since last message received
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_receipt_lag_seconds), "cnpg_cluster", "$1", "job", ".+/(.+)") > 60
              ) or (
                # Apply lag - time delay in applying changes
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_apply_lag_seconds), "cnpg_cluster", "$1", "job", ".+/(.+)") > 60
              ) or (
                # LSN distance - bytes pending to be applied
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_buffered_lag_bytes), "cnpg_cluster", "$1", "job", ".+/(.+)") / 1024^3 > 1
              )
            |||,
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster logical replication lagging',
              description: |||
                CloudNativePG Cluster's "{{ $labels.namespace }}/{{ $labels.cnpg_cluster }}" "{{ $labels.subname }}" subscription is experiencing replication lag.
                Current lag: {{ $value }}s

                This alert indicates the subscriber is falling behind the publisher. The lag could be receipt lag (not receiving WAL data fast enough due to network issues), apply lag (receiving data but not applying it fast enough due to resource contention), or LSN distance (large amount of pending data to be applied).
              |||,
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLogicalReplicationLagging.md',
            },
          },
          {
            alert: 'CNPGClusterLogicalReplicationStoppedCritical',
            expr: |||
              (
                # Subscription is explicitly disabled
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_enabled), "cnpg_cluster", "$1", "job", ".+/(.+)") == 0
              ) or (
                # Subscription is enabled but stuck (no worker process with significant lag)
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_enabled), "cnpg_cluster", "$1", "job", ".+/(.+)") == 1
                and label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_pid), "cnpg_cluster", "$1", "job", ".+/(.+)") == 0
                and label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_buffered_lag_bytes), "cnpg_cluster", "$1", "job", ".+/(.+)") / 1024^3 > 0.1
              )
            |||,
            'for': '15m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CNPG Cluster logical replication subscription CRITICAL',
              description: 'CloudNativePG Cluster\'s "{{ $labels.namespace }}/{{ $labels.cnpg_cluster }}" "{{ $labels.subname }}" subscription is in a critical state.\n\nCRITICAL: The subscription has been stopped for more than 15 minutes. This will lead to significant data divergence and requires immediate intervention.\n\nStatus: \nDuration: {{ $value }}s',
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLogicalReplicationStopped.md',
            },
          },
          {
            alert: 'CNPGClusterLogicalReplicationStopped',
            expr: |||
              (
                # Subscription is explicitly disabled
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_enabled), "cnpg_cluster", "$1", "job", ".+/(.+)") == 0
              ) or (
                # Subscription is enabled but stuck (no worker process with significant lag)
                label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_enabled), "cnpg_cluster", "$1", "job", ".+/(.+)") == 1
                and label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_pid), "cnpg_cluster", "$1", "job", ".+/(.+)") == 0
                and label_replace(max by (namespace, job, subname) (cnpg_pg_stat_subscription_buffered_lag_bytes), "cnpg_cluster", "$1", "job", ".+/(.+)") / 1024^3 > 0.1
              )
            |||,
            'for': '5m',
            labels: {
              severity: 'warning',
            },
            annotations: {
              summary: 'CNPG Cluster logical replication subscription stopped',
              description: 'CloudNativePG Cluster\'s "{{ $labels.namespace }}/{{ $labels.cnpg_cluster }}" "{{ $labels.subname }}" subscription is stopped.\n\nStatus: \n\nThe subscription is not actively replicating data. This could be intentional (disabled) or due to an issue preventing the subscription from working.',
              runbook_url: 'https://github.com/cloudnative-pg/charts/blob/main/charts/cluster/docs/runbooks/CNPGClusterLogicalReplicationStopped.md',
            },
          },
        ],
      },
    ],
  },
}
