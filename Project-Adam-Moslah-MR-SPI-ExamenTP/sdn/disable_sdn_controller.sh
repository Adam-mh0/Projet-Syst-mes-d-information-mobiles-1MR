#!/usr/bin/env bash
set -euo pipefail

for bridge in ovs-client ovs-transit ovs-server; do
    sudo ovs-vsctl del-controller "$bridge" || true
    sudo ovs-vsctl set-fail-mode "$bridge" standalone
    echo "Returned $bridge to standalone mode"
done
