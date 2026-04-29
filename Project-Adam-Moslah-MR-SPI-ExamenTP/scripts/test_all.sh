#!/usr/bin/env bash
set +e

echo "========== Docker containers =========="
sudo docker ps

echo "\n========== OVS bridges =========="
sudo ovs-vsctl show

echo "\n========== OSPF neighbor on r1 =========="
sudo docker exec r1 vtysh -c "show ip ospf neighbor"

echo "\n========== Routes =========="
sudo docker exec r1 ip route
sudo docker exec r2 ip route

echo "\n========== Ping client -> srv1 =========="
sudo docker exec client ping -c 3 10.0.2.10

echo "\n========== HTTP servers =========="
sudo docker exec client curl http://10.0.2.10/
sudo docker exec client curl http://10.0.2.11/

echo "\n========== HTTP filter: blocked word =========="
sudo docker exec client curl -m 3 "http://10.0.2.10/?q=facebook"

echo "\n========== NFV logs =========="
sudo docker exec r1 tail -n 20 /tmp/nfv.log

echo "\n========== DNS load balancer =========="
sudo docker exec client dig @10.0.2.1 app.local +short
sudo docker exec client dig @10.0.2.1 app.local +short
sudo docker exec client dig @10.0.2.1 app.local +short
sudo docker exec client dig @10.0.2.1 app.local +short

echo "\n========== Firewall rules =========="
sudo docker exec r1 iptables -L FORWARD -n -v

echo "\n========== Traffic control test =========="
sudo docker exec client iperf3 -c 10.0.2.10 -t 5
sudo docker exec r1 tc qdisc add dev eth1 root tbf rate 1mbit burst 32kbit latency 400ms
sudo docker exec client iperf3 -c 10.0.2.10 -t 5
sudo docker exec r1 tc qdisc del dev eth1 root

echo "\nAll demo tests executed."
