#!/usr/bin/env bash
set -euo pipefail

sudo apt update
sudo apt install -y python3-pip
sudo python3 -m pip install os-ken --break-system-packages

echo "OS-Ken installed. Run: sudo osken-manager sdn/sdn_controller.py"
