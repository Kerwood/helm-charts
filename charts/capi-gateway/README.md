# capi-gateway

A shared [Gateway API](https://gateway-api.sigs.k8s.io/) Gateway for clusters made with the
`capi-cilium` chart, with a wildcard certificate from Let's Encrypt. Apps only add an `HTTPRoute`
with a hostname under the Gateway's. It is made for installing with the
[Cluster API Add-on Provider Helm](https://github.com/kubernetes-sigs/cluster-api-addon-provider-helm),
but works with plain Helm too.

Made for the Gateway API 1.6, which `capi-cilium` installs.

## What it installs

- A `Gateway` with an HTTP listener on port 80, for `gateway.hostname`.
- With `tls.enabled`:
  - an HTTPS listener on port 443, with the certificate below;
  - an `HTTPRoute` that redirects everything on port 80 to HTTPS;
  - a cert-manager `Issuer` for Let's Encrypt, using a DNS-01 challenge with any DNS provider
    cert-manager supports, `tls.dns01`;
  - a `Certificate` for `gateway.hostname`, like `*.apps.example.com`;
  - a Job, run by Helm before the rest, that waits until cert-manager's API answers, so the
    chart can be installed together with cert-manager.

With TLS, routes from other namespaces attach to the HTTPS listener only, so their hostnames
can't be reached over plain HTTP.

## Requirements

- **Cilium's Gateway API support**, like `capi-cilium` sets up. The Gateway API CRDs must exist
  before the chart is installed.
- **A fixed address, if you want one.** `gateway.address` must be in a LoadBalancer pool that
  selects the Gateway's Service, `cilium-gateway-<gateway.name>` in the release's namespace. For
  example, with `capi-cilium`:

  ```yaml
  loadBalancerIPPools:
    - name: lb-pool
      ranges:
        - start: 10.0.100.2
          stop: 10.0.100.254
    - name: gateway
      cidrs: [10.0.100.1/32]
      allowFirstLastIPs: true
      serviceSelector:
        matchLabels:
          io.kubernetes.service.namespace: gateway
          io.kubernetes.service.name: cilium-gateway-default
  ```

- **For TLS:**
  - cert-manager.
  - The DNS provider's credentials, in a Secret in the release's namespace that `tls.dns01`
    refers to. For Cloudflare, an API token with **Zone > DNS > Edit** and **Zone > Zone > Read**,
    for the domain only.
  - If the hostname only resolves inside your network, run cert-manager with
    `--dns01-recursive-nameservers-only` and `--dns01-recursive-nameservers=1.1.1.1:53`.
    Otherwise its check of the challenge's TXT record asks your own DNS, which doesn't have it.
    Let's Encrypt itself only looks at public DNS.

## Values

```yaml
gateway:
  name: default
  address: 10.0.100.1
  hostname: "*.apps.example.com"

tls:
  enabled: true
  # Let's Encrypt issues the same certificate at most 5 times a week, so test with staging:
  # server: https://acme-staging-v02.api.letsencrypt.org/directory

  # The DNS-01 solver, as cert-manager's Issuer takes it, see
  # https://cert-manager.io/docs/configuration/acme/dns01/
  dns01:
    cloudflare:
      apiTokenSecretRef:
        name: acme-dns01
        key: api-token
```

Without `tls.dns01`, the chart uses Cloudflare with the Secret in `tls.cloudflare.apiTokenSecret`,
as before 1.1.0.

```sh
kubectl create namespace gateway
kubectl -n gateway create secret generic acme-dns01 --from-literal=api-token=<token>
helm install gateway capi-gateway -n gateway -f values.yaml
```

An app then attaches with:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: hubble
  namespace: kube-system
spec:
  parentRefs:
    - name: default
      namespace: gateway
  hostnames: ["hubble.apps.example.com"]
  rules:
    - backendRefs:
        - name: hubble-ui
          port: 80
```
