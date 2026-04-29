# Commandes de démonstration

Ce fichier contient les commandes de la démo. L'idée est de les lancer dans l'ordre et de commenter chaque étape simplement.

---

## 1. Lancer le projet

```bash
sudo ./setup.sh
```

Commentaire :

> Ici le script crée les conteneurs, les switches OVS, les routes, le firewall et les fonctions NFV.

---

## 2. Vérifier les conteneurs Docker

```bash
sudo docker ps
```

Résultat attendu :

```text
client
r1
r2
srv1
srv2
```

Commentaire :

> Chaque conteneur est comme une petite machine dans notre réseau.

---

## 3. Vérifier Open vSwitch

```bash
sudo ovs-vsctl show
sudo ovs-ofctl dump-flows ovs-client
sudo ovs-ofctl dump-flows ovs-transit
sudo ovs-ofctl dump-flows ovs-server
```

Commentaire :

> OVS joue le rôle des switches virtuels. C'est lui qui relie les conteneurs entre eux.

---

## 4. Vérifier le routage OSPF

```bash
sudo docker exec r1 vtysh -c "show ip ospf neighbor"
sudo docker exec r1 ip route
sudo docker exec r2 ip route
```

Résultat important :

```text
Neighbor ID 2.2.2.2  State Full/DR
10.0.2.0/24 via 10.0.12.2
10.0.1.0/24 via 10.0.12.1
```

Commentaire :

> r1 et r2 se connaissent grâce à OSPF. Donc les routes sont apprises automatiquement, pas juste écrites à la main.

---

## 5. Tester la communication client/serveur

```bash
sudo docker exec client ping -c 3 10.0.2.10
sudo docker exec client curl http://10.0.2.10/
sudo docker exec client curl http://10.0.2.11/
```

Résultat attendu :

```text
Hello from SERVER 1
Hello from SERVER 2
```

Commentaire :

> Le client arrive à communiquer avec les deux serveurs à travers OVS et les routeurs.

---

## 6. Tester le pare-feu

Afficher les règles :

```bash
sudo docker exec r1 iptables -L FORWARD -n -v
```

Bloquer temporairement ICMP :

```bash
sudo docker exec r1 iptables -D FORWARD -p icmp -j ACCEPT
sudo docker exec client ping -c 2 -W 1 10.0.2.10
```

Restaurer ICMP :

```bash
sudo docker exec r1 iptables -A FORWARD -p icmp -j ACCEPT
```

Commentaire :

> Le firewall est sur r1. La politique est DROP par défaut, puis on autorise seulement ce qu'on veut.

---

## 7. Tester le filtre HTTP

Requête normale :

```bash
sudo docker exec client curl http://10.0.2.10/
```

Requête contenant un mot interdit :

```bash
sudo docker exec client curl -m 3 "http://10.0.2.10/?q=facebook"
```

Voir les logs :

```bash
sudo docker exec r1 tail -n 20 /tmp/nfv.log
```

Résultat attendu :

```text
curl: (28) Operation timed out after 3022 milliseconds with 0 bytes received
[HTTP FILTER] blocked blacklisted HTTP packet
```

Commentaire :

> iptables envoie les paquets HTTP vers NetfilterQueue. Le programme Python lit le contenu avec Scapy et bloque les mots interdits.

---

## 8. Tester le load balancer DNS

```bash
sudo docker exec client dig @10.0.2.1 app.local +short
sudo docker exec client dig @10.0.2.1 app.local +short
sudo docker exec client dig @10.0.2.1 app.local +short
sudo docker exec client dig @10.0.2.1 app.local +short
```

Résultat attendu :

```text
10.0.2.10
10.0.2.11
10.0.2.10
10.0.2.11
```

Commentaire :

> Quand le client demande `app.local`, notre fonction DNS répond une fois avec srv1, une fois avec srv2.

---

## 9. Tester le contrôle de trafic avec tc

Avant limitation :

```bash
sudo docker exec client iperf3 -c 10.0.2.10 -t 5
```

Ajouter une limitation à 1 Mbit/s :

```bash
sudo docker exec r1 tc qdisc add dev eth1 root tbf rate 1mbit burst 32kbit latency 400ms
```

Après limitation :

```bash
sudo docker exec client iperf3 -c 10.0.2.10 -t 5
```

Supprimer la limitation :

```bash
sudo docker exec r1 tc qdisc del dev eth1 root
```

Commentaire :

> `tc` permet de ralentir le trafic. Dans un vrai réseau, ça peut servir à limiter des services lourds pour ne pas gêner les services importants.

---

## 10. Tester l'extension SDN

Terminal 1 :

```bash
sudo osken-manager sdn/sdn_controller.py
```

Terminal 2 :

```bash
sudo ./sdn/connect_ovs_to_controller.sh
sudo ovs-vsctl show
sudo ovs-ofctl -O OpenFlow13 dump-flows ovs-client
sudo docker exec client ping -c 3 10.0.2.10
```

Commentaire :

> Ici OVS ne travaille pas juste en standalone. Il est connecté à un contrôleur SDN qui installe des règles OpenFlow.

Revenir au mode normal :

```bash
sudo ./sdn/disable_sdn_controller.sh
```
