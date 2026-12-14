{
  prometheusAlerts+:: {
    groups+: [
      {
        name: 'cloudnative-pg/cnpg-backup',
        rules: [
          {
            alert: 'CNPGBarmanBackupTooOld',
            expr: |||
              (time() - max by (job, namespace) (
                barman_cloud_cloudnative_pg_io_last_available_backup_timestamp
              )) / 3600 > %(backupMaxAgeHours)s
            ||| % $._config,
            'for': '10m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CloudNativePG backup too old',
              description: 'The newest successful backup for job {{ $labels.job }} is {{ printf "%%.2f" $value }} hours old, older than %(backupMaxAgeHours)s hours.' % $._config,
            },
          },
          {
            alert: 'CNPGBarmanRecentBackupFailed',
            expr: |||
              max by (job, namespace, prometheus) (
                barman_cloud_cloudnative_pg_io_last_failed_backup_timestamp
              ) >
              max by (job, namespace, prometheus) (
                barman_cloud_cloudnative_pg_io_last_available_backup_timestamp
              )
            |||,
            'for': '10m',
            labels: {
              severity: 'critical',
            },
            annotations: {
              summary: 'CloudNativePG recent backup failed',
              description: 'A backup failure occurred for job {{ $labels.job }} (namespace {{ $labels.namespace }}).',
            },
          },
        ],
      },
    ],
  },
}
