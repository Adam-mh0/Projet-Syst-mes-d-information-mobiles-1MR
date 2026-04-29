# Topologie du projet

L'architecture est volontairement simple pour être facile à expliquer pendant la soutenance.

```text
client
  |
ovs-client
  |
r1
  |
ovs-transit
  |
r2
  |
ovs-server
 /        \
srv1     srv2
```

## Rôle de chaque partie

| Élément | Rôle simple |
|---|---|
| `client` | machine qui envoie les tests : ping, curl, dig, iperf3 |
| `ovs-client` | switch virtuel côté client |
| `r1` | routeur principal + firewall + filtre HTTP + DNS LB + tc |
| `ovs-transit` | switch virtuel entre les deux routeurs |
| `r2` | routeur côté serveurs |
| `ovs-server` | switch virtuel côté serveurs |
| `srv1` | serveur web 1 |
| `srv2` | serveur web 2 |

## Chemin d'un paquet

Exemple : le client veut ouvrir le serveur 1.

```text
client → ovs-client → r1 → ovs-transit → r2 → ovs-server → srv1
```

Sur ce chemin :

- OVS fait le switching ;
- FRR/OSPF donne les routes ;
- iptables peut accepter ou bloquer ;
- Python/Scapy peut inspecter HTTP ou DNS ;
- `tc` peut limiter le débit.

## Partie SDN

La partie SDN a été ajoutée ensuite.

```text
Contrôleur SDN
      |
   OpenFlow
      |
     OVS
```

Ici, OVS reste le plan de données, et le contrôleur SDN devient le plan de contrôle.
