# capi-cilium

Cilium for Talos Linux clusters, with LB-IPAM announced over BGP or L2, and Gateway API. It
wraps the [Cilium chart](https://docs.cilium.io/en/v1.20/helm-reference/) with the settings
Talos needs, and adds the BGP or L2 and LB-IPAM resources. It is made for installing with the
[Cluster API Add-on Provider Helm](https://github.com/kubernetes-sigs/cluster-api-addon-provider-helm),
but works with plain Helm too.

| Chart | Cilium | Gateway API CRDs | Kubernetes |
|-------|--------|------------------|------------|
| 1.1.1 | 1.20.5 | v1.6.3           | 1.33 - 1.37¹ |
| 1.1.0 | 1.20.5 | v1.6.3           | 1.33 - 1.37¹ |
| 1.0.3 | 1.20.5 | v1.6.3           | 1.33 - 1.37¹ |
| 1.0.2 | 1.20.5 | v1.6.3           | 1.33 - 1.36 |
| 1.0.1 | 1.20.5 | v1.6.3           | 1.33 - 1.36 |
| 1.0.0 | 1.20.5 | v1.6.3           | 1.33 - 1.36 |

¹ Cilium 1.20 officially supports Kubernetes 1.33 to 1.36. The chart also installs on 1.37, but
that combination isn't officially supported by Cilium.

## What it installs

- Cilium, with kube-proxy replacement, native routing, the BGP control plane and Gateway API.
- A `CiliumLoadBalancerIPPool` for each pool in `loadBalancerIPPools`. The first and last IP of
  each CIDR, like .0 and .255, aren't handed out unless the pool sets `allowFirstLastIPs: true`.
  A pool can also hand out `ranges` of IPs, given by `start` and `stop`, and be kept for some
  Services with a `serviceSelector`, which can match `io.kubernetes.service.name` and
  `io.kubernetes.service.namespace` besides the Service's labels.
- With `hubbleUI.httpRoute.enabled`, an `HTTPRoute` for the Hubble UI on an existing Gateway, like
  the one from `capi-gateway`. It needs `cilium.hubble.relay.enabled` and `cilium.hubble.ui.enabled`,
  and is only created once the Gateway API CRDs exist, so from the first upgrade on a new cluster.
- With `announce: bgp`, the default, a `CiliumBGPClusterConfig`, `CiliumBGPPeerConfig` and
  `CiliumBGPAdvertisement`, that announce every LoadBalancer IP to the peers in `bgp.peers`.
- With `announce: l2`, a `CiliumL2AnnouncementPolicy` instead: a node answers ARP for each
  LoadBalancer IP on the interfaces in `l2.interfaces`, so no BGP router is needed. The pools
  must then be in the subnet the nodes share with the router. It needs
  `cilium.l2announcements.enabled: true`, and `cilium.bgpControlPlane.enabled: false` is fitting.
- The Gateway API CRDs, standard channel. They are kept when the chart is uninstalled.
- The `cilium` GatewayClass.

## Talos requirements

The cluster must be created without Flannel and kube-proxy.

```yaml
apiVersion: v1alpha1
kind: KubeFlannelCNIConfig
$patch: delete
---
apiVersion: v1alpha1
kind: KubeProxyConfig
enabled: false
```

By default, only nodes with the label `bgp: enabled` run a BGP speaker. Change it with
`bgp.nodeSelector`.

## L2 instead of BGP

Without a BGP router, a node answers ARP for each LoadBalancer IP, like a VIP, and another node
takes over when it goes. The LoadBalancer IPs must be in the nodes' own subnet, like the other half
of it:

```yaml
announce: l2
l2:
  interfaces:
    - ^eth0$
loadBalancerIPPools:
  - name: lb-pool
    cidrs:
      - 10.0.30.128/25
cilium:
  l2announcements:
    enabled: true
  bgpControlPlane:
    enabled: false
```

## Values

The values below are required. See [values.yaml](values.yaml) for the rest.

```yaml
loadBalancerIPPools:
  - name: lb-pool
    cidrs:
      - 10.0.100.0/24

bgp:
  localASN: 64513
  peers:
    - name: router
      address: 10.0.30.1
      asn: 64512
```

## Install with Helm

```sh
helm repo add kerwood https://kerwood.github.io/helm-charts
helm install cilium kerwood/capi-cilium -n kube-system -f values.yaml
```

## Install with Cluster API

```yaml
apiVersion: addons.cluster.x-k8s.io/v1alpha1
kind: HelmChartProxy
metadata:
  name: cilium
  namespace: <namespace of the Clusters>
spec:
  clusterSelector:
    matchLabels:
      cni: cilium
  repoURL: https://kerwood.github.io/helm-charts
  chartName: capi-cilium
  releaseName: cilium
  namespace: kube-system
  version: 1.0.0
  valuesTemplate: |
    loadBalancerIPPools:
      - name: lb-pool
        cidrs:
          - 10.0.100.0/24
    bgp:
      localASN: 64513
      peers:
        - name: router
          address: 10.0.30.1
          asn: 64512
```

## Updating the CRDs

The CRDs are stored without their descriptions, to keep the release below the 1 MiB limit
of the Secret Helm stores it in. Use the script to update them for a new Cilium version.

```sh
hack/update-crds.sh <cilium version> <gateway api version>
```

The Gateway API version must be the one Cilium is built against, which is the version of
`sigs.k8s.io/gateway-api` in Cilium's `go.mod`.
