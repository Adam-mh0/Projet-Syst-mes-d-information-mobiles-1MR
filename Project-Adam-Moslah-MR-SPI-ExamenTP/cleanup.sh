#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning NFV demo..."

sudo docker rm -f client r1 r2 srv1 srv2 2>/dev/null || true

sudo ovs-vsctl --if-exists del-br ovs-client
sudo ovs-vsctl --if-exists del-br ovs-transit
sudo ovs-vsctl --if-exists del-br ovs-server

sudo rm -f /var/run/netns/client /var/run/netns/r1 /var/run/netns/r2 /var/run/netns/srv1 /var/run/netns/srv2

for i in vc pvc vr1a pvr1a vr1b pvr1b vr2a pvr2a vr2b pvr2b vs1 pvs1 vs2 pvs2; do
    sudo ip link del "$i" 2>/dev/null || true
done

echo "Demo cleaned."
