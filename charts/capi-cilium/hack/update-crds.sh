#!/usr/bin/env bash
# Downloads the CRDs this chart ships, and strips the description fields from
# their schemas. Without the descriptions the chart stays below the 1 MiB
# limit of the Secret Helm stores each release in. The only loss is the help
# text in "kubectl explain".
#
# Usage: hack/update-crds.sh <cilium version> <gateway api version>
# Example: hack/update-crds.sh 1.20.5 v1.6.3
set -o errexit -o nounset -o pipefail

CILIUM_VERSION=${1:?cilium version, e.g. 1.20.5}
GATEWAY_API_VERSION=${2:?gateway api version, e.g. v1.6.3}
CHART_DIR=$(cd "$(dirname "$0")/.." && pwd)

# Deletes every "description" whose value is a string. A property that is
# named "description" has a map as value, and is kept.
strip() {
  yq -i 'del(.. | select(tag == "!!map" and has("description")) | .description | select(tag == "!!str"))' "$1"
}

# The Cilium CRDs used by the templates. They are in crds/, so Helm creates
# them before the templates. The Cilium operator keeps them up to date after
# that, like all its other CRDs.
for crd in v2/ciliumloadbalancerippools v2/ciliumbgpclusterconfigs v2/ciliumbgppeerconfigs \
  v2/ciliumbgpadvertisements v2alpha1/ciliuml2announcementpolicies; do
  file="$CHART_DIR/crds/$(basename "$crd").yaml"
  curl -sSfL -o "$file" \
    "https://raw.githubusercontent.com/cilium/cilium/v$CILIUM_VERSION/pkg/k8s/apis/cilium.io/client/crds/$crd.yaml"
  strip "$file"
done

# The Gateway API CRDs, standard channel.
rm -f "$CHART_DIR"/files/gateway-api-*-standard-install.yaml
GATEWAY_FILE="$CHART_DIR/files/gateway-api-$GATEWAY_API_VERSION-standard-install.yaml"
curl -sSfL -o "$GATEWAY_FILE" \
  "https://github.com/kubernetes-sigs/gateway-api/releases/download/$GATEWAY_API_VERSION/standard-install.yaml"
strip "$GATEWAY_FILE"

