#!/usr/bin/env python3
"""
NFV functions running inside r1:
- HTTP content filter using NetfilterQueue + Scapy
- DNS-based load balancer for app.local

The packets are sent to this program by iptables NFQUEUE rules.
"""

from itertools import cycle
import threading

from netfilterqueue import NetfilterQueue
from scapy.all import IP, TCP, UDP, DNS, DNSQR, DNSRR, Raw, send

# Simple blacklist used for the HTTP filter demo.
BLACKLIST = [b"facebook", b"tiktok", b"reddit", b"badword"]

# DNS name handled by the transparent DNS load balancer.
DOMAIN = b"app.local."
BACKENDS = cycle(["10.0.2.10", "10.0.2.11"])


def http_filter(packet):
    """Accept or drop HTTP packets depending on their payload."""
    try:
        ip = IP(packet.get_payload())

        if ip.haslayer(TCP) and ip.haslayer(Raw):
            payload = bytes(ip[Raw].load).lower()

            if any(word in payload for word in BLACKLIST):
                print("[HTTP FILTER] blocked blacklisted HTTP packet", flush=True)
                packet.drop()
                return

        packet.accept()

    except Exception as error:
        print(f"[HTTP FILTER ERROR] {error}", flush=True)
        packet.accept()


def dns_load_balancer(packet):
    """Reply to DNS queries for app.local with alternating backend IPs."""
    try:
        ip = IP(packet.get_payload())

        if ip.haslayer(UDP) and ip.haslayer(DNS) and ip.haslayer(DNSQR):
            qname = ip[DNSQR].qname.lower()

            if qname == DOMAIN:
                chosen_ip = next(BACKENDS)

                response = (
                    IP(src=ip[IP].dst, dst=ip[IP].src)
                    / UDP(sport=ip[UDP].dport, dport=ip[UDP].sport)
                    / DNS(
                        id=ip[DNS].id,
                        qr=1,
                        aa=1,
                        rd=ip[DNS].rd,
                        ra=1,
                        qd=ip[DNS].qd,
                        ancount=1,
                        an=DNSRR(
                            rrname=ip[DNSQR].qname,
                            ttl=5,
                            rdata=chosen_ip,
                        ),
                    )
                )

                send(response, verbose=False)
                print(f"[DNS LB] {qname.decode()} -> {chosen_ip}", flush=True)
                packet.drop()
                return

        packet.accept()

    except Exception as error:
        print(f"[DNS LB ERROR] {error}", flush=True)
        packet.accept()


def run_queue(queue_number, callback):
    nfq = NetfilterQueue()
    nfq.bind(queue_number, callback)
    try:
        nfq.run()
    finally:
        nfq.unbind()


if __name__ == "__main__":
    print("[NFV] HTTP filter running on queue 1", flush=True)
    print("[NFV] DNS load balancer running on queue 2", flush=True)

    http_thread = threading.Thread(target=run_queue, args=(1, http_filter), daemon=True)
    http_thread.start()

    run_queue(2, dns_load_balancer)
