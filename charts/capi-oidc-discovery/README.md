# capi-oidc-discovery

Publishes a cluster's service account issuer discovery document and signing
keys, so cloud providers can trust the cluster's service account tokens with
workload identity federation (AWS, Azure, GCP, Vault). Made for installing
with the Cluster API Add-on Provider Helm, in clusters made with the
`capi-cilium` and `capi-gateway` charts.

The proxy is [k8s-jwks-proxy](https://github.com/gawsoftpl/k8s-apiserver-oidc-reverse-proxy).
It reads `/.well-known/openid-configuration` and `/openid/v1/jwks` from the API
server with its own service account, so the API server needs no anonymous
access, and serves nothing else.

The API server's `--service-account-issuer` must be `https://<hostname>`, and
`--service-account-jwks-uri` should be `https://<hostname>/openid/v1/jwks`.

It is a thin wrapper: the `k8s-jwks-proxy` chart runs the proxy, its Service
and an HTTPRoute, and this chart adds a `ProxyService` for the
[netbird-proxy-operator](https://github.com/kerwood/netbird-proxy-operator),
which publishes the hostname on the NetBird reverse proxy without login.

```yaml
hostname: oidc.mycluster.example.com

# A public, login-free service on the NetBird reverse proxy.
netbird:
  enabled: true
  # Optional: who may connect. Allow the countries your cloud provider
  # fetches the keys from.
  accessRestrictions:
    crowdsec: enforce
    allowedCountries: [DK, IE, US]

k8s-jwks-proxy:
  service:
    type: LoadBalancer   # the operator exposes LoadBalancer Services
  # The discovery paths on the shared Gateway, for the cluster's own network.
  httpRoute:
    enabled: true
    gatewayName: default
    gatewayNamespace: gateway
    hostnames: [oidc.mycluster.example.com]
```
