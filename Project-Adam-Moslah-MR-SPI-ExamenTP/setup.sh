#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IMAGE_NAME="nfv-base"

info() {
    echo -e "\033[1;34m$1\033[0m"
}

ok() {
    echo -e "\033[1;32m$1\033[0m"
}

info "[1] Cleaning old demo if it exists..."
sudo docker rm -f client r1 r2 srv1 srv2 2>/dev/null || true

sudo ovs-vsctl --if-exists del-br ovs-client
sudo ovs-vsctl --if-exists del-br ovs-transit
sudo ovs-vsctl --if-exists del-br ovs-server

sudo rm -f /var/run/netns/client /var/run/netns/r1 /var/run/netns/r2 /var/run/netns/srv1 /var/run/netns/srv2

for i in vc pvc vr1a pvr1a vr1b pvr1b vr2a pvr2a vr2b pvr2b vs1 pvs1 vs2 pvs2; do
    sudo ip link del "$i" 2>/dev/null || true
done

info "[2] Creating OVS switches..."
sudo ovs-vsctl add-br ovs-client
sudo ovs-vsctl add-br ovs-transit
sudo ovs-vsctl add-br ovs-server

# Standalone mode keeps forwarding available even without the optional SDN controller.
sudo ovs-vsctl set-fail-mode ovs-client standalone
sudo ovs-vsctl set-fail-mode ovs-transit standalone
sudo ovs-vsctl set-fail-mode ovs-server standalone

info "[3] Creating Docker containers..."
sudo docker run -dit --name client --network none --privileged "$IMAGE_NAME"
sudo docker run -dit --name r1     --network none --privileged "$IMAGE_NAME"
sudo docker run -dit --name r2     --network none --privileged "$IMAGE_NAME"
sudo docker run -dit --name srv1   --network none --privileged "$IMAGE_NAME"
sudo docker run -dit --name srv2   --network none --privileged "$IMAGE_NAME"

info "[4] Creating network namespace links..."
create_ns() {
    local name="$1"
    local pid
    pid=$(sudo docker inspect -f '{{.State.Pid}}' "$name")
    sudo ln -sfT "/proc/$pid/ns/net" "/var/run/netns/$name"
}

create_ns client
create_ns r1
create_ns r2
create_ns srv1
create_ns srv2

connect_container() {
    local container="$1"
    local bridge="$2"
    local host_if="$3"
    local cont_if="$4"
    local ipaddr="$5"
    local peer_if="p${host_if}"

    sudo ip link add "$host_if" type veth peer name "$peer_if"
    sudo ovs-vsctl add-port "$bridge" "$host_if"
    sudo ip link set "$host_if" up

    sudo ip link set "$peer_if" netns "$container"
    sudo ip netns exec "$container" ip link set "$peer_if" name "$cont_if"
    sudo ip netns exec "$container" ip addr add "$ipaddr" dev "$cont_if"
    sudo ip netns exec "$container" ip link set "$cont_if" up
    sudo ip netns exec "$container" ip link set lo up
}

info "[5] Connecting containers to OVS..."
connect_container client ovs-client  vc   eth0 10.0.1.10/24
connect_container r1     ovs-client  vr1a eth0 10.0.1.1/24

connect_container r1     ovs-transit vr1b eth1 10.0.12.1/30
connect_container r2     ovs-transit vr2a eth0 10.0.12.2/30

connect_container r2     ovs-server  vr2b eth1 10.0.2.1/24
connect_container srv1   ovs-server  vs1  eth0 10.0.2.10/24
connect_container srv2   ovs-server  vs2  eth0 10.0.2.11/24

info "[6] Setting default routes..."
sudo ip netns exec client ip route replace default via 10.0.1.1
sudo ip netns exec srv1   ip route replace default via 10.0.2.1
sudo ip netns exec srv2   ip route replace default via 10.0.2.1

info "[7] Enabling routing on r1 and r2..."
sudo docker exec r1 sysctl -w net.ipv4.ip_forward=1
sudo docker exec r2 sysctl -w net.ipv4.ip_forward=1
sudo docker exec r1 sysctl -w net.ipv4.conf.all.rp_filter=0
sudo docker exec r2 sysctl -w net.ipv4.conf.all.rp_filter=0

info "[8] Configuring FRR OSPF..."
cat > /tmp/r1-frr.conf <<'FRR_R1'
frr defaults traditional
hostname r1
service integrated-vtysh-config
ip forwarding

router ospf
 ospf router-id 1.1.1.1
 network 10.0.1.0/24 area 0
 network 10.0.12.0/30 area 0
FRR_R1

cat > /tmp/r2-frr.conf <<'FRR_R2'
frr defaults traditional
hostname r2
service integrated-vtysh-config
ip forwarding

router ospf
 ospf router-id 2.2.2.2
 network 10.0.12.0/30 area 0
 network 10.0.2.0/24 area 0
FRR_R2

sudo docker cp /tmp/r1-frr.conf r1:/etc/frr/frr.conf
sudo docker cp /tmp/r2-frr.conf r2:/etc/frr/frr.conf

sudo docker exec r1 bash -c "sed -i 's/^zebra=no/zebra=yes/; s/^ospfd=no/ospfd=yes/; s/^vtysh_enable=no/vtysh_enable=yes/' /etc/frr/daemons && chown frr:frr /etc/frr/frr.conf /etc/frr/daemons && service frr restart || service frr start"
sudo docker exec r2 bash -c "sed -i 's/^zebra=no/zebra=yes/; s/^ospfd=no/ospfd=yes/; s/^vtysh_enable=no/vtysh_enable=yes/' /etc/frr/daemons && chown frr:frr /etc/frr/frr.conf /etc/frr/daemons && service frr restart || service frr start"

info "[9] Starting web servers..."
sudo docker exec srv1 bash -c "mkdir -p /www && echo 'Hello from SERVER 1' > /www/index.html && cd /www && nohup python3 -m http.server 80 > /tmp/http.log 2>&1 &"
sudo docker exec srv2 bash -c "mkdir -p /www && echo 'Hello from SERVER 2' > /www/index.html && cd /www && nohup python3 -m http.server 80 > /tmp/http.log 2>&1 &"
sudo docker exec srv1 iperf3 -s -D

info "[10] Installing firewall and NFQUEUE rules on r1..."
sudo docker exec r1 iptables -F
sudo docker exec r1 iptables -P FORWARD DROP

# Important order: HTTP/DNS go to NFQUEUE before the ESTABLISHED rule,
# otherwise the HTTP payload may bypass the Python filter.
sudo docker exec r1 iptables -A FORWARD -p tcp --dport 80 -j NFQUEUE --queue-num 1
sudo docker exec r1 iptables -A FORWARD -p udp --dport 53 -j NFQUEUE --queue-num 2
sudo docker exec r1 iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
sudo docker exec r1 iptables -A FORWARD -p tcp --dport 5201 -j ACCEPT
sudo docker exec r1 iptables -A FORWARD -p icmp -j ACCEPT

info "[11] Starting Python NFV functions on r1..."
sudo docker cp "$PROJECT_DIR/nfv_functions.py" r1:/root/nfv_functions.py
sudo docker exec r1 pkill -f nfv_functions.py 2>/dev/null || true
sudo docker exec r1 bash -c "nohup python3 /root/nfv_functions.py > /tmp/nfv.log 2>&1 &"

ok ""
ok "================================================="
ok "NFV Docker + OVS + FRR demo is ready."
ok "Use docs/demo_commands.md for the test commands."
ok "================================================="
