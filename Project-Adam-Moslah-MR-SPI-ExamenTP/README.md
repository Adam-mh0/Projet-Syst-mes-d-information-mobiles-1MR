# 1MR-SPI — Systèmes d'information mobiles 2026

## Projet NFV/SDN — Docker + OVS + FRR + Python

Ce dépôt contient le projet réseau qu'on a préparé sous Ubuntu. L'idée est simple : au lieu d'utiliser des vrais équipements physiques, on a fait un petit réseau virtuel avec des conteneurs Docker.

En gros, chaque conteneur joue le rôle d'une machine ou d'une fonction réseau : client, routeur, firewall, serveur, filtre HTTP, load balancer DNS, etc.

Le projet utilise :

- **Docker** : bech naamlou des machines légères sous forme de conteneurs ;
- **Open vSwitch (OVS)** : le switch virtuel qui relie les conteneurs ;
- **FRR / OSPF** : routage dynamique entre le réseau client et le réseau serveur ;
- **iptables** : firewall sur le routeur `r1` ;
- **Python + Scapy + NetfilterQueue** : inspection HTTP et DNS load balancing ;
- **tc** : limitation de bande passante ;
- **OS-Ken / OpenFlow** : partie SDN ajoutée après la recommandation de l'enseignant.

---

## 1. Idée générale du projet

On a créé une petite infrastructure réseau comme si on avait un vrai réseau dans un laboratoire.

```text
client
  |
ovs-client
  |
r1  = routeur + firewall + filtre HTTP + DNS LB + traffic shaper
  |
ovs-transit
  |
r2  = routeur FRR/OSPF
  |
ovs-server
 /        \
srv1     srv2
```

Le client ne parle pas directement avec les serveurs. Ses paquets passent par OVS, puis par `r1`, puis par `r2`, puis arrivent à `srv1` ou `srv2`.

Donc on peut tester :

- est-ce que le routage marche ?
- est-ce que le firewall laisse passer ou bloque ?
- est-ce que le filtre HTTP bloque les mots interdits ?
- est-ce que le DNS load balancer alterne entre deux serveurs ?
- est-ce que `tc` peut ralentir le débit ?
- est-ce que OVS peut être piloté par un contrôleur SDN ?

---

## 2. Plan d'adressage

| Élément | Interface | Adresse IP | Rôle |
|---|---:|---:|---|
| `client` | `eth0` | `10.0.1.10/24` | machine qui envoie les tests |
| `r1` | `eth0` | `10.0.1.1/24` | côté client |
| `r1` | `eth1` | `10.0.12.1/30` | lien vers r2 |
| `r2` | `eth0` | `10.0.12.2/30` | lien vers r1 |
| `r2` | `eth1` | `10.0.2.1/24` | côté serveurs |
| `srv1` | `eth0` | `10.0.2.10/24` | serveur web 1 |
| `srv2` | `eth0` | `10.0.2.11/24` | serveur web 2 |

---

## 3. Ce qui a été présenté au début

Pendant la première présentation, on a surtout montré les parties principales :

- création des conteneurs Docker ;
- connexion avec Open vSwitch ;
- routage dynamique avec FRR/OSPF ;
- firewall avec iptables ;
- communication client → serveur.

Ensuite, suite à la remarque/recommandation de l'enseignant, on a ajouté la partie **SDN/OpenFlow** pour montrer le plan de contrôle.

---

## 4. Fichiers du dépôt

| Fichier / dossier | Utilité |
|---|---|
| `Dockerfile` | image de base avec les outils réseau nécessaires |
| `setup.sh` | crée toute la topologie automatiquement |
| `cleanup.sh` | nettoie les conteneurs et les bridges OVS |
| `nfv_functions.py` | filtre HTTP + DNS load balancer |
| `scripts/install_host_dependencies.sh` | installe les dépendances sur Ubuntu |
| `scripts/build_image.sh` | construit l'image Docker `nfv-base` |
| `scripts/test_all.sh` | lance les tests principaux un par un |
| `sdn/` | extension SDN/OpenFlow |
| `docs/demo_commands.md` | commandes utilisées pendant la démo |
| `docs/troubleshooting.md` | problèmes rencontrés + solutions |
| `docs/screenshots/` | captures terminal générées pour le rapport |
| `docs/report/` | compte rendu DOCX |

---

## 5. Lancement rapide

Sur Ubuntu :

```bash
chmod +x scripts/*.sh setup.sh cleanup.sh sdn/*.sh
sudo ./scripts/install_host_dependencies.sh
sudo ./scripts/build_image.sh
sudo ./setup.sh
```

Vérifier que les conteneurs sont bien lancés :

```bash
sudo docker ps
```

On doit voir :

```text
client
r1
r2
srv1
srv2
```

---

## 6. Tests rapides

### Routage OSPF

```bash
sudo docker exec r1 vtysh -c "show ip ospf neighbor"
sudo docker exec r1 ip route
sudo docker exec r2 ip route
```

Résultat important : `r1` et `r2` doivent être voisins OSPF. Donc `r1` sait atteindre le réseau des serveurs, et `r2` sait atteindre le réseau client.

### Communication client → serveurs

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

### Filtre HTTP

```bash
sudo docker exec client curl http://10.0.2.10/
sudo docker exec client curl -m 3 "http://10.0.2.10/?q=facebook"
sudo docker exec r1 tail -n 20 /tmp/nfv.log
```

La requête normale passe. La requête contenant `facebook` doit être bloquée ou tomber en timeout.

### DNS load balancer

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

### Traffic control avec `tc`

```bash
sudo docker exec client iperf3 -c 10.0.2.10 -t 5
sudo docker exec r1 tc qdisc add dev eth1 root tbf rate 1mbit burst 32kbit latency 400ms
sudo docker exec client iperf3 -c 10.0.2.10 -t 5
sudo docker exec r1 tc qdisc del dev eth1 root
```

L'idée : on compare le débit avant et après la limitation.

---

## 7. Extension SDN/OpenFlow

La partie SDN a été ajoutée après, pour compléter le projet.

Avant :

```text
OVS fonctionne en standalone mode.
```

Après :

```text
OVS est relié à un contrôleur SDN avec OpenFlow.
```

Installer le contrôleur :

```bash
sudo ./sdn/install_sdn_controller.sh
```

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

Explication simple :

- OVS = plan de données ;
- contrôleur SDN = plan de contrôle ;
- OpenFlow = langage entre les deux.

Revenir au mode normal :

```bash
sudo ./sdn/disable_sdn_controller.sh
```

---

## 8. Nettoyage

```bash
sudo ./cleanup.sh
```

---

## 9. Remarque personnelle

Ce projet est une version pratique et simple. Il n'est pas fait pour remplacer une vraie infrastructure professionnelle, mais il montre clairement l'idée NFV/SDN : faire tourner des fonctions réseau en logiciel, dans des conteneurs, et les connecter avec OVS.

La partie SDN a été ajoutée après la première démonstration, suite aux remarques de l'enseignant, pour rendre le projet plus complet.
