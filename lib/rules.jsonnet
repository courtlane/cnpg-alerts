// One plain Prometheus rule file and one PrometheusRule per alert group.
// Render with: jsonnet -S -m build lib/rules.jsonnet
local groups = (import '../mixin.libsonnet').prometheusAlerts.groups;
local yaml(doc) = std.manifestYamlDoc(doc, indent_array_in_object=false, quote_keys=false);
local short(group) = std.split(group.name, '/')[1];

{
  [short(group) + '-rules.yaml']: yaml({ groups: [group] })
  for group in groups
} + {
  [short(group) + '-prometheusrule.yaml']: yaml({
    apiVersion: 'monitoring.coreos.com/v1',
    kind: 'PrometheusRule',
    metadata: { name: short(group) },
    spec: { groups: [group] },
  })
  for group in groups
}
