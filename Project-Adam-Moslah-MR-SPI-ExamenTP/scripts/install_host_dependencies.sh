#!/usr/bin/env bash
set -euo pipefail

sudo apt update
sudo apt install -y \
    docker.io \
    openvswitch-switch \
    iproute2 \
    iptables \
    curl \
    nano \
    git \
    python3-pip \
    python3-scapy

sudo systemctl enable --now docker
sudo systemctl enable --now openvswitch-switch

sudo modprobe openvswitch || true
sudo modprobe nfnetlink_queue || true

sudo python3 -m pip install NetfilterQueue --break-system-packages || true

echo "Host dependencies installed."
