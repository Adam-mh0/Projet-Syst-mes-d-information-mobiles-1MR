# Exemples de sorties de démonstration

Ces exemples servent à montrer les résultats attendus pendant la présentation.

## Conteneurs Docker

```text
CONTAINER ID   IMAGE      COMMAND            STATUS          NAMES
...            nfv-base   "sleep infinity"   Up              srv2
...            nfv-base   "sleep infinity"   Up              srv1
...            nfv-base   "sleep infinity"   Up              r2
...            nfv-base   "sleep infinity"   Up              r1
...            nfv-base   "sleep infinity"   Up              client
```

## OSPF

```text
Neighbor ID     Pri State           Address         Interface
2.2.2.2           1 Full/DR          10.0.12.2       eth1:10.0.12.1
```

## Ping client vers serveur

```text
3 packets transmitted, 3 received, 0% packet loss
```

## HTTP

```text
Hello from SERVER 1
Hello from SERVER 2
```

## DNS load balancing

```text
10.0.2.10
10.0.2.11
10.0.2.10
10.0.2.11
```

## HTTP filter

```text
curl: (28) Operation timed out after 3022 milliseconds with 0 bytes received
[HTTP FILTER] blocked blacklisted HTTP packet
```

## Traffic control

```text
Before tc:  high bandwidth
After tc:   close to 1 Mbit/sec
```
