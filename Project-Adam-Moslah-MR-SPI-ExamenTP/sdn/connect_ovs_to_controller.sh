#!/usr/bin/env bash
set -euo pipefail

CONTROLLER_IP="${1:-127.0.0.1}"
CONTROLLER_PORT="${2:-6633}"

for bridge in ovs-client ovs-transit ovs-server; do
    sudo ovs-vsctl set bridge "$bridge" protocols=OpenFlow13
    sudo ovs-vsctl set-controller "$bridge" "tcp:${CONTROLLER_IP}:${CONTROLLER_PORT}"
    sudo ovs-vsctl set-fail-mode "$bridge" secure
    echo "Connected $bridge to tcp:${CONTROLLER_IP}:${CONTROLLER_PORT}"
done

echo "OVS is now controlled by the SDN controller."
