FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Base image used by all containers in the NFV demo.
# It contains routing, troubleshooting and packet-processing tools.
RUN apt-get update && apt-get install -y \
    iproute2 \
    iputils-ping \
    iptables \
    tcpdump \
    curl \
    dnsutils \
    iperf3 \
    python3 \
    python3-pip \
    python3-dev \
    build-essential \
    libnetfilter-queue-dev \
    python3-scapy \
    frr \
    frr-pythontools \
    net-tools \
    procps \
    && pip3 install --no-cache-dir NetfilterQueue \
    && rm -rf /var/lib/apt/lists/*

CMD ["sleep", "infinity"]
