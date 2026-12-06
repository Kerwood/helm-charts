# capi-netbird

The [NetBird Kubernetes operator](https://docs.netbird.io/use-cases/kubernetes) for Talos Linux
clusters. It wraps the `netbird-operator` chart with safe webhook settings, and can create the
API key Secret and a NetworkRouter. It is made for installing with the
[Cluster API Add-on Provider Helm](https://github.com/kubernetes-sigs/cluster-api-addon-provider-helm),
but works with plain Helm too.

| Chart | NetBird operator |
|-------|------------------|
| 1.0.0 | 0.9.0            |

## What it installs

- The NetBird operator and its CRDs, like `NetworkRouter`, `NetworkResource` and `SidecarProfile`.
- The Secret with the NetBird API key, when `apiKey` is set.
- A `NetworkRouter`, when `router.enabled` is true.

## Requirements

- **cert-manager**, which issues the certificate for the operator's webhooks. Install it first.
- **A NetBird API key**, the access token of a service user. See
  [Creating a service user](https://docs.netbird.io/manage/public-api#creating-a-service-user).
- **For the router**, a custom DNS zone in NetBird.

The operator adds the NetBird sidecar to new pods through a webhook, and pods can't be created
while the webhook is down. This chart limits the webhook to namespaces other than `kube-system`,
`kube-public`, `kube-node-lease`, `cert-manager` and `netbird`, so the cluster can still start its
system pods and the operator itself. Install the chart in the `netbird` namespace.

## Values

```yaml
# Or leave it empty and create the Secret netbird-mgmt-api-key (key NB_API_KEY) yourself.
apiKey: <token>

router:
  enabled: true
  dnsZone: k8s.example.internal

netbird-operator:
  cluster:
    name: my-cluster
```

See [values.yaml](values.yaml) for the rest.

## Install with Helm

```sh
helm repo add kerwood https://kerwood.github.io/helm-charts
helm install netbird-operator kerwood/capi-netbird -n netbird --create-namespace -f values.yaml
```

## Install with Cluster API

The API key is better kept out of the HelmChartProxy, since its values are stored in plain text in
the management cluster. Create the Secret in each cluster instead, for example with a
ClusterResourceSet, and leave `apiKey` empty.

```yaml
apiVersion: addons.cluster.x-k8s.io/v1alpha1
kind: HelmChartProxy
metadata:
  name: netbird
  namespace: <namespace of the Clusters>
spec:
  clusterSelector:
    matchLabels:
      netbird: enabled
  repoURL: https://kerwood.github.io/helm-charts
  chartName: capi-netbird
  releaseName: netbird-operator
  namespace: netbird
  version: 1.0.0
  options:
    wait: true
    timeout: 10m
  valuesTemplate: |
    netbird-operator:
      cluster:
        name: {{ .Cluster.metadata.name }}
```

On a new cluster the install fails until cert-manager's CRDs exist, and the add-on provider
retries it until it works.
